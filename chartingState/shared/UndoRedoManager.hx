package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages the 15-step undo/redo history stack for note/event additions, deletions,
 * movements, and selection changes.
 */
class UndoRedoManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('UndoRedoManager');

	public var undoActions:Array<UndoStruct> = [];
	public var currentUndo:Int = 0;

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function clear():Void
	{
		undoActions = [];
		currentUndo = 0;
	}

	public function addUndoAction(action:UndoAction, data:Dynamic):Void
	{
		function destroyFromArr(arr:Array<EditorMetaNote>)
		{
			if (arr == null || arr.length < 1) return;
			for (note in arr)
				if (note != null)
					note.destroy();
		}

		if (currentUndo > 0) undoActions = undoActions.slice(currentUndo);
		currentUndo = 0;
		undoActions.insert(0, {action: action, data: data});

		while (undoActions.length > 15)
		{
			var lastAction:UndoStruct = undoActions.pop();
			if (lastAction != null)
			{
				switch (lastAction.action)
				{
					case DELETE_NOTE:
						destroyFromArr(lastAction.data.notes);
						destroyFromArr(lastAction.data.events);
					case MOVE_NOTE:
						destroyFromArr(lastAction.data.originalNotes);
						destroyFromArr(lastAction.data.originalEvents);
					default:
				}
			}
		}
	}

	public function undo():Void
	{
		if (ctx.isMovingNotes || currentUndo >= undoActions.length)
		{
			FlxG.sound.play(ImportAll.Paths.sound('cancelMenu'), 0.4);
			return;
		}

		var action:UndoStruct = undoActions[currentUndo];
		switch (action.action)
		{
			case ADD_NOTE:
				actionRemoveNotes(action.data.notes, action.data.events);

			case DELETE_NOTE:
				actionPushNotes(action.data.notes, action.data.events);

			case MOVE_NOTE:
				actionRemoveNotes(action.data.movedNotes, action.data.movedEvents);
				actionPushNotes(action.data.originalNotes, action.data.originalEvents);
				ctx.selection.onSelectNote();

			case SELECT_NOTE:
				ctx.selection.resetSelectedNotes();
				ctx.selectedNotes = action.data.old;
				if (ctx.lockedEvents)
					ctx.selectedNotes = ctx.selectedNotes.filter((note:EditorMetaNote) -> !note.isEvent);
				ctx.selection.onSelectNote();
		}
		log.info('Undo #${currentUndo + 1}: ${action.action}');
		ctx.showOutput('Undo #${currentUndo + 1}: ${action.action}');
		FlxG.sound.play(ImportAll.Paths.sound('scrollMenu'), 0.4);
		currentUndo++;
	}

	public function redo():Void
	{
		if (ctx.isMovingNotes || currentUndo < 1)
		{
			FlxG.sound.play(ImportAll.Paths.sound('cancelMenu'), 0.4);
			return;
		}

		currentUndo--;
		var action:UndoStruct = undoActions[currentUndo];
		switch (action.action)
		{
			case ADD_NOTE:
				actionPushNotes(action.data.notes, action.data.events);

			case DELETE_NOTE:
				actionRemoveNotes(action.data.notes, action.data.events);

			case MOVE_NOTE:
				actionRemoveNotes(action.data.originalNotes, action.data.originalEvents);
				actionPushNotes(action.data.movedNotes, action.data.movedEvents);
				ctx.selection.onSelectNote();

			case SELECT_NOTE:
				ctx.selection.resetSelectedNotes();
				ctx.selectedNotes = action.data.current;
				if (ctx.lockedEvents)
					ctx.selectedNotes = ctx.selectedNotes.filter((note:EditorMetaNote) -> !note.isEvent);
				ctx.selection.onSelectNote();
		}
		log.info('Redo #${currentUndo + 1}: ${action.action}');
		ctx.showOutput('Redo #${currentUndo + 1}: ${action.action}');
		FlxG.sound.play(ImportAll.Paths.sound('scrollMenu'), 0.4);
	}

	public function actionPushNotes(dataNotes:Array<EditorMetaNote>, dataEvents:Array<EditorEventNote>):Void
	{
		ctx.selection.resetSelectedNotes();
		if (dataNotes != null && dataNotes.length > 0)
		{
			for (note in dataNotes)
			{
				if (note != null)
				{
					ctx.notes.push(note);
					ctx.selectedNotes.push(note);
					note.songData[0] = note.strumTime;
					if (!ChartMode.isOsu(ctx))
						note.songData[1] = ImportAll.MetaNote.encodeSongDataId(note.chartNoteData, ctx.mania.getActiveMania());
				}
			}
			ctx.notes.sort(ImportAll.PlayState.sortByTime);
		}
		if (dataEvents != null && dataEvents.length > 0)
		{
			for (event in dataEvents)
			{
				if (event != null)
				{
					ctx.events.push(event);
					ctx.selectedNotes.push(event);
					event.songData[0] = event.strumTime;
				}
			}
			ctx.events.sort(ImportAll.PlayState.sortByTime);
		}
		ctx.noteManager.softReloadNotes();
	}

	public function actionRemoveNotes(dataNotes:Array<EditorMetaNote>, dataEvents:Array<EditorEventNote>):Void
	{
		if (dataNotes != null && dataNotes.length > 0)
		{
			for (note in dataNotes)
			{
				if (note != null)
				{
					ctx.notes.remove(note);
					ctx.selectedNotes.remove(note);

					if (note.exists)
					{
						note.colorTransform.redMultiplier = note.colorTransform.greenMultiplier = note.colorTransform.blueMultiplier = 1;
						if (note.animation.curAnim != null) note.animation.curAnim.curFrame = 0;
					}
				}
			}
		}
		if (dataEvents != null && dataEvents.length > 0)
		{
			for (event in dataEvents)
			{
				if (event != null)
				{
					ctx.events.remove(event);
					ctx.selectedNotes.remove(event);

					if (event.exists)
					{
						event.colorTransform.redMultiplier = event.colorTransform.greenMultiplier = event.colorTransform.blueMultiplier = 1;
						if (event.animation.curAnim != null) event.animation.curAnim.curFrame = 0;
					}
				}
			}
		}
		ctx.noteManager.softReloadNotes();
	}

	public function actionReplaceNotes(oldNote:EditorMetaNote, newNote:EditorMetaNote):Void
	{
		for (act in undoActions)
		{
			for (field in Reflect.fields(act.data))
			{
				var fld:Array<EditorMetaNote> = cast Reflect.field(act.data, field);
				if (fld != null && fld.length > 0)
					for (num => actNote in fld)
						if (actNote == oldNote)
							fld[num] = newNote;
			}
		}
	}
}