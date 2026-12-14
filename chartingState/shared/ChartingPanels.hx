package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Builds and manages all 10 tabs of mainBox (Charting, Data, Events, Note, Section,
 * Song, Layout, Meta, Tools, Script) plus Comic Sans UI styling and .hx script generation.
 */
class ChartingPanels
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartingPanels');

	// Charting Tab
	public var playbackSlider:UISlider;
	public var mouseSnapCheckBox:UICheckBox;
	public var ignoreProgressCheckBox:UICheckBox;
	public var hitsoundPlayerStepper:UINumericStepper;
	public var hitsoundOpponentStepper:UINumericStepper;
	public var metronomeStepper:UINumericStepper;
	public var instVolumeStepper:UINumericStepper;
	public var instMuteCheckBox:UICheckBox;
	public var playerVolumeStepper:UINumericStepper;
	public var playerMuteCheckBox:UICheckBox;
	public var opponentVolumeStepper:UINumericStepper;
	public var opponentMuteCheckBox:UICheckBox;

	// Data Tab
	public var gameOverCharDropDown:UIDropDownMenu;
	public var gameOverSndInputText:UIInputText;
	public var gameOverLoopInputText:UIInputText;
	public var gameOverRetryInputText:UIInputText;
	public var noRGBCheckBox:UICheckBox;
	public var noteTextureInputText:UIInputText;
	public var noteSplashesInputText:UIInputText;

	// Events Tab
	public var eventDropDown:UIDropDownMenu;
	public var value1InputText:UIInputText;
	public var value2InputText:UIInputText;
	public var selectedEventText:FlxText;
	public var eventDescriptionText:FlxText;

	// Note Tab
	public var susLengthLastVal:Float = 0;
	public var susLengthStepper:UINumericStepper;
	public var strumTimeStepper:UINumericStepper;
	public var noteTypeDropDown:UIDropDownMenu;
	public var osuNoteKindButton:UIButton;
	public var osuCurveAngleLabelTxt:FlxText;
	public var osuCurveAngleStepper:UINumericStepper;

	// Section Tab
	public var mustHitCheckBox:UICheckBox;
	public var gfSectionCheckBox:UICheckBox;
	public var altAnimSectionCheckBox:UICheckBox;
	public var extra1SectionCheckBox:UICheckBox;
	public var extra2SectionCheckBox:UICheckBox;
	public var extra3SectionCheckBox:UICheckBox;
	public var extra4SectionCheckBox:UICheckBox;
	public var extra5SectionCheckBox:UICheckBox;
	public var extra6SectionCheckBox:UICheckBox;
	public var extra7SectionCheckBox:UICheckBox;
	public var sectionSubtitleInput:UIInputText;
	public var changeBpmCheckBox:UICheckBox;
	public var changeBpmStepper:UINumericStepper;
	public var beatsPerSecStepper:UINumericStepper;

	// Song Tab
	public var songNameInputText:UIInputText;
	public var allowVocalsCheckBox:UICheckBox;
	public var bpmStepper:UINumericStepper;
	public var scrollSpeedStepper:UINumericStepper;
	public var audioOffsetStepper:UINumericStepper;
	public var stageDropDown:UIDropDownMenu;
	public var playerDropDown:UIDropDownMenu;
	public var opponentDropDown:UIDropDownMenu;
	public var girlfriendDropDown:UIDropDownMenu;
	public var extra1DropDown:UIDropDownMenu;
	public var extra2DropDown:UIDropDownMenu;
	public var extra3DropDown:UIDropDownMenu;
	public var extra4DropDown:UIDropDownMenu;
	public var extra5DropDown:UIDropDownMenu;
	public var extra6DropDown:UIDropDownMenu;
	public var extra7DropDown:UIDropDownMenu;
	public var lineCharButton:UIButton;
	public var maniaButton:UIButton;
	public var maniaLabelTxt:FlxText;
	public var chartTypeButton:UIButton;
	public var osuApproachLabelTxt:FlxText;
	public var osuApproachStepper:UINumericStepper;

	// Layout Tab
	public var layoutRows:Array<{label:FlxText, upBtn:UIButton, downBtn:UIButton}> = [];

	// Meta Tab
	public var ratingInput:UINumericStepper;
	public var prevStartInput:UINumericStepper;
	public var prevEndInput:UINumericStepper;
	public var characterName:UIInputText;
	public var chk_allowNew:UICheckBox;
	public var chk_hasErect:UICheckBox;
	public var txt_altInstSong:UIInputText;
	public var txt_weekName:UIInputText;
	public var albumName:UIInputText;
	public var exportMetadataBtn:UIButton;
	public var maxTime:Float = 0.0;

	// Tools Tab
	public var chkScriptFazCam:UICheckBox;
	public var chkScriptMoreNote:UICheckBox;
	public var chkScriptWindowGo:UICheckBox;
	public var chkScriptFazHub:UICheckBox;
	public var chkScriptFazHook:UICheckBox;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function buildAllTabs():Void
	{
		addChartingTab();
		addDataTab();
		addEventsTab();
		addNoteTab();
		addSectionTab();
		addSongTab();
		addLayoutTab();
		addMetadataTab();
		addToolsTab();
		ctx.scriptEditor.addScriptingTab();
		log.info('Built all 10 mainBox tabs');
	}

	public function populateCharacterAndStageLists():Void
	{
		var gameOverCharacters:Array<String> = ctx.fileManager.loadFileList('characters/', 'data/characterList.txt');
		var characterList:Array<String> = gameOverCharacters.filter((name:String) -> (!name.endsWith('-dead') && !name.endsWith('-death')));
		playerDropDown.list = characterList;
		opponentDropDown.list = characterList;
		girlfriendDropDown.list = characterList;

		var extraList:Array<String> = characterList.copy();
		extraList.insert(0, '');
		extra1DropDown.list = extraList;
		extra2DropDown.list = extraList;
		extra3DropDown.list = extraList;
		extra4DropDown.list = extraList;
		extra5DropDown.list = extraList;
		extra6DropDown.list = extraList;
		extra7DropDown.list = extraList;

		gameOverCharacters.insert(0, '');
		gameOverCharacters.sort(function(a:String, b:String)
		{
			if ((a == '' || a.endsWith('-dead') || a.endsWith('-death')) && !(b == '' || b.endsWith('-dead') || b.endsWith('-death'))) return -1;
			return 0;
		});
		gameOverCharDropDown.list = gameOverCharacters;

		stageDropDown.list = ctx.fileManager.loadFileList('stages/', 'data/stageList.txt');
		log.info('Populated character (${characterList.length}) and stage (${stageDropDown.list.length}) dropdown lists');
	}

	public function syncChartUI():Void
	{
		var song:SwagSongData = ImportAll.PlayState.SONG;
		if (song == null) return;

		songNameInputText.text = song.song;
		allowVocalsCheckBox.checked = (song.needsVoices != false);

		bpmStepper.value = song.bpm;
		scrollSpeedStepper.value = song.speed;
		audioOffsetStepper.value = Reflect.hasField(song, 'offset') ? song.offset : 0;
		ImportAll.Conductor.offset = audioOffsetStepper.value;

		playerDropDown.selectedLabel = song.player1;
		opponentDropDown.selectedLabel = song.player2;
		girlfriendDropDown.selectedLabel = song.gfVersion;
		stageDropDown.selectedLabel = song.stage;
		extra1DropDown.selectedLabel = song.extra1 != null ? song.extra1 : '';
		extra2DropDown.selectedLabel = song.extra2 != null ? song.extra2 : '';
		extra3DropDown.selectedLabel = song.extra3 != null ? song.extra3 : '';
		extra4DropDown.selectedLabel = song.extra4 != null ? song.extra4 : '';
		extra5DropDown.selectedLabel = song.extra5 != null ? song.extra5 : '';
		extra6DropDown.selectedLabel = song.extra6 != null ? song.extra6 : '';
		extra7DropDown.selectedLabel = song.extra7 != null ? song.extra7 : '';
		ImportAll.StageData.loadDirectory(song);

		gameOverCharDropDown.selectedLabel = song.gameOverChar;
		gameOverSndInputText.text = song.gameOverSound;
		gameOverLoopInputText.text = song.gameOverLoop;
		gameOverRetryInputText.text = song.gameOverEnd;

		noRGBCheckBox.checked = (song.disableNoteRGB == true);

		noteTextureInputText.text = song.arrowSkin;
		noteSplashesInputText.text = song.splashSkin;

		ctx.chartTypeMode = (song.ChartType != null && song.ChartType == 'Osu-Slice') ? 'Osu-Slice' : 'Psych-Slice';
		song.ChartType = ctx.chartTypeMode;
		if (song.approachSpeed == null || song.approachSpeed <= 0)
			song.approachSpeed = 1000;
		if (osuApproachStepper != null)
			osuApproachStepper.value = song.approachSpeed;
		if (chartTypeButton != null)
			chartTypeButton.text.text = 'ChartType: ${ctx.chartTypeMode}';
		if (maniaButton != null)
			maniaButton.text.text = 'Mania: ${ctx.mania.getActiveMania()}K (Click +/-)';
	}

	public function syncModeControlsVisibility():Void
	{
		var osuActive:Bool = ChartMode.isOsu(ctx);
		if (maniaButton != null)
			maniaButton.visible = maniaButton.active = !osuActive;
		if (maniaLabelTxt != null)
			maniaLabelTxt.visible = !osuActive;
		if (osuApproachStepper != null)
			osuApproachStepper.visible = osuApproachStepper.active = osuActive;
		if (osuApproachLabelTxt != null)
			osuApproachLabelTxt.visible = osuActive;
		if (osuNoteKindButton != null)
			osuNoteKindButton.visible = osuNoteKindButton.active = osuActive;
		if (osuCurveAngleStepper != null)
			osuCurveAngleStepper.visible = osuCurveAngleStepper.active = osuActive;
		if (osuCurveAngleLabelTxt != null)
			osuCurveAngleLabelTxt.visible = osuActive;

		if (lineCharButton != null)
		{
			if (osuActive)
			{
				if (ctx.lineCharMode > 1) ctx.lineCharMode = 0;
				lineCharButton.visible = lineCharButton.active = true;
				lineCharButton.text.text = (ctx.lineCharMode == 0)
					? 'Osu View: Player (12x6 Circles)'
					: 'Osu View: Opponent (4K Arrows)';
			}
			else
			{
				lineCharButton.visible = lineCharButton.active = (ctx.maniaCount > 4);
				lineCharButton.text.text = switch (ctx.lineCharMode)
				{
					case 0: 'Line Char: Player (${ctx.maniaCount}K)';
					case 1: 'Line Char: Opponent (4K)';
					default: 'Line Char: Both (4+4)';
				};
			}
		}
	}

	public function syncSectionUI(sec:SwagSectionData):Void
	{
		if (sec == null) return;
		var dynList:Array<String> = sec.dynamicChars != null ? sec.dynamicChars : [];
		mustHitCheckBox.checked = sec.mustHitSection;
		gfSectionCheckBox.checked = (sec.gfSection == true || dynList.contains('gf'));
		altAnimSectionCheckBox.checked = sec.altAnim;
		extra1SectionCheckBox.checked = (sec.extra1Section == true || dynList.contains('extra1'));
		extra2SectionCheckBox.checked = (sec.extra2Section == true || dynList.contains('extra2'));
		extra3SectionCheckBox.checked = (sec.extra3Section == true || dynList.contains('extra3'));
		extra4SectionCheckBox.checked = (sec.extra4Section == true || dynList.contains('extra4'));
		extra5SectionCheckBox.checked = (sec.extra5Section == true || dynList.contains('extra5'));
		extra6SectionCheckBox.checked = (sec.extra6Section == true || dynList.contains('extra6'));
		extra7SectionCheckBox.checked = (sec.extra7Section == true || dynList.contains('extra7'));
		if (sectionSubtitleInput != null)
			sectionSubtitleInput.text = sec.subtitle != null ? sec.subtitle : '';
		changeBpmCheckBox.checked = sec.changeBPM;
		changeBpmStepper.value = ImportAll.Conductor.bpm;
		beatsPerSecStepper.value = sec.sectionBeats;

		strumTimeStepper.step = ImportAll.Conductor.stepCrochet;
		susLengthStepper.step = ctx.cachedSectionCrochets[ctx.curSec] / 4 / 2;
		susLengthStepper.max = susLengthStepper.step * 128;
		if (ctx.selectedNotes.length > 1) susLengthStepper.min = -susLengthStepper.max;
		else susLengthStepper.min = 0;
	}

	public function loadMetadata():Void
	{
		var songMetadata = ImportAll.FreeplayMeta.getMeta(ImportAll.PlayState.SONG.song);
		ratingInput.value = songMetadata.songRating;
		var musicLenSec:Float = (FlxG.sound.music != null) ? (FlxG.sound.music.length / 1000) : 1;
		prevStartInput.value = ImportAll.FlxMath.remapToRange(songMetadata.freeplayPrevStart, 0, songMetadata.freeplaySongLength, 0, musicLenSec);
		prevEndInput.value = ImportAll.FlxMath.remapToRange(songMetadata.freeplayPrevEnd, 0, songMetadata.freeplaySongLength, 0, musicLenSec);
		characterName.text = songMetadata.freeplayCharacter;
		chk_allowNew.checked = songMetadata.allowNewTag;
		chk_hasErect.checked = songMetadata.allowErectVariants;
		txt_weekName.text = songMetadata.freeplayWeekName;
		txt_altInstSong.text = songMetadata.altInstrumentalSongs;
		albumName.text = songMetadata.albumId;
		log.info('Loaded Freeplay metadata for song "${ImportAll.PlayState.SONG.song}"');
	}

	public function reloadNotesDropdowns():Void
	{
		if (eventDropDown != null)
		{
			ctx.eventsList = [];
			var eventFiles:Array<String> = ctx.fileManager.loadFileList('custom_events/', ['.txt']);
			for (file in eventFiles)
			{
				var desc:String = ImportAll.Paths.getTextFromFile('custom_events/$file.txt');
				ctx.eventsList.push([file, desc]);
			}

			for (id => event in ChartingState.defaultEvents)
				if (!ctx.eventsList.contains(event))
					ctx.eventsList.insert(id, event);

			var displayEventsList:Array<String> = [];
			for (id => data in ctx.eventsList)
			{
				if (id > 0)
					displayEventsList[id] = '$id. ${data[0]}';
				else
					displayEventsList.push('');
			}

			var lastSelected:String = eventDropDown.selectedLabel;
			eventDropDown.list = displayEventsList;
			eventDropDown.selectedLabel = lastSelected;
		}

		if (noteTypeDropDown != null)
		{
			var exts:Array<String> = ['.txt'];
			#if LUA_ALLOWED exts.push('.lua'); #end
			#if HSCRIPT_ALLOWED exts.push('.hx'); #end
			ctx.noteTypes = ctx.fileManager.loadFileList('custom_notetypes/', exts);
			for (id => noteType in ImportAll.Note.defaultNoteTypes)
				if (!ctx.noteTypes.contains(noteType))
					ctx.noteTypes.insert(id, noteType);

			for (slot in ['extra1', 'extra2', 'extra3', 'extra4', 'extra5', 'extra6', 'extra7'])
				if (!ctx.noteTypes.contains(slot))
					ctx.noteTypes.push(slot);

			if (ImportAll.Song.chartPath != null && ImportAll.Song.chartPath.length > 0)
			{
				var parentFolder:String = ImportAll.Song.chartPath.replace('\\', '/');
				parentFolder = parentFolder.substr(0, ImportAll.Song.chartPath.lastIndexOf('/') + 1);
				var notetypeFile:Array<String> = ImportAll.CoolUtil.coolTextFile(parentFolder + 'notetypes.txt');
				if (notetypeFile.length > 0)
				{
					for (ntTyp in notetypeFile)
					{
						var name:String = ntTyp.trim();
						if (!ctx.noteTypes.contains(name))
							ctx.noteTypes.push(name);
					}
				}
			}

			var displayNoteTypes:Array<String> = ctx.noteTypes.copy();
			for (id => key in displayNoteTypes)
			{
				if (id == 0) continue;
				displayNoteTypes[id] = '$id. $key';
			}

			var lastSelected:String = noteTypeDropDown.selectedLabel;
			noteTypeDropDown.list = displayNoteTypes;
			noteTypeDropDown.selectedLabel = lastSelected;
		}
	}

	function addChartingTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Charting').menu;
		var objX = 10;
		var objY = 10;

		var txt = new FlxText(objX, objY, 280, "Any options here won't actually affect gameplay!");
		txt.alignment = CENTER;
		tab_group.add(txt);

		objY += 25;
		playbackSlider = new UISlider(50, objY, function(v:Float) ctx.audio.setPitch(ctx.audio.playbackRate = v), 1, 0.1, 5.0, 200);
		playbackSlider.label = 'Playback Rate';

		objY += 60;
		mouseSnapCheckBox = new UICheckBox(objX, objY, 'Mouse Scroll Snap', 100, function() ctx.chartEditorSave.data.mouseScrollSnap = mouseSnapCheckBox.checked);
		mouseSnapCheckBox.checked = ctx.chartEditorSave.data.mouseScrollSnap;

		ignoreProgressCheckBox = new UICheckBox(objX + 150, objY, 'Ignore Progress Warnings', 100, function() ctx.chartEditorSave.data.ignoreProgressWarns = ignoreProgressCheckBox.checked);
		ignoreProgressCheckBox.checked = ctx.chartEditorSave.data.ignoreProgressWarns;

		objY += 50;
		hitsoundPlayerStepper = new UINumericStepper(objX, objY, 0.2, 0, 0, 1, 1);
		hitsoundOpponentStepper = new UINumericStepper(objX + 100, objY, 0.2, 0, 0, 1, 1);
		metronomeStepper = new UINumericStepper(objX + 200, objY, 0.2, 0, 0, 1, 1);

		objY += 50;
		instVolumeStepper = new UINumericStepper(objX, objY, 0.1, 0.6, 0, 1, 1);
		instVolumeStepper.onValueChange = ctx.audio.updateAudioVolume;
		playerVolumeStepper = new UINumericStepper(objX + 100, objY, 0.1, 1, 0, 1, 1);
		playerVolumeStepper.onValueChange = ctx.audio.updateAudioVolume;
		opponentVolumeStepper = new UINumericStepper(objX + 200, objY, 0.1, 1, 0, 1, 1);
		opponentVolumeStepper.onValueChange = ctx.audio.updateAudioVolume;

		objY += 25;
		instMuteCheckBox = new UICheckBox(objX, objY, 'Mute', 60, ctx.audio.updateAudioVolume);
		playerMuteCheckBox = new UICheckBox(objX + 100, objY, 'Mute', 60, ctx.audio.updateAudioVolume);
		opponentMuteCheckBox = new UICheckBox(objX + 200, objY, 'Mute', 60, ctx.audio.updateAudioVolume);

		tab_group.add(playbackSlider);
		tab_group.add(mouseSnapCheckBox);
		tab_group.add(ignoreProgressCheckBox);

		tab_group.add(new FlxText(hitsoundPlayerStepper.x, hitsoundPlayerStepper.y - 15, 100, 'Hitsound (Player):'));
		tab_group.add(new FlxText(hitsoundOpponentStepper.x, hitsoundOpponentStepper.y - 15, 100, 'Hitsound (Opp.):'));
		tab_group.add(new FlxText(metronomeStepper.x, metronomeStepper.y - 15, 100, 'Metronome:'));
		tab_group.add(hitsoundPlayerStepper);
		tab_group.add(hitsoundOpponentStepper);
		tab_group.add(metronomeStepper);

		tab_group.add(new FlxText(instVolumeStepper.x, instVolumeStepper.y - 15, 100, 'Inst. Volume:'));
		tab_group.add(new FlxText(playerVolumeStepper.x, playerVolumeStepper.y - 15, 100, 'Main Vocals:'));
		tab_group.add(new FlxText(opponentVolumeStepper.x, opponentVolumeStepper.y - 15, 100, 'Opp. Vocals:'));
		tab_group.add(instVolumeStepper);
		tab_group.add(instMuteCheckBox);
		tab_group.add(playerVolumeStepper);
		tab_group.add(playerMuteCheckBox);
		tab_group.add(opponentVolumeStepper);
		tab_group.add(opponentMuteCheckBox);
	}

	function addDataTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Data').menu;
		var objX = 10;
		var objY = 25;
		gameOverCharDropDown = new UIDropDownMenu(objX, objY, [''], function(id:Int, character:String)
		{
			ImportAll.PlayState.SONG.gameOverChar = character;
			if (character.length < 1) Reflect.deleteField(ImportAll.PlayState.SONG, 'gameOverChar');
			log.info('Selected GameOver character: $character');
		});

		objY += 40;
		gameOverSndInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverSndInputText.onChange = function(old:String, cur:String)
		{
			ImportAll.PlayState.SONG.gameOverSound = cur;
			if (cur.trim().length < 1) Reflect.deleteField(ImportAll.PlayState.SONG, 'gameOverSound');
		};
		objY += 40;
		gameOverLoopInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverLoopInputText.onChange = function(old:String, cur:String)
		{
			ImportAll.PlayState.SONG.gameOverLoop = cur;
			if (cur.trim().length < 1) Reflect.deleteField(ImportAll.PlayState.SONG, 'gameOverLoop');
		};
		objY += 40;
		gameOverRetryInputText = new UIInputText(objX, objY, 120, '', 8);
		gameOverRetryInputText.onChange = function(old:String, cur:String)
		{
			ImportAll.PlayState.SONG.gameOverEnd = cur;
			if (cur.trim().length < 1) Reflect.deleteField(ImportAll.PlayState.SONG, 'gameOverEnd');
		};

		objY += 35;
		noRGBCheckBox = new UICheckBox(objX, objY, 'Disable Note RGB', 100, ctx.arrowNotes.updateNotesRGB);

		objY += 40;
		noteTextureInputText = new UIInputText(objX, objY, 120, '');
		noteTextureInputText.unfocus = function()
		{
			var changed:Bool = false;
			if (ImportAll.PlayState.SONG.arrowSkin != noteTextureInputText.text) changed = true;
			ImportAll.PlayState.SONG.arrowSkin = noteTextureInputText.text.trim();
			if (ImportAll.PlayState.SONG.arrowSkin.trim().length < 1) ImportAll.PlayState.SONG.arrowSkin = null;

			if (changed)
			{
				var textureLoad:String = 'images/${noteTextureInputText.text}.png';
				if (ImportAll.Paths.fileExists(textureLoad, IMAGE) || noteTextureInputText.text.trim() == '')
				{
					for (note in ctx.notes)
					{
						if (note == null) continue;
						note.reloadNote(note.texture);

						if (note.width > note.height)
							note.setGraphicSize(ChartingState.GRID_SIZE);
						else
							note.setGraphicSize(0, ChartingState.GRID_SIZE);

						note.updateHitbox();
					}
					if (noteTextureInputText.text.trim().length > 0) ctx.showOutput('Reloaded notes to: "$textureLoad"');
					else ctx.showOutput('Reloaded notes to default texture');
				}
				else ctx.showOutput('ERROR: "$textureLoad" not found.', true);
			}
		};

		noteSplashesInputText = new UIInputText(objX + 140, objY, 120, '');
		noteSplashesInputText.onChange = function(old:String, cur:String)
		{
			ImportAll.PlayState.SONG.splashSkin = cur;
			if (cur.trim().length < 1) ImportAll.PlayState.SONG.splashSkin = null;
		};

		tab_group.add(new FlxText(gameOverCharDropDown.x, gameOverCharDropDown.y - 17, 200, 'Game Over Character:'));
		tab_group.add(new FlxText(gameOverSndInputText.x, gameOverSndInputText.y - 17, 280, 'Game Over Death Sound (sounds/):'));
		tab_group.add(new FlxText(gameOverLoopInputText.x, gameOverLoopInputText.y - 17, 280, 'Game Over Loop Music (music/):'));
		tab_group.add(new FlxText(gameOverRetryInputText.x, gameOverRetryInputText.y - 17, 280, 'Game Over Retry Music (music/):'));
		tab_group.add(gameOverSndInputText);
		tab_group.add(gameOverLoopInputText);
		tab_group.add(gameOverRetryInputText);
		tab_group.add(noRGBCheckBox);

		tab_group.add(new FlxText(noteTextureInputText.x, noteTextureInputText.y - 15, 100, 'Note Texture:'));
		tab_group.add(new FlxText(noteSplashesInputText.x, noteSplashesInputText.y - 15, 120, 'Note Splashes Texture:'));
		tab_group.add(noteTextureInputText);
		tab_group.add(noteSplashesInputText);

		tab_group.add(gameOverCharDropDown);
	}

	function addEventsTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Events').menu;
		var objX = 10;
		var objY = 25;

		eventDropDown = new UIDropDownMenu(objX, objY, [], function(id:Int, character:String)
		{
			var eventSelected:Array<String> = ctx.eventsList[id];
			var eventName:String = eventSelected[0];
			var description:String = eventSelected[1];
			eventDescriptionText.text = description;
			if (ctx.selectedNotes.length > 1)
			{
				for (note in ctx.selectedNotes)
				{
					if (note == null || !note.isEvent) continue;

					var event:EditorEventNote = cast(note, EditorEventNote);
					event.events[event.events.length - 1][0] = eventName;
					event.updateEventText();
				}
			}
			else if (ctx.selectedNotes.length == 1 && ctx.selectedNotes[0].isEvent)
			{
				var event:EditorEventNote = cast(ctx.selectedNotes[0], EditorEventNote);
				event.events[Std.int(ImportAll.FlxMath.bound(ctx.curEventSelected, 0, event.events.length - 1))][0] = eventName;
				event.updateEventText();
			}
		});

		function genericEventButton(func:EditorEventNote->Void)
		{
			if (ctx.selectedNotes.length == 1)
			{
				if (ctx.selectedNotes[0].isEvent)
				{
					var event:EditorEventNote = cast(ctx.selectedNotes[0], EditorEventNote);
					func(event);
					ctx.selection.updateSelectedEventText();
				}
				else ctx.showOutput('Note selected must be an Event!', true);
			}
			else ctx.showOutput('You must select a single event to press this button.', true);
		}

		var objX2 = 140;
		var removeButton:UIButton = new UIButton(objX2, objY, '-', function()
		{
			genericEventButton(function(event:EditorEventNote)
			{
				if (event.events.length > 1)
				{
					var selectedEvent = event.events[ctx.curEventSelected];
					if (selectedEvent != null)
					{
						event.events.remove(selectedEvent);
						event.updateEventText();
						ctx.curEventSelected--;
					}
					else ctx.showOutput('No event is selected when you deleted it?? Weird.', true);
				}
				else
				{
					ctx.selectedNotes.remove(event);
					ctx.events.remove(event);
					ctx.curRenderedNotes.remove(event, true);
					ctx.undoRedo.addUndoAction(DELETE_NOTE, {events: [event]});
				}
			});
		}, 20);
		var addButton:UIButton = new UIButton(objX2 + 30, objY, '+', function()
		{
			genericEventButton(function(event:EditorEventNote)
			{
				event.events.push([ctx.eventsList[Std.int(Math.max(eventDropDown.selectedIndex, 0))][0], value1InputText.text, value2InputText.text]);
				event.updateEventText();
				ctx.curEventSelected++;
			});
		}, 20);
		var leftButton:UIButton = new UIButton(objX2 + 80, objY, '<', function()
		{
			genericEventButton(function(event:EditorEventNote) ctx.curEventSelected = ImportAll.FlxMath.wrap(ctx.curEventSelected - 1, 0, event.events.length - 1));
		}, 20);
		var rightButton:UIButton = new UIButton(objX2 + 110, objY, '>', function()
		{
			genericEventButton(function(event:EditorEventNote) ctx.curEventSelected = ImportAll.FlxMath.wrap(ctx.curEventSelected + 1, 0, event.events.length - 1));
		}, 20);
		removeButton.normalStyle.bgColor = FlxColor.RED;
		removeButton.normalStyle.textColor = FlxColor.WHITE;
		addButton.normalStyle.bgColor = FlxColor.GREEN;
		addButton.normalStyle.textColor = FlxColor.WHITE;

		selectedEventText = new FlxText(150, objY + 30, 150, '');
		selectedEventText.visible = false;

		function changeEventsValue(str:String, n:Int)
		{
			if (ctx.selectedNotes.length > 1)
			{
				for (note in ctx.selectedNotes)
				{
					if (note == null || !note.isEvent) continue;

					var event:EditorEventNote = cast(note, EditorEventNote);
					event.events[event.events.length - 1][n] = str;
					event.updateEventText();
				}
			}
			else if (ctx.selectedNotes.length == 1 && ctx.selectedNotes[0].isEvent)
			{
				var event:EditorEventNote = cast(ctx.selectedNotes[0], EditorEventNote);
				event.events[Std.int(ImportAll.FlxMath.bound(ctx.curEventSelected, 0, event.events.length - 1))][n] = str;
				event.updateEventText();
			}
		}

		objY += 70;
		value1InputText = new UIInputText(objX, objY, 120, '', 8);
		value1InputText.onChange = function(old:String, cur:String) changeEventsValue(cur, 1);
		value2InputText = new UIInputText(objX + 150, objY, 120, '', 8);
		value2InputText.onChange = function(old:String, cur:String) changeEventsValue(cur, 2);

		objY += 40;
		eventDescriptionText = new FlxText(objX, objY, 280, ChartingState.defaultEvents[0][1]);

		tab_group.add(new FlxText(eventDropDown.x, eventDropDown.y - 15, 80, 'Event:'));
		tab_group.add(new FlxText(value1InputText.x, value1InputText.y - 15, 80, 'Value 1:'));
		tab_group.add(new FlxText(value2InputText.x, value2InputText.y - 15, 80, 'Value 2:'));

		tab_group.add(removeButton);
		tab_group.add(addButton);
		tab_group.add(leftButton);
		tab_group.add(rightButton);
		tab_group.add(selectedEventText);

		tab_group.add(value1InputText);
		tab_group.add(value2InputText);
		tab_group.add(eventDescriptionText);
		tab_group.add(eventDropDown);
	}

	function addNoteTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Note').menu;
		var objX = 10;
		var objY = 25;

		susLengthStepper = new UINumericStepper(objX, objY, ImportAll.Conductor.stepCrochet / 2, 0, 0, ImportAll.Conductor.stepCrochet * 128, 1, 80);
		susLengthStepper.onValueChange = function()
		{
			var halfStep:Float = (ImportAll.Conductor.stepCrochet / 2);
			var val:Float = Math.round(susLengthStepper.value / halfStep) * halfStep;
			susLengthStepper.value = val;
			if (susLengthLastVal != susLengthStepper.value)
			{
				if (ctx.selectedNotes.length > 1)
				{
					for (note in ctx.selectedNotes)
					{
						if (note == null || note.isEvent) continue;
						note.setSustainLength(note.sustainLength + (susLengthStepper.value - susLengthLastVal), ImportAll.Conductor.stepCrochet, ctx.curZoom);
					}
				}
				else if (ctx.selectedNotes.length == 1)
					ctx.selectedNotes[0].setSustainLength(susLengthStepper.value, ImportAll.Conductor.stepCrochet, ctx.curZoom);
				susLengthLastVal = susLengthStepper.value;
			}
		};

		objY += 48;
		strumTimeStepper = new UINumericStepper(objX, objY, ImportAll.Conductor.stepCrochet, 0, -5000, Math.POSITIVE_INFINITY, 3, 120);
		strumTimeStepper.onValueChange = function()
		{
			if (ctx.selectedNotes.length < 1) return;

			var firstTime:Float = ctx.selectedNotes[0].strumTime;
			for (note in ctx.selectedNotes)
			{
				if (note == null) continue;

				note.setStrumTime(Math.max(-5000, strumTimeStepper.value + (note.strumTime - firstTime)));
				ctx.noteManager.positionNoteYOnTime(note, ctx.curSec);

				if (note.isEvent)
					cast(note, EditorEventNote).updateEventText();
			}
			ctx.noteManager.softReloadNotes();
		};

		objY += 48;
		noteTypeDropDown = new UIDropDownMenu(objX, objY, [], function(id:Int, changeToType:String)
		{
			var newSelected:Array<EditorMetaNote> = [];
			var typeSelected:String = ctx.noteTypes[id].trim();
			for (note in ctx.selectedNotes)
			{
				if (note == null || note.isEvent) continue;

				if (typeSelected != null && typeSelected.length > 0)
					note.songData[3] = typeSelected;
				else
					note.songData.remove(note.songData[3]);

				var idx:Int = ctx.notes.indexOf(note);
				if (idx > -1)
				{
					ctx.notes[idx] = ctx.noteManager.createNote(note.songData, ctx.curSec);
					ctx.undoRedo.actionReplaceNotes(note, ctx.notes[idx]);
					newSelected.push(ctx.notes[idx]);
					note.destroy();
				}
			}
			ctx.selectedNotes = newSelected;
			ctx.noteManager.softReloadNotes();
		}, 150);

		objY += 45;
		osuNoteKindButton = new UIButton(objX, objY, 'Osu Object: 1 - Hit Circle', function()
		{
			ctx.osuMode.toggleOsuNoteKind();
		}, 210);

		objY += 40;
		osuCurveAngleStepper = new UINumericStepper(objX, objY, 5, 45, 30, 90, 0, 80);
		osuCurveAngleStepper.onValueChange = function()
		{
			var clamped:Float = Math.max(30, Math.min(90, osuCurveAngleStepper.value));
			osuCurveAngleStepper.value = clamped;
			ctx.osuSliders.updateSelectedSliderAngle(clamped);
		};

		tab_group.add(new FlxText(susLengthStepper.x, susLengthStepper.y - 15, 80, 'Sustain length:'));
		tab_group.add(new FlxText(strumTimeStepper.x, strumTimeStepper.y - 15, 100, 'Note Hit time (ms):'));
		osuCurveAngleLabelTxt = new FlxText(osuCurveAngleStepper.x, osuCurveAngleStepper.y - 15, 180, 'Osu Curve Angle (30-90 deg):');
		tab_group.add(new FlxText(noteTypeDropDown.x, noteTypeDropDown.y - 15, 80, 'Note Type:'));
		tab_group.add(osuCurveAngleLabelTxt);
		tab_group.add(susLengthStepper);
		tab_group.add(strumTimeStepper);
		tab_group.add(osuNoteKindButton);
		tab_group.add(osuCurveAngleStepper);
		tab_group.add(noteTypeDropDown);
	}

	function syncSectionDynamicCharacters():Void
	{
		var sec = ctx.sectionManager.getCurChartSection();
		if (sec == null) return;

		var activeChars:Array<String> = [];
		if (gfSectionCheckBox.checked) activeChars.push('gf');
		if (extra1SectionCheckBox.checked) activeChars.push('extra1');
		if (extra2SectionCheckBox.checked) activeChars.push('extra2');
		if (extra3SectionCheckBox.checked) activeChars.push('extra3');
		if (extra4SectionCheckBox.checked) activeChars.push('extra4');
		if (extra5SectionCheckBox.checked) activeChars.push('extra5');
		if (extra6SectionCheckBox.checked) activeChars.push('extra6');
		if (extra7SectionCheckBox.checked) activeChars.push('extra7');

		sec.gfSection = gfSectionCheckBox.checked;
		sec.extra1Section = extra1SectionCheckBox.checked;
		sec.extra2Section = extra2SectionCheckBox.checked;
		sec.extra3Section = extra3SectionCheckBox.checked;
		sec.extra4Section = extra4SectionCheckBox.checked;
		sec.extra5Section = extra5SectionCheckBox.checked;
		sec.extra6Section = extra6SectionCheckBox.checked;
		sec.extra7Section = extra7SectionCheckBox.checked;

		if (activeChars.length > 1)
		{
			sec.isDynamic = true;
			sec.dynamicChars = activeChars;
		}
		else
		{
			sec.isDynamic = false;
			Reflect.deleteField(sec, 'dynamicChars');
		}
		ctx.songData.updateHeads(true);
	}

	function addSectionTab():Void
	{
		var affectNotes:UICheckBox = null;
		var affectEvents:UICheckBox = null;
		var copyLastSecStepper:UINumericStepper = null;
		var tab_group = ctx.mainBox.getTab('Section').menu;
		var objX = 10;
		var objY = 6;

		mustHitCheckBox = new UICheckBox(objX, objY, 'Must Hit Sec.', 115, function()
		{
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null) sec.mustHitSection = mustHitCheckBox.checked;
			ctx.songData.updateHeads(true);
		});
		gfSectionCheckBox = new UICheckBox(objX + 145, objY, 'GF Section', 115, syncSectionDynamicCharacters);
		altAnimSectionCheckBox = new UICheckBox(objX + 285, objY, 'Alt Anim', 115, function()
		{
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null) sec.altAnim = altAnimSectionCheckBox.checked;
		});

		objY += 24;
		extra1SectionCheckBox = new UICheckBox(objX, objY, 'Extra 1 Sec.', 115, syncSectionDynamicCharacters);
		extra2SectionCheckBox = new UICheckBox(objX + 145, objY, 'Extra 2 Sec.', 115, syncSectionDynamicCharacters);
		extra3SectionCheckBox = new UICheckBox(objX + 285, objY, 'Extra 3 Sec.', 115, syncSectionDynamicCharacters);

		objY += 22;
		extra4SectionCheckBox = new UICheckBox(objX, objY, 'Extra 4 Sec.', 115, syncSectionDynamicCharacters);
		extra5SectionCheckBox = new UICheckBox(objX + 145, objY, 'Extra 5 Sec.', 115, syncSectionDynamicCharacters);
		extra6SectionCheckBox = new UICheckBox(objX + 285, objY, 'Extra 6 Sec.', 115, syncSectionDynamicCharacters);

		objY += 22;
		extra7SectionCheckBox = new UICheckBox(objX, objY, 'Extra 7 Sec.', 115, syncSectionDynamicCharacters);

		sectionSubtitleInput = new UIInputText(objX + 145, objY + 2, 265, '', 12);
		sectionSubtitleInput.onChange = function(old:String, cur:String)
		{
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null)
			{
				sec.subtitle = cur;
				if (cur.trim().length < 1) Reflect.deleteField(sec, 'subtitle');
			}
		};

		objY += 24;
		changeBpmCheckBox = new UICheckBox(objX, objY, 'Change BPM', 80, function()
		{
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null)
			{
				var oldTimes:Array<Float> = ctx.cachedSectionTimes.copy();
				sec.changeBPM = changeBpmCheckBox.checked;
				if (!Reflect.hasField(sec, 'bpm')) sec.bpm = changeBpmStepper.value;
				ctx.sectionManager.adaptNotesToNewTimes(oldTimes);
			}
		});

		objY += 20;
		changeBpmStepper = new UINumericStepper(objX, objY, 1, 0, 1, 400, 3);
		changeBpmStepper.onValueChange = function()
		{
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null)
			{
				var oldTimes:Array<Float> = ctx.cachedSectionTimes.copy();
				sec.bpm = changeBpmStepper.value;
				sec.changeBPM = true;
				changeBpmCheckBox.checked = true;
				ctx.sectionManager.adaptNotesToNewTimes(oldTimes);
			}
		};

		beatsPerSecStepper = new UINumericStepper(objX + 150, objY, 1, 4, 1, 16, 2);
		beatsPerSecStepper.onValueChange = function()
		{
			beatsPerSecStepper.value = Math.round(beatsPerSecStepper.value * 4) / 4;
			var sec = ctx.sectionManager.getCurChartSection();
			if (sec != null)
			{
				var oldTimes:Array<Float> = ctx.cachedSectionTimes.copy();
				sec.sectionBeats = beatsPerSecStepper.value;
				ctx.sectionManager.adaptNotesToNewTimes(oldTimes);
			}
		};

		objY += 30;
		var copyButton:UIButton = new UIButton(objX, objY, 'Copy Section', function()
		{
			ctx.sectionManager.copyNotesOnSection(0, true, affectNotes.checked, affectEvents.checked);
		}, 130);
		var pasteButton:UIButton = new UIButton(objX + 140, objY, 'Paste Section', function()
		{
			ctx.sectionManager.pasteCopiedNotesToSection(affectNotes.checked, affectEvents.checked);
		}, 130);
		var clearButton:UIButton = new UIButton(objX + 280, objY, 'Clear', function()
		{
			ctx.sectionManager.clearCurrentSection(affectNotes.checked, affectEvents.checked);
		}, 130);
		clearButton.normalStyle.bgColor = FlxColor.RED;
		clearButton.normalStyle.textColor = FlxColor.WHITE;

		objY += 26;
		affectNotes = new UICheckBox(objX, objY, 'Notes', 90);
		affectNotes.checked = true;
		affectEvents = new UICheckBox(objX + 140, objY, 'Events', 90);

		objY += 26;
		var copyLastSecButton:UIButton = new UIButton(objX, objY, 'Copy Last Section', function()
		{
			var lastCopiedNotes = ctx.copiedNotes;
			var lastCopiedEvents = ctx.copiedEvents;
			ctx.sectionManager.copyNotesOnSection(Std.int(copyLastSecStepper.value), false, affectNotes.checked, affectEvents.checked);
			ctx.sectionManager.pasteCopiedNotesToSection(affectNotes.checked, affectEvents.checked);
			ctx.copiedNotes = lastCopiedNotes;
			ctx.copiedEvents = lastCopiedEvents;
		}, 150);
		copyLastSecStepper = new UINumericStepper(objX + 165, objY + 2, 1, 1, -999, 999, 0);

		objY += 30;
		var swapSectionButton:UIButton = new UIButton(objX, objY, 'Swap Section', ctx.sectionManager.swapCurrentSection, 130);
		var duetSectionButton:UIButton = new UIButton(objX + 140, objY, 'Duet Section', ctx.sectionManager.duetCurrentSection, 130);
		var mirrorNotesButton:UIButton = new UIButton(objX + 280, objY, 'Mirror Notes', ctx.sectionManager.mirrorCurrentSection);

		tab_group.add(mustHitCheckBox);
		tab_group.add(gfSectionCheckBox);
		tab_group.add(altAnimSectionCheckBox);

		tab_group.add(extra1SectionCheckBox);
		tab_group.add(extra2SectionCheckBox);
		tab_group.add(extra3SectionCheckBox);
		tab_group.add(extra4SectionCheckBox);
		tab_group.add(extra5SectionCheckBox);
		tab_group.add(extra6SectionCheckBox);
		tab_group.add(extra7SectionCheckBox);
		tab_group.add(new FlxText(sectionSubtitleInput.x, sectionSubtitleInput.y - 13, 180, 'Subtitle:'));
		tab_group.add(sectionSubtitleInput);

		tab_group.add(new FlxText(beatsPerSecStepper.x, beatsPerSecStepper.y - 15, 100, 'Beats per Section:'));
		tab_group.add(changeBpmCheckBox);
		tab_group.add(changeBpmStepper);
		tab_group.add(beatsPerSecStepper);

		tab_group.add(copyButton);
		tab_group.add(pasteButton);
		tab_group.add(clearButton);
		tab_group.add(affectNotes);
		tab_group.add(affectEvents);

		tab_group.add(copyLastSecButton);
		tab_group.add(copyLastSecStepper);

		tab_group.add(swapSectionButton);
		tab_group.add(duetSectionButton);
		tab_group.add(mirrorNotesButton);
	}

	function addSongTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Song').menu;
		var objX = 10;
		var objY = 25;

		songNameInputText = new UIInputText(objX, objY, 100, 'None', 8);
		songNameInputText.onChange = function(old:String, cur:String) ImportAll.PlayState.SONG.song = cur;

		allowVocalsCheckBox = new UICheckBox(objX, objY + 20, 'Allow Vocals', 80, function()
		{
			ImportAll.PlayState.SONG.needsVoices = allowVocalsCheckBox.checked;
			ctx.audio.loadMusic();
		});
		var reloadAudioButton:UIButton = new UIButton(objX + 120, objY, 'Reload Audio', function() ctx.audio.loadMusic(true), 80);

		#if (mac || mobile)
		var reloadJsonButton:UIButton = new UIButton(objX + 205, objY, 'Reload JSON', function()
		{
			var cur = ImportAll.Paths.formatToSongPath(songNameInputText.text);
			var curdiff = ImportAll.Highscore.formatSong(cur, ImportAll.PlayState.storyDifficulty);
			var diff = false;
			var loadedChart:SwagSongData = try
			{
				diff = true;
				ImportAll.Song.getChart(curdiff, cur);
			}
			catch (e:Dynamic)
			{
				diff = false;
				ImportAll.Song.getChart(cur, cur);
			}
			if (loadedChart == null || !Reflect.hasField(loadedChart, 'song'))
			{
				ctx.showOutput('Error: File loaded is not a Psych Engine/FNF 0.2.x.x chart.', true);
				return;
			}

			var func:Void->Void = function()
			{
				ctx.songData.loadChart(loadedChart);
				ImportAll.Song.chartPath = diff ? curdiff : cur;
				reloadNotesDropdowns();
				ctx.songData.prepareReload();
				ctx.showOutput('Opened chart "${diff ? curdiff : cur}" successfully!');
			}

			if (!ignoreProgressCheckBox.checked) ctx.state.openSubState(new EditorPrompt('Warning: Any unsaved progress\nwill be lost.', func));
			else func();
		}, 80);
		#end

		objY += 65;
		bpmStepper = new UINumericStepper(objX, objY, 1, 1, 1, 400, 3);
		bpmStepper.onValueChange = function()
		{
			var oldTimes:Array<Float> = ctx.cachedSectionTimes.copy();
			ImportAll.PlayState.SONG.bpm = bpmStepper.value;
			ctx.sectionManager.adaptNotesToNewTimes(oldTimes);
		};

		scrollSpeedStepper = new UINumericStepper(objX + 90, objY, 0.1, 1, 0.1, 10, 2);
		scrollSpeedStepper.onValueChange = function() ImportAll.PlayState.SONG.speed = scrollSpeedStepper.value;

		audioOffsetStepper = new UINumericStepper(objX + 180, objY, 1, 0, -500, 500, 0);
		audioOffsetStepper.onValueChange = function()
		{
			ImportAll.PlayState.SONG.offset = audioOffsetStepper.value;
			ImportAll.Conductor.offset = audioOffsetStepper.value;
			ctx.audio.updateWaveform();
		};

		tab_group.add(new FlxText(songNameInputText.x, songNameInputText.y - 15, 80, 'Song Name:'));
		tab_group.add(songNameInputText);
		tab_group.add(allowVocalsCheckBox);
		tab_group.add(reloadAudioButton);
		#if (mac || mobile)
		tab_group.add(reloadJsonButton);
		#end

		objY += 40;
		playerDropDown = new UIDropDownMenu(objX, objY, [''], function(id:Int, character:String)
		{
			ImportAll.PlayState.SONG.player1 = character;
			ctx.songData.updateJsonData();
			ctx.songData.updateHeads(true);
			ctx.audio.loadMusic();
		});
		stageDropDown = new UIDropDownMenu(objX + 140, objY, [''], function(id:Int, stage:String)
		{
			ImportAll.PlayState.SONG.stage = stage;
			ImportAll.StageData.loadDirectory(ImportAll.PlayState.SONG);
		});

		opponentDropDown = new UIDropDownMenu(objX, objY + 40, [''], function(id:Int, character:String)
		{
			ImportAll.PlayState.SONG.player2 = character;
			ctx.songData.updateJsonData();
			ctx.songData.updateHeads(true);
			ctx.audio.loadMusic();
		});
		extra1DropDown = new UIDropDownMenu(objX + 140, objY + 40, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra1 = character);

		girlfriendDropDown = new UIDropDownMenu(objX, objY + 80, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.gfVersion = character);
		extra2DropDown = new UIDropDownMenu(objX + 140, objY + 80, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra2 = character);

		extra3DropDown = new UIDropDownMenu(objX, objY + 120, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra3 = character);
		extra4DropDown = new UIDropDownMenu(objX + 140, objY + 120, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra4 = character);

		extra5DropDown = new UIDropDownMenu(objX, objY + 160, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra5 = character);
		extra6DropDown = new UIDropDownMenu(objX + 140, objY + 160, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra6 = character);

		extra7DropDown = new UIDropDownMenu(objX, objY + 200, [''], function(id:Int, character:String) ImportAll.PlayState.SONG.extra7 = character);

		tab_group.add(new FlxText(bpmStepper.x, bpmStepper.y - 17, 60, 'BPM:'));
		tab_group.add(new FlxText(scrollSpeedStepper.x, scrollSpeedStepper.y - 17, 100, 'Scroll Speed:'));
		tab_group.add(new FlxText(audioOffsetStepper.x, audioOffsetStepper.y - 17, 145, 'Audio Offset (ms):'));
		tab_group.add(bpmStepper);
		tab_group.add(scrollSpeedStepper);
		tab_group.add(audioOffsetStepper);

		maniaButton = new UIButton(objX + 140, objY + 200, 'Mania: ${ctx.mania.getActiveMania()}K (Click +1)', function()
		{
			if (ChartMode.isOsu(ctx))
			{
				ctx.showOutput('Mania is locked to 12x6 in Osu-Slice mode!', true);
				return;
			}
			var cur:Int = ctx.mania.getActiveMania();
			var next:Int = FlxG.keys.pressed.SHIFT ? (cur - 1) : (cur + 1);
			if (next > 12) next = 4;
			if (next < 4) next = 12;
			if (ctx.mania.applyManiaChange(next) && maniaButton != null)
				maniaButton.text.text = 'Mania: ${next}K (Click +1)';
		}, 155);
		maniaLabelTxt = new FlxText(maniaButton.x, maniaButton.y - 15, 155, 'Mania (Shift = -1):');
		tab_group.add(maniaLabelTxt);
		tab_group.add(maniaButton);

		lineCharButton = new UIButton(objX, objY + 230, 'Line Char: Player (5K)', function()
		{
			ctx.lineCharMode = ChartMode.isOsu(ctx) ? ((ctx.lineCharMode + 1) % 2) : ((ctx.lineCharMode + 1) % 3);
			ctx.osuSliderStartPending = null;
			ctx.arrowGrid.rebuildGridLayout();
		}, 295);
		lineCharButton.visible = (ctx.mania.getActiveMania() > 4 || ChartMode.isOsu(ctx));
		tab_group.add(lineCharButton);

		chartTypeButton = new UIButton(objX, objY + 252, 'ChartType: ${ctx.chartTypeMode}', function()
		{
			if (ctx.chartTypeMode == 'Psych-Slice')
				ctx.osuMode.activateOsuMode();
			else
				ctx.arrowMode.activateArrowMode();

			chartTypeButton.text.text = 'ChartType: ${ctx.chartTypeMode}';
		}, 175);
		tab_group.add(chartTypeButton);

		osuApproachStepper = new UINumericStepper(objX + 185, objY + 255, 50, 1000, 200, 3000, 0, 95);
		osuApproachStepper.onValueChange = function()
		{
			ImportAll.PlayState.SONG.approachSpeed = osuApproachStepper.value;
		};
		osuApproachLabelTxt = new FlxText(osuApproachStepper.x, osuApproachStepper.y - 17, 130, 'Approach (ms):');
		tab_group.add(osuApproachLabelTxt);
		tab_group.add(osuApproachStepper);

		tab_group.add(new FlxText(stageDropDown.x, stageDropDown.y - 15, 80, 'Stage:'));
		tab_group.add(new FlxText(playerDropDown.x, playerDropDown.y - 15, 80, 'Player:'));
		tab_group.add(new FlxText(opponentDropDown.x, opponentDropDown.y - 15, 80, 'Opponent:'));
		tab_group.add(new FlxText(girlfriendDropDown.x, girlfriendDropDown.y - 15, 80, 'Girlfriend:'));
		tab_group.add(new FlxText(extra1DropDown.x, extra1DropDown.y - 15, 80, 'extra1:'));
		tab_group.add(new FlxText(extra2DropDown.x, extra2DropDown.y - 15, 80, 'extra2:'));
		tab_group.add(new FlxText(extra3DropDown.x, extra3DropDown.y - 15, 80, 'extra3:'));
		tab_group.add(new FlxText(extra4DropDown.x, extra4DropDown.y - 15, 80, 'extra4:'));
		tab_group.add(new FlxText(extra5DropDown.x, extra5DropDown.y - 15, 80, 'extra5:'));
		tab_group.add(new FlxText(extra6DropDown.x, extra6DropDown.y - 15, 80, 'extra6:'));
		tab_group.add(new FlxText(extra7DropDown.x, extra7DropDown.y - 15, 80, 'extra7:'));

		tab_group.add(extra7DropDown);
		tab_group.add(extra6DropDown);
		tab_group.add(extra5DropDown);
		tab_group.add(extra4DropDown);
		tab_group.add(extra3DropDown);
		tab_group.add(extra2DropDown);
		tab_group.add(girlfriendDropDown);
		tab_group.add(extra1DropDown);
		tab_group.add(opponentDropDown);
		tab_group.add(stageDropDown);
		tab_group.add(playerDropDown);
	}

	public function refreshLayoutList():Void
	{
		if (layoutRows.length < 1 || ImportAll.PlayState.SONG == null) return;
		ctx.songData.initCharOrder();
		for (i in 0...layoutRows.length)
		{
			var slot:String = ImportAll.PlayState.SONG.charOrder[i];
			var display:String = ctx.songData.getSlotDisplayName(slot);
			layoutRows[i].label.text = '${i + 1}. $display';
			layoutRows[i].label.alpha = display.endsWith('(empty)') ? 0.45 : 1.0;
		}
	}

	function addLayoutTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Layout').menu;
		var objX = 10;
		var objY = 8;

		var headerTxt = new FlxText(objX, objY + 2, 340, "Draw Pyramid (Top = Back, Bottom = Front):");
		tab_group.add(headerTxt);

		var resetBtn:UIButton = new UIButton(objX + 350, objY, 'Reset', function()
		{
			if (ImportAll.PlayState.SONG != null)
			{
				ImportAll.PlayState.SONG.charOrder = ctx.songData.getDefaultCharOrder();
				refreshLayoutList();
			}
		}, 70);
		tab_group.add(resetBtn);

		objY += 32;
		layoutRows = [];
		for (i in 0...10)
		{
			var idx:Int = i;
			var rowText:FlxText = new FlxText(objX, objY + 3, 330, '${i + 1}. ---');
			var upBtn:UIButton = new UIButton(objX + 350, objY, '^', function() ctx.songData.moveCharLayer(idx, -1), 32);
			var downBtn:UIButton = new UIButton(objX + 388, objY, 'v', function() ctx.songData.moveCharLayer(idx, 1), 32);

			tab_group.add(rowText);
			tab_group.add(upBtn);
			tab_group.add(downBtn);
			layoutRows.push({label: rowText, upBtn: upBtn, downBtn: downBtn});

			objY += 29;
		}
		refreshLayoutList();
	}

	function meta_label(spr:FlxSprite, txt:String):FlxText
	{
		return new FlxText(spr.x, spr.y - 15, 250, txt);
	}

	function onMetadataSaveClick():Void
	{
		var meta:FreeplayMetaJsonRef = new FreeplayMetaJsonRef();
		meta.songRating = Std.int(ratingInput.value);
		meta.freeplayPrevStart = prevStartInput.value;
		meta.freeplayPrevEnd = prevEndInput.value;
		meta.altInstrumentalSongs = txt_altInstSong.text;
		meta.albumId = albumName.text;
		meta.freeplayCharacter = characterName.text;
		meta.allowNewTag = chk_allowNew.checked;
		meta.allowErectVariants = chk_hasErect.checked;
		meta.freeplayWeekName = txt_weekName.text;
		meta.freeplaySongLength = FlxG.sound.music.length / 1000;

		var data:String = ImportAll.Json.stringify(meta, "\t");
		#if mobile
		StorageUtil.saveContent('metadata.json', data);
		#else
		if (data.length > 0)
		{
			var _file = new OpenFLFileReference();
			_file.save(data, "metadata.json");
		}
		#end
		log.info('Exported Freeplay metadata.json');
	}

	function addMetadataTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Meta').menu;
		ratingInput = new UINumericStepper(20, 30, 1, 0, 0, 99, 0, 60);

		prevStartInput = new UINumericStepper(20, 70, 1, 0, 0, 999, 2, 80);
		characterName = new UIInputText(180, 70, 100, "", 8);

		prevEndInput = new UINumericStepper(20, 120, 1, 0, 0, 999, 2, 80);
		albumName = new UIInputText(180, 120, 100, "", 8);
		chk_allowNew = new UICheckBox(180, 30, "Show \"new\" tag");

		txt_weekName = new UIInputText(180, 200, 100, "");
		chk_hasErect = new UICheckBox(180, 230, "Has erect variant");

		txt_altInstSong = new UIInputText(20, 160, 250, "", 8);

		exportMetadataBtn = new UIButton(20, 200, "Export metadata", onMetadataSaveClick.bind(), 110);

		tab_group.add(meta_label(ratingInput, 'Rating:'));
		tab_group.add(ratingInput);

		tab_group.add(meta_label(prevStartInput, 'Freeplay preview start sec:'));
		tab_group.add(meta_label(prevEndInput, 'Freeplay preview end sec:'));
		tab_group.add(prevStartInput);
		tab_group.add(prevEndInput);

		tab_group.add(meta_label(characterName, 'Player character:'));
		tab_group.add(meta_label(albumName, 'Song album:'));
		tab_group.add(characterName);
		tab_group.add(albumName);
		tab_group.add(chk_allowNew);

		tab_group.add(meta_label(txt_altInstSong, 'Song alt vocals (separated with \',\'):'));
		tab_group.add(txt_altInstSong);
		tab_group.add(chk_hasErect);
		tab_group.add(meta_label(txt_weekName, "Card week name"));
		tab_group.add(txt_weekName);

		tab_group.add(exportMetadataBtn);
	}

	public function resolveChartFolderDir():String
	{
		if (ImportAll.Song.chartPath != null && ImportAll.Song.chartPath.trim().length > 0)
		{
			var norm:String = ImportAll.Song.chartPath.replace('\\', '/');
			var slashIdx:Int = norm.lastIndexOf('/');
			if (slashIdx > 0)
				return norm.substr(0, slashIdx + 1);
		}
		var slug:String = ImportAll.Paths.formatToSongPath(ImportAll.PlayState.SONG != null ? ImportAll.PlayState.SONG.song : 'test');
		return ImportAll.Paths.getSharedPath('data/$slug/');
	}

	function hasScriptInSongDir(dir:String, targetNameLower:String):Bool
	{
		#if sys
		if (ImportAll.NativeFileSystem.exists(dir + targetNameLower)) return true;
		if (FileSystem.isDirectory(dir))
		{
			for (f in ImportAll.NativeFileSystem.readDirectory(dir))
			{
				if (f != null && f.toLowerCase() == targetNameLower)
					return true;
			}
		}
		#end
		return false;
	}

	public function refreshChartScriptCheckboxes():Void
	{
		#if sys
		var dir:String = resolveChartFolderDir();
		if (chkScriptFazCam != null)
			chkScriptFazCam.checked = hasScriptInSongDir(dir, 'fazcam.hx');
		if (chkScriptMoreNote != null)
			chkScriptMoreNote.checked = hasScriptInSongDir(dir, 'morenote.hx');
		if (chkScriptWindowGo != null)
			chkScriptWindowGo.checked = hasScriptInSongDir(dir, 'windowgo!.hx');
		if (chkScriptFazHub != null)
			chkScriptFazHub.checked = hasScriptInSongDir(dir, 'fazbearhub.hx');
		if (chkScriptFazHook != null)
			chkScriptFazHook.checked = hasScriptInSongDir(dir, 'fazbear_hook.hx');
		#end
	}

	public function generateCheckedHScripts():Void
	{
		#if sys
		var dir:String = resolveChartFolderDir();
		if (!FileSystem.isDirectory(dir))
			ImportAll.NativeFileSystem.createDirectory(dir);

		var created:Array<String> = [];
		var removed:Array<String> = [];

		function syncScriptFile(fileName:String, enabled:Bool, content:String):Void
		{
			var fullPath:String = dir + fileName;
			if (enabled)
			{
				File.saveContent(fullPath, content);
				created.push(fileName);
			}
			else if (ImportAll.NativeFileSystem.exists(fullPath))
			{
				ImportAll.NativeFileSystem.deleteFile(fullPath);
				removed.push(fileName);
			}
		}

		var fazCamCode:String =
			"function onCreatePost()\n" +
			"{\n" +
			"\tif (game != null)\n" +
			"\t\tgame.enableFazCam(true, 40);\n" +
			"}\n" +
			"\n" +
			"function onDestroy() {}\n";

		var activeM:Int = ctx.mania.getActiveMania();
		if (activeM < 5) activeM = 8;
		var moreNoteCode:String =
			"// Enables Multi-Mania mode (" + activeM + "K)\n" +
			"var maniaCount = " + activeM + ";\n" +
			"function onCreate()\n" +
			"{\n" +
			"\tif (PlayState.SONG != null && (PlayState.SONG.mania == null || PlayState.SONG.mania < 5))\n" +
			"\t\tPlayState.SONG.mania = " + activeM + ";\n" +
			"}\n" +
			"\n" +
			"function onDestroy() {}\n";

		var windowGoCode:String =
			"var windowGo = true;\n" +
			"var windowIntensity = 0.65;\n" +
			"function onCreatePost()\n" +
			"{\n" +
			"\tif (game != null)\n" +
			"\t{\n" +
			"\t\tif (game.fazCam == null)\n" +
			"\t\t\tgame.enableFazCam(true, 40);\n" +
			"\t\tif (game.fazCam != null)\n" +
			"\t\t\tgame.fazCam.enableWindowGo(windowIntensity);\n" +
			"\t}\n" +
			"}\n" +
			"\n" +
			"function onDestroy() {}\n";

		var fazHubCode:String =
			"import fazbear_en.FazbearHub;\n" +
			"\n" +
			"function onCreate()\n" +
			"{\n" +
			"\t// Entry point: initialize FazbearHub for desktop battle mechanics\n" +
			"\tFazbearHub.init();\n" +
			"}\n" +
			"\n" +
			"function onEvent(eventName, value1, value2, strumTime)\n" +
			"{\n" +
			"\tif (eventName == \"Desktop Glitch\")\n" +
			"\t{\n" +
			"\t\tvar glitchType:Int = Std.parseInt(value1);\n" +
			"\t\tvar durationMs:Int = Std.parseInt(value2);\n" +
			"\t\tif (Math.isNaN(glitchType)) glitchType = 1;\n" +
			"\t\tif (Math.isNaN(durationMs) || durationMs <= 0) durationMs = 250;\n" +
			"\n" +
			"\t\tFazbearHub.triggerGlitch(glitchType, durationMs);\n" +
			"\t}\n" +
			"\telse if (eventName == \"Desktop Wallpaper\")\n" +
			"\t{\n" +
			"\t\t// value1: \"black\" to set solid black desktop, \"restore\" to bring user wallpaper back\n" +
			"\t\tFazbearHub.setBlackDesktop(value1 == \"black\");\n" +
			"\t}\n" +
			"}\n" +
			"\n" +
			"function onDestroy()\n" +
			"{\n" +
			"\t// Guarantee clean shutdown and wallpaper restoration on state exit\n" +
			"\tFazbearHub.shutdown();\n" +
			"}\n";

		var fazHookCode:String =
			"import fazbear_en.FazbearHub;\n" +
			"\n" +
			"function onCreate()\n" +
			"{\n" +
			"\tFazbearHub.init();\n" +
			"}\n" +
			"\n" +
			"function onDestroy()\n" +
			"{\n" +
			"\tFazbearHub.shutdown();\n" +
			"}\n";

		syncScriptFile('FazCam.hx', chkScriptFazCam != null && chkScriptFazCam.checked, fazCamCode);
		syncScriptFile('MoreNote.hx', chkScriptMoreNote != null && chkScriptMoreNote.checked, moreNoteCode);
		syncScriptFile('WindowGO!.hx', chkScriptWindowGo != null && chkScriptWindowGo.checked, windowGoCode);
		syncScriptFile('FazbearHub.hx', chkScriptFazHub != null && chkScriptFazHub.checked, fazHubCode);
		syncScriptFile('fazbear_hook.hx', chkScriptFazHook != null && chkScriptFazHook.checked, fazHookCode);

		var summary:String = 'Scripts synced in $dir';
		if (created.length > 0) summary += ' | Active: ' + created.join(', ');
		if (removed.length > 0) summary += ' | Removed: ' + removed.join(', ');
		log.info(summary);
		ctx.showOutput(summary);
		#else
		ctx.showOutput('HScript file generation is only supported on desktop/sys targets!', true);
		#end
	}

	function addToolsTab():Void
	{
		var tab_group = ctx.mainBox.getTab('Tools').menu;
		var objX = 10;
		var objY = 10;

		var headerTxt = new FlxText(objX, objY, 310, "Chart Editor Custom Tools:");
		tab_group.add(headerTxt);

		objY += 24;
		var btnSelectAllSong:UIButton = new UIButton(objX, objY, 'Select All Notes (Full Song)', function()
		{
			ctx.selection.selectAllSongNotes();
		}, 305);
		tab_group.add(btnSelectAllSong);

		objY += 30;
		var btnSelectRangeAB:UIButton = new UIButton(objX, objY, 'Select Range A -> B (Alt+A)', function()
		{
			ctx.selection.selectNotesRangeAB();
		}, 305);
		tab_group.add(btnSelectRangeAB);

		objY += 34;
		var scriptsHeader = new FlxText(objX, objY, 310, "Generate .hx Scripts Next to Chart:");
		tab_group.add(scriptsHeader);

		objY += 22;
		chkScriptFazCam = new UICheckBox(objX, objY, 'FazCam.hx', 125);
		chkScriptMoreNote = new UICheckBox(objX + 155, objY, 'MoreNote.hx', 125);
		tab_group.add(chkScriptFazCam);
		tab_group.add(chkScriptMoreNote);

		objY += 24;
		chkScriptWindowGo = new UICheckBox(objX, objY, 'WindowGO!.hx', 125);
		chkScriptFazHub = new UICheckBox(objX + 155, objY, 'FazbearHub.hx', 125);
		tab_group.add(chkScriptWindowGo);
		tab_group.add(chkScriptFazHub);

		objY += 24;
		chkScriptFazHook = new UICheckBox(objX, objY, 'fazbear_hook.hx', 150);
		tab_group.add(chkScriptFazHook);

		objY += 28;
		var btnGenScripts:UIButton = new UIButton(objX, objY, 'Apply / Create Selected .hx Scripts', function()
		{
			generateCheckedHScripts();
		}, 305);
		tab_group.add(btnGenScripts);

		objY += 32;
		var hintTxt = new FlxText(objX, objY, 310,
			"Range A -> B: Shift+Click start (A) & end (B), then Alt+A.\n" +
			"Scripts save right into the song's data/ folder!"
		);
		tab_group.add(hintTxt);
	}

	public function stylePsychButton(b:UIButton, fontSize:Int = 12):Void
	{
		if (b == null || b.text == null) return;
		b.text.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
		b.text.size = fontSize;
		b.text.wordWrap = false;
		b.text.antialiasing = true;
		b.text.x = b.x;
		b.text.fieldWidth = b.width;
		b.text.y = b.y + (b.height - b.text.height) * 0.5 - 1;
	}

	public function stylePsychInput(inp:UIInputText, fontSize:Int = 12):Void
	{
		if (inp == null || inp.textObj == null) return;
		inp.textObj.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
		inp.textObj.size = fontSize;
		inp.textObj.antialiasing = true;
		if (inp.bg != null)
			inp.textObj.y = inp.bg.y + (inp.bg.height - inp.textObj.height) * 0.5 - 1;
	}

	public function applyComicSansToBox(box:UIBox):Void
	{
		if (box == null) return;
		for (m in box.members)
		{
			if (Std.isOfType(m, FlxText))
			{
				var t:FlxText = cast m;
				t.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
				if (t.size < 12) t.size = 12;
				t.antialiasing = true;
			}
		}
		for (tab in box.tabs)
		{
			if (tab == null) continue;
			if (tab.text != null)
			{
				tab.text.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
				tab.text.size = 10;
				tab.text.wordWrap = false;
				tab.text.antialiasing = true;
				tab.text.x = tab.x;
				tab.text.fieldWidth = tab.width;
				tab.text.y = tab.y + (tab.height - tab.text.height) * 0.5 - 1;
			}
			if (tab.menu == null) continue;
			for (item in tab.menu.members)
			{
				if (Std.isOfType(item, FlxText))
				{
					var t:FlxText = cast item;
					t.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
					if (t.size < 12) t.size = 12;
					t.antialiasing = true;
					if (t.text != null && !t.text.contains('\n') && t.fieldWidth > 0 && t.fieldWidth < 280)
					{
						t.fieldWidth = 280;
						t.y -= 2;
					}
				}
				else if (Std.isOfType(item, UIButton))
				{
					stylePsychButton(cast item, 12);
				}
				else if (Std.isOfType(item, UICheckBox))
				{
					var c:UICheckBox = cast item;
					if (c.text != null)
					{
						c.text.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
						if (c.text.size < 12) c.text.size = 12;
						c.text.wordWrap = false;
						c.text.antialiasing = true;
						if (c.text.fieldWidth < 130) c.text.fieldWidth = 130;
						if (c.box != null)
							c.text.y = c.box.y + (c.box.height - c.text.height) * 0.5 - 1;
					}
				}
				else if (Std.isOfType(item, UIInputText))
				{
					stylePsychInput(cast item, 12);
				}
				else if (Std.isOfType(item, UINumericStepper))
				{
					var st:UINumericStepper = cast item;
					stylePsychInput(st, 12);
					if (Std.isOfType(st.buttonPlus, UIButton))
						stylePsychButton(cast st.buttonPlus, 12);
					if (Std.isOfType(st.buttonMinus, UIButton))
						stylePsychButton(cast st.buttonMinus, 12);
				}
				else if (Std.isOfType(item, UIDropDownMenu))
				{
					var dd:UIDropDownMenu = cast item;
					stylePsychInput(dd, 12);
					if (dd.textObj != null)
					{
						dd.textObj.alignment = CENTER;
						dd.textObj.fieldWidth = dd.width - 22;
						dd.textObj.x = dd.x + 2;
						if (dd.bg != null)
							dd.textObj.y = dd.bg.y + (dd.bg.height - dd.textObj.height) * 0.5 - 1;
					}
					if (Std.isOfType(dd.button, UIButton))
						stylePsychButton(cast dd.button, 11);
				}
				else if (Std.isOfType(item, UISlider))
				{
					var sl:UISlider = cast item;
					if (sl.labelText != null)
					{
						sl.labelText.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
						sl.labelText.size = 12;
						sl.labelText.antialiasing = true;
					}
					if (sl.valueText != null)
					{
						sl.valueText.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
						sl.valueText.size = 12;
						sl.valueText.antialiasing = true;
					}
					if (sl.minText != null)
					{
						sl.minText.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
						sl.minText.size = 12;
						sl.minText.antialiasing = true;
					}
					if (sl.maxText != null)
					{
						sl.maxText.font = ImportAll.Paths.font(ChartingState.EDITOR_FONT);
						sl.maxText.size = 12;
						sl.maxText.antialiasing = true;
					}
				}
			}
		}
	}
}