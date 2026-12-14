package states.editors.chartingState.osuState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Converts between 12-column Osu grid coordinates and 1280x720 playfield coordinates.
 */
class OsuGrid
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('OsuGrid');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function gridToPlayfieldCoords(mouseX:Float, noteData:Int, strumTime:Float, freeX:Bool):{x:Float, y:Float, rawRelX:Float, noteStartX:Float}
	{
		var noteStartX:Float = ctx.gridBg.x + (ChartingState.SHOW_EVENT_COLUMN ? ChartingState.GRID_SIZE : 0);
		var gridW:Float = ChartingState.GRID_SIZE * 12;
		var rawRelX:Float = freeX
			? (mouseX - noteStartX)
			: ((noteData + 0.5) * ChartingState.GRID_SIZE);

		var screenX:Float = Math.round(Math.max(40, Math.min(1240, (rawRelX / gridW) * 1280.0)));

		var secStartT:Float = ctx.cachedSectionTimes[ctx.curSec];
		var secEndT:Float = (ctx.curSec + 1 < ctx.cachedSectionTimes.length)
			? ctx.cachedSectionTimes[ctx.curSec + 1]
			: (secStartT + ImportAll.Conductor.crochet * 4);

		var secRatio:Float = Math.max(0.0, Math.min(1.0, (strumTime - secStartT) / Math.max(1.0, secEndT - secStartT)));
		var screenY:Float = Math.round(60.0 + secRatio * 600.0);

		return {
			x: screenX,
			y: screenY,
			rawRelX: rawRelX,
			noteStartX: noteStartX
		};
	}

	public function screenXToGridColumn(screenX:Float):Int
	{
		return Std.int(Math.max(0, Math.min(11, Math.floor((screenX / 1280.0) * 12.0))));
	}
}