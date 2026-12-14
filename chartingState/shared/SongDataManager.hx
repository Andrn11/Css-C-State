package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages SwagSong initialization, serialization into sectionNotes/events,
 * character icon/vocal resolution, layer draw order, and state transitions to PlayState/OsuPlayState.
 */
class SongDataManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('SongDataManager');

	private var _lastSec:Int = -1;
	private var _lastGfSection:Null<Bool> = null;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function openNewChart():Void
	{
		var song:SwagSongData = {
			song: 'Test',
			notes: [],
			events: [],
			bpm: 150,
			needsVoices: true,
			speed: 1,
			offset: 0,

			player1: 'bf',
			player2: 'dad',
			gfVersion: 'gf',
			stage: 'stage',
			format: 'FazChart_V2',
			mania: 4,
			ChartType: 'Psych-Slice',
			approachSpeed: 1000
		};
		ImportAll.Song.chartPath = null;
		loadChart(song);
		log.info('Initialized new default FazChart_V2 song');
	}

	public function loadChart(song:SwagSongData):Void
	{
		ImportAll.PlayState.SONG = song;
		ctx.chartTypeMode = (ImportAll.PlayState.SONG != null && ImportAll.PlayState.SONG.ChartType == 'Osu-Slice') ? 'Osu-Slice' : 'Psych-Slice';
		ctx.lineCharMode = 0;
		ImportAll.StageData.loadDirectory(ImportAll.PlayState.SONG);
		ImportAll.Conductor.bpm = ImportAll.PlayState.SONG.bpm;
		log.info('Loaded chart "${song.song}" (BPM=${song.bpm}, ChartType=${ctx.chartTypeMode})');
	}

	public function prepareReload():Void
	{
		updateJsonData();
		ctx.audio.loadMusic();
		ctx.noteManager.reloadNotes();
		onChartLoaded();
		updateHeads(true);

		ctx.autoSaveTime = 0;
		ImportAll.Conductor.songPosition = 0;
		if (FlxG.sound.music != null) FlxG.sound.music.time = 0;
		ctx.curSec = 0;
		ctx.sectionManager.loadSection();
		ctx.forceDataUpdate = true;
	}

	public function onChartLoaded():Void
	{
		if (ImportAll.PlayState.SONG == null) return;

		if (ctx.panels != null)
			ctx.panels.syncChartUI();

		ctx.arrowGrid.rebuildGridLayout();
		initCharOrder();
		if (ctx.panels != null)
		{
			ctx.panels.refreshLayoutList();
			ctx.panels.refreshChartScriptCheckboxes();
		}
	}

	public function updateChartData():Void
	{
		if (ImportAll.PlayState.SONG == null || ImportAll.PlayState.SONG.notes == null || ImportAll.PlayState.SONG.notes.length < 1)
			return;

		for (secNum => section in ImportAll.PlayState.SONG.notes)
			if (section != null)
				section.sectionNotes = [];

		ctx.notes.sort(ImportAll.PlayState.sortByTime);
		var maxSecIdx:Int = ImportAll.PlayState.SONG.notes.length - 1;
		var noteSec:Int = 0;

		for (num => note in ctx.notes)
		{
			if (note == null || note.songData == null) continue;

			while (noteSec < maxSecIdx && (noteSec + 1) < ctx.cachedSectionTimes.length && ctx.cachedSectionTimes[noteSec + 1] <= note.strumTime)
			{
				noteSec++;
			}

			if (ImportAll.PlayState.SONG.notes[noteSec] != null)
				ImportAll.PlayState.SONG.notes[noteSec].sectionNotes.push(note.songData);
		}

		ctx.events.sort(ImportAll.PlayState.sortByTime);
		ImportAll.PlayState.SONG.events = [];
		for (event in ctx.events)
			ImportAll.PlayState.SONG.events.push(event.songData);
	}

	public function updateJsonData():Void
	{
		for (i in 1...ChartingState.GRID_PLAYERS + 1)
		{
			var data:CharFile = loadCharacterFile(Reflect.field(ImportAll.PlayState.SONG, 'player$i'));
			Reflect.setField(ctx.characterData, 'iconP$i', data != null && data.healthicon != null ? data.healthicon : 'face');
			Reflect.setField(ctx.characterData, 'vocalsP$i', data != null && data.vocals_file != null ? data.vocals_file : '');
		}
	}

	public function loadCharacterFile(char:String):CharFile
	{
		if (char != null)
		{
			try
			{
				var path:String = ImportAll.Paths.getPath('characters/' + char + '.json', TEXT);
				var unparsedJson = ImportAll.NativeFileSystem.getContent(path);
				return cast ImportAll.Json.parse(unparsedJson);
			}
			catch (e:Dynamic)
			{
				log.warn('Could not load character JSON for "$char": $e');
			}
		}
		return null;
	}

	public function updateHeads(ignoreCheck:Bool = false):Void
	{
		var curSecData:SwagSectionData = ImportAll.PlayState.SONG.notes[ctx.curSec];
		var isGfSection:Bool = (curSecData != null && curSecData.gfSection == true);
		if (_lastGfSection == isGfSection && _lastSec == ctx.curSec && !ignoreCheck) return;

		for (i in 0...ChartingState.GRID_PLAYERS)
		{
			var icon:HealthIconObject = ctx.icons[i];
			var iconName:String = Reflect.field(ctx.characterData, 'iconP${icon.ID}');
			icon.changeIcon(iconName);
		}

		if (ctx.icons.length > 1)
		{
			var iconP1:HealthIconObject = ctx.icons[0];
			var iconP2:HealthIconObject = ctx.icons[1];
			var mustHitSection:Bool = (curSecData != null && curSecData.mustHitSection == true);
			if (isGfSection)
			{
				if (mustHitSection)
					iconP1.changeIcon('gf');
				else
					iconP2.changeIcon('gf');
			}

			if (ChartMode.isOsu(ctx))
			{
				if (ctx.lineCharMode == 0)
					ctx.mustHitIndicator.x = iconP1.x + iconP1.width / 2;
				else
					ctx.mustHitIndicator.x = iconP2.x + iconP2.width / 2;
			}
			else if (ctx.maniaCount > 4 && ctx.lineCharMode != 2)
			{
				var visibleIcon:HealthIconObject = (ctx.lineCharMode == 0) ? iconP1 : iconP2;
				ctx.mustHitIndicator.x = visibleIcon.x + visibleIcon.width / 2;
			}
			else
			{
				if (mustHitSection)
					ctx.mustHitIndicator.x = iconP1.x + iconP1.width / 2;
				else
					ctx.mustHitIndicator.x = iconP2.x + iconP2.width / 2;
			}
		}
		_lastGfSection = isGfSection;
		_lastSec = ctx.curSec;
	}

	public function getDefaultCharOrder():Array<String>
	{
		var order:Array<String> = ['gf'];
		for (i in 1...8)
			if (Reflect.field(ImportAll.PlayState.SONG, 'extra' + i + '_inFront') != true)
				order.push('extra$i');
		order.push('dad');
		order.push('bf');
		for (i in 1...8)
			if (Reflect.field(ImportAll.PlayState.SONG, 'extra' + i + '_inFront') == true)
				order.push('extra$i');
		return order;
	}

	public function initCharOrder():Void
	{
		if (ImportAll.PlayState.SONG == null) return;
		var defOrder:Array<String> = getDefaultCharOrder();
		if (ImportAll.PlayState.SONG.charOrder == null || ImportAll.PlayState.SONG.charOrder.length < 1)
			ImportAll.PlayState.SONG.charOrder = defOrder;
		else
		{
			for (slot in defOrder)
				if (!ImportAll.PlayState.SONG.charOrder.contains(slot))
					ImportAll.PlayState.SONG.charOrder.push(slot);
		}
	}

	public function getSlotDisplayName(slot:String):String
	{
		if (ImportAll.PlayState.SONG == null) return slot;
		return switch (slot)
		{
			case 'gf': 'GF (${ImportAll.PlayState.SONG.gfVersion})';
			case 'dad': 'Opponent (${ImportAll.PlayState.SONG.player2})';
			case 'bf': 'Player (${ImportAll.PlayState.SONG.player1})';
			default:
				var charName:String = Reflect.field(ImportAll.PlayState.SONG, slot);
				(charName != null && charName.trim() != '') ? '$slot ($charName)' : '$slot (empty)';
		};
	}

	public function moveCharLayer(index:Int, dir:Int):Void
	{
		initCharOrder();
		var target:Int = index + dir;
		if (target < 0 || target >= ImportAll.PlayState.SONG.charOrder.length) return;

		var temp:String = ImportAll.PlayState.SONG.charOrder[index];
		ImportAll.PlayState.SONG.charOrder[index] = ImportAll.PlayState.SONG.charOrder[target];
		ImportAll.PlayState.SONG.charOrder[target] = temp;
		if (ctx.panels != null) ctx.panels.refreshLayoutList();
	}

	public function openEditorPlayState():Void
	{
		if (FlxG.sound.music == null)
		{
			ctx.showOutput('Load a valid song to preview!', true);
			return;
		}
		ctx.audio.setSongPlaying(false);
		if (ctx.audio.editorBgMusic != null) ctx.audio.editorBgMusic.pause();
		ctx.chartEditorSave.flush();

		log.info('Opening EditorPlayState preview');
		ctx.state.openSubState(new EditorPlaySubState(cast ctx.notes, [ctx.audio.vocals, ctx.audio.opponentVocals]));
		ctx.upperBox.isMinimized = true;
		ctx.upperBox.visible = ctx.mainBox.visible = ctx.infoBox.visible = false;
	}

	public function goToPlayState():Void
	{
		ctx.state.persistentUpdate = false;
		FlxG.mouse.visible = false;
		ctx.chartEditorSave.flush();

		var pressed_SHIFT = FlxG.keys.pressed.SHIFT;
		#if TOUCH_CONTROLS_ALLOWED
		pressed_SHIFT = pressed_SHIFT || ctx.state.touchPad.buttonY.pressed;
		#end

		ctx.audio.setSongPlaying(false);
		if (ctx.audio.editorBgMusic != null) ctx.audio.editorBgMusic.stop();
		updateChartData();
		ImportAll.StageData.loadDirectory(ImportAll.PlayState.SONG);
		ImportAll.PlayState.altInstrumentals = null;
		if (pressed_SHIFT) ImportAll.PlayState.startOnTime = FlxG.sound.music.time;

		if (ChartMode.isOsu(ctx))
		{
			log.info('Playtesting chart in OsuPlayState');
			ImportAll.LoadingState.loadAndSwitchState(new OsuPlayStateRef());
		}
		else
		{
			log.info('Playtesting chart in PlayState');
			ImportAll.LoadingState.loadAndSwitchState(new PlayStateRef());
		}
		ImportAll.ClientPrefs.toggleVolumeKeys(true);
	}
}