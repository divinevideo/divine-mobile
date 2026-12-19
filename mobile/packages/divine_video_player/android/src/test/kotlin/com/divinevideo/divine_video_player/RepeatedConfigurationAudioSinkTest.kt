package com.divinevideo.divine_video_player

import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.Timeline
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.source.MediaSource
import io.mockk.mockk
import io.mockk.verify
import org.junit.Test

/**
 * Guards a series seam against losing the start of the next clip: a decoder
 * that reports its output format twice must not make the sink trim the clip's
 * encoder delay twice.
 */
@UnstableApi
class RepeatedConfigurationAudioSinkTest {

    private val inner = mockk<AudioSink>(relaxed = true)

    private val sink = RepeatedConfigurationAudioSink(inner)

    private val clip = Any()

    private fun format(sampleRate: Int = 44_100): Format =
        Format.Builder()
            .setSampleMimeType(MimeTypes.AUDIO_RAW)
            .setPcmEncoding(C.ENCODING_PCM_16BIT)
            .setChannelCount(2)
            .setSampleRate(sampleRate)
            .setEncoderDelay(1024)
            .build()

    private fun config(
        format: Format = format(),
        period: MediaSource.MediaPeriodId? = MediaSource.MediaPeriodId(clip, 0L),
    ): AudioSink.AudioSinkConfig =
        AudioSink.AudioSinkConfig.Builder(format)
            .setTimeline(Timeline.EMPTY)
            .setMediaPeriodId(period)
            .build()

    @Test
    fun `drops a second identical configuration for the same clip`() {
        sink.configure(config())
        sink.configure(config())

        verify(exactly = 1) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
    }

    @Test
    fun `configures the next clip`() {
        sink.configure(config())
        sink.configure(config(period = MediaSource.MediaPeriodId(Any(), 1L)))

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
    }

    @Test
    fun `configures the same clip again on the next pass of a loop`() {
        sink.configure(config())
        sink.configure(config(period = MediaSource.MediaPeriodId(clip, 1L)))

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
    }

    @Test
    fun `configures a changed format for the same clip`() {
        sink.configure(config())
        sink.configure(config(format = format(sampleRate = 48_000)))

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
    }

    @Test
    fun `configures again after a flush`() {
        sink.configure(config())
        sink.flush()
        sink.configure(config())

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
        verify { inner.flush() }
    }

    @Test
    fun `configures again after a reset`() {
        sink.configure(config())
        sink.reset()
        sink.configure(config())

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
        verify { inner.reset() }
    }

    @Test
    fun `passes every configuration that names no clip`() {
        sink.configure(config(period = null))
        sink.configure(config(period = null))

        verify(exactly = 2) { inner.configure(any<AudioSink.AudioSinkConfig>()) }
    }
}
