package states.editors.chartingState.arrowState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Handles creation, theming, stripe dividers, icon placement, strumlines,
 * and layout rebuilding for the chart grid.
 */
class ArrowGrid
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ArrowGrid');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function createGrids():Void
	{
		var destroyed:Bool = false;
		var stripes:Array<Int> = null;
		if (ctx.prevGridBg != null)
		{
			stripes = ctx.prevGridBg.stripes;
			ctx.state.remove(ctx.prevGridBg);
			ctx.state.remove(ctx.gridBg);
			ctx.state.remove(ctx.nextGridBg);
			ctx.prevGridBg = ImportAll.FlxDestroyUtil.destroy(ctx.prevGridBg);
			ctx.gridBg = ImportAll.FlxDestroyUtil.destroy(ctx.gridBg);
			ctx.nextGridBg = ImportAll.FlxDestroyUtil.destroy(ctx.nextGridBg);
			destroyed = true;
		}

		var columnCount:Int = (ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS) + (ChartingState.SHOW_EVENT_COLUMN ? 1 : 0);
		ctx.gridBg = new EditorGridSprite(columnCount, ctx.gridColors[0], ctx.gridColors[1]);
		ctx.gridBg.screenCenter(X);

		ctx.prevGridBg = new EditorGridSprite(columnCount, ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
		ctx.nextGridBg = new EditorGridSprite(columnCount, ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
		ctx.prevGridBg.x = ctx.nextGridBg.x = ctx.gridBg.x;
		ctx.prevGridBg.stripes = ctx.nextGridBg.stripes = ctx.gridBg.stripes = stripes;

		if (destroyed)
		{
			ctx.state.insert(ctx.state.getFirstNull(), ctx.prevGridBg);
			ctx.state.insert(ctx.state.getFirstNull(), ctx.nextGridBg);
			ctx.state.insert(ctx.state.getFirstNull(), ctx.gridBg);
			ctx.sectionManager.loadSection();
		}
		else
		{
			ctx.state.add(ctx.prevGridBg);
			ctx.state.add(ctx.nextGridBg);
			ctx.state.add(ctx.gridBg);
		}
		log.info('Created chart grids with $columnCount columns (destroyed=$destroyed)');
	}

	public function changeTheme(changeTo:ChartingTheme, ?doSave:Bool = true):Void
	{
		var oldTheme:ChartingTheme = ctx.theme;
		ctx.theme = changeTo;
		ctx.chartEditorSave.data.theme = changeTo;
		if (doSave) ctx.chartEditorSave.flush();

		switch (ctx.theme)
		{
			case LIGHT:
				ctx.bg.color = 0xFFA0A0A0;
				ctx.gridColors = [0xFFDFDFDF, 0xFFBFBFBF];
				ctx.gridColorsOther = [0xFF5F5F5F, 0xFF4A4A4A];
			case DARK:
				ctx.bg.color = 0xFF222222;
				ctx.gridColors = [0xFF3F3F3F, 0xFF2F2F2F];
				ctx.gridColorsOther = [0xFF1F1F1F, 0xFF111111];
			case VSLICE:
				ctx.bg.color = 0xFF673AB7;
				ctx.gridColors = [0xFFD0D0D0, 0xFFAFAFAF];
				ctx.gridColorsOther = [0xFF595959, 0xFF464646];
			case CUSTOM:
				ctx.bg.color = ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.customBgColor);
				ctx.gridColors = [
					ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.customGridColors[0]),
					ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.customGridColors[1])
				];
				ctx.gridColorsOther = [
					ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.customNextGridColors[0]),
					ImportAll.CoolUtil.colorFromString(ctx.chartEditorSave.data.customNextGridColors[1])
				];
			default:
				ctx.bg.color = 0xFF303030;
				ctx.gridColors = [0xFFDFDFDF, 0xFFBFBFBF];
				ctx.gridColorsOther = [0xFF5F5F5F, 0xFF4A4A4A];
		}

		if (ctx.theme != oldTheme || ctx.theme == CUSTOM)
		{
			if (ctx.gridBg != null)
			{
				ctx.gridBg.loadGrid(ctx.gridColors[0], ctx.gridColors[1]);
				ctx.gridBg.vortexLineEnabled = ctx.vortexEnabled;
				ctx.gridBg.vortexLineSpace = ChartingState.GRID_SIZE * 4 * ctx.curZoom;
			}
			if (ctx.prevGridBg != null)
			{
				ctx.prevGridBg.loadGrid(ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
				ctx.prevGridBg.vortexLineEnabled = ctx.vortexEnabled;
				ctx.prevGridBg.vortexLineSpace = ChartingState.GRID_SIZE * 4 * ctx.curZoom;
			}
			if (ctx.nextGridBg != null)
			{
				ctx.nextGridBg.loadGrid(ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
				ctx.nextGridBg.vortexLineEnabled = ctx.vortexEnabled;
				ctx.nextGridBg.vortexLineSpace = ChartingState.GRID_SIZE * 4 * ctx.curZoom;
			}
			log.info('Applied editor theme: ${ctx.theme}');
		}
	}

	public function rebuildGridLayout():Void
	{
		ctx.maniaCount = ctx.mania.getActiveMania();
		if (ctx.maniaCount <= 4) ctx.lineCharMode = 0;

		var totalNoteCols:Int = ctx.mania.getGridNoteColumnsCount();
		var columnCount:Int = totalNoteCols + (ChartingState.SHOW_EVENT_COLUMN ? 1 : 0);

		if (ctx.prevGridBg != null)
		{
			ctx.state.remove(ctx.prevGridBg);
			ctx.state.remove(ctx.gridBg);
			ctx.state.remove(ctx.nextGridBg);
			ctx.prevGridBg = ImportAll.FlxDestroyUtil.destroy(ctx.prevGridBg);
			ctx.gridBg = ImportAll.FlxDestroyUtil.destroy(ctx.gridBg);
			ctx.nextGridBg = ImportAll.FlxDestroyUtil.destroy(ctx.nextGridBg);
		}

		ctx.gridBg = new EditorGridSprite(columnCount, ctx.gridColors[0], ctx.gridColors[1]);
		ctx.gridBg.screenCenter(X);

		ctx.prevGridBg = new EditorGridSprite(columnCount, ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
		ctx.nextGridBg = new EditorGridSprite(columnCount, ctx.gridColorsOther[0], ctx.gridColorsOther[1]);
		ctx.prevGridBg.x = ctx.nextGridBg.x = ctx.gridBg.x;

		var stripes:Array<Int> = [];
		var colOffset:Int = ChartingState.SHOW_EVENT_COLUMN ? 1 : 0;
		if (colOffset > 0) stripes.push(colOffset);
		if (ctx.maniaCount <= 4 || ctx.lineCharMode == 2)
			stripes.push(colOffset + 4);
		else if (ctx.maniaCount > 4 && ctx.lineCharMode == 0)
		{
			if (ctx.maniaCount > 4) stripes.push(colOffset + 4);
			if (ctx.maniaCount > 8) stripes.push(colOffset + 8);
		}
		ctx.prevGridBg.stripes = ctx.nextGridBg.stripes = ctx.gridBg.stripes = stripes;

		var bgIdx:Int = ctx.state.members.indexOf(ctx.bg);
		var insertPos:Int = (bgIdx >= 0) ? (bgIdx + 1) : 0;
		ctx.state.insert(insertPos, ctx.prevGridBg);
		ctx.state.insert(insertPos + 1, ctx.nextGridBg);
		ctx.state.insert(insertPos + 2, ctx.gridBg);

		if (ctx.timeLine != null)
		{
			ctx.timeLine.x = ctx.gridBg.x;
			ctx.timeLine.setGraphicSize(Std.int(ctx.gridBg.width), 4);
			ctx.timeLine.updateHitbox();
		}
		if (ctx.eventLockOverlay != null)
			ctx.eventLockOverlay.x = ctx.gridBg.x;
		if (ctx.vortexIndicator != null)
			ctx.vortexIndicator.x = ctx.gridBg.x - ChartingState.GRID_SIZE;
		if (ctx.waveformSprite != null)
			ctx.waveformSprite.x = ctx.gridBg.x + (ChartingState.SHOW_EVENT_COLUMN ? ChartingState.GRID_SIZE : 0);
		if (ctx.eventIcon != null)
			ctx.eventIcon.x = ctx.gridBg.x + (ChartingState.GRID_SIZE * 0.5) - ctx.eventIcon.width / 2;

		// Reposition HealthIcons
		var noteStartX:Float = ctx.gridBg.x + (ChartingState.SHOW_EVENT_COLUMN ? ChartingState.GRID_SIZE : 0);
		if (ctx.icons.length >= 2)
		{
			if (ctx.maniaCount <= 4 || ctx.lineCharMode == 2)
			{
				ctx.icons[0].visible = true;
				ctx.icons[1].visible = true;
				ctx.icons[0].x = noteStartX + ChartingState.GRID_SIZE * 2 - ctx.icons[0].width / 2;
				ctx.icons[1].x = noteStartX + ChartingState.GRID_SIZE * 6 - ctx.icons[1].width / 2;
			}
			else if (ctx.lineCharMode == 0)
			{
				ctx.icons[0].visible = true;
				ctx.icons[1].visible = false;
				ctx.icons[0].x = noteStartX + ChartingState.GRID_SIZE * (totalNoteCols / 2) - ctx.icons[0].width / 2;
			}
			else
			{
				ctx.icons[0].visible = false;
				ctx.icons[1].visible = true;
				ctx.icons[1].x = noteStartX + ChartingState.GRID_SIZE * 2 - ctx.icons[1].width / 2;
			}
		}

		// Reposition existing strumLineNotes without heavy texture reloads
		while (ctx.strumLineNotes.length < totalNoteCols)
		{
			var idx:Int = ctx.strumLineNotes.length;
			var note:StrumNoteObject = new StrumNoteObject(noteStartX + (ChartingState.GRID_SIZE * idx), FlxG.height / 2, idx % 4, 0);
			note.scrollFactor.set();
			note.playAnim('static');
			note.alpha = 0.4;
			note.updateHitbox();
			if (note.width > note.height) note.setGraphicSize(ChartingState.GRID_SIZE);
			else note.setGraphicSize(0, ChartingState.GRID_SIZE);
			note.updateHitbox();
			ctx.strumLineNotes.add(note);
		}
		for (i in 0...ctx.strumLineNotes.length)
		{
			var sn:StrumNoteObject = ctx.strumLineNotes.members[i];
			if (sn == null) continue;
			sn.visible = (ctx.vortexEnabled && i < totalNoteCols);
			sn.active = (ctx.vortexEnabled && i < totalNoteCols);
			if (i < totalNoteCols)
			{
				sn.x = (noteStartX + (ChartingState.GRID_SIZE * i)) + ChartingState.GRID_SIZE / 2 - sn.width / 2;
				sn.y = (FlxG.height / 2) + ChartingState.GRID_SIZE / 2 - sn.height / 2;
			}
		}

		for (note in ctx.notes)
			if (note != null)
				ctx.noteManager.positionNoteXByData(note);

		if (ctx.panels != null)
			ctx.panels.syncModeControlsVisibility();

		ctx.sectionManager.loadSection();
		ctx.songData.updateHeads(true);
		log.info('Rebuilt grid layout: cols=$columnCount, mania=${ctx.maniaCount}K, lineCharMode=${ctx.lineCharMode}');
	}

	public function updateGridVisibility():Void
	{
		if (ctx.menuPanels != null)
		{
			if (ctx.menuPanels.showLastGridButton != null)
				ctx.menuPanels.showLastGridButton.text.text = ctx.showPreviousSection ? '  Hide Last Section' : '  Show Last Section';
			if (ctx.menuPanels.showNextGridButton != null)
				ctx.menuPanels.showNextGridButton.text.text = ctx.showNextSection ? '  Hide Next Section' : '  Show Next Section';
			if (ctx.menuPanels.noteTypeLabelsButton != null)
				ctx.menuPanels.noteTypeLabelsButton.text.text = ctx.showNoteTypeLabels ? '  Hide Note Labels' : '  Show Note Labels';
		}

		ctx.prevGridBg.visible = (ctx.curSec > 0 && ctx.showPreviousSection);
		ctx.nextGridBg.visible = (ctx.curSec < ImportAll.PlayState.SONG.notes.length - 1 && ctx.showNextSection);

		for (num => text in EditorMetaNote.noteTypeTexts)
			text.visible = ctx.showNoteTypeLabels;
		ctx.noteManager.softReloadNotes();
	}

	public function updateScrollY():Void
	{
		var secStartTime:Null<Float> = cast ctx.cachedSectionTimes[ctx.curSec];
		var secCrochet:Null<Float> = cast ctx.cachedSectionCrochets[ctx.curSec];
		var secRows:Null<Float> = cast ctx.cachedSectionRow[ctx.curSec];
		if (secStartTime == null || secCrochet == null || secRows == null) return;

		ctx.scrollY = (((ImportAll.Conductor.songPosition - secStartTime) / secCrochet * ChartingState.GRID_SIZE * 4) + (secRows * ChartingState.GRID_SIZE)) * ctx.curZoom - FlxG.height / 2;
	}
}