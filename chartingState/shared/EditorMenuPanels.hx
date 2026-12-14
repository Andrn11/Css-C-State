package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Builds and manages the upper dropdown menu bar (File, Edit, View, Music)
 * and synchronizes upperBox tab overlay ordering.
 */
class EditorMenuPanels
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('EditorMenuPanels');

	public var showLastGridButton:UIButton;
	public var showNextGridButton:UIButton;
	public var noteTypeLabelsButton:UIButton;
	public var vortexEditorButton:UIButton;

	public var editorBgStatusText:FlxText;
	public var editorBgToggleBtn:UIButton;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function buildAllMenus():Void
	{
		addFileTab();
		addEditTab();
		addViewTab();
		addMusicTab();

		if (ctx.upperBox != null)
		{
			for (t in ctx.upperBox.tabs)
			{
				if (t == null || t.menu == null) continue;
				t.menu.visible = false;
				t.menu.active = false;
			}
		}
		log.info('Built upperBox menu tabs (File, Edit, View, Music)');
	}

	public function syncUpperBoxTabVisibility():Void
	{
		if (ctx.upperBox == null) return;

		// Keep upperBox above script overlay on camUI so tabs are never hidden behind it
		if (ctx.scriptEditor != null && ctx.scriptEditor.scriptOverlayGroup != null
			&& ctx.state.members.contains(ctx.upperBox) && ctx.state.members.contains(ctx.scriptEditor.scriptOverlayGroup))
		{
			var upperIdx:Int = ctx.state.members.indexOf(ctx.upperBox);
			var scriptIdx:Int = ctx.state.members.indexOf(ctx.scriptEditor.scriptOverlayGroup);
			if (upperIdx < scriptIdx)
			{
				ctx.state.remove(ctx.upperBox, true);
				ctx.state.insert(scriptIdx, ctx.upperBox);
			}
		}

		var openMenu:Bool = (!ctx.upperBox.isMinimized && ctx.upperBox.selectedTab != null);
		for (t in ctx.upperBox.tabs)
		{
			if (t == null || t.menu == null) continue;
			var isActiveTab:Bool = (openMenu && t == ctx.upperBox.selectedTab);
			t.menu.visible = isActiveTab;
			t.menu.active = isActiveTab;
			if (isActiveTab)
			{
				// Force immediate menu transform sync when switching tabs
				t.menu.x = ctx.upperBox.x;
				t.menu.y = ctx.upperBox.y + ctx.upperBox.tabHeight;
				t.menu.update(0);
			}
		}

		updateUpperBoxBg();
	}

	public function updateUpperBoxBg():Void
	{
		if (ctx.upperBox == null || ctx.upperBox.bg == null) return;

		if (ctx.upperBox.selectedTab != null && !ctx.upperBox.isMinimized)
		{
			var tab = ctx.upperBox.selectedTab;
			var menu = tab.menu;
			var tabSlotW:Float = ctx.upperBox.width / ctx.upperBox.tabs.length;
			var desiredX:Float = ctx.upperBox.x + ctx.upperBox.selectedIndex * tabSlotW;

			// Clamp background width so View does not spill over Music unnecessarily
			var rightLimit:Float = FlxG.width - 10;
			var maxAllowedW:Float = Math.max(120, rightLimit - desiredX);
			var targetMenuW:Float = (menu != null && menu.width > 0) ? menu.width : tabSlotW;
			var bgW:Float = Math.min(Math.max(targetMenuW, tabSlotW), maxAllowedW);

			var targetMenuH:Float = (menu != null && menu.height > 0) ? (menu.height + 21) : 180;
			var bgH:Float = Math.max(targetMenuH, 120);

			ctx.upperBox.bg.x = Math.max(10, Math.min(desiredX, rightLimit - bgW));
			ctx.upperBox.bg.setGraphicSize(bgW, bgH);
			ctx.upperBox.bg.updateHitbox();
			ctx.upperBox.bg.visible = true;
		}
		else
		{
			ctx.upperBox.bg.visible = false;
		}
	}

	function addFileTab():Void
	{
		var tab = ctx.upperBox.getTab('File');
		var tab_group = tab.menu;
		var btnX = tab.x - ctx.upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		#if !mobile
		var btn:UIButton = new UIButton(btnX, btnY, '  New', function()
		{
			var func:Void->Void = function()
			{
				ctx.songData.openNewChart();
				ctx.panels.reloadNotesDropdowns();
				ctx.songData.prepareReload();
			}

			if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Are you sure you want to start over?', func));
			else func();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Open Chart...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.fileDialog.open(function()
			{
				try
				{
					var filePath:String = ctx.fileDialog.path.replace('\\', '/');
					var loadedChart:SwagSongData = ImportAll.Song.parseJSON(ctx.fileDialog.data, filePath.substr(filePath.lastIndexOf('/')));
					if (loadedChart == null || !Reflect.hasField(loadedChart, 'song'))
					{
						ctx.showOutput('Error: File loaded is not a Psych Engine/FNF 0.2.x.x chart.', true);
						return;
					}

					var func:Void->Void = function()
					{
						ctx.songData.loadChart(loadedChart);
						ImportAll.Song.chartPath = ctx.fileDialog.path;
						ctx.panels.reloadNotesDropdowns();
						ctx.songData.prepareReload();
						ctx.showOutput('Opened chart "${ImportAll.Song.chartPath}" successfully!');
					}

					if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Warning: Any unsaved progress\nwill be lost.', func));
					else func();
				}
				catch (e:HxException)
				{
					ctx.showOutput('Error: ${e.message}', true);
					log.error(e.stack);
				}
			});
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		#end

		#if sys
		var btn:UIButton = new UIButton(btnX, btnY, '  Open Autosave...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			if (!ImportAll.NativeFileSystem.exists('backups/'))
			{
				ctx.showOutput('The "backups" folder does not exist.', true);
				return;
			}

			var fileList:Array<String> = ImportAll.NativeFileSystem.readDirectory('backups/').filter((file:String) -> file.endsWith('.${ChartFileManager.BACKUP_EXT}'));
			if (fileList.length < 1)
			{
				ctx.showOutput('No autosave files found.', true);
				return;
			}

			fileList.sort((a:String, b:String) -> (a.toUpperCase() < b.toUpperCase()) ? 1 : -1);
			var maxItems:Int = Std.int(Math.min(5, fileList.length));
			var radioGrp:UIRadioGroup = new UIRadioGroup(0, 0, fileList, 25, maxItems, false, 240);
			radioGrp.checked = 0;

			var hei:Float = radioGrp.height + 160;
			ctx.state.openSubState(new EditorBasePrompt(420, hei, 'Choose an Autosave',
				function(state:EditorBasePrompt)
				{
					ctx.upperBox.isMinimized = true;
					ctx.upperBox.bg.visible = false;

					var closeBtn:UIButton = new UIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
					closeBtn.cameras = state.cameras;
					state.add(closeBtn);

					radioGrp.screenCenter(X);
					radioGrp.y = state.bg.y + 80;
					radioGrp.cameras = state.cameras;
					state.add(radioGrp);

					var loadBtn:UIButton = new UIButton(0, radioGrp.y + radioGrp.height + 20, 'Load', function()
					{
						var autosaveName:String = fileList[radioGrp.checked];
						var path:String = 'backups/$autosaveName';
						state.close();

						if (ImportAll.NativeFileSystem.exists(path))
						{
							try
							{
								var loadedChart:SwagSongData = ImportAll.Song.parseJSON(File.getContent(path), autosaveName, null);
								if (loadedChart == null || !Reflect.hasField(loadedChart, '__original_path'))
								{
									ctx.showOutput('Error: File loaded is not a valid Psych Engine autosave.', true);
									return;
								}

								var originalPath:String = Reflect.field(loadedChart, '__original_path');
								Reflect.deleteField(loadedChart, '__original_path');

								var func:Void->Void = function()
								{
									ImportAll.Song.chartPath = ImportAll.NativeFileSystem.exists(originalPath) ? originalPath : null;
									ctx.songData.loadChart(loadedChart);
									ctx.panels.reloadNotesDropdowns();
									ctx.songData.prepareReload();

									ctx.showOutput('Opened autosave "$autosaveName" successfully!');
								}

								if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Warning: Any unsaved progress\nwill be lost.', func));
								else func();
							}
							catch (e:HxException)
							{
								ctx.showOutput('Error on loading autosave: ${e.message}', true);
							}
						}
						else ctx.showOutput('Error! Autosave file selected could not be found, huh??', true);
					});
					loadBtn.cameras = state.cameras;
					loadBtn.screenCenter(X);
					state.add(loadBtn);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		#end

		#if !mobile
		if (ChartingState.SHOW_EVENT_COLUMN)
		{
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Open Events...', function()
			{
				if (!ctx.fileDialog.completed) return;
				ctx.upperBox.isMinimized = true;
				ctx.upperBox.bg.visible = false;

				ctx.fileDialog.open(function()
				{
					try
					{
						var filePath:String = ctx.fileDialog.path.replace('\\', '/');
						var eventsFile:SwagSongData = ImportAll.Song.parseJSON(ctx.fileDialog.data, filePath.substr(filePath.lastIndexOf('/')));
						if (eventsFile == null || Reflect.hasField(eventsFile, 'scrollSpeed') || eventsFile.events == null)
						{
							ctx.showOutput('Error: File loaded is not a Psych Engine chart/events file.', true);
							return;
						}

						var loadedEvents:Array<Dynamic> = eventsFile.events;
						if (loadedEvents.length < 1)
						{
							ctx.showOutput('Events file loaded is empty.', true);
							return;
						}

						ctx.state.openSubState(new EditorBasePrompt('Events Found! Choose an action.',
							function(state:EditorBasePrompt)
							{
								var rowY = 390;
								var repBtn:UIButton = new UIButton(0, rowY, 'Replace All', function()
								{
									for (event in ctx.events)
									{
										if (event != null)
										{
											event.destroy();
											ctx.selectedNotes.remove(event);
										}
									}
									ctx.undoRedo.clear();
									ctx.events = [];

									for (event in loadedEvents)
										ctx.events.push(ctx.noteManager.createEvent(event));

									ctx.noteManager.softReloadNotes();
									state.close();
									ctx.showOutput('Events loaded successfully!');
								});
								repBtn.normalStyle.bgColor = FlxColor.RED;
								repBtn.normalStyle.textColor = FlxColor.WHITE;
								repBtn.screenCenter(X);
								repBtn.x -= 125;
								repBtn.cameras = state.cameras;
								state.add(repBtn);

								var addBtn:UIButton = new UIButton(0, rowY, 'Add', function()
								{
									for (event in loadedEvents)
										ctx.events.push(ctx.noteManager.createEvent(event));

									ctx.noteManager.softReloadNotes();
									state.close();
									ctx.showOutput('Events added successfully!');
								});
								addBtn.screenCenter(X);
								addBtn.cameras = state.cameras;
								state.add(addBtn);

								var cancelBtn:UIButton = new UIButton(0, rowY, 'Cancel', state.close);
								cancelBtn.screenCenter(X);
								cancelBtn.x += 125;
								cancelBtn.cameras = state.cameras;
								state.add(cancelBtn);
							}
						));
					}
					catch (e:HxException)
					{
						ctx.showOutput('Error: ${e.message}', true);
						log.error(e.stack);
					}
				});
			}, btnWid);
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}
		#end

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Save', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
			ctx.fileManager.saveChart();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		#if !mobile
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Save as...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
			ctx.fileManager.saveChart(false);
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		#end

		if (ChartingState.SHOW_EVENT_COLUMN)
		{
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Save Events...', function()
			{
				if (!ctx.fileDialog.completed) return;
				ctx.upperBox.isMinimized = true;

				ctx.songData.updateChartData();
				#if mobile
				StorageUtil.saveContent('events.json', ImportAll.PsychJsonPrinter.print({events: ImportAll.PlayState.SONG.events, format: 'psych_v1'}, ['events']));
				#else
				ctx.fileDialog.save('events.json', ImportAll.PsychJsonPrinter.print({events: ImportAll.PlayState.SONG.events, format: 'psych_v1'}, ['events']),
					function() ctx.showOutput('Events saved successfully to: ${ctx.fileDialog.path}'), null,
					function() ctx.showOutput('Error on saving events!', true));
				#end
			}, btnWid);
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}

		#if sys
		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Reload Chart', function()
		{
			var func:Void->Void = function()
			{
				if (ImportAll.Song.chartPath == null)
				{
					ctx.showOutput('You must save/load a Chart first to Reload it!', true);
					return;
				}

				if (ImportAll.NativeFileSystem.exists(ImportAll.Song.chartPath))
				{
					try
					{
						var reloadedChart:SwagSongData = ImportAll.Song.parseJSON(ImportAll.NativeFileSystem.getContent(ImportAll.Song.chartPath));
						ctx.songData.loadChart(reloadedChart);
						ctx.panels.reloadNotesDropdowns();
						ctx.songData.prepareReload();
						ctx.showOutput('Chart reloaded successfully!');
					}
					catch (e:HxException)
					{
						ctx.showOutput('Error: ${e.message}', true);
						log.error(e.stack);
					}
				}
				else ctx.showOutput('You must save/load a Chart first to Reload it!', true);
			}

			if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Warning: Any unsaved progress will be lost', func));
			else func();
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		#end

		#if (!mobile && sys)
		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Save (V-Slice)...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.fileDialog.openDirectory('Save V-Slice Chart/Metadata JSONs', function()
			{
				try
				{
					var path:String = ctx.fileDialog.path.replace('\\', '/');
					var chartName:String = ImportAll.Paths.formatToSongPath(ImportAll.PlayState.SONG.song) + '.json';
					chartName = chartName.substring(chartName.lastIndexOf('/') + 1, chartName.lastIndexOf('.'));

					var chartFile:String = '$path/$chartName-chart.json';
					var metadataFile:String = '$path/$chartName-metadata.json';

					ctx.songData.updateChartData();
					var pack:VSlicePkg = ImportAll.VSlice.export(ImportAll.PlayState.SONG);

					ImportAll.ClientPrefs.toggleVolumeKeys(false);
					ctx.state.openSubState(new EditorBasePrompt('Metadata',
						function(state:EditorBasePrompt)
						{
							var bX = 640;
							var bY = 400;
							var saveBtn:UIButton = new UIButton(bX, bY, 'Save', function()
							{
								ctx.fileManager.overwriteSavedSomething = false;
								ctx.fileManager.overwriteCheck(chartFile, '$chartName-chart.json', ImportAll.PsychJsonPrinter.print(pack.chart, ['events', 'notes', 'scrollSpeed']), function()
								{
									ctx.fileManager.overwriteCheck(metadataFile, '$chartName-metadata.json', ImportAll.PsychJsonPrinter.print(pack.metadata, ['characters', 'difficulties', 'timeChanges']), function()
									{
										if (ctx.fileManager.overwriteSavedSomething)
											ctx.showOutput('Files saved successfully to: $path!');
									});
								});
								state.close();
							});
							saveBtn.normalStyle.bgColor = FlxColor.GREEN;
							saveBtn.normalStyle.textColor = FlxColor.WHITE;
							saveBtn.cameras = state.cameras;
							state.add(saveBtn);

							var cancelBtn:UIButton = new UIButton(bX + 100, bY, 'Cancel', state.close);
							cancelBtn.cameras = state.cameras;
							state.add(cancelBtn);

							var textX = FlxG.width / 2 - 155;
							var textY = 360;
							var artistInput:UIInputText = new UIInputText(textX, textY, 120, pack.metadata.artist, 8);
							artistInput.cameras = state.cameras;
							artistInput.onChange = function(old:String, cur:String) pack.metadata.artist = cur;

							var charterInput:UIInputText = new UIInputText(textX + 190, textY, 120, pack.metadata.charter, 8);
							charterInput.cameras = state.cameras;
							charterInput.onChange = function(old:String, cur:String) pack.metadata.charter = cur;

							var artistTxt:FlxText = new FlxText(artistInput.x, artistInput.y - 15, 100, 'Artist/Composer:');
							artistTxt.cameras = state.cameras;
							var charterTxt:FlxText = new FlxText(charterInput.x, charterInput.y - 15, 100, 'Charter:');
							charterTxt.cameras = state.cameras;
							state.add(artistTxt);
							state.add(charterTxt);
							state.add(artistInput);
							state.add(charterInput);
						}
					));
				}
				catch (e:HxException)
				{
					ctx.showOutput('Error: ${e.message}', true);
					log.error(e.stack);
				}
			});
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Psych to V-Slice...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.fileDialog.open('song.json', 'Open a Psych Engine Chart JSON', function()
			{
				var filePath:String = ctx.fileDialog.path.replace('\\', '/');
				var loadedChart:SwagSongData = ImportAll.Song.parseJSON(ctx.fileDialog.data, filePath.substr(filePath.lastIndexOf('/')));
				if (loadedChart == null || !Reflect.hasField(loadedChart, 'song'))
				{
					ctx.showOutput('Error: File loaded is not a Psych Engine 0.x.x/FNF 0.2.x.x chart.', true);
					return;
				}

				var pack:VSlicePkg = ImportAll.VSlice.export(loadedChart);
				if (pack.chart == null || pack.metadata == null)
				{
					ctx.showOutput('Error: Chart loaded is invalid.', true);
					return;
				}

				ImportAll.ClientPrefs.toggleVolumeKeys(false);
				ctx.state.openSubState(new EditorBasePrompt('Metadata',
					function(state:EditorBasePrompt)
					{
						var songName:String = ImportAll.Paths.formatToSongPath(pack.metadata.songName);
						var parentFolder:String = filePath.substring(0, filePath.lastIndexOf('/') + 1);
						var artistInput:UIInputText = null;
						var charterInput:UIInputText = null;
						var difficultiesInput:UIInputText = null;

						var bX = 640;
						var bY = 400;
						var saveBtn:UIButton = new UIButton(bX, bY, 'Save', function()
						{
							try
							{
								var diffs:Array<String> = pack.metadata.playData.difficulties;
								if (diffs != null && diffs.length > 0)
								{
									var defaultDiff:String = ImportAll.Paths.formatToSongPath(ImportAll.Difficulty.getDefault());
									for (diff in diffs)
									{
										var diffPostfix:String = (diff != defaultDiff) ? '-$diff' : '';
										var chartToFind:String = parentFolder + songName + diffPostfix + '.json';
										if (ImportAll.NativeFileSystem.exists(chartToFind))
										{
											var diffChart:SwagSongData = ImportAll.Song.parseJSON(ImportAll.NativeFileSystem.getContent(chartToFind), songName + diffPostfix);
											if (diffChart != null)
											{
												var subpack:VSlicePkg = ImportAll.VSlice.export(diffChart);
												var diffSpeed:Null<Float> = subpack.chart.scrollSpeed.get(diff);
												var diffNotes:Array<VSliceNoteData> = subpack.chart.notes.get(diff);
												if (diffSpeed != null && diffNotes != null)
												{
													pack.chart.scrollSpeed.set(diff, diffSpeed);
													pack.chart.notes.set(diff, diffNotes);
												}
											}
										}
										else log.warn('File not found: $chartToFind');
									}

									var eventsPath:String = parentFolder + 'events.json';
									if (ImportAll.NativeFileSystem.exists(eventsPath))
									{
										var eventsChart:SwagSongData = ImportAll.Song.parseJSON(File.getContent(eventsPath), 'events');
										if (eventsChart != null)
										{
											var subpack:VSlicePkg = ImportAll.VSlice.export(eventsChart);
											if (subpack.chart.events != null && subpack.chart.events.length > 0)
											{
												for (event in subpack.chart.events)
												{
													if (event == null) continue;
													pack.chart.events.push(event);
												}
											}
											@:privateAccess pack.chart.events.sort(ImportAll.VSlice.sortByTime);
										}
									}

									ctx.fileDialog.openDirectory('Save V-Slice Chart/Metadata JSONs', function()
									{
										ctx.fileManager.overwriteSavedSomething = false;
										var path:String = ctx.fileDialog.path.replace('\\', '/');
										if (path.endsWith('/')) path = path.substr(0, path.length - 1);
										ctx.fileManager.overwriteCheck('$path/$songName-chart.json', '$songName-chart.json', ImportAll.PsychJsonPrinter.print(pack.chart, ['events', 'notes', 'scrollSpeed']), function()
										{
											ctx.fileManager.overwriteCheck('$path/$songName-metadata.json', '$songName-metadata.json', ImportAll.PsychJsonPrinter.print(pack.metadata, ['characters', 'difficulties', 'timeChanges']), function()
											{
												if (ctx.fileManager.overwriteSavedSomething)
													ctx.showOutput('Files saved successfully to: $path!');
											});
										});
									});
								}
								else ctx.showOutput('Error: You need atleast one difficulty to export.', true);
							}
							catch (e:HxException)
							{
								ctx.showOutput('Error: ${e.message}', true);
								log.error(e.stack);
							}
							state.close();
						});
						saveBtn.normalStyle.bgColor = FlxColor.GREEN;
						saveBtn.normalStyle.textColor = FlxColor.WHITE;
						saveBtn.cameras = state.cameras;
						state.add(saveBtn);

						var cancelBtn:UIButton = new UIButton(bX + 100, bY, 'Cancel', state.close);
						cancelBtn.cameras = state.cameras;
						state.add(cancelBtn);

						var textX = FlxG.width / 2 - 180;
						var textY = 360;
						artistInput = new UIInputText(textX, textY, 120, pack.metadata.artist, 8);
						artistInput.cameras = state.cameras;
						artistInput.onChange = function(old:String, cur:String) pack.metadata.artist = cur;

						charterInput = new UIInputText(textX + 150, textY, 120, pack.metadata.charter, 8);
						charterInput.cameras = state.cameras;
						charterInput.onChange = function(old:String, cur:String) pack.metadata.charter = cur;

						var diffs:Array<String> = pack.metadata.playData.difficulties;
						if (diffs == null || diffs.length < 1) pack.metadata.playData.difficulties = diffs = ['easy', 'normal', 'hard'];
						difficultiesInput = new UIInputText(textX, textY + 42, 160, diffs.join(', '), 8);
						difficultiesInput.cameras = state.cameras;
						difficultiesInput.forceCase = LOWER_CASE;
						difficultiesInput.onChange = function(old:String, cur:String)
						{
							pack.metadata.playData.difficulties = cur.split(',');
							var dArr:Array<String> = pack.metadata.playData.difficulties;
							for (num => diff in dArr)
								dArr[num] = ImportAll.Paths.formatToSongPath(diff);
							while (dArr.contains(''))
								dArr.remove('');
						};

						var artistTxt:FlxText = new FlxText(artistInput.x, artistInput.y - 15, 100, 'Artist/Composer:');
						artistTxt.cameras = state.cameras;
						var charterTxt:FlxText = new FlxText(charterInput.x, charterInput.y - 15, 100, 'Charter:');
						charterTxt.cameras = state.cameras;
						var difficultiesTxt:FlxText = new FlxText(difficultiesInput.x, difficultiesInput.y - 15, 100, 'Difficulties:');
						difficultiesTxt.cameras = state.cameras;
						state.add(artistTxt);
						state.add(charterTxt);
						state.add(difficultiesTxt);
						state.add(artistInput);
						state.add(charterInput);
						state.add(difficultiesInput);
					}
				));
			});
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  V-Slice to Psych...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.fileDialog.open('chart.json', 'Open a V-Slice Chart file', function()
			{
				var chart:VSliceChartData = cast ImportAll.Json.parse(ctx.fileDialog.data);
				if (chart == null || chart.version == null || chart.notes == null || chart.scrollSpeed == null)
				{
					ctx.showOutput('Error: File loaded is not a valid FNF V-Slice chart.', true);
					return;
				}

				ctx.fileDialog.open('metadata.json', 'Open a V-Slice Metadata file', function()
				{
					var metadata:VSliceMetadataData = cast ImportAll.Json.parse(ctx.fileDialog.data);
					if (metadata == null || metadata.version == null || metadata.playData == null || metadata.songName == null ||
						metadata.playData.difficulties == null || metadata.timeChanges == null || metadata.timeChanges.length < 1)
					{
						ctx.showOutput('Error: File loaded is not a valid FNF V-Slice metadata.', true);
						return;
					}

					try
					{
						var pack:PsychPkg = ImportAll.VSlice.convertToPsych(chart, metadata);
						if (pack.difficulties != null)
						{
							ctx.fileDialog.openDirectory('Save Converted Psych JSONs', function()
							{
								var path:String = ctx.fileDialog.path.replace('\\', '/');
								if (!path.endsWith('/')) path += '/';

								var diffs:Array<String> = metadata.playData.difficulties.copy();
								var defaultDiff:String = ImportAll.Paths.formatToSongPath(ImportAll.Difficulty.getDefault());
								function nextChart()
								{
									while (diffs.length > 0)
									{
										var diffName:String = diffs[0];
										diffs.remove(diffName);
										if (!pack.difficulties.exists(diffName)) continue;

										var diffPostfix:String = (diffName != defaultDiff) ? '-$diffName' : '';
										var chartData:SwagSongData = pack.difficulties.get(diffName);
										var chartName:String = ImportAll.Paths.formatToSongPath(chartData.song) + diffPostfix + '.json';
										ctx.fileManager.overwriteCheck(path + chartName, chartName, ImportAll.PsychJsonPrinter.print(chartData, ['sectionNotes', 'events']), nextChart, true);
										return;
									}

									if (pack.events != null)
									{
										ctx.fileManager.overwriteCheck(path + 'events.json', 'events.json', ImportAll.PsychJsonPrinter.print(pack.events, ['events']), function()
										{
											if (ctx.fileManager.overwriteSavedSomething)
												ctx.showOutput('Files saved successfully to: ${ctx.fileDialog.path}!');
										}, true);
									}
									else if (ctx.fileManager.overwriteSavedSomething)
										ctx.showOutput('Files saved successfully to: ${ctx.fileDialog.path}!');
								}

								ctx.fileManager.overwriteSavedSomething = false;
								nextChart();
							});
						}
						else ctx.showOutput('Error: No difficulties found.');
					}
					catch (e:HxException)
					{
						ctx.showOutput('Error: ${e.message}', true);
						log.error(e.stack);
					}
				});
			});
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Update (Legacy)...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.fileDialog.open(function()
			{
				try
				{
					var filePath:String = ctx.fileDialog.path.replace('\\', '/');
					filePath = filePath.substring(filePath.lastIndexOf('/') + 1, filePath.lastIndexOf('.'));

					var loadedChart:SwagSongData = ImportAll.Song.parseJSON(ctx.fileDialog.data, filePath, '');
					if (loadedChart == null || !Reflect.hasField(loadedChart, 'song'))
					{
						ctx.showOutput('Error: File loaded is not a Psych Engine 0.x.x/FNF 0.2.x.x chart.', true);
						return;
					}

					var fmt:String = loadedChart.format;
					if (fmt == null || fmt.length < 1)
						fmt = loadedChart.format = 'unknown';

					if (!fmt.startsWith('psych_v1'))
					{
						loadedChart.format = 'psych_v1_convert';
						ImportAll.Song.convert(loadedChart);
						File.saveContent(ctx.fileDialog.path, ImportAll.PsychJsonPrinter.print(loadedChart, ['sectionNotes', 'events']));
						ctx.showOutput('Updated "$filePath" from format "$fmt" to "psych_v1" successfully!');
					}
					else ctx.showOutput('Chart is already up-to-date! Format: "$fmt"', true);
				}
				catch (e:HxException)
				{
					ctx.showOutput('Error: ${e.message}', true);
					log.error(e.stack);
				}
			});
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
		#end

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Preview (${(ctx.state.controls.mobileC) ? 'C' : 'F12'})', ctx.songData.openEditorPlayState, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Playtest (${(ctx.state.controls.mobileC) ? 'A' : 'ENTER'})', ctx.songData.goToPlayState, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Exit', function()
		{
			ImportAll.PlayState.chartingMode = false;
			MusicBeatState.switchState(new MasterEditorRef());
			FlxG.sound.playMusic(ImportAll.Paths.music('freakyMenu'));
			FlxG.mouse.visible = false;
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
	}

	function addEditTab():Void
	{
		var tab = ctx.upperBox.getTab('Edit');
		var tab_group = tab.menu;
		var btnX = tab.x - ctx.upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		var btn:UIButton = new UIButton(btnX, btnY, '  Undo', ctx.undoRedo.undo, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Redo', ctx.undoRedo.redo, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Select All', function()
		{
			var sel = ctx.selectedNotes;
			ctx.selectedNotes = ctx.curRenderedNotes.members.copy();
			ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
			ctx.selection.onSelectNote();
			log.info('Selected all rendered notes: ${ctx.selectedNotes.length}');
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if (ChartingState.SHOW_EVENT_COLUMN)
		{
			btnY++;
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Lock Events', btnWid);
			btn.onClick = function()
			{
				ctx.lockedEvents = !ctx.lockedEvents;
				btn.text.text = ctx.lockedEvents ? '  Unlock Events' : '  Lock Events';
				ctx.eventLockOverlay.visible = ctx.lockedEvents;

				if (ctx.selectedNotes.length >= 1)
				{
					var sel = ctx.selectedNotes;
					var onlyNotes = ctx.selectedNotes.filter((note:EditorMetaNote) -> !note.isEvent);
					ctx.selection.resetSelectedNotes();
					ctx.selectedNotes = onlyNotes;
					ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
					if (ctx.selectedNotes.length == 1) ctx.selection.onSelectNote();
				}
				ctx.noteManager.softReloadNotes();
			};
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Autosave Settings...', btnWid);
		btn.onClick = function()
		{
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
			ctx.state.openSubState(new EditorBasePrompt(400, 160, 'Autosave Settings',
				function(state:EditorBasePrompt)
				{
					var closeBtn:UIButton = new UIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
					closeBtn.cameras = state.cameras;
					state.add(closeBtn);

					var checkbox:UICheckBox = null;
					var timeStepper:UINumericStepper = null;

					timeStepper = new UINumericStepper(state.bg.x + 50, state.bg.y + 90, 1, ctx.autoSaveCap, 1, 30, 0);
					timeStepper.onValueChange = function()
					{
						ctx.autoSaveTime = 0;
						checkbox.checked = true;
						ctx.autoSaveCap = ctx.chartEditorSave.data.autoSave = Std.int(timeStepper.value);
					};
					timeStepper.cameras = state.cameras;

					checkbox = new UICheckBox(timeStepper.x + 80, timeStepper.y, 'Enabled', 60, function()
					{
						ctx.autoSaveTime = 0;
						ctx.autoSaveCap = ctx.chartEditorSave.data.autoSave = checkbox.checked ? Std.int(timeStepper.value) : 0;
					});
					checkbox.checked = (ctx.autoSaveCap > 0);
					checkbox.cameras = state.cameras;

					var maxFileStepper:UINumericStepper = new UINumericStepper(checkbox.x + 140, checkbox.y, 1, ctx.backupLimit, 0, 50, 0);
					maxFileStepper.onValueChange = function()
					{
						ctx.autoSaveTime = 0;
						checkbox.checked = true;
						ctx.chartEditorSave.data.backupLimit = ctx.backupLimit = Std.int(maxFileStepper.value);
					};
					maxFileStepper.cameras = state.cameras;

					var txt1:FlxText = new FlxText(timeStepper.x, timeStepper.y - 15, 100, 'Time (in minutes):');
					txt1.cameras = state.cameras;
					var txt2:FlxText = new FlxText(maxFileStepper.x, maxFileStepper.y - 15, 100, 'File Limit:');
					txt2.cameras = state.cameras;

					state.add(txt1);
					state.add(txt2);
					state.add(checkbox);
					state.add(timeStepper);
					state.add(maxFileStepper);
				}
			));
		};
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Clear All Notes', function()
		{
			var func:Void->Void = function()
			{
				ctx.selection.resetSelectedNotes();
				ctx.undoRedo.addUndoAction(DELETE_NOTE, {notes: ctx.notes.copy()});
				ctx.notes = [];
				ctx.sectionManager.loadSection();
			}

			if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Delete all Notes in the song?', func));
			else func();
		}, btnWid);
		btn.normalStyle.bgColor = FlxColor.RED;
		btn.normalStyle.textColor = FlxColor.WHITE;
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		if (ChartingState.SHOW_EVENT_COLUMN)
		{
			btnY += 20;
			var btn:UIButton = new UIButton(btnX, btnY, '  Clear All Events', function()
			{
				var func:Void->Void = function()
				{
					ctx.selection.resetSelectedNotes();
					ctx.undoRedo.addUndoAction(DELETE_NOTE, {events: ctx.events.copy()});
					ctx.events = [];
					ctx.sectionManager.loadSection();
				}

				if (!ctx.panels.ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Delete all Events in the song?', func));
				else func();
			}, btnWid);
			btn.normalStyle.bgColor = FlxColor.RED;
			btn.normalStyle.textColor = FlxColor.WHITE;
			btn.text.alignment = LEFT;
			tab_group.add(btn);
		}
	}

	function addViewTab():Void
	{
		var tab = ctx.upperBox.getTab('View');
		var tab_group = tab.menu;
		var btnX = tab.x - ctx.upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(tab.width);

		if (ctx.chartEditorSave.data.waveformEnabled != null)
			ctx.waveformEnabled = ctx.chartEditorSave.data.waveformEnabled;
		if (ctx.chartEditorSave.data.waveformTarget != null)
			ctx.waveformTarget = ctx.chartEditorSave.data.waveformTarget;
		if (ctx.chartEditorSave.data.waveformColor != null)
			ctx.waveformSprite.color = ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.waveformColor);

		showLastGridButton = new UIButton(btnX, btnY, '', function()
		{
			ctx.showPreviousSection = !ctx.showPreviousSection;
			ctx.arrowGrid.updateGridVisibility();
		}, btnWid);
		showLastGridButton.text.alignment = LEFT;
		tab_group.add(showLastGridButton);

		btnY += 20;
		showNextGridButton = new UIButton(btnX, btnY, '', function()
		{
			ctx.showNextSection = !ctx.showNextSection;
			ctx.arrowGrid.updateGridVisibility();
		}, btnWid);
		showNextGridButton.text.alignment = LEFT;
		tab_group.add(showNextGridButton);

		btnY++;
		btnY += 20;
		noteTypeLabelsButton = new UIButton(btnX, btnY, '', function()
		{
			ctx.showNoteTypeLabels = !ctx.showNoteTypeLabels;
			ctx.arrowGrid.updateGridVisibility();
		}, btnWid);
		noteTypeLabelsButton.text.alignment = LEFT;
		tab_group.add(noteTypeLabelsButton);

		btnY++;
		btnY += 20;
		vortexEditorButton = new UIButton(btnX, btnY, ctx.vortexEnabled ? '  Vortex Editor ON' : '  Vortex Editor OFF', function()
		{
			ctx.vortexEnabled = !ctx.vortexEnabled;
			ctx.chartEditorSave.data.vortex = ctx.vortexEnabled;
			ctx.vortexIndicator.visible = ctx.strumLineNotes.visible = ctx.strumLineNotes.active = ctx.vortexEnabled;
			vortexEditorButton.text.text = ctx.vortexEnabled ? '  Vortex Editor ON' : '  Vortex Editor OFF';

			for (note in ctx.strumLineNotes)
			{
				note.playAnim('static');
				note.resetAnim = 0;
			}
			ctx.prevGridBg.vortexLineEnabled = ctx.gridBg.vortexLineEnabled = ctx.nextGridBg.vortexLineEnabled = ctx.vortexEnabled;
		}, btnWid);
		vortexEditorButton.text.alignment = LEFT;
		tab_group.add(vortexEditorButton);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Waveform...', function()
		{
			ImportAll.ClientPrefs.toggleVolumeKeys(false);
			ctx.state.openSubState(new EditorBasePrompt(320, 200, 'Waveform Settings',
				function(state:EditorBasePrompt)
				{
					ctx.upperBox.isMinimized = true;
					ctx.upperBox.bg.visible = false;

					var closeBtn:UIButton = new UIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
					closeBtn.cameras = state.cameras;
					state.add(closeBtn);

					var check:UICheckBox = new UICheckBox(state.bg.x + 40, state.bg.y + 80, 'Enabled', 60);
					check.onClick = function()
					{
						ctx.chartEditorSave.data.waveformEnabled = ctx.waveformEnabled = check.checked;
						ctx.audio.updateWaveform();
					};
					check.cameras = state.cameras;
					check.checked = ctx.waveformEnabled;
					state.add(check);

					var waveformC:String = '0000FF';
					if (ctx.chartEditorSave.data.waveformColor != null)
						waveformC = ctx.chartEditorSave.data.waveformColor;

					var input:UIInputText = new UIInputText(check.x, check.y + 50, 60, waveformC, 10);
					input.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.waveformColor = cur;
						ctx.waveformSprite.color = ImportAll.CoolUtil.colorFromString(cur);
					};
					input.maxLength = 6;
					input.filterMode = ONLY_HEXADECIMAL;
					input.cameras = state.cameras;
					input.forceCase = UPPER_CASE;

					var options:Array<WaveformTarget> = [INST, PLAYER, OPPONENT];
					var radioGrp:UIRadioGroup = new UIRadioGroup(check.x + 120, check.y, ['Instrumental', 'Main Vocals', 'Opponent Vocals']);
					radioGrp.cameras = state.cameras;
					radioGrp.onClick = function()
					{
						ctx.waveformTarget = ctx.chartEditorSave.data.waveformTarget = options[radioGrp.checked];
						ctx.audio.updateWaveform();
					};
					radioGrp.checked = options.indexOf(ctx.waveformTarget);
					state.add(radioGrp);

					var txt1:FlxText = new FlxText(input.x, input.y - 15, 80, 'Color (Hex):');
					txt1.cameras = state.cameras;
					state.add(txt1);
					state.add(input);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Go to...', function()
		{
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
			ctx.state.openSubState(new EditorBasePrompt(420, 200, 'Go to Time/Section:',
				function(state:EditorBasePrompt)
				{
					var curTime:Float = ImportAll.Conductor.songPosition;
					var currentSec:Int = ctx.curSec;

					var timeStepper:UINumericStepper = new UINumericStepper(state.bg.x + 100, state.bg.y + 90, 1, Math.floor(curTime) / 1000, 0, FlxG.sound.music.length / 1000 - 0.01, 2, 80);
					timeStepper.cameras = state.cameras;
					var sectionStepper:UINumericStepper = new UINumericStepper(timeStepper.x + 160, timeStepper.y, 1, currentSec, 0, ImportAll.PlayState.SONG.notes.length - 1, 0);
					sectionStepper.cameras = state.cameras;

					var txt1:FlxText = new FlxText(timeStepper.x, timeStepper.y - 15, 100, 'Time (in seconds):');
					var txt2:FlxText = new FlxText(sectionStepper.x, sectionStepper.y - 15, 100, 'Section:');
					txt1.cameras = state.cameras;
					txt2.cameras = state.cameras;
					state.add(txt1);
					state.add(txt2);
					state.add(timeStepper);
					state.add(sectionStepper);

					var timeTxt:FlxText = new FlxText(15, state.bg.y + state.bg.height - 75, 230, '', 16);
					timeTxt.alignment = CENTER;
					timeTxt.screenCenter(X);
					timeTxt.cameras = state.cameras;
					state.add(timeTxt);
					function updateTime()
					{
						var tm:String = ImportAll.FlxStringUtil.formatTime(curTime / 1000, true);
						var ln:String = ImportAll.FlxStringUtil.formatTime(FlxG.sound.music.length / 1000, true);
						timeTxt.text = '$tm / $ln';
					}
					updateTime();

					timeStepper.onValueChange = function()
					{
						curTime = timeStepper.value * 1000;
						for (i => time in ctx.cachedSectionTimes)
						{
							if (time <= curTime)
								currentSec = i;
							else break;
						}
						updateTime();
					};
					sectionStepper.onValueChange = function()
					{
						currentSec = Std.int(sectionStepper.value);
						curTime = ctx.cachedSectionTimes[currentSec] + 0.000001;
						updateTime();
					};

					var goBtn:UIButton = new UIButton(0, timeTxt.y + 30, 'Go To', function()
					{
						ctx.curSec = currentSec;
						FlxG.sound.music.time = ImportAll.FlxMath.bound(curTime, 0, FlxG.sound.music.length - 1);
						ctx.sectionManager.loadSection();
						state.close();
					});
					goBtn.cameras = state.cameras;
					goBtn.screenCenter(X);
					goBtn.x -= 60;
					state.add(goBtn);

					var cancelBtn:UIButton = new UIButton(0, goBtn.y, 'Cancel', state.close);
					cancelBtn.cameras = state.cameras;
					cancelBtn.screenCenter(X);
					cancelBtn.x += 60;
					state.add(cancelBtn);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY++;
		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Theme...', function()
		{
			if (!ctx.fileDialog.completed) return;
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;

			ctx.state.openSubState(new EditorBasePrompt(500, 260, 'Chart Editor Theme',
				function(state:EditorBasePrompt)
				{
					var closeBtn:UIButton = new UIButton(state.bg.x + state.bg.width - 40, state.bg.y, 'X', state.close, 40);
					closeBtn.cameras = state.cameras;
					state.add(closeBtn);

					var rowY = 320;
					var bLight:UIButton = new UIButton(0, rowY, 'Light', ctx.arrowGrid.changeTheme.bind(LIGHT));
					bLight.screenCenter(X);
					bLight.x -= 180;
					bLight.cameras = state.cameras;
					state.add(bLight);

					var bDark:UIButton = new UIButton(0, rowY, 'Dark', ctx.arrowGrid.changeTheme.bind(DARK));
					bDark.screenCenter(X);
					bDark.x -= 60;
					bDark.cameras = state.cameras;
					state.add(bDark);

					var bDef:UIButton = new UIButton(0, rowY, 'Default', ctx.arrowGrid.changeTheme.bind(DEFAULT));
					bDef.screenCenter(X);
					bDef.cameras = state.cameras;
					bDef.x += 60;
					state.add(bDef);

					var bVSlice:UIButton = new UIButton(0, rowY, 'V-Slice', ctx.arrowGrid.changeTheme.bind(VSLICE));
					bVSlice.screenCenter(X);
					bVSlice.x += 180;
					bVSlice.cameras = state.cameras;
					state.add(bVSlice);

					rowY += 60;
					var bCustom:UIButton = new UIButton(0, rowY, 'Custom', ctx.arrowGrid.changeTheme.bind(CUSTOM));
					bCustom.screenCenter(X);
					bCustom.x -= 180;
					bCustom.cameras = state.cameras;
					state.add(bCustom);

					var customBgC:String = '303030';
					if (ctx.chartEditorSave.data.customBgColor != null)
						customBgC = ctx.chartEditorSave.data.customBgColor;

					var inpBg:UIInputText = new UIInputText(0, rowY, 80, customBgC, 10);
					inpBg.maxLength = 6;
					inpBg.filterMode = ONLY_HEXADECIMAL;
					inpBg.forceCase = UPPER_CASE;
					inpBg.screenCenter(X);
					inpBg.x -= 60;
					inpBg.cameras = state.cameras;
					inpBg.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.customBgColor = cur;
						ctx.arrowGrid.changeTheme(CUSTOM);
					};

					var txtBg:FlxText = new FlxText(inpBg.x, inpBg.y - 15, 120, 'BG Color:');
					txtBg.cameras = state.cameras;
					state.add(txtBg);
					state.add(inpBg);

					var customGridC:Array<String> = ['DFDFDF', 'BFBFBF'];
					if (ctx.chartEditorSave.data.customGridColors != null && ctx.chartEditorSave.data.customGridColors.length > 1)
						customGridC = ctx.chartEditorSave.data.customGridColors;

					var inpG0:UIInputText = new UIInputText(0, rowY, 80, customGridC[0], 10);
					inpG0.maxLength = 6;
					inpG0.filterMode = ONLY_HEXADECIMAL;
					inpG0.forceCase = UPPER_CASE;
					inpG0.screenCenter(X);
					inpG0.x += 60;
					inpG0.cameras = state.cameras;
					inpG0.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.customGridColors[0] = cur;
						ctx.arrowGrid.changeTheme(CUSTOM);
					};

					var txtGrid:FlxText = new FlxText(inpG0.x, inpG0.y - 15, 120, 'Grid Colors:');
					txtGrid.cameras = state.cameras;
					state.add(txtGrid);
					state.add(inpG0);

					var inpG1:UIInputText = new UIInputText(0, rowY + 30, 80, customGridC[1], 10);
					inpG1.maxLength = 6;
					inpG1.filterMode = ONLY_HEXADECIMAL;
					inpG1.forceCase = UPPER_CASE;
					inpG1.screenCenter(X);
					inpG1.x += 60;
					inpG1.cameras = state.cameras;
					inpG1.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.customGridColors[1] = cur;
						ctx.arrowGrid.changeTheme(CUSTOM);
					};
					state.add(inpG1);

					var customGridOtherC:Array<String> = ['5F5F5F', '4A4A4A'];
					if (ctx.chartEditorSave.data.customNextGridColors != null && ctx.chartEditorSave.data.customNextGridColors.length > 1)
						customGridOtherC = ctx.chartEditorSave.data.customNextGridColors;

					var inpNG0:UIInputText = new UIInputText(0, rowY, 80, customGridOtherC[0], 10);
					inpNG0.maxLength = 6;
					inpNG0.filterMode = ONLY_HEXADECIMAL;
					inpNG0.forceCase = UPPER_CASE;
					inpNG0.screenCenter(X);
					inpNG0.x += 180;
					inpNG0.cameras = state.cameras;
					inpNG0.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.customNextGridColors[0] = cur;
						ctx.arrowGrid.changeTheme(CUSTOM);
					};

					var txtNextGrid:FlxText = new FlxText(inpNG0.x, inpNG0.y - 15, 120, 'Next Grid Colors:');
					txtNextGrid.cameras = state.cameras;
					state.add(txtNextGrid);
					state.add(inpNG0);

					var inpNG1:UIInputText = new UIInputText(0, rowY + 30, 80, customGridOtherC[1], 10);
					inpNG1.maxLength = 6;
					inpNG1.filterMode = ONLY_HEXADECIMAL;
					inpNG1.forceCase = UPPER_CASE;
					inpNG1.screenCenter(X);
					inpNG1.x += 180;
					inpNG1.cameras = state.cameras;
					inpNG1.onChange = function(old:String, cur:String)
					{
						ctx.chartEditorSave.data.customNextGridColors[1] = cur;
						ctx.arrowGrid.changeTheme(CUSTOM);
					};
					state.add(inpNG1);
				}
			));
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);

		btnY += 20;
		var btn:UIButton = new UIButton(btnX, btnY, '  Reset UI Boxes', function()
		{
			ctx.mainBox.setPosition(ctx.mainBoxPosition.x, ctx.mainBoxPosition.y);
			ctx.infoBox.setPosition(ctx.infoBoxPosition.x, ctx.infoBoxPosition.y);
			ctx.state.UIEvent(UIBox.DROP_EVENT, btn);
		}, btnWid);
		btn.text.alignment = LEFT;
		tab_group.add(btn);
	}

	function addMusicTab():Void
	{
		var tab = ctx.upperBox.getTab('Music');
		var tab_group = tab.menu;
		var btnX = tab.x - ctx.upperBox.x;
		var btnY = 1;
		var btnWid = Std.int(Math.max(tab.width, 180));

		if (ctx.chartEditorSave.data.editorBgEnabled != null)
			ctx.audio.editorBgEnabled = ctx.chartEditorSave.data.editorBgEnabled;
		if (ctx.chartEditorSave.data.editorBgVolume != null)
			ctx.audio.editorBgVolume = ctx.chartEditorSave.data.editorBgVolume;
		if (ctx.chartEditorSave.data.editorBgShuffle != null)
			ctx.audio.editorBgShuffle = ctx.chartEditorSave.data.editorBgShuffle;

		ctx.audio.editorBgPlaylist = ImportAll.FreakyMusic.scanAllTracks();

		editorBgStatusText = new FlxText(btnX + 4, btnY + 2, btnWid - 8, 'No tracks');
		editorBgStatusText.visible = false;
		tab_group.add(editorBgStatusText);

		var stopBtn:UIButton = new UIButton(btnX, btnY, '  Stop / Mute BG', function()
		{
			ctx.audio.editorBgEnabled = false;
			if (ctx.audio.editorBgMusic != null) ctx.audio.editorBgMusic.pause();
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
		}, btnWid);
		stopBtn.text.alignment = LEFT;
		tab_group.add(stopBtn);

		if (ctx.audio.editorBgPlaylist.length < 1)
		{
			btnY += 21;
			var emptyBtn:UIButton = new UIButton(btnX, btnY, '  (No tracks found)', null, btnWid);
			emptyBtn.text.alignment = LEFT;
			tab_group.add(emptyBtn);
		}
		else
		{
			for (i in 0...ctx.audio.editorBgPlaylist.length)
			{
				btnY += 20;
				var trackIdx:Int = i;
				var trackName:String = ctx.audio.formatEditorBgTrackName(ctx.audio.editorBgPlaylist[trackIdx]);
				var trackBtn:UIButton = new UIButton(btnX, btnY, '  $trackName', function()
				{
					ctx.audio.editorBgEnabled = true;
					ctx.audio.playEditorBgTrackAt(trackIdx, true);
					ctx.upperBox.isMinimized = true;
					ctx.upperBox.bg.visible = false;
				}, btnWid);
				trackBtn.text.alignment = LEFT;
				tab_group.add(trackBtn);
			}
		}

		btnY += 21;
		var rescanBtn:UIButton = new UIButton(btnX, btnY, '  Rescan Tracks', function()
		{
			ctx.audio.editorBgPlaylist = ImportAll.FreakyMusic.scanAllTracks();
			ctx.showOutput('Found ${ctx.audio.editorBgPlaylist.length} track(s) in freaky-musics/');
			ctx.upperBox.isMinimized = true;
			ctx.upperBox.bg.visible = false;
		}, btnWid);
		rescanBtn.text.alignment = LEFT;
		tab_group.add(rescanBtn);
	}
}