package com.divinevideo.divine_video_player

import android.content.Context
import android.media.AudioTimestamp
import android.media.AudioTrack
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioTrackAudioOutput
import androidx.media3.exoplayer.audio.AudioTrackAudioOutputProvider
import androidx.media3.exoplayer.audio.ForwardingAudioOutput
import androidx.media3.exoplayer.audio.ForwardingAudioOutputProvider

/**
 * Tells when an overlay track's player was first heard after its last seek.
 *
 * The player's own position does not: for up to a second after a start it is
 * estimated, and was measured 90–250 ms behind what sounded on an emulator.
 */
internal open class OverlayOutputClock {
    /** The output playing since the last seek. Set on the playback thread. */
    @Volatile
    var heardFrames: (() -> HeardFrames?)? = null

    /**
     * The `System.nanoTime()` at which the first sample was heard, or null
     * while the output has not reported enough to tell.
     */
    open fun firstHeardNanos(): Long? = heardFrames?.invoke()?.firstHeardNanos()

    /** [frames] had been heard at [atNanos]. */
    data class HeardFrames(val frames: Long, val atNanos: Long, val sampleRate: Int) {
        fun firstHeardNanos(): Long? {
            // The first reports describe an output still filling; see
            // [LoopAudioSync.SETTLE_US].
            val heardUs = frames * 1_000_000L / sampleRate
            return if (heardUs < LoopAudioSync.SETTLE_US) null else atNanos - heardUs * 1_000L
        }
    }
}

/** Opens an [OverlayAudioOutput] for every seek, and has [clock] read it. */
@UnstableApi
internal class OverlayAudioOutputProvider(
    delegate: AudioOutputProvider,
    private val clock: OverlayOutputClock,
) : ForwardingAudioOutputProvider(delegate) {

    constructor(context: Context, clock: OverlayOutputClock) :
        this(AudioTrackAudioOutputProvider.Builder(context).build(), clock)

    override fun getAudioOutput(config: AudioOutputProvider.OutputConfig): AudioOutput {
        val output = super.getAudioOutput(config)
        clock.heardFrames = (output as? AudioTrackAudioOutput)?.let { audioTrackOutput ->
            { heardFramesOf(audioTrackOutput.audioTrack) }
        }
        return OverlayAudioOutput(output)
    }

    private fun heardFramesOf(audioTrack: AudioTrack): OverlayOutputClock.HeardFrames? {
        val timestamp = AudioTimestamp()
        // False as well once the track is released.
        if (!audioTrack.getTimestamp(timestamp)) return null
        return OverlayOutputClock.HeardFrames(
            frames = timestamp.framePosition,
            atNanos = timestamp.nanoTime,
            sampleRate = audioTrack.sampleRate,
        )
    }
}

/**
 * Keeps a sound that is shorter than its output's buffer, up to 750 ms, from
 * staying silent when it is made ready ahead of its start.
 *
 * Media3 writes such a sound out whole while the player is still paused, and
 * then stops the output, as it does at the end of every stream. A stop only
 * plays out an output that has started: stopped before that, it counted down
 * to the sound's end in silence. So the stop waits for the start.
 */
@UnstableApi
internal class OverlayAudioOutput(delegate: AudioOutput) : ForwardingAudioOutput(delegate) {
    private var hasStarted = false
    private var stopsOnceStarted = false

    override fun play() {
        super.play()
        hasStarted = true
        if (stopsOnceStarted) {
            stopsOnceStarted = false
            super.stop()
        }
    }

    override fun stop() {
        if (hasStarted) super.stop() else stopsOnceStarted = true
    }

    override fun flush() {
        hasStarted = false
        stopsOnceStarted = false
        super.flush()
    }
}
