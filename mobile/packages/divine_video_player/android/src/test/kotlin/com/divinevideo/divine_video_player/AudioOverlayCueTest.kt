package com.divinevideo.divine_video_player

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/** When an overlay track starts, and with which of its players. */
class AudioOverlayCueTest {

    @Test
    fun `starts at its place on the video, from its trim in the file`() {
        val window = window(videoStartMs = 1_130, trackStartMs = 400)

        assertEquals(
            AudioOverlayCue(videoMs = 1_130, audioMs = 400, inNextLap = false),
            window.nextCue(videoMs = 1_000, lapMs = 6_000),
        )
    }

    @Test
    fun `starts again in the next lap once it has started`() {
        val window = window(videoStartMs = 1_130)

        assertEquals(
            AudioOverlayCue(videoMs = 7_130, audioMs = 0, inNextLap = true),
            window.nextCue(videoMs = 1_130, lapMs = 6_000),
        )
        assertNull(window.nextCue(videoMs = 1_130, lapMs = null))
    }

    @Test
    fun `never starts after the video has looped`() {
        assertNull(window(videoStartMs = 6_500).nextCue(videoMs = 5_000, lapMs = 6_000))
    }

    @Test
    fun `stops at its slot, its trim or the loop, whichever comes first`() {
        val window = window(videoStartMs = 1_000, videoEndMs = 5_000, trackEndMs = 3_000)

        assertEquals(4_000L, window.endMs(lapMs = null))
        assertEquals(2_000L, window.endMs(lapMs = 2_000))
        // At twice its speed the trimmed three seconds last half as long.
        assertEquals(2_500L, window.copy(speed = 2.0).endMs(lapMs = null))
        assertFalse(window.covers(4_000))
        assertTrue(window.covers(3_999))
    }

    @Test
    fun `needs a second player only when it sounds up to its next start`() {
        val song = window(videoStartMs = 0)
        val effect = window(videoStartMs = 1_000, videoEndMs = 2_000)

        assertTrue(song.needsSecondPlayer(song.nextCue(3_000, 6_000)!!, 6_000))
        assertFalse(effect.needsSecondPlayer(effect.nextCue(1_500, 6_000)!!, 6_000))
    }

    @Test
    fun `counts down to a cue in real time`() {
        val clock = AudioOverlayClock(positionMs = 1_000, isPlaying = true, speed = 2.0)

        assertEquals(500L, clock.realMsUntil(2_000))
        assertEquals(1_000L, clock.videoMsIn(500))
    }

    private fun window(
        videoStartMs: Long,
        videoEndMs: Long? = null,
        trackStartMs: Long = 0,
        trackEndMs: Long? = null,
    ) = AudioOverlayWindow(videoStartMs, videoEndMs, trackStartMs, trackEndMs)
}
