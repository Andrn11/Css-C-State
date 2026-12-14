package states.editors.chartingState.core;

import states.editors.chartingState.ChartingState;
import states.editors.chartingState.core.ImportAll;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.arrowState.ArrowGrid;
import states.editors.chartingState.arrowState.ArrowMode;
import states.editors.chartingState.arrowState.ArrowNoteManager;
import states.editors.chartingState.arrowState.ManiaManager;
import states.editors.chartingState.osuState.OsuGrid;
import states.editors.chartingState.osuState.OsuMode;
import states.editors.chartingState.osuState.OsuNoteManager;
import states.editors.chartingState.osuState.OsuSliderManager;
import states.editors.chartingState.shared.Audio;
import states.editors.chartingState.shared.ChartFileManager;
import states.editors.chartingState.shared.ChartingPanels;
import states.editors.chartingState.shared.ChartInputController;
import states.editors.chartingState.shared.ChartNoteManager;
import states.editors.chartingState.shared.ChartSectionManager;
import states.editors.chartingState.shared.EditorMenuPanels;
import states.editors.chartingState.shared.NoteSelectionManager;
import states.editors.chartingState.shared.ScriptEditor;
import states.editors.chartingState.shared.SongDataManager;
import states.editors.chartingState.shared.UndoRedoManager;

/**
 * Shared state hub connecting ChartingState entry/exit point with all specialized subsystems.
 */
class ChartingContext
{
	public var state:ChartingState;

	// Subsystems
	public var arrowGrid:ArrowGrid;
	public var arrowMode:ArrowMode;
	public var arrowNotes:ArrowNoteManager;
	public var mania:ManiaManager;

	public var osuGrid:OsuGrid;
	public var osuMode:OsuMode;
	public var osuNotes:OsuNoteManager;
	public var osuSliders:OsuSliderManager;

	public var audio:Audio;
	public var fileManager:ChartFileManager;
	public var panels:ChartingPanels;
	public var input:ChartInputController;
	public var noteManager:ChartNoteManager;
	public var sectionManager:ChartSectionManager;
	public var menuPanels:EditorMenuPanels;
	public var selection:NoteSelectionManager;
	public var scriptEditor:ScriptEditor;
	public var songData:SongDataManager;
	public var undoRedo:UndoRedoManager;

	// Core Chart & Editor State
	public var chartEditorSave:FlxSaveType;
	public var camUI:FlxCamera;
	public var bg:FlxSprite;
	public var theme:ChartingTheme = DEFAULT;
	public var gridColors:Array<FlxColor> = [0xFFDFDFDF, 0xFFBFBFBF];
	public var gridColorsOther:Array<FlxColor> = [0xFF5F5F5F, 0xFF4A4A4A];

	public var chartTypeMode:String = 'Psych-Slice';
	public var lineCharMode:Int = 0; // 0 = Player (5..12 or Osu 12x6), 1 = Opponent (4K), 2 = Both (4+4)
	public var maniaCount:Int = 4;

	// Grid & Visual Overlays
	public var prevGridBg:EditorGridSprite;
	public var gridBg:EditorGridSprite;
	public var nextGridBg:EditorGridSprite;
	public var waveformSprite:FlxSprite;
	public var scrollY:Float = 0;

	public var mustHitIndicator:FlxSprite;
	public var eventIcon:FlxSprite;
	public var icons:Array<HealthIconObject> = [];
	public var eventLockOverlay:FlxSprite;
	public var vortexIndicator:FlxSprite;
	public var strumLineNotes:FlxTypedGroup<StrumNoteObject>;
	public var dummyArrow:FlxSprite;
	public var osuCurvesOverlay:FlxSprite;
	public var timeLine:FlxSprite;

	// Notes & Events
	public var events:Array<EditorEventNote> = [];
	public var notes:Array<EditorMetaNote> = [];
	public var behindRenderedNotes:FlxTypedGroup<EditorMetaNote>;
	public var curRenderedNotes:FlxTypedGroup<EditorMetaNote>;
	public var movingNotes:FlxTypedGroup<EditorMetaNote>;

	public var selectedNotes:Array<EditorMetaNote> = [];
	public var copiedNotes:Array<Dynamic> = [];
	public var copiedEvents:Array<Dynamic> = [];
	public var isMovingNotes:Bool = false;
	public var movingNotesLastData:Int = 0;
	public var movingNotesLastY:Float = 0;
	public var noteSelectionSine:Float = 0;

	// Osu Editor State
	public var osuNoteKind:Int = 1; // 1 = Hit Circle, 2 = Slider Circle
	public var osuSliderStartPending:Null<PendingOsuSlider> = null;

	// Section & Timeline Caching
	public var sectionFirstNoteID:Int = 0;
	public var sectionFirstEventID:Int = 0;
	public var curSec:Int = 0;
	public var cachedSectionRow:Array<Int> = [];
	public var cachedSectionTimes:Array<Float> = [];
	public var cachedSectionCrochets:Array<Float> = [];
	public var cachedSectionBPMs:Array<Float> = [];

	public var quantizations:Array<Int> = [4, 8, 12, 16, 20, 24, 32, 48, 64, 96, 192];
	public var quantColors:Array<FlxColor> = [
		0xFFDF0000, 0xFF4040CF, 0xFFAF00AF, 0xFFFFAF00,
		0xFFFFFFFF, 0xFFFFA0FF, 0xFFFF6030, 0xFF00CFCF,
		0xFF00CF00, 0xFF9F9F9F, 0xFF3F3F3F
	];
	public var curQuant:Int = 16;

	public var zoomList:Array<Float> = [0.25, 0.5, 1, 2, 3, 4, 6, 8, 12, 16, 24];
	public var curZoom:Float = 1;

	// View Flags
	public var vortexEnabled:Bool = false;
	public var waveformEnabled:Bool = false;
	public var waveformTarget:WaveformTarget = INST;
	public var showPreviousSection:Bool = true;
	public var showNextSection:Bool = true;
	public var showNoteTypeLabels:Bool = true;
	public var lockedEvents:Bool = false;
	public var forceDataUpdate:Bool = true;

	// UI Boxes & Common Widgets
	public var mainBox:UIBox;
	public var mainBoxPosition:FlxPoint = FlxPoint.get(815, 30);
	public var infoBox:UIBox;
	public var infoBoxPosition:FlxPoint = FlxPoint.get(1035, 490);
	public var upperBox:UIBox;
	public var infoText:FlxText;
	public var autoSaveIcon:FlxSprite;
	public var outputTxt:FlxText;
	public var outputAlpha:Float = 0;

	public var selectionStart:FlxPoint = FlxPoint.get();
	public var selectionBox:FlxSprite;
	public var ignoreClickForThisFrame:Bool = false;
	public var lastFocus:UIInputText;
	public var fileDialog:EditorFileDialog;

	public var tipBg:FlxSprite;
	public var fullTipText:FlxText;

	// Autosave
	public var autoSaveTime:Float = 0;
	public var autoSaveCap:Int = 2;
	public var backupLimit:Int = 10;

	// Character & Dropdown Data
	public var characterData:Dynamic = {};
	public var eventsList:Array<Array<String>> = [];
	public var noteTypes:Array<String> = [];
	public var curEventSelected:Int = 0;

	public function new(state:ChartingState)
	{
		this.state = state;

		behindRenderedNotes = new FlxTypedGroup<EditorMetaNote>();
		curRenderedNotes = new FlxTypedGroup<EditorMetaNote>();
		movingNotes = new FlxTypedGroup<EditorMetaNote>();
		strumLineNotes = new FlxTypedGroup<StrumNoteObject>();
		fileDialog = new EditorFileDialog();
	}

	public function initSubsystems():Void
	{
		mania = new ManiaManager(this);
		arrowGrid = new ArrowGrid(this);
		arrowMode = new ArrowMode(this);
		arrowNotes = new ArrowNoteManager(this);

		osuGrid = new OsuGrid(this);
		osuMode = new OsuMode(this);
		osuNotes = new OsuNoteManager(this);
		osuSliders = new OsuSliderManager(this);

		audio = new Audio(this);
		undoRedo = new UndoRedoManager(this);
		selection = new NoteSelectionManager(this);
		noteManager = new ChartNoteManager(this);
		sectionManager = new ChartSectionManager(this);
		songData = new SongDataManager(this);
		fileManager = new ChartFileManager(this);
		panels = new ChartingPanels(this);
		menuPanels = new EditorMenuPanels(this);
		scriptEditor = new ScriptEditor(this);
		input = new ChartInputController(this);
	}

	public function showOutput(message:String, isError:Bool = false):Void
	{
		if (isError)
			AllLog.log(ERROR, 'UI', message);
		else
			AllLog.log(INFO, 'UI', message);

		if (outputTxt == null) return;
		outputTxt.text = message;
		outputTxt.y = FlxG.height - outputTxt.height - 30;
		outputAlpha = 4;
		if (isError)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
			outputTxt.color = FlxColor.RED;
		}
		else
		{
			FlxG.sound.play(Paths.sound('scrollMenu'), 0.6);
			outputTxt.color = FlxColor.WHITE;
		}
	}
}