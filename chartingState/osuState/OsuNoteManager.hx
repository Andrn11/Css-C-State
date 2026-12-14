package states.editors.chartingState.osuState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles Osu-Slice hit circle and slider circle creation, metadata parsing,
 * and playfield-to-grid column resolution.
 */
class OsuNoteManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('OsuNoteManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function getOsuMetaFromSongData(songData:Array<Dynamic>):Dynamic
	{
		if (songData == null) return null;
		for (i in 3...songData.length)
		{
			var item:Dynamic = songData[i];
			if (item != null && Reflect.isObject(item) && !Std.isOfType(item, String) && Reflect.hasField(item, 'osuType'))
				return item;
		}
		return null;
	}

	public function handleOsuGridClick(strumTime:Float, noteData:Int, typeSelected:String, holdingAlt:Bool, freeX:Bool):Bool
	{
		var coords = ctx.osuGrid.gridToPlayfieldCoords(FlxG.mouse.x, noteData, strumTime, freeX);

		if (ctx.osuNoteKind == 2)
		{
			return ctx.osuSliders.handleSliderClick(strumTime, coords.x, coords.y, coords.noteStartX + coords.rawRelX, typeSelected);
		}
		else
		{
			placeHitCircle(strumTime, coords.x, coords.y, typeSelected, holdingAlt);
			return true;
		}
	}

	public function placeHitCircle(strumTime:Float, screenX:Float, screenY:Float, typeSelected:String, holdingAlt:Bool):EditorMetaNote
	{
		var circleMeta:Dynamic = {
			osuType: 1,
			x: screenX,
			y: screenY
		};
		var circleData:Array<Dynamic> = [strumTime, 1, 0, typeSelected, circleMeta];
		var circleNote:EditorMetaNote = ctx.noteManager.createNote(circleData);

		var didAdd:Bool = false;
		for (num in ctx.sectionFirstNoteID...ctx.notes.length)
		{
			if (ctx.notes[num].strumTime >= strumTime)
			{
				ctx.notes.insert(num, circleNote);
				didAdd = true;
				break;
			}
		}
		if (!didAdd) ctx.notes.push(circleNote);

		if (!holdingAlt)
			ctx.selection.resetSelectedNotes();
		ctx.selectedNotes.push(circleNote);
		ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: [circleNote]});
		ctx.selection.onSelectNote();
		ctx.noteManager.softReloadNotes();

		log.info('Placed Osu Hit Circle at ${Math.round(strumTime)}ms ($screenX, $screenY)');
		return circleNote;
	}
}