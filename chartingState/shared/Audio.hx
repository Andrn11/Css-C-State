package states.editors.chartingState.shared;

import states.editors.chartingState.core.AllLog;
import states.editors.chartingState.core.ChartingContext;
import states.editors.chartingState.core.ImportAll;

/**
 * Manages song inst/vocals playback, pitch/playback rate, hitsounds, metronome,
 * waveform generation, and background FreakyMusic playlist.
 */
class Audio
{
	private var ctx:ChartingContext;
	private var log = AllLog.createModule('Audio');

	public var vocals:FlxSound;
	public var opponentVocals:FlxSound;
	public var playbackRate:Float = 1;
	public var songFinished:Bool = false;
	public var lastBeatHit:Int = 0;

	// Background FreakyMusic player
	public var editorBgMusic:FlxSound;
	public var editorBgPlaylist:Array<String> = [];
	public var editorBgTrackIndex:Int = -1;
	public var editorBgEnabled:Bool = true;
	public var editorBgVolume:Float = 0.45;
	public var editorBgShuffle:Bool = true;

	private var wavData:Array<Array<Array<Float>>> = [[[0], [0]], [[0], [0]]];

	public function new(ctx:ChartingContext)
	{
		this.ctx = ctx;

		vocals = new FlxSound();
		opponentVocals = new FlxSound();
		editorBgMusic = new FlxSound();

		FlxG.sound.list.add(vocals);
		FlxG.sound.list.add(opponentVocals);
		FlxG.sound.list.add(editorBgMusic);

		vocals.autoDestroy = false;
		vocals.looped = true;
		opponentVocals.autoDestroy = false;
		opponentVocals.looped = true;
		editorBgMusic.autoDestroy = false;
		editorBgMusic.looped = false;
		editorBgMusic.onComplete = function() playNextEditorBgTrack(true);
	}

	public function loadMusic(?killAudio:Bool = false):Void
	{
		setSongPlaying(false);
		var time:Float = ImportAll.Conductor.songPosition;

		if (killAudio)
		{
			var sndsToKill:Array<String> = [];
			for (key => snd in ImportAll.CacheSystem.currentTrackedSounds)
			{
				if (key.contains('/songs/${ImportAll.Paths.formatToSongPath(ImportAll.PlayState.SONG.song)}/') && snd != null)
				{
					sndsToKill.push(key);
					snd.close();
				}
			}

			for (key in sndsToKill)
			{
				ImportAll.Assets.cache.clear(key);
				ImportAll.CacheSystem.currentTrackedSounds.remove(key);
				ImportAll.CacheSystem.localTrackedAssets.remove(key);
			}
			log.info('Cleared ${sndsToKill.length} cached sound(s) for reload');
		}

		try
		{
			FlxG.sound.playMusic(ImportAll.Paths.inst(ImportAll.PlayState.SONG.song), 0);
			FlxG.sound.music.pause();
			FlxG.sound.music.time = time;
			FlxG.sound.music.onComplete = (function() songFinished = true);

			if (ctx.panels != null)
			{
				ctx.panels.maxTime = FlxG.sound.music.length;
				if (ctx.panels.prevEndInput != null)
					ctx.panels.prevEndInput.max = ImportAll.FlxMath.roundDecimal(ctx.panels.maxTime / 1000, 2);
			}
		}
		catch (e:HxException)
		{
			log.error('Error loading song inst: ${e.message}');
			return;
		}

		@:privateAccess vocals.cleanup(true);
		@:privateAccess opponentVocals.cleanup(true);
		if (ImportAll.PlayState.SONG.needsVoices)
		{
			try
			{
				var p1Voc:String = (ctx.characterData.vocalsP1 == null || ctx.characterData.vocalsP1.length < 1) ? 'Player' : ctx.characterData.vocalsP1;
				var playerVocals:FlashSound = ImportAll.Paths.voices(ImportAll.PlayState.SONG.song, p1Voc);
				vocals.loadEmbedded(playerVocals != null ? playerVocals : ImportAll.Paths.voices(ImportAll.PlayState.SONG.song));
				vocals.volume = 0;
				vocals.play();
				vocals.pause();
				vocals.time = time;

				var p2Voc:String = (ctx.characterData.vocalsP2 == null || ctx.characterData.vocalsP2.length < 1) ? 'Opponent' : ctx.characterData.vocalsP2;
				var oppVocals:FlashSound = ImportAll.Paths.voices(ImportAll.PlayState.SONG.song, p2Voc);
				if (oppVocals != null && oppVocals.length > 0)
				{
					opponentVocals.loadEmbedded(oppVocals);
					opponentVocals.volume = 0;
					opponentVocals.play();
					opponentVocals.pause();
					opponentVocals.time = time;
				}
			}
			catch (e:Dynamic)
			{
				log.warn('Optional vocals failed to load: $e');
			}
		}

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Chart Editor', 'Song: ' + ImportAll.PlayState.SONG.song);
		#end

		updateAudioVolume();
		resumeEditorBgMusicIfIdle();
		setPitch();
		ctx.sectionManager.cacheSections();
		log.info('Loaded music for song: ${ImportAll.PlayState.SONG.song}');
	}

	public function syncInitialTime(shouldReset:Bool):Void
	{
		if (!shouldReset && FlxG.sound.music != null)
		{
			vocals.time = opponentVocals.time = FlxG.sound.music.time = ImportAll.Conductor.songPosition - ImportAll.Conductor.offset;
			if (FlxG.sound.music.time >= vocals.length)
				vocals.pause();
			if (FlxG.sound.music.time >= opponentVocals.length)
				opponentVocals.pause();
		}
	}

	public function onSongComplete():Void
	{
		log.info('Song playback reached end');
		setSongPlaying(false);
		ImportAll.Conductor.songPosition = FlxG.sound.music.time = vocals.time = opponentVocals.time = FlxG.sound.music.length - 1;
		ctx.curSec = ImportAll.PlayState.SONG.notes.length - 1;
		ctx.forceDataUpdate = true;
	}

	public function updateAudioVolume():Void
	{
		if (FlxG.sound.music == null) return;
		if (ctx.panels != null && ctx.panels.instVolumeStepper != null)
		{
			FlxG.sound.music.volume = ctx.panels.instVolumeStepper.value;
			vocals.volume = ctx.panels.playerVolumeStepper.value;
			opponentVocals.volume = ctx.panels.opponentVolumeStepper.value;
			if (ctx.panels.instMuteCheckBox.checked) FlxG.sound.music.volume = 0;
			if (ctx.panels.playerMuteCheckBox.checked) vocals.volume = 0;
			if (ctx.panels.opponentMuteCheckBox.checked) opponentVocals.volume = 0;
		}
	}

	public function setPitch(?value:Null<Float>):Void
	{
		#if FLX_PITCH
		if (value == null) value = playbackRate;
		if (FlxG.sound.music != null) FlxG.sound.music.pitch = value;
		vocals.pitch = value;
		opponentVocals.pitch = value;
		#end
	}

	public function setSongPlaying(doPlay:Bool):Void
	{
		if (FlxG.sound.music == null) return;

		vocals.time = FlxG.sound.music.time;
		opponentVocals.time = FlxG.sound.music.time;

		if (doPlay)
		{
			if (editorBgMusic != null && editorBgMusic.playing)
				editorBgMusic.pause();
			FlxG.sound.music.play();
			if (FlxG.sound.music.time < vocals.length) vocals.play(true, FlxG.sound.music.time);
			if (FlxG.sound.music.time < opponentVocals.length) opponentVocals.play(true, FlxG.sound.music.time);
			updateAudioVolume();
		}
		else
		{
			FlxG.sound.music.pause();
			vocals.pause();
			opponentVocals.pause();
			resumeEditorBgMusicIfIdle();
		}

		for (note in ctx.strumLineNotes)
		{
			note.alpha = doPlay ? 1 : 0.4;
			if (!doPlay)
			{
				note.playAnim('static');
				note.resetAnim = 0;
			}
		}
	}

	public function processTimelineAudio(lastTime:Float, curBeat:Int):Void
	{
		var vortexPlaying:Bool = (ctx.vortexEnabled && FlxG.sound.music != null && FlxG.sound.music.playing);
		var canPlayHitSound:Bool = (FlxG.sound.music != null && FlxG.sound.music.playing && lastTime < ImportAll.Conductor.songPosition);
		var hitSoundPlayer:Bool = (ctx.panels != null && ctx.panels.hitsoundPlayerStepper != null && ctx.panels.hitsoundPlayerStepper.value > 0);
		var hitSoundOpp:Bool = (ctx.panels != null && ctx.panels.hitsoundOpponentStepper != null && ctx.panels.hitsoundOpponentStepper.value > 0);

		for (note in ctx.curRenderedNotes)
		{
			if (note == null || note.isEvent) continue;

			note.alpha = (note.strumTime >= ImportAll.Conductor.songPosition) ? 1 : 0.6;
			if (ImportAll.Conductor.songPosition > note.strumTime && lastTime <= note.strumTime)
			{
				if (canPlayHitSound)
				{
					if (hitSoundPlayer && note.mustPress)
					{
						FlxG.sound.play(ImportAll.Paths.sound('hitsound'), ctx.panels.hitsoundPlayerStepper.value);
						hitSoundPlayer = false;
					}
					else if (hitSoundOpp && !note.mustPress)
					{
						FlxG.sound.play(ImportAll.Paths.sound('hitsound'), ctx.panels.hitsoundOpponentStepper.value);
						hitSoundOpp = false;
					}
				}

				if (vortexPlaying)
				{
					var strumNote:StrumNoteObject = ctx.strumLineNotes.members[note.songData[1]];
					if (strumNote != null)
					{
						strumNote.playAnim('confirm', true);
						strumNote.resetAnim = Math.max(ImportAll.Conductor.stepCrochet * 1.25, note.sustainLength) / 1000 / playbackRate;
					}
				}
			}
		}

		if (ctx.panels != null && ctx.panels.metronomeStepper != null && ctx.panels.metronomeStepper.value > 0 && lastBeatHit != curBeat)
			FlxG.sound.play(ImportAll.Paths.sound('Metronome_Tick'), ctx.panels.metronomeStepper.value);

		lastBeatHit = curBeat;
	}

	// --- FreakyMusic Background Playlist ---
	public function formatEditorBgTrackName(path:String):String
	{
		if (path == null || path.length < 1) return 'None';
		var clean:String = path.replace('\\', '/');
		if (clean.startsWith('assets/freaky-musics/'))
			clean = clean.substr('assets/freaky-musics/'.length);
		if (clean.toLowerCase().endsWith('.ogg'))
			clean = clean.substr(0, clean.length - 4);
		return clean;
	}

	public function updateEditorBgStatusLabel():Void
	{
		if (ctx.menuPanels == null || ctx.menuPanels.editorBgStatusText == null) return;
		var trackLabel:String = (editorBgTrackIndex >= 0 && editorBgTrackIndex < editorBgPlaylist.length)
			? formatEditorBgTrackName(editorBgPlaylist[editorBgTrackIndex])
			: 'None';
		var stateTag:String = !editorBgEnabled ? 'OFF' : ((editorBgMusic != null && editorBgMusic.playing) ? 'PLAYING' : 'PAUSED');
		ctx.menuPanels.editorBgStatusText.text = 'State: $stateTag (${editorBgPlaylist.length} tracks)\nNow: $trackLabel';
	}

	public function resumeEditorBgMusicIfIdle():Void
	{
		if (!editorBgEnabled || editorBgMusic == null) return;
		if (FlxG.sound.music != null && FlxG.sound.music.playing) return;
		if (ctx.state.subState != null) return;

		if (editorBgMusic.length > 0 && !editorBgMusic.playing)
		{
			editorBgMusic.volume = editorBgVolume;
			editorBgMusic.play();
			updateEditorBgStatusLabel();
		}
		else if (editorBgMusic.length <= 0)
		{
			playNextEditorBgTrack(true);
		}
	}

	public function playEditorBgTrackAt(index:Int, autoStart:Bool = true):Void
	{
		if (editorBgPlaylist.length < 1)
		{
			editorBgPlaylist = ImportAll.FreakyMusic.scanAllTracks();
			if (editorBgPlaylist.length < 1)
			{
				updateEditorBgStatusLabel();
				return;
			}
		}

		editorBgTrackIndex = ImportAll.FlxMath.wrap(index, 0, editorBgPlaylist.length - 1);
		var trackPath:String = editorBgPlaylist[editorBgTrackIndex];
		var snd:FlashSound = ImportAll.FreakyMusic.loadTrackSound(trackPath);
		if (snd == null)
		{
			log.warn('Failed to load FreakyMusic track: $trackPath');
			updateEditorBgStatusLabel();
			return;
		}

		editorBgMusic.stop();
		editorBgMusic.loadEmbedded(snd, false, false, function() playNextEditorBgTrack(true));
		editorBgMusic.volume = editorBgVolume;

		if (autoStart && editorBgEnabled && (FlxG.sound.music == null || !FlxG.sound.music.playing))
		{
			editorBgMusic.play();
		}
		updateEditorBgStatusLabel();
	}

	public function playNextEditorBgTrack(autoStart:Bool = true):Void
	{
		if (editorBgPlaylist.length < 1)
			editorBgPlaylist = ImportAll.FreakyMusic.scanAllTracks();
		if (editorBgPlaylist.length < 1) return;

		var nextIdx:Int = editorBgTrackIndex + 1;
		if (editorBgShuffle && editorBgPlaylist.length > 1)
		{
			nextIdx = FlxG.random.int(0, editorBgPlaylist.length - 1, [editorBgTrackIndex]);
		}
		playEditorBgTrackAt(nextIdx, autoStart);
	}

	// --- Waveform Rendering ---
	public function updateWaveform():Void
	{
		#if (lime_cffi && !macro)
		if (ctx.curSec < 0 || ctx.curSec >= ctx.cachedSectionTimes.length || !ctx.waveformEnabled)
		{
			ctx.waveformSprite.visible = false;
			return;
		}

		ctx.waveformSprite.visible = true;
		ctx.waveformSprite.y = ctx.gridBg.y;
		var width:Int = Std.int(ChartingState.GRID_SIZE * ChartingState.GRID_COLUMNS_PER_PLAYER * ChartingState.GRID_PLAYERS);
		var height:Int = Std.int(ctx.gridBg.height);
		if (Std.int(ctx.waveformSprite.height) != height && ctx.waveformSprite.pixels != null)
		{
			ctx.waveformSprite.pixels.dispose();
			ctx.waveformSprite.pixels.disposeImage();
			ctx.waveformSprite.makeGraphic(width, height, 0x00FFFFFF);
		}
		ctx.waveformSprite.pixels.fillRect(new FlashRectangle(0, 0, width, height), 0x00FFFFFF);

		wavData[0][0].clear();
		wavData[0][1].clear();
		wavData[1][0].clear();
		wavData[1][1].clear();

		var sound:FlxSound = switch (ctx.waveformTarget)
		{
			case INST: FlxG.sound.music;
			case PLAYER: vocals;
			case OPPONENT: opponentVocals;
			default: null;
		}

		@:privateAccess
		if (sound != null && sound._sound != null && sound._sound.__buffer != null)
		{
			var bytes:HxBytes = sound._sound.__buffer.data.toBytes();
			wavData = waveformData(
				sound._sound.__buffer,
				bytes,
				ctx.cachedSectionTimes[ctx.curSec] - ImportAll.Conductor.offset,
				ctx.cachedSectionTimes[ctx.curSec + 1] - ImportAll.Conductor.offset,
				1,
				wavData,
				height
			);
		}

		var gSize:Int = Std.int(ChartingState.GRID_SIZE * 8);
		var hSize:Int = Std.int(gSize / 2);
		var size:Float = 1;

		var leftLength:Int = (wavData[0][0].length > wavData[0][1].length ? wavData[0][0].length : wavData[0][1].length);
		var rightLength:Int = (wavData[1][0].length > wavData[1][1].length ? wavData[1][0].length : wavData[1][1].length);
		var length:Int = leftLength > rightLength ? leftLength : rightLength;

		for (index in 0...length)
		{
			var lmin:Float = ImportAll.FlxMath.bound(((index < wavData[0][0].length && index >= 0) ? wavData[0][0][index] : 0) * (gSize / 1.12), -hSize, hSize) / 2;
			var lmax:Float = ImportAll.FlxMath.bound(((index < wavData[0][1].length && index >= 0) ? wavData[0][1][index] : 0) * (gSize / 1.12), -hSize, hSize) / 2;

			var rmin:Float = ImportAll.FlxMath.bound(((index < wavData[1][0].length && index >= 0) ? wavData[1][0][index] : 0) * (gSize / 1.12), -hSize, hSize) / 2;
			var rmax:Float = ImportAll.FlxMath.bound(((index < wavData[1][1].length && index >= 0) ? wavData[1][1][index] : 0) * (gSize / 1.12), -hSize, hSize) / 2;

			ctx.waveformSprite.pixels.fillRect(new FlashRectangle(hSize - (lmin + rmin), index * size, (lmin + rmin) + (lmax + rmax), size), FlxColor.WHITE);
		}
		#else
		ctx.waveformSprite.visible = false;
		#end
	}

	public function waveformData(buffer:LimeAudioBuffer, bytes:HxBytes, time:Float, endTime:Float, multiply:Float = 1, ?array:Array<Array<Array<Float>>>, ?steps:Float):Array<Array<Array<Float>>>
	{
		#if (lime_cffi && !macro)
		if (buffer == null || buffer.data == null) return [[[0], [0]], [[0], [0]]];

		var khz:Float = (buffer.sampleRate / 1000);
		var channels:Int = buffer.channels;
		var index:Int = Std.int(time * khz);
		var samples:Float = ((endTime - time) * khz);

		if (steps == null) steps = 1280;

		var samplesPerRow:Float = samples / steps;
		var samplesPerRowI:Int = Std.int(samplesPerRow);

		var gotIndex:Int = 0;
		var lmin:Float = 0;
		var lmax:Float = 0;
		var rmin:Float = 0;
		var rmax:Float = 0;
		var rows:Float = 0;
		var simpleSample:Bool = true;
		var v1:Bool = false;

		if (array == null) array = [[[0], [0]], [[0], [0]]];

		while (index < (bytes.length - 1))
		{
			if (index >= 0)
			{
				var byte:Int = bytes.getUInt16(index * channels * 2);
				if (byte > 65535 / 2) byte -= 65535;
				var sample:Float = (byte / 65535);

				if (sample > 0)
				{
					if (sample > lmax) lmax = sample;
				}
				else if (sample < 0)
				{
					if (sample < lmin) lmin = sample;
				}

				if (channels >= 2)
				{
					byte = bytes.getUInt16((index * channels * 2) + 2);
					if (byte > 65535 / 2) byte -= 65535;
					sample = (byte / 65535);

					if (sample > 0)
					{
						if (sample > rmax) rmax = sample;
					}
					else if (sample < 0)
					{
						if (sample < rmin) rmin = sample;
					}
				}
			}

			v1 = samplesPerRowI > 0 ? (index % samplesPerRowI == 0) : false;
			while (simpleSample ? v1 : rows >= samplesPerRow)
			{
				v1 = false;
				rows -= samplesPerRow;
				gotIndex++;

				var lRMin:Float = Math.abs(lmin) * multiply;
				var lRMax:Float = lmax * multiply;
				var rRMin:Float = Math.abs(rmin) * multiply;
				var rRMax:Float = rmax * multiply;

				if (gotIndex > array[0][0].length) array[0][0].push(lRMin);
				else array[0][0][gotIndex - 1] = array[0][0][gotIndex - 1] + lRMin;

				if (gotIndex > array[0][1].length) array[0][1].push(lRMax);
				else array[0][1][gotIndex - 1] = array[0][1][gotIndex - 1] + lRMax;

				if (channels >= 2)
				{
					if (gotIndex > array[1][0].length) array[1][0].push(rRMin);
					else array[1][0][gotIndex - 1] = array[1][0][gotIndex - 1] + rRMin;

					if (gotIndex > array[1][1].length) array[1][1].push(rRMax);
					else array[1][1][gotIndex - 1] = array[1][1][gotIndex - 1] + rRMax;
				}
				else
				{
					if (gotIndex > array[1][0].length) array[1][0].push(lRMin);
					else array[1][0][gotIndex - 1] = array[1][0][gotIndex - 1] + lRMin;

					if (gotIndex > array[1][1].length) array[1][1].push(lRMax);
					else array[1][1][gotIndex - 1] = array[1][1][gotIndex - 1] + lRMax;
				}

				lmin = 0;
				lmax = 0;
				rmin = 0;
				rmax = 0;
			}

			index++;
			rows++;
			if (gotIndex > steps) break;
		}

		return array;
		#else
		return [[[0], [0]], [[0], [0]]];
		#end
	}

	public function destroy():Void
	{
		if (editorBgMusic != null)
		{
			editorBgMusic.stop();
			editorBgMusic.destroy();
		}
	}
}