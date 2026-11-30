package com.divinevideo.divine_video_player

import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultLoadControl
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

        assertNull(entry.correctionSeekMs(10_000L, 9_800L, LOADED, THRESHOLD_MS))
    }

    /**
     * Ticks every 200 ms; each seek leaves the track 300 ms behind, as one did
     * on a Galaxy S26. Seeking to the picture left it past the threshold, so
     * it was seeked again every second tick, forever.
     */
    @Test
    fun `seeks ahead by what its last seek cost, then plays on`() {
        val entry = entry(speed = 1.0)
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS))

        // Still stopped at the seek.
        assertNull(entry.correctionSeekMs(10_200L, 10_000L, LOADED, THRESHOLD_MS))
        // Sounding again, 300 ms behind: that is what the seek cost.
        assertEquals(10_700L, entry.correctionSeekMs(10_400L, 10_100L, LOADED, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
        assertNull(entry.correctionSeekMs(10_600L, 10_700L, LOADED, THRESHOLD_MS))
        // Sounding again, on the picture.
        assertNull(entry.correctionSeekMs(10_800L, 10_800L, LOADED, THRESHOLD_MS))
        assertNull(entry.correctionSeekMs(11_000L, 11_000L, LOADED, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
    }

    @Test
    fun `seeks less far ahead once a seek costs less`() {
        val entry = learnedLead300()

        // Stopped only 100 ms by this seek, it plays 200 ms ahead.
        assertNull(entry.correctionSeekMs(10_600L, 10_800L, LOADED, THRESHOLD_MS))

        assertEquals(100L, entry.seekLeadMs)
        // Playing on, still 200 ms ahead: that seek is not learned from again.
        assertNull(entry.correctionSeekMs(10_800L, 11_000L, LOADED, THRESHOLD_MS))
        assertEquals(100L, entry.seekLeadMs)
    }

    @Test
    fun `starts ahead by the lead without learning from the start`() {
        val entry = learnedLead300()

        assertEquals(20_300L, entry.startTargetFor(20_000L))
        // Still stopped at the start, then sounding late: not a seek's cost.
        assertNull(entry.correctionSeekMs(20_200L, 20_300L, LOADED, THRESHOLD_MS))
        assertNull(entry.correctionSeekMs(20_400L, 20_350L, LOADED, THRESHOLD_MS))
        assertEquals(300L, entry.seekLeadMs)
    }

    @Test
    fun `seeks again when a seek never sounds`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS)

        assertNull(entry.correctionSeekMs(10_800L, 10_000L, LOADED, THRESHOLD_MS))
        assertEquals(11_100L, entry.correctionSeekMs(11_100L, 10_000L, LOADED, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    @Test
    fun `seeks back when the video loops before the track sounds again`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(12_000L, 11_600L, LOADED, THRESHOLD_MS)

        assertEquals(10_100L, entry.correctionSeekMs(10_100L, 12_000L, LOADED, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    /** At 2x the drift and a seek's wait are measured in video time, not file time. */
    @Test
    fun `measures drift and a seek's wait in video time when sped up`() {
        val entry = entry(speed = 2.0)

        // 400 ms of file behind is 200 ms of video: within the threshold.
        assertNull(entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS))
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 9_400L, LOADED, THRESHOLD_MS))
        // Still stopped at the seek after 1.6 s of file, which is 0.8 s of video.
        assertNull(entry.correctionSeekMs(11_600L, 10_000L, LOADED, THRESHOLD_MS))
    }

    /** At 3x a 0.6 s stall costs 1.8 s of the file, which the lead has to cover. */
    @Test
    fun `learns a lead longer than a second of the file when sped up`() {
        val entry = entry(speed = 3.0)
        entry.correctionSeekMs(10_000L, 9_000L, LOADED, THRESHOLD_MS)

        entry.correctionSeekMs(12_100L, 10_300L, LOADED, THRESHOLD_MS)

        assertEquals(1_800L, entry.seekLeadMs)
    }

    /**
     * A freshly added song is still loading, so its seek waits 0.8 s for the
     * network. Learning that wait sent the next seek, into loaded data, that
     * far past the picture: the song skipped ahead.
     */
    @Test
    fun `does not learn what a seek waited for loading`() {
        val entry = entry(speed = 1.0)
        // Loaded only half a second past where it seeks to.
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 9_600L, 10_500L, THRESHOLD_MS))

        assertNull(entry.correctionSeekMs(10_800L, 10_000L, 10_500L, THRESHOLD_MS))
        // Loaded and sounding again, 900 ms behind.
        assertEquals(11_000L, entry.correctionSeekMs(11_000L, 10_100L, LOADED, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    /** ExoPlayer plays a seek on at once with this much loaded past it. */
    @Test
    fun `learns from a seek with a playback buffer loaded past it`() {
        val entry = entry(speed = 1.0)
        val loadedToMs = 10_000L + DefaultLoadControl.DEFAULT_BUFFER_FOR_PLAYBACK_MS
        entry.correctionSeekMs(10_000L, 9_600L, loadedToMs, THRESHOLD_MS)

        entry.correctionSeekMs(10_400L, 10_100L, loadedToMs, THRESHOLD_MS)

        assertEquals(300L, entry.seekLeadMs)
    }

    /** The buffer ExoPlayer waits for is playback time: at 2x, twice the file. */
    @Test
    fun `needs a playback buffer of the sped-up file before it learns`() {
        val entry = entry(speed = 2.0)
        val loadedToMs = 10_000L + DefaultLoadControl.DEFAULT_BUFFER_FOR_PLAYBACK_MS
        entry.correctionSeekMs(10_000L, 9_400L, loadedToMs, THRESHOLD_MS)

        entry.correctionSeekMs(10_800L, 10_200L, LOADED, THRESHOLD_MS)

        assertEquals(0L, entry.seekLeadMs)
    }

    /** The video looped; the start of the song may have to load again. */
    @Test
    fun `does not learn from a seek back`() {
        val entry = entry(speed = 1.0)
        assertEquals(10_000L, entry.correctionSeekMs(10_000L, 15_900L, LOADED, THRESHOLD_MS))

        // Sounding again, 600 ms behind.
        assertEquals(10_800L, entry.correctionSeekMs(10_800L, 10_200L, LOADED, THRESHOLD_MS))
        assertEquals(0L, entry.seekLeadMs)
    }

    @Test
    fun `learns a lead of at most a second of video`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS)

        entry.correctionSeekMs(11_500L, 10_100L, LOADED, THRESHOLD_MS)

        assertEquals(1_000L, entry.seekLeadMs)
    }

    @Test
    fun `learns no lead below zero`() {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS)

        // Sounding again 200 ms ahead, as when the picture stalls.
        entry.correctionSeekMs(10_200L, 10_400L, LOADED, THRESHOLD_MS)

        assertEquals(0L, entry.seekLeadMs)
    }

    /** An entry whose last seek cost 300 ms, now seeked 300 ms ahead to 10.7 s. */
    private fun learnedLead300(): AudioOverlayEntry {
        val entry = entry(speed = 1.0)
        entry.correctionSeekMs(10_000L, 9_600L, LOADED, THRESHOLD_MS)
        entry.correctionSeekMs(10_200L, 10_000L, LOADED, THRESHOLD_MS)
        entry.correctionSeekMs(10_400L, 10_100L, LOADED, THRESHOLD_MS)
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

        /** A file loaded to its end. */
        const val LOADED = Long.MAX_VALUE
    }
}
