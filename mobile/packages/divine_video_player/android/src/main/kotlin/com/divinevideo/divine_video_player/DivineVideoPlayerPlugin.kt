package com.divinevideo.divine_video_player

import android.app.Activity
import android.content.Context
import android.os.Handler
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.LifecycleOwner
import androidx.media3.common.MediaItem
import androidx.media3.common.Player
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ConcurrentHashMap

/**
 * Entry point for the divine_video_player plugin on Android.
 *
 * Manages the lifecycle of [DivineVideoPlayerInstance] objects and
 * registers the platform view factory for rendering.
 */
class DivineVideoPlayerPlugin : FlutterPlugin, MethodChannel.MethodCallHandler, ActivityAware {

    private lateinit var globalChannel: MethodChannel
    private lateinit var binding: FlutterPlugin.FlutterPluginBinding
    private val mainHandler = android.os.Handler(android.os.Looper.getMainLooper())

    private val preloads = mutableSetOf<TemporaryPreload>()

    private val displayRate = PlaybackDisplayRate(mainHandler)

    /** The players this engine created; see [PlayerRegistry]. */
    internal val players = PlayerRegistry()

    companion object {
        // The plugin instance of the UI FlutterEngine, which owns the
        // process-wide state: the native log sink and the video cache.
        // Flutter creates a NEW plugin instance per engine, and background
        // engines (Firebase messaging, WorkManager) register every plugin too.
        //
        // Ownership is claimed on Activity attachment, which only the UI
        // engine receives — never on engine attachment, where a background
        // engine can come first: a push that starts the process attaches the
        // Firebase engine before MainActivity exists. When the app is reopened
        // before Android destroyed the old Activity, two UI engines are alive
        // and the newer one owns the state.
        @Volatile
        private var uiPluginInstance: DivineVideoPlayerPlugin? = null
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        // Hot restart re-calls onAttachedToEngine on the UI instance without a
        // preceding onDetachedFromEngine. Dispose zombie players left over from
        // the previous Dart VM. main.dart also calls disposeAll() before
        // runApp() as belt-and-suspenders coverage.
        finishPreloads()
        players.disposeAll()

        binding = flutterPluginBinding

        // Every engine registers its own channel: a channel belongs to one
        // engine's messenger, so a background engine cannot shadow the UI
        // engine's handler. Registering only on the first engine to attach
        // left the UI engine without one after a push started the process,
        // and startup's configureCache then threw before runApp.
        globalChannel = MethodChannel(
            flutterPluginBinding.binaryMessenger,
            "divine_video_player",
        )
        globalChannel.setMethodCallHandler(this)

        flutterPluginBinding.platformViewRegistry.registerViewFactory(
            "divine_video_player_view",
            DivineVideoPlayerViewFactory(players),
        )
    }

    override fun onDetachedFromEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        finishPreloads()
        globalChannel.setMethodCallHandler(null)
        // A background engine, or a UI engine that a newer one replaced, leaves
        // the sink and the cache to their owner.
        val ownsSharedState = uiPluginInstance === this
        if (ownsSharedState) {
            uiPluginInstance = null
            DivineVideoPlayerLog.sink = null
        }
        // Always here, while the engine is still attached: releasing a texture
        // later throws "FlutterJNI is not attached to native".
        players.disposeAll()
        if (ownsSharedState) VideoCache.release()
    }

    private fun claimUiEngine() {
        uiPluginInstance = this
        // Forward curated native diagnostics to Dart's UnifiedLogger so video
        // playback problems land in user bug reports.
        DivineVideoPlayerLog.sink = { level, message, name ->
            mainHandler.post {
                globalChannel.invokeMethod(
                    "onNativeLog",
                    mapOf("level" to level, "message" to message, "name" to name),
                )
            }
        }
    }

    // -- ActivityAware: pause/resume players with app lifecycle --

    private val lifecycleObserver = object : DefaultLifecycleObserver {
        override fun onPause(owner: LifecycleOwner) {
            players.forAll { it.onAppBackgrounded() }
        }

        override fun onResume(owner: LifecycleOwner) {
            players.forAll { it.onAppForegrounded() }
        }
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        claimUiEngine()
        (binding.activity as? LifecycleOwner)?.lifecycle?.addObserver(lifecycleObserver)
        displayRate.attach(FlutterSurfaceDisplayRateTarget(binding.activity))
    }

    override fun onDetachedFromActivityForConfigChanges() {
        // The lifecycle observer is removed when the activity is destroyed.
        displayRate.detach()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        claimUiEngine()
        (binding.activity as? LifecycleOwner)?.lifecycle?.addObserver(lifecycleObserver)
        displayRate.attach(FlutterSurfaceDisplayRateTarget(binding.activity))
    }

    override fun onDetachedFromActivity() {
        displayRate.detach()
        // Stop every live player before the Activity unwinds; full release
        // happens later on engine detach. See #3416.
        players.forAll { it.stopForActivityDetach() }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "create" -> {
                val id = call.argument<Int>("id")!!
                // Dispose any existing player with the same ID BEFORE
                // creating the new one. The new instance registers
                // MethodChannel/EventChannel handlers under the same
                // channel name, so the old instance must release them
                // first to avoid nullifying the new handlers.
                players.remove(id)?.dispose()
                val bufferProfile = BufferProfile.fromWireValue(
                    call.argument<String>("bufferProfile"),
                )
                val debugLabel = call.argument<String>("debugLabel")
                val instance = DivineVideoPlayerInstance(
                    binding.binaryMessenger,
                    binding.applicationContext,
                    id,
                    debugLabel = debugLabel,
                    bufferProfile = bufferProfile,
                )
                players.put(id, instance)

                val useTexture = call.argument<Boolean>("useTexture") ?: false
                val logTarget =
                    if (debugLabel == null) "Player $id" else "Player $id ($debugLabel)"
                DivineVideoPlayerLog.info(
                    "$logTarget created " +
                        "(useTexture=$useTexture, bufferProfile=$bufferProfile)",
                    name = "DivineVideoPlayer.Lifecycle",
                )
                if (useTexture) {
                    instance.playingListener = { playing -> displayRate.setPlaying(id, playing) }
                    val useLegacySurface =
                        call.argument<Boolean>("useLegacySurface") ?: false
                    val textureId = instance.enableTextureOutput(
                        binding.textureRegistry,
                        useLegacySurface = useLegacySurface,
                    )
                    result.success(mapOf("textureId" to textureId, "playbackTelemetrySupported" to true, "surfaceActivitySupported" to true))
                } else {
                    result.success(mapOf("playbackTelemetrySupported" to true, "surfaceActivitySupported" to true))
                }
            }
            "dispose" -> {
                val id = call.argument<Int>("id")!!
                // Release the native player first, then log — the log then
                // truthfully marks codec-release completion. Emitting it before
                // release makes teardown look finished while the hardware codec
                // is still held, which misreads export encoder-init races on
                // codec-limited devices (the #5522 decoder-release gate).
                players.remove(id)?.dispose()
                DivineVideoPlayerLog.info(
                    "Player $id disposed",
                    name = "DivineVideoPlayer.Lifecycle",
                )
                result.success(null)
            }
            "preload" -> {
                handlePreload(call, result)
            }
            "configureCache" -> {
                val maxSizeBytes = (call.argument<Number>("maxSizeBytes"))?.toLong()
                    ?: (500L * 1024 * 1024)
                VideoCache.configure(binding.applicationContext, maxSizeBytes)
                result.success(null)
            }
            "disposeAll" -> {
                finishPreloads()
                players.disposeAll()
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    /**
     * Preloads video metadata and initial buffer data by creating a
     * temporary ExoPlayer, preparing the media, and releasing it once
     * ready. The OS-level network/disk cache retains the buffered data
     * so that a real player starts faster.
     */
    private fun handlePreload(call: MethodCall, result: MethodChannel.Result) {
        val clipsRaw = call.argument<List<Map<String, Any?>>>("clips")
        if (clipsRaw.isNullOrEmpty()) {
            result.success(null)
            return
        }

        val mediaItems = clipsRaw.mapNotNull { map ->
            val uri = map["uri"] as? String ?: return@mapNotNull null
            val startMs = (map["startMs"] as? Number)?.toLong() ?: 0L
            val endMs = (map["endMs"] as? Number)?.toLong()

            MediaItem.Builder().setUri(uri)
                .setClippingConfiguration(
                    MediaItem.ClippingConfiguration.Builder()
                        .setStartPositionMs(startMs)
                        .apply { if (endMs != null) setEndPositionMs(endMs) }
                        .build(),
                )
                .build()
        }

        if (mediaItems.isEmpty()) {
            result.success(null)
            return
        }

        val context: Context = binding.applicationContext
        val preloadPlayer = ExoPlayer.Builder(context)
            .setLoadControl(FeedLoadControl.build())
            .setMediaSourceFactory(
                DefaultMediaSourceFactory(VideoCache.dataSourceFactory(context)),
            )
            .build()

        lateinit var preload: TemporaryPreload
        preload = TemporaryPreload(preloadPlayer, mainHandler) {
            preloads.remove(preload)
            result.success(null)
        }
        preloads.add(preload)
        preload.start(mediaItems)
    }

    private fun finishPreloads() {
        preloads.toList().forEach { it.finish() }
    }
}

/** One best-effort warmup. Readiness, errors, timeout and engine teardown can race. */
internal class TemporaryPreload(
    private val player: Player,
    private val handler: Handler,
    private val onFinished: () -> Unit,
) : Player.Listener {
    private val timeout = Runnable { finish() }
    private var finished = false

    fun start(mediaItems: List<MediaItem>) {
        player.addListener(this)
        // An unreachable source may stay buffering without a terminal callback.
        handler.postDelayed(timeout, 10_000L)
        try {
            player.setMediaItems(mediaItems)
            player.prepare()
        } catch (error: RuntimeException) {
            DivineVideoPlayerLog.warning("Preload could not prepare: ${error.javaClass.simpleName}")
            finish()
        }
    }

    override fun onPlaybackStateChanged(playbackState: Int) {
        if (playbackState == Player.STATE_READY || playbackState == Player.STATE_IDLE ||
            playbackState == Player.STATE_ENDED
        ) finish()
    }

    override fun onPlayerError(error: androidx.media3.common.PlaybackException) = finish()

    fun finish() {
        if (finished) return
        finished = true
        handler.removeCallbacks(timeout)
        player.removeListener(this)
        player.release()
        onFinished()
    }
}

/**
 * The players one engine created, so that its [DivineVideoPlayerViewFactory]
 * can find them.
 *
 * Every [DivineVideoPlayerPlugin] has its own, because two UI engines can be
 * alive at once: each counts its player ids on its own, and a player only
 * works, and can only be released, while the engine that made it is attached.
 */
internal class PlayerRegistry {
    private val players = ConcurrentHashMap<Int, DivineVideoPlayerInstance>()

    fun get(id: Int): DivineVideoPlayerInstance? = players[id]
    fun put(id: Int, instance: DivineVideoPlayerInstance) { players[id] = instance }
    fun remove(id: Int): DivineVideoPlayerInstance? = players.remove(id)
    fun forAll(action: (DivineVideoPlayerInstance) -> Unit) {
        players.values.toList().forEach(action)
    }
    val size: Int get() = players.size
    fun disposeAll() {
        players.values.toList().forEach { it.dispose() }
        players.clear()
    }
}
