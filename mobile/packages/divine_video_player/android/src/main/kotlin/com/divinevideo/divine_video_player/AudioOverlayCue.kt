package com.divinevideo.divine_video_player

/** The video's clock at one moment, as the audio overlays follow it. */
internal data class AudioOverlayClock(
    /** Where the video is on its timeline. */
    val positionMs: Long,
    val isPlaying: Boolean,
    /** How fast the video plays. */
    val speed: Double = 1.0,
    /** How long the video plays before it loops, null when it does not. */
    val lapMs: Long? = null,
    /**
     * Whether the next lap follows at once. A lap restarted by a seek comes
     * later than the clock says, so nothing can be timed to it ahead.
     */
    val loopsGaplessly: Boolean = true,
) {
    /** How long until the video reaches [videoMs], in real time. */
    fun realMsUntil(videoMs: Long): Long =
        Math.round((videoMs - positionMs) / speed.coerceAtLeast(MIN_SPEED))

    /** How far the video plays in [realMs]. */
    fun videoMsIn(realMs: Long): Long = Math.round(realMs * speed)

    private companion object {
        const val MIN_SPEED = 0.01
    }
}

/** The next moment a sound has to start. */
internal data class AudioOverlayCue(
    /** When, on the video. A cue in the next lap counts on past this one's end. */
    val videoMs: Long,
    /** Where in its file the sound starts then. */
    val audioMs: Long,
    /** Whether it is the next lap's. */
    val inNextLap: Boolean,
)

/**
 * Where a sound sits on the video, and which part of its file it plays.
 *
 * A sound is started from its cue, ahead of time, because everything later
 * loses its beginning: the position sync runs every 200 ms, so a sound it
 * starts is up to that late, and starting it there skips what should have
 * played meanwhile. A drum hit was gone altogether, and the export, which
 * cuts sounds in to the sample, sounded different.
 */
internal data class AudioOverlayWindow(
    val videoStartMs: Long,
    val videoEndMs: Long?,
    val trackStartMs: Long,
    val trackEndMs: Long?,
    /** How many milliseconds of the file play per millisecond of video. */
    val speed: Double = 1.0,
) {
    /** The position in the file that plays at [videoMs]. */
    fun audioMsAt(videoMs: Long): Long =
        trackStartMs + Math.round((videoMs - videoStartMs) * speed)

    /** Whether the sound plays at [videoMs]. */
    fun covers(videoMs: Long): Boolean =
        videoMs >= videoStartMs && endMs(lapMs = null)?.let { videoMs < it } != false

    /**
     * Where on the video the sound stops: at its slot's end, its trim's end or
     * where the video loops, whichever comes first.
     */
    fun endMs(lapMs: Long?): Long? = listOfNotNull(
        videoEndMs,
        trackEndMs?.let { videoStartMs + Math.round((it - trackStartMs) / speed) },
        lapMs,
    ).minOrNull()

    /**
     * The next time the sound starts after [videoMs], in this lap or the next
     * one, or null when it does not start again.
     */
    fun nextCue(videoMs: Long, lapMs: Long?): AudioOverlayCue? {
        if (lapMs != null && videoStartMs >= lapMs) return null
        if (videoStartMs > videoMs) {
            return AudioOverlayCue(videoStartMs, trackStartMs, inNextLap = false)
        }
        if (lapMs == null) return null
        return AudioOverlayCue(lapMs + videoStartMs, trackStartMs, inNextLap = true)
    }

    /**
     * Whether the sound still plays too shortly before [cue] for the player
     * playing it to be made ready for that cue, as a song does that runs
     * through the point where the video loops.
     */
    fun needsSecondPlayer(cue: AudioOverlayCue, lapMs: Long?): Boolean =
        endMs(lapMs)?.let { cue.videoMs - it < READY_MS } == true

    private companion object {
        /** How long before its cue a player has to be free to be made ready. */
        const val READY_MS = 800L
    }
}
