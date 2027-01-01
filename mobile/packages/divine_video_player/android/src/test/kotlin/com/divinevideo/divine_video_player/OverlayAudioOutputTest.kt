package com.divinevideo.divine_video_player

import android.media.AudioTimestamp
import android.media.AudioTrack
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioOutput
import androidx.media3.exoplayer.audio.AudioOutputProvider
import androidx.media3.exoplayer.audio.AudioTrackAudioOutput
import io.mockk.every
import io.mockk.mockk
import io.mockk.verify
import io.mockk.verifyOrder
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

@UnstableApi
class OverlayAudioOutputTest {

    private val delegate = mockk<AudioOutput>(relaxed = true)
    private val output = OverlayAudioOutput(delegate)

    /** A stop before the start left a sound under 750 ms silent. */
    @Test
    fun `stops a sound written out before its start only once it has started`() {
        output.stop()
        verify(exactly = 0) { delegate.stop() }

        output.play()
        verifyOrder {
            delegate.play()
            delegate.stop()
        }
    }

    @Test
    fun `stops a sounding output at once`() {
        output.play()
        output.stop()

        verify(exactly = 1) { delegate.stop() }
    }

    @Test
    fun `forgets a stop its output was flushed after`() {
        output.stop()
        output.flush()
        output.play()

        verify(exactly = 0) { delegate.stop() }
    }

    @Test
    fun `tells when the first sample was heard`() {
        val audioTrack = mockk<AudioTrack>(relaxed = true) {
            every { sampleRate } returns 48_000
            every { getTimestamp(any()) } answers {
                firstArg<AudioTimestamp>().framePosition = 4_800
                firstArg<AudioTimestamp>().nanoTime = 900_000_000
                true
            }
        }
        val clock = OverlayOutputClock()
        openOutput(audioTrack, clock)

        assertEquals(800_000_000L, clock.firstHeardNanos())

        // Not yet heard for long enough, or released by a seek.
        every { audioTrack.getTimestamp(any()) } answers {
            firstArg<AudioTimestamp>().framePosition = 480
            true
        }
        assertNull(clock.firstHeardNanos())
        every { audioTrack.getTimestamp(any()) } returns false
        assertNull(clock.firstHeardNanos())
    }

    private fun openOutput(audioTrack: AudioTrack, clock: OverlayOutputClock) {
        val opened = mockk<AudioTrackAudioOutput>(relaxed = true)
        every { opened.audioTrack } returns audioTrack
        val provider = mockk<AudioOutputProvider>(relaxed = true)
        every { provider.getAudioOutput(any()) } returns opened
        OverlayAudioOutputProvider(provider, clock).getAudioOutput(mockk(relaxed = true))
    }
}
