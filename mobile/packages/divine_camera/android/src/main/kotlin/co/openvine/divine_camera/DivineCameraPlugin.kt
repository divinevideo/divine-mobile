// ABOUTME: Main Flutter plugin entry point for Android camera operations
// ABOUTME: Handles method channel communication and delegates to CameraController

package co.openvine.divine_camera

import android.app.Activity
import android.content.Context
import android.os.Build
import android.view.Surface
import androidx.annotation.VisibleForTesting
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import io.flutter.view.TextureRegistry
import java.util.concurrent.atomic.AtomicBoolean

/** DivineCameraPlugin */
class DivineCameraPlugin :
    FlutterPlugin,
    MethodCallHandler,
    ActivityAware {

    private lateinit var channel: MethodChannel
    private lateinit var gravityChannel: EventChannel
    private var gravityStreamHandler: GravityStreamHandler? = null
    private lateinit var context: Context
    private lateinit var textureRegistry: TextureRegistry
    private var activity: Activity? = null
    private var cameraController: CameraController? = null

    @VisibleForTesting
    internal var volumeKeyHandler: VolumeKeyHandler? = null
        private set

    // The Wear OS remote. Only the UI engine attaches to an activity, so a
    // background engine never answers the watch.
    private var wearRemoteLink: WearRemoteLink? = null

    // Remote record control only holds its media session while the activity
    // is in the foreground (#10196). Stopping releases it, resuming claims it
    // back; a pause alone (notification shade, permission dialog) keeps it.
    private var activityLifecycle: Lifecycle? = null

    // Read from the lifecycle rather than kept in step by hand.
    private val isActivityInForeground: Boolean
        get() = activityLifecycle?.currentState?.isAtLeast(Lifecycle.State.STARTED) == true

    private val activityLifecycleObserver = object : DefaultLifecycleObserver {
        override fun onStart(owner: LifecycleOwner) {
            gravityStreamHandler?.setForeground(true)
        }

        override fun onResume(owner: LifecycleOwner) {
            volumeKeyHandler?.onBecomeActive()
            wearRemoteLink?.onResume()
        }

        override fun onStop(owner: LifecycleOwner) {
            volumeKeyHandler?.onEnterBackground()
            gravityStreamHandler?.setForeground(false)
        }
    }

    private val mainHandler = android.os.Handler(android.os.Looper.getMainLooper())

    // Per-instance forwarder that pushes native diagnostics over THIS engine's
    // channel. `DivineCameraLog.sink` is a process-wide singleton, so a second
    // FlutterEngine (e.g. the FCM background isolate that also runs
    // GeneratedPluginRegistrant) could otherwise overwrite it and route camera
    // logs to the wrong isolate.
    //
    // Ownership is bound to the UI activity lifecycle: we claim the sink in
    // onAttachedToActivity / onReattachedToActivityForConfigChanges and release
    // it (ownership-guarded) in onDetachedFromActivity. A background engine
    // attaches to the engine but never to an Activity, so it can never own the
    // sink — not even in the narrow window before the next UI camera method
    // call, which is the gap a purely native event (e.g. a volume-key callback)
    // could otherwise fall into. onMethodCall re-claims as defense-in-depth,
    // since camera calls only ever reach the UI engine.
    private val logSink: (String, String, String, Double) -> Unit =
        { level, message, name, timestampMs ->
            mainHandler.post {
                channel.invokeMethod(
                    "onNativeLog",
                    mapOf(
                        "level" to level,
                        "message" to message,
                        "name" to name,
                        "timestampMs" to timestampMs
                    )
                )
            }
        }

    // Claim the process-wide diagnostics sink for THIS engine. Only the UI
    // engine reaches these call sites (activity attachment + camera method
    // calls), so a background engine can never become the owner.
    private fun claimLogSink() {
        DivineCameraLog.sink = logSink
    }

    // Relinquish the shared sink only if it still points at this instance, so
    // one engine's teardown can't silence another engine's diagnostics.
    private fun releaseLogSinkIfOwned() {
        if (DivineCameraLog.sink === logSink) {
            DivineCameraLog.sink = null
        }
    }

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(flutterPluginBinding.binaryMessenger, "divine_camera")
        channel.setMethodCallHandler(this)
        context = flutterPluginBinding.applicationContext
        textureRegistry = flutterPluginBinding.textureRegistry
        // The viewfinder level. The sensor runs only while Dart listens.
        gravityStreamHandler = GravityStreamHandler(context) { currentDisplayRotation() }
        gravityChannel = EventChannel(flutterPluginBinding.binaryMessenger, "divine_camera/gravity")
        gravityChannel.setStreamHandler(gravityStreamHandler)
        // Intentionally NOT claiming DivineCameraLog.sink here. Engine
        // attachment happens for background engines too; the sink is claimed on
        // activity attachment so only the UI engine can own it.
    }

    // Session-lifecycle operations worth leaving a breadcrumb for. High-
    // frequency calls (zoom / focus / exposure / getCameraState) are excluded
    // on purpose so they don't flood the captured log buffer.
    private val lifecycleMethods = setOf(
        "initializeCamera", "disposeCamera", "switchCamera",
        "startRecording", "stopRecording", "pausePreview", "resumePreview",
        "setFlashMode", "setRemoteRecordControlEnabled",
        "setVideoStabilizationMode", "setDualCameraEnabled", "setSlowMotionFrameRate",
        "setLowLightBoostEnabled",
        "setAudioInput",
        "setPreferUnprocessedAudio", "setMirrorFrontCameraOutput"
    )

    private fun logLifecycleCall(call: MethodCall) {
        if (call.method !in lifecycleMethods) return
        val args = call.arguments
        DivineCameraLog.debug(
            "→ ${call.method}${if (args != null) " $args" else ""}",
            name = "DivineCamera.Lifecycle"
        )
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        // Re-claim the shared sink in case another FlutterEngine overwrote it.
        // Camera calls only ever reach the UI engine, so this keeps the sink
        // pointing back here as defense-in-depth alongside activity binding.
        claimLogSink()
        logLifecycleCall(call)
        val oneShotResult = OneShotMethodResult(result)
        when (call.method) {
            "getPlatformVersion" -> {
                oneShotResult.success("Android ${android.os.Build.VERSION.RELEASE}")
            }

            "initializeCamera" -> {
                val lens = call.argument<String>("lens") ?: "back"
                val videoQuality = call.argument<String>("videoQuality") ?: "fhd"
                val enableScreenFlash = call.argument<Boolean>("enableScreenFlash") ?: true
                val mirrorFrontCameraOutput = call.argument<Boolean>("mirrorFrontCameraOutput") ?: true
                val enableAutoLensSwitch = call.argument<Boolean>("enableAutoLensSwitch") ?: true
                val preferUnprocessedAudio = call.argument<Boolean>("preferUnprocessedAudio") ?: false
                val videoStabilizationMode = call.argument<String>("videoStabilizationMode") ?: "off"
                initializeCamera(lens, videoQuality, enableScreenFlash, mirrorFrontCameraOutput, enableAutoLensSwitch, preferUnprocessedAudio, videoStabilizationMode, oneShotResult)
            }

            "disposeCamera" -> {
                disposeCamera(oneShotResult)
            }

            "setFlashMode" -> {
                val mode = call.argument<String>("mode") ?: "off"
                setFlashMode(mode, oneShotResult)
            }

            "setFocusPoint" -> {
                val x = call.argument<Double>("x") ?: 0.5
                val y = call.argument<Double>("y") ?: 0.5
                setFocusPoint(x.toFloat(), y.toFloat(), oneShotResult)
            }

            "setExposurePoint" -> {
                val x = call.argument<Double>("x") ?: 0.5
                val y = call.argument<Double>("y") ?: 0.5
                setExposurePoint(x.toFloat(), y.toFloat(), oneShotResult)
            }

            "cancelFocusAndMetering" -> {
                cancelFocusAndMetering(oneShotResult)
            }

            "setZoomLevel" -> {
                val level = call.argument<Double>("level") ?: 1.0
                setZoomLevel(level.toFloat(), oneShotResult)
            }

            "setVideoStabilizationMode" -> {
                val mode = call.argument<String>("mode") ?: "off"
                setVideoStabilizationMode(mode, oneShotResult)
            }

            "setPictureSettings" -> {
                setPictureSettings(call, oneShotResult)
            }

            "getAudioInputs" -> {
                val controller = cameraController
                if (controller == null) {
                    oneShotResult.success(emptyList<Map<String, Any?>>())
                } else {
                    oneShotResult.success(controller.getAudioInputs())
                }
            }

            "setAudioInput" -> {
                val controller = cameraController
                if (controller == null) {
                    oneShotResult.error("NOT_INITIALIZED", "Camera not initialized", null)
                } else {
                    oneShotResult.success(controller.setAudioInput(call.argument<String>("id")))
                }
            }

            "setPreferUnprocessedAudio" -> {
                val controller = cameraController
                if (controller == null) {
                    oneShotResult.error("NOT_INITIALIZED", "Camera not initialized", null)
                } else {
                    controller.setPreferUnprocessedAudio(call.argument<Boolean>("enabled") ?: false)
                    oneShotResult.success(true)
                }
            }

            "setMirrorFrontCameraOutput" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                setMirrorFrontCameraOutput(enabled, oneShotResult)
            }

            "setLowLightBoostEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                setLowLightBoostEnabled(enabled, oneShotResult)
            }

            "switchCamera" -> {
                val lens = call.argument<String>("lens") ?: "back"
                switchCamera(lens, oneShotResult)
            }

            "setDualCameraEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                setDualCameraEnabled(enabled, oneShotResult)
            }

            "setSlowMotionFrameRate" -> {
                setSlowMotionFrameRate(call.argument<Int>("frameRate"), oneShotResult)
            }

            "startRecording" -> {
                val maxDurationMs = call.argument<Int>("maxDurationMs")
                val useCache = call.argument<Boolean>("useCache") ?: true
                val outputDirectory = call.argument<String>("outputDirectory")
                startRecording(maxDurationMs, useCache, outputDirectory, oneShotResult)
            }

            "stopRecording" -> {
                stopRecording(oneShotResult)
            }

            "capturePhoto" -> {
                val useCache = call.argument<Boolean>("useCache") ?: true
                val outputDirectory = call.argument<String>("outputDirectory")
                capturePhoto(useCache, outputDirectory, oneShotResult)
            }

            "pausePreview" -> {
                val releaseAudio = call.argument<Boolean>("releaseAudio") ?: true
                pausePreview(releaseAudio, oneShotResult)
            }

            "resumePreview" -> {
                resumePreview(oneShotResult)
            }

            // Nothing to suspend: CameraX's Recorder starts its AudioSource
            // when a recording starts and stops it when the recording
            // finalizes, so the mic is already closed between recordings
            // and the countdown beeps never reach an open input path. The
            // iOS controller keeps the mic open for an instant record tap
            // and needs both calls; see CameraController.swift.
            "suspendAudioCapture", "resumeAudioCapture" -> {
                oneShotResult.success(null)
            }

            "getCameraState" -> {
                getCameraState(oneShotResult)
            }

            "setRemoteRecordControlEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                setRemoteRecordControlEnabled(enabled, oneShotResult)
            }

            "setVolumeKeysEnabled" -> {
                val enabled = call.argument<Boolean>("enabled") ?: true
                setVolumeKeysEnabled(enabled, oneShotResult)
            }

            "updateRemoteRecorderState" -> {
                wearRemoteLink?.update(call.arguments as? Map<*, *>)
                oneShotResult.success(null)
            }

            else -> {
                oneShotResult.notImplemented()
            }
        }
    }

    private fun initializeCamera(lens: String, videoQuality: String, enableScreenFlash: Boolean, mirrorFrontCameraOutput: Boolean, enableAutoLensSwitch: Boolean, preferUnprocessedAudio: Boolean, videoStabilizationMode: String, result: Result) {
        val currentActivity = activity
        if (currentActivity == null) {
            result.error("NO_ACTIVITY", "Activity not available", null)
            return
        }

        try {
            cameraController?.release()
            cameraController = CameraController(
                context = context,
                activity = currentActivity,
                textureRegistry = textureRegistry
            )

            // Set up auto-stop listener to notify Flutter
            cameraController?.onAutoStopListener = { recordingResult ->
                channel.invokeMethod("onRecordingAutoStopped", recordingResult)
            }

            cameraController?.onScreenFlashChangedListener = { isActive ->
                channel.invokeMethod("onScreenFlashChanged", isActive)
            }

            cameraController?.initialize(lens, videoQuality, enableScreenFlash, mirrorFrontCameraOutput, enableAutoLensSwitch, preferUnprocessedAudio, videoStabilizationMode) { state, error ->
                if (error != null) {
                    result.error("INIT_ERROR", error, null)
                } else {
                    val dict = state as? Map<*, *>
                    DivineCameraLog.info(
                        "Camera initialized (lens=${dict?.get("lens")}, " +
                            "aspectRatio=${dict?.get("aspectRatio")}, " +
                            "hasFlash=${dict?.get("hasFlash")}, " +
                            "lenses=${dict?.get("availableLenses")})",
                        name = "DivineCamera.Lifecycle"
                    )
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("INIT_EXCEPTION", e.message, e.stackTraceToString())
        }
    }

    private fun disposeCamera(result: Result) {
        try {
            volumeKeyHandler?.release()
            volumeKeyHandler = null
            cameraController?.release()
            cameraController = null
            result.success(null)
        } catch (e: Exception) {
            result.error("DISPOSE_ERROR", e.message, null)
        }
    }

    private fun setFlashMode(mode: String, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val success = controller.setFlashMode(mode)
            result.success(success)
        } catch (e: Exception) {
            result.error("FLASH_ERROR", e.message, null)
        }
    }

    private fun setFocusPoint(x: Float, y: Float, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val success = controller.setFocusPoint(x, y)
            result.success(success)
        } catch (e: Exception) {
            result.error("FOCUS_ERROR", e.message, null)
        }
    }

    private fun setExposurePoint(x: Float, y: Float, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val success = controller.setExposurePoint(x, y)
            result.success(success)
        } catch (e: Exception) {
            result.error("EXPOSURE_ERROR", e.message, null)
        }
    }

    private fun cancelFocusAndMetering(result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val success = controller.cancelFocusAndMetering()
            result.success(success)
        } catch (e: Exception) {
            result.error("FOCUS_ERROR", e.message, null)
        }
    }

    private fun setZoomLevel(level: Float, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            // Map with the applied zoom + available range, null on failure.
            result.success(controller.setZoomLevel(level))
        } catch (e: Exception) {
            result.error("ZOOM_ERROR", e.message, null)
        }
    }

    private fun setVideoStabilizationMode(mode: String, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val success = controller.setVideoStabilizationMode(mode)
            result.success(success)
        } catch (e: Exception) {
            result.error("STABILIZATION_ERROR", e.message, null)
        }
    }

    private fun setPictureSettings(call: MethodCall, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            val state = controller.setPictureSettings(
                exposureOffset = (call.argument<Double>("exposureOffset") ?: 0.0).toFloat(),
                exposureLocked = call.argument<Boolean>("isExposureLocked") ?: false,
                focusLocked = call.argument<Boolean>("isFocusLocked") ?: false,
                whiteBalanceLocked = call.argument<Boolean>("isWhiteBalanceLocked") ?: false,
                whiteBalanceMode = call.argument<String>("whiteBalanceMode") ?: "auto",
                manualExposure = call.argument<Map<String, Any?>>("manualExposure"),
                manualFocus = call.argument<Map<String, Any?>>("manualFocus")
            )
            result.success(state)
        } catch (e: Exception) {
            result.error("PICTURE_SETTINGS_ERROR", e.message, null)
        }
    }

    private fun setLowLightBoostEnabled(enabled: Boolean, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            result.success(controller.setLowLightBoostEnabled(enabled))
        } catch (e: Exception) {
            result.error("LOW_LIGHT_BOOST_ERROR", e.message, null)
        }
    }

    private fun setDualCameraEnabled(enabled: Boolean, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            // Rebinding the cameras can make Bluetooth devices send spurious
            // play/pause events, like a lens switch.
            volumeKeyHandler?.suppressTemporarily(3000)
            controller.setDualCameraEnabled(enabled) { state, error ->
                if (error != null) {
                    result.error("DUAL_CAMERA_ERROR", error, null)
                } else {
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("DUAL_CAMERA_EXCEPTION", e.message, null)
        }
    }

    private fun setSlowMotionFrameRate(frameRate: Int?, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            // A rebind, like a lens switch: Bluetooth devices can send
            // spurious play/pause events meanwhile.
            volumeKeyHandler?.suppressTemporarily(3000)
            controller.setSlowMotionFrameRate(frameRate) { state, error ->
                if (error != null) {
                    result.error("SLOW_MOTION_ERROR", error, null)
                } else {
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("SLOW_MOTION_EXCEPTION", e.message, null)
        }
    }

    private fun setMirrorFrontCameraOutput(enabled: Boolean, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            // A rebind, like a lens switch: see setSlowMotionFrameRate.
            volumeKeyHandler?.suppressTemporarily(3000)
            controller.setMirrorFrontCameraOutput(enabled) { state, error ->
                if (error != null) {
                    result.error("MIRROR_ERROR", error, null)
                } else {
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("MIRROR_EXCEPTION", e.message, null)
        }
    }

    private fun switchCamera(lens: String, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            // Suppress volume/Bluetooth triggers during camera switch.
            // Camera reconfiguration can cause connected Bluetooth devices
            // to send spurious play/pause events that would start recording.
            volumeKeyHandler?.suppressTemporarily(3000)

            controller.switchCamera(lens) { state, error ->
                if (error != null) {
                    result.error("SWITCH_ERROR", error, null)
                } else {
                    val dict = state as? Map<*, *>
                    DivineCameraLog.info(
                        "Camera switched (lens=${dict?.get("lens")})",
                        name = "DivineCamera.Lifecycle"
                    )
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("SWITCH_EXCEPTION", e.message, null)
        }
    }

    private fun startRecording(maxDurationMs: Int?, useCache: Boolean, outputDirectory: String?, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            controller.startRecording(maxDurationMs, useCache, outputDirectory) { error ->
                if (error != null) {
                    result.error("RECORD_START_ERROR", error, null)
                } else {
                    result.success(null)
                }
            }
        } catch (e: Exception) {
            result.error("RECORD_START_EXCEPTION", e.message, null)
        }
    }

    private fun stopRecording(result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            controller.stopRecording { recordingResult, error ->
                if (error != null) {
                    result.error("RECORD_STOP_ERROR", error, null)
                } else {
                    result.success(recordingResult)
                }
            }
        } catch (e: Exception) {
            result.error("RECORD_STOP_EXCEPTION", e.message, null)
        }
    }

    private fun capturePhoto(useCache: Boolean, outputDirectory: String?, result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            controller.capturePhoto(outputDirectory, useCache) { photoResult, error ->
                if (error != null) {
                    result.error("PHOTO_CAPTURE_ERROR", error, null)
                } else {
                    result.success(photoResult)
                }
            }
        } catch (e: Exception) {
            result.error("PHOTO_CAPTURE_EXCEPTION", e.message, null)
        }
    }

    private fun pausePreview(releaseAudio: Boolean, result: Result) {
        try {
            // `releaseAudio = false` marks a transient interruption (the app
            // is still in front), which keeps the camera bound.
            cameraController?.pausePreview(releaseCamera = releaseAudio)
            result.success(null)
        } catch (e: Exception) {
            result.error("PAUSE_ERROR", e.message, null)
        }
    }

    private fun resumePreview(result: Result) {
        try {
            cameraController?.resumePreview { state, error ->
                if (error != null) {
                    result.error("RESUME_ERROR", error, null)
                } else {
                    result.success(state)
                }
            }
        } catch (e: Exception) {
            result.error("RESUME_EXCEPTION", e.message, null)
        }
    }

    private fun getCameraState(result: Result) {
        val controller = cameraController
        if (controller == null) {
            result.error("NOT_INITIALIZED", "Camera not initialized", null)
            return
        }
        try {
            result.success(controller.getCameraState())
        } catch (e: Exception) {
            result.error("STATE_ERROR", e.message, null)
        }
    }

    private fun setRemoteRecordControlEnabled(enabled: Boolean, result: Result) {
        try {
            if (enabled) {
                if (volumeKeyHandler == null) {
                    volumeKeyHandler = VolumeKeyHandler(context, activity) { triggerType ->
                        // Send trigger event to Flutter on main thread
                        mainHandler.post {
                            channel.invokeMethod("onRemoteRecordTrigger", triggerType)
                        }
                    }
                }
                volumeKeyHandler?.setWatchRemoteAvailable(wearRemoteLink?.hasWatchRemote ?: false)
                val success = volumeKeyHandler?.enable(appActive = isActivityInForeground) ?: false
                result.success(success)
            } else {
                volumeKeyHandler?.disable()
                result.success(true)
            }
        } catch (e: Exception) {
            result.error("REMOTE_CONTROL_ERROR", e.message, null)
        }
    }

    private fun setVolumeKeysEnabled(enabled: Boolean, result: Result) {
        try {
            volumeKeyHandler?.setVolumeKeysEnabled(enabled)
            result.success(true)
        } catch (e: Exception) {
            result.error("VOLUME_KEYS_ERROR", e.message, null)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        gravityChannel.setStreamHandler(null)
        gravityStreamHandler?.onCancel(null)
        gravityStreamHandler = null
        releaseLogSinkIfOwned()
        stopWearRemoteLink()
        volumeKeyHandler?.release()
        volumeKeyHandler = null
        cameraController?.release()
        cameraController = null
    }

    private fun observeActivityLifecycle(binding: ActivityPluginBinding) {
        activityLifecycle = (binding.activity as? LifecycleOwner)?.lifecycle
        activityLifecycle?.addObserver(activityLifecycleObserver)
    }

    private fun stopObservingActivityLifecycle() {
        activityLifecycle?.removeObserver(activityLifecycleObserver)
        activityLifecycle = null
        gravityStreamHandler?.setForeground(false)
    }

    /** How the attached activity's display is turned from its natural orientation. */
    @Suppress("DEPRECATION")
    private fun currentDisplayRotation(): Int {
        val activity = activity ?: return Surface.ROTATION_0
        val display = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display
        } else {
            activity.windowManager.defaultDisplay
        }
        return display?.rotation ?: Surface.ROTATION_0
    }

    // Up from the first activity so a watch still showing a recorder from an
    // earlier run of the app learns that it is gone.
    private fun startWearRemoteLink() {
        if (wearRemoteLink != null) return
        wearRemoteLink = WearRemoteLink.create(
            context,
            onShutterAction = { action, stateId ->
                channel.invokeMethod(
                    "onRemoteRecordTrigger",
                    mapOf("trigger" to action, WearRemoteProtocol.STATE_ID to stateId)
                )
            },
            onWatchRemoteChanged = { available ->
                volumeKeyHandler?.setWatchRemoteAvailable(available)
            }
        )?.also { it.start() }
    }

    private fun stopWearRemoteLink() {
        wearRemoteLink?.stop()
        wearRemoteLink = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        observeActivityLifecycle(binding)
        // The UI engine is the one that attaches to an Activity, so this is
        // where diagnostics-sink ownership belongs.
        claimLogSink()
        startWearRemoteLink()
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
        stopObservingActivityLifecycle()
        // Keep the sink: the engine and its method channel survive a config
        // change, and the same UI engine re-attaches via
        // onReattachedToActivityForConfigChanges.
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
        observeActivityLifecycle(binding)
        claimLogSink()
    }

    override fun onDetachedFromActivity() {
        activity = null
        stopObservingActivityLifecycle()
        // Activity is gone (not a config change), so the UI engine no longer
        // owns the diagnostics sink. Ownership-guarded so a background engine's
        // sink — if one had somehow been installed — isn't cleared here.
        releaseLogSinkIfOwned()
        // The config-change path keeps the link: the same engine re-attaches.
        stopWearRemoteLink()
    }
}

internal class OneShotMethodResult(
    private val delegate: Result
) : Result {
    private val replied = AtomicBoolean(false)

    override fun success(result: Any?) {
        if (markReplied()) {
            delegate.success(result)
        }
    }

    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
        if (markReplied()) {
            // Choke point for every error returned to Dart — forward it to the
            // UnifiedLogger so the failure shows up in user bug reports. Fatal
            // native crashes are captured separately by Crashlytics.
            DivineCameraLog.error(
                "$errorCode: ${errorMessage ?: ""}",
                name = "DivineCamera.Plugin"
            )
            delegate.error(errorCode, errorMessage, errorDetails)
        }
    }

    override fun notImplemented() {
        if (markReplied()) {
            delegate.notImplemented()
        }
    }

    private fun markReplied(): Boolean = replied.compareAndSet(false, true)
}
