package states.editors.chartingState.osuState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages two-click Osu Slider placement, quadratic Bezier curve angles,
 * boundary auto-flipping, and real-time curve overlay rendering.
 */
class OsuSliderManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('OsuSliderManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function handleSliderClick(strumTime:Float, screenX:Float, screenY:Float, gridX:Float, typeSelected:String):Bool
	{
		if (ctx.osuSliderStartPending == null)
		{
			ctx.osuSliderStartPending = {
				time: strumTime,
				sec: ctx.curSec,
				xNorm: screenX,
				yNorm: screenY,
				gridX: gridX,
				chartY: strumTime
			};
			log.info('Osu slider start set at ${Math.round(strumTime)}ms ($screenX, $screenY)');
			ctx.showOutput('Slider Start set at ${Math.round(strumTime)}ms ($screenX, $screenY). Now click End point (max +3 sections)!');
			ctx.ignoreClickForThisFrame = true;
			return true;
		}

		if (ctx.curSec - ctx.osuSliderStartPending.sec > 3 || strumTime <= ctx.osuSliderStartPending.time)
		{
			log.warn('Invalid Osu slider end at ${Math.round(strumTime)}ms (start=${Math.round(ctx.osuSliderStartPending.time)}ms)');
			ctx.showOutput('Invalid Slider End! Must be after Start and within 3 sections!', true);
			ctx.osuSliderStartPending = null;
			return true;
		}

		var startPt = ctx.osuSliderStartPending;
		ctx.osuSliderStartPending = null;

		var susDur:Float = Math.max(ImportAll.Conductor.stepCrochet, strumTime - startPt.time);
		var angleDeg:Float = computeAutoCurveAngle(startPt.xNorm, startPt.yNorm, screenX, screenY);
		if (ctx.panels != null && ctx.panels.osuCurveAngleStepper != null)
			ctx.panels.osuCurveAngleStepper.value = angleDeg;

		var flipArc:Bool = shouldFlipOsuCurve(startPt.xNorm, startPt.yNorm, screenX, screenY, angleDeg);
		var dx:Float = screenX - startPt.xNorm;
		var dy:Float = screenY - startPt.yNorm;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);
		var moveSpeed:Float = Math.round((dist / Math.max(1.0, susDur)) * 1000.0);

		var sliderMeta:Dynamic = {
			osuType: 2,
			x1: startPt.xNorm,
			y1: startPt.yNorm,
			x2: screenX,
			y2: screenY,
			angle: angleDeg,
			flipCurve: flipArc,
			speed: moveSpeed
		};

		var sliderData:Array<Dynamic> = [startPt.time, 2, susDur, typeSelected, sliderMeta];
		var sliderNote:EditorMetaNote = ctx.noteManager.createNote(sliderData, startPt.sec);

		var didAdd:Bool = false;
		for (num in 0...ctx.notes.length)
		{
			if (ctx.notes[num].strumTime >= startPt.time)
			{
				ctx.notes.insert(num, sliderNote);
				didAdd = true;
				break;
			}
		}
		if (!didAdd) ctx.notes.push(sliderNote);

		ctx.selection.resetSelectedNotes();
		ctx.selectedNotes.push(sliderNote);
		ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: [sliderNote]});
		ctx.selection.onSelectNote();
		ctx.noteManager.softReloadNotes();
		redrawOsuSliderCurves();

		log.info('Created Osu Slider at ${Math.round(startPt.time)}ms (angle=${angleDeg}deg, flip=$flipArc, speed=$moveSpeed)');
		ctx.showOutput('Created Osu Slider (angle ${angleDeg}°, flip: $flipArc)');
		return true;
	}

	/**
	 * Checks if a quadratic Bezier arc with angle (30..90 deg) goes outside [40..1240] x [40..680];
	 * if so, flips curve direction.
	 */
	public function shouldFlipOsuCurve(x1:Float, y1:Float, x2:Float, y2:Float, angleDeg:Float):Bool
	{
		var dx:Float = x2 - x1;
		var dy:Float = y2 - y1;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);
		if (dist < 1.0) return false;

		var rad:Float = (angleDeg * 0.5) * Math.PI / 180.0;
		var offsetDist:Float = Math.tan(rad) * (dist * 0.5);
		var nx:Float = -dy / dist;
		var ny:Float = dx / dist;

		var midX:Float = (x1 + x2) * 0.5;
		var midY:Float = (y1 + y2) * 0.5;

		var ctrlX1:Float = midX + nx * offsetDist;
		var ctrlY1:Float = midY + ny * offsetDist;
		return (ctrlX1 < 40 || ctrlX1 > 1240 || ctrlY1 < 40 || ctrlY1 > 680);
	}

	public function computeAutoCurveAngle(x1:Float, y1:Float, x2:Float, y2:Float):Float
	{
		var dx:Float = x2 - x1;
		var dy:Float = y2 - y1;
		var dist:Float = Math.sqrt(dx * dx + dy * dy);
		var t:Float = Math.max(0.0, Math.min(1.0, dist / 900.0));
		return Math.round(30.0 + t * 60.0);
	}

	public function updateSelectedSliderAngle(angleDeg:Float):Void
	{
		if (ctx.selectedNotes.length == 1 && ctx.selectedNotes[0] != null && !ctx.selectedNotes[0].isEvent)
		{
			var osuMeta:Dynamic = ctx.osuNotes.getOsuMetaFromSongData(ctx.selectedNotes[0].songData);
			if (osuMeta != null && osuMeta.osuType == 2)
			{
				osuMeta.angle = angleDeg;
				osuMeta.flipCurve = shouldFlipOsuCurve(osuMeta.x1, osuMeta.y1, osuMeta.x2, osuMeta.y2, angleDeg);
				redrawOsuSliderCurves();
				log.info('Updated selected slider angle to ${angleDeg}deg (flip=${osuMeta.flipCurve})');
			}
		}
	}

	public function redrawOsuSliderCurves():Void
	{
		if (ctx.osuCurvesOverlay == null) return;
		ctx.osuCurvesOverlay.pixels.fillRect(new FlashRectangle(0, 0, ctx.osuCurvesOverlay.width, ctx.osuCurvesOverlay.height), 0x00000000);
		ctx.osuCurvesOverlay.dirty = true;

		if (!ChartMode.isOsu(ctx) || ctx.lineCharMode != 0 || ctx.gridBg == null)
			return;

		var noteStartX:Float = ctx.gridBg.x + (ChartingState.SHOW_EVENT_COLUMN ? ChartingState.GRID_SIZE : 0);
		var gridW:Float = ChartingState.GRID_SIZE * 12;

		for (note in ctx.notes)
		{
			if (note == null || note.isEvent || note.songData == null) continue;
			var meta:Dynamic = ctx.osuNotes.getOsuMetaFromSongData(note.songData);
			if (meta == null || meta.osuType != 2) continue;

			var startSec:Int = 0;
			while (startSec + 1 < ctx.cachedSectionTimes.length && ctx.cachedSectionTimes[startSec + 1] <= note.strumTime)
				startSec++;

			var endTime:Float = note.strumTime + note.sustainLength;
			var endSec:Int = startSec;
			while (endSec + 1 < ctx.cachedSectionTimes.length && ctx.cachedSectionTimes[endSec + 1] <= endTime)
				endSec++;

			if (endSec < ctx.curSec - 1 || startSec > ctx.curSec + 1)
				continue;

			var sx:Float = noteStartX + (meta.x1 / 1280.0) * gridW;
			var sy:Float = ((note.strumTime - ctx.cachedSectionTimes[startSec]) / ctx.cachedSectionCrochets[startSec]) * ChartingState.GRID_SIZE * 4 * ctx.curZoom
				+ ctx.cachedSectionRow[startSec] * ChartingState.GRID_SIZE * ctx.curZoom - ctx.scrollY;

			var ex:Float = noteStartX + (meta.x2 / 1280.0) * gridW;
			var ey:Float = ((endTime - ctx.cachedSectionTimes[endSec]) / ctx.cachedSectionCrochets[endSec]) * ChartingState.GRID_SIZE * 4 * ctx.curZoom
				+ ctx.cachedSectionRow[endSec] * ChartingState.GRID_SIZE * ctx.curZoom - ctx.scrollY;

			var dx:Float = ex - sx;
			var dy:Float = ey - sy;
			var dist:Float = Math.sqrt(dx * dx + dy * dy);
			if (dist < 2.0) continue;

			var angleDeg:Float = (meta.angle != null) ? meta.angle : 45.0;
			var rad:Float = (angleDeg * 0.5) * Math.PI / 180.0;
			var offsetDist:Float = Math.tan(rad) * (dist * 0.5);
			var dirSign:Float = (meta.flipCurve == true) ? -1.0 : 1.0;

			var cx:Float = (sx + ex) * 0.5 + (-dy / dist) * offsetDist * dirSign;
			var cy:Float = (sy + ey) * 0.5 + (dx / dist) * offsetDist * dirSign;

			var steps:Int = 28;
			var prevPx:Float = sx;
			var prevPy:Float = sy;
			for (s in 1...steps + 1)
			{
				var t:Float = s / steps;
				var inv:Float = 1.0 - t;
				var px:Float = inv * inv * sx + 2.0 * inv * t * cx + t * t * ex;
				var py:Float = inv * inv * sy + 2.0 * inv * t * cy + t * t * ey;
				ImportAll.FlxSpriteUtil.drawLine(ctx.osuCurvesOverlay, prevPx, prevPy, px, py, {thickness: 4, color: 0xFF38BDF8});
				prevPx = px;
				prevPy = py;
			}
			ImportAll.FlxSpriteUtil.drawCircle(ctx.osuCurvesOverlay, ex, ey, 8, 0xFF22C55E);
		}
	}
}