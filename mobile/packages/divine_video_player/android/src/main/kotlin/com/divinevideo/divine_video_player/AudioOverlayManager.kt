package com.divinevideo.divine_video_player

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioDeviceCallback
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.DefaultLoadControl
import androidx.media3.exoplayer.ExoPlayer
import kotlin.math.abs

/**
 * Manages audio overlay tracks that play alongside the main video.
 *
 * Each overlay is an independent [ExoPlayer] instance positioned and
 * synced to the main video timeline.
 *
 * A track is started from its [AudioOverlayCue]: its player is seeked to where
 * the sound starts ahead of time, and started shortly before the video gets
 * there, by as long as its audio output takes to sound; see [startLeadMs]. So
 * the beginning plays in full and on time. A track that sounds up to where the
 * video loops has a second player ready for the next lap.
 *
 * Drift correction keeps audio aligned within [DRIFT_THRESHOLD_MS]. A track
 * that becomes audible without having been made ready, as one added while the
 * video plays, is started by a seek onto the picture.
 *
 * When the sound moves to another device, the players standing ready are
 * filled again; see [refillReady].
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
    private val nowNanos: () -> Long = System::nanoTime,
    private val playerFactory: (
        TrackEqualizerAudioProcessor,
        OverlayOutputClock,
    ) -> ExoPlayer = { equalizer, clock -> buildOverlayPlayer(context, equalizer, clock) },
) {

    private val tracks = mutableListOf<AudioOverlayTrack>()

    /** Every player of every track. */
    private val overlays: List<AudioOverlayEntry> get() = tracks.flatMap { it.entries }

    /**
     * How long a player standing ready takes to sound once it is started,
     * learned from the last start on a cue. Kept across tracks set again, as
     * the editor sets them anew on every confirmed change, until the sound
     * moves to or from a wireless output.
     */
    var startLeadMs: Long = DEFAULT_START_LEAD_MS
        private set

    /** Whether [startLeadMs] is a wireless output's. */
    private var hasWirelessLead = false

    /**
     * How far into a sound to start it where the picture already is, so it is
     * heard on the picture.
     *
     * Nothing up to [MAX_UNNOTICED_LEAD_MS], as through a speaker or a cable:
     * nobody hears it come that late, and it would lose its beginning. Over
     * Bluetooth a song under the whole video was heard 0.3 s behind, taken for
     * drift, and stuttered from one correction to the next. An effect plays in
     * full there; see [playsInFullFrom].
     */
    private val skippedLeadMs: Long
        get() = if (startLeadMs > MAX_UNNOTICED_LEAD_MS) startLeadMs else 0L

    private var restRunnable: Runnable? = null

    /** Where the paused video rests, once the tracks stand ready for it. */
    private var restingClock: AudioOverlayClock? = null

    private var refillRunnable: Runnable? = null

    private val audioManager =
        context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager

    private var deviceCallback: AudioDeviceCallback? = null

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
        expectStartLead()

        for (map in tracksRaw) {
            val uri = map["uri"] as? String ?: continue
            val vol = (map["volume"] as? Number)?.toFloat() ?: 1.0f
            val videoStartMs = (map["videoStartMs"] as? Number)?.toLong() ?: 0L
            val videoEndMs = (map["videoEndMs"] as? Number)?.toLong()
            val trackStartMs = (map["trackStartMs"] as? Number)?.toLong() ?: 0L
            val trackEndMs = (map["trackEndMs"] as? Number)?.toLong()
            val trackSpeed = (map["playbackSpeed"] as? Number)?.toDouble()
                ?.takeIf { it > 0.0 && it.isFinite() } ?: 1.0

            tracks.add(
                AudioOverlayTrack(
                    addPlayer(
                        currentPlaybackSpeed,
                        AudioOverlayWindow(
                            videoStartMs = videoStartMs,
                            videoEndMs = videoEndMs,
                            trackStartMs = trackStartMs,
                            trackEndMs = trackEndMs,
                            speed = trackSpeed,
                        ),
                        AudioOverlaySound(
                            uri = uri,
                            fade = AudioOverlayFade.fromMap(map),
                            volumeCurve = AudioOverlayVolumeCurve.fromMap(map),
                        ),
                        volume = vol,
                        equalizer = AudioEqualizer.fromMap(map["equalizer"] as? Map<*, *>),
                    ),
                ),
            )
        }
        if (tracks.isNotEmpty()) watchDevices()
    }

    private fun watchDevices() {
        val callback = object : AudioDeviceCallback() {
            // Registering reports every device there is as added.
            private var knowsDevices = false

            override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>?) {
                if (knowsDevices) followSound()
                knowsDevices = true
            }

            override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>?) =
                followSound()
        }
        deviceCallback = callback
        audioManager?.registerAudioDeviceCallback(callback, handler)
    }

    /**
     * Assumes the [startLeadMs] of the output the sound goes to now, unless
     * the one there is was learned on such an output.
     */
    private fun expectStartLead() {
        val isWireless = playsWirelessly()
        if (isWireless == hasWirelessLead) return
        hasWirelessLead = isWireless
        startLeadMs = if (isWireless) WIRELESS_START_LEAD_MS else DEFAULT_START_LEAD_MS
    }

    private fun playsWirelessly(): Boolean {
        val manager = audioManager ?: return false
        val devices = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            manager.getAudioDevicesForAttributes(
                AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build(),
            )
        } else {
            // Sound goes to a wireless device whenever there is one.
            manager.getDevices(AudioManager.GET_DEVICES_OUTPUTS).toList()
        }
        return devices.any { it.type in WIRELESS_DEVICE_TYPES }
    }

    /** Adapts to the device the sound may have moved to. */
    private fun followSound() {
        for (entry in overlays) {
            // Measured on the output it had before.
            entry.startedFromMs = null
        }
        refillReady()
        // Asked right after a change, Android can still name the device the
        // sound went to before.
        cancelRefill()
        val refill = Runnable {
            refillRunnable = null
            refillReady()
        }
        refillRunnable = refill
        handler.postDelayed(refill, DEVICE_SETTLE_MS)
    }

    /**
     * Fills the players standing ready again after the sound moved to another
     * device, as when headphones connect: Android drops what their paused
     * outputs held, and they would start without their beginning.
     */
    private fun refillReady() {
        expectStartLead()
        for (entry in overlays) {
            entry.expectSeekLead(skippedLeadMs)
            refill(entry)
        }
        // How far into a sound to start depends on the device.
        restingClock?.let(::makeReadyToPlayOn)
        DivineVideoPlayerLog.debug(
            "Sound may have moved to another device; starting overlays $startLeadMs ms ahead",
            name = "DivineVideoPlayer.Audio",
        )
    }

    /** Fills [entry]'s output again, if its player stands ready. */
    private fun refill(entry: AudioOverlayEntry) {
        if (entry.isActive) return
        val readyAtMs = entry.readyAtMs ?: return
        // ExoPlayer ignores a seek to where it already stands.
        entry.player.seekTo(readyAtMs + 1)
        entry.player.seekTo(readyAtMs)
    }

    private fun cancelRefill() {
        refillRunnable?.let(handler::removeCallbacks)
        refillRunnable = null
    }

    /** A new player for a track, loading from where its sound starts. */
    private fun addPlayer(
        playbackSpeed: Float,
        window: AudioOverlayWindow,
        sound: AudioOverlaySound,
        volume: Float,
        equalizer: AudioEqualizer?,
    ): AudioOverlayEntry {
        val processor = TrackEqualizerAudioProcessor().apply { this.equalizer = equalizer }
        val outputClock = OverlayOutputClock()
        val overlay = playerFactory(processor, outputClock)
        overlay.setMediaItem(MediaItem.fromUri(sound.uri), window.trackStartMs)
        overlay.prepare()
        overlay.setPlaybackSpeed(playbackSpeed * window.speed.toFloat())

        val entry = AudioOverlayEntry(
            player = overlay,
            videoStartMs = window.videoStartMs,
            videoEndMs = window.videoEndMs,
            trackStartMs = window.trackStartMs,
            trackEndMs = window.trackEndMs,
            speed = window.speed,
            baseVolume = volume,
            fade = sound.fade,
            volumeCurve = sound.volumeCurve,
            equalizer = processor,
            sound = sound,
            outputClock = outputClock,
        )
        entry.expectSeekLead(skippedLeadMs)
        entry.readyAtMs = window.trackStartMs
        // media3 generates the session off the main thread, so it can
        // arrive after the first volume was applied.
        overlay.addListener(object : Player.Listener {
            override fun onAudioSessionIdChanged(audioSessionId: Int) {
                entry.boost.attach(audioSessionId)
            }
        })
        applyFadeGain(entry, window.trackStartMs)
        return entry
    }

    /** Sets volume for the overlay at [index]. */
    fun setTrackVolume(index: Int, volume: Float) {
        for (entry in tracks.getOrNull(index)?.entries.orEmpty()) {
            entry.baseVolume = volume
            applyFadeGain(entry, entry.player.currentPosition)
        }
    }

    /**
     * Sets the equalizer of the overlay at [index]; null plays it unchanged.
     * Heard from the track's next buffer on, without reloading it, and from
     * the first sample of its next start: a player standing ready holds up to
     * 0.75 s of the sound as it was.
     */
    fun setTrackEqualizer(index: Int, equalizer: AudioEqualizer?) {
        val track = tracks.getOrNull(index) ?: return
        for (entry in track.entries) entry.equalizer?.equalizer = equalizer
        // Set for every step of a slider being dragged.
        cancelRefill(track)
        val refill = Runnable {
            track.pendingRefill = null
            track.entries.forEach(::refill)
        }
        track.pendingRefill = refill
        handler.postDelayed(refill, REFILL_SETTLE_MS)
    }

    private fun cancelRefill(track: AudioOverlayTrack) {
        track.pendingRefill?.let(handler::removeCallbacks)
        track.pendingRefill = null
    }

    /** Updates playback speed on all overlay players, times each track's own. */
    fun setPlaybackSpeed(speed: Float) {
        for (entry in overlays) {
            // What it has played so far ran at another speed.
            entry.startedFromMs = null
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
            // One still waiting for its cue must not start by itself.
            cancelTimers(entry)
            entry.player.pause()
        }
    }

    /** Pauses all overlay players and marks them inactive. */
    fun pauseAndDeactivateAll() {
        for (entry in overlays) halt(entry)
    }

    /** Stops all overlay players and marks them inactive. */
    fun stopAndDeactivateAll() {
        cancelRest()
        for (entry in overlays) {
            halt(entry)
            entry.player.stop()
        }
    }

    /**
     * Starts, stops or corrects each track by where the video is, and gets it
     * ready for its next start. Over a paused video, makes the tracks ready to
     * play on.
     */
    fun update(clock: AudioOverlayClock) {
        cancelRest()
        if (tracks.isEmpty()) return
        if (!clock.isPlaying) {
            rest(clock)
            return
        }
        for (track in tracks) {
            follow(track, clock)
            cueNext(track, clock)
        }
        ensureFadeTicker()
    }

    /** Starts, stops or corrects the player of [track] that sounds in this lap. */
    private fun follow(track: AudioOverlayTrack, clock: AudioOverlayClock) {
        val entry = track.sounding
        // Where the video loops, its clock can still read the end of the last
        // lap after the sound has started the next one on time.
        entry.steadyFromMs?.let { steadyFromMs ->
            if (nowMs() < steadyFromMs) return
            entry.steadyFromMs = null
            if (entry.isActive) learnStartLead(entry)
        }
        if (entry.behindMs > 0) {
            // By as much as it really came late, which waking headphones add to.
            heardPositionMs(entry, clock)?.let {
                val heardMs = entry.videoStartMs + entry.videoMsOf(it - entry.trackStartMs)
                entry.behindMs = (clock.positionMs - heardMs).coerceAtLeast(1L)
            }
        }
        if (!entry.window.covers(clock.positionMs) &&
            !entry.window.covers(clock.positionMs - entry.behindMs)
        ) {
            if (entry.isActive) halt(entry)
            return
        }

        if (entry.settledFromMs?.let { nowMs() < it } == true) {
            stopWhenOver(entry, clock)
            return
        }

        val expectedAudioMs = entry.audioPositionAt(clock.positionMs - entry.behindMs)
        val actualMs = heardPositionMs(entry, clock) ?: entry.player.currentPosition
        val inPlace = entry.isActive &&
            abs(entry.videoMsOf(expectedAudioMs - actualMs)) <= DRIFT_THRESHOLD_MS
        // Not in place where the video plays on from a pause, or looped by a
        // seek, which no start could be timed to.
        val startAudioMs = startAudioMsAt(entry, clock)
        val behindMs = if (playsInFullFrom(entry, clock.positionMs)) {
            clock.videoMsIn(skippedLeadMs)
        } else {
            0L
        }
        val ready = if (inPlace) null else track.entries.find { isReady(it, startAudioMs) }
        if (ready != null) {
            if (ready !== entry) {
                halt(entry)
                track.handOver()
            }
            startReady(ready)
            ready.behindMs = behindMs
            stopWhenOver(ready, clock)
            return
        }

        if (!entry.isActive) entry.behindMs = behindMs
        stopWhenOver(entry, clock)
        if (!entry.isActive) {
            // Set the level before the first sample plays, so a
            // start inside a fade in does not blip at full volume.
            applyFadeGain(entry, expectedAudioMs)
            entry.readyAtMs = null
            val targetMs = entry.startTargetFor(expectedAudioMs)
            entry.player.seekTo(if (behindMs > 0) startAudioMs else targetMs)
            entry.player.play()
            entry.isActive = true
            return
        }
        val targetMs = entry.correctionSeekMs(
            expectedMs = expectedAudioMs,
            actualMs = actualMs,
            loadedToMs = loadedToMs(entry.player),
            thresholdMs = DRIFT_THRESHOLD_MS,
        ) ?: return
        val offMs = entry.videoMsOf(expectedAudioMs - actualMs)
        val leadMs = entry.videoMsOf(entry.seekLeadMs)
        DivineVideoPlayerLog.debug(
            "Overlay $offMs ms off the picture; seeking $leadMs ms ahead of it",
            name = "DivineVideoPlayer.Audio",
        )
        applyFadeGain(entry, expectedAudioMs)
        // From here on its new output tells where it is heard, once it runs.
        entry.outputClock?.heardFrames = null
        entry.startedFromMs = targetMs
        entry.settledFromMs = nowMs() + SETTLED_AFTER_MS
        entry.player.seekTo(targetMs)
    }

    /** Where in its file [entry] has to be started now to be heard on the picture. */
    private fun startAudioMsAt(entry: AudioOverlayEntry, clock: AudioOverlayClock): Long {
        if (playsInFullFrom(entry, clock.positionMs)) return entry.trackStartMs
        val heardAtMs = clock.positionMs + clock.videoMsIn(skippedLeadMs)
        // One that is over by then is heard late rather than not at all.
        val videoMs = if (entry.window.covers(heardAtMs)) heardAtMs else clock.positionMs
        return entry.audioPositionAt(videoMs)
    }

    /**
     * Whether [entry] is an effect the picture stands at the start of, as the
     * editor leaves it once the effect was moved. Started [skippedLeadMs] in,
     * little would be left of a short one, so it is heard late instead.
     */
    private fun playsInFullFrom(entry: AudioOverlayEntry, positionMs: Long): Boolean {
        if (skippedLeadMs == 0L) return false
        val endMs = entry.window.endMs(lapMs = null) ?: return false
        return endMs - entry.videoStartMs <= MAX_EFFECT_MS &&
            positionMs - entry.videoStartMs in 0..READY_TOLERANCE_MS
    }

    /**
     * Where in its file [entry] is heard now, by its output, or null while
     * that cannot tell. Its player's own position was measured up to 250 ms
     * behind that on an emulator, seconds after the start, and the track was
     * seeked off the picture for it.
     */
    private fun heardPositionMs(entry: AudioOverlayEntry, clock: AudioOverlayClock): Long? {
        val startedFromMs = entry.startedFromMs ?: return null
        val firstHeardNanos = entry.outputClock?.firstHeardNanos() ?: return null
        val heardMs = (nowNanos() - firstHeardNanos) / NANOS_PER_MS
        return startedFromMs + Math.round(heardMs * clock.speed * entry.speed)
    }

    /**
     * Makes a player of [track] ready for the next time the track starts, and
     * times its start once that is near.
     */
    private fun cueNext(track: AudioOverlayTrack, clock: AudioOverlayClock) {
        val sounding = track.sounding
        // Just started, up to its lead ahead of its cue: the video may still
        // have to reach the cue, which is not another one.
        if (sounding.steadyFromMs != null) return
        val cue = sounding.window.nextCue(clock.positionMs, clock.lapMs) ?: return
        val canBeTimed = !cue.inNextLap || clock.loopsGaplessly
        // One that cannot is started once the picture is there.
        val readyAtMs = if (canBeTimed) {
            cue.audioMs
        } else {
            startAudioMsAt(sounding, clock.copy(positionMs = sounding.videoStartMs))
        }
        val standby = track.standby
        val entry = when {
            // Stays the one for this cue, also once the other is free again:
            // the two would sound at once.
            standby != null && standby.readyAtMs == readyAtMs -> standby
            !sounding.isActive -> sounding
            // Its own player is free again in time for a later cue.
            !sounding.window.needsSecondPlayer(cue, clock.lapMs) -> return
            // Still playing the end of the last lap.
            standby?.isActive == true -> return
            else -> standby ?: secondPlayer(sounding, clock).also { track.standby = it }
        }
        makeReady(entry, readyAtMs)

        val delayMs = clock.realMsUntil(cue.videoMs) - startLeadMs
        if (!canBeTimed || delayMs > LOOKAHEAD_MS ||
            entry.player.playbackState != Player.STATE_READY
        ) {
            cancelStart(entry)
            return
        }
        // Timed again at every sync, by the video's latest position.
        cancelStart(entry)
        val start = Runnable {
            entry.pendingStart = null
            if (entry !== track.sounding) {
                // What it is stopped at sounds on for as long as this start
                // takes to sound, which is up to where the video loops.
                halt(track.sounding)
                track.handOver()
            }
            startReady(entry)
            entry.steadyFromMs = nowMs() + startLeadMs + STEADY_AFTER_MS
            // A short sound is over before the next sync looks at it.
            stopWhenOver(
                entry,
                clock.copy(positionMs = entry.videoStartMs - clock.videoMsIn(startLeadMs)),
            )
            ensureFadeTicker()
        }
        entry.pendingStart = start
        handler.postDelayed(start, delayMs.coerceAtLeast(0L))
    }

    private fun secondPlayer(entry: AudioOverlayEntry, clock: AudioOverlayClock) = addPlayer(
        clock.speed.toFloat(),
        entry.window,
        requireNotNull(entry.sound),
        volume = entry.baseVolume,
        equalizer = entry.equalizer?.equalizer,
    )

    /** Seeks [entry]'s idle player to [audioMs], unless it stands there. */
    private fun makeReady(entry: AudioOverlayEntry, audioMs: Long) {
        if (entry.isActive || entry.readyAtMs == audioMs) return
        entry.player.seekTo(audioMs)
        entry.readyAtMs = audioMs
        applyFadeGain(entry, audioMs)
    }

    /** Whether [entry] stands ready close enough to [audioMs] to play on. */
    private fun isReady(entry: AudioOverlayEntry, audioMs: Long): Boolean {
        val readyAtMs = entry.readyAtMs ?: return false
        return entry.player.playbackState == Player.STATE_READY &&
            abs(entry.videoMsOf(audioMs - readyAtMs)) <= READY_TOLERANCE_MS
    }

    /** Plays [entry] from where its player stands ready. */
    private fun startReady(entry: AudioOverlayEntry) {
        cancelTimers(entry)
        entry.forgetSeek()
        entry.readyAtMs?.let { applyFadeGain(entry, it) }
        entry.startedFromMs = entry.readyAtMs
        entry.readyAtMs = null
        entry.startedAtNanos = nowNanos()
        entry.settledFromMs = nowMs() + SETTLED_AFTER_MS
        entry.player.play()
        entry.isActive = true
    }

    /** Learns [startLeadMs] from [entry], just started on its cue. */
    private fun learnStartLead(entry: AudioOverlayEntry) {
        val startedAtNanos = entry.startedAtNanos ?: return
        val firstHeardNanos = entry.outputClock?.firstHeardNanos() ?: return
        startLeadMs = Math.round((firstHeardNanos - startedAtNanos) / NANOS_PER_MS)
            .coerceIn(0L, MAX_START_LEAD_MS)
        DivineVideoPlayerLog.debug(
            "Overlay heard $startLeadMs ms after its start",
            name = "DivineVideoPlayer.Audio",
        )
    }

    private fun nowMs(): Long = (nowNanos() / NANOS_PER_MS).toLong()

    /**
     * Stops [entry] where its track ends on the video, not up to a sync later.
     * Like a start, a stop is heard only [startLeadMs] after it is made.
     */
    private fun stopWhenOver(entry: AudioOverlayEntry, clock: AudioOverlayClock) {
        cancelStop(entry)
        val endMs = entry.slot.endMs(clock.lapMs) ?: return
        // Its file is over by then and plays out in full.
        val fileMs = entry.player.duration
        if (fileMs != C.TIME_UNSET && fileMs <= entry.slot.audioMsAt(endMs)) return
        val delayMs = clock.realMsUntil(endMs + entry.behindMs) - startLeadMs
        if (delayMs > LOOKAHEAD_MS) return
        val stop = Runnable {
            halt(entry)
            // Until the picture has reached the end too, it would start again.
            entry.steadyFromMs = nowMs() + startLeadMs
        }
        entry.pendingStop = stop
        handler.postDelayed(stop, delayMs.coerceAtLeast(0L))
    }

    /**
     * Stops what still sounds over the paused video, and makes every track
     * ready to play on from where it rests: the sound at the picture, or its
     * next start. Waits until the video rests, so scrubbing does not seek the
     * tracks at every step.
     */
    private fun rest(clock: AudioOverlayClock) {
        pauseAndDeactivateAll()
        val rest = Runnable {
            restRunnable = null
            restingClock = clock
            makeReadyToPlayOn(clock)
        }
        restRunnable = rest
        handler.postDelayed(rest, REST_SETTLE_MS)
    }

    private fun makeReadyToPlayOn(clock: AudioOverlayClock) {
        for (track in tracks) {
            val entry = track.sounding
            val audioMs = if (entry.window.covers(clock.positionMs)) {
                startAudioMsAt(entry, clock)
            } else {
                entry.window.nextCue(clock.positionMs, clock.lapMs)?.audioMs
            }
            if (audioMs != null) makeReady(entry, audioMs)
        }
    }

    private fun cancelRest() {
        restRunnable?.let(handler::removeCallbacks)
        restRunnable = null
        restingClock = null
    }

    /** Stops [entry]. One that only stood ready stays so. */
    private fun halt(entry: AudioOverlayEntry) {
        cancelTimers(entry)
        entry.player.pause()
        if (entry.isActive) entry.readyAtMs = null
        entry.steadyFromMs = null
        entry.settledFromMs = null
        entry.startedFromMs = null
        entry.startedAtNanos = null
        entry.behindMs = 0L
        entry.isActive = false
    }

    private fun cancelTimers(entry: AudioOverlayEntry) {
        cancelStart(entry)
        cancelStop(entry)
    }

    private fun cancelStart(entry: AudioOverlayEntry) {
        entry.pendingStart?.let(handler::removeCallbacks)
        entry.pendingStart = null
    }

    private fun cancelStop(entry: AudioOverlayEntry) {
        entry.pendingStop?.let(handler::removeCallbacks)
        entry.pendingStop = null
    }

    /** Releases all overlay players and clears the list. */
    fun releaseAll() {
        deviceCallback?.let { audioManager?.unregisterAudioDeviceCallback(it) }
        deviceCallback = null
        cancelRefill()
        handler.removeCallbacks(fadeTicker)
        fadeTickerScheduled = false
        cancelRest()
        tracks.forEach(::cancelRefill)
        for (entry in overlays) {
            cancelTimers(entry)
            entry.boost.release()
            entry.player.stop()
            entry.player.release()
        }
        tracks.clear()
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
            audibleMs = entry.window.endMs(lapMs = null)?.minus(entry.videoStartMs),
        ) * curveGain
        val volume = AudioSessionBoost.attenuationOf(entry.baseVolume) * gain
        if (entry.player.volume != volume) entry.player.volume = volume
        entry.boost.attach(entry.player.audioSessionId)
        entry.boost.setGain(AudioSessionBoost.boostOf(entry.baseVolume))
    }

    /**
     * The position [player]'s file is loaded up to, or [Long.MAX_VALUE] once
     * it is loaded to its end.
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

        /** How far ahead a start or stop is timed: two syncs and a little more. */
        private const val LOOKAHEAD_MS = 450L

        /** How far from where it stands ready a track may start without a seek. */
        private const val READY_TOLERANCE_MS = 60L

        /** How long after it is heard a track is left alone before it is judged. */
        private const val STEADY_AFTER_MS = 300L

        /**
         * How long after a start or a correcting seek a player's position is
         * not judged: it is estimated until its output reports; see
         * [OverlayOutputClock].
         */
        private const val SETTLED_AFTER_MS = 1_000L

        /** How long the paused video has to rest before the tracks follow it. */
        private const val REST_SETTLE_MS = 100L

        /** How long an equalizer has to stay before what stands ready follows. */
        private const val REFILL_SETTLE_MS = 100L

        /** How long after devices change the sound has surely moved. */
        private const val DEVICE_SETTLE_MS = 500L

        /** What a start costs until the first one has been measured. */
        private const val DEFAULT_START_LEAD_MS = 60L

        /**
         * The same over Bluetooth, where 220–330 ms were measured on a Galaxy
         * S26. Rather low, as a sound ahead of its picture is noticed sooner
         * than one behind it.
         */
        private const val WIRELESS_START_LEAD_MS = 250L

        /** What a sound may come late by before it is started further in. */
        private const val MAX_UNNOTICED_LEAD_MS = 150L

        /** The longest sound that is an effect rather than a song. */
        private const val MAX_EFFECT_MS = 3_000L

        private val WIRELESS_DEVICE_TYPES = setOf(
            AudioDeviceInfo.TYPE_BLUETOOTH_A2DP,
            AudioDeviceInfo.TYPE_HEARING_AID,
            AudioDeviceInfo.TYPE_BLE_HEADSET,
            AudioDeviceInfo.TYPE_BLE_SPEAKER,
        )

        /** Caps [startLeadMs]; waking Bluetooth headphones can take longer. */
        private const val MAX_START_LEAD_MS = 500L

        private const val NANOS_PER_MS = 1_000_000.0

        private fun buildOverlayPlayer(
            context: Context,
            equalizer: TrackEqualizerAudioProcessor,
            clock: OverlayOutputClock,
        ): ExoPlayer = ExoPlayer.Builder(
            context,
            TrackEqualizerRenderersFactory(context, equalizer, clock),
        ).setLoadControl(
            // Kept behind the playhead, so the seek back to the start of
            // the track when the video loops plays from memory instead of
            // reloading it, which took ~0.45 s on a streamed song.
            DefaultLoadControl.Builder()
                .setBackBuffer(BACK_BUFFER_MS, true)
                .build(),
        ).build()
    }
}

/** What a track plays, kept to load it into a second player. */
internal class AudioOverlaySound(
    val uri: String,
    val fade: AudioOverlayFade,
    val volumeCurve: AudioOverlayVolumeCurve?,
)

/** One track's players. */
@UnstableApi
internal class AudioOverlayTrack(sounding: AudioOverlayEntry) {
    /** The one that sounds in this lap, or starts next. */
    var sounding: AudioOverlayEntry = sounding
        private set

    /**
     * The one that takes over where the video loops, for a track that sounds
     * up to there. Made once the track first needs it.
     */
    var standby: AudioOverlayEntry? = null

    /** Fills the players standing ready with the track's new equalizer. */
    var pendingRefill: Runnable? = null

    val entries: List<AudioOverlayEntry> get() = listOfNotNull(sounding, standby)

    /** Swaps the two: the one that sounded stands by for the next lap. */
    fun handOver() {
        val next = standby ?: return
        standby = sounding
        sounding = next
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
    val sound: AudioOverlaySound? = null,
    val outputClock: OverlayOutputClock? = null,
) {
    /** Where the track sits on the video, and the part of its file it may play. */
    val slot = AudioOverlayWindow(videoStartMs, videoEndMs, trackStartMs, trackEndMs, speed)

    /** [slot], up to the file's end once that is known to come first. */
    val window: AudioOverlayWindow
        get() {
            val fileEndMs = player.duration.takeIf { it != C.TIME_UNSET } ?: return slot
            return slot.copy(trackEndMs = minOf(trackEndMs ?: fileEndMs, fileEndMs))
        }

    /** Where in the file its idle player stands ready to start, if anywhere. */
    var readyAtMs: Long? = null

    /** Where in its file it was last started or seeked to, while that holds. */
    var startedFromMs: Long? = null

    /** When it was last started from where it stood ready. */
    var startedAtNanos: Long? = null

    /**
     * How far behind the picture it may play uncorrected, in video time: how
     * late it was started on purpose, then how late it was measured to be.
     */
    var behindMs: Long = 0L

    /**
     * Until when it is left alone after starting on its cue, or after stopping
     * where its track ends.
     */
    var steadyFromMs: Long? = null

    /** Until when its position is not judged after a start or a seek. */
    var settledFromMs: Long? = null

    /** Starts it on its cue, once that is near. */
    var pendingStart: Runnable? = null

    /** Stops it where its track ends, once that is near. */
    var pendingStop: Runnable? = null

    /** Whether this track is sounding with a fade or curve that needs stepping. */
    val isFading: Boolean
        get() = isActive && player.playWhenReady && (!fade.isNone || volumeCurve != null)

    /** The position in the file that plays at [videoPositionMs]. */
    fun audioPositionAt(videoPositionMs: Long): Long = slot.audioMsAt(videoPositionMs)

    /** How long [fileMs] of the file takes to play, in video time. */
    fun videoMsOf(fileMs: Long): Long = Math.round(fileMs / speed)

    /**
     * How far past the picture a seek puts this track, in file milliseconds:
     * what its last seek cost it before it sounded again, or what
     * [expectSeekLead] assumed.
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
        forgetSeek()
        return expectedMs + seekLeadMs
    }

    /** Assumes a seek costs at least [leadMs], what starting the output does. */
    fun expectSeekLead(leadMs: Long) {
        seekLeadMs = maxOf(seekLeadMs, Math.round(leadMs * speed))
    }

    /** Drops the last seek, which says nothing about a track started since. */
    fun forgetSeek() {
        pendingSeek = null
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
        val driftMs = abs(expectedMs - actualMs) / speed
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
