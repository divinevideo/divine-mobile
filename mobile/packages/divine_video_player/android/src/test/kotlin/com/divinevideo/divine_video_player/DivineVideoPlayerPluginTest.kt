package com.divinevideo.divine_video_player

import android.app.Activity
import android.os.Handler
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.media3.common.Player
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.platform.PlatformViewRegistry
import io.flutter.view.TextureRegistry
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkObject
import io.mockk.slot
import io.mockk.verify
import org.junit.After
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertSame
import org.junit.Test

/**
 * Pins the activity-teardown contract: when the Activity detaches, every live
 * player is stopped (no new frames produced into the renderer) but NOT released —
 * full release stays on engine detach so configuration-free destroys can fall
 * through to `onDetachedFromEngine`.
 *
 * Also pins engine ownership: every engine gets a channel handler, and only the
 * engine attached to the Activity owns the process-wide state.
 */
class DivineVideoPlayerPluginTest {

    private val attached = mutableListOf<Pair<DivineVideoPlayerPlugin, FlutterPlugin.FlutterPluginBinding>>()

    @After
    fun tearDown() {
        attached.reversed().forEach { (plugin, binding) -> plugin.onDetachedFromEngine(binding) }
        DivineVideoPlayerLog.sink = null
    }

    private fun attachEngine(
        plugin: DivineVideoPlayerPlugin,
        messenger: BinaryMessenger = mockk(relaxed = true),
        views: PlatformViewRegistry = mockk(relaxed = true),
        textures: TextureRegistry = mockk(relaxed = true),
    ): FlutterPlugin.FlutterPluginBinding {
        val binding = mockk<FlutterPlugin.FlutterPluginBinding>(relaxed = true)
        every { binding.binaryMessenger } returns messenger
        every { binding.platformViewRegistry } returns views
        every { binding.textureRegistry } returns textures
        plugin.onAttachedToEngine(binding)
        attached += plugin to binding
        return binding
    }

    private fun detachEngine(plugin: DivineVideoPlayerPlugin) {
        val entry = attached.first { it.first === plugin }
        attached.remove(entry)
        plugin.onDetachedFromEngine(entry.second)
    }

    /** Attaches [plugin] to an Activity and returns its lifecycle observer. */
    private fun attachActivity(plugin: DivineVideoPlayerPlugin): DefaultLifecycleObserver {
        val activity = mockk<Activity>(relaxed = true, moreInterfaces = arrayOf(LifecycleOwner::class))
        val observer = slot<LifecycleObserver>()
        every { (activity as LifecycleOwner).lifecycle.addObserver(capture(observer)) } returns Unit
        val binding = mockk<ActivityPluginBinding>(relaxed = true)
        every { binding.activity } returns activity
        plugin.onAttachedToActivity(binding)
        return observer.captured as DefaultLifecycleObserver
    }

    /** Attaches [plugin] as a UI engine and returns the texture its players draw into. */
    private fun attachUiEngine(plugin: DivineVideoPlayerPlugin): TextureRegistry.SurfaceProducer {
        val producer = mockk<TextureRegistry.SurfaceProducer>(relaxed = true)
        val textures = mockk<TextureRegistry>(relaxed = true)
        every { textures.createSurfaceProducer() } returns producer
        attachEngine(plugin, textures = textures)
        attachActivity(plugin)
        return producer
    }

    private fun createTexturePlayer(plugin: DivineVideoPlayerPlugin, id: Int) {
        val arguments = mapOf("id" to id, "useTexture" to true)
        plugin.onMethodCall(MethodCall("create", arguments), mockk(relaxed = true))
    }

    @Test
    fun `stalled preload times out and releases only once even if ready is queued`() {
        val handler = mockk<Handler>(relaxed = true)
        val player = mockk<Player>(relaxed = true)
        val complete = mockk<() -> Unit>(relaxed = true)
        val timeout = slot<Runnable>()
        every { handler.postDelayed(capture(timeout), any<Long>()) } returns true
        val preload = TemporaryPreload(player, handler, complete)

        preload.start(emptyList())
        timeout.captured.run()
        preload.onPlaybackStateChanged(Player.STATE_READY)

        verify(exactly = 1) { player.release() }
        verify(exactly = 1) { complete() }
        verify { handler.removeCallbacks(timeout.captured) }
    }

    @Test
    fun `synchronous preload failure releases the codec and cancels the timeout`() {
        val handler = mockk<Handler>(relaxed = true)
        val player = mockk<Player>(relaxed = true)
        every { player.prepare() } throws IllegalStateException("cannot prepare")
        val complete = mockk<() -> Unit>(relaxed = true)
        val preload = TemporaryPreload(player, handler, complete)

        preload.start(emptyList())
        preload.finish()

        verify(exactly = 1) { player.release() }
        verify(exactly = 1) { complete() }
        verify { handler.removeCallbacks(any<Runnable>()) }
    }

    @Test
    fun `onDetachedFromActivity invokes stopForActivityDetach on every registered player`() {
        val plugin = DivineVideoPlayerPlugin()
        val instanceA = mockk<DivineVideoPlayerInstance>(relaxed = true)
        val instanceB = mockk<DivineVideoPlayerInstance>(relaxed = true)
        plugin.players.put(1, instanceA)
        plugin.players.put(2, instanceB)

        plugin.onDetachedFromActivity()

        verify { instanceA.stopForActivityDetach() }
        verify { instanceB.stopForActivityDetach() }
    }

    @Test
    fun `onDetachedFromActivity does not release any player`() {
        val plugin = DivineVideoPlayerPlugin()
        val instanceA = mockk<DivineVideoPlayerInstance>(relaxed = true)
        plugin.players.put(1, instanceA)

        plugin.onDetachedFromActivity()

        verify(exactly = 0) { instanceA.dispose() }
    }

    @Test
    fun `onDetachedFromActivity is a no-op when no players are registered`() {
        val plugin = DivineVideoPlayerPlugin()

        // Should not throw.
        plugin.onDetachedFromActivity()
    }

    @Test
    fun `UI engine gets a channel handler when a background engine attached first`() {
        // A push that starts the process attaches the Firebase engine first.
        attachEngine(DivineVideoPlayerPlugin())
        val uiMessenger = mockk<BinaryMessenger>(relaxed = true)

        attachEngine(DivineVideoPlayerPlugin(), uiMessenger)

        verify {
            uiMessenger.setMessageHandler("divine_video_player", isNull(inverse = true))
        }
    }

    @Test
    fun `UI engine gets the player view when a background engine attached first`() {
        attachEngine(DivineVideoPlayerPlugin())
        val uiViews = mockk<PlatformViewRegistry>(relaxed = true)

        attachEngine(DivineVideoPlayerPlugin(), views = uiViews)

        verify { uiViews.registerViewFactory("divine_video_player_view", any()) }
    }

    @Test
    fun `log sink belongs to the engine attached to the activity`() {
        attachEngine(DivineVideoPlayerPlugin())
        assertNull(DivineVideoPlayerLog.sink)

        val ui = DivineVideoPlayerPlugin()
        attachEngine(ui)
        attachActivity(ui)

        assertNotNull(DivineVideoPlayerLog.sink)
    }

    @Test
    fun `background engine detaching keeps the UI engine's players and sink`() {
        val background = DivineVideoPlayerPlugin()
        attachEngine(background)
        val ui = DivineVideoPlayerPlugin()
        attachEngine(ui)
        attachActivity(ui)
        val player = mockk<DivineVideoPlayerInstance>(relaxed = true)
        ui.players.put(1, player)

        detachEngine(background)

        verify(exactly = 0) { player.dispose() }
        assertNotNull(DivineVideoPlayerLog.sink)
    }

    @Test
    fun `background engine attaching keeps the UI engine's players`() {
        val ui = DivineVideoPlayerPlugin()
        attachEngine(ui)
        attachActivity(ui)
        val player = mockk<DivineVideoPlayerInstance>(relaxed = true)
        ui.players.put(1, player)

        attachEngine(DivineVideoPlayerPlugin())

        verify(exactly = 0) { player.dispose() }
    }

    @Test
    fun `UI engine detaching disposes its players and clears the sink`() {
        val ui = DivineVideoPlayerPlugin()
        attachEngine(ui)
        attachActivity(ui)
        val player = mockk<DivineVideoPlayerInstance>(relaxed = true)
        ui.players.put(1, player)

        detachEngine(ui)

        verify { player.dispose() }
        assertNull(DivineVideoPlayerLog.sink)
    }

    @Test
    fun `UI engine detaching after a background engine attached disposes its players`() {
        // A push can start the Firebase engine while the app is open.
        val ui = DivineVideoPlayerPlugin()
        attachEngine(ui)
        attachActivity(ui)
        attachEngine(DivineVideoPlayerPlugin())
        val player = mockk<DivineVideoPlayerInstance>(relaxed = true)
        ui.players.put(1, player)

        detachEngine(ui)

        verify { player.dispose() }
        assertNull(DivineVideoPlayerLog.sink)
    }

    @Test
    fun `UI engine reattaching after hot restart disposes zombie players`() {
        val ui = DivineVideoPlayerPlugin()
        val binding = attachEngine(ui)
        attachActivity(ui)
        val zombie = mockk<DivineVideoPlayerInstance>(relaxed = true)
        ui.players.put(1, zombie)

        ui.onAttachedToEngine(binding)

        verify { zombie.dispose() }
    }

    // Reopening the app can start a second UI engine before Android destroys
    // the Activity of the first one. A texture released after its own engine
    // detached throws "FlutterJNI is not attached to native".

    @Test
    fun `replaced UI engine releases its own textures when it detaches`() {
        val first = DivineVideoPlayerPlugin()
        val firstTexture = attachUiEngine(first)
        createTexturePlayer(first, id = 1)
        val second = DivineVideoPlayerPlugin()
        val secondTexture = attachUiEngine(second)
        createTexturePlayer(second, id = 2)

        detachEngine(first)

        verify(exactly = 1) { firstTexture.release() }
        verify(exactly = 0) { secondTexture.release() }

        detachEngine(second)

        verify(exactly = 1) { firstTexture.release() }
        verify(exactly = 1) { secondTexture.release() }
    }

    @Test
    fun `replaced UI engine detaching keeps the new engine's sink and video cache`() {
        mockkObject(VideoCache) {
            val first = DivineVideoPlayerPlugin()
            attachUiEngine(first)
            val second = DivineVideoPlayerPlugin()
            attachUiEngine(second)
            val sink = DivineVideoPlayerLog.sink

            detachEngine(first)

            assertNotNull(sink)
            assertSame(sink, DivineVideoPlayerLog.sink)
            verify(exactly = 0) { VideoCache.release() }

            detachEngine(second)

            assertNull(DivineVideoPlayerLog.sink)
            verify(exactly = 1) { VideoCache.release() }
        }
    }

    @Test
    fun `player created in the new UI engine keeps an old player with the same id`() {
        // Each Dart isolate counts its player ids on its own.
        val first = DivineVideoPlayerPlugin()
        val firstTexture = attachUiEngine(first)
        createTexturePlayer(first, id = 1)
        val second = DivineVideoPlayerPlugin()
        val secondTexture = attachUiEngine(second)

        createTexturePlayer(second, id = 1)

        verify(exactly = 0) { firstTexture.release() }

        detachEngine(first)

        verify(exactly = 1) { firstTexture.release() }
        verify(exactly = 0) { secondTexture.release() }
    }

    @Test
    fun `disposeAll from the new UI engine keeps the old engine's players`() {
        val first = DivineVideoPlayerPlugin()
        val firstTexture = attachUiEngine(first)
        createTexturePlayer(first, id = 1)
        val second = DivineVideoPlayerPlugin()
        val secondTexture = attachUiEngine(second)
        createTexturePlayer(second, id = 2)

        second.onMethodCall(MethodCall("disposeAll", null), mockk(relaxed = true))

        verify(exactly = 0) { firstTexture.release() }
        verify(exactly = 1) { secondTexture.release() }
    }

    @Test
    fun `old Activity detaching keeps the new UI engine's players running`() {
        val first = DivineVideoPlayerPlugin()
        attachUiEngine(first)
        val oldPlayer = mockk<DivineVideoPlayerInstance>(relaxed = true)
        first.players.put(1, oldPlayer)
        val second = DivineVideoPlayerPlugin()
        attachUiEngine(second)
        val newPlayer = mockk<DivineVideoPlayerInstance>(relaxed = true)
        second.players.put(2, newPlayer)

        first.onDetachedFromActivity()

        verify(exactly = 1) { oldPlayer.stopForActivityDetach() }
        verify(exactly = 0) { newPlayer.stopForActivityDetach() }
    }

    @Test
    fun `new Activity pausing and resuming leaves the old UI engine's players alone`() {
        val first = DivineVideoPlayerPlugin()
        attachUiEngine(first)
        val oldPlayer = mockk<DivineVideoPlayerInstance>(relaxed = true)
        first.players.put(1, oldPlayer)
        val second = DivineVideoPlayerPlugin()
        attachEngine(second)
        val newLifecycle = attachActivity(second)
        val newPlayer = mockk<DivineVideoPlayerInstance>(relaxed = true)
        second.players.put(2, newPlayer)

        newLifecycle.onPause(mockk())
        newLifecycle.onResume(mockk())

        verify(exactly = 1) { newPlayer.onAppBackgrounded() }
        verify(exactly = 1) { newPlayer.onAppForegrounded() }
        verify(exactly = 0) { oldPlayer.onAppBackgrounded() }
        verify(exactly = 0) { oldPlayer.onAppForegrounded() }
    }
}
