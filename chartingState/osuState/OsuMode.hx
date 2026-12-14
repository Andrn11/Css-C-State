package states.editors.chartingState.osuState;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartMode;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages Osu-Slice mode activation, 12x6 circle vs 4K opponent view toggle,
 * and Osu-specific chart metadata defaults.
 */
class OsuMode
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('OsuMode');

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;
	}

	public function activateOsuMode():Void
	{
		ChartMode.setMode(ctx, OSU_SLICE);
		ctx.osuSliderStartPending = null;
		ctx.lineCharMode = 0;

		if (ImportAll.PlayState.SONG != null)
		{
			ImportAll.PlayState.SONG.mania = 12;
			if (ImportAll.PlayState.SONG.approachSpeed == null || ImportAll.PlayState.SONG.approachSpeed <= 0)
				ImportAll.PlayState.SONG.approachSpeed = 1000;
		}
		ctx.maniaCount = 12;

		ctx.arrowGrid.rebuildGridLayout();
		ctx.noteManager.reloadNotes();
		ctx.showOutput('ChartType switched to: Osu-Slice');
	}

	public function toggleOsuNoteKind():Void
	{
		ctx.osuNoteKind = (ctx.osuNoteKind == 1) ? 2 : 1;
		ctx.osuSliderStartPending = null;
		if (ctx.panels != null && ctx.panels.osuNoteKindButton != null)
		{
			ctx.panels.osuNoteKindButton.text.text = (ctx.osuNoteKind == 1)
				? 'Osu Object: 1 - Hit Circle'
				: 'Osu Object: 2 - Slider Circle';
		}
		log.info('Osu note kind switched to: ${ctx.osuNoteKind}');
		if (ctx.osuNoteKind == 2)
			ctx.showOutput('Osu Slider mode: Click Start point, then End point (max 3 sections)!');
	}
}