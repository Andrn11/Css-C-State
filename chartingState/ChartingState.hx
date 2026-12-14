package states.editors.chartingState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Main Entry/Exit orchestrator for ChartingState.
 * Delegates grid, audio, input, selection, panels, and script IDE operations
 * to specialized modules via ChartingContext and logs everything through AllLog.
 */
class ChartingState extends MusicBeatState implements PsychUIEventHandler.PsychUIEvent
{
	public static final defaultEvents:Array<Array<String>> = [
		['', "Nothing. Yep, that's right."],
		['Dadbattle Spotlight', "Used in Dad Battle,\nValue 1: 0/1 = ON/OFF,\n2 = Target Dad\n3 = Target BF"],
		['Hey!', "Plays the \"Hey!\" animation from Bopeebo,\nValue 1: BF = Only Boyfriend, GF = Only Girlfriend,\nSomething else = Both.\nValue 2: Custom animation duration,\nleave it blank for 0.6s"],
		['Set GF Speed', "Sets GF head bopping speed,\nValue 1: 1 = Normal speed,\n2 = 1/2 speed, 4 = 1/4 speed etc.\nUsed on Fresh during the beatbox parts.\n\nWarning: Value must be integer!"],
		['Philly Glow', "Exclusive to Week 3\nValue 1: 0/1/2 = OFF/ON/Reset Gradient\n \nNo, i won't add it to other weeks."],
		['Kill Henchmen', "For Mom's songs, don't use this please, i love them :("],
		['Add Camera Zoom', "Used on MILF on that one \"hard\" part\nValue 1: Camera zoom add (Default: 0.015)\nValue 2: UI zoom add (Default: 0.03)\nLeave the values blank if you want to use Default."],
		['BG Freaks Expression', "Should be used only in \"school\" Stage!"],
		['Trigger BG Ghouls', "Should be used only in \"schoolEvil\" Stage!"],
		['Play Animation', "Plays an animation on a Character,\nonce the animation is completed,\nthe animation changes to Idle\n\nValue 1: Animation to play.\nValue 2: Character (Dad, BF, GF)"],
		['Camera Follow Pos', "Value 1: X\nValue 2: Y\n\nThe camera won't change the follow point\nafter using this, for getting it back\nto normal, leave both values blank."],
		['Alt Idle Animation', "Sets a specified postfix after the idle animation name.\nYou can use this to trigger 'idle-alt' if you set\nValue 2 to -alt\n\nValue 1: Character to set (Dad, BF or GF)\nValue 2: New postfix (Leave it blank to disable)"],
		['Screen Shake', "Value 1: Camera shake\nValue 2: HUD shake\n\nEvery value works as the following example: \"1, 0.05\".\nThe first number (1) is the duration.\nThe second number (0.05) is the intensity."],
		['Change Character', "Value 1: Character to change (Dad, BF, GF)\nValue 2: New character's name"],
		['Change Scroll Speed', "Value 1: Scroll Speed Multiplier (1 is default)\nValue 2: Time it takes to change fully in seconds."],
		['Set Property', "Value 1: Variable name\nValue 2: New value"],
		['Play Sound', "Value 1: Sound file name\nValue 2: Volume (Default: 1), ranges from 0 to 1"],
		['Set Camera Bopping', "Sets how camera should bop.\nValue 1: Frequency (in beats)\nValue 2: Intensity scale (1 for default)"],
		['Zoom Camera', "An attempt to emulate V-slice camera zoom.\nNot really accurate, but whatever.\n\nValue 1: Zoom length (in steps) and zoom scale.\n[separated with ',']\n\nValue 2: Zooming ease"],
		['Target Camera', "Focus camera on the specific point.\nThis will also lock the camera (like Camera Follow Pos)\n\nValue1:character to focus\nValue2: separated with ',' x, y, duration, ease"]
	];

	public static var keysArray:Array<FlxKeyType> = [ONE, TWO, THREE, FOUR, FIVE, SIX, SEVEN, EIGHT, NINE, ZERO, MINUS, PLUS];
	public static var SHOW_EVENT_COLUMN:Bool = true;
	public static var GRID_COLUMNS_PER_PLAYER:Int = 4;
	public static var GRID_PLAYERS:Int = 2;
	public static var GRID_SIZE:Int = 40;
	public static final EDITOR_FONT:String = 'comic.ttf';

	public var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartingState');
	private var _shouldReset:Bool = true;

	public var curQuant(get, set):Int;
	inline function get_curQuant():Int return ctx != null ? ctx.curQuant : 16;
	function set_curQuant(v:Int):Int
	{
		if (ctx != null)
		{
			ctx.curQuant = v;
			updateVortexColor();
		}
		return v;
	}

	function updateVortexColor():Void
	{
		if (ctx != null && ctx.vortexIndicator != null)
			ctx.vortexIndicator.color = ctx.quantColors[Std.int(ImportAll.FlxMath.bound(ctx.quantizations.indexOf(ctx.curQuant), 0, ctx.quantColors.length - 1))];
	}

	public function new(?shouldReset:Bool = true)
	{
		this._shouldReset = shouldReset;
		super();
	}

	override function create()
	{
		AllLog.init();
		log.info('Initializing ChartingState (shouldReset=$_shouldReset)');

		ctx = new ChartingContext(this);
		ctx.initSubsystems();

		if (ImportAll.Difficulty.list.length < 1) ImportAll.Difficulty.resetList();
		if (_shouldReset) ImportAll.Conductor.songPosition = 0;

		persistentUpdate = false;
		FlxG.mouse.visible = true;

		initPsychCamera();
		ctx.camUI = new FlxCamera();
		ctx.camUI.bgColor.alpha = 0;
		FlxG.cameras.add(ctx.camUI, false);

		ctx.chartEditorSave = new FlxSaveType();
		ctx.chartEditorSave.bind('chart_editor_data', ImportAll.CoolUtil.getSavePath(), (raw, err) -> {});

		ctx.bg = new FlxSprite().loadGraphic(ImportAll.Paths.image('menuDesat'));
		ctx.bg.antialiasing = ImportAll.ClientPrefs.data.antialiasing;
		ctx.bg.setGraphicSize(Std.int(ctx.bg.width * 1.175));
		ctx.bg.updateHitbox();
		ctx.bg.screenCenter();
		ctx.bg.scrollFactor.set();
		add(ctx.bg);

		if (ctx.chartEditorSave.data.autoSave != null) ctx.autoSaveCap = ctx.chartEditorSave.data.autoSave;
		if (ctx.chartEditorSave.data.backupLimit != null) ctx.backupLimit = ctx.chartEditorSave.data.backupLimit;
		if (ctx.chartEditorSave.data.vortex != null) ctx.vortexEnabled = ctx.chartEditorSave.data.vortex;

		if (ctx.chartEditorSave.data.customBgColor == null) ctx.chartEditorSave.data.customBgColor = '303030';
		if (ctx.chartEditorSave.data.customGridColors == null || ctx.chartEditorSave.data.customGridColors.length < 2)
			ctx.chartEditorSave.data.customGridColors = ['DFDFDF', 'BFBFBF'];
		if (ctx.chartEditorSave.data.customNextGridColors == null || ctx.chartEditorSave.data.customNextGridColors.length < 2)
			ctx.chartEditorSave.data.customNextGridColors = ['5F5F5F', '4A4A4A'];

		ctx.arrowGrid.changeTheme(ctx.chartEditorSave.data.theme != null ? ctx.chartEditorSave.data.theme : DEFAULT, false);
		ctx.arrowGrid.createGrids();

		ctx.waveformSprite = new FlxSprite(ctx.gridBg.x + (SHOW_EVENT_COLUMN ? GRID_SIZE : 0), 0).makeGraphic(1, 1, 0x00FFFFFF);
		ctx.waveformSprite.scrollFactor.x = 0;
		ctx.waveformSprite.visible = false;
		add(ctx.waveformSprite);

		ctx.dummyArrow = new FlxSprite().makeGraphic(1, 1, FlxColor.WHITE);
		ctx.dummyArrow.setGraphicSize(GRID_SIZE, GRID_SIZE);
		ctx.dummyArrow.updateHitbox();
		ctx.dummyArrow.scrollFactor.x = 0;
		ctx.dummyArrow.visible = false;
		add(ctx.dummyArrow);

		ctx.vortexIndicator = new FlxSprite(ctx.gridBg.x - GRID_SIZE, FlxG.height / 2).loadGraphic(ImportAll.Paths.image('editors/vortex_indicator'));
		ctx.vortexIndicator.setGraphicSize(GRID_SIZE);
		ctx.vortexIndicator.updateHitbox();
		ctx.vortexIndicator.scrollFactor.set();
		ctx.vortexIndicator.active = false;
		updateVortexColor();
		add(ctx.vortexIndicator);
		add(ctx.strumLineNotes);

		ctx.osuCurvesOverlay = new FlxSprite(0, 0).makeGraphic(FlxG.width, FlxG.height, FlxColor.TRANSPARENT, true);
		ctx.osuCurvesOverlay.scrollFactor.set();
		ctx.osuCurvesOverlay.active = false;
		add(ctx.osuCurvesOverlay);

		add(ctx.behindRenderedNotes);
		add(ctx.curRenderedNotes);
		add(ctx.movingNotes);

		ctx.eventLockOverlay = new FlxSprite(ctx.gridBg.x, 0).makeGraphic(1, 1, FlxColor.BLACK);
		ctx.eventLockOverlay.alpha = 0.6;
		ctx.eventLockOverlay.visible = false;
		ctx.eventLockOverlay.scrollFactor.x = 0;
		ctx.eventLockOverlay.scale.x = GRID_SIZE;
		ctx.eventLockOverlay.updateHitbox();
		add(ctx.eventLockOverlay);

		ctx.timeLine = new FlxSprite(ctx.gridBg.x, 0).makeGraphic(1, 1, FlxColor.WHITE);
		ctx.timeLine.setGraphicSize(Std.int(ctx.gridBg.width), 4);
		ctx.timeLine.updateHitbox();
		ctx.timeLine.screenCenter(Y);
		ctx.timeLine.scrollFactor.set();
		add(ctx.timeLine);

		var startX:Float = ctx.gridBg.x;
		var startY:Float = FlxG.height / 2;
		ctx.vortexIndicator.visible = ctx.strumLineNotes.visible = ctx.strumLineNotes.active = ctx.vortexEnabled;
		if (SHOW_EVENT_COLUMN) startX += GRID_SIZE;

		for (i in 0...Std.int(GRID_PLAYERS * GRID_COLUMNS_PER_PLAYER))
		{
			var note:StrumNoteObject = new StrumNoteObject(startX + (GRID_SIZE * i), startY, i % GRID_COLUMNS_PER_PLAYER, 0);
			note.scrollFactor.set();
			note.playAnim('static');
			note.alpha = 0.4;
			note.updateHitbox();
			if (note.width > note.height)
				note.setGraphicSize(GRID_SIZE);
			else
				note.setGraphicSize(0, GRID_SIZE);

			note.updateHitbox();
			note.x += GRID_SIZE / 2 - note.width / 2;
			note.y += GRID_SIZE / 2 - note.height / 2;
			ctx.strumLineNotes.add(note);
		}

		var columns:Int = 0;
		var iconX:Float = ctx.gridBg.x;
		var iconY:Float = 50;
		if (SHOW_EVENT_COLUMN)
		{
			ctx.eventIcon = new FlxSprite(0, iconY).loadGraphic(ImportAll.Paths.image('editors/eventIcon'));
			ctx.eventIcon.antialiasing = ImportAll.ClientPrefs.data.antialiasing;
			ctx.eventIcon.alpha = 0.6;
			ctx.eventIcon.setGraphicSize(30, 30);
			ctx.eventIcon.updateHitbox();
			ctx.eventIcon.scrollFactor.set();
			add(ctx.eventIcon);
			ctx.eventIcon.x = iconX + (GRID_SIZE * 0.5) - ctx.eventIcon.width / 2;
			iconX += GRID_SIZE;
			columns++;
		}

		ctx.mustHitIndicator = ImportAll.FlxSpriteUtil.drawTriangle(new FlxSprite(0, iconY - 20).makeGraphic(16, 16, FlxColor.TRANSPARENT), 0, 0, 16);
		ctx.mustHitIndicator.scrollFactor.set();
		ctx.mustHitIndicator.flipY = true;
		ctx.mustHitIndicator.offset.x += ctx.mustHitIndicator.width / 2;
		add(ctx.mustHitIndicator);

		var gridStripes:Array<Int> = [];
		for (i in 0...GRID_PLAYERS)
		{
			if (columns > 0) gridStripes.push(columns);
			columns += GRID_COLUMNS_PER_PLAYER;

			var icon:HealthIconObject = new HealthIconObject();
			icon.autoAdjustOffset = false;
			icon.y = iconY;
			icon.alpha = 0.6;
			icon.scrollFactor.set();
			icon.scale.set(0.3, 0.3);
			icon.updateHitbox();
			icon.ID = i + 1;
			add(icon);
			ctx.icons.push(icon);

			icon.x = iconX + GRID_SIZE * (GRID_COLUMNS_PER_PLAYER / 2) - icon.width / 2;
			iconX += GRID_SIZE * GRID_COLUMNS_PER_PLAYER;
		}
		ctx.prevGridBg.stripes = ctx.nextGridBg.stripes = ctx.gridBg.stripes = gridStripes;

		ctx.selectionBox = new FlxSprite().makeGraphic(1, 1, FlxColor.CYAN);
		ctx.selectionBox.alpha = 0.4;
		ctx.selectionBox.blend = ADD;
		ctx.selectionBox.scrollFactor.set();
		ctx.selectionBox.visible = false;
		add(ctx.selectionBox);

		// Apply Mobile cutout offset
		ctx.infoBoxPosition.x += (ImportAll.MobileScaleMode.gameCutoutSize.x / 2.5);
		ctx.mainBoxPosition.x += (ImportAll.MobileScaleMode.gameCutoutSize.x / 2.5);
		var upperBoxOffsetX:Float = (ImportAll.MobileScaleMode.gameCutoutSize.x / 2.5);

		ctx.infoBox = new UIBox(ctx.infoBoxPosition.x, ctx.infoBoxPosition.y, 220, 220, ['Information']);
		ctx.infoBox.scrollFactor.set();
		ctx.infoBox.cameras = [ctx.camUI];
		ctx.infoText = new FlxText(15, 15, 200, '', 14);
		ctx.infoText.setFormat(ImportAll.Paths.font(EDITOR_FONT), 14, FlxColor.WHITE, LEFT);
		ctx.infoText.antialiasing = true;
		ctx.infoText.scrollFactor.set();
		ctx.infoBox.getTab('Information').menu.add(ctx.infoText);
		add(ctx.infoBox);

		ctx.mainBox = new UIBox(ctx.mainBoxPosition.x, ctx.mainBoxPosition.y, 445, 445, ['Charting', 'Data', 'Events', 'Note', 'Section', 'Song', 'Layout', 'Meta', 'Tools', 'Script']);
		ctx.mainBox.selectedName = 'Song';
		ctx.mainBox.scrollFactor.set();
		ctx.mainBox.cameras = [ctx.camUI];
		add(ctx.mainBox);

		ctx.autoSaveIcon = new FlxSprite(50).loadGraphic(ImportAll.Paths.image('editors/autosave'));
		ctx.autoSaveIcon.screenCenter(Y);
		ctx.autoSaveIcon.scale.set(0.6, 0.6);
		ctx.autoSaveIcon.antialiasing = ImportAll.ClientPrefs.data.antialiasing;
		ctx.autoSaveIcon.scrollFactor.set();
		ctx.autoSaveIcon.alpha = 0;
		add(ctx.autoSaveIcon);

		if (ctx.chartEditorSave.data.mainBoxPosition != null && ctx.chartEditorSave.data.mainBoxPosition.length > 1)
		{
			var clampedMainX:Float = ImportAll.FlxMath.bound(ctx.chartEditorSave.data.mainBoxPosition[0], 10, FlxG.width - ctx.mainBox.width - 10);
			var clampedMainY:Float = ImportAll.FlxMath.bound(ctx.chartEditorSave.data.mainBoxPosition[1], 10, FlxG.height - ctx.mainBox.height - 10);
			ctx.mainBox.setPosition(clampedMainX, clampedMainY);
		}
		if (ctx.chartEditorSave.data.infoBoxPosition != null && ctx.chartEditorSave.data.infoBoxPosition.length > 1)
		{
			var clampedInfoX:Float = ImportAll.FlxMath.bound(ctx.chartEditorSave.data.infoBoxPosition[0], 10, FlxG.width - ctx.infoBox.width - 10);
			var clampedInfoY:Float = ImportAll.FlxMath.bound(ctx.chartEditorSave.data.infoBoxPosition[1], 10, FlxG.height - ctx.infoBox.height - 10);
			ctx.infoBox.setPosition(clampedInfoX, clampedInfoY);
		}

		ctx.upperBox = new UIBox(40 + upperBoxOffsetX, 40, 420, 300, ['File', 'Edit', 'View', 'Music']);
		ctx.upperBox.scrollFactor.set();
		ctx.upperBox.isMinimized = true;
		ctx.upperBox.minimizeOnFocusLost = true;
		ctx.upperBox.canMove = false;
		ctx.upperBox.cameras = [ctx.camUI];
		ctx.upperBox.bg.visible = false;
		add(ctx.upperBox);

		ctx.outputTxt = new FlxText(25, FlxG.height - 50, FlxG.width - 50, '', 20);
		ctx.outputTxt.setFormat(ImportAll.Paths.font(EDITOR_FONT), 18, FlxColor.WHITE, LEFT, OUTLINE_FAST, FlxColor.BLACK);
		ctx.outputTxt.borderSize = 2;
		ctx.outputTxt.scrollFactor.set();
		ctx.outputTxt.cameras = [ctx.camUI];
		ctx.outputTxt.alpha = 0;
		add(ctx.outputTxt);

		if (ImportAll.PlayState.SONG == null)
			ctx.songData.openNewChart();

		ctx.songData.updateJsonData();

		// Build all UI tabs and menus
		ctx.panels.buildAllTabs();
		ctx.menuPanels.buildAllMenus();

		ctx.panels.applyComicSansToBox(ctx.mainBox);
		ctx.panels.applyComicSansToBox(ctx.infoBox);
		ctx.panels.applyComicSansToBox(ctx.upperBox);

		ctx.audio.loadMusic();
		ctx.panels.loadMetadata();
		ctx.panels.reloadNotesDropdowns();
		ctx.audio.syncInitialTime(_shouldReset);

		ctx.chartTypeMode = (ImportAll.PlayState.SONG != null && ImportAll.PlayState.SONG.ChartType == 'Osu-Slice') ? 'Osu-Slice' : 'Psych-Slice';
		ctx.arrowGrid.rebuildGridLayout();
		ctx.noteManager.reloadNotes();
		ctx.arrowGrid.updateGridVisibility();

		ctx.panels.populateCharacterAndStageLists();
		ctx.songData.onChartLoaded();

		buildHelpOverlay();

		#if TOUCH_CONTROLS_ALLOWED
		addTouchPad('LEFT_FULL', 'CHART_EDITOR');
		#end

		super.create();
		log.info('ChartingState initialization complete');
	}

	function buildHelpOverlay():Void
	{
		var tipText:FlxText = new FlxText(FlxG.width - 210, FlxG.height - 30, 200, 'Press ${(controls.mobileC) ? 'F' : 'F1'} for Help', 20);
		tipText.cameras = [ctx.camUI];
		tipText.setFormat(null, 16, FlxColor.WHITE, RIGHT);
		tipText.borderColor = FlxColor.BLACK;
		tipText.scrollFactor.set();
		tipText.borderSize = 1;
		tipText.active = false;
		add(tipText);

		ctx.tipBg = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		ctx.tipBg.cameras = [ctx.camUI];
		ctx.tipBg.scale.set(FlxG.width, FlxG.height);
		ctx.tipBg.updateHitbox();
		ctx.tipBg.scrollFactor.set();
		ctx.tipBg.visible = ctx.tipBg.active = false;
		ctx.tipBg.alpha = 0.6;
		add(ctx.tipBg);

		ctx.fullTipText = new FlxText(0, 0, FlxG.width - 200);
		ctx.fullTipText.setFormat(ImportAll.Paths.font('vcr.ttf'), 24, FlxColor.WHITE, CENTER);
		ctx.fullTipText.cameras = [ctx.camUI];
		ctx.fullTipText.scrollFactor.set();
		ctx.fullTipText.visible = ctx.fullTipText.active = false;
		ctx.fullTipText.text = (controls.mobileC) ? [
			"Up/Down - Move Conductor's Time",
			"Left/Right - Change Sections",
			"Up/Down (On The Right) - Decrease/Increase Note Sustain Length",
			"Hold Y to Increase/Decrease move by 4x",
			"",
			"C - Preview Chart",
			"A - Playtest Chart (hold Y to play from current position)",
			"X - Stop/Resume Song",
			"",
			"Hold H and touch to Select Note(s)",
			"Z - Hide Action TouchPad Buttons",
			"V/D - Zoom in/out",
			""
			#if FLX_PITCH
			, "G - Reset Song Playback Rate"
			#end
		].join('\n') : [
			"W/S/Mouse Wheel - Move Conductor's Time",
			"A/D - Change Sections",
			"Q/E - Decrease/Increase Note Sustain Length",
			"Hold Shift/Alt to Increase/Decrease move by 4x",
			"",
			"F12 - Preview Chart",
			"Enter - Playtest Chart (hold Shift to play from current position)",
			"Space - Stop/Resume song",
			"",
			"Alt + Click - Select Note(s)",
			"Shift + Click - Select/Unselect Note(s)",
			"Right Click - Selection Box",
			"",
			"R - Reset Section",
			"Shift + R - Go Back to the Start of the Song",
			"Z/X - Zoom in/out",
			"Left/Right - Change Snap",
			#if FLX_PITCH
			"Left Bracket / Right Bracket - Change Song Playback Rate", "ALT + Left Bracket / Right Bracket - Reset Song Playback Rate",
			#end
			"",
			"Ctrl + Z - Undo",
			"Ctrl + Y - Redo",
			"Ctrl + X - Cut Selected Notes",
			"Ctrl + C - Copy Selected Notes",
			"Ctrl + V - Paste Copied Notes",
			"Ctrl + A - Select all in current Section",
			"Ctrl + S - Quicksave",
		].join('\n');
		ctx.fullTipText.screenCenter();
		add(ctx.fullTipText);
	}

	override function update(elapsed:Float)
	{
		if (!ctx.fileDialog.completed)
		{
			ctx.lastFocus = UIInputText.focusOn;
			return;
		}

		ctx.fileManager.updateAutoSave(elapsed);
		ctx.scriptEditor.updateFrame();

		if (ctx.upperBox != null && !ctx.upperBox.isMinimized)
			ctx.menuPanels.syncUpperBoxTabVisibility();

		var lastTime:Float = ImportAll.Conductor.songPosition;
		ctx.outputAlpha = Math.max(0, ctx.outputAlpha - elapsed);

		if (ctx.input.processFrameInput(elapsed))
		{
			super.update(elapsed);
			return;
		}

		super.update(elapsed);

		if (ctx.audio.songFinished)
		{
			ctx.audio.onSongComplete();
			lastTime = FlxG.sound.music.time;
			ctx.audio.songFinished = false;
		}
		else if (FlxG.sound.music != null)
		{
			if (FlxG.sound.music.time >= ctx.audio.vocals.length)
				ctx.audio.vocals.pause();
			if (FlxG.sound.music.time >= ctx.audio.opponentVocals.length)
				ctx.audio.opponentVocals.pause();

			while (ctx.curSec > 0 && ImportAll.Conductor.songPosition < ctx.cachedSectionTimes[ctx.curSec])
				ctx.sectionManager.loadSection(ctx.curSec - 1);
			while (ctx.curSec < ctx.cachedSectionTimes.length - 1 && ImportAll.Conductor.songPosition >= ctx.cachedSectionTimes[ctx.curSec + 1])
				ctx.sectionManager.loadSection(ctx.curSec + 1);
		}

		if (ctx.input.processPostUpdateInput(elapsed))
			return;

		if (ImportAll.Conductor.songPosition != lastTime || ctx.forceDataUpdate)
		{
			var curTime:String = ImportAll.FlxStringUtil.formatTime(ImportAll.Conductor.songPosition / 1000, true);
			var songLength:String = (FlxG.sound.music != null) ? ImportAll.FlxStringUtil.formatTime(FlxG.sound.music.length / 1000, true) : '???';
			var str:String = '$curTime / $songLength' +
				'\n\nSection: ${ctx.curSec}' +
				'\nBeat: $curBeat' +
				'\nStep: $curStep' +
				'\n\nBeat Snap: ${ctx.curQuant} / 16' +
				'\nSelected: ${ctx.selectedNotes.length}';

			if (str != ctx.infoText.text)
			{
				ctx.infoText.text = str;
				if (ctx.infoText.autoSize) ctx.infoText.autoSize = false;
			}

			ctx.audio.processTimelineAudio(lastTime, curBeat);
			ctx.forceDataUpdate = false;
		}

		ctx.outputTxt.alpha = ctx.outputAlpha;
		ctx.outputTxt.visible = (ctx.outputAlpha > 0);
		FlxG.camera.scroll.y = ctx.scrollY;
		ctx.osuSliders.redrawOsuSliderCurves();
		ctx.lastFocus = UIInputText.focusOn;
	}

	public function UIEvent(id:String, sender:Dynamic)
	{
		switch (id)
		{
			case UIButton.CLICK_EVENT, UIDropDownMenu.CLICK_EVENT:
				ctx.ignoreClickForThisFrame = true;
				if (sender == ctx.upperBox || (ctx.upperBox != null && ctx.upperBox.selectedTab != null && ctx.upperBox.selectedTab.menu == sender))
					ctx.menuPanels.syncUpperBoxTabVisibility();

			case UIBox.CLICK_EVENT:
				ctx.ignoreClickForThisFrame = true;
				if (sender == ctx.upperBox) ctx.menuPanels.syncUpperBoxTabVisibility();

			case UIBox.MINIMIZE_EVENT:
				if (sender == ctx.upperBox)
				{
					ctx.upperBox.bg.visible = !ctx.upperBox.isMinimized;
					ctx.menuPanels.syncUpperBoxTabVisibility();
				}

			case UIBox.DROP_EVENT:
				ctx.chartEditorSave.data.mainBoxPosition = [ctx.mainBox.x, ctx.mainBox.y];
				ctx.chartEditorSave.data.infoBoxPosition = [ctx.infoBox.x, ctx.infoBox.y];
		}
	}

	override function openSubState(SubState:FlxSubStateType)
	{
		if (!persistentUpdate) ctx.audio.setSongPlaying(false);
		super.openSubState(SubState);
	}

	override function closeSubState()
	{
		ImportAll.ClientPrefs.toggleVolumeKeys(true);
		super.closeSubState();
		ctx.upperBox.isMinimized = true;
		ctx.upperBox.visible = ctx.mainBox.visible = ctx.infoBox.visible = true;
		ctx.upperBox.bg.visible = false;
		ctx.audio.updateAudioVolume();
	}

	override function destroy()
	{
		log.info('Destroying ChartingState and cleaning up resources');
		ImportAll.Note.globalRgbShaders = [];
		ImportAll.NoteTypesConfig.clearNoteTypesData();

		for (num => text in EditorMetaNote.noteTypeTexts)
			text.destroy();

		if (ctx != null)
		{
			if (ctx.scriptEditor != null) ctx.scriptEditor.destroy();
			if (ctx.audio != null) ctx.audio.destroy();
			if (ctx.fileDialog != null) ctx.fileDialog.destroy();
		}
		EditorMetaNote.noteTypeTexts = [];
		AllLog.shutdown();
		super.destroy();
	}
}