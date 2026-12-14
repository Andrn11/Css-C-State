package states.editors.chartingState.core;

enum abstract ChartEditorMode(String) to String
{
	var PSYCH_SLICE = 'Psych-Slice';
	var OSU_SLICE = 'Osu-Slice';
}

enum abstract UndoAction(String) to String
{
	var ADD_NOTE = 'Add Note';
	var DELETE_NOTE = 'Delete Note';
	var MOVE_NOTE = 'Move Note';
	var SELECT_NOTE = 'Select Note';
}

typedef UndoStruct = {
	var action:UndoAction;
	var data:Dynamic;
}

enum abstract ChartingTheme(String) to String
{
	var LIGHT = 'light';
	var DARK = 'dark';
	var DEFAULT = 'default';
	var VSLICE = 'vslice';
	var CUSTOM = 'custom';
}

enum abstract WaveformTarget(String) to String
{
	var INST = 'inst';
	var PLAYER = 'voc';
	var OPPONENT = 'opp';
}

typedef PendingOsuSlider = {
	var time:Float;
	var sec:Int;
	var xNorm:Float;
	var yNorm:Float;
	var gridX:Float;
	var chartY:Float;
}

/**
 * Mode detection and coordinate conversion helpers shared across Arrow and Osu modes.
 */
class ChartMode
{
	private static var log = AllLog.createModule('ChartMode');

	public static inline function isOsu(ctx:ChartingContext):Bool
	{
		if (ImportAll.PlayState.SONG != null && ImportAll.PlayState.SONG.ChartType == OSU_SLICE && ctx.chartTypeMode != OSU_SLICE)
			ctx.chartTypeMode = OSU_SLICE;
		return ctx.chartTypeMode == OSU_SLICE;
	}

	public static function setMode(ctx:ChartingContext, mode:ChartEditorMode):Void
	{
		ctx.chartTypeMode = mode;
		if (ImportAll.PlayState.SONG != null)
			ImportAll.PlayState.SONG.ChartType = mode;
		log.info('Switched ChartType mode to: $mode');
	}
}