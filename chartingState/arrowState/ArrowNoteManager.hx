package states.editors.chartingState.arrowState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles standard Arrow / Multi-Mania note placement and RGB shader updates.
 */
class ArrowNoteManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ArrowNoteManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function placeArrowNote(strumTime:Float, noteData:Int, typeSelected:String, holdingAlt:Bool):EditorMetaNote
	{
		log.info('Added arrow note at time: $strumTime, col: $noteData');
		var didAdd:Bool = false;
		var internalId:Int = ctx.mania.gridColToInternalData(noteData);
		var encodedId:Dynamic = ImportAll.MetaNote.encodeSongDataId(internalId, ctx.mania.getActiveMania());

		var noteSetupData:Array<Dynamic> = [strumTime, encodedId, 0];
		if (typeSelected != null && typeSelected.length > 0)
			noteSetupData.push(typeSelected);

		var noteAdded:EditorMetaNote = ctx.noteManager.createNote(noteSetupData);
		for (num in ctx.sectionFirstNoteID...ctx.notes.length)
		{
			var note = ctx.notes[num];
			if (note.strumTime >= strumTime)
			{
				ctx.notes.insert(num, noteAdded);
				didAdd = true;
				break;
			}
		}
		if (!didAdd) ctx.notes.push(noteAdded);

		if (!holdingAlt)
			ctx.selection.resetSelectedNotes();

		ctx.selectedNotes.push(noteAdded);
		ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: [noteAdded]});
		return noteAdded;
	}

	public function updateNotesRGB():Void
	{
		var disableRGB:Bool = (ctx.panels != null && ctx.panels.noRGBCheckBox != null) ? ctx.panels.noRGBCheckBox.checked : false;
		ImportAll.PlayState.SONG.disableNoteRGB = disableRGB;

		for (note in ctx.notes)
		{
			if (note == null) continue;

			note.rgbShader.enabled = !disableRGB;
			if (note.rgbShader.enabled)
			{
				var data = ImportAll.NoteTypesConfig.loadNoteTypeData(note.noteType);
				if (data == null || data.length < 1) continue;

				for (line in data)
				{
					var prop:String = line.property.join('.');
					if (prop == 'rgbShader.enabled')
						note.rgbShader.enabled = line.value;
				}
			}
		}

		for (note in ctx.strumLineNotes)
			note.rgbShader.enabled = !disableRGB;

		log.info('Updated notes RGB shader state: enabled=${!disableRGB}');
	}
}