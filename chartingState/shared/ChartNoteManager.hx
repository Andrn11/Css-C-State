package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Core manager for creating, positioning, reloading, dragging/moving,
 * and cloning notes and events across both Psych-Slice and Osu-Slice modes.
 */
class ChartNoteManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartNoteManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function reloadNotes():Void
	{
		ctx.selectedNotes = [];
		for (note in ctx.notes) if (note != null) note.destroy();
		for (event in ctx.events) if (event != null) event.destroy();
		ctx.notes = [];
		ctx.events = [];
		ctx.undoRedo.clear();

		for (secNum => section in ImportAll.PlayState.SONG.notes)
			for (note in section.sectionNotes)
				if (note != null)
					ctx.notes.push(createNote(note, secNum));

		for (eventNum => event in ImportAll.PlayState.SONG.events)
			if (event != null && (ctx.cachedSectionTimes.length < 1 || event[0] < ctx.cachedSectionTimes[ctx.cachedSectionTimes.length - 1]))
				ctx.events.push(createEvent(event));

		ctx.notes.sort(ImportAll.PlayState.sortByTime);
		ctx.events.sort(ImportAll.PlayState.sortByTime);

		log.info('Reloaded notes (${ctx.notes.length}) and events (${ctx.events.length})');
		ctx.sectionManager.loadSection();
	}

	public function createNote(note:Dynamic, ?secNum:Null<Int> = null):EditorMetaNote
	{
		if (secNum == null) secNum = ctx.curSec;
		var section = ImportAll.PlayState.SONG.notes[secNum];
		var curMania:Int = ctx.mania.getActiveMania();

		var daStrumTime:Float = note[0];
		var osuMeta:Dynamic = ChartMode.isOsu(ctx) ? ctx.osuNotes.getOsuMetaFromSongData(note) : null;
		var internalData:Int = 0;
		var gottaHitNote:Bool = true;
		var daNoteData:Int = 0;

		if (ChartMode.isOsu(ctx))
		{
			var rawId:Int = Std.int(note[1]);
			if (rawId >= 4 && rawId <= 7 && osuMeta == null)
			{
				gottaHitNote = false;
				internalData = rawId;
				daNoteData = rawId % 4;
			}
			else
			{
				gottaHitNote = true;
				var screenX:Float = (osuMeta != null && osuMeta.x1 != null) ? osuMeta.x1 : ((osuMeta != null && osuMeta.x != null) ? osuMeta.x : 640.0);
				var col12:Int = ctx.osuGrid.screenXToGridColumn(screenX);
				internalData = col12;
				daNoteData = col12 % 4;
			}
		}
		else
		{
			internalData = ImportAll.MetaNote.decodeSongDataId(note[1], curMania);
			gottaHitNote = (curMania > 4) ? (internalData < 100) : (internalData < 4);
			daNoteData = (curMania > 4) ? (gottaHitNote ? internalData : (internalData - 100)) : (internalData % 4);
		}

		var swagNote:EditorMetaNote = new EditorMetaNote(daStrumTime, daNoteData, note);
		swagNote.chartNoteData = internalData;
		swagNote.mustPress = gottaHitNote;
		swagNote.setSustainLength(note[2], ctx.cachedSectionCrochets[secNum] / 4, ctx.curZoom);
		swagNote.gfNote = (section != null && section.gfSection && gottaHitNote == section.mustHitSection);
		swagNote.noteType = note[3];
		swagNote.scrollFactor.x = 0;
		var txt:FlxText = swagNote.findNoteTypeText(swagNote.noteType != null ? ctx.noteTypes.indexOf(swagNote.noteType) : 0);
		if (txt != null) txt.visible = ctx.showNoteTypeLabels;

		swagNote.updateHitbox();
		if (swagNote.width > swagNote.height)
			swagNote.setGraphicSize(ChartingState.GRID_SIZE);
		else
			swagNote.setGraphicSize(0, ChartingState.GRID_SIZE);

		swagNote.updateHitbox();
		swagNote.active = false;
		positionNoteXByData(swagNote);
		positionNoteYOnTime(swagNote, secNum);
		return swagNote;
	}

	public function positionEventX(swagEvent:EditorEventNote):Void
	{
		if (swagEvent == null || ctx.gridBg == null) return;
		swagEvent.x = ctx.gridBg.x;
		if (swagEvent.eventText != null)
			swagEvent.eventText.x = swagEvent.x - swagEvent.eventText.width - 10;
	}

	public function createEvent(event:Dynamic):EditorEventNote
	{
		var daStrumTime:Float = Math.max(0, event[0]);
		event[0] = daStrumTime;
		var swagEvent:EditorEventNote = new EditorEventNote(daStrumTime, event);
		swagEvent.scrollFactor.x = 0;
		swagEvent.active = false;
		positionEventX(swagEvent);

		var secNum:Int = 0;
		for (i in 1...ctx.cachedSectionTimes.length)
		{
			if (ctx.cachedSectionTimes[i] > daStrumTime) break;
			secNum++;
		}
		positionNoteYOnTime(swagEvent, secNum);
		return swagEvent;
	}

	public function placeEventAt(strumTime:Float, holdingAlt:Bool):EditorEventNote
	{
		var clampedTime:Float = Math.max(0, strumTime);
		log.info('Added event at time: $clampedTime');
		var didAdd:Bool = false;

		var evIdx:Int = (ctx.panels != null && ctx.panels.eventDropDown != null)
			? Std.int(Math.max(ctx.panels.eventDropDown.selectedIndex, 0))
			: 0;
		var v1:String = (ctx.panels != null && ctx.panels.value1InputText != null) ? ctx.panels.value1InputText.text : '';
		var v2:String = (ctx.panels != null && ctx.panels.value2InputText != null) ? ctx.panels.value2InputText.text : '';

		var eventAdded:EditorEventNote = createEvent([clampedTime, [[ctx.eventsList[evIdx][0], v1, v2]]]);
		for (num in ctx.sectionFirstEventID...ctx.events.length)
		{
			var event = ctx.events[num];
			if (event.strumTime >= clampedTime)
			{
				ctx.events.insert(num, eventAdded);
				didAdd = true;
				break;
			}
		}
		if (!didAdd) ctx.events.push(eventAdded);

		if (!holdingAlt)
			ctx.selection.resetSelectedNotes();

		ctx.selectedNotes.push(eventAdded);
		ctx.undoRedo.addUndoAction(ADD_NOTE, {events: [eventAdded]});
		return eventAdded;
	}

	public function softReloadNotes(onlyCurrent:Bool = false):Void
	{
		if (!onlyCurrent) ctx.behindRenderedNotes.clear();
		ctx.curRenderedNotes.clear();

		var minTime:Float = getMinNoteTime(ctx.curSec);
		var maxTime:Float = getMaxNoteTime(ctx.curSec);
		function curSecFilter(note:EditorMetaNote)
		{
			return (note.strumTime >= minTime && note.strumTime < maxTime);
		}

		var firstNote:Bool = false;
		var firstEvent:Bool = false;
		ctx.sectionFirstNoteID = 0;
		ctx.sectionFirstEventID = 0;
		for (num => note in ctx.notes)
		{
			if (note != null && curSecFilter(note))
			{
				if (!firstNote)
				{
					ctx.sectionFirstNoteID = num;
					firstNote = true;
				}
				ctx.curRenderedNotes.add(note);
				note.alpha = (note.strumTime >= ImportAll.Conductor.songPosition) ? 1 : 0.6;
				if (note.hasSustain) note.updateSustainToZoom(ctx.cachedSectionCrochets[ctx.curSec] / 4, ctx.curZoom);
			}
		}

		if (ChartingState.SHOW_EVENT_COLUMN)
		{
			for (num => event in ctx.events)
			{
				if (event != null && curSecFilter(event))
				{
					if (!firstEvent)
					{
						ctx.sectionFirstEventID = num;
						firstEvent = true;
					}
					positionEventX(event);
					ctx.curRenderedNotes.add(event);
					event.alpha = (event.strumTime >= ImportAll.Conductor.songPosition) ? 1 : 0.6;
					event.eventText.visible = true;
				}
			}
		}

		if (!onlyCurrent)
		{
			if (ctx.showPreviousSection || ctx.showNextSection)
			{
				var prevMinTime:Float = getMinNoteTime(ctx.curSec - 1);
				var prevMaxTime:Float = getMaxNoteTime(ctx.curSec - 1);
				var nextMinTime:Float = getMinNoteTime(ctx.curSec + 1);
				var nextMaxTime:Float = getMaxNoteTime(ctx.curSec + 1);
				function otherSecFilter(note:EditorMetaNote)
				{
					return (ctx.prevGridBg.visible && (note.strumTime >= prevMinTime && note.strumTime < prevMaxTime)) ||
						(ctx.nextGridBg.visible && (note.strumTime >= nextMinTime && note.strumTime < nextMaxTime));
				}

				for (note in ctx.notes.filter(otherSecFilter))
				{
					ctx.behindRenderedNotes.add(note);
					note.alpha = 0.4;
					if (note.hasSustain) note.updateSustainToZoom(ctx.cachedSectionCrochets[ctx.curSec] / 4, ctx.curZoom);
				}

				if (ChartingState.SHOW_EVENT_COLUMN)
				{
					for (event in ctx.events.filter(otherSecFilter))
					{
						positionEventX(event);
						ctx.behindRenderedNotes.add(event);
						event.alpha = 0.4;
						event.eventText.visible = false;
					}
				}
			}
		}
	}

	public function getMinNoteTime(sec:Int):Float
	{
		var minTime:Float = Math.NEGATIVE_INFINITY;
		if (sec > 0)
			minTime = ctx.cachedSectionTimes[sec];
		return minTime;
	}

	public function getMaxNoteTime(sec:Int):Float
	{
		var maxTime:Float = Math.POSITIVE_INFINITY;
		if (sec < ctx.cachedSectionTimes.length)
			maxTime = ctx.cachedSectionTimes[sec + 1];
		return maxTime;
	}

	public function positionNoteXByData(note:EditorMetaNote, ?data:Null<Int> = null):Void
	{
		if (note.isEvent)
		{
			positionEventX(cast(note, EditorEventNote));
			return;
		}

		var internalData:Int = (data != null) ? data : note.chartNoteData;
		var col:Int = ctx.mania.internalDataToGridCol(internalData);

		if (col < 0)
		{
			note.visible = false;
			return;
		}
		note.visible = true;

		var noteX:Float = ctx.gridBg.x + (ChartingState.GRID_SIZE - note.width) / 2;
		if (ChartingState.SHOW_EVENT_COLUMN) noteX += ChartingState.GRID_SIZE;

		noteX += ChartingState.GRID_SIZE * col;
		note.x = noteX;
	}

	public function positionNoteYOnTime(note:EditorMetaNote, section:Int):Void
	{
		var time:Float = note.strumTime - ctx.cachedSectionTimes[section];
		var noteY:Float = (time / ctx.cachedSectionCrochets[section]) * ChartingState.GRID_SIZE * 4 * ctx.curZoom;
		noteY += ctx.cachedSectionRow[section] * ChartingState.GRID_SIZE * ctx.curZoom;
		noteY = Math.max(noteY, -150);
		note.y = noteY + (ChartingState.GRID_SIZE / 2 - note.height / 2);
		note.chartY = noteY;
	}

	public function moveSelectedNotes(noteData:Int = 0, lastY:Float):Void
	{
		var originalNotes:Array<EditorMetaNote> = [];
		var originalEvents:Array<EditorEventNote> = [];
		var movedNotes:Array<EditorMetaNote> = [];
		var movedEvents:Array<EditorEventNote> = [];
		for (note in ctx.selectedNotes)
		{
			if (note == null) continue;

			if (!note.isEvent)
			{
				ctx.notes.remove(note);
				var secNum:Int = 0;
				for (time in ctx.cachedSectionTimes)
				{
					if (time > note.strumTime) break;
					secNum++;
				}
				originalNotes.push(note);
				var mov:EditorMetaNote = createNote(note.songData, secNum);
				ctx.movingNotes.add(mov);
				movedNotes.push(mov);
			}
			else
			{
				ctx.events.remove(cast(note, EditorEventNote));
				originalEvents.push(cast(note, EditorEventNote));
				var mov:EditorEventNote = createEvent(note.songData);
				ctx.movingNotes.add(mov);
				movedEvents.push(mov);
			}
		}
		ctx.selectedNotes = ctx.movingNotes.members.copy();
		ctx.isMovingNotes = true;
		ctx.movingNotesLastY = lastY;
		ctx.movingNotesLastData = noteData;
		ctx.movingNotes.sort(cast ImportAll.PlayState.sortByTime);
		ctx.undoRedo.addUndoAction(MOVE_NOTE, {
			originalNotes: originalNotes,
			originalEvents: originalEvents,
			movedNotes: movedNotes,
			movedEvents: movedEvents
		});
		softReloadNotes();
		log.info('Started dragging ${ctx.selectedNotes.length} selected item(s)');
	}

	public function stopMovingNotes():Void
	{
		if (!ctx.isMovingNotes) return;
		ctx.movingNotes.forEachAlive(function(note:EditorMetaNote)
		{
			if (!note.isEvent)
				ctx.notes.push(note);
			else
				ctx.events.push(cast(note, EditorEventNote));
		});
		ctx.notes.sort(ImportAll.PlayState.sortByTime);
		ctx.events.sort(ImportAll.PlayState.sortByTime);
		ctx.movingNotes.clear();
		ctx.isMovingNotes = false;
		softReloadNotes();
		log.info('Finished dragging notes');
	}

	public function makeNoteDataCopy(originalData:Array<Dynamic>, isEvent:Bool):Array<Dynamic>
	{
		var dataCopy:Array<Dynamic> = originalData.copy();
		if (isEvent)
		{
			var eventGrp:Array<Array<Dynamic>> = cast dataCopy[1].copy();
			for (num => subEvent in eventGrp)
				eventGrp[num] = subEvent.copy();

			dataCopy[1] = eventGrp;
		}
		return dataCopy;
	}
}