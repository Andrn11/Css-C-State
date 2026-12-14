package states.editors.chartingState.arrowState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages Multi-Mania lane counts (4K..12K), visual column mappings,
 * line character view modes (Player / Opponent / Both), and lane-lock checks.
 */
class ManiaManager
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('ManiaManager');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function getActiveMania():Int
	{
		if (ChartMode.isOsu(ctx))
		{
			if (ImportAll.PlayState.SONG != null)
				ImportAll.PlayState.SONG.mania = 12;
			return 12;
		}
		if (ImportAll.PlayState.SONG != null && ImportAll.PlayState.SONG.mania != null && ImportAll.PlayState.SONG.mania >= 4)
			return Std.int(Math.min(12, ImportAll.PlayState.SONG.mania));
		return 4;
	}

	public function getGridNoteColumnsCount():Int
	{
		if (ChartMode.isOsu(ctx))
			return (ctx.lineCharMode == 1) ? 4 : 12;

		ctx.maniaCount = getActiveMania();
		if (ctx.maniaCount <= 4)
			return ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS; // 8

		return switch (ctx.lineCharMode)
		{
			case 0: ctx.maniaCount; // Player lines only (5..12)
			case 1: 4;              // Opponent lines only (4)
			default: 8;             // Both sides (4 player + 4 opponent)
		};
	}

	/**
	 * Converts visual grid column (0-based after Event column) -> internal note ID.
	 */
	public function gridColToInternalData(gridCol:Int):Int
	{
		if (ChartMode.isOsu(ctx))
			return (ctx.lineCharMode == 1) ? (4 + (gridCol % 4)) : gridCol;

		if (ctx.maniaCount <= 4)
			return gridCol;

		return switch (ctx.lineCharMode)
		{
			case 0: gridCol; // Player 0..(maniaCount-1)
			case 1: 100 + gridCol; // Opponent 100..103
			default: (gridCol < 4) ? gridCol : (100 + (gridCol - 4)); // 0..3 player, 4..7 -> 100..103 opp
		};
	}

	/**
	 * Converts internal note ID -> visual grid column (or -1 if hidden in current Line Char view).
	 */
	public function internalDataToGridCol(internalData:Int):Int
	{
		if (ChartMode.isOsu(ctx))
		{
			if (ctx.lineCharMode == 1)
				return (internalData >= 4 && internalData <= 7) ? (internalData - 4) : -1;
			return (internalData >= 0 && internalData < 12) ? internalData : -1;
		}

		if (ctx.maniaCount <= 4)
			return internalData;

		var isOpp:Bool = (internalData >= 100);
		var lane:Int = isOpp ? (internalData - 100) : internalData;

		return switch (ctx.lineCharMode)
		{
			case 0: (!isOpp && lane >= 0 && lane < ctx.maniaCount) ? lane : -1;
			case 1: (isOpp && lane >= 0 && lane < 4) ? lane : -1;
			default:
				if (!isOpp && lane >= 0 && lane < 4) lane;
				else if (isOpp && lane >= 0 && lane < 4) 4 + lane;
				else -1;
		};
	}

	public function isPlayerSideInternalId(internalId:Int, ?curMania:Null<Int> = null):Bool
	{
		var m:Int = (curMania != null) ? curMania : getActiveMania();
		if (m > 4)
			return (internalId < 100);
		return (internalId < 4);
	}

	public function applyManiaChange(newMania:Int):Bool
	{
		var oldMania:Int = getActiveMania();
		newMania = Std.int(Math.max(4, Math.min(12, newMania)));
		if (newMania == oldMania) return false;

		// Block lowering Mania if lanes >= newMania are currently in use
		if (newMania < oldMania)
		{
			var maxUsedLane:Int = -1;
			for (note in ctx.notes)
			{
				if (note == null || note.isEvent) continue;
				if (note.chartNoteData < 100 && note.chartNoteData > maxUsedLane)
					maxUsedLane = note.chartNoteData;
			}
			if (maxUsedLane >= newMania)
			{
				var msg:String = 'Locked: Clear notes on lane ${ImportAll.Song.formatManiaPlayerLane(maxUsedLane)} (${maxUsedLane + 1}K) before lowering Mania!';
				log.warn(msg);
				ctx.showOutput(msg, true);
				return false;
			}
		}

		ImportAll.PlayState.SONG.mania = newMania;
		ctx.maniaCount = newMania;

		for (note in ctx.notes)
		{
			if (note == null || note.isEvent) continue;

			// Migrate legacy 4K opponent notes (4..7) to Multi-Mania opponent IDs (100..103)
			if (oldMania == 4 && newMania > 4 && note.chartNoteData >= 4 && note.chartNoteData <= 7)
			{
				note.chartNoteData = 100 + (note.chartNoteData - 4);
				note.mustPress = false;
			}
			// Migrate Multi-Mania opponent notes (100..103) back to 4K opponent IDs (4..7)
			else if (oldMania > 4 && newMania == 4 && note.chartNoteData >= 100 && note.chartNoteData <= 103)
			{
				note.chartNoteData = 4 + (note.chartNoteData - 100);
				note.mustPress = false;
			}

			note.songData[1] = ImportAll.MetaNote.encodeSongDataId(note.chartNoteData, newMania);
		}

		log.info('Mania changed from ${oldMania}K to ${newMania}K');
		ctx.arrowGrid.rebuildGridLayout();
		ctx.showOutput('Mania set to ${newMania}K');
		return true;
	}
}