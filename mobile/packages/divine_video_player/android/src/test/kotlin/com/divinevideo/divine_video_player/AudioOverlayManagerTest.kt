package com.divinevideo.divine_video_player

import android.content.Context
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Handler
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import io.mockk.every
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * What of each overlay track is heard, and when, over a video whose position
 * is synced every 200 ms. The players are simulated: like a real audio output,
 * one sounds, and falls silent, only a while after it was told to.
 */
@UnstableApi
class AudioOverlayManagerTest {

    private var nowMs = 0L
    private val timers = mutableListOf<Pair<Long, Runnable>>()
    private val players = mutableListOf<SimulatedPlayer>()
    private var outputDelayMs = 60L
    private var lapMs = 6_000L
    private var loopsGaplessly = true

    private val handler = mockk<Handler>(relaxed = true) {
        every { postDelayed(any(), any()) } answers {
            timers.add(nowMs + secondArg<Long>() to firstArg())
            true
        }
        every { removeCallbacks(any<Runnable>()) } answers {
            timers.removeAll { it.second === firstArg<Runnable>() }
        }
    }

    private val deviceCallbacks = mutableListOf<AudioDeviceCallback>()
    private var deviceType = AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
    private val audioManager = mockk<AudioManager>(relaxed = true) {
        every { getDevices(AudioManager.GET_DEVICES_OUTPUTS) } answers {
            arrayOf(mockk { every { type } returns deviceType })
        }
        every { registerAudioDeviceCallback(any(), any()) } answers {
            deviceCallbacks.add(firstArg())
            // The devices there already are.
            firstArg<AudioDeviceCallback>().onAudioDevicesAdded(emptyArray())
        }
        every { unregisterAudioDeviceCallback(any()) } answers {
            deviceCallbacks.remove(firstArg())
        }
    }

    private val manager = AudioOverlayManager(
        context = mockk(relaxed = true) {
            every { getSystemService(Context.AUDIO_SERVICE) } returns audioManager
        },
        handler = handler,
        nowNanos = { nowMs * NANOS_PER_MS },
        playerFactory = { equalizer, clock ->
            SimulatedPlayer(equalizer, clock).also(players::add).player
        },
    )

    @Test
    fun `starts a sound on its place, from its first sample`() {
        setTrack(videoStartMs = 1_130, trackStartMs = 400)

        play(untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 1_130, fromMs = 400)), heard())
    }

    @Test
    fun `learns how long the output takes to sound`() {
        outputDelayMs = 150
        setTrack(videoStartMs = 1_130, videoEndMs = 2_000)

        play(untilMs = 14_500)

        // Late by what the output took longer than assumed, then on time.
        assertEquals(listOf(1_220L, 7_130L, 13_130L), heard().map { it.atMs })
        assertTrue(heard().all { it.fromMs == 0L })
    }

    @Test
    fun `starts a song that runs through the loop on time in every lap`() {
        setTrack(videoStartMs = 0)
        // Ready from the pause the editor starts from.
        rest(atMs = 0)

        play(untilMs = 13_000)

        assertEquals(2, players.size)
        assertEquals(listOf(6_000L, 12_000L), heard().drop(1).map { it.atMs })
        assertTrue(heard().all { it.fromMs == 0L })
        // The lap that ended does not sound on over the new one.
        assertEquals(6_000L, players[0].stoppedAtMs.first())
    }

    @Test
    fun `stops a sound shorter than a sync where it ends`() {
        setTrack(videoStartMs = 1_050, trackEndMs = 100)

        play(untilMs = 3_000)

        assertEquals(1_050L, heard().single().atMs)
        assertEquals(1_150L, players[0].stoppedAtMs.last())
    }

    /** Its player reports the file's end from then on, which looks like drift. */
    @Test
    fun `lets a sound end with its file and starts it again in the next lap`() {
        setTrack(videoStartMs = 1_130)
        players[0].fileMs = 300

        play(untilMs = 8_000)

        assertEquals(1, players.size)
        assertEquals(
            listOf(Heard(atMs = 1_130, fromMs = 0), Heard(atMs = 7_130, fromMs = 0)),
            heard(),
        )
        assertTrue(players[0].stoppedAtMs.first() >= 1_430)
    }

    /** A player was measured reporting 250 ms behind what was heard of it. */
    @Test
    fun `leaves a sound alone that is heard on the picture`() {
        setTrack(videoStartMs = 1_130)
        players[0].reportsBehindMs = 300

        play(untilMs = 4_000)

        assertEquals(0, players[0].seeks)
    }

    @Test
    fun `does not start a sound the video was paused ahead of`() {
        setTrack(videoStartMs = 1_130)

        play(untilMs = 1_010)
        manager.pauseAll()
        rest(atMs = 1_010)
        elapse(1_000)

        assertEquals(emptyList<Heard>(), heard())
    }

    @Test
    fun `plays on from a pause inside a sound without a seek`() {
        setTrack(videoStartMs = 1_000)
        rest(atMs = 1_900)
        val seeksBefore = players[0].seeks

        play(fromMs = 1_900, untilMs = 2_500)

        assertEquals(900L, heard().single().fromMs)
        assertEquals(seeksBefore, players[0].seeks)
    }

    @Test
    fun `starts the next lap from its second player when the lap is restarted by a seek`() {
        loopsGaplessly = false
        setTrack(videoStartMs = 0)
        play(untilMs = 5_990)
        // The restart takes the player a while, which its position does not show.
        update(positionMs = 0, isPlaying = false)
        elapse(350)
        update(positionMs = 0, isPlaying = true)
        elapse(200)

        assertEquals(Heard(atMs = nowMs - 200 + outputDelayMs, fromMs = 0), heard().last())
    }

    @Test
    fun `seeks onto the picture when a sound was still loading at its cue`() {
        setTrack(videoStartMs = 1_130)
        players[0].state = Player.STATE_BUFFERING

        play(untilMs = 1_190)
        players[0].state = Player.STATE_READY
        play(fromMs = 1_200, untilMs = 1_400)

        assertEquals(listOf(Heard(atMs = nowMs - 200 + outputDelayMs, fromMs = 70)), heard())
    }

    /** Android drops what a paused output holds when the sound moves elsewhere. */
    @Test
    fun `plays a sound from its first sample after headphones connected`() {
        setTrack(videoStartMs = 1_130)
        rest(atMs = 0)
        players[0].dropFilled()
        deviceCallbacks.single().onAudioDevicesAdded(emptyArray())

        play(untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 1_130, fromMs = 0)), heard())
    }

    @Test
    fun `starts the next lap with an equalizer set in this one`() {
        setTrack(videoStartMs = 0)
        rest(atMs = 0)
        play(untilMs = 3_000)

        manager.setTrackEqualizer(0, bassBoost)
        play(fromMs = 3_000, untilMs = 7_000)

        assertEquals(6_000L, heard().last().atMs)
        assertEquals(bassBoost, players[1].heardWith.last())
    }

    @Test
    fun `plays on from a pause with an equalizer set in it`() {
        setTrack(videoStartMs = 1_000)
        rest(atMs = 1_900)

        manager.setTrackEqualizer(0, bassBoost)
        elapse(200)
        timeZero()
        play(fromMs = 1_900, untilMs = 2_500)

        assertEquals(900L, heard().single().fromMs)
        assertEquals(bassBoost, players[0].heardWith.single())
    }

    @Test
    fun `plays a song under the whole video on the picture over Bluetooth`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        outputDelayMs = 260
        setTrack(videoStartMs = 0)
        rest(atMs = 0)
        val seeksBefore = players[0].seeks

        play(untilMs = 13_000)

        assertEquals(
            listOf(
                Heard(atMs = 260, fromMs = 250),
                // By what this output takes longer than assumed, until learned.
                Heard(atMs = 6_010, fromMs = 0),
                Heard(atMs = 12_000, fromMs = 0),
            ),
            heard(),
        )
        // Only the one that makes it ready for the lap after the next.
        assertEquals(seeksBefore + 1, players[0].seeks)
    }

    @Test
    fun `starts a sound on time in the first lap over Bluetooth`() {
        outputDelayMs = 250
        setTrack(videoStartMs = 1_130)
        rest(atMs = 0)
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        deviceCallbacks.single().onAudioDevicesAdded(emptyArray())

        play(untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 1_130, fromMs = 0)), heard())
    }

    /** The editor rests on a sound's start once it was moved there. */
    @Test
    fun `plays an effect in full from its start over Bluetooth, late but uncorrected`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        outputDelayMs = 330
        inFlightMs = 250
        setTrack(videoStartMs = 1_000, videoEndMs = 2_500)
        rest(atMs = 1_000)

        play(fromMs = 1_000, untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 330, fromMs = 0)), heard())
        // To its last sample too.
        assertEquals(330 + 1_500L, players[0].stoppedAtMs.last())
    }

    /** A start wakes the output, which a stop does not wait for. */
    @Test
    fun `plays a late effect to the end of its file over Bluetooth`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        outputDelayMs = 440
        inFlightMs = 215
        setTrack(videoStartMs = 1_000)
        players[0].fileMs = 1_100
        rest(atMs = 1_000)

        play(fromMs = 1_000, untilMs = 4_000)

        assertEquals(listOf(Heard(atMs = 440, fromMs = 0)), heard())
        assertTrue(players[0].stoppedAtMs.last() >= 440 + 1_100)
    }

    @Test
    fun `plays a song from its start once Bluetooth is gone from the paused video`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        setTrack(videoStartMs = 1_000)
        rest(atMs = 1_000)
        deviceType = AudioDeviceInfo.TYPE_BUILTIN_SPEAKER
        deviceCallbacks.single().onAudioDevicesRemoved(emptyArray())
        elapse(600)
        timeZero()

        play(fromMs = 1_000, untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 60, fromMs = 0)), heard())
    }

    /** Seen on a Galaxy S26: the sounds were then heard 0.19 s early. */
    @Test
    fun `starts a sound on time when Android names the old device at first`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        setTrack(videoStartMs = 1_130)
        rest(atMs = 0)
        deviceCallbacks.single().onAudioDevicesRemoved(emptyArray())
        deviceType = AudioDeviceInfo.TYPE_BUILTIN_SPEAKER

        play(untilMs = 3_000)

        assertEquals(listOf(Heard(atMs = 1_130, fromMs = 0)), heard())
    }

    /**
     * The first start wakes the headphones, and a player seeked while playing
     * reports a position behind what is heard of it.
     */
    @Test
    fun `corrects a sound once that headphones waking up played late`() {
        deviceType = AudioDeviceInfo.TYPE_BLUETOOTH_A2DP
        outputDelayMs = 700
        setTrack(videoStartMs = 0)
        players[0].reportsBehindMs = 300
        rest(atMs = 0)

        play(untilMs = 900)
        outputDelayMs = 260
        play(fromMs = 900, untilMs = 5_000)

        val (late, corrected) = heard()
        assertEquals(2, heard().size)
        assertEquals(Heard(atMs = 700, fromMs = 250), late)
        assertEquals(10L, corrected.atMs - corrected.fromMs)
    }

    @Test
    fun `stops watching the devices once its tracks are gone`() {
        setTrack(videoStartMs = 1_130)
        setTrack(videoStartMs = 2_000)
        assertEquals(1, deviceCallbacks.size)

        manager.releaseAll()

        assertEquals(0, deviceCallbacks.size)
    }

    private val bassBoost = AudioEqualizer(
        listOf(AudioEqualizerBand(AudioEqualizerBandType.LOW_SHELF, frequencyHz = 100.0, gainDb = 6.0)),
    )

    private data class Heard(val atMs: Long, val fromMs: Long)

    /** What still sounds of a stopped output, if not as much as a start takes. */
    private var inFlightMs: Long? = null

    private fun heard(): List<Heard> = players.flatMap { it.heard }.sortedBy { it.atMs }

    private fun setTrack(
        videoStartMs: Long,
        videoEndMs: Long? = null,
        trackStartMs: Long = 0,
        trackEndMs: Long? = null,
    ) = manager.setTracks(
        listOf(
            mapOf(
                "uri" to "/sound.m4a",
                "videoStartMs" to videoStartMs,
                "videoEndMs" to videoEndMs,
                "trackStartMs" to trackStartMs,
                "trackEndMs" to trackEndMs,
            ),
        ),
        currentPlaybackSpeed = 1f,
    )

    /** Plays the video, its clock at [fromMs] now, with a sync every 200 ms. */
    private fun play(fromMs: Long = 0, untilMs: Long) {
        val startedAtMs = nowMs - fromMs
        while (nowMs - startedAtMs < untilMs) {
            update(positionMs = (nowMs - startedAtMs) % lapMs, isPlaying = true)
            elapse(minOf(200, untilMs - (nowMs - startedAtMs)))
        }
    }

    /** Rests the paused video at [atMs], in no time. */
    private fun rest(atMs: Long) {
        update(positionMs = atMs, isPlaying = false)
        elapse(200)
        timeZero()
    }

    private fun timeZero() {
        check(timers.isEmpty()) { "Nothing is timed over a resting video" }
        nowMs = 0
    }

    private fun update(positionMs: Long, isPlaying: Boolean) = manager.update(
        AudioOverlayClock(
            positionMs = positionMs,
            isPlaying = isPlaying,
            lapMs = lapMs,
            loopsGaplessly = loopsGaplessly,
        ),
    )

    private fun elapse(ms: Long) {
        val untilMs = nowMs + ms
        while (true) {
            val next = timers.filter { it.first <= untilMs }.minByOrNull { it.first } ?: break
            timers.remove(next)
            nowMs = maxOf(nowMs, next.first)
            next.second.run()
        }
        nowMs = untilMs
    }

    private inner class SimulatedPlayer(
        private val equalizer: TrackEqualizerAudioProcessor,
        private val clock: OverlayOutputClock,
    ) {
        var state = Player.STATE_READY
        var fileMs = 60_000L

        /** How far the position it reports is behind what is heard. */
        var reportsBehindMs = 0L
        var seeks = 0
        val stoppedAtMs = mutableListOf<Long>()

        private val starts = mutableListOf<Heard>()
        private var restingAtMs = 0L
        private var isFilled = true
        private var filledWith = equalizer.equalizer

        /** The equalizer each start is heard with at first. */
        val heardWith = mutableListOf<AudioEqualizer?>()
        private var soundsFromMs: Long? = null

        /** The starts that lasted until they sounded. */
        val heard: List<Heard> get() = starts.filter { it.atMs <= nowMs }

        val player: ExoPlayer = mockk(relaxed = true) {
            every { playbackState } answers { state }
            every { duration } answers { fileMs }
            every { bufferedPosition } answers { fileMs }
            every { currentPosition } answers { positionMs() - reportsBehindMs }
            every { setMediaItem(any(), any<Long>()) } answers { restingAtMs = secondArg() }
            every { seekTo(any<Long>()) } answers {
                seeks++
                // ExoPlayer ignores a seek to where it stands.
                if (firstArg<Long>() != restingAtMs) {
                    isFilled = true
                    filledWith = equalizer.equalizer
                }
                restingAtMs = firstArg()
                if (soundsFromMs != null) sound()
            }
            every { play() } answers { if (soundsFromMs == null) sound() }
            every { pause() } answers {
                val sinceMs = soundsFromMs
                if (sinceMs != null) {
                    restingAtMs = positionMs()
                    if (sinceMs > nowMs) starts.removeAt(starts.lastIndex)
                    soundsFromMs = null
                    stoppedAtMs.add(nowMs + (inFlightMs ?: outputDelayMs))
                }
            }
        }

        fun positionMs(): Long =
            restingAtMs + (soundsFromMs?.let { (nowMs - it).coerceAtLeast(0) } ?: 0)

        fun dropFilled() {
            isFilled = false
        }

        private fun sound() {
            soundsFromMs = nowMs + outputDelayMs
            val fromMs = if (isFilled) restingAtMs else restingAtMs + FILLED_MS
            starts.add(Heard(atMs = nowMs + outputDelayMs, fromMs = fromMs))
            heardWith.add(filledWith)
            clock.heardFrames = {
                soundsFromMs?.takeIf { it <= nowMs }?.let {
                    OverlayOutputClock.HeardFrames(
                        frames = nowMs - it,
                        atNanos = nowMs * NANOS_PER_MS,
                        sampleRate = 1_000,
                    )
                }
            }
        }
    }

    private companion object {
        const val NANOS_PER_MS = 1_000_000L

        /** What a paused output holds. */
        const val FILLED_MS = 250L
    }
}
