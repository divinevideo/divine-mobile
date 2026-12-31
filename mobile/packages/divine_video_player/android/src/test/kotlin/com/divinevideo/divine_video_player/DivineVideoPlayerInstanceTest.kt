package com.divinevideo.divine_video_player

import android.content.Context
import android.graphics.SurfaceTexture
import android.media.MediaFormat
import android.net.Uri
import android.os.Handler
import android.os.SystemClock
import android.view.Surface
import androidx.media3.common.C
import androidx.media3.common.Effect
import androidx.media3.common.Format
import androidx.media3.common.MediaItem
import androidx.media3.common.PlaybackException
import androidx.media3.common.PlaybackParameters
import androidx.media3.common.Player
import androidx.media3.common.TrackSelectionParameters
import androidx.media3.common.VideoSize
import androidx.media3.datasource.DataSource
import androidx.media3.datasource.DataSpec
import androidx.media3.datasource.HttpDataSource
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.PlayerMessage
import androidx.media3.exoplayer.video.VideoFrameMetadataListener
import androidx.media3.exoplayer.source.SinglePeriodTimeline
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.view.TextureRegistry
import io.mockk.clearMocks
import io.mockk.every
import io.mockk.just
import io.mockk.mockk
import io.mockk.mockkConstructor
import io.mockk.mockkObject
import io.mockk.mockkStatic
import io.mockk.runs
import io.mockk.slot
import io.mockk.unmockkConstructor
import io.mockk.unmockkObject
import io.mockk.unmockkStatic
import io.mockk.verify
import io.mockk.verifyOrder
import java.io.IOException
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/**
 * Pins the disposal contract of [DivineVideoPlayerInstance] — call ordering is the
 * load-bearing behavior of the #3416 fix, and this test exists so a future refactor
 * of `dispose()` cannot silently revert any of stop / clearVideoSurface / release.
 *
 * The Instance has tight Android-framework coupling (Handler/Looper, AudioOverlayManager
 * with internal ExoPlayers); rather than mock framework classes, we use the injected
 * factories the production constructor exposes.
 */
class DivineVideoPlayerInstanceTest {

    private lateinit var messenger: BinaryMessenger
    private lateinit var context: Context
    private lateinit var mockPlayer: ExoPlayer
    private lateinit var mockHandler: Handler
    private lateinit var mockAudioManager: AudioOverlayManager
    private lateinit var mockRegistry: TextureRegistry
    private lateinit var mockProducer: TextureRegistry.SurfaceProducer
    private lateinit var mockSurface: Surface
    private lateinit var mockTextureEntry: TextureRegistry.SurfaceTextureEntry
    private lateinit var mockSurfaceTexture: SurfaceTexture
    private lateinit var instance: DivineVideoPlayerInstance

    @Before
    fun setUp() {
        DivineVideoPlayerInstance.clearTrackDurationsCacheForTesting()
        messenger = mockk(relaxed = true)
        context = mockk(relaxed = true)
        mockPlayer = mockk(relaxed = true)
        mockHandler = mockk(relaxed = true)
        mockAudioManager = mockk(relaxed = true)
        mockRegistry = mockk(relaxed = true)
        mockProducer = mockk(relaxed = true)
        mockSurface = mockk(relaxed = true)
        mockTextureEntry = mockk(relaxed = true)
        mockSurfaceTexture = mockk(relaxed = true)

        every { mockRegistry.createSurfaceProducer() } returns mockProducer
        every { mockProducer.id() } returns 42L
        every { mockRegistry.createSurfaceTexture() } returns mockTextureEntry
        every { mockTextureEntry.surfaceTexture() } returns mockSurfaceTexture
        every { mockTextureEntry.id() } returns 99L

        instance = DivineVideoPlayerInstance(
            messenger = messenger,
            context = context,
            playerId = 1,
            playerFactory = { _ -> mockPlayer },
            mainHandler = mockHandler,
            audioOverlayManagerFactory = { _ -> mockAudioManager },
            metadataExecutor = DirectExecutorService(),
        )
    }

    @After
    fun tearDown() {
        DivineVideoPlayerInstance.clearTrackDurationsCacheForTesting()
    }

    /**
     * Forces lazy [ExoPlayer] creation by routing a `play` call through the public
     * MethodChannel handler — the same path production uses.
     */
    private fun materializePlayer() {
        instance.onMethodCall(MethodCall("play", null), mockk(relaxed = true))
    }

    @Test
    fun `blobHashFromUrl extracts the hash from every blob variant URL`() {
        val hash = "a".repeat(64)
        assertEquals(hash, instance.blobHashFromUrl("https://media.divine.video/$hash"))
        assertEquals(
            hash,
            instance.blobHashFromUrl("https://media.divine.video/$hash/720p.mp4"),
        )
        assertEquals(
            hash,
            instance.blobHashFromUrl("https://media.divine.video/$hash/hls/master.m3u8"),
        )
        assertEquals(
            hash,
            instance.blobHashFromUrl("https://media.divine.video/$hash/hls/segment_1.ts"),
        )
        assertEquals(
            hash,
            instance.blobHashFromUrl("https://media.divine.video/$hash.mp4"),
        )
    }

    @Test
    fun `blobHashFromUrl returns null for non-blob URLs`() {
        assertEquals(null, instance.blobHashFromUrl("https://example.com/video.mp4"))
        assertEquals(
            null,
            instance.blobHashFromUrl("https://media.divine.video/notahash/720p.mp4"),
        )
    }

    // -- viewer auth header resolution (gated HLS, #4884 / #4897) --

    @Test
    fun `httpHeadersForRequest returns the viewer header for the exact clip URI`() {
        val url = "https://media.divine.video/${"a".repeat(64)}/720p.mp4"
        instance.onMethodCall(
            setClipsWithHeaders(url, mapOf("Authorization" to "Nostr token")),
            mockk(relaxed = true),
        )

        assertEquals(
            mapOf("Authorization" to "Nostr token"),
            instance.httpHeadersForRequest(url),
        )
    }

    @Test
    fun `httpHeadersForRequest authenticates HLS segments via the hash fallback`() {
        val hash = "a".repeat(64)
        instance.onMethodCall(
            setClipsWithHeaders(
                "https://media.divine.video/$hash/hls/master.m3u8",
                mapOf("Authorization" to "Nostr token"),
            ),
            mockk(relaxed = true),
        )

        // A media segment lives under the same blob hash but at a different URI;
        // it must resolve the same viewer-auth header (the #4884 fix) so gated
        // HLS playback authenticates end-to-end.
        assertEquals(
            mapOf("Authorization" to "Nostr token"),
            instance.httpHeadersForRequest(
                "https://media.divine.video/$hash/hls/segment_1.ts",
            ),
        )
    }

    @Test
    fun `httpHeadersForRequest returns empty for a URL outside the gated blob`() {
        val hash = "a".repeat(64)
        instance.onMethodCall(
            setClipsWithHeaders(
                "https://media.divine.video/$hash/720p.mp4",
                mapOf("Authorization" to "Nostr token"),
            ),
            mockk(relaxed = true),
        )

        assertEquals(
            emptyMap<String, String>(),
            instance.httpHeadersForRequest("https://cdn.example.com/other.ts"),
        )
    }

    @Test
    fun `httpHeadersForRequest returns empty for a different, unregistered blob hash`() {
        instance.onMethodCall(
            setClipsWithHeaders(
                "https://media.divine.video/${"a".repeat(64)}/720p.mp4",
                mapOf("Authorization" to "Nostr token"),
            ),
            mockk(relaxed = true),
        )

        // A valid 64-hex hash that was never registered must NOT inherit another
        // blob's viewer header. Unlike the miss above (the URL parses to no hash),
        // this hits the hash-miss branch: blobHashFromUrl succeeds but the hash is
        // absent from httpHeadersByHash, so it falls through to emptyMap().
        assertEquals(
            emptyMap<String, String>(),
            instance.httpHeadersForRequest(
                "https://media.divine.video/${"b".repeat(64)}/hls/segment_1.ts",
            ),
        )
    }

    private fun setClipsWithHeaders(
        uri: String,
        httpHeaders: Map<String, String>,
    ): MethodCall =
        MethodCall(
            "setClips",
            mapOf(
                "clips" to listOf(
                    mapOf(
                        "uri" to uri,
                        "startMs" to 0,
                        "endMs" to 1000,
                        "httpHeaders" to httpHeaders,
                    ),
                ),
            ),
        )

    @Test
    fun `dispose removes listener, stops decoder, clears surface, then releases (in order)`() {
        materializePlayer()

        instance.dispose()

        verifyOrder {
            mockPlayer.removeListener(any())
            mockPlayer.stop()
            mockPlayer.clearVideoSurface()
            mockPlayer.release()
        }
    }

    @Test
    fun `dispose is a no-op on the player when player was never materialized`() {
        // Do NOT materialize — player is null.
        instance.dispose()

        verify(exactly = 0) { mockPlayer.stop() }
        verify(exactly = 0) { mockPlayer.clearVideoSurface() }
        verify(exactly = 0) { mockPlayer.release() }
    }

    @Test
    fun `stopForActivityDetach stops decoder and clears surface but does not release`() {
        materializePlayer()

        instance.stopForActivityDetach()

        verifyOrder {
            mockPlayer.stop()
            mockPlayer.clearVideoSurface()
        }
        verify(exactly = 0) { mockPlayer.release() }
    }

    @Test
    fun `foreground does not start a hidden paused feed decoder`() {
        val feed = feedInstance()
        feed.onMethodCall(MethodCall("play", null), mockk(relaxed = true))
        feed.onMethodCall(MethodCall("setSurfaceActive", mapOf("active" to false)), mockk(relaxed = true))
        every { mockPlayer.playWhenReady } returns false
        every { mockPlayer.isPlaying } returns false
        every { mockPlayer.playbackState } returns Player.STATE_READY
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        feed.onAppBackgrounded()
        feed.onAppForegrounded()

        verify(exactly = 0) { mockPlayer.play() }
        // Becoming visible with autoplay disabled still restores the lost
        // picture. An immediate real play must win over the scheduled pause.
        feed.onMethodCall(MethodCall("setSurfaceActive", mapOf("active" to true)), mockk(relaxed = true))
        verify(exactly = 1) { mockPlayer.play() }
        val pause = slot<Runnable>()
        verify { mockHandler.post(capture(pause)) }
        feed.onMethodCall(MethodCall("play", null), mockk(relaxed = true))
        verify { mockHandler.removeCallbacks(pause.captured) }
        verify(exactly = 2) { mockPlayer.play() }
        feed.dispose()
    }

    /** The video is muted for that frame, a sound at the picture is not. */
    @Test
    fun `foreground does not let overlay sounds play while it redraws a paused picture`() {
        val listener = capturePlayerListener()
        every { mockPlayer.playWhenReady } returns false
        every { mockPlayer.playbackState } returns Player.STATE_READY
        // ExoPlayer reports the change from within the call.
        every { mockPlayer.play() } answers {
            every { mockPlayer.isPlaying } returns true
            listener.onIsPlayingChanged(true)
        }
        instance.onAppBackgrounded()

        instance.onAppForegrounded()

        verify(exactly = 1) { mockAudioManager.update(any()) }
        verify(exactly = 0) { mockAudioManager.update(match { it.isPlaying }) }

        // A real play request has them play.
        instance.onMethodCall(MethodCall("play", null), mockk(relaxed = true))
        verify(exactly = 1) { mockAudioManager.update(match { it.isPlaying }) }
    }

    @Test
    fun `backgrounding also pauses and restores a buffering playback request`() {
        materializePlayer()
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING
        every { mockPlayer.isPlaying } returns false
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        instance.onAppBackgrounded()
        verify(exactly = 1) { mockPlayer.pause() }
        verify(exactly = 0) { mockPlayer.play() }

        instance.onAppForegrounded()
        verify(exactly = 1) { mockPlayer.play() }
    }

    @Test
    fun `stopForActivityDetach pauses audio overlays for symmetry with onAppBackgrounded`() {
        materializePlayer()

        instance.stopForActivityDetach()

        verify { mockAudioManager.pauseAll() }
    }

    @Test
    fun `stopForActivityDetach is safe when player was never materialized`() {
        instance.stopForActivityDetach()

        verify(exactly = 0) { mockPlayer.stop() }
        verify(exactly = 0) { mockPlayer.clearVideoSurface() }
        // Audio overlay pause still runs — the method is also responsible for
        // muting any orphaned overlay even when no main player exists.
        verify { mockAudioManager.pauseAll() }
    }

    // -- SurfaceProducer.Callback contract --

    @Test
    fun `onSurfaceAvailable attaches surface to player and clears needsSurface`() {
        // Start with a null surface so enableTextureOutput leaves needsSurface = true.
        every { mockProducer.surface } returns null
        instance.enableTextureOutput(mockRegistry)

        // Surface becomes available; simulate the callback firing with the real surface.
        every { mockProducer.surface } returns mockSurface
        materializePlayer()

        // onSurfaceCleanup + onSurfaceAvailable cycle.
        instance.onSurfaceCleanup()
        instance.onSurfaceAvailable()

        verify { mockPlayer.setVideoSurface(mockSurface) }
        // A second onSurfaceAvailable must be a no-op (needsSurface is now false).
        clearMocks(mockPlayer, answers = false, recordedCalls = true)
        instance.onSurfaceAvailable()
        verify(exactly = 0) { mockPlayer.setVideoSurface(any()) }
    }

    @Test
    fun `onSurfaceAvailable leaves needsSurface true when player has not been created`() {
        // Surface is null at enableTextureOutput time → needsSurface = true.
        every { mockProducer.surface } returns null
        instance.enableTextureOutput(mockRegistry)

        // Surface now available, but player still null.
        every { mockProducer.surface } returns mockSurface
        instance.onSurfaceAvailable()

        // No setVideoSurface call — player doesn't exist yet.
        verify(exactly = 0) { mockPlayer.setVideoSurface(any()) }

        // needsSurface must still be true: ensurePlayer() should attach the surface
        // when the player is eventually created.
        materializePlayer()
        verify { mockPlayer.setVideoSurface(mockSurface) }
    }

    @Test
    fun `onSurfaceCleanup detaches surface from player and raises needsSurface`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        materializePlayer()

        instance.onSurfaceCleanup()

        verify { mockPlayer.setVideoSurface(null) }
        // needsSurface is now true: onSurfaceAvailable should reattach.
        instance.onSurfaceAvailable()
        verify { mockPlayer.setVideoSurface(mockSurface) }
    }

    @Test
    fun `onSurfaceCleanup raises needsSurface even when player is null`() {
        every { mockProducer.surface } returns null
        instance.enableTextureOutput(mockRegistry)
        // Player never materialised — setVideoSurface(null) is a no-op via ?.

        instance.onSurfaceCleanup()

        // Surface becomes available and then the player is created.
        every { mockProducer.surface } returns mockSurface
        materializePlayer()
        // ensurePlayer() must attach because needsSurface was left true.
        verify { mockPlayer.setVideoSurface(mockSurface) }
    }

    @Test
    fun `enableTextureOutput true uses createSurfaceTexture not createSurfaceProducer`() {
        mockkConstructor(Surface::class)
        try {
            val textureId = instance.enableTextureOutput(
                mockRegistry,
                useLegacySurface = true,
            )

            verify(exactly = 1) { mockRegistry.createSurfaceTexture() }
            verify(exactly = 0) { mockRegistry.createSurfaceProducer() }
            verify(exactly = 1) { mockTextureEntry.surfaceTexture() }
            assertEquals(99L, textureId)
        } finally {
            unmockkConstructor(Surface::class)
        }
    }

    @Test
    fun `legacy SurfaceTexture releases video frames ahead of the clock`() {
        mockkConstructor(Surface::class)
        try {
            instance.enableTextureOutput(mockRegistry, useLegacySurface = true)

            assertEquals(
                DivineVideoPlayerInstance.LEGACY_SURFACE_VIDEO_LEAD_US,
                instance.videoReleaseLeadUs,
            )
        } finally {
            unmockkConstructor(Surface::class)
        }
    }

    @Test
    fun `SurfaceProducer releases video frames on the clock`() {
        instance.enableTextureOutput(mockRegistry)

        assertEquals(0L, instance.videoReleaseLeadUs)
    }

    // -- onMediaItemTransition detach/reattach --

    private fun capturePlayerListener(): Player.Listener {
        val slot = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(slot)) } just runs
        materializePlayer()
        return slot.captured
    }

    @Test
    fun `video size emits the pixel ratio and resets it with unknown dimensions`() {
        val listener = capturePlayerListener()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        val state = slot<Any>()
        every { sink.success(capture(state)) } just runs
        instance.onListen(null, sink)

        listener.onVideoSizeChanged(VideoSize(720, 480, 2f / 3f))

        val sized = state.captured as Map<*, *>
        assertEquals(720, sized["videoWidth"])
        assertEquals(480, sized["videoHeight"])
        assertEquals((2f / 3f).toDouble(), sized["pixelWidthHeightRatio"])

        listener.onVideoSizeChanged(VideoSize.UNKNOWN)

        val reset = state.captured as Map<*, *>
        assertEquals(0, reset["videoWidth"])
        assertEquals(0, reset["videoHeight"])
        assertEquals(1.0, reset["pixelWidthHeightRatio"])
    }

    @Test
    fun `video size uses square pixels when the reported ratio is invalid`() {
        val listener = capturePlayerListener()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        val state = slot<Any>()
        every { sink.success(capture(state)) } just runs
        instance.onListen(null, sink)

        for (ratio in listOf(0f, -1f, Float.NaN, Float.POSITIVE_INFINITY)) {
            listener.onVideoSizeChanged(VideoSize(720, 480, ratio))

            val sized = state.captured as Map<*, *>
            assertEquals(720, sized["videoWidth"])
            assertEquals(480, sized["videoHeight"])
            assertEquals(1.0, sized["pixelWidthHeightRatio"])
        }
    }

    @Test
    fun `position polling stays idle when paused and reports while playing`() {
        val heartbeat = slot<Runnable>()
        every { mockHandler.postDelayed(capture(heartbeat), 200L) } returns true
        val (listener, _, states) = startPictureTest()
        pausePictureTestAt(1_000L)
        verify(exactly = 0) { mockHandler.postDelayed(any(), 200L) }

        every { mockPlayer.isPlaying } returns true
        listener.onIsPlayingChanged(true)
        every { mockPlayer.currentPosition } returns 1_200L
        heartbeat.captured.run()
        assertEquals(1_200L, states.last()["positionMs"])

        val scheduledTick = heartbeat.captured
        clearMocks(mockHandler, answers = false, recordedCalls = true)
        every { mockPlayer.isPlaying } returns false
        listener.onIsPlayingChanged(false)
        verify { mockHandler.removeCallbacks(scheduledTick) }
        scheduledTick.run()
        verify(exactly = 0) { mockHandler.postDelayed(any(), 200L) }
    }

    @Test
    fun `tells the playing listener every change and a final stop on dispose`() {
        val listener = capturePlayerListener()
        val reports = mutableListOf<Boolean>()
        instance.playingListener = { reports += it }

        listener.onIsPlayingChanged(true)
        listener.onIsPlayingChanged(false)
        listener.onIsPlayingChanged(true)
        instance.dispose()

        assertEquals(listOf(true, false, true, false), reports)
    }

    // -- decoder crop --

    private val paddedCrop = listOf(0.0, 0.0, 1080.0 / 1088, 1.0)

    /** A codec output format for 1080 columns decoded into 1088-wide buffers. */
    private fun paddedFormat(): MediaFormat = mediaFormat(
        MediaFormat.KEY_WIDTH to 1088,
        MediaFormat.KEY_HEIGHT to 1920,
        "crop-left" to 0,
        "crop-top" to 0,
        "crop-right" to 1079,
        "crop-bottom" to 1919,
    )

    private fun mediaFormat(vararg values: Pair<String, Int>): MediaFormat {
        val map = values.toMap()
        val format = mockk<MediaFormat>()
        every { format.containsKey(any()) } answers { firstArg<String>() in map }
        every { format.getInteger(any()) } answers { map.getValue(firstArg()) }
        return format
    }

    /**
     * Materializes the player, listens for its states and returns the frame
     * listener plus every state map sent to Dart.
     */
    private fun listenForFrames(): Pair<VideoFrameMetadataListener, List<Map<*, *>>> {
        every { mockHandler.post(any()) } answers {
            firstArg<Runnable>().run()
            true
        }
        val frameListener = slot<VideoFrameMetadataListener>()
        every { mockPlayer.setVideoFrameMetadataListener(capture(frameListener)) } just runs
        materializePlayer()
        val states = mutableListOf<Any>()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        every { sink.success(capture(states)) } just runs
        instance.onListen(null, sink)
        @Suppress("UNCHECKED_CAST")
        return frameListener.captured to (states as List<Map<*, *>>)
    }

    private fun VideoFrameMetadataListener.render(
        format: MediaFormat?,
        rotationDegrees: Int = 0,
    ) = onVideoFrameAboutToBeRendered(
        0L,
        0L,
        Format.Builder().setRotationDegrees(rotationDegrees).build(),
        format,
    )

    @Test
    fun `SurfaceProducer sends the picture's part of a padded decoder buffer`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val (frames, states) = listenForFrames()

        frames.render(paddedFormat())

        assertEquals(paddedCrop, states.last()["textureCrop"])
    }

    @Test
    fun `reused texture drops outgoing crop and rotation before the next frame`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val playerListener = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        val (frames, states) = listenForFrames()
        val format = paddedFormat()
        playerListener.captured.onVideoSizeChanged(VideoSize(720, 1280))
        frames.render(format, 90)
        assertEquals(paddedCrop, states.last()["textureCrop"])
        assertEquals(90, states.last()["rotationDegrees"])

        instance.onMethodCall(MethodCall("resetForReuse", null), mockk(relaxed = true))
        instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
        playerListener.captured.onVideoSizeChanged(VideoSize(1280, 720))
        assertEquals(false, states.last().containsKey("textureCrop"))
        assertEquals(0, states.last()["rotationDegrees"])

        // The same format object can occur again on a warm decoder.
        frames.render(format, 90)
        assertEquals(paddedCrop, states.last()["textureCrop"])
        assertEquals(90, states.last()["rotationDegrees"])
    }

    @Test
    fun `decoder crop is read once per output format`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val (frames, states) = listenForFrames()
        val format = paddedFormat()
        frames.render(format)
        val sent = states.size
        clearMocks(mockHandler, answers = false, recordedCalls = true)

        frames.render(format)
        frames.render(null)

        verify(exactly = 0) { mockHandler.post(any()) }
        assertEquals(sent, states.size)
    }

    @Test
    fun `decoder crop is dropped when the next output format fills its buffer`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val (frames, states) = listenForFrames()
        frames.render(paddedFormat())
        assertEquals(paddedCrop, states.last()["textureCrop"])

        frames.render(mediaFormat(MediaFormat.KEY_WIDTH to 720, MediaFormat.KEY_HEIGHT to 1280))

        assertEquals(false, states.last().containsKey("textureCrop"))
    }

    @Test
    fun `SurfaceProducer that handles crop sends no decoder crop`() {
        every { mockProducer.surface } returns mockSurface
        every { mockProducer.handlesCropAndRotation() } returns true
        instance.enableTextureOutput(mockRegistry)
        val (frames, states) = listenForFrames()

        frames.render(paddedFormat())

        assertEquals(false, states.last().containsKey("textureCrop"))
    }

    @Test
    fun `legacy SurfaceTexture sends no decoder crop`() {
        mockkConstructor(Surface::class)
        try {
            instance.enableTextureOutput(mockRegistry, useLegacySurface = true)
            val (frames, states) = listenForFrames()

            frames.render(paddedFormat())

            assertEquals(false, states.last().containsKey("textureCrop"))
        } finally {
            unmockkConstructor(Surface::class)
        }
    }

    // -- picture advancing --

    /** A playing player whose listeners the test drives. */
    private fun startPictureTest(): Triple<Player.Listener, VideoFrameMetadataListener, List<Map<*, *>>> {
        val playerListener = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        val (frames, states) = listenForFrames()
        every { mockPlayer.isPlaying } returns true
        return Triple(playerListener.captured, frames, states)
    }

    private fun VideoFrameMetadataListener.renderAt(presentationTimeUs: Long) =
        onVideoFrameAboutToBeRendered(presentationTimeUs, 0L, Format.Builder().build(), null)

    @Test
    fun `reports the picture moving only once a later frame is rendered after play`() {
        val (listener, frames, states) = startPictureTest()
        frames.renderAt(1_000_000L)

        listener.onIsPlayingChanged(true)
        assertEquals(false, states.last()["isPictureAdvancing"])

        frames.renderAt(1_033_333L)
        assertEquals(true, states.last()["isPictureAdvancing"])
    }

    @Test
    fun `the frame the picture rests on does not count as moving`() {
        val (listener, frames, states) = startPictureTest()
        frames.renderAt(1_000_000L)
        listener.onIsPlayingChanged(true)

        frames.renderAt(1_000_000L)

        assertEquals(false, states.last()["isPictureAdvancing"])
    }

    @Test
    fun `reports the picture moving when no frame arrives in time`() {
        val timeout = slot<Runnable>()
        every { mockHandler.postDelayed(capture(timeout), 500L) } returns true
        val (listener, _, states) = startPictureTest()
        listener.onIsPlayingChanged(true)

        timeout.captured.run()

        assertEquals(true, states.last()["isPictureAdvancing"])
    }

    @Test
    fun `waits for the picture again after a pause`() {
        val (listener, frames, states) = startPictureTest()
        listener.onIsPlayingChanged(true)
        frames.renderAt(1_000_000L)
        listener.onIsPlayingChanged(false)
        listener.onIsPlayingChanged(true)

        assertEquals(false, states.last()["isPictureAdvancing"])
    }

    /** A player paused at [clockMs] into a clip trimmed to start 200 ms in. */
    private fun pausePictureTestAt(clockMs: Long) {
        presentDuration(3_000L, startUs = 200_000L)
        every { mockPlayer.isPlaying } returns false
        every { mockPlayer.playerError } returns null
        every { mockPlayer.playbackState } returns Player.STATE_READY
        every { mockPlayer.playWhenReady } returns false
        every { mockPlayer.currentPeriodIndex } returns 0
        every { mockPlayer.currentMediaItemIndex } returns 0
        every { mockPlayer.currentPosition } returns clockMs
    }

    @Test
    fun `reports the paused frame on screen, not the paused clock`() {
        val (listener, frames, states) = startPictureTest()
        pausePictureTestAt(1_010L)

        // Handed to the surface just ahead of the clock, as playback does.
        frames.renderAt(1_233_333L)
        listener.onIsPlayingChanged(false)

        assertEquals("paused", states.last()["status"])
        assertEquals(1_010L, states.last()["positionMs"])
        assertEquals(1_033L, states.last()["shownPositionMs"])
    }

    @Test
    fun `reports the playing frame on screen and when it went up`() {
        val (listener, frames, states) = startPictureTest()
        pausePictureTestAt(1_010L)
        every { mockPlayer.isPlaying } returns true
        every { mockPlayer.playWhenReady } returns true
        frames.renderAt(1_200_000L)
        listener.onIsPlayingChanged(true)

        // Went on screen 20 ms ago, handed over just ahead of the clock.
        val before = System.currentTimeMillis()
        frames.onVideoFrameAboutToBeRendered(
            1_233_333L,
            System.nanoTime() - 20_000_000L,
            Format.Builder().build(),
            null,
        )

        val state = states.last()
        val after = System.currentTimeMillis()
        assertEquals("playing", state["status"])
        assertEquals(true, state["isPictureAdvancing"])
        assertEquals(1_033L, state["shownPositionMs"])
        // 20 ms before whenever the frame was converted, which happened
        // between `before` and `after`; a slow runner only widens that span.
        // The 5 ms allow for the monotonic and the wall clock drifting apart.
        val shownAt = state["shownAtEpochMs"] as Long
        assertTrue(
            "went up at $shownAt, expected ${before - 25}..${after - 15}",
            shownAt in (before - 25L)..(after - 15L),
        )
    }

    @Test
    fun `leaves out a frame that cannot be the one on screen`() {
        val (listener, frames, states) = startPictureTest()
        pausePictureTestAt(1_010L)

        frames.renderAt(2_700_000L)
        listener.onIsPlayingChanged(false)

        assertEquals(false, states.last().containsKey("shownPositionMs"))
    }

    @Test
    fun `a paused seek reports the displayed frame when the decoder catches up`() {
        val (_, frames, result) = seekWithSurface(playWhenReady = false)
        pausePictureTestAt(500L)
        val states = mutableListOf<Any>()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        every { sink.success(capture(states)) } just runs
        instance.onListen(null, sink)
        assertEquals(null, (states.last() as Map<*, *>)["shownPositionMs"])

        armSeekFrame()
        frames.renderAt(733_333L)

        assertEquals(533L, (states.last() as Map<*, *>)["shownPositionMs"])
        verify(exactly = 1) { result.success(null) }
    }

    @Test
    fun `a paused seek reports position at timeout and updates when the late frame arrives`() {
        val timeout = slot<Runnable>()
        every { mockHandler.postDelayed(capture(timeout), 500L) } returns true
        val (_, frames, result) = seekWithSurface(playWhenReady = false)
        pausePictureTestAt(200L)
        val states = mutableListOf<Any>()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        every { sink.success(capture(states)) } just runs
        instance.onListen(null, sink)
        assertEquals(200L, (states.last() as Map<*, *>)["positionMs"])

        every { mockPlayer.currentPosition } returns 500L
        timeout.captured.run()

        assertEquals(500L, (states.last() as Map<*, *>)["positionMs"])
        assertEquals(null, (states.last() as Map<*, *>)["shownPositionMs"])
        verify(exactly = 1) { result.success(null) }

        armSeekFrame()
        frames.renderAt(733_333L)

        assertEquals(533L, (states.last() as Map<*, *>)["shownPositionMs"])
        verify(exactly = 1) { result.success(null) }
    }

    // -- rotation --

    @Test
    fun `rotation follows the frame on screen, not the clip read ahead`() {
        every { mockProducer.surface } returns mockSurface
        // Near a clip's end the decoder already reads the next clip, shot in
        // the other orientation.
        every { mockPlayer.videoFormat } returns Format.Builder().setRotationDegrees(90).build()
        instance.enableTextureOutput(mockRegistry)
        val playerListener = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        val (frames, states) = listenForFrames()
        frames.render(null)
        playerListener.captured.onVideoSizeChanged(VideoSize(1080, 1920))

        assertEquals(0, states.last()["rotationDegrees"])

        frames.render(null, rotationDegrees = 90)

        assertEquals(90, states.last()["rotationDegrees"])
    }

    @Test
    fun `a backend that rotates the frames itself sends no rotation`() {
        every { mockProducer.surface } returns mockSurface
        every { mockProducer.handlesCropAndRotation() } returns true
        instance.enableTextureOutput(mockRegistry)
        val playerListener = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        val (frames, states) = listenForFrames()
        playerListener.captured.onVideoSizeChanged(VideoSize(1920, 1080))

        frames.render(null, rotationDegrees = 90)

        assertEquals(0, states.last()["rotationDegrees"])
    }

    // -- frame-effect stage install --

    @Test
    fun `installing frame effects keeps the decoder's layout until the stage draws`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val playerListener = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        val (frames, states) = listenForFrames()
        val listener = playerListener.captured
        listener.onVideoSizeChanged(VideoSize(1080, 1920))
        frames.render(paddedFormat(), rotationDegrees = 90)

        instance.onMethodCall(
            MethodCall("setFrameEffects", mapOf("effects" to listOf(mapOf("id" to "comic")))),
            mockk(relaxed = true),
        )
        // The re-prepare resets the size before the stage has drawn anything.
        listener.onVideoSizeChanged(VideoSize.UNKNOWN)

        // The texture still holds the decoder's sideways, padded buffer.
        assertEquals(90, states.last()["rotationDegrees"])
        assertEquals(paddedCrop, states.last()["textureCrop"])

        listener.onRenderedFirstFrame()

        assertEquals(0, states.last()["rotationDegrees"])
        assertEquals(false, states.last().containsKey("textureCrop"))
        assertEquals(1080, states.last()["videoWidth"])
        assertEquals(1920, states.last()["videoHeight"])
    }

    private fun setFrameEffects(vararg ids: String) = instance.onMethodCall(
        MethodCall("setFrameEffects", mapOf("effects" to ids.map { mapOf("id" to it) })),
        mockk(relaxed = true),
    )

    private fun pause() = instance.onMethodCall(MethodCall("pause", null), mockk(relaxed = true))

    @Test
    fun `a pause right after the frame effects changed redraws the frame once`() {
        var playWhenReady = true
        every { mockPlayer.playWhenReady } answers { playWhenReady }
        every { mockPlayer.pause() } answers { playWhenReady = false }
        every { mockPlayer.currentPosition } returns 500L
        materializePlayer()
        setFrameEffects("comic")
        // Playing, the next frame would show it.
        setFrameEffects()
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        pause()

        verifyOrder {
            mockPlayer.pause()
            mockPlayer.seekTo(0, 499L)
            mockPlayer.seekTo(0, 500L)
        }

        clearMocks(mockPlayer, answers = false, recordedCalls = true)
        pause()

        verify(exactly = 0) { mockPlayer.seekTo(any(), any()) }
    }

    /**
     * Changes the effects while playing, with the frame at 0 µs drawn before
     * the change and the one at 33 000 µs after it, and shows the frame at
     * [shownUs].
     */
    private fun changeFrameEffectsWhilePlaying(
        shownUs: Long,
        completeHistory: Boolean = true,
    ) {
        val effects = slot<List<Effect>>()
        every { mockPlayer.setVideoEffects(capture(effects)) } just runs
        val (frames, _) = listenForFrames()
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.currentPosition } returns 0L
        setFrameEffects("comic")
        val state = effects.captured.filterIsInstance<FrameEffectsGlEffect>().single().state
        state.recordDrawn(0L, state.configVersion)
        setFrameEffects("echo")
        state.publishedConfigVersion = state.configVersion
        state.recordDrawn(33_000L, state.configVersion, completeHistory)
        frames.onVideoFrameAboutToBeRendered(shownUs, 0L, Format.Builder().build(), null)
        every { mockPlayer.currentPosition } returns 500L
        every { mockPlayer.playWhenReady } returns false
        clearMocks(mockPlayer, answers = false, recordedCalls = true)
    }

    @Test
    fun `a pause leaves a frame alone that already shows the changed effects`() {
        changeFrameEffectsWhilePlaying(shownUs = 33_000L, completeHistory = true)

        pause()

        verify(exactly = 1) { mockPlayer.pause() }
        verify(exactly = 0) { mockPlayer.seekTo(any(), any()) }
        assertEquals(0 to 0L, instance.frameEffectsSeekTargetForTesting)
    }

    @Test
    fun `a pause decodes earlier frames without an immediate redraw when the changed effects lacked history`() {
        changeFrameEffectsWhilePlaying(shownUs = 33_000L, completeHistory = false)

        pause()

        verify(exactly = 1) { mockPlayer.pause() }
        verify(exactly = 0) { mockPlayer.seekTo(any(), any()) }
        assertEquals(0 to 500L, instance.frameEffectsSeekTargetForTesting)
    }

    @Test
    fun `a pause redraws the old effects while the changed ones are drawn but not shown yet`() {
        changeFrameEffectsWhilePlaying(shownUs = 0L)

        pause()

        verify(exactly = 2) { mockPlayer.seekTo(any(), any()) }
        assertEquals(0 to 500L, instance.frameEffectsSeekTargetForTesting)
    }

    @Test
    fun `MEDIA_ITEM_TRANSITION_REASON_AUTO forces surface detach then reattach`() {
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val listener = capturePlayerListener()

        listener.onMediaItemTransition(null, Player.MEDIA_ITEM_TRANSITION_REASON_AUTO)

        verifyOrder {
            mockPlayer.setVideoSurface(null)
            mockPlayer.setVideoSurface(mockSurface)
        }
    }

    @Test
    fun `MEDIA_ITEM_TRANSITION_REASON_AUTO is skipped when surface is not yet attached`() {
        // Surface null during enableTextureOutput → needsSurface = true.
        every { mockProducer.surface } returns null
        instance.enableTextureOutput(mockRegistry)
        every { mockProducer.surface } returns mockSurface
        val listener = capturePlayerListener()
        // ensurePlayer attached the surface (needsSurface = false). Force the flag
        // back to true by calling onSurfaceCleanup to simulate a surface loss before
        // the auto-transition fires.
        instance.onSurfaceCleanup()
        // Clear calls recorded during setup so the assertion only covers the
        // onMediaItemTransition invocation below.
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        listener.onMediaItemTransition(null, Player.MEDIA_ITEM_TRANSITION_REASON_PLAYLIST_CHANGED)

        verify(exactly = 0) { mockPlayer.setVideoSurface(any()) }
    }

    // -- setClips async completion contract --

    private fun setClipsCall(uri: String = "file:///tmp/a.mp4"): MethodCall =
        MethodCall(
            "setClips",
            mapOf(
                "clips" to listOf(
                    mapOf("uri" to uri, "startMs" to 0, "endMs" to 1000),
                ),
            ),
        )

    @Test
    fun `resetForReuse clears the old frame and reports the new source epoch`() {
        val listener = capturePlayerListener()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        val state = slot<Any>()
        every { sink.success(capture(state)) } just runs
        instance.onListen(null, sink)

        fun load(epoch: Int) {
            val clip = mapOf("uri" to "file:///tmp/$epoch.mp4", "startMs" to 0, "endMs" to 1000)
            val args = mapOf("clips" to listOf(clip), "sourceEpoch" to epoch)
            instance.onMethodCall(MethodCall("setClips", args), mockk(relaxed = true))
            listener.onPlaybackStateChanged(Player.STATE_READY)
        }

        load(1)
        listener.onRenderedFirstFrame()
        val first = state.captured as Map<*, *>
        assertEquals(1, first["sourceEpoch"])
        assertEquals(true, first["isFirstFrameRendered"])

        instance.onMethodCall(MethodCall("resetForReuse", null), mockk(relaxed = true))
        verify { mockPlayer.clearMediaItems() }
        load(2)
        val next = state.captured as Map<*, *>
        assertEquals(2, next["sourceEpoch"])
        assertEquals(false, next["isFirstFrameRendered"])

        listener.onRenderedFirstFrame()
        val rendered = state.captured as Map<*, *>
        assertEquals(2, rendered["sourceEpoch"])
        assertEquals(true, rendered["isFirstFrameRendered"])
    }

    @Test
    fun `setClips keeps a clip above 100 percent at full player volume`() {
        capturePlayerListener()

        instance.onMethodCall(
            MethodCall(
                "setClips",
                mapOf(
                    "clips" to listOf(
                        mapOf(
                            "uri" to "file:///tmp/a.mp4",
                            "startMs" to 0,
                            "endMs" to 1000,
                            "volume" to 2.5,
                        ),
                    ),
                ),
            ),
            mockk(relaxed = true),
        )

        // ExoPlayer caps its volume at 1; the rest is the session boost's.
        verify { mockPlayer.volume = 1f }
        verify(exactly = 0) { mockPlayer.volume = 2.5f }
    }

    @Test
    fun `setClipVolumes applies a matching list without reloading the clips`() {
        capturePlayerListener()
        instance.onMethodCall(setClipsCall(), mockk(relaxed = true))

        instance.onMethodCall(
            MethodCall("setClipVolumes", mapOf("volumes" to listOf(0.5))),
            mockk(relaxed = true),
        )
        instance.onMethodCall(
            MethodCall("setClipVolumes", mapOf("volumes" to listOf(0.25, 0.25))),
            mockk(relaxed = true),
        )

        verify { mockPlayer.volume = 0.5f }
        // A list for another composition is ignored.
        verify(exactly = 0) { mockPlayer.volume = 0.25f }
        verify(exactly = 1) { mockPlayer.setMediaItems(any(), any(), any()) }
    }

    @Test
    fun `setClips holds Dart result until STATE_READY then completes with success`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)

        instance.onMethodCall(setClipsCall(), result)

        // Result must NOT have completed yet — STATE_READY hasn't fired.
        verify(exactly = 0) { result.success(any()) }
        verify(exactly = 0) { result.error(any(), any(), any()) }

        listener.onPlaybackStateChanged(Player.STATE_READY)

        verify(exactly = 1) { result.success(null) }
    }

    @Test
    fun `setClips timeout completes pending result with NOT_READY error`() {
        capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        val scheduled = slot<Runnable>()
        every {
            mockHandler.postDelayed(capture(scheduled), 10_000L)
        } returns true

        instance.onMethodCall(setClipsCall(), result)

        scheduled.captured.run()

        verify(exactly = 1) {
            result.error(
                "NOT_READY",
                "setClips timed out before player reached STATE_READY",
                null,
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    /**
     * Installs a [DivineVideoPlayerLog] sink around [action] and returns the
     * `(level, message)` of the unrequested-stop line it emitted, or null.
     */
    private fun captureUnrequestedStopLog(action: () -> Unit): Pair<String, String>? {
        val entries = mutableListOf<Pair<String, String>>()
        DivineVideoPlayerLog.sink = { level, message, _ -> entries.add(level to message) }
        try {
            action()
        } finally {
            DivineVideoPlayerLog.sink = null
        }
        return entries.lastOrNull {
            it.second.contains("stopped playing while still requested to play")
        }
    }

    @Test
    fun `reportUnrequestedStop stays at debug for a requested stop (STATE_IDLE)`() {
        val listener = capturePlayerListener()
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.playbackState } returns Player.STATE_IDLE

        val entry = captureUnrequestedStopLog { listener.onIsPlayingChanged(false) }

        // A requested stop() (Dart, Activity detach, or a fatal error) lands
        // in STATE_IDLE with playWhenReady still set — not the "stopped for no
        // reason we asked for" the info line is reserved for.
        assertEquals("debug", entry?.first)
    }

    @Test
    fun `reportUnrequestedStop reports a genuine mid-play stall at info`() {
        val listener = capturePlayerListener()
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING

        val entry = captureUnrequestedStopLog { listener.onIsPlayingChanged(false) }

        // Buffering with no seek in flight is the anomaly the info line exists
        // to surface — the STATE_IDLE guard must not silence this.
        assertEquals("info", entry?.first)
    }

    @Test
    fun `onPlayerError completes pending setClips result with error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        val error = mockk<PlaybackException>(relaxed = true)
        every { error.message } returns "boom"
        listener.onPlayerError(error)

        verify(exactly = 1) {
            result.error("PLAYER_ERROR", "boom", mapOf("errorCode" to "unknown"))
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps pending HTTP 401 setClips failure to auth_required`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall("https://example.com/protected.mp4"), result)

        listener.onPlayerError(httpStatusError(401))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "HTTP 401",
                mapOf("errorCode" to "auth_required"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps pending HTTP 403 setClips failure to forbidden`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall("https://example.com/protected.mp4"), result)

        listener.onPlayerError(httpStatusError(403))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "HTTP 403",
                mapOf("errorCode" to "forbidden"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError distinguishes HTTP 503 from origin configuration failures`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall("https://example.com/canary.mp4"), result)

        listener.onPlayerError(httpStatusError(503))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "HTTP 503",
                mapOf("errorCode" to "service_unavailable"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps pending HTTP 404 setClips failure to not_found`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall("https://example.com/protected.mp4"), result)

        listener.onPlayerError(httpStatusError(404))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "HTTP 404",
                mapOf("errorCode" to "not_found"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError keeps other 4xx failures on http_client_error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall("https://example.com/protected.mp4"), result)

        listener.onPlayerError(httpStatusError(410))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "HTTP 410",
                mapOf("errorCode" to "http_client_error"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    /**
     * Builds a real [PlaybackException] carrying [ERROR_CODE_DECODER_INIT_FAILED]
     * — the `errorCode` is a public field mockk can't stub, so a genuine
     * instance is needed. Its public constructor reads `Clock.DEFAULT`
     * (→ `android.os.SystemClock`), unmocked on the plain-JVM test runtime, so
     * that static is stubbed only for construction.
     */
    private fun decoderInitError(message: String = "decoder boom"): PlaybackException {
        mockkStatic(SystemClock::class)
        every { SystemClock.elapsedRealtime() } returns 0L
        return PlaybackException(
            message,
            null,
            PlaybackException.ERROR_CODE_DECODER_INIT_FAILED,
        ).also { unmockkStatic(SystemClock::class) }
    }

    private fun playbackError(message: String, errorCode: Int): PlaybackException {
        mockkStatic(SystemClock::class)
        every { SystemClock.elapsedRealtime() } returns 0L
        return PlaybackException(message, null, errorCode)
            .also { unmockkStatic(SystemClock::class) }
    }

    private fun httpStatusError(status: Int): PlaybackException {
        mockkStatic(SystemClock::class)
        mockkStatic(Uri::class)
        every { SystemClock.elapsedRealtime() } returns 0L
        every { Uri.parse("https://example.com/protected.mp4") } returns mockk(relaxed = true)
        try {
            val cause = HttpDataSource.InvalidResponseCodeException(
                status,
                "HTTP $status",
                IOException("HTTP $status"),
                emptyMap(),
                DataSpec(Uri.parse("https://example.com/protected.mp4")),
                ByteArray(0),
            )
            return PlaybackException(
                "HTTP $status",
                cause,
                PlaybackException.ERROR_CODE_IO_BAD_HTTP_STATUS,
            )
        } finally {
            unmockkStatic(Uri::class)
            unmockkStatic(SystemClock::class)
        }
    }

    @Test
    fun `onPlayerError maps residual IO failures to io_error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        listener.onPlayerError(playbackError("IO unspecified", 2000))

        verify(exactly = 1) {
            result.error("PLAYER_ERROR", "IO unspecified", mapOf("errorCode" to "io_error"))
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps residual cleartext IO failures to io_error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        listener.onPlayerError(playbackError("Cleartext not permitted", 2007))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "Cleartext not permitted",
                mapOf("errorCode" to "io_error"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps residual read-position IO failures to io_error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        listener.onPlayerError(playbackError("Read position out of range", 2008))

        verify(exactly = 1) {
            result.error(
                "PLAYER_ERROR",
                "Read position out of range",
                mapOf("errorCode" to "io_error"),
            )
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError maps renderer failures to decoder_error`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        listener.onPlayerError(playbackError("Renderer failed", 5000))

        verify(exactly = 1) {
            result.error("PLAYER_ERROR", "Renderer failed", mapOf("errorCode" to "decoder_error"))
        }
        verify(exactly = 0) { result.success(any()) }
    }

    @Test
    fun `onPlayerError re-prepares after a decoder init failure instead of failing the pending result`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)
        // Drop the prepare() that setClips itself issued.
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        val scheduled = slot<Runnable>()
        every { mockHandler.postDelayed(capture(scheduled), 350L) } returns true

        listener.onPlayerError(decoderInitError())

        // The pending result stays open for the retry; a delayed re-prepare is queued.
        verify(exactly = 0) { result.error(any(), any(), any()) }
        verify(exactly = 1) { mockHandler.postDelayed(any(), 350L) }

        // Running the queued task re-prepares the same player.
        scheduled.captured.run()
        verify(exactly = 1) { mockPlayer.prepare() }
    }

    @Test
    fun `Bunny errors leave clip identity and exception text out of support logs`() {
        val listener = capturePlayerListener()
        val source = "https://media-bunny.divine.video/${"f".repeat(64)}/720p.mp4"
        val uri = mockk<Uri>()
        every { uri.host } returns "media-bunny.divine.video"
        every { uri.toString() } returns source
        every { mockPlayer.currentMediaItem } returns MediaItem.fromUri(uri)
        mockkObject(DivineVideoPlayerLog)
        try {
            val message = slot<String>()
            every {
                DivineVideoPlayerLog.error(capture(message), name = "DivineVideoPlayer.Playback")
            } just runs
            listener.onPlayerError(
                PlaybackException(
                    "Network error at $source",
                    null,
                    PlaybackException.ERROR_CODE_IO_NETWORK_CONNECTION_TIMEOUT,
                ),
            )

            assertTrue(message.captured.contains("provider=Bunny"))
            assertTrue(message.captured.contains("code=timeout"))
            assertEquals(false, message.captured.contains(source))
            assertEquals(false, message.captured.contains("Network error at"))
        } finally {
            unmockkObject(DivineVideoPlayerLog)
        }
    }

    @Test
    fun `onPlayerError fails the pending result after exhausting decoder retries`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        // The first two errors each queue a re-prepare (MAX_DECODER_RETRIES = 2).
        listener.onPlayerError(decoderInitError())
        listener.onPlayerError(decoderInitError())
        verify(exactly = 0) { result.error(any(), any(), any()) }
        verify(exactly = 2) { mockHandler.postDelayed(any(), 350L) }

        // The third gives up and surfaces the error to Dart.
        listener.onPlayerError(decoderInitError("final boom"))
        verify(exactly = 1) {
            result.error("PLAYER_ERROR", "final boom", mapOf("errorCode" to "decoder_error"))
        }
    }

    @Test
    fun `setClips restores the decoder retry budget after exhaustion`() {
        val listener = capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        // Exhaust the budget without ever rendering a frame.
        listener.onPlayerError(decoderInitError())
        listener.onPlayerError(decoderInitError())
        listener.onPlayerError(decoderInitError("gave up"))
        verify(exactly = 1) {
            result.error("PLAYER_ERROR", "gave up", mapOf("errorCode" to "decoder_error"))
        }

        // A new clip load gets the full budget: the next decoder error is
        // retried instead of immediately failing the new pending result.
        val nextResult = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), nextResult)
        listener.onPlayerError(decoderInitError())

        verify(exactly = 0) { nextResult.error(any(), any(), any()) }
        verify(exactly = 3) { mockHandler.postDelayed(any(), 350L) }
    }

    @Test
    fun `superseding setClips cancels a pending decoder retry`() {
        val listener = capturePlayerListener()
        instance.onMethodCall(
            setClipsCall("file:///tmp/a.mp4"),
            mockk(relaxed = true),
        )
        clearMocks(mockHandler, answers = false, recordedCalls = true)

        val scheduled = slot<Runnable>()
        every { mockHandler.postDelayed(capture(scheduled), 350L) } returns true
        listener.onPlayerError(decoderInitError())

        instance.onMethodCall(
            setClipsCall("file:///tmp/b.mp4"),
            mockk(relaxed = true),
        )

        verify { mockHandler.removeCallbacks(scheduled.captured) }
    }

    @Test
    fun `stopForActivityDetach cancels a pending decoder retry before clearing the surface`() {
        val listener = capturePlayerListener()
        instance.onMethodCall(
            setClipsCall("file:///tmp/a.mp4"),
            mockk(relaxed = true),
        )
        clearMocks(mockHandler, mockPlayer, answers = false, recordedCalls = true)

        val scheduled = slot<Runnable>()
        every { mockHandler.postDelayed(capture(scheduled), 350L) } returns true
        listener.onPlayerError(decoderInitError())

        instance.stopForActivityDetach()

        verifyOrder {
            mockHandler.removeCallbacks(scheduled.captured)
            mockPlayer.stop()
            mockPlayer.clearVideoSurface()
        }
    }

    @Test
    fun `superseding setClips completes the previous result with CANCELLED`() {
        capturePlayerListener()
        val first = mockk<MethodChannel.Result>(relaxed = true)
        val second = mockk<MethodChannel.Result>(relaxed = true)

        instance.onMethodCall(setClipsCall("file:///tmp/a.mp4"), first)
        instance.onMethodCall(setClipsCall("file:///tmp/b.mp4"), second)

        verify(exactly = 1) {
            first.error("CANCELLED", "Superseded by newer setClips call", null)
        }
        verify(exactly = 0) { first.success(any()) }
        verify(exactly = 0) { second.success(any()) }
    }

    @Test
    fun `dispose completes pending setClips result so Dart is not left hanging`() {
        capturePlayerListener()
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(setClipsCall(), result)

        instance.dispose()

        verify(exactly = 1) { result.success(null) }
    }

    // -- seekTo per-clip speed --

    /**
     * Regression test for the seek-backward speed bug:
     * Clip 0 at 3× (source 3 s → 1 s on the timeline),
     * clip 1 at 0.25× (source 4 s → 16 s on the timeline).
     *
     * After setClips the player is at clip 0.  When the user seeks to a
     * position inside clip 0 the player must apply clip 0's speed (3×),
     * NOT whatever speed was last active before the seek.
     */
    @Test
    fun `seekTo applies the target clip speed so seeking backward from slow clip restores fast clip speed`() {
        capturePlayerListener()

        // Clip 0: 3 s source at 3× → 1 000 ms of playback timeline (offset 0..1000).
        // Clip 1: 4 s source at 0.25× → 16 000 ms of playback timeline (offset 1000..17000).
        instance.onMethodCall(
            MethodCall(
                "setClips",
                mapOf(
                    "clips" to listOf(
                        mapOf(
                            "uri" to "file:///a.mp4",
                            "startMs" to 0,
                            "endMs" to 3000,
                            "playbackSpeed" to 3.0,
                        ),
                        mapOf(
                            "uri" to "file:///b.mp4",
                            "startMs" to 0,
                            "endMs" to 4000,
                            "playbackSpeed" to 0.25,
                        ),
                    ),
                ),
            ),
            mockk(relaxed = true),
        )

        // Discard calls made by setClips so only the seekTo invocation is verified.
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        // Seek to global 500 ms → resolves to clip 0 (offset range 0–1000 ms).
        instance.onMethodCall(
            MethodCall("seekTo", mapOf("positionMs" to 500)),
            mockk(relaxed = true),
        )

        // Clip 0's speed (3×) must be applied.
        verify { mockPlayer.setPlaybackParameters(PlaybackParameters(3.0f)) }
        // Clip 1's speed must NOT be applied.
        verify(exactly = 0) { mockPlayer.setPlaybackParameters(PlaybackParameters(0.25f)) }
    }

    // -- seekTo completion contract --

    private lateinit var seekFrameArm: io.mockk.CapturingSlot<PlayerMessage.Target>

    /** Attaches a surface, materializes the player and sends one seek. */
    private fun seekWithSurface(
        playWhenReady: Boolean,
    ): Triple<Player.Listener, VideoFrameMetadataListener, MethodChannel.Result> {
        every { mockHandler.post(any()) } answers {
            firstArg<Runnable>().run()
            true
        }
        every { mockProducer.surface } returns mockSurface
        instance.enableTextureOutput(mockRegistry)
        val playerListener = slot<Player.Listener>()
        val frameListener = slot<VideoFrameMetadataListener>()
        val arm = slot<PlayerMessage.Target>()
        val message = mockk<PlayerMessage>(relaxed = true)
        every { mockPlayer.createMessage(capture(arm)) } returns message
        every { message.send() } returns message
        seekFrameArm = arm
        every { mockPlayer.addListener(capture(playerListener)) } just runs
        every { mockPlayer.setVideoFrameMetadataListener(capture(frameListener)) } just runs
        materializePlayer()
        every { mockPlayer.playWhenReady } returns playWhenReady
        every { mockPlayer.playbackState } returns Player.STATE_READY
        val result = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(MethodCall("seekTo", mapOf("positionMs" to 500)), result)
        return Triple(playerListener.captured, frameListener.captured, result)
    }

    private fun renderFrame(listener: VideoFrameMetadataListener) {
        listener.onVideoFrameAboutToBeRendered(0L, 0L, mockk(relaxed = true), null)
    }

    /** Runs the playback-thread message queued after seekTo. */
    private fun armSeekFrame() {
        seekFrameArm.captured.handleMessage(0, null)
    }

    /**
     * Paused, STATE_READY arrives before a clip's last frames leave the decoder.
     * Completing there let a scrub's next seek flush them before they showed.
     */
    @Test
    fun `paused seekTo completes once its frame renders, not on STATE_READY`() {
        val (listener, frames, result) = seekWithSurface(playWhenReady = false)

        listener.onPlaybackStateChanged(Player.STATE_READY)
        verify(exactly = 0) { result.success(any()) }

        listener.onRenderedFirstFrame()
        verify(exactly = 0) { result.success(any()) }

        renderFrame(frames)
        verify(exactly = 0) { result.success(any()) }

        armSeekFrame()
        renderFrame(frames)
        verify(exactly = 1) { result.success(null) }
    }

    @Test
    fun `paused seekTo whose frame renders first completes on STATE_READY`() {
        val (listener, frames, result) = seekWithSurface(playWhenReady = false)
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING

        armSeekFrame()
        renderFrame(frames)
        verify(exactly = 0) { result.success(any()) }

        every { mockPlayer.playbackState } returns Player.STATE_READY
        listener.onPlaybackStateChanged(Player.STATE_READY)

        verify(exactly = 1) { result.success(null) }

        clearMocks(mockHandler, answers = false, recordedCalls = true)
        renderFrame(frames)
        verify(exactly = 0) { mockHandler.post(any()) }
    }
    @Test
    fun `later paused seekTo completes on the next frame, not onRenderedFirstFrame`() {
        val (listener, frames, first) = seekWithSurface(playWhenReady = false)
        armSeekFrame()
        renderFrame(frames)
        verify(exactly = 1) { first.success(null) }

        val second = mockk<MethodChannel.Result>(relaxed = true)
        instance.onMethodCall(MethodCall("seekTo", mapOf("positionMs" to 800)), second)

        listener.onPlaybackStateChanged(Player.STATE_READY)
        listener.onRenderedFirstFrame()
        renderFrame(frames)
        verify(exactly = 0) { second.success(any()) }

        armSeekFrame()
        renderFrame(frames)
        verify(exactly = 1) { second.success(null) }
    }

    @Test
    fun `seekTo during playback completes on STATE_READY`() {
        val (listener, frames, result) = seekWithSurface(playWhenReady = true)

        listener.onPlaybackStateChanged(Player.STATE_READY)

        verify(exactly = 1) { result.success(null) }

        clearMocks(mockHandler, answers = false, recordedCalls = true)
        renderFrame(frames)
        verify(exactly = 0) { mockHandler.post(any()) }
    }

    // -- common-track-end clamp resolution --

    private fun loopingCall(looping: Boolean): MethodCall =
        MethodCall("setLooping", mapOf("looping" to looping))

    private fun twoClipSetClipsCall(): MethodCall =
        MethodCall(
            "setClips",
            mapOf(
                "clips" to listOf(
                    mapOf("uri" to "file:///tmp/a.mp4", "startMs" to 0, "endMs" to 1000),
                    mapOf("uri" to "file:///tmp/b.mp4", "startMs" to 0, "endMs" to 1000),
                ),
            ),
        )

    @Test
    fun `a clip list that grows leaves single-clip repeat behind`() {
        instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

        verify { mockPlayer.repeatMode = Player.REPEAT_MODE_ONE }

        // The editor swaps its clip list without calling setLooping again — a
        // split turns one clip into two. A repeat mode left on the single-clip
        // setting would repeat the first clip forever instead of walking the
        // timeline.
        instance.onMethodCall(twoClipSetClipsCall(), mockk(relaxed = true))

        verify { mockPlayer.repeatMode = Player.REPEAT_MODE_ALL }
    }

    // -- HLS loops by seeking back --

    /**
     * Imported videos publish only an HLS playlist on a third-party host,
     * without codecs, with segments longer than the 7 s the feed plays.
     */
    private fun hlsSetClipsCall(): MethodCall =
        setClipsCall("https://media.example.com/video.m3u8")

    @Test
    fun `a looping HLS clip is not repeated by the player`() {
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

        // Under a repeat mode ExoPlayer prepares laps ahead without bound,
        // each downloading a segment outside the load control's budget, until
        // the Java heap runs out.
        verify(exactly = 0) { mockPlayer.repeatMode = Player.REPEAT_MODE_ONE }
        verify { mockPlayer.repeatMode = Player.REPEAT_MODE_OFF }
    }

    @Test
    fun `an HLS clip loaded after looping was turned on is not repeated by the player`() {
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        clearMocks(mockPlayer, answers = false, recordedCalls = true)

        // The feed turns looping on before it loads the clip.
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))

        verify(exactly = 0) { mockPlayer.repeatMode = Player.REPEAT_MODE_ONE }
        verify { mockPlayer.repeatMode = Player.REPEAT_MODE_OFF }
    }

    @Test
    fun `a looping Divine-hosted HLS clip keeps the player's repeat`() {
        val hash = "a".repeat(64)
        instance.onMethodCall(
            setClipsCall("https://media.divine.video/$hash/hls/master.m3u8"),
            mockk(relaxed = true),
        )
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

        // Divine's playlists declare their codecs, so their laps are prepared
        // without a download; seeking back would cost a visible stall.
        verify { mockPlayer.repeatMode = Player.REPEAT_MODE_ONE }
    }

    @Test
    fun `a host that only resembles a Divine host does not keep the repeat`() {
        // Matching on a substring or a bare suffix would let these through,
        // and a third-party playlist under a repeat mode runs the heap out.
        for (uri in listOf(
            "https://media.divine.video.example.com/a/hls/master.m3u8",
            "https://evildivine.video/a/hls/master.m3u8",
        )) {
            clearMocks(mockPlayer, answers = false, recordedCalls = true)
            instance.onMethodCall(setClipsCall(uri), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            verify(exactly = 0) { mockPlayer.repeatMode = Player.REPEAT_MODE_ONE }
        }
    }

    @Test
    fun `a looping HLS clip starts its next lap from the beginning when it ends`() {
        val listener = capturePlayerListener()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        val states = mutableListOf<Any>()
        every { sink.success(capture(states)) } just runs
        instance.onListen(null, sink)
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        every { mockPlayer.playerError } returns null
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.playbackState } returns Player.STATE_ENDED
        states.clear()

        listener.onPlaybackStateChanged(Player.STATE_ENDED)
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING
        listener.onPlaybackStateChanged(Player.STATE_BUFFERING)
        every { mockPlayer.playbackState } returns Player.STATE_READY
        listener.onPlaybackStateChanged(Player.STATE_READY)

        verify { mockPlayer.seekTo(0, 0L) }
        val updates = states.filterIsInstance<Map<*, *>>()
        // Keep the normal buffering status and mark only the natural restart.
        assertEquals(listOf("buffering", "buffering", "playing"), updates.map { it["status"] })
        assertEquals(listOf(true, null, null), updates.map { it["didCompleteLoop"] })
    }

    @Test
    fun `seeking to the end of an HLS clip does not report a completed lap`() {
        val listener = capturePlayerListener()
        val completions = mutableListOf<Any>()
        val sink = mockk<EventChannel.EventSink>(relaxed = true)
        every { sink.success(capture(completions)) } just runs
        instance.onListen(null, sink)
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.playbackState } returns Player.STATE_READY
        instance.onMethodCall(
            MethodCall("seekTo", mapOf("positionMs" to 6000)),
            mockk(relaxed = true),
        )
        every { mockPlayer.playbackState } returns Player.STATE_ENDED

        listener.onPlaybackStateChanged(Player.STATE_ENDED)
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING
        listener.onPlaybackStateChanged(Player.STATE_BUFFERING)

        assertEquals(
            emptyList<Map<*, *>>(),
            completions.filterIsInstance<Map<*, *>>().filter { it["didCompleteLoop"] == true },
        )
    }

    @Test
    fun `an HLS lap restarted after a seek fades in from its start`() {
        val listener = capturePlayerListener()
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        every { mockPlayer.playbackState } returns Player.STATE_READY
        instance.onMethodCall(
            MethodCall("seekTo", mapOf("positionMs" to 3000)),
            mockk(relaxed = true),
        )
        every { mockPlayer.playbackState } returns Player.STATE_ENDED

        listener.onPlaybackStateChanged(Player.STATE_ENDED)

        // The restart is a seek, not a stream change, so nothing else retires
        // the offset the earlier seek left; the next lap would start past its
        // fade-in.
        assertEquals(0L, instance.declickStreamStartUsForTesting)
    }

    @Test
    fun `the pause while an HLS lap restarts is not reported as a stall`() {
        val listener = capturePlayerListener()
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        every { mockPlayer.playWhenReady } returns true
        listener.onPlaybackStateChanged(Player.STATE_ENDED)
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING

        val entry = captureUnrequestedStopLog { listener.onIsPlayingChanged(false) }

        // The seek back is ours; the info line is for stops nobody asked for.
        assertEquals("debug", entry?.first)
    }

    @Test
    fun `a stall after an HLS lap has restarted is still reported`() {
        val listener = capturePlayerListener()
        instance.onMethodCall(hlsSetClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        every { mockPlayer.playWhenReady } returns true
        listener.onPlaybackStateChanged(Player.STATE_ENDED)
        listener.onPlaybackStateChanged(Player.STATE_READY)
        every { mockPlayer.playbackState } returns Player.STATE_BUFFERING

        val entry = captureUnrequestedStopLog { listener.onIsPlayingChanged(false) }

        // Once the restarted lap is ready, a stop is no longer ours. The
        // player is pooled, so a flag left set would hide every later stall.
        assertEquals("info", entry?.first)
    }

    /**
     * Records the audio-renderer selections the instance makes, newest last.
     *
     * `true` means the player's own audio was switched off in favour of the
     * private loop track.
     */
    private fun captureAudioTrackDisables(): List<Boolean> {
        val params = mockk<TrackSelectionParameters>(relaxed = true)
        val builder = mockk<TrackSelectionParameters.Builder>(relaxed = true)
        val disabled = mutableListOf<Boolean>()
        every { mockPlayer.trackSelectionParameters } returns params
        every { params.buildUpon() } returns builder
        every { builder.build() } returns params
        every {
            builder.setTrackTypeDisabled(C.TRACK_TYPE_AUDIO, capture(disabled))
        } returns builder
        return disabled
    }

    /**
     * Has the player present a single clip of [durationMs], through both the
     * rounded [ExoPlayer.getDuration] and the timeline the loop is cut from.
     */
    private fun presentDuration(
        durationMs: Long,
        durationUs: Long = durationMs * 1000L,
        startUs: Long = 0L,
    ) {
        every { mockPlayer.duration } returns durationMs
        every { mockPlayer.currentTimeline } returns SinglePeriodTimeline(
            /* periodDurationUs = */ startUs + durationUs,
            /* windowDurationUs = */ durationUs,
            /* windowPositionInPeriodUs = */ startUs,
            /* windowDefaultStartPositionUs = */ 0L,
            /* isSeekable = */ true,
            /* isDynamic = */ false,
            /* useLiveConfiguration = */ false,
            /* manifest = */ null,
            /* mediaItem = */ MediaItem.EMPTY,
        )
    }

    @Test
    fun `a clip whose audio will not decode keeps the player's audio`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            val disabled = captureAudioTrackDisables()

            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
            capturePostedRunnables().forEach { it.run() }

            // The renderer is never switched off ahead of a loop, so a decode
            // that yields nothing leaves the video with the sound it had.
            assertEquals(false, disabled.contains(true))
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a lap longer than a loop is built for keeps the player's audio`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            // A 30-minute recording opened in the editor: held as a loop, its
            // lap took 347 MB and the app with it (#10198).
            presentDuration(1_810_000L)
            val disabled = captureAudioTrackDisables()

            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            verify(exactly = 0) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }
            assertEquals(false, disabled.contains(true))
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a fresh clip list waits for its own timeline before cutting the audio`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            // A reused player still holds the outgoing item while the new clips
            // are applied, so its duration describes that one.
            presentDuration(3_000L)
            captureAudioTrackDisables()
            val listener = capturePlayerListener()

            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))

            // Cutting to that duration here would loop the incoming video's
            // sound at the previous video's length, drifting a little further
            // from the picture every lap.
            verify(exactly = 0) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }

            listener.onPlaybackStateChanged(Player.STATE_READY)

            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `the loop decode waits until the player has the whole clip buffered`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            every { mockPlayer.bufferedPosition } returns 1_200L
            captureAudioTrackDisables()
            val listener = capturePlayerListener()

            instance.onMethodCall(setClipsCall("https://cdn.example/clip.mp4"), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // The decode reads through the player's cache, and the range the
            // player is still downloading is locked there: a reader would sit
            // on it, on the one thread every player's metadata reads share.
            verify(exactly = 0) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }

            // The player pauses loading every megabyte to ask whether to go
            // on; that boundary is not the end of the clip.
            listener.onIsLoadingChanged(false)
            verify(exactly = 0) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }

            every { mockPlayer.bufferedPosition } returns 3_000L
            listener.onIsLoadingChanged(false)

            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), 3_000_000L, any(), any(), retainDecoded = any()) }

            // A later load — the next lap's period, a seek — is not a
            // reason to decode again.
            listener.onIsLoadingChanged(true)
            listener.onIsLoadingChanged(false)

            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `an authenticated remote clip does not wait on buffering to decode loop audio`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            every { mockPlayer.bufferedPosition } returns 1_200L
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(
                setClipsWithHeaders(
                    "https://cdn.example/gated.mp4",
                    mapOf("Authorization" to "Bearer test-token"),
                ),
                mockk(relaxed = true),
            )
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // Authenticated bytes bypass the cache, so waiting for the player
            // to finish would only delay a second download.
            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), 3_000_000L, any(), any(), retainDecoded = any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a local clip's loop decode does not wait on buffering`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            every { mockPlayer.bufferedPosition } returns 0L
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(setClipsCall("file:///tmp/a.mp4"), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // There is no download to wait for; the file is on the device.
            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), 3_000_000L, any(), any(), retainDecoded = any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `the loop decode reads a remote clip through the player's data source`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val factories = mutableListOf<DataSource.Factory?>()
            every {
                ClipAudioLoopTrack.create(any(), any(), any(), any(), captureNullable(factories), retainDecoded = any())
            } returns null
            presentDuration(3_000L)
            every { mockPlayer.bufferedPosition } returns 3_000L
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(setClipsCall("https://cdn.example/clip.mp4"), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // Without it the extractor opens the URL with its own HTTP stack
            // and downloads the clip the player already holds in its cache.
            assertEquals(1, factories.size)
            assertEquals(true, factories.single() != null)
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `the loop decode of an authenticated clip carries its headers`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        mockkObject(VideoCache)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            val headerFns = mutableListOf<(Uri) -> Map<String, String>>()
            every { VideoCache.dataSourceFactory(any(), any(), any()) } answers {
                headerFns += thirdArg<(Uri) -> Map<String, String>>()
                DataSource.Factory { mockk(relaxed = true) }
            }
            presentDuration(3_000L)
            every { mockPlayer.bufferedPosition } returns 1_200L
            captureAudioTrackDisables()
            capturePlayerListener()

            val headers = mapOf("Authorization" to "Bearer test-token")
            instance.onMethodCall(
                setClipsWithHeaders("https://cdn.example/gated.mp4", headers),
                mockk(relaxed = true),
            )
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // Without the token the range request is rejected and the loop
            // track silently falls back to the renderer's audio.
            assertEquals(1, headerFns.size)
            assertEquals(headers, headerFns.single()(mockk(relaxed = true)))
        } finally {
            unmockkObject(VideoCache)
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `an off-speed player keeps its own audio`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            val disabled = captureAudioTrackDisables()

            instance.onMethodCall(
                MethodCall("setPlaybackSpeed", mapOf("speed" to 2.0)),
                mockk(relaxed = true),
            )
            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // A static track plays the recording at its own rate, so it would
            // drift away from a picture running at twice the speed.
            verify(exactly = 0) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) }
            assertEquals(false, disabled.contains(true))
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    /**
     * Brings a looping single clip up with [loop] installed as its private
     * audio path, and hands back the player listener the instance registered.
     */
    private fun installLoopTrack(loop: ClipAudioLoopTrack): Player.Listener {
        every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns loop
        presentDuration(3_000L)
        captureAudioTrackDisables()
        val listener = capturePlayerListener()

        instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
        instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        capturePostedRunnables().forEach { it.run() }
        return listener
    }

    @Test
    fun `a pause the player makes by itself pauses the loop track too`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val listener = installLoopTrack(loop)
            every { mockPlayer.currentPosition } returns 1_250L
            every { mockPlayer.volume } returns 0.5f

            // Backgrounding, a buffering stall and an Activity detach all stop
            // the player without a `pause` from Dart. The track has to follow,
            // or it keeps sounding over a still picture.
            listener.onIsPlayingChanged(false)

            verify(exactly = 1) { loop.pause() }

            // And it picks up from where the picture now is, at the player's
            // own volume, when playback resumes.
            listener.onIsPlayingChanged(true)

            verify(exactly = 1) { loop.play(1_250_000L, 0.5f) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `stopForActivityDetach releases the loop track`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            installLoopTrack(loop)

            // Nothing resumes after a detach, so the AudioTrack is freed here
            // rather than kept until dispose.
            instance.stopForActivityDetach()

            verify(exactly = 1) { loop.release() }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    private fun equalizersCall(gainDb: Double): MethodCall =
        MethodCall(
            "setClipEqualizers",
            mapOf(
                "equalizers" to listOf(
                    mapOf(
                        "bands" to listOf(
                            mapOf("type" to "peak", "frequencyHz" to 1000.0, "gainDb" to gainDb),
                        ),
                    ),
                ),
            ),
        )

    /**
     * Installs [loop] on a looping single clip and has it hand back [next] to
     * a reshape. The player's track selection is left untouched from here, so
     * a test can tell whether the instance gave the audio back to ExoPlayer.
     */
    private fun installReshapableLoop(
        loop: ClipAudioLoopTrack,
        next: ClipAudioLoopTrack,
    ): Player.Listener {
        val listener = installLoopTrack(loop)
        every { loop.reshaped(any()) } returns next
        every { next.sync(any(), any()) } returns 0L
        clearMocks(mockPlayer, mockHandler, answers = false, recordedCalls = true)
        return listener
    }

    /**
     * Has [mockHandler] keep a delayed runnable until it is removed, as a real
     * handler does, and returns what is left waiting.
     */
    private fun holdDelayedRunnables(): MutableList<Runnable> {
        val waiting = mutableListOf<Runnable>()
        every { mockHandler.postDelayed(any(), any<Long>()) } answers {
            waiting += firstArg<Runnable>()
            true
        }
        every { mockHandler.removeCallbacks(any<Runnable>()) } answers {
            waiting.removeAll { it === firstArg<Runnable>() }
            Unit
        }
        return waiting
    }

    /** Runs the reshape the last equalizer change scheduled; returns its landing. */
    private fun runScheduledReshape(): List<Runnable> {
        val scheduled = mutableListOf<Runnable>()
        verify { mockHandler.postDelayed(capture(scheduled), 500L) }
        scheduled.last().run()
        return capturePostedRunnables()
    }

    @Test
    fun `an equalizer change keeps the loop and the player's audio switched off`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)
            every { mockPlayer.isPlaying } returns true
            every { mockPlayer.currentPosition } returns 1_000L

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))

            // Handing the audio back to ExoPlayer is what stalls the picture.
            verify(exactly = 0) { mockPlayer.trackSelectionParameters = any() }
            verify(exactly = 0) { loop.release() }

            val landing = runScheduledReshape()
            landing.forEach { it.run() }

            verify(exactly = 0) { mockPlayer.trackSelectionParameters = any() }
            // The old loop keeps sounding while the new one fades in.
            verify(exactly = 0) { loop.release() }
            verify(exactly = 1) { next.play(1_000_000L, 0f) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a reshaped loop replaces the old one once the crossfade is done`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)
            every { mockPlayer.isPlaying } returns true
            every { mockPlayer.currentPosition } returns 1_000L

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            runScheduledReshape().forEach { it.run() }
            // The crossfade is the last runnable posted, one step per run.
            val takeover = capturePostedRunnables().last()
            repeat(20) { takeover.run() }

            verify(exactly = 1) { loop.release() }
            verify(exactly = 0) { next.release() }
            verify { next.setVolume(any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `equalizer changes within the settle delay reshape once with the last one`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)
            val waiting = holdDelayedRunnables()

            instance.onMethodCall(equalizersCall(2.0), mockk(relaxed = true))
            instance.onMethodCall(equalizersCall(4.0), mockk(relaxed = true))
            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))

            // A real handler runs everything left waiting, so each change has
            // to take the one before it off the queue.
            assertEquals(1, waiting.size)
            waiting.single().run()

            val reshaped = mutableListOf<AudioEqualizer?>()
            verify(exactly = 1) { loop.reshaped(captureNullable(reshaped)) }
            assertEquals(6.0, reshaped.single()?.bands?.single()?.gainDb)
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a reshaped loop swaps in without a crossfade while the player is paused`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            val listener = installReshapableLoop(loop, next)

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            runScheduledReshape().forEach { it.run() }

            verify(exactly = 1) { loop.release() }
            verify(exactly = 0) { next.play(any(), any()) }
            verify(exactly = 0) { mockPlayer.trackSelectionParameters = any() }

            every { mockPlayer.currentPosition } returns 1_250L
            every { mockPlayer.volume } returns 0.5f
            listener.onIsPlayingChanged(true)

            // The new loop is the one that starts against the picture.
            verify(exactly = 1) { next.play(1_250_000L, 0.5f) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a reshaped loop that lands after the clips changed is released`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            val landing = runScheduledReshape()
            instance.onMethodCall(setClipsCall("file:///tmp/b.mp4"), mockk(relaxed = true))
            landing.forEach { it.run() }

            verify(exactly = 1) { next.release() }
            verify(exactly = 0) { next.play(any(), any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a reshaped loop that lands after the equalizer went back is released`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)
            every { mockPlayer.isPlaying } returns true

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            val landing = runScheduledReshape()
            // Back to the running loop's own, flat equalizer, e.g. a reset.
            instance.onMethodCall(
                MethodCall("setClipEqualizers", mapOf("equalizers" to listOf(null))),
                mockk(relaxed = true),
            )
            landing.forEach { it.run() }

            verify(exactly = 1) { next.release() }
            verify(exactly = 0) { next.play(any(), any()) }
            verify(exactly = 0) { loop.release() }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `releasing the loop mid-crossfade releases both loops`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            val next = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, next)
            every { mockPlayer.isPlaying } returns true
            every { mockPlayer.currentPosition } returns 1_000L

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            runScheduledReshape().forEach { it.run() }
            instance.stopForActivityDetach()

            // A loop left behind would keep sounding with nothing to stop it.
            verify(exactly = 1) { loop.release() }
            verify(exactly = 1) { next.release() }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a loop with nothing to filter again gives the sound back and decodes anew`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            installReshapableLoop(loop, mockk(relaxed = true))
            every { loop.reshaped(any()) } returns null
            val disabled = captureAudioTrackDisables()
            val decoded = mutableListOf<AudioEqualizer?>()
            every {
                ClipAudioLoopTrack.create(
                    any(), any(), any(), any(), any(), captureNullable(decoded),
                    retainDecoded = any(),
                )
            } returns null

            instance.onMethodCall(equalizersCall(6.0), mockk(relaxed = true))
            runScheduledReshape().forEach { it.run() }

            // A loop that kept no raw decode has nothing to filter again, so
            // the old one goes, ExoPlayer's audio is back, and the clip is
            // decoded again with the curve that came to rest.
            verify(exactly = 1) { loop.release() }
            assertEquals(false, disabled.last())
            assertEquals(6.0, decoded.single()?.bands?.single()?.gainDb)
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a full player's loop keeps its raw decode for reshaping`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = true) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a feed player's loop does not keep its raw decode`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            presentDuration(3_000L)
            captureAudioTrackDisables()
            capturePlayerListener()

            val feed = feedInstance()
            feed.onMethodCall(setClipsCall(), mockk(relaxed = true))
            feed.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // A pooled feed player never gets an equalizer change, and a second
            // copy of its PCM on the heap would only cost memory.
            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = false) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    /**
     * An instance whose metadata thread is [executor] — held, so a loop decode
     * queued behind a stalled read cannot run until the test lets it.
     */
    private fun heldInstance(executor: HeldExecutorService): DivineVideoPlayerInstance =
        DivineVideoPlayerInstance(
            messenger = messenger,
            context = context,
            playerId = 4,
            playerFactory = { _ -> mockPlayer },
            mainHandler = mockHandler,
            audioOverlayManagerFactory = { _ -> mockAudioManager },
            metadataExecutor = executor,
        )

    /**
     * Runs what [mockHandler] was handed via `post` and via `postDelayed` at
     * the takeover's step, newest first-come, until nothing new is scheduled.
     */
    private fun runTakeoverSteps() {
        val landed = capturePostedRunnables()
        val posted = mutableListOf<Runnable>()
        every { mockHandler.post(capture(posted)) } returns true
        every { mockHandler.postDelayed(capture(posted), 10L) } returns true
        landed.forEach { it.run() }
        var ran = 0
        while (ran < posted.size && ran < 100) {
            posted[ran++].run()
        }
    }

    /** Brings a playing single clip up to the point its loop lands mid-lap. */
    private fun landLoopMidLap(
        loop: ClipAudioLoopTrack,
    ): Triple<List<Boolean>, Player.Listener, DivineVideoPlayerInstance> {
        every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns loop
        presentDuration(3_000L)
        every { mockPlayer.isPlaying } returns true
        every { mockPlayer.currentPosition } returns 40L
        val disabled = captureAudioTrackDisables()
        val listenerSlot = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(listenerSlot)) } just runs
        val executor = HeldExecutorService()
        val held = heldInstance(executor)

        held.onMethodCall(setClipsCall(), mockk(relaxed = true))
        held.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
        // The decode reads the source again and lands well after `play` on
        // a video opened straight from a grid. Taking the renderer's audio
        // before it lands played the picture over silence for that long
        // (#8021), so the renderer keeps the sound while the decode runs.
        assertEquals(false, disabled.contains(true))
        executor.drain()
        return Triple(disabled, listenerSlot.captured, held)
    }

    @Test
    fun `a decode that lands mid-lap fades in over the player's audio, in step with it`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            every { loop.sync(any(), any()) } returns 1_000L
            val (disabled, _) = landLoopMidLap(loop)

            runTakeoverSteps()

            // Waiting for the loop restart left the first restart of every
            // video opened from a grid to ExoPlayer's audio, with its seam.
            // The loop starts silent where the picture is and crosses over.
            verifyOrder {
                loop.play(40_000L, 0f)
                loop.sync(40_000L, any())
                loop.setVolume(1f / 6)
                mockPlayer.volume = 5f / 6
                loop.setVolume(1f)
                mockPlayer.volume = 0f
            }
            // The renderer is only switched off once it is silent, and its
            // volume is restored for whatever reads it next.
            assertEquals(true, disabled.last())
            verify { mockPlayer.volume = 1f }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a loop that is not yet in step stays silent and is placed again`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            // 20 ms off, then in step: a start that took less than allowed
            // for. It is judged on the median of several readings and placed
            // again by exactly what it was off by.
            every { loop.sync(any(), any()) } returnsMany
                List(5) { 20_000L } + List(5) { 1_000L }
            val (disabled, _) = landLoopMidLap(loop)

            runTakeoverSteps()

            verifyOrder {
                loop.play(40_000L, 0f)
                loop.realign(40_000L, 20_000L)
                loop.setVolume(1f / 6)
            }
            verify(exactly = 1) { loop.realign(any(), any()) }
            assertEquals(true, disabled.last())
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a pause mid-takeover hands the sound to the loop at once`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            every { loop.sync(any(), any()) } returns null
            val (disabled, listener) = landLoopMidLap(loop)
            // The decode lands and the takeover starts, but never lines up.
            capturePostedRunnables().forEach { it.run() }
            assertEquals(false, disabled.contains(true))

            every { mockPlayer.isPlaying } returns false
            listener.onIsPlayingChanged(false)

            // Neither may be left sounding over the other when play resumes.
            assertEquals(true, disabled.last())
            verify { loop.setVolume(1f) }
            verify { loop.pause() }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a seek mid-takeover hands the sound to the loop before repositioning it`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            every { loop.sync(any(), any()) } returns null
            val (disabled, _, held) = landLoopMidLap(loop)
            // The decode lands and the takeover starts, but never lines up.
            capturePostedRunnables().forEach { it.run() }
            assertEquals(false, disabled.contains(true))

            held.onMethodCall(
                MethodCall("seekTo", mapOf("positionMs" to 500)),
                mockk(relaxed = true),
            )

            // The crossfade must be settled — the loop at full volume and
            // ExoPlayer's renderer silenced — before the loop track is
            // repositioned, or the still-stepping takeover would keep ramping
            // volume against a track whose position just jumped underneath it.
            assertEquals(true, disabled.last())
            verifyOrder {
                loop.setVolume(1f)
                loop.seekTo(any())
            }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `a loop that lands while nothing is playing takes over at once`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            val loop = mockk<ClipAudioLoopTrack>(relaxed = true)
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns loop
            presentDuration(3_000L)
            every { mockPlayer.isPlaying } returns false
            every { mockPlayer.currentPosition } returns 0L
            every { mockPlayer.volume } returns 1f
            val disabled = captureAudioTrackDisables()
            val listenerSlot = slot<Player.Listener>()
            every { mockPlayer.addListener(capture(listenerSlot)) } just runs
            val executor = HeldExecutorService()
            val held = heldInstance(executor)

            held.onMethodCall(setClipsCall(), mockk(relaxed = true))
            held.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))
            assertEquals(false, disabled.contains(true))

            // Nothing is sounding on a paused player — every preloaded feed
            // tile — so there is no seam to wait for: the loop takes the audio
            // now and starts with play.
            executor.drain()
            capturePostedRunnables().forEach { it.run() }

            assertEquals(true, disabled.last())
            verify(exactly = 0) { loop.play(any(), any()) }

            listenerSlot.captured.onIsPlayingChanged(true)

            verify(exactly = 1) { loop.play(0L, 1f) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    private fun trimmingSetClipsCall(
        uri: String,
        httpHeaders: Map<String, String> = emptyMap(),
    ): MethodCall =
        MethodCall(
            "setClips",
            mapOf(
                "clips" to listOf(
                    buildMap {
                        put("uri", uri)
                        put("startMs", 0)
                        put("trimToCommonTrackEnd", true)
                        if (httpHeaders.isNotEmpty()) put("httpHeaders", httpHeaders)
                    },
                ),
            ),
        )

    /** The [Runnable]s handed to [mockHandler] via `post`, in order. */
    private fun capturePostedRunnables(): List<Runnable> {
        val posted = mutableListOf<Runnable>()
        verify { mockHandler.post(capture(posted)) }
        return posted
    }

    /** A [BufferProfile.FEED] player over the same mocks as [instance]. */
    private fun feedInstance(): DivineVideoPlayerInstance =
        DivineVideoPlayerInstance(
            messenger = messenger,
            context = context,
            playerId = 3,
            playerFactory = { _ -> mockPlayer },
            mainHandler = mockHandler,
            audioOverlayManagerFactory = { _ -> mockAudioManager },
            bufferProfile = BufferProfile.FEED,
            metadataExecutor = DirectExecutorService(),
        )

    /** A [Player.PositionInfo] carrying only the field the listener reads. */
    private fun positionInfo(mediaItemIndex: Int): Player.PositionInfo =
        Player.PositionInfo(
            /* windowUid = */ null,
            /* mediaItemIndex = */ mediaItemIndex,
            /* mediaItem = */ null,
            /* periodUid = */ null,
            /* periodIndex = */ mediaItemIndex,
            /* positionMs = */ 0L,
            /* contentPositionMs = */ 0L,
            /* adGroupIndex = */ C.INDEX_UNSET,
            /* adIndexInAdGroup = */ C.INDEX_UNSET,
        )


    /**
     * Runs [block] with `Uri.parse` answering: it is an `android.jar` stub that
     * returns null here, which would leave a media item without the local
     * configuration its tag lives in.
     */
    private fun withParsableUris(block: () -> Unit) {
        mockkStatic(Uri::class)
        try {
            every { Uri.parse(any()) } answers {
                val text = firstArg<String>()
                mockk<Uri>(relaxed = true).also { every { it.toString() } returns text }
            }
            block()
        } finally {
            unmockkStatic(Uri::class)
        }
    }

    /** The items the instance handed the player in its latest `setMediaItems`. */
    private fun appliedItems(): List<MediaItem> {
        val applied = mutableListOf<List<MediaItem>>()
        verify { mockPlayer.setMediaItems(capture(applied), any(), any()) }
        return applied.last()
    }

    @Test
    fun `a clip trimmed to its track end reaches the player at once, tagged for the source to clip`() {
        withParsableUris {
            listOf(instance, feedInstance()).forEach { player ->
                clearMocks(mockPlayer, answers = false, recordedCalls = true)

                player.onMethodCall(
                    trimmingSetClipsCall("https://cdn.example/remote.mp4"),
                    mockk(relaxed = true),
                )

                // Nothing is read ahead of the load on any surface: waiting for
                // a moov request put a round trip in front of every preview,
                // and not waiting left the feed's playing tile to be clamped by
                // an item swap that froze its first loop restart.
                val item = appliedItems().single()
                assertEquals(
                    CommonTrackEndClip(requestedEndUs = C.TIME_END_OF_SOURCE),
                    item.localConfiguration?.tag,
                )
                assertEquals(
                    MediaItem.ClippingConfiguration.UNSET,
                    item.clippingConfiguration,
                )
            }
        }
    }

    @Test
    fun `a clip trimmed to its track end keeps the caller's own end as the outer bound`() {
        withParsableUris {
            instance.onMethodCall(
                MethodCall(
                    "setClips",
                    mapOf(
                        "clips" to listOf(
                            mapOf(
                                "uri" to "https://cdn.example/capped.mp4",
                                "startMs" to 0,
                                "endMs" to 6_300,
                                "trimToCommonTrackEnd" to true,
                            ),
                        ),
                    ),
                ),
                mockk(relaxed = true),
            )

            assertEquals(
                CommonTrackEndClip(requestedEndUs = 6_300_000L),
                appliedItems().single().localConfiguration?.tag,
            )
        }
    }

    @Test
    fun `a mid-clip start bounds itself with the cached track end`() {
        // A non-zero startMs takes this source through buildMediaItem rather
        // than CommonTrackEndMediaSource (clipsAtTrackEnd requires startMs ==
        // 0): the source recomputes the common end live from a fresh parse,
        // so only this fallback path ever consumes the cache read by
        // boundedCommonTrackEndMs. It is the only place a regression in the
        // us-to-ms conversion or the trim-bound arithmetic would surface.
        DivineVideoPlayerInstance.recordTrackEnds(
            "https://cdn.example/cached.mp4",
            videoEndUs = 6_000_000L,
            audioEndUs = 5_800_000L,
        )

        withParsableUris {
            instance.onMethodCall(
                MethodCall(
                    "setClips",
                    mapOf(
                        "clips" to listOf(
                            mapOf(
                                "uri" to "https://cdn.example/cached.mp4",
                                "startMs" to 500,
                                "trimToCommonTrackEnd" to true,
                            ),
                        ),
                    ),
                ),
                mockk(relaxed = true),
            )

            val clippingConfiguration = appliedItems().single().clippingConfiguration
            assertEquals(500L, clippingConfiguration.startPositionMs)
            assertEquals(5_800L, clippingConfiguration.endPositionMs)
        }
    }

    @Test
    fun `an HLS source is played to the playlist's end`() {
        withParsableUris {
            instance.onMethodCall(
                trimmingSetClipsCall("https://cdn.example/abc/hls/master.m3u8?token=t"),
                mockk(relaxed = true),
            )

            // A playlist has no container for the extractor to read track ends
            // from, so wrapping it would only add a layer that never clips.
            assertEquals(null, appliedItems().single().localConfiguration?.tag)
        }
    }

    @Test
    fun `a loop restart never swaps the playing item`() {
        every { mockPlayer.playWhenReady } returns true
        every { mockPlayer.mediaItemCount } returns 1
        val listenerSlot = slot<Player.Listener>()
        every { mockPlayer.addListener(capture(listenerSlot)) } just runs

        withParsableUris {
            feedInstance().onMethodCall(
                trimmingSetClipsCall("https://cdn.example/playing.mp4"),
                mockk(relaxed = true),
            )
        }
        repeat(3) {
            listenerSlot.captured.onPositionDiscontinuity(
                positionInfo(mediaItemIndex = 0),
                positionInfo(mediaItemIndex = 0),
                Player.DISCONTINUITY_REASON_AUTO_TRANSITION,
            )
        }

        // Replacing the item re-prepares the source: on a playing video that
        // was a ~300 ms freeze right after the first restart.
        verify(exactly = 0) { mockPlayer.replaceMediaItem(any(), any()) }
    }

    @Test
    fun `the loop audio is cut to the presented length to the microsecond`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            // The timeline carries the clip end the extractor read; the
            // player's own duration rounds it down to whole milliseconds.
            presentDuration(durationMs = 3_123L, durationUs = 3_123_219L)
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // 0.2 ms short would put the sound another 0.2 ms behind the
            // picture on every lap: 20 ms after a hundred.
            verify(exactly = 1) { ClipAudioLoopTrack.create(any(), any(), 3_123_219L, any(), any(), retainDecoded = any()) }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

    @Test
    fun `the loop audio starts where the picture's lap does`() {
        mockkObject(ClipAudioLoopTrack.Companion)
        try {
            every { ClipAudioLoopTrack.create(any(), any(), any(), any(), any(), retainDecoded = any()) } returns null
            // The source skipped a 23 ms empty edit ahead of the first frame,
            // so each lap of the picture begins 23 ms into the file.
            presentDuration(durationMs = 3_101L, durationUs = 3_101_000L, startUs = 23_000L)
            captureAudioTrackDisables()
            capturePlayerListener()

            instance.onMethodCall(setClipsCall(), mockk(relaxed = true))
            instance.onMethodCall(loopingCall(looping = true), mockk(relaxed = true))

            // Cut from zero, the sound would run 23 ms behind the picture.
            verify(exactly = 1) {
                ClipAudioLoopTrack.create(any(), any(), 3_101_000L, 23_000L, any(), retainDecoded = any())
            }
        } finally {
            unmockkObject(ClipAudioLoopTrack.Companion)
        }
    }

}

/** Runs submitted work on the calling thread so tests stay deterministic. */
private class DirectExecutorService : java.util.concurrent.AbstractExecutorService() {
    private var stopped = false

    override fun execute(command: Runnable) = command.run()

    override fun shutdown() {
        stopped = true
    }

    override fun shutdownNow(): MutableList<Runnable> {
        stopped = true
        return mutableListOf()
    }

    override fun isShutdown(): Boolean = stopped

    override fun isTerminated(): Boolean = stopped

    override fun awaitTermination(
        timeout: Long,
        unit: java.util.concurrent.TimeUnit,
    ): Boolean = true
}

/**
 * Holds every task until [drain] — the single metadata thread with a stalled
 * read at its head, as seen by everything queued behind it.
 */
private class HeldExecutorService : java.util.concurrent.AbstractExecutorService() {
    private val queue = ArrayDeque<Runnable>()
    private var stopped = false

    override fun execute(command: Runnable) {
        queue.addLast(command)
    }

    /** Runs what was queued, in order, as the thread would once unstuck. */
    fun drain() {
        while (queue.isNotEmpty()) queue.removeFirst().run()
    }

    override fun shutdown() {
        stopped = true
    }

    override fun shutdownNow(): MutableList<Runnable> {
        stopped = true
        return queue.toMutableList().also { queue.clear() }
    }

    override fun isShutdown(): Boolean = stopped

    override fun isTerminated(): Boolean = stopped

    override fun awaitTermination(
        timeout: Long,
        unit: java.util.concurrent.TimeUnit,
    ): Boolean = true
}
