package com.divinevideo.divine_video_player

import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

/**
 * Where an overlay track's file plays at a moment of the video. A track with
 * its own speed has to land where `pro_video_editor` exports it — its trim in
 * the file, its slot and fades in the video — or the preview plays a
 * different stretch of the song than the posted video.
 */
@UnstableApi
class AudioOverlayEntryTest {

    @Test
    fun `plays the file one to one at normal speed`() {
        val entry = entry(speed = 1.0)

        assertEquals(12_000L, entry.audioPositionAt(7_000L))
        assertEquals(3_000L, entry.videoMsOf(3_000L))
    }

    /** Two seconds into its slot, a track at 2x has played four seconds of the file. */
    @Test
    fun `advances the file faster than the video when sped up`() {
        val entry = entry(speed = 2.0)

        assertEquals(14_000L, entry.audioPositionAt(7_000L))
        assertEquals(3_000L, entry.videoMsOf(6_000L))
    }

    @Test
    fun `advances the file slower than the video when slowed down`() {
        val entry = entry(speed = 0.5)

        assertEquals(11_000L, entry.audioPositionAt(7_000L))
        assertEquals(3_000L, entry.videoMsOf(1_500L))
    }

    @Test
    fun `lets a track within the threshold play on`() {
        val entry = entry(speed = 1.0)

        assertNull(entry.correctionSeekMs(10_000L, 9_800L, THRESHOLD_MS))
    }

    /**
     * Ticks every 200 ms; each seek leaves the track 300 ms behind, as one did
     * on a Galaxy S26. Seeking to the picture left it past the threshold, so
     * it was seeked again every second tick, forever.
     */
    @Test
    fun `seeks ahead by what its last seek cost, then plays on`() {
        val entry = entry(speed = 1.0)
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 9_600L, THRESHOLD_MS))

        // Still stopped at the seek.
        assertNull(entry.correctionSeekMs(10_200L, 10_000L, THRESHOLD_MS))
        // Sounding again, 300 ms behind: that is what the seek cost.
        assertEquals(10_700L, entry.correctionSeekMs(10_400L, 10_100L, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
        assertNull(entry.correctionSeekMs(10_600L, 10_700L, THRESHOLD_MS))
        // Sounding again, on the picture.
        assertNull(entry.correctionSeekMs(10_800L, 10_800L, THRESHOLD_MS))
        assertNull(entry.correctionSeekMs(11_000L, 11_000L, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
    }

    @Test
    fun `seeks less far ahead once a seek costs less`() {
        val entry = learnedLead300()

        // Stopped only 100 ms by this seek, it plays 200 ms ahead.
        assertNull(entry.correctionSeekMs(10_600L, 10_800L, THRESHOLD_MS))

        assertEquals(100L, entry.seekLeadMs)
        // Playing on, still 200 ms ahead: that seek is not learned from again.
        assertNull(entry.correctionSeekMs(10_800L, 11_000L, THRESHOLD_MS))
        assertEquals(100L, entry.seekLeadMs)
    }

    @Test
    fun `starts ahead by the lead without learning from the start`() {
        val entry = learnedLead300()

        assertEquals(20_300L, entry.startTargetFor(20_000L))
        // Still stopped at the start, then sounding late: not a seek's cost.
        assertNull(entry.correctionSeekMs(20_200L, 20_300L, THRESHOLD_MS))
        assertNull(entry.correctionSeekMs(20_400L, 20_350L, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
    }

    @Test
    fun `seeks again when a seek never sounds`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, THRESHOLD_MS)

        assertNull(entry.correctionSeekMs(10_800L, 10_000L, THRESHOLD_MS))
        assertEquals(11_100L, entry.correctionSeekMs(11_100L, 10_000L, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    @Test
    fun `seeks back when the video loops before the track sounds again`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(12_000L, 11_600L, THRESHOLD_MS)

        assertEquals(10_100L, entry.correctionSeekMs(10_100L, 12_000L, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    /** At 2x the drift and a seek's wait are measured in video time, not file time. */
    @Test
    fun `measures drift and a seek's wait in video time when sped up`() {
        val entry = entry(speed = 2.0)

        // 400 ms of file behind is 200 ms of video: within the threshold.
        assertNull(entry.correctionSeekMs(10_000L, 9_600L, THRESHOLD_MS))
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 9_400L, THRESHOLD_MS))
        // Still stopped at the seek after 1.6 s of file, which is 0.8 s of video.
        assertNull(entry.correctionSeekMs(11_600L, 10_000L, THRESHOLD_MS))
    }

    /** At 3x a 0.6 s stall costs 1.8 s of the file, which the lead has to cover. */
    @Test
    fun `learns a lead longer than a second of the file when sped up`() {
        val entry = entry(speed = 3.0)
        entry.correctionSeekMs(10_000L, 9_000L, THRESHOLD_MS)

        entry.correctionSeekMs(12_100L, 10_300L, THRESHOLD_MS)

        assertEquals(1_800L, entry.seekLeadMs)
    }

    /** An entry whose last seek cost 300 ms, now seeked 300 ms ahead to 10.7 s. */
    private fun learnedLead300(): AudioOverlayEntry {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, THRESHOLD_MS)
        entry.correctionSeekMs(10_200L, 10_000L, THRESHOLD_MS)
        entry.correctionSeekMs(10_400L, 10_100L, THRESHOLD_MS)
        assertEquals(300L, entry.seekLeadMs)
        return entry
    }

    /** A track whose slot starts at video 5 s and whose trim starts at file 10 s. */
    private fun entry(speed: Double) = AudioOverlayEntry(
        player = mockk<ExoPlayer>(relaxed = true),
        videoStartMs = 5_000L,
        videoEndMs = 20_000L,
        trackStartMs = 10_000L,
        trackEndMs = null,
        speed = speed,
    )

    private companion object {
        const val THRESHOLD_MS = 250L
    }
}
