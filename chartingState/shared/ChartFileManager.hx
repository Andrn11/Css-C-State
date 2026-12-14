package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles chart/events/autosave/V-Slice file I/O, directory scanning,
 * timed autosave backups, and overwrite prompts.
 */
class ChartFileManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartFileManager');

	public static inline final BACKUP_EXT:String = 'bkp';
	public var overwriteSavedSomething:Bool = false;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function updateAutoSave(elapsed:Float):Void
	{
		if (ctx.autoSaveCap <= 0) return;

		ctx.autoSaveTime += elapsed / 60.0;
		if (ctx.autoSaveTime >= ctx.autoSaveCap #if debug || FlxG.keys.justPressed.NUMPADMULTIPLY #end)
		{
			ImportAll.FlxTween.cancelTweensOf(ctx.autoSaveIcon);
			ctx.autoSaveTime = 0;
			ctx.autoSaveIcon.alpha = 0;
			ctx.songData.updateChartData();

			var chartName:String = 'unknown';
			if (ImportAll.Song.chartPath != null)
			{
				chartName = ImportAll.Song.chartPath.replace('\\', '/');
				chartName = chartName.substring(chartName.lastIndexOf('/') + 1, chartName.lastIndexOf('.'));
			}
			chartName += HxDateTools.format(Date.now(), '_%Y-%m-%d_%H-%M-%S');
			var songCopy:SwagSongData = Reflect.copy(ImportAll.PlayState.SONG);
			Reflect.setField(songCopy, '__original_path', ImportAll.Song.chartPath);
			var dataToSave:String = ImportAll.Json.stringify(songCopy);

			#if sys
			if (!FileSystem.isDirectory('backups')) ImportAll.NativeFileSystem.createDirectory('backups');
			try
			{
				File.saveContent('backups/$chartName.$BACKUP_EXT', dataToSave);
				log.info('Saved autosave backup: backups/$chartName.$BACKUP_EXT');
			}
			catch (x:Dynamic)
			{
				log.error('Failed to save autosave $chartName.$BACKUP_EXT: $x');
			}

			if (ctx.backupLimit > 0)
			{
				var files:Array<String> = ImportAll.NativeFileSystem.readDirectory('backups/').filter((file:String) -> file.endsWith('.$BACKUP_EXT'));
				if (files.length > ctx.backupLimit)
				{
					var incorrect:Array<String> = [];
					var map:Map<String, Float> = [];
					for (file in files)
					{
						var split:Array<String> = file.split('_');
						if (split.length > 2)
						{
							try
							{
								var timeStr:String = split[split.length - 1].replace('-', ':');
								timeStr = timeStr.substr(0, timeStr.indexOf('.'));

								var fileJoin:String = split[split.length - 2] + ' ' + timeStr;
								var date:Date = Date.fromString(fileJoin);
								map.set(file, date.getTime());
							}
							catch (e:HxException)
							{
								incorrect.push(file);
							}
						}
						else incorrect.push(file);
					}

					if (incorrect.length > 0) files = files.filter((file:String) -> !incorrect.contains(file));
					files.sort(function(a:String, b:String) return map.get(a) > map.get(b) ? 1 : -1);

					while (files.length > ctx.backupLimit)
					{
						var file = files.shift();
						try
						{
							ImportAll.NativeFileSystem.deleteFile('backups/$file');
							log.info('Pruned old autosave backup: $file');
						}
						catch (e:HxException) {}
					}
				}
			}
			#end

			ImportAll.FlxTween.tween(ctx.autoSaveIcon, {alpha: 1}, 0.5, {
				onComplete: function(_) ImportAll.FlxTween.tween(ctx.autoSaveIcon, {alpha: 0}, 0.5, {startDelay: 2})
			});
		}
	}

	public function saveChart(canQuickSave:Bool = true):Void
	{
		ctx.songData.updateChartData();
		ImportAll.PlayState.SONG.format = 'FazChart_V2';
		if (ImportAll.PlayState.SONG.ChartType == null || ImportAll.PlayState.SONG.ChartType.trim() == '')
			ImportAll.PlayState.SONG.ChartType = ctx.chartTypeMode;
		if (ImportAll.PlayState.SONG.approachSpeed == null || ImportAll.PlayState.SONG.approachSpeed <= 0)
			ImportAll.PlayState.SONG.approachSpeed = (ctx.panels != null && ctx.panels.osuApproachStepper != null) ? ctx.panels.osuApproachStepper.value : 1000;
		ImportAll.PlayState.SONG.ChartType = ctx.chartTypeMode;
		ImportAll.PlayState.SONG.mania = ChartMode.isOsu(ctx) ? 12 : ctx.mania.getActiveMania();

		if (!ChartMode.isOsu(ctx))
		{
			for (sec in ImportAll.PlayState.SONG.notes)
			{
				if (sec == null || sec.sectionNotes == null) continue;
				for (sn in sec.sectionNotes)
				{
					if (sn == null) continue;
					var meta = ctx.osuNotes.getOsuMetaFromSongData(sn);
					if (meta != null) sn.remove(meta);
				}
			}
		}

		var maniaWarnings:Array<String> = ImportAll.Song.validateManiaNotes(ImportAll.PlayState.SONG, ImportAll.PlayState.SONG.song);
		if (maniaWarnings.length > 0)
		{
			log.warn('Mania validation found ${maniaWarnings.length} out-of-range note(s)');
			ctx.showOutput('WARNING: ${maniaWarnings.length} note(s) outside Mania ${ImportAll.PlayState.SONG.mania} range!', true);
		}

		var chartData:String = ImportAll.PsychJsonPrinter.print(ImportAll.PlayState.SONG, ['sectionNotes', 'events']);
		if (canQuickSave && ImportAll.Song.chartPath != null)
		{
			#if mobile
			var chartName:String = ImportAll.Paths.formatToSongPath(ImportAll.PlayState.SONG.song) + '.json';
			StorageUtil.saveContent(chartName, chartData);
			log.info('Quick-saved chart to mobile storage: $chartName');
			#elseif sys
			File.saveContent(ImportAll.Song.chartPath, chartData);
			log.info('Quick-saved chart to: ${ImportAll.Song.chartPath}');
			ctx.showOutput('Chart saved successfully to: ${ImportAll.Song.chartPath}');
			#else
			ctx.showOutput('Cannot override! Use "Save as" to save your chart', true);
			#end
		}
		else
		{
			var chartName:String = ImportAll.Paths.formatToSongPath(ImportAll.PlayState.SONG.song) + '.json';
			if (ImportAll.Song.chartPath != null)
				chartName = ImportAll.Song.chartPath.substr(ImportAll.Song.chartPath.lastIndexOf('/')).trim();

			#if mobile
			StorageUtil.saveContent(chartName, chartData);
			log.info('Saved chart to mobile storage: $chartName');
			#else
			ctx.fileDialog.save(chartName, chartData,
				function()
				{
					var newPath:String = ctx.fileDialog.path;
					ImportAll.Song.chartPath = newPath.replace('\\', '/');
					if (ctx.panels != null)
					{
						ctx.panels.reloadNotesDropdowns();
						ctx.panels.refreshChartScriptCheckboxes();
					}
					log.info('Saved chart via dialog to: $newPath');
					ctx.showOutput('Chart saved successfully to: $newPath');
				},
				null,
				function()
				{
					log.error('Error saving chart via file dialog');
					ctx.showOutput('Error on saving chart!', true);
				}
			);
			#end
		}
	}

	public function loadFileList(mainFolder:String, ?optionalList:String = null, ?fileTypes:Array<String> = null):Array<String>
	{
		if (fileTypes == null) fileTypes = ['.json'];

		var fileList:Array<String> = [];
		if (optionalList != null)
		{
			for (file in ImportAll.Mods.mergeAllTextsNamed(optionalList))
			{
				file = file.trim();
				if (file.length > 0 && !fileList.contains(file))
					fileList.push(file);
			}
		}

		#if MODS_ALLOWED
		for (directory in ImportAll.Mods.directoriesWithFile(ImportAll.Paths.getSharedPath(), mainFolder))
		{
			for (file in ImportAll.NativeFileSystem.readDirectory(directory))
			{
				var path = HxPath.join([directory, file.trim()]);
				if (!ImportAll.NativeFileSystem.isDirectory(path) && !file.startsWith('readme.'))
				{
					for (fileType in fileTypes)
					{
						var fileToCheck:String = file.substr(0, file.length - fileType.length);
						if (fileToCheck.length > 0 && path.endsWith(fileType) && !fileList.contains(fileToCheck))
						{
							fileList.push(fileToCheck);
							break;
						}
					}
				}
			}
		}
		#end
		return fileList;
	}

	#if sys
	public function overwriteCheck(savePath:String, overwriteName:String, saveData:String, continueFunc:Void->Void = null, ?continueOnCancel:Bool = false):Void
	{
		if (ImportAll.NativeFileSystem.exists(savePath))
		{
			ctx.state.openSubState(new EditorPrompt('Overwrite: "$overwriteName"?', function()
			{
				overwriteSavedSomething = true;
				File.saveContent(savePath, saveData);
				log.info('Overwrote file: $savePath');
				if (continueFunc != null) continueFunc();
			},
			continueOnCancel ? (function() if (continueFunc != null) continueFunc()) : null));
		}
		else
		{
			overwriteSavedSomething = true;
			File.saveContent(savePath, saveData);
			log.info('Wrote new file: $savePath');
			if (continueFunc != null) continueFunc();
		}
	}
	#end
}