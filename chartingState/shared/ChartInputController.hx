package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles all keyboard, mouse, and mobile touch input for grid placement,
 * note/event selection, dragging, section navigation, zoom/snap controls, and shortcuts.
 */
class ChartInputController
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ChartInputController');

	public var keysPressedBuffer:Array<Bool> = [];

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
		keysPressedBuffer.resize(ChartingState.keysArray.length);
	}

	private function getMaxSongTimeMs():Float
	{
		var maxCache:Float = (ctx.cachedSectionTimes != null && ctx.cachedSectionTimes.length > 0)
			? ctx.cachedSectionTimes[ctx.cachedSectionTimes.length - 1]
			: Math.POSITIVE_INFINITY;

		if (FlxG.sound.music != null && FlxG.sound.music.length > 0)
			return Math.min(FlxG.sound.music.length, maxCache);

		return maxCache;
	}

	private function isTimeWithinSongBounds(timeMs:Float):Bool
	{
		if (Math.isNaN(timeMs) || timeMs < 0) return false;
		var maxT:Float = getMaxSongTimeMs();
		return (timeMs < maxT);
	}

	private function clampTimeToSongBounds(timeMs:Float):Float
	{
		var maxT:Float = getMaxSongTimeMs();
		var upper:Float = Math.isFinite(maxT) ? Math.max(0, maxT - 1) : timeMs;
		return Math.max(0, Math.min(upper, timeMs));
	}

	public function processFrameInput(elapsed:Float):Bool
	{
		for (num => key in ChartingState.keysArray)
			keysPressedBuffer[num] = FlxG.keys.checkStatus(key, JUST_PRESSED);

		var holdingAlt:Bool = #if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonG.justPressed || #end FlxG.keys.pressed.ALT;
		var isTypingInScriptField:Bool = ctx.scriptEditor.isTypingInScriptField();

		if (FlxG.sound.music != null)
		{
			if (UIInputText.focusOn == null && !isTypingInScriptField)
			{
				if (#if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonC.justPressed || #end FlxG.keys.justPressed.F12)
				{
					ctx.songData.openEditorPlayState();
					ctx.lastFocus = UIInputText.focusOn;
					return true;
				}
				else if (#if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonF.justPressed || #end FlxG.keys.justPressed.F1)
				{
					#if TOUCH_CONTROLS_ALLOWED
					if (ctx.state.controls.mobileC)
					{
						ctx.state.touchPad.forEachAlive(function(button:TouchButton)
						{
							if (button.tag != 'F')
								button.visible = !button.visible;
						});
					}
					#end
					var vis:Bool = !ctx.fullTipText.visible;
					ctx.tipBg.visible = ctx.tipBg.active = ctx.fullTipText.visible = ctx.fullTipText.active = vis;
				}

				#if TOUCH_CONTROLS_ALLOWED
				if (ctx.state.touchPad.buttonZ.justPressed)
				{
					if (ctx.state.controls.mobileC)
					{
						ctx.state.touchPad.forEachAlive(function(button:TouchButton)
						{
							if (button.tag != 'Z' && button.tag != 'LEFT' && button.tag != 'RIGHT' && button.tag != 'UP' && button.tag != 'DOWN')
								ctx.state.touchPad.buttonUp2.visible = ctx.state.touchPad.buttonDown2.visible = button.visible = !button.visible;
						});
					}
				}

				if (ctx.state.touchPad.buttonG.justPressed)
				{
					if (ctx.audio.playbackRate != 1)
					{
						ctx.audio.playbackRate = 1;
						ctx.audio.setPitch();
					}
					ctx.panels.playbackSlider.value = ctx.audio.playbackRate;
				}
				#end

				var goingBack:Bool = false;
				if (FlxG.keys.pressed.RBRACKET || (FlxG.keys.pressed.LBRACKET && (goingBack = true)))
				{
					if (holdingAlt)
					{
						if (ctx.audio.playbackRate != 1)
						{
							ctx.audio.playbackRate = 1;
							ctx.audio.setPitch();
						}
					}
					else
					{
						ctx.audio.playbackRate = ImportAll.FlxMath.bound(ctx.audio.playbackRate + elapsed * (!goingBack ? 1 : -1), ctx.panels.playbackSlider.min, ctx.panels.playbackSlider.max);
						ctx.audio.setPitch();
					}
					ctx.panels.playbackSlider.value = ctx.audio.playbackRate;
				}

				var justPressed_A = FlxG.keys.justPressed.A;
				var justPressed_D = FlxG.keys.justPressed.D;
				var justPressed_W = FlxG.keys.pressed.W;
				var justPressed_S = FlxG.keys.pressed.S;
				var pressed_SHIFT = FlxG.keys.pressed.SHIFT;
				#if TOUCH_CONTROLS_ALLOWED
				justPressed_A = justPressed_A || ctx.state.touchPad.buttonLeft.justPressed;
				justPressed_D = justPressed_D || ctx.state.touchPad.buttonRight.justPressed;
				justPressed_W = justPressed_W || ctx.state.touchPad.buttonUp.pressed;
				justPressed_S = justPressed_S || ctx.state.touchPad.buttonDown.pressed;
				pressed_SHIFT = pressed_SHIFT || ctx.state.touchPad.buttonY.pressed;
				#end

				if (ctx.vortexEnabled && keysPressedBuffer.contains(true))
				{
					ctx.arrowMode.handleVortexInput(keysPressedBuffer);
				}
				else if (justPressed_A != justPressed_D && !holdingAlt)
				{
					if (FlxG.sound.music.playing)
						ctx.audio.setSongPlaying(false);

					var shiftAdd:Int = pressed_SHIFT ? 4 : 1;

					if (justPressed_A)
					{
						if (ctx.curSec - shiftAdd < 0) shiftAdd = ctx.curSec;

						if (shiftAdd > 0)
						{
							ctx.sectionManager.loadSection(ctx.curSec - shiftAdd);
							ImportAll.Conductor.songPosition = FlxG.sound.music.time = ctx.cachedSectionTimes[ctx.curSec] - ImportAll.Conductor.offset + 0.000001;
						}
					}
					else if (justPressed_D)
					{
						if (ctx.curSec + shiftAdd >= ImportAll.PlayState.SONG.notes.length) shiftAdd = ImportAll.PlayState.SONG.notes.length - ctx.curSec - 1;

						if (shiftAdd > 0)
						{
							ctx.sectionManager.loadSection(ctx.curSec + shiftAdd);
							ImportAll.Conductor.songPosition = FlxG.sound.music.time = ctx.cachedSectionTimes[ctx.curSec] - ImportAll.Conductor.offset + 0.000001;
						}
					}
				}
				else if (FlxG.keys.justPressed.HOME)
				{
					ctx.audio.setSongPlaying(false);
					ImportAll.Conductor.songPosition = FlxG.sound.music.time = 0;
					ctx.sectionManager.loadSection(0);
				}
				else if (FlxG.keys.justPressed.END)
				{
					ctx.audio.setSongPlaying(false);
					ImportAll.Conductor.songPosition = FlxG.sound.music.time = FlxG.sound.music.length - 1;
					ctx.sectionManager.loadSection(ImportAll.PlayState.SONG.notes.length - 1);
				}
				else if (FlxG.keys.justPressed.R)
				{
					var timeToGoBack:Float = 0;
					if (!FlxG.keys.pressed.SHIFT) timeToGoBack = ctx.cachedSectionTimes[ctx.curSec] + (ctx.curSec > 0 ? 0.000001 : 0);
					else ctx.sectionManager.loadSection(0);
					ImportAll.Conductor.songPosition = FlxG.sound.music.time = ctx.audio.vocals.time = ctx.audio.opponentVocals.time = timeToGoBack;
				}
				else if (justPressed_W != justPressed_S || FlxG.mouse.wheel != 0)
				{
					if (FlxG.sound.music.playing)
						ctx.audio.setSongPlaying(false);

					if (ctx.panels.mouseSnapCheckBox.checked && FlxG.mouse.wheel != 0)
					{
						var snap:Float = ImportAll.Conductor.stepCrochet / (ctx.curQuant / 16) / ctx.curZoom;
						var timeAdd:Float = (pressed_SHIFT ? 4 : 1) / (holdingAlt ? 4 : 1) * -FlxG.mouse.wheel * snap;
						var time:Float = Math.round((FlxG.sound.music.time + timeAdd) / snap) * snap;
						if (time > 0) time += 0.000001;
						FlxG.sound.music.time = time;
					}
					else
					{
						var speedMult:Float = (pressed_SHIFT ? 4 : 1) * (FlxG.mouse.wheel != 0 ? 4 : 1) / (holdingAlt ? 4 : 1);
						if (justPressed_W || FlxG.mouse.wheel > 0)
							FlxG.sound.music.time -= ImportAll.Conductor.crochet * speedMult * elapsed / ctx.curZoom;
						else if (justPressed_S || FlxG.mouse.wheel < 0)
							FlxG.sound.music.time += ImportAll.Conductor.crochet * speedMult * elapsed / ctx.curZoom;
					}

					FlxG.sound.music.time = ImportAll.FlxMath.bound(FlxG.sound.music.time, 0, FlxG.sound.music.length - 1);
					if (FlxG.sound.music.playing) ctx.audio.setSongPlaying(!FlxG.sound.music.playing);
				}
				else if (#if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonX.justPressed || #end FlxG.keys.justPressed.SPACE)
				{
					ctx.audio.setSongPlaying(!FlxG.sound.music.playing);
				}
			}

			if (!ctx.audio.songFinished)
				ImportAll.Conductor.songPosition = ImportAll.FlxMath.bound(FlxG.sound.music.time + ImportAll.Conductor.offset, 0, FlxG.sound.music.length - 1);
			ctx.arrowGrid.updateScrollY();
		}

		return false;
	}

	public function processPostUpdateInput(elapsed:Float):Bool
	{
		var holdingAlt:Bool = #if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonG.justPressed || #end FlxG.keys.pressed.ALT;
		var isTypingInScriptField:Bool = ctx.scriptEditor.isTypingInScriptField();

		if (UIInputText.focusOn == null && ctx.lastFocus == null && !isTypingInScriptField)
		{
			var doCut:Bool = false;
			var canContinue:Bool = true;
			if (#if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonA.justPressed || #end FlxG.keys.justPressed.ENTER)
			{
				ctx.songData.goToPlayState();
				return true;
			}
			else if (holdingAlt && !FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.A)
			{
				canContinue = false;
				ctx.selection.selectNotesRangeAB();
			}
			else if (FlxG.keys.pressed.CONTROL && !ctx.isMovingNotes && (FlxG.keys.justPressed.Z || FlxG.keys.justPressed.Y || FlxG.keys.justPressed.X ||
				FlxG.keys.justPressed.C || FlxG.keys.justPressed.V || FlxG.keys.justPressed.A || FlxG.keys.justPressed.S))
			{
				canContinue = false;
				if (FlxG.keys.justPressed.Z)
					ctx.undoRedo.undo();
				else if (FlxG.keys.justPressed.Y)
					ctx.undoRedo.redo();
				else if ((doCut = FlxG.keys.justPressed.X) || FlxG.keys.justPressed.C)
					ctx.selection.copySelectedNotes(doCut);
				else if (FlxG.keys.justPressed.V)
					ctx.selection.pasteFromClipboard();
				else if (FlxG.keys.justPressed.A)
					ctx.selection.selectAllInSection();
				else if (FlxG.keys.justPressed.S)
					ctx.fileManager.saveChart();
			}

			if (doCut || FlxG.keys.justPressed.DELETE || FlxG.keys.justPressed.BACKSPACE || (ctx.isMovingNotes && (FlxG.mouse.justPressedRight || FlxG.keys.justPressed.ESCAPE)))
			{
				ctx.selection.deleteSelectedNotes();
			}
			else if (canContinue)
			{
				var justPressed_Z = FlxG.keys.justPressed.Z;
				var justPressed_X = FlxG.keys.justPressed.X;
				#if TOUCH_CONTROLS_ALLOWED
				justPressed_Z = justPressed_Z || ctx.state.touchPad.buttonV.justPressed;
				justPressed_X = justPressed_X || ctx.state.touchPad.buttonD.justPressed;
				#end
				if (FlxG.keys.justPressed.LEFT != FlxG.keys.justPressed.RIGHT)
				{
					if (FlxG.keys.justPressed.LEFT)
						ctx.state.curQuant = ctx.quantizations[Std.int(Math.max(ctx.quantizations.indexOf(ctx.curQuant) - 1, 0))];
					else
						ctx.state.curQuant = ctx.quantizations[Std.int(Math.min(ctx.quantizations.indexOf(ctx.curQuant) + 1, ctx.quantizations.length - 1))];
					ctx.forceDataUpdate = true;
				}
				else if (justPressed_Z != justPressed_X)
				{
					if (justPressed_Z)
						ctx.curZoom = ctx.zoomList[Std.int(Math.max(ctx.zoomList.indexOf(ctx.curZoom) - 1, 0))];
					else
						ctx.curZoom = ctx.zoomList[Std.int(Math.min(ctx.zoomList.indexOf(ctx.curZoom) + 1, ctx.zoomList.length - 1))];

					ctx.notes.sort(ImportAll.PlayState.sortByTime);
					var noteSec:Int = 0;
					for (num => note in ctx.notes)
					{
						if (note == null) continue;
						while (ctx.cachedSectionTimes[noteSec + 1] <= note.strumTime)
							noteSec++;

						ctx.noteManager.positionNoteYOnTime(note, noteSec);
						note.updateSustainToZoom(ctx.cachedSectionCrochets[noteSec] / 4, ctx.curZoom);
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
					ctx.sectionManager.loadSection();
					ctx.showOutput('Zoom: ${Math.round(ctx.curZoom * 100)}%');
					ctx.arrowGrid.updateScrollY();
				}
			}
		}

		// Right-click Selection Box
		if (ctx.selectionBox.visible)
		{
			if (FlxG.mouse.releasedRight)
			{
				var sel = ctx.selectedNotes.copy();
				ctx.selection.updateSelectionBox();
				if (!FlxG.keys.pressed.SHIFT && !holdingAlt)
					ctx.selection.resetSelectedNotes();

				var selectionBounds = ctx.selectionBox.getScreenBounds(null, ctx.camUI);
				for (note in ctx.curRenderedNotes)
				{
					if (note == null) continue;

					if (!ctx.selectedNotes.contains(note) || holdingAlt)
					{
						var noteBounds = note.getScreenBounds(null, ctx.camUI);
						noteBounds.top -= ctx.scrollY;
						noteBounds.bottom -= ctx.scrollY;

						if (selectionBounds.overlaps(noteBounds))
						{
							if (holdingAlt && ctx.selectedNotes.contains(note))
							{
								ctx.selectedNotes.remove(note);
								note.colorTransform.redMultiplier = note.colorTransform.greenMultiplier = note.colorTransform.blueMultiplier = 1;
								if (note.animation.curAnim != null) note.animation.curAnim.curFrame = 0;
							}
							else ctx.selectedNotes.push(note);
							ctx.selection.onSelectNote();
						}
					}
				}
				ctx.selectionBox.visible = false;
				ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
			}
			else if (FlxG.mouse.justMoved)
				ctx.selection.updateSelectionBox();
		}
		else if (FlxG.mouse.pressedRight && (FlxG.mouse.deltaScreenX != 0 || FlxG.mouse.deltaScreenY != 0))
		{
			ctx.selectionBox.setPosition(FlxG.mouse.viewX, FlxG.mouse.viewY);
			ctx.selectionStart.set(FlxG.mouse.viewX, FlxG.mouse.viewY);
			ctx.selectionBox.visible = true;
			ctx.selection.updateSelectionBox();
		}

		if (FlxG.mouse.justPressed && (FlxG.mouse.overlaps(ctx.mainBox, ctx.camUI) || FlxG.mouse.overlaps(ctx.infoBox, ctx.camUI)))
			ctx.ignoreClickForThisFrame = true;

		#if TOUCH_CONTROLS_ALLOWED
		if (ctx.state.controls.mobileC)
			handleTouchGridInput(holdingAlt);
		else
		#end
			handleMouseGridInput(holdingAlt);

		ctx.ignoreClickForThisFrame = false;

		var qPress = FlxG.keys.justPressed.Q;
		var ePress = FlxG.keys.justPressed.E;
		#if TOUCH_CONTROLS_ALLOWED
		qPress = qPress || ctx.state.touchPad.buttonDown2.justPressed;
		ePress = ePress || ctx.state.touchPad.buttonUp2.justPressed;
		#end
		var shiftHeld:Bool = (#if TOUCH_CONTROLS_ALLOWED ctx.state.touchPad.buttonY.pressed || #end FlxG.keys.pressed.SHIFT);
		ctx.selection.updateSelectionVisuals(elapsed, qPress, ePress, shiftHeld);

		return false;
	}

	function handleMouseGridInput(holdingAlt:Bool):Void
	{
		var minX:Float = ctx.gridBg.x;
		if (ChartingState.SHOW_EVENT_COLUMN && ctx.lockedEvents) minX += ChartingState.GRID_SIZE;

		if (ctx.isMovingNotes && FlxG.mouse.justReleased)
			ctx.noteManager.stopMovingNotes();

		if (FlxG.mouse.x >= minX && FlxG.mouse.x < ctx.gridBg.x + ctx.gridBg.width)
		{
			var diffX:Float = FlxG.mouse.x - ctx.gridBg.x;
			var diffY:Float = FlxG.mouse.y - ctx.gridBg.y;
			if (!FlxG.keys.pressed.SHIFT)
				diffY -= diffY % (ChartingState.GRID_SIZE / (ctx.curQuant / 16));

			if (ctx.nextGridBg.visible) diffY = Math.min(diffY, ctx.gridBg.height + ctx.nextGridBg.height);
			else diffY = Math.min(diffY, ctx.gridBg.height);

			if (ctx.prevGridBg.visible) diffY = Math.max(diffY, -ctx.prevGridBg.height);
			else diffY = Math.max(diffY, 0);

			var noteData:Int = Math.floor(diffX / ChartingState.GRID_SIZE);
			ctx.dummyArrow.visible = !ctx.selectionBox.visible;
			ctx.dummyArrow.x = ctx.gridBg.x + noteData * ChartingState.GRID_SIZE;
			if (ChartingState.SHOW_EVENT_COLUMN)
				noteData--;

			if (FlxG.keys.pressed.SHIFT || FlxG.mouse.y >= ctx.gridBg.y || !ctx.prevGridBg.visible)
				ctx.dummyArrow.y = ctx.gridBg.y + diffY;
			else
			{
				var t:Float = (diffY - (ChartingState.GRID_SIZE / (ctx.curQuant / 16)));
				if (FlxG.mouse.y >= ctx.gridBg.y) t *= ctx.curZoom;
				ctx.dummyArrow.y = ctx.gridBg.y + t;
			}

			if (ctx.isMovingNotes)
			{
				var nData:Int = Std.int(Math.max(0, noteData));
				if (ctx.movingNotesLastData != nData)
				{
					var isFirst:Bool = true;
					var movingNotesMinCol:Int = 0;
					var movingNotesMaxCol:Int = 0;
					for (note in ctx.selectedNotes)
					{
						if (note == null || note.isEvent) continue;

						var col:Int = ctx.mania.internalDataToGridCol(note.chartNoteData);
						if (col < 0) continue;
						if (isFirst || col < movingNotesMinCol) movingNotesMinCol = col;
						if (col > movingNotesMaxCol) movingNotesMaxCol = col;
						isFirst = false;
					}

					var diff:Int = nData - ctx.movingNotesLastData;
					var maxCol:Int = ctx.mania.getGridNoteColumnsCount() - 1;
					movingNotesMinCol += diff;
					movingNotesMaxCol += diff;
					if (movingNotesMinCol < 0)
						diff -= movingNotesMinCol;
					else if (movingNotesMaxCol > maxCol)
						diff -= movingNotesMaxCol - maxCol;

					for (note in ctx.movingNotes)
					{
						if (note == null || note.isEvent) continue;

						var curCol:Int = ctx.mania.internalDataToGridCol(note.chartNoteData);
						if (curCol < 0) continue;
						var newInternal:Int = ctx.mania.gridColToInternalData(curCol + diff);
						note.changeNoteData(newInternal);
						ctx.noteManager.positionNoteXByData(note);
					}
				}
				ctx.movingNotesLastData = nData;

				if (ctx.dummyArrow.y != ctx.movingNotesLastY)
				{
					var diff:Float = ctx.dummyArrow.y - ctx.movingNotesLastY;
					var curSecRow:Int = 0;
					for (note in ctx.movingNotes)
					{
						if (note == null) continue;

						note.chartY += diff;
						var row:Float = (note.chartY / ChartingState.GRID_SIZE) * ctx.curZoom;
						while (curSecRow + 1 < ctx.cachedSectionRow.length && ctx.cachedSectionRow[curSecRow] <= row)
							curSecRow++;

						var rawMovedTime:Float = note.strumTime + (diff * ctx.cachedSectionCrochets[curSecRow] / 4) / ChartingState.GRID_SIZE * ctx.curZoom;
						note.setStrumTime(clampTimeToSongBounds(rawMovedTime));
						ctx.noteManager.positionNoteYOnTime(note, curSecRow);
						if (note.isEvent) cast(note, EditorEventNote).updateEventText();
					}
					ctx.movingNotesLastY = ctx.dummyArrow.y;
				}
			}
			else if (FlxG.mouse.justPressed && !ctx.ignoreClickForThisFrame)
			{
				if (FlxG.keys.pressed.CONTROL)
				{
					if (ctx.selectedNotes.length > 0)
						ctx.noteManager.moveSelectedNotes(noteData, ctx.dummyArrow.y);
					else
						ctx.showOutput('You must select notes to move them!', true);
				}
				else if (FlxG.mouse.x >= ctx.gridBg.x && FlxG.mouse.x < ctx.gridBg.x + ctx.gridBg.width)
				{
					var targetInternalData:Int = (noteData >= 0) ? ctx.mania.gridColToInternalData(noteData) : -1;
					var closeNotes:Array<EditorMetaNote> = ctx.curRenderedNotes.members.filter(function(note:EditorMetaNote)
					{
						var chartY:Float = FlxG.mouse.y - note.chartY;
						return ((note.isEvent && noteData <= -1) || (note.chartNoteData == targetInternalData && !note.isEvent)) && chartY >= 0 && chartY < ChartingState.GRID_SIZE;
					});
					closeNotes.sort(function(a:EditorMetaNote, b:EditorMetaNote) return Math.abs(a.strumTime - FlxG.mouse.y) < Math.abs(b.strumTime - FlxG.mouse.y) ? 1 : -1);

					var closest = closeNotes[0];
					if (closest != null && (!closest.isEvent || !ctx.lockedEvents))
					{
						if (FlxG.keys.pressed.SHIFT || holdingAlt)
						{
							var sel = ctx.selectedNotes.copy();
							if (!ctx.selectedNotes.contains(closest))
							{
								ctx.selectedNotes.push(closest);
								ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
							}
							else if (!holdingAlt)
							{
								ctx.selection.resetSelectedNotes();
								ctx.selectedNotes = sel.copy();
								ctx.selectedNotes.remove(closest);
								ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
							}
						}
						else if (!FlxG.keys.pressed.CONTROL)
						{
							var kind:String = !closest.isEvent ? 'note' : 'event';
							log.info('Removed $kind at time: ${closest.strumTime}');
							if (!closest.isEvent)
								ctx.notes.remove(closest);
							else
								ctx.events.remove(cast(closest, EditorEventNote));

							ctx.selectedNotes.remove(closest);
							ctx.curRenderedNotes.remove(closest, true);
							ctx.undoRedo.addUndoAction(DELETE_NOTE, !closest.isEvent ? {notes: [closest]} : {events: [closest]});
						}
						if (ctx.selectedNotes.length == 1) ctx.selection.onSelectNote();
						ctx.forceDataUpdate = true;
					}
					else if (!holdingAlt && FlxG.mouse.y >= ctx.gridBg.y && FlxG.mouse.y < ctx.gridBg.y + ctx.gridBg.height)
					{
						var clampedDiffY:Float = Math.max(0, Math.min(diffY, ctx.gridBg.height - 0.001));
						var strumTime:Float = (clampedDiffY / ChartingState.GRID_SIZE * ImportAll.Conductor.stepCrochet / ctx.curZoom) + ctx.cachedSectionTimes[ctx.curSec];
						if (!isTimeWithinSongBounds(strumTime))
						{
							log.warn('Blocked placement outside song bounds at time: ${Math.round(strumTime)}ms');
							ctx.showOutput('Cannot place outside song start/end bounds!', true);
							return;
						}

						if (noteData >= 0)
						{
							var selectedNoteType:Int = ctx.panels.noteTypeDropDown.selectedIndex != -1 ? ctx.panels.noteTypeDropDown.selectedIndex : 0;
							var typeSelected:String = ctx.noteTypes[selectedNoteType].trim();

							if (ChartMode.isOsu(ctx) && ctx.lineCharMode == 0)
							{
								ctx.osuNotes.handleOsuGridClick(strumTime, noteData, typeSelected, holdingAlt, FlxG.keys.pressed.SHIFT);
								return;
							}

							ctx.arrowNotes.placeArrowNote(strumTime, noteData, typeSelected, holdingAlt);
						}
						else if (!ctx.lockedEvents)
						{
							ctx.noteManager.placeEventAt(strumTime, holdingAlt);
						}
						ctx.selection.onSelectNote();
						ctx.noteManager.softReloadNotes();
					}
				}
			}
		}
		else if (!ctx.ignoreClickForThisFrame)
		{
			if (FlxG.mouse.justPressed)
				ctx.selection.resetSelectedNotes();

			ctx.dummyArrow.visible = false;
		}
	}

	#if TOUCH_CONTROLS_ALLOWED
	function handleTouchGridInput(holdingAlt:Bool):Void
	{
		for (touch in FlxG.touches.list)
		{
			if (touch.justPressed && (touch.overlaps(ctx.mainBox, ctx.camUI) || touch.overlaps(ctx.infoBox, ctx.camUI)))
				ctx.ignoreClickForThisFrame = true;

			var minX:Float = ctx.gridBg.x;
			if (ChartingState.SHOW_EVENT_COLUMN && ctx.lockedEvents) minX += ChartingState.GRID_SIZE;

			if (ctx.isMovingNotes && touch.justReleased)
				ctx.noteManager.stopMovingNotes();

			if (touch.x >= minX && touch.x < ctx.gridBg.x + ctx.gridBg.width)
			{
				var diffX:Float = touch.x - ctx.gridBg.x;
				var diffY:Float = touch.y - ctx.gridBg.y;
				if (!ctx.state.touchPad.buttonY.pressed)
					diffY -= diffY % (ChartingState.GRID_SIZE / (ctx.curQuant / 16));

				if (ctx.nextGridBg.visible) diffY = Math.min(diffY, ctx.gridBg.height + ctx.nextGridBg.height);
				else diffY = Math.min(diffY, ctx.gridBg.height);

				if (ctx.prevGridBg.visible) diffY = Math.max(diffY, -ctx.prevGridBg.height);
				else diffY = Math.max(diffY, 0);

				var noteData:Int = Math.floor(diffX / ChartingState.GRID_SIZE);
				ctx.dummyArrow.visible = !ctx.selectionBox.visible;
				ctx.dummyArrow.x = ctx.gridBg.x + noteData * ChartingState.GRID_SIZE;
				if (ChartingState.SHOW_EVENT_COLUMN)
					noteData--;

				if (ctx.state.touchPad.buttonY.pressed || touch.y >= ctx.gridBg.y || !ctx.prevGridBg.visible)
					ctx.dummyArrow.y = ctx.gridBg.y + diffY;
				else
				{
					var t:Float = (diffY - (ChartingState.GRID_SIZE / (ctx.curQuant / 16)));
					if (touch.y >= ctx.gridBg.y) t *= ctx.curZoom;
					ctx.dummyArrow.y = ctx.gridBg.y + t;
				}

				if (ctx.isMovingNotes)
				{
					var nData:Int = Std.int(Math.max(0, noteData));
					if (ctx.movingNotesLastData != nData)
					{
						var isFirst:Bool = true;
						var movingNotesMinData:Int = 0;
						var movingNotesMaxData:Int = 0;
						for (note in ctx.selectedNotes)
						{
							if (note == null || note.isEvent) continue;
							var data:Int = note.songData[1];
							if (isFirst || data < movingNotesMinData) movingNotesMinData = data;
							if (data > movingNotesMaxData) movingNotesMaxData = data;
							isFirst = false;
						}

						var diff:Int = nData - ctx.movingNotesLastData;
						var maxn:Int = (ChartingState.GRID_PLAYERS * ChartingState.GRID_COLUMNS_PER_PLAYER) - 1;
						movingNotesMinData += diff;
						movingNotesMaxData += diff;
						if (movingNotesMinData < 0) diff -= movingNotesMinData;
						else if (movingNotesMaxData > maxn) diff -= movingNotesMaxData - maxn;

						for (note in ctx.movingNotes)
						{
							if (note == null || note.isEvent) continue;
							note.changeNoteData(note.songData[1] + diff);
							ctx.noteManager.positionNoteXByData(note);
						}
					}
					ctx.movingNotesLastData = nData;

					if (ctx.dummyArrow.y != ctx.movingNotesLastY)
					{
						var diff:Float = ctx.dummyArrow.y - ctx.movingNotesLastY;
						var curSecRow:Int = 0;
						for (note in ctx.movingNotes)
						{
							if (note == null) continue;
							note.chartY += diff;
							var row:Float = (note.chartY / ChartingState.GRID_SIZE) * ctx.curZoom;
							while (curSecRow + 1 < ctx.cachedSectionRow.length && ctx.cachedSectionRow[curSecRow] <= row)
								curSecRow++;

							var rawMovedTime:Float = note.strumTime + (diff * ctx.cachedSectionCrochets[curSecRow] / 4) / ChartingState.GRID_SIZE * ctx.curZoom;
							note.setStrumTime(clampTimeToSongBounds(rawMovedTime));
							ctx.noteManager.positionNoteYOnTime(note, curSecRow);
							if (note.isEvent) cast(note, EditorEventNote).updateEventText();
						}
						ctx.movingNotesLastY = ctx.dummyArrow.y;
					}
				}
				else if (touch.justPressed && !ctx.ignoreClickForThisFrame)
				{
					if (FlxG.keys.pressed.CONTROL)
					{
						if (ctx.selectedNotes.length > 0)
							ctx.noteManager.moveSelectedNotes(noteData, ctx.dummyArrow.y);
						else
							ctx.showOutput('You must select notes to move them!', true);
					}
					else if (touch.x >= ctx.gridBg.x && touch.x < ctx.gridBg.x + ctx.gridBg.width)
					{
						var closeNotes:Array<EditorMetaNote> = ctx.curRenderedNotes.members.filter(function(note:EditorMetaNote)
						{
							var chartY:Float = touch.y - note.chartY;
							return ((note.isEvent && noteData < 0) || note.songData[1] == noteData) && chartY >= 0 && chartY < ChartingState.GRID_SIZE;
						});
						closeNotes.sort(function(a:EditorMetaNote, b:EditorMetaNote) return Math.abs(a.strumTime - touch.y) < Math.abs(b.strumTime - touch.y) ? 1 : -1);

						var closest = closeNotes[0];
						if (closest != null && (!closest.isEvent || !ctx.lockedEvents))
						{
							if (holdingAlt)
							{
								var sel = ctx.selectedNotes.copy();
								if (!ctx.selectedNotes.contains(closest))
								{
									ctx.selectedNotes.push(closest);
									ctx.undoRedo.addUndoAction(SELECT_NOTE, {old: sel, current: ctx.selectedNotes.copy()});
								}
							}
							else if (!FlxG.keys.pressed.CONTROL)
							{
								if (!closest.isEvent) ctx.notes.remove(closest);
								else ctx.events.remove(cast(closest, EditorEventNote));

								ctx.selectedNotes.remove(closest);
								ctx.curRenderedNotes.remove(closest, true);
								ctx.undoRedo.addUndoAction(DELETE_NOTE, !closest.isEvent ? {notes: [closest]} : {events: [closest]});
							}
							if (ctx.selectedNotes.length == 1) ctx.selection.onSelectNote();
							ctx.forceDataUpdate = true;
						}
						else if (!holdingAlt && touch.y >= ctx.gridBg.y && touch.y < ctx.gridBg.y + ctx.gridBg.height)
						{
							var clampedDiffY:Float = Math.max(0, Math.min(diffY, ctx.gridBg.height - 0.001));
							var strumTime:Float = (clampedDiffY / ChartingState.GRID_SIZE * ImportAll.Conductor.stepCrochet / ctx.curZoom) + ctx.cachedSectionTimes[ctx.curSec];
							if (!isTimeWithinSongBounds(strumTime))
								return;

							if (noteData >= 0)
							{
								var typeSelected:String = ctx.noteTypes[ctx.panels.noteTypeDropDown.selectedIndex].trim();
								ctx.arrowNotes.placeArrowNote(strumTime, noteData, typeSelected, holdingAlt);
							}
							else if (!ctx.lockedEvents)
							{
								ctx.noteManager.placeEventAt(strumTime, holdingAlt);
							}
							ctx.selection.onSelectNote();
							ctx.noteManager.softReloadNotes();
						}
					}
				}
			}
			else if (!ctx.ignoreClickForThisFrame)
			{
				if (touch.justPressed)
					ctx.selection.resetSelectedNotes();
				ctx.dummyArrow.visible = false;
			}
		}
	}
	#end
}