package com.divinevideo.divine_video_player

import android.content.Context
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultLoadControl
import androidx.media3.exoplayer.ExoPlayer

/**
 * Manages audio overlay tracks that play alongside the main video.
 *
 * Each overlay is an independent [ExoPlayer] instance positioned and
 * synced to the main video timeline. Drift correction keeps audio
 * aligned within [DRIFT_THRESHOLD_MS].
 *
 * A track with an [AudioOverlayFade] or an [AudioOverlayVolumeCurve] has its
 * volume stepped every
 * [FADE_TICK_MS] from the overlay's own position while it plays. The 200 ms
 * position sync is far too coarse for a ramp, and ExoPlayer has no volume
 * ramp of its own; at this rate each step is too small to hear as one.
 *
 * Each track plays through its own [TrackEqualizerAudioProcessor], ahead of
 * its volume and fade, as the export applies it.
 *
 * A track's own speed multiplies the player's: its file advances that much
 * faster than the video at unchanged pitch, while its slot on the video and
 * its fades stay video time, as the export plays them.
 */
@UnstableApi
internal class AudioOverlayManager(
    private val context: Context,
    private val handler: Handler = Handler(Looper.getMainLooper()),
) {

    private val overlays = mutableListOf<AudioOverlayEntry>()

    private var fadeTickerScheduled = false

    private val fadeTicker = object : Runnable {
        override fun run() {
            fadeTickerScheduled = false
            var fading = false
            for (entry in overlays) {
                if (!entry.isFading) continue
                applyFadeGain(entry, entry.player.currentPosition)
                fading = true
            }
            if (fading) scheduleFadeTicker()
        }
    }

    /** Replaces all audio overlays with the given track definitions. */
    fun setTracks(
        tracksRaw: List<Map<String, Any?>>,
        currentPlaybackSpeed: Float,
    ) {
        releaseAll()

        for (map in tracksRaw) {
            val uri = map["uri"] as? String ?: continue
            val vol = (map["volume"] as? Number)?.toFloat() ?: 1.0f
            val videoStartMs = (map["videoStartMs"] as? Number)?.toLong() ?: 0L
            val videoEndMs = (map["videoEndMs"] as? Number)?.toLong()
            val trackStartMs = (map["trackStartMs"] as? Number)?.toLong() ?: 0L
            val trackEndMs = (map["trackEndMs"] as? Number)?.toLong()
            val trackSpeed = (map["playbackSpeed"] as? Number)?.toDouble()
                ?.takeIf { it > 0.0 && it.isFinite() } ?: 1.0

            val equalizer = TrackEqualizerAudioProcessor().apply {
                this.equalizer = AudioEqualizer.fromMap(map["equalizer"] as? Map<*, *>)
            }
            val overlay = ExoPlayer.Builder(
                context,
                TrackEqualizerRenderersFactory(context, equalizer),
            ).setLoadControl(
                // Kept behind the playhead, so the seek back to the start of
                // the track when the video loops plays from memory instead of
                // reloading it, which took ~0.45 s on a streamed song.
                DefaultLoadControl.Builder()
                    .setBackBuffer(BACK_BUFFER_MS, true)
                    .build(),
            ).build()
            overlay.setMediaItem(MediaItem.fromUri(uri))
            overlay.prepare()
            overlay.setPlaybackSpeed(currentPlaybackSpeed * trackSpeed.toFloat())

            val entry = AudioOverlayEntry(
                player = overlay,
                videoStartMs = videoStartMs,
                videoEndMs = videoEndMs,
                trackStartMs = trackStartMs,
                trackEndMs = trackEndMs,
                speed = trackSpeed,
                baseVolume = vol,
                fade = AudioOverlayFade.fromMap(map),
                volumeCurve = AudioOverlayVolumeCurve.fromMap(map),
                equalizer = equalizer,
            )
            // media3 generates the session off the main thread, so it can
            // arrive after the first volume was applied.
            overlay.addListener(object : Player.Listener {
                override fun onAudioSessionIdChanged(audioSessionId: Int) {
                    entry.boost.attach(audioSessionId)
                }
            })
            applyFadeGain(entry, trackStartMs)
            overlays.add(entry)
        }
    }

    /** Sets volume for the overlay at [index]. */
    fun setTrackVolume(index: Int, volume: Float) {
        if (index in overlays.indices) {
            val entry = overlays[index]
            entry.baseVolume = volume
            applyFadeGain(entry, entry.player.currentPosition)
        }
    }

    /**
     * Sets the equalizer of the overlay at [index]; null plays it unchanged.
     * Heard from the track's next buffer on, without reloading it.
     */
    fun setTrackEqualizer(index: Int, equalizer: AudioEqualizer?) {
        overlays.getOrNull(index)?.equalizer?.equalizer = equalizer
    }

    /** Updates playback speed on all overlay players, times each track's own. */
    fun setPlaybackSpeed(speed: Float) {
        for (entry in overlays) {
            entry.player.setPlaybackSpeed(speed * entry.speed.toFloat())
        }
    }

    /** Resumes playback of currently active overlays. */
    fun resumeActive() {
        for (entry in overlays) {
            if (entry.isActive) entry.player.play()
        }
        ensureFadeTicker()
    }

    /** Pauses all overlay players without changing active state. */
    fun pauseAll() {
        for (entry in overlays) {
            entry.player.pause()
        }
    }

    /** Pauses all overlay players and marks them inactive. */
    fun pauseAndDeactivateAll() {
        for (entry in overlays) {
            entry.player.pause()
            entry.isActive = false
        }
    }

    /** Stops all overlay players and marks them inactive. */
    fun stopAndDeactivateAll() {
        for (entry in overlays) {
            entry.player.stop()
            entry.isActive = false
        }
    }

    /**
     * Syncs every overlay track to the current global video position.
     *
     * Starts, pauses, or drift-corrects each overlay based on whether
     * the video position falls within that track's active range.
     */
    fun update(globalPositionMs: Long, isPlaying: Boolean) {
        for (entry in overlays) {
            val inRange = globalPositionMs >= entry.videoStartMs &&
                (entry.videoEndMs == null || globalPositionMs < entry.videoEndMs)

            if (inRange && isPlaying) {
                val expectedAudioMs = entry.audioPositionAt(globalPositionMs)

                // Clamp to trackEnd if set.
                if (entry.trackEndMs != null && expectedAudioMs >= entry.trackEndMs) {
                    if (entry.isActive) {
                        entry.player.pause()
                        entry.isActive = false
                    }
                    continue
                }

                if (!entry.isActive) {
                    // Set the level before the first sample plays, so a
                    // start inside a fade in does not blip at full volume.
                    applyFadeGain(entry, expectedAudioMs)
                    entry.player.seekTo(entry.startTargetFor(expectedAudioMs))
                    entry.player.play()
                    entry.isActive = true
                } else {
                    val actualMs = entry.player.currentPosition
                    val targetMs = entry.correctionSeekMs(
                        expectedMs = expectedAudioMs,
                        actualMs = actualMs,
                        loadedToMs = loadedToMs(entry.player),
                        thresholdMs = DRIFT_THRESHOLD_MS,
                    )
                    if (targetMs != null) {
                        val offMs = entry.videoMsOf(expectedAudioMs - actualMs)
                        val leadMs = entry.videoMsOf(entry.seekLeadMs)
                        DivineVideoPlayerLog.debug(
                            "Overlay $offMs ms off the picture; " +
                                "seeking $leadMs ms ahead of it",
                            name = "DivineVideoPlayer.Audio",
                        )
                        applyFadeGain(entry, expectedAudioMs)
                        entry.player.seekTo(targetMs)
                    }
                }
            } else {
                if (entry.isActive) {
                    entry.player.pause()
                    entry.isActive = false
                }
            }
        }
        ensureFadeTicker()
    }

    /** Releases all overlay players and clears the list. */
    fun releaseAll() {
        handler.removeCallbacks(fadeTicker)
        fadeTickerScheduled = false
        for (entry in overlays) {
            entry.boost.release()
            entry.player.stop()
            entry.player.release()
        }
        overlays.clear()
    }

    /**
     * Sets [entry]'s volume to its base level scaled by its fade and its
     * volume curve at [audioPositionMs], a position in the audio file.
     *
     * The fade steps only the player's own volume, the base level up to
     * 100 %; the part above it is a constant [AudioOverlayEntry.boost], so a
     * boosted fade still ramps linearly.
     */
    private fun applyFadeGain(entry: AudioOverlayEntry, audioPositionMs: Long) {
        val elapsedMs = entry.videoMsOf(audioPositionMs - entry.trackStartMs)
        val curveGain = entry.volumeCurve
            ?.volumeAt((entry.videoStartMs + elapsedMs).toDouble())?.toFloat() ?: 1f
        val gain = entry.fade.gainAt(
            elapsedMs = elapsedMs,
            audibleMs = audibleMs(entry),
        ) * curveGain
        val volume = AudioSessionBoost.attenuationOf(entry.baseVolume) * gain
        if (entry.player.volume != volume) entry.player.volume = volume
        entry.boost.attach(entry.player.audioSessionId)
        entry.boost.setGain(AudioSessionBoost.boostOf(entry.baseVolume))
    }

    /**
     * How long [entry] sounds in video time, which is where its fade out ends:
     * the end of its slot on the video timeline, the end of its trimmed audio,
     * or the end of the file, whichever comes first. Null while none of them
     * is known.
     */
    private fun audibleMs(entry: AudioOverlayEntry): Long? {
        val fileDurationMs = entry.player.duration
        return listOfNotNull(
            entry.videoEndMs?.let { it - entry.videoStartMs },
            entry.trackEndMs?.let { entry.videoMsOf(it - entry.trackStartMs) },
            fileDurationMs.takeIf { it != C.TIME_UNSET }
                ?.let { entry.videoMsOf(it - entry.trackStartMs) },
        ).minOrNull()
    }

    /**
     * How far [player]'s file is loaded ahead of its playhead, or
     * [Long.MAX_VALUE] once it is loaded to its end.
     */
    private fun loadedToMs(player: ExoPlayer): Long {
        val bufferedMs = player.bufferedPosition
        val durationMs = player.duration
        return if (durationMs != C.TIME_UNSET && bufferedMs >= durationMs) {
            Long.MAX_VALUE
        } else {
            bufferedMs
        }
    }

    private fun ensureFadeTicker() {
        if (overlays.any { it.isFading }) scheduleFadeTicker()
    }

    private fun scheduleFadeTicker() {
        if (fadeTickerScheduled) return
        fadeTickerScheduled = true
        handler.postDelayed(fadeTicker, FADE_TICK_MS)
    }

    companion object {
        private const val DRIFT_THRESHOLD_MS = 250L

        /** Covers a whole loop of the longest video, even at 4x track speed. */
        private const val BACK_BUFFER_MS = 30_000

        /** How often a fading track's volume is stepped. */
        private const val FADE_TICK_MS = 20L
    }
}

/** Holds one audio overlay player and its scheduling metadata. */
@UnstableApi
internal class AudioOverlayEntry(
    val player: ExoPlayer,
    val videoStartMs: Long,
    val videoEndMs: Long?,
    val trackStartMs: Long,
    val trackEndMs: Long?,
    /** How many milliseconds of the file play per millisecond of video. */
    val speed: Double = 1.0,
    /** The track's volume before its fade is applied, above 1.0 when boosted. */
    var baseVolume: Float = 1.0f,
    val fade: AudioOverlayFade = AudioOverlayFade(fadeInMs = 0, fadeOutMs = 0),
    /** Scales the volume over the video timeline; null keeps it constant. */
    val volumeCurve: AudioOverlayVolumeCurve? = null,
    var isActive: Boolean = false,
    /** Carries [baseVolume] above 100 %; see [AudioSessionBoost]. */
    val boost: AudioSessionBoost = AudioSessionBoost(),
    /** The track's equalizer, in its player's audio sink. */
    val equalizer: TrackEqualizerAudioProcessor? = null,
) {
    /** Whether this track is sounding with a fade or curve that needs stepping. */
    val isFading: Boolean
        get() = isActive && player.playWhenReady && (!fade.isNone || volumeCurve != null)

    /** The position in the file that plays at [videoPositionMs]. */
    fun audioPositionAt(videoPositionMs: Long): Long =
        trackStartMs + Math.round((videoPositionMs - videoStartMs) * speed)

    /** How long [fileMs] of the file takes to play, in video time. */
    fun videoMsOf(fileMs: Long): Long = Math.round(fileMs / speed)

    /**
     * How far past the picture a seek puts this track, in file milliseconds:
     * what its last seek cost it before it sounded again.
     *
     * A seek stops the track until its audio output runs again, which left
     * it about 0.3 s behind on a Galaxy S26, more than the drift
     * [correctionSeekMs] allows. A seek to the picture itself therefore had
     * to be redone every ~0.6 s for as long as it played, heard as a stutter.
     *
     * Only a seek ahead into data already loaded is learned. One that waits
     * for the network, as a freshly added song does, would learn the whole
     * load, and the next seek, into loaded data, would skip that far ahead.
     */
    var seekLeadMs: Long = 0L
        private set

    /**
     * The last seek: the picture's file position then, where it went, and
     * whether what it costs is learned as [seekLeadMs].
     */
    private data class PendingSeek(val fromMs: Long, val toMs: Long, val learnable: Boolean)

    private var pendingSeek: PendingSeek? = null

    /**
     * Where to seek before starting this track so it sounds at [expectedMs].
     *
     * Starting from a pause takes the output longer than a seek while
     * playing, so what it costs is not learned as [seekLeadMs].
     */
    fun startTargetFor(expectedMs: Long): Long {
        pendingSeek = null
        return expectedMs + seekLeadMs
    }

    /**
     * Where to seek this track, at [actualMs] of its file and loaded up to
     * [loadedToMs], so it sounds at [expectedMs], or null to let it play on.
     *
     * It plays on while it is off the picture by at most [thresholdMs] of
     * video, and while it is still stopped at its last seek, for up to
     * [MAX_SEEK_WAIT_MS] of video. Once it has played on from there, what it
     * is still off by is how much more or less that seek cost than
     * [seekLeadMs] allowed for, so the lead moves by that much, if that seek
     * was learnable; see [playsFromMemory].
     */
    fun correctionSeekMs(
        expectedMs: Long,
        actualMs: Long,
        loadedToMs: Long,
        thresholdMs: Long,
    ): Long? {
        pendingSeek?.let { seek ->
            // Learn only while the video has not looped back past the seek.
            if (expectedMs >= seek.fromMs) {
                if (actualMs <= seek.toMs) {
                    val waitedMs = videoMsOf(expectedMs - seek.fromMs)
                    if (waitedMs <= MAX_SEEK_WAIT_MS) return null
                } else if (seek.learnable) {
                    seekLeadMs = (seekLeadMs + expectedMs - actualMs)
                        .coerceIn(0L, Math.round(MAX_SEEK_LEAD_MS * speed))
                }
            }
            pendingSeek = null
        }
        val driftMs = kotlin.math.abs(expectedMs - actualMs) / speed
        if (driftMs <= thresholdMs) return null
        val targetMs = expectedMs + seekLeadMs
        pendingSeek = PendingSeek(
            fromMs = expectedMs,
            toMs = targetMs,
            learnable = playsFromMemory(actualMs, targetMs, loadedToMs),
        )
        return targetMs
    }

    /**
     * Whether a seek from [actualMs] to [targetMs] sounds again without
     * waiting for the network.
     *
     * ExoPlayer plays on at once from a seek inside its buffer that has
     * [DefaultLoadControl.DEFAULT_BUFFER_FOR_PLAYBACK_MS] of playback loaded
     * past it, or the rest of the file. Data behind the playhead may have
     * been dropped by an earlier seek, which [loadedToMs] cannot tell, so a
     * seek back is never counted.
     */
    private fun playsFromMemory(actualMs: Long, targetMs: Long, loadedToMs: Long): Boolean {
        val neededMs = Math.round(DefaultLoadControl.DEFAULT_BUFFER_FOR_PLAYBACK_MS * speed)
        return targetMs >= actualMs && targetMs + neededMs <= loadedToMs
    }

    private companion object {
        /** How long, in video ms, a seek may stay silent before it is redone. */
        const val MAX_SEEK_WAIT_MS = 1_000L

        /**
         * Caps [seekLeadMs] at this much video time, longer than any output
         * takes to start.
         */
        const val MAX_SEEK_LEAD_MS = 1_000L
    }
}
