package com.divinevideo.divine_video_player

import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink

/**
 * Drops a sink configuration that repeats the last one for the same media
 * period.
 *
 * A newly created AAC decoder can report its output format twice: with its
 * first buffer, and again a buffer later when only its loudness metadata has
 * changed (`c2.android.aac.decoder` on a Galaxy S26 moves
 * `aac-target-ref-level` from 64 to 96, and only on some runs).
 * `MediaCodecAudioRenderer` configures the sink both times, and every
 * `DefaultAudioSink` configuration re-arms its trimming processor, so the
 * stream's encoder delay is cut a second time, from audio that no longer has
 * any. ExoPlayer starts a new decoder for every clip of a series, so the first
 * 1024 samples of a clip (23 ms at 44.1 kHz) went missing at a seam, heard as
 * a pop.
 *
 * Only an identical configuration for the same period is dropped. A new clip,
 * a new pass of a loop (a new window sequence number) and any change to the
 * format still go through, and a flush or reset forgets the last
 * configuration, so a sink that dropped its state is always configured again.
 */
@UnstableApi
internal class RepeatedConfigurationAudioSink(sink: AudioSink) : ForwardingAudioSink(sink) {

    private var lastConfig: AudioSink.AudioSinkConfig? = null

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        if (audioSinkConfig.mediaPeriodId != null && audioSinkConfig == lastConfig) return
        super.configure(audioSinkConfig)
        lastConfig = audioSinkConfig
    }

    override fun flush() {
        lastConfig = null
        super.flush()
    }

    override fun reset() {
        lastConfig = null
        super.reset()
    }
}
