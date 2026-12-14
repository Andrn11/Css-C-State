package states.editors.chartingState.core;

// Core Haxe & OpenFL / Lime / Flash types
typedef HxJson = haxe.Json;
typedef HxException = haxe.Exception;
typedef HxBytes = haxe.io.Bytes;
typedef HxPath = haxe.io.Path;
typedef HxDateTools = DateTools;

typedef OpenFLFileReference = openfl.net.FileReference;
typedef OpenFLTextField = openfl.text.TextField;
typedef OpenFLTextFieldType = openfl.text.TextFieldType;
typedef OpenFLTextFormat = openfl.text.TextFormat;
typedef OpenFLEvent = openfl.events.Event;
typedef OpenFLKeyboardEvent = openfl.events.KeyboardEvent;

typedef FlashSound = flash.media.Sound;
typedef FlashRectangle = flash.geom.Rectangle;

typedef LimeAssets = lime.utils.Assets;
typedef LimeAudioBuffer = lime.media.AudioBuffer;

// Flixel & PsychUI types
typedef FlxSubStateType = flixel.FlxSubState;
typedef FlxSaveType = flixel.util.FlxSave;
typedef FlxSortType = flixel.util.FlxSort;
typedef FlxSpriteUtilType = flixel.util.FlxSpriteUtil;
typedef FlxStringUtilType = flixel.util.FlxStringUtil;
typedef FlxKeyType = flixel.input.keyboard.FlxKey;

typedef UIBox = backend.ui.PsychUIBox;
typedef UIButton = backend.ui.PsychUIButton;
typedef UICheckBox = backend.ui.PsychUICheckBox;
typedef UIDropDownMenu = backend.ui.PsychUIDropDownMenu;
typedef UIInputText = backend.ui.PsychUIInputText;
typedef UINumericStepper = backend.ui.PsychUINumericStepper;
typedef UIRadioGroup = backend.ui.PsychUIRadioGroup;
typedef UISlider = backend.ui.PsychUISlider;

// Engine Backend & Objects
typedef SwagSongData = backend.Song.SwagSong;
typedef SwagSectionData = backend.Song.SwagSection;
typedef SongManager = backend.Song;
typedef StageManager = backend.StageData;
typedef NoteTypesCfg = backend.NoteTypesConfig;

typedef CharObject = objects.Character;
typedef CharFile = objects.Character.CharacterFile;
typedef HealthIconObject = objects.HealthIcon;
typedef NoteObject = objects.Note;
typedef StrumNoteObject = objects.StrumNote;

// Editor Content & States (sub-types inside MetaNote.hx, Prompt.hx, VSlice.hx)
typedef EditorMetaNote = states.editors.content.MetaNote;
typedef EditorEventNote = states.editors.content.MetaNote.EventMetaNote;
typedef EditorGridSprite = states.editors.content.ChartingGridSprite;
typedef EditorPlaySubState = states.editors.content.EditorPlayState;
typedef EditorFileDialog = states.editors.content.FileDialogHandler;
typedef EditorPrompt = states.editors.content.Prompt;
typedef EditorBasePrompt = states.editors.content.Prompt.BasePrompt;
typedef EditorJsonPrinter = states.editors.content.PsychJsonPrinter;

typedef VSliceConverter = states.editors.content.VSlice;
typedef VSlicePkg = states.editors.content.VSlice.VSlicePackage;
typedef VSliceChartData = states.editors.content.VSlice.VSliceChart;
typedef VSliceMetadataData = states.editors.content.VSlice.VSliceMetadata;
typedef VSliceNoteData = states.editors.content.VSlice.VSliceNote;
typedef PsychPkg = states.editors.content.VSlice.PsychPackage;

typedef PlayStateRef = states.PlayState;
typedef OsuPlayStateRef = states.PlayState.OsuPlayState;
typedef MasterEditorRef = states.editors.MasterEditorMenu;
typedef FreakyMusicRef = FreakyMusic;

// Mikolka / P-Slice / V-Slice compatibility
typedef MobileScale = mikolka.funkin.custom.mobile.MobileScaleMode;
typedef FreeplayMetaRef = mikolka.funkin.custom.FreeplayMeta;
typedef FreeplayMetaJsonRef = mikolka.funkin.custom.FreeplayMeta.FreeplayMetaJSON;

/**
 * Central import hub exposing static references to PlayState, Song, FreakyMusic,
 * Flixel helpers, and editor classes so submodules only need ImportAll.
 */
class ImportAll
{
	public static inline var PlayState = states.PlayState;
	public static inline var OsuPlayState = states.PlayState.OsuPlayState;
	public static inline var LoadingState = states.LoadingState;
	public static inline var MasterEditorMenu = states.editors.MasterEditorMenu;

	public static inline var Song = backend.Song;
	public static inline var StageData = backend.StageData;
	public static inline var Conductor = backend.Conductor;
	public static inline var Paths = backend.Paths;
	public static inline var ClientPrefs = backend.ClientPrefs;
	public static inline var CoolUtil = backend.CoolUtil;
	public static inline var Difficulty = backend.Difficulty;
	public static inline var Highscore = backend.Highscore;
	public static inline var Mods = backend.Mods;
	public static inline var CacheSystem = backend.CacheSystem;
	public static inline var NoteTypesConfig = backend.NoteTypesConfig;

	public static inline var Note = objects.Note;
	public static inline var MetaNote = states.editors.content.MetaNote;
	public static inline var EventMetaNote = states.editors.content.MetaNote.EventMetaNote;
	public static inline var VSlice = states.editors.content.VSlice;
	public static inline var PsychJsonPrinter = states.editors.content.PsychJsonPrinter;

	public static inline var FreeplayMeta = mikolka.funkin.custom.FreeplayMeta;
	public static inline var MobileScaleMode = mikolka.funkin.custom.mobile.MobileScaleMode;
	public static inline var NativeFileSystem = mikolka.funkin.custom.NativeFileSystem;
	public static inline var FreakyMusic = FreakyMusicRef;

	public static inline var FlxG = flixel.FlxG;
	public static inline var FlxMath = flixel.math.FlxMath;
	public static inline var FlxSort = flixel.util.FlxSort;
	public static inline var FlxSpriteUtil = flixel.util.FlxSpriteUtil;
	public static inline var FlxStringUtil = flixel.util.FlxStringUtil;
	public static inline var FlxDestroyUtil = flixel.util.FlxDestroyUtil;
	public static inline var FlxTween = flixel.tweens.FlxTween;
	public static inline var Assets = lime.utils.Assets;
	public static inline var Json = haxe.Json;
}