package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages note/event selection, rubber-band selection box, full-song selection,
 * A->B range selection, copy/cut/paste, and selection pulse animation.
 */
class NoteSelectionManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('NoteSelectionManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function resetSelectedNotes():Void
	{
		for (note in ctx.selectedNotes)
		{
			if (note == null || !note.exists) continue;

			note.colorTransform.redMultiplier = note.colorTransform.greenMultiplier = note.colorTransform.blueMultiplier = 1;
			if (note.animation.curAnim != null) note.animation.curAnim.curFrame = 0;
		}
		ctx.selectedNotes = [];
		onSelectNote();
		ctx.forceDataUpdate = true;
	}

	public function onSelectNote():Void
	{
		if (ctx.panels == null) return;

		if (ctx.selectedNotes.length == 1)
		{
			var note:EditorMetaNote = ctx.selectedNotes[0];
			if (ctx.panels.strumTimeStepper != null)
				ctx.panels.strumTimeStepper.value = note.strumTime;

			if (!note.isEvent)
			{
				if (ctx.panels.susLengthStepper != null)
					ctx.panels.susLengthLastVal = ctx.panels.susLengthStepper.value = note.sustainLength;
				if (ctx.panels.noteTypeDropDown != null)
					ctx.panels.noteTypeDropDown.selectedIndex = Std.int(Math.max(0, ctx.noteTypes.indexOf(note.noteType)));
			}
			else
			{
				updateSelectedEventText();
			}
		}
		else if (ctx.selectedNotes.length > 1)
		{
			if (ctx.panels.susLengthStepper != null)
			{
				ctx.panels.susLengthStepper.min = -ctx.panels.susLengthStepper.max;
				ctx.panels.susLengthLastVal = ctx.panels.susLengthStepper.value = 0;
			}
			if (ctx.panels.strumTimeStepper != null)
				ctx.panels.strumTimeStepper.value = ctx.selectedNotes[0].strumTime;
			if (ctx.panels.noteTypeDropDown != null)
				ctx.panels.noteTypeDropDown.selectedLabel = '';
			if (ctx.panels.eventDropDown != null)
				ctx.panels.eventDropDown.selectedLabel = '';
			if (ctx.panels.value1InputText != null)
				ctx.panels.value1InputText.text = '';
			if (ctx.panels.value2InputText != null)
				ctx.panels.value2InputText.text = '';
		}
		ctx.forceDataUpdate = true;
	}

	public function updateSelectedEventText():Void
	{
		if (ctx.panels == null || ctx.panels.selectedEventText == null) return;

		if (ctx.selectedNotes.length == 1 && ctx.selectedNotes[0].isEvent)
		{
			var eventNote:EditorEventNote = cast(ctx.selectedNotes[0], EditorEventNote);
			ctx.curEventSelected = Std.int(ImportAll.FlxMath.bound(ctx.curEventSelected, 0, eventNote.events.length - 1));
			ctx.panels.selectedEventText.text = 'Selected Event: ${ctx.curEventSelected + 1} / ${eventNote.events.length}';
			ctx.panels.selectedEventText.visible = true;

			var myEvent:Array<String> = eventNote.events[ctx.curEventSelected];
			if (myEvent != null)
			{
				var eventName:String = (myEvent[0] != null) ? myEvent[0] : '';
				for (num => event in ctx.eventsList)
				{
					if (event[0] == eventName)
					{
						ctx.panels.eventDropDown.selectedIndex = num;
						break;
					}
				}
				ctx.panels.value1InputText.text = (myEvent[1] != null) ? myEvent[1] : '';
				ctx.panels.value2InputText.text = (myEvent[2] != null) ? myEvent[2] : '';
			}
		}
		else
		{
			ctx.panels.selectedEventText.visible = false;
		}
	}

	public function updateSelectionBox():Void
	{
		var diffX:Float = FlxG.mouse.viewX - ctx.selectionStart.x;
		var diffY:Float = FlxG.mouse.viewY - ctx.selectionStart.y;
		ctx.selectionBox.setPosition(ctx.selectionStart.x, ctx.selectionStart.y);

		if (diffX < 0)
		{
			diffX = Math.abs(diffX);
			ctx.selectionBox.x -= diffX;
		}
		if (diffY < 0)
		{
			diffY = Math.abs(diffY);
			ctx.selectionBox.y -= diffY;
		}
		ctx.selectionBox.scale.set(diffX, diffY);
		ctx.selectionBox.updateHitbox();
	}

	public function selectAllInSection():Void
	{
		var sel = ctx.selectedNotes.copy();
		resetSelectedNotes();
		for (note in ctx.curRenderedNotes)
		{
			if (note != null && note.visible && (!note.isEvent || !ctx.lockedEvents))
				ctx.selectedNotes.push(note);
		}
		ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
		onSelectNote();
		log.info('Selected ${ctx.selectedNotes.length} item(s) in section ${ctx.curSec}');
		ctx.showOutput('Selected ${ctx.selectedNotes.length} item(s) in section');
	}

	public function selectAllSongNotes():Void
	{
		var sel = ctx.selectedNotes.copy();
		resetSelectedNotes();

		var curMania:Int = ctx.mania.getActiveMania();
		for (note in ctx.notes)
		{
			if (note == null) continue;
			if (curMania > 4)
			{
				if (ctx.lineCharMode == 0 && note.chartNoteData >= 100) continue;
				if (ctx.lineCharMode == 1 && note.chartNoteData < 100) continue;
			}
			ctx.selectedNotes.push(note);
		}

		ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
		onSelectNote();
		log.info('Selected all ${ctx.selectedNotes.length} notes across song');
		ctx.showOutput('Tools: Selected ALL ${ctx.selectedNotes.length} notes in song!');
	}

	public function selectNotesRangeAB():Void
	{
		var anchors:Array<EditorMetaNote> = ctx.selectedNotes.filter((n:EditorMetaNote) -> n != null && !n.isEvent);
		if (anchors.length < 2)
		{
			ctx.showOutput('Select Note A and Note B first (Shift+Click), then press Alt+A!', true);
			return;
		}

		anchors.sort(ImportAll.PlayState.sortByTime);
		var firstNote:EditorMetaNote = anchors[0];
		var lastNote:EditorMetaNote = anchors[anchors.length - 1];

		var minT:Float = firstNote.strumTime - 0.5;
		var maxT:Float = lastNote.strumTime + 0.5;
		var curMania:Int = ctx.mania.getActiveMania();
		var targetIsPlayer:Bool = ctx.mania.isPlayerSideInternalId(firstNote.chartNoteData, curMania);

		var sel = ctx.selectedNotes.copy();
		resetSelectedNotes();

		for (note in ctx.notes)
		{
			if (note == null) continue;
			if (note.strumTime >= minT && note.strumTime <= maxT)
			{
				if (ctx.mania.isPlayerSideInternalId(note.chartNoteData, curMania) == targetIsPlayer)
					ctx.selectedNotes.push(note);
			}
		}

		ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
		onSelectNote();
		var sideLabel:String = targetIsPlayer ? 'Player/BF' : 'Opponent';
		log.info('Selected ${ctx.selectedNotes.length} $sideLabel notes in range [${Math.round(minT)}..${Math.round(maxT)}]');
		ctx.showOutput('Selected ${ctx.selectedNotes.length} $sideLabel notes from A to B!');
	}

	public function copySelectedNotes(isCut:Bool):Void
	{
		if (ctx.selectedNotes.length < 1) return;

		ctx.copiedNotes = [];
		ctx.copiedEvents = [];
		var pushedNotes:Array<Array<Dynamic>> = [];

		for (note in ctx.selectedNotes)
		{
			if (note == null) continue;

			var copied:Array<Dynamic> = ctx.noteManager.makeNoteDataCopy(note.songData, note.isEvent);
			pushedNotes.push(copied);
			if (note.isEvent) ctx.copiedEvents.push(copied);
			else ctx.copiedNotes.push(copied);
		}
		pushedNotes.sort((a:Array<Dynamic>, b:Array<Dynamic>) -> ImportAll.FlxSort.byValues(ImportAll.FlxSort.ASCENDING, a[0], b[0]));

		var minTime:Float = pushedNotes[0][0];
		for (note in pushedNotes)
			note[0] -= minTime;

		log.info('${isCut ? "Cut" : "Copied"} ${ctx.copiedNotes.length} note(s) and ${ctx.copiedEvents.length} event(s)');
		if (!isCut)
			ctx.showOutput('Copied ${ctx.copiedNotes.length} note(s) & ${ctx.copiedEvents.length} event(s)');
	}

	public function pasteFromClipboard():Void
	{
		if (ctx.copiedNotes.length < 1 && ctx.copiedEvents.length < 1) return;

		ctx.selectionBox.visible = false;
		ctx.noteManager.stopMovingNotes();
		resetSelectedNotes();
		ctx.selectedNotes = ctx.sectionManager.pasteCopiedNotesToSection(true, true, false);
		ctx.selectedNotes.sort(ImportAll.PlayState.sortByTime);

		if (ctx.selectedNotes.length > 0)
		{
			var didFind:Bool = false;
			var minNoteData:Int = 999999;
			for (note in ctx.selectedNotes)
			{
				if (note == null || note.isEvent) continue;

				if (minNoteData > note.chartNoteData) minNoteData = note.chartNoteData;
				didFind = true;
			}
			if (!didFind) minNoteData = 0;

			var startGridCol:Int = ctx.mania.internalDataToGridCol(minNoteData);
			if (startGridCol < 0) startGridCol = 0;

			var pushedNotes:Array<EditorMetaNote> = [];
			var pushedEvents:Array<EditorEventNote> = [];
			for (note in ctx.selectedNotes)
			{
				if (note == null) continue;

				if (!note.isEvent)
					pushedNotes.push(note);
				else
					pushedEvents.push(cast(note, EditorEventNote));
			}
			ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: pushedNotes, events: pushedEvents});
			ctx.noteManager.moveSelectedNotes(startGridCol, ctx.selectedNotes[0].y);
		}
	}

	public function deleteSelectedNotes():Void
	{
		if (ctx.selectedNotes.length < 1) return;

		var removedNotes:Array<EditorMetaNote> = [];
		var removedEvents:Array<EditorEventNote> = [];
		while (ctx.selectedNotes.length > 0)
		{
			var note:EditorMetaNote = ctx.selectedNotes[0];
			ctx.selectedNotes.shift();
			if (note == null) continue;

			var kind:String = !note.isEvent ? 'note' : 'event';
			log.info('Removed $kind at time: ${note.strumTime}');
			if (!note.isEvent)
			{
				ctx.notes.remove(note);
				removedNotes.push(note);
			}
			else
			{
				var ev:EditorEventNote = cast(note, EditorEventNote);
				ctx.events.remove(ev);
				removedEvents.push(ev);
			}
		}
		ctx.movingNotes.clear();
		ctx.isMovingNotes = false;
		ctx.selectedNotes = [];
		onSelectNote();
		ctx.noteManager.softReloadNotes();
		ctx.undoRedo.addUndoAction(DELETE_NOTE, {notes: removedNotes, events: removedEvents});
	}

	public function updateSelectionVisuals(elapsed:Float, qPress:Bool, ePress:Bool, shiftHeld:Bool):Void
	{
		if (ctx.selectedNotes.length > 0)
		{
			ctx.noteSelectionSine += elapsed;
			var sineValue:Float = 0.75 + Math.cos(Math.PI * ctx.noteSelectionSine * (ctx.isMovingNotes ? 8 : 2)) / 4;

			var addSus:Float = (shiftHeld ? 4 : 1) * (ImportAll.Conductor.stepCrochet / 2);
			if (qPress) addSus *= -1;

			if (qPress != ePress && ctx.selectedNotes.length != 1 && ctx.panels != null && ctx.panels.susLengthStepper != null)
				ctx.panels.susLengthStepper.value += addSus;

			var noteSec:Int = 0;
			for (note in ctx.selectedNotes)
			{
				if (note == null || !note.exists) continue;

				if (!note.isEvent)
				{
					if (qPress != ePress)
					{
						while (ctx.cachedSectionTimes.length > noteSec + 1 && ctx.cachedSectionTimes[noteSec + 1] <= note.strumTime)
							noteSec++;

						note.setSustainLength(note.sustainLength + addSus, ctx.cachedSectionCrochets[noteSec] / 4, ctx.curZoom);
						if (ctx.selectedNotes.length == 1 && ctx.panels != null && ctx.panels.susLengthStepper != null)
							ctx.panels.susLengthStepper.value = note.sustainLength;
					}
					note.animation.update(elapsed);
				}
				note.colorTransform.redMultiplier = note.colorTransform.greenMultiplier = note.colorTransform.blueMultiplier = sineValue;
			}
		}
		else
		{
			ctx.noteSelectionSine = 0;
		}
	}
}