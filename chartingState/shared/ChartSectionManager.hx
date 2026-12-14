package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages section timing cache, BPM/beats recalculation, note time adaptation,
 * and section-level operations (copy, paste, clear, swap, duet, mirror).
 */
class ChartSectionManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartSectionManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public inline function getCurChartSection():SwagSectionData
	{
		return (ImportAll.PlayState.SONG != null && ImportAll.PlayState.SONG.notes != null) ? ImportAll.PlayState.SONG.notes[ctx.curSec] : null;
	}

	public function cacheSections():Void
	{
		var time:Float = 0;
		var row:Int = 0;
		ctx.cachedSectionRow = [];
		ctx.cachedSectionTimes = [];
		ctx.cachedSectionCrochets = [];
		ctx.cachedSectionBPMs = [];

		if (ImportAll.PlayState.SONG == null)
		{
			ctx.cachedSectionRow.push(0);
			ctx.cachedSectionTimes.push(0);
			ctx.cachedSectionCrochets.push(0);
			ctx.cachedSectionBPMs.push(0);
			return;
		}

		var bpm:Float = ImportAll.PlayState.SONG.bpm;
		var reachedLimit:Bool = false;
		for (secNum => section in ImportAll.PlayState.SONG.notes)
		{
			var secs:Null<Float> = cast section.sectionBeats;
			if (secs == null || Math.isNaN(secs) || secs <= 0) section.sectionBeats = 4;

			if (section.changeBPM) bpm = section.bpm;
			var beat:Float = ImportAll.Conductor.calculateCrochet(bpm);

			ctx.cachedSectionRow.push(row);
			ctx.cachedSectionTimes.push(time);
			ctx.cachedSectionCrochets.push(beat);
			ctx.cachedSectionBPMs.push(bpm);

			var lastTime:Float = time;
			var rowRound:Int = Math.round(4 * section.sectionBeats);
			row += rowRound;
			time += beat * (rowRound / 4);

			for (note in section.sectionNotes)
			{
				if (secNum > 0 && note[0] < lastTime) note[0] = lastTime;
				else if (secNum < ImportAll.PlayState.SONG.notes.length && note[0] >= time - 0.000001) note[0] = time - 0.000001;
			}

			if (FlxG.sound.music != null && time >= FlxG.sound.music.length)
			{
				var lastSectionNum:Int = ImportAll.PlayState.SONG.notes.length - 1;
				if (secNum < lastSectionNum)
				{
					while (ImportAll.PlayState.SONG.notes.length - 1 > secNum)
						ImportAll.PlayState.SONG.notes.pop();

					log.info('Trimmed extra sections at section $secNum');
					reachedLimit = true;
					break;
				}
				else if (secNum == lastSectionNum)
				{
					reachedLimit = true;
				}
			}
		}

		if (FlxG.sound.music != null && !reachedLimit)
		{
			var lastSection = ImportAll.PlayState.SONG.notes[ImportAll.PlayState.SONG.notes.length - 1];
			var beat:Float = ImportAll.Conductor.calculateCrochet(bpm);
			var sectionBeats:Float = lastSection != null ? lastSection.sectionBeats : 4;
			var rowRound:Int = Math.round(4 * sectionBeats);
			var timeAdd:Float = beat * (rowRound / 4);
			var mustHitSec:Bool = lastSection != null ? lastSection.mustHitSection : true;
			var changeBpmSec:Bool = lastSection != null ? lastSection.changeBPM : false;
			var altAnimSec:Bool = lastSection != null ? lastSection.altAnim : false;
			var gfSec:Bool = lastSection != null ? lastSection.gfSection : false;

			while (!reachedLimit)
			{
				ImportAll.PlayState.SONG.notes.push({
					sectionNotes: [],
					sectionBeats: sectionBeats,
					mustHitSection: mustHitSec,
					bpm: bpm,
					changeBPM: changeBpmSec,
					altAnim: altAnimSec,
					gfSection: gfSec
				});

				ctx.cachedSectionRow.push(row);
				ctx.cachedSectionTimes.push(time);
				ctx.cachedSectionCrochets.push(beat);
				ctx.cachedSectionBPMs.push(bpm);

				row += rowRound;
				time += timeAdd;

				if (time >= FlxG.sound.music.length)
				{
					log.info('Generated empty sections up to index ${ImportAll.PlayState.SONG.notes.length - 1}');
					reachedLimit = true;
				}
			}
		}
		ctx.cachedSectionRow.push(row);
		ctx.cachedSectionTimes.push(time);
	}

	public function loadSection(?sec:Null<Int> = null):Void
	{
		if (sec != null) ctx.curSec = sec;
		ctx.curSec = Std.int(ImportAll.FlxMath.bound(ctx.curSec, 0, ImportAll.PlayState.SONG.notes.length - 1));
		ImportAll.Conductor.bpm = ctx.cachedSectionBPMs[ctx.curSec];

		var hei:Float = 0;
		if (ctx.curSec > 0)
		{
			ctx.prevGridBg.y = ctx.cachedSectionRow[ctx.curSec - 1] * ChartingState.GRID_SIZE * ctx.curZoom;
			ctx.prevGridBg.rows = 4 * ImportAll.PlayState.SONG.notes[ctx.curSec - 1].sectionBeats * ctx.curZoom;
			ctx.prevGridBg.visible = ctx.showPreviousSection;
			hei += ctx.prevGridBg.height;
			ctx.eventLockOverlay.y = ctx.prevGridBg.y;
		}
		else
		{
			ctx.prevGridBg.visible = false;
		}

		if (ctx.curSec < ImportAll.PlayState.SONG.notes.length - 1)
		{
			ctx.nextGridBg.y = ctx.cachedSectionRow[ctx.curSec + 1] * ChartingState.GRID_SIZE * ctx.curZoom;
			ctx.nextGridBg.rows = 4 * ImportAll.PlayState.SONG.notes[ctx.curSec + 1].sectionBeats * ctx.curZoom;
			ctx.nextGridBg.visible = ctx.showNextSection;
			hei += ctx.nextGridBg.height;
		}
		else
		{
			ctx.nextGridBg.visible = false;
		}

		ctx.gridBg.y = ctx.cachedSectionRow[ctx.curSec] * ChartingState.GRID_SIZE * ctx.curZoom;
		ctx.gridBg.rows = 4 * ImportAll.PlayState.SONG.notes[ctx.curSec].sectionBeats * ctx.curZoom;
		hei += ctx.gridBg.height;

		if (!ctx.prevGridBg.visible) ctx.eventLockOverlay.y = ctx.gridBg.y;
		ctx.eventLockOverlay.scale.y = hei;
		ctx.eventLockOverlay.updateHitbox();

		ctx.noteManager.softReloadNotes();
		ctx.songData.updateHeads();

		if (ctx.panels != null)
			ctx.panels.syncSectionUI(getCurChartSection());

		ctx.prevGridBg.vortexLineEnabled = ctx.gridBg.vortexLineEnabled = ctx.nextGridBg.vortexLineEnabled = ctx.vortexEnabled;
		ctx.prevGridBg.vortexLineSpace = ctx.gridBg.vortexLineSpace = ctx.nextGridBg.vortexLineSpace = ChartingState.GRID_SIZE * 4 * ctx.curZoom;
		ctx.audio.updateWaveform();
	}

	public function adaptNotesToNewTimes(oldTimes:Array<Float>):Void
	{
		ctx.undoRedo.clear();
		ctx.audio.setSongPlaying(false);
		var gridLerp:Float = ImportAll.FlxMath.bound((ctx.scrollY + FlxG.height / 2 - ctx.gridBg.y) / ctx.gridBg.height, 0.000001, 0.999999);
		ctx.notes.sort(ImportAll.PlayState.sortByTime);
		cacheSections();

		var noteSec:Int = 0;
		var oldNextSectionTime:Float = oldTimes[noteSec + 1];
		var oldCurSectionTime:Float = oldTimes[noteSec];
		var nextSectionTime:Float = ctx.cachedSectionTimes[noteSec + 1];
		var curSectionTime:Float = ctx.cachedSectionTimes[noteSec];

		for (num => note in ctx.notes)
		{
			if (note == null || note.strumTime <= 0) continue;

			while (noteSec + 2 < oldTimes.length && oldTimes[noteSec + 1] <= note.strumTime)
			{
				noteSec++;
				oldNextSectionTime = oldTimes[noteSec + 1];
				oldCurSectionTime = oldTimes[noteSec];
				nextSectionTime = ctx.cachedSectionTimes[noteSec + 1];
				curSectionTime = ctx.cachedSectionTimes[noteSec];

				if (noteSec + 1 >= ctx.cachedSectionTimes.length)
				{
					log.warn('Section adaptation limit reached at section $noteSec; truncating trailing notes');
					var changedSelected:Bool = false;
					for (i in num...ctx.notes.length)
					{
						var n = ctx.notes[num];
						if (n != null)
						{
							if (ctx.selectedNotes.contains(n))
							{
								ctx.selectedNotes.remove(n);
								changedSelected = true;
							}
							ctx.notes.remove(n);
							note.destroy();
						}
					}
					if (changedSelected) ctx.selection.onSelectNote();
					loadSection();
					return;
				}
			}

			var shouldBound:Bool = (note.strumTime >= oldCurSectionTime && note.strumTime < oldNextSectionTime);
			var ratio:Float = (nextSectionTime - curSectionTime) / (oldNextSectionTime - oldCurSectionTime);
			var adaptedStrumTime:Float = ((note.strumTime - oldCurSectionTime) * ratio) + curSectionTime;
			note.setStrumTime(adaptedStrumTime);
			if (shouldBound)
				note.setStrumTime(ImportAll.FlxMath.bound(note.strumTime, curSectionTime, nextSectionTime));

			ctx.noteManager.positionNoteYOnTime(note, noteSec);
			note.updateSustainToStepCrochet(ctx.cachedSectionCrochets[noteSec] / 4);
		}

		for (event in ctx.events)
		{
			var secNum:Int = 0;
			for (time in ctx.cachedSectionTimes)
			{
				if (time > event.strumTime) break;
				secNum++;
			}
			ctx.noteManager.positionNoteYOnTime(event, secNum);
		}

		var time:Float = ImportAll.FlxMath.remapToRange(gridLerp, 0, 1, ctx.cachedSectionTimes[ctx.curSec], ctx.cachedSectionTimes[ctx.curSec + 1]);
		if (Math.isNaN(time))
		{
			time = 0;
			ctx.curSec = 0;
		}

		if (FlxG.sound.music != null && time >= FlxG.sound.music.length)
		{
			time = FlxG.sound.music.length - 1;
			ctx.curSec = ImportAll.PlayState.SONG.notes.length - 1;
		}
		if (FlxG.sound.music != null) FlxG.sound.music.time = time;
		ImportAll.Conductor.songPosition = time;
		ctx.forceDataUpdate = true;
		loadSection();
		log.info('Adapted notes and events to updated BPM/section timings');
	}

	public function copyNotesOnSection(?secOff:Int = 0, ?showMessage:Bool = true, copyNotes:Bool = true, copyEvents:Bool = true):Void
	{
		var curSectionTime:Null<Float> = ctx.cachedSectionTimes[ctx.curSec - secOff];
		if (curSectionTime == null) return;

		var nextSectionTime:Null<Float> = ctx.cachedSectionTimes[ctx.curSec - secOff + 1];
		if (nextSectionTime == null) nextSectionTime = Math.POSITIVE_INFINITY;

		var notesCopyNum:Int = 0;
		if (copyNotes)
		{
			ctx.copiedNotes = [];
			for (note in ctx.notes)
			{
				if (note.strumTime >= curSectionTime && note.strumTime < nextSectionTime)
				{
					var dataCopy:Array<Dynamic> = ctx.noteManager.makeNoteDataCopy(note.songData, false);
					dataCopy[0] = note.strumTime - curSectionTime;
					ctx.copiedNotes.push(dataCopy);
					notesCopyNum++;
				}
			}
		}

		var eventsCopyNum:Int = 0;
		if (copyEvents)
		{
			ctx.copiedEvents = [];
			for (event in ctx.events)
			{
				if (event.strumTime >= curSectionTime && event.strumTime < nextSectionTime)
				{
					var dataCopy:Array<Dynamic> = ctx.noteManager.makeNoteDataCopy(event.songData, true);
					dataCopy[0] = event.strumTime - curSectionTime;
					ctx.copiedEvents.push(dataCopy);
					eventsCopyNum++;
				}
			}
		}

		if (showMessage)
		{
			if (notesCopyNum == 0 && eventsCopyNum == 0)
			{
				ctx.showOutput('Nothing to copy!', true);
				return;
			}

			var str:String = '';
			if (notesCopyNum > 0) str += 'Notes Copied: $notesCopyNum';
			if (eventsCopyNum > 0)
			{
				if (str.length > 0) str += '\n';
				str += 'Events Copied: $eventsCopyNum';
			}

			if (str.length > 0) ctx.showOutput(str);
		}
	}

	public function pasteCopiedNotesToSection(?canCopyNotes:Bool = true, ?canCopyEvents:Bool = true, ?showMessage:Bool = true):Array<EditorMetaNote>
	{
		var curSectionTime:Null<Float> = ctx.cachedSectionTimes[ctx.curSec];
		if (curSectionTime == null)
		{
			ctx.showOutput('ERROR: Unknown section??', true);
			return [];
		}

		var pushedNotes:Array<EditorMetaNote> = [];
		var nts:Array<EditorMetaNote> = [];
		var evs:Array<EditorEventNote> = [];
		if (canCopyNotes && ctx.copiedNotes.length > 0)
		{
			for (note in ctx.copiedNotes)
			{
				if (note == null) continue;
				var dataCopy:Array<Dynamic> = ctx.noteManager.makeNoteDataCopy(note, false);
				dataCopy[0] += curSectionTime;

				var createdNote = ctx.noteManager.createNote(dataCopy, ctx.curSec);
				ctx.notes.push(createdNote);
				pushedNotes.push(createdNote);
				nts.push(createdNote);
			}
			ctx.notes.sort(ImportAll.PlayState.sortByTime);
		}

		if (canCopyEvents && ctx.copiedEvents.length > 0)
		{
			for (event in ctx.copiedEvents)
			{
				if (event == null) continue;
				var dataCopy:Array<Dynamic> = ctx.noteManager.makeNoteDataCopy(event, true);
				dataCopy[0] += curSectionTime;

				var createdEvent = ctx.noteManager.createEvent(dataCopy);
				ctx.events.push(createdEvent);
				pushedNotes.push(createdEvent);
				evs.push(createdEvent);
			}
			ctx.events.sort(ImportAll.PlayState.sortByTime);
		}
		loadSection();

		if (showMessage)
		{
			if (nts.length == 0 && evs.length == 0)
			{
				ctx.showOutput('Nothing to paste!', true);
				return [];
			}

			var str:String = '';
			if (nts.length > 0) str += 'Notes Added: ${nts.length}';
			if (evs.length > 0)
			{
				if (str.length > 0) str += '\n';
				str += 'Events Added: ${evs.length}';
			}

			if (str.length > 0) ctx.showOutput(str);
		}
		ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: nts, events: evs});
		return pushedNotes;
	}

	public function clearCurrentSection(clearNotes:Bool, clearEvents:Bool):Void
	{
		for (note in ctx.curRenderedNotes)
		{
			if (note == null) continue;

			if (!note.isEvent && clearNotes)
				ctx.notes.remove(note);
			if (note.isEvent && clearEvents)
				ctx.events.remove(cast(note, EditorEventNote));

			ctx.selectedNotes.remove(note);
		}
		ctx.noteManager.softReloadNotes(true);
		log.info('Cleared section ${ctx.curSec} (notes=$clearNotes, events=$clearEvents)');
	}

	public function swapCurrentSection():Void
	{
		var maxData:Int = ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS;
		for (note in ctx.curRenderedNotes)
		{
			if (note != null && !note.isEvent)
			{
				var data:Int = note.songData[1] + ChartingState.GRID_COLUMNS_PER_PLAYER;
				if (data >= maxData) data -= maxData;
				note.changeNoteData(data);
				ctx.noteManager.positionNoteXByData(note);
			}
		}
		ctx.noteManager.softReloadNotes(true);
		log.info('Swapped note sides in section ${ctx.curSec}');
	}

	public function duetCurrentSection():Void
	{
		var side:Int = -1;
		for (note in ctx.curRenderedNotes.members)
		{
			if (note == null || note.isEvent) continue;

			if (side > -1)
			{
				if (Math.floor(note.songData[1] / ChartingState.GRID_COLUMNS_PER_PLAYER) != side)
				{
					ctx.showOutput('You cannot press this button with notes on more than one side.');
					return;
				}
			}
			else
			{
				side = Math.floor(note.songData[1] / ChartingState.GRID_COLUMNS_PER_PLAYER);
			}
		}

		var pushedNotes:Array<EditorMetaNote> = [];
		for (note in ctx.curRenderedNotes.members)
		{
			if (note == null || note.isEvent) continue;

			for (i in 0...ChartingState.GRID_PLAYERS)
			{
				if (i == side) continue;

				var songDataCopy:Array<Dynamic> = note.songData.copy();
				songDataCopy[1] = note.noteData + i * ChartingState.GRID_COLUMNS_PER_PLAYER;
				var newNote = ctx.noteManager.createNote(songDataCopy);
				ctx.notes.push(newNote);
				pushedNotes.push(newNote);
			}
		}
		ctx.notes.sort(ImportAll.PlayState.sortByTime);
		ctx.noteManager.softReloadNotes(true);
		ctx.undoRedo.addUndoAction(ADD_NOTE, {notes: pushedNotes});
		log.info('Created duet notes (${pushedNotes.length}) in section ${ctx.curSec}');
	}

	public function mirrorCurrentSection():Void
	{
		for (note in ctx.curRenderedNotes)
		{
			if (note == null || note.isEvent) continue;

			var data:Int = Std.int(note.songData[1]);
			note.changeNoteData((Math.floor(data / ChartingState.GRID_COLUMNS_PER_PLAYER) * ChartingState.GRID_COLUMNS_PER_PLAYER) + ChartingState.GRID_COLUMNS_PER_PLAYER - note.noteData - 1);
			ctx.noteManager.positionNoteXByData(note);
		}
		ctx.noteManager.softReloadNotes(true);
		log.info('Mirrored notes in section ${ctx.curSec}');
	}
}