package states.editors.chartingState.arrowState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles Psych-Slice / standard Arrow mode toggling and Vortex keyboard note entry.
 */
class ArrowMode
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ArrowMode');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function activateArrowMode():Void
	{
		ChartMode.setMode(ctx, PSYCH_SLICE);
		ctx.osuSliderStartPending = null;
		ctx.lineCharMode = 0;

		// Strip Osu metadata when switching back to Psych-Slice
		var strippedCount:Int = 0;
		var maxLaneUsed:Int = -1;
		for (note in ctx.notes)
		{
			if (note == null || note.isEvent || note.songData == null) continue;
			var meta = ctx.osuNotes.getOsuMetaFromSongData(note.songData);
			if (meta != null)
			{
				note.songData.remove(meta);
				strippedCount++;
			}
			if (note.chartNoteData < 100 && note.chartNoteData > maxLaneUsed)
				maxLaneUsed = note.chartNoteData;
		}
		if (strippedCount > 0)
			log.info('Stripped Osu metadata from $strippedCount note(s) on switch to Psych-Slice');

		// Restore 4K if Osu-Slice had forced 12K and no notes use >4K lanes
		if (ImportAll.PlayState.SONG != null && maxLaneUsed < 4)
		{
			ImportAll.PlayState.SONG.mania = 4;
			ctx.maniaCount = 4;
			if (ctx.panels != null && ctx.panels.maniaButton != null)
				ctx.panels.maniaButton.text.text = 'Mania: 4K (Click +1)';
		}

		ctx.arrowGrid.rebuildGridLayout();
		ctx.noteManager.reloadNotes();
		ctx.showOutput('ChartType switched to: Psych-Slice');
	}

	public function handleVortexInput(keysPressedBuffer:Array<Bool>):Void
	{
		var typeSelected:String = null;
		if (ctx.panels != null && ctx.panels.noteTypeDropDown != null && ctx.noteTypes != null)
		{
			typeSelected = ctx.noteTypes[ctx.panels.noteTypeDropDown.selectedIndex];
			if (typeSelected != null)
			{
				typeSelected = typeSelected.trim();
				if (typeSelected.length < 1) typeSelected = null;
			}
		}

		var sectionStart:Float = ctx.cachedSectionTimes[ctx.curSec];
		var strumTime:Float = ImportAll.Conductor.songPosition - sectionStart;
		strumTime -= strumTime % (ImportAll.Conductor.stepCrochet * 16 / ctx.curQuant);
		strumTime += sectionStart;

		log.info('Vortex editor press at time: $strumTime');
		var deletedNotes:Array<EditorMetaNote> = [];
		var addedNotes:Array<EditorMetaNote> = [];

		for (num => press in keysPressedBuffer)
		{
			if (!press) continue;

			// Try to find a note to delete first
			var didDelete:Bool = false;
			for (note in ctx.curRenderedNotes)
			{
				if (note == null || note.isEvent) continue;

				if (note.songData[1] == num && Math.abs(strumTime - note.strumTime) < 1)
				{
					deletedNotes.push(note);
					didDelete = true;
					break;
				}
			}

			if (didDelete) continue;

			// If no notes were found, add a new one in its place
			var didAdd:Bool = false;
			var noteSetupData:Array<Dynamic> = [strumTime, num, 0];
			if (typeSelected != null) noteSetupData.push(typeSelected);

			var noteAdded:EditorMetaNote = ctx.noteManager.createNote(noteSetupData);
			for (idx in ctx.sectionFirstNoteID...ctx.notes.length)
			{
				var note = ctx.notes[idx];
				if (note.strumTime >= strumTime)
				{
					ctx.notes.insert(idx, noteAdded);
					didAdd = true;
					break;
				}
			}
			if (!didAdd) ctx.notes.push(noteAdded);
			addedNotes.push(noteAdded);
		}

		if (deletedNotes.length > 0)
		{
			var wasSelected:Bool = false;
			for (note in deletedNotes)
			{
				if (ctx.selectedNotes.contains(note))
				{
					ctx.selectedNotes.remove(note);
					wasSelected = true;
				}
				ctx.notes.remove(note);
			}
			if (wasSelected) ctx.selection.onSelectNote();
			ctx.undoRedo.addUndoAction(DELETE_NOTE, {notes: deletedNotes});
		}
		if (addedNotes.length > 0)
			ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: addedNotes});

		ctx.noteManager.softReloadNotes(true);
	}
}