// ABOUTME: CameraX-based camera controller for Android
// ABOUTME: Handles camera initialization, preview, recording, and controls

package co.openvine.divine_camera

import android.Manifest
import android.annotation.SuppressLint
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.CaptureResult
import android.hardware.camera2.TotalCaptureResult
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.Surface
import android.view.WindowManager
import androidx.camera.camera2.interop.Camera2CameraControl
import androidx.camera.camera2.interop.Camera2CameraInfo
import androidx.camera.camera2.interop.Camera2Interop
import androidx.camera.camera2.interop.CaptureRequestOptions
import androidx.camera.core.*
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.video.*
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.Observer
import com.google.common.util.concurrent.ListenableFuture
import io.flutter.view.TextureRegistry
import java.io.File
import java.text.SimpleDateFormat
import java.util.*
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

private const val TAG = "DivineCameraController"
private const val LENS_SWITCH_HYSTERESIS = 0.03f

/** How a preview [Surface] should be supplied to a CameraX surface request. */
internal enum class SurfaceProvision { CREATE, DECLINE }

/**
 * Controller for CameraX-based camera operations.
 * Handles camera initialization, preview, video recording, and camera controls.
 */
class CameraController(
    private val context: Context,
    private val activity: Activity,
    private val textureRegistry: TextureRegistry
) {
    private var cameraProvider: ProcessCameraProvider? = null
    private var camera: Camera? = null
        set(value) {
            field = value
            // Every bind path (initialize, lens switch, automatic lens change
            // while zooming, stabilization rebind, resume, dual camera) lands
            // here, so the user's picture settings follow the new camera. The
            // new camera meters first: held locks wait until it has settled.
            if (value != null) {
                meteringGate.bind(cameraIdOf(value))
                applyPictureSettings(value, refocus = pictureFocusLocked)
                applyLowLightBoost(value)
            }
        }
    private var preview: Preview? = null
    private var videoCapture: VideoCapture<Recorder>? = null
    private var recording: Recording? = null

    // Still-photo use case for single-frame (stop-motion) capture. Null when the
    // device cannot bind it concurrently with Preview + VideoCapture, in which
    // case photo capture is unavailable but video keeps working.
    private var imageCapture: ImageCapture? = null

    // Flutter's SurfaceProducer (not the deprecated SurfaceTexture API): under
    // Impeller it retains the last rendered frame while CameraX detaches and
    // rebinds during a lens switch, so the preview freezes instead of flashing
    // black — issue #5865.
    private var surfaceProducer: TextureRegistry.SurfaceProducer? = null

    // The outgoing camera's SurfaceProducer during a lens switch. A switch gives
    // the incoming camera a brand-new producer/texture and keeps the old one
    // here so the Dart freeze-gate can keep showing its last (correctly
    // oriented) frame until the new texture is swapped in. Released at the start
    // of the next switch — by then Dart has long swapped off it — and on
    // dispose. This is what fixes the upside-down flash: the outgoing texture
    // never receives the incoming camera's frames, so its rotation can't desync.
    private var retiringSurfaceProducer: TextureRegistry.SurfaceProducer? = null

    private var cameraExecutor: ExecutorService =
        RejectionTolerantExecutorService(Executors.newSingleThreadExecutor())
    private val mainHandler = Handler(Looper.getMainLooper())

    private var currentLens: Int = CameraSelector.LENS_FACING_BACK
    private var currentFlashMode: Int = ImageCapture.FLASH_MODE_OFF
    private var isTorchEnabled: Boolean = false
    private var isRecording: Boolean = false
    private var recordingTrulyStarted: Boolean = false

    // Last observed CameraX audio-source state for the active recording, so we
    // only forward a diagnostic when it transitions (the Status event fires
    // continuously). Reset to the sentinel on each recording Start.
    private var lastAudioState: Int = Int.MIN_VALUE

    // Whether the user asked for capture without the platform's speech-tuned
    // processing (Music mode, #7796). Set per initialize like every other
    // session flag, and read when a Recorder picks its audio source.
    private var prefersUnprocessedAudio: Boolean = false

    // Callback for startRecording - called when recording truly starts or is aborted
    private var startRecordingCallback: ((String?) -> Unit)? = null

    // True while [pausePreview] has unbound the use cases. The camera stays
    // "initialized" (the Flutter texture and use-case objects are kept) so
    // [resumePreview] only has to rebind them.
    private var isPaused: Boolean = false

    // Set when the current Recorder lost its video source mid-recording and
    // can no longer be trusted to start another recording (see
    // [isRecorderUnusableAfterFinalize]). The next resume or recording start
    // binds a fresh one; building any new VideoCapture clears it.
    private var recorderNeedsReplacement: Boolean = false

    // Set by [release]. A recording stopped by the release is not reported to
    // Flutter: the camera is gone, and a late Finalize must not reach the
    // next controller's recording.
    private var isReleased: Boolean = false

    // Screen brightness for front camera "torch" mode
    private var isScreenFlashEnabled: Boolean = false
    private var screenFlashFeatureEnabled: Boolean = true

    // Whether to mirror front camera video output
    private var mirrorFrontCameraOutput: Boolean = true

    // Requested video stabilization mode (cross-platform string). Applied to
    // the shared capture session via Camera2 interop, so it affects both the
    // preview and the recorded file. Defaults to "off" to preserve existing
    // behaviour until the user opts in. Kept across lens switches: a lens that
    // cannot apply it records with off, and the next lens that can gets it
    // back.
    private var requestedStabilizationMode: String = STABILIZATION_OFF

    // Slow motion (see [SlowMotion]): the rate it was asked to record at, kept
    // across lens switches like the stabilization mode, and the rate the bound
    // session records at. A camera that cannot record the requested rate
    // binds normally, so the two differ until a camera that can is bound.
    private var requestedSlowMotionFrameRate: Int? = null

    /** The [retimedBitRateFactor] the current [videoCapture] was built with. */
    private var videoCaptureBitRateFactor = 1
    private var activeSlowMotionFrameRate: Int? = null
    // The slow-motion rates of every camera bound so far, by camera id. Found
    // before the first bind of a camera, while its use cases are unbound.
    private val slowMotionFrameRatesByCamera = mutableMapOf<String, List<Int>>()
    // The rates each camera records only through [HighSpeedCamera], by camera
    // id: CameraX offers no high-speed recording there.
    private val highSpeedConfigsByCamera =
        mutableMapOf<String, Map<Int, HighSpeedCamera.Config>>()
    // The Camera2 session that runs instead of CameraX while such a rate is
    // bound. [camera] then is bound without use cases, which keeps it closed
    // and still answers for its info.
    private var highSpeed: HighSpeedCamera? = null

    // Dual-camera capture: the front and the back camera bound at once
    // through CameraX's concurrent-camera mode. [camera] / [preview] /
    // [videoCapture] / [surfaceProducer] keep meaning the main camera, the one
    // that fills the preview and records with sound; the `secondary*` set is
    // the other camera, which records a silent file of every take. A swap
    // exchanges the two sets without rebinding: each camera keeps its use
    // cases and texture, only the roles change.
    private var isDualCameraEnabled: Boolean = false
    private var secondaryCamera: Camera? = null
    private var secondaryPreview: Preview? = null
    private var secondaryVideoCapture: VideoCapture<Recorder>? = null
    private var secondarySurfaceProducer: TextureRegistry.SurfaceProducer? = null
    private var secondaryLensType: String = "front"
    private var secondaryVideoWidth: Int = 720
    private var secondaryVideoHeight: Int = 1280
    private var secondaryAspectRatio: Float = 9f / 16f
    // The second camera's recording of the current take (see
    // [startSecondaryRecording] / [awaitSecondaryTake]).
    private var secondaryTake: SecondaryTake? = null
    // When the main take's first frame was recorded, on the elapsed-realtime
    // clock; lines the second camera's file up with it.
    private var mainRecordingStartNs: Long = Long.MAX_VALUE

    // Auto flash mode - checks brightness once when recording starts
    private var isAutoFlashMode: Boolean = false
    private var autoFlashTorchEnabled: Boolean = false
    
    // Camera2 Interop for exposure measurement (no ImageAnalysis needed)
    // These values are continuously updated from CaptureResult
    private var currentIso: Int = 100
    private var currentExposureTime: Long = 0L  // nanoseconds
    // Where the lens is, in Camera2 diopters (0 = infinity), so manual focus
    // can start from where autofocus had it.
    @Volatile private var currentFocusDistance: Float = 0f
    // Thresholds for "dark" detection:
    // Front camera: Lower thresholds - screen flash helps even in moderate darkness
    // Back camera: Higher thresholds - real flash is more aggressive, only for true darkness
    private val frontCameraIsoThreshold: Int = 650
    private val frontCameraExposureThreshold: Long = 20_000_000L  // 20ms
    private val backCameraIsoThreshold: Int = 800
    private val backCameraExposureThreshold: Long = 40_000_000L  // 40ms
    
    // Camera2 CaptureCallback to monitor exposure values continuously
    private val exposureCaptureCallback = object : CameraCaptureSession.CaptureCallback() {
        override fun onCaptureCompleted(
            session: CameraCaptureSession,
            request: CaptureRequest,
            result: TotalCaptureResult
        ) {
            // Extract exposure values from capture result
            result.get(CaptureResult.SENSOR_SENSITIVITY)?.let { iso ->
                currentIso = iso
            }
            result.get(CaptureResult.SENSOR_EXPOSURE_TIME)?.let { exposureTime ->
                currentExposureTime = exposureTime
            }
            result.get(CaptureResult.LENS_FOCUS_DISTANCE)?.let { distance ->
                currentFocusDistance = distance
            }
            if (!meteringGate.isSettled) checkMeteringSettled(session, result)

            // Frames after a lens switch: let a few settle so the incoming
            // camera's pixels are actually on its fresh texture before resolving
            // the switch — otherwise the UI swaps onto a still-empty (black)
            // texture. Until then the old frozen frame stays on screen.
            onFirstFrameAfterSwitch?.let { completion ->
                if (switchSettleFramesRemaining > 0) {
                    switchSettleFramesRemaining--
                } else {
                    onFirstFrameAfterSwitch = null
                    completion()
                }
            }
            onNextMainFrame?.let { action ->
                onNextMainFrame = null
                action()
            }
        }
    }

    private var minZoom: Float = 1.0f
    private var maxZoom: Float = 1.0f
    private var currentZoom: Float = 1.0f

    // Auto lens switching: unified virtual zoom across back lenses
    private var autoLensSwitchRequested: Boolean = true
    private var autoLensSwitchEnabled: Boolean = false
    private var isAutoSwitching: Boolean = false

    // Focal lengths from Camera2 (mm)
    private var mainCameraFocalLength: Float = 0f
    private var ultraWideCameraFocalLength: Float = 0f
    private var telephotoCameraFocalLength: Float = 0f

    // Zoom ratios relative to main (main = 1.0)
    private var ultraWideZoomRatio: Float = 0.5f
    private var telephotoZoomRatio: Float = 2.0f

    // Virtual zoom (1.0 = main at native 1x)
    private var virtualMinZoom: Float = 1.0f
    private var virtualMaxZoom: Float = 1.0f
    private var virtualCurrentZoom: Float = 1.0f

    // Native max zoom estimates (Camera2 SCALER_AVAILABLE_MAX_DIGITAL_ZOOM)
    private var ultraWideNativeMaxZoom: Float = 8.0f
    private var mainNativeMaxZoom: Float = 10.0f
    private var telephotoNativeMaxZoom: Float = 10.0f

    // Portrait-Modus: 9:16, 1080x1920
    private var aspectRatio: Float = 9f / 16f
    private var videoWidth: Int = 1080
    private var videoHeight: Int = 1920

    private var hasFrontCamera: Boolean = false
    private var hasBackCamera: Boolean = false
    private var hasFlash: Boolean = false
    private var isFocusPointSupported: Boolean = false
    private var isExposurePointSupported: Boolean = false
    
    // Multi-lens support: camera IDs for each lens type
    private var frontCameraId: String? = null
    private var frontUltraWideCameraId: String? = null
    private var backCameraId: String? = null
    private var ultraWideCameraId: String? = null
    private var telephotoCameraId: String? = null
    private var macroCameraId: String? = null
    
    // Track current lens type (more granular than just front/back)
    private var currentLensType: String = "back"

    // Picture settings from the recorder's settings page. They outlive a
    // rebind and reset when the camera flips between front and back.
    private var pictureExposureOffset: Float = 0f
    private var pictureExposureLocked: Boolean = false
    private var pictureFocusLocked: Boolean = false
    private var pictureWhiteBalanceLocked: Boolean = false
    private var pictureWhiteBalanceMode: String = WHITE_BALANCE_AUTO
    // The ISO and exposure time the user chose for manual exposure, kept
    // across lens changes. It turns auto exposure off, and with it exposure
    // compensation, the exposure lock, the low-light boost and auto flash.
    private val manualExposureSetting = ManualExposureSetting()
    private val pictureManualExposure: ManualExposure?
        get() = manualExposureSetting.chosen
    // The lens position manual focus holds, from near (0) to far (1), or null
    // for autofocus. It replaces the focus lock.
    private var pictureManualFocusPosition: Float? = null

    // The microphone kind the user chose on the settings page (see
    // AudioInputSource.kt), or null to let the source pick. Read by every
    // Recorder build.
    private var preferredAudioInput: String? = null

    // Whether this controller holds a Bluetooth SCO link open for a chosen
    // classic Bluetooth headset.
    private var holdsBluetoothScoLink = false

    // The user's low-light boost choice. Applied to every bound camera that
    // supports it, while no torch is lit and only one camera runs: CameraX
    // refuses a torch while the boost is on, and the boost is not meant for
    // a concurrent pair.
    private var lowLightBoostRequested: Boolean = false

    // The camera whose boost state is logged, so a rebind moves the observer.
    private var lowLightBoostObservedInfo: CameraInfo? = null
    private val lowLightBoostObserver = Observer<Int> { state ->
        // The boost drops the frame rate in the dark (to 10 fps at worst), so
        // a report of choppy clips needs to say when it was boosting.
        val name = when (state) {
            LowLightBoostState.ACTIVE -> "active"
            LowLightBoostState.INACTIVE -> "on, waiting for a dark scene"
            else -> "off"
        }
        DivineCameraLog.info("Low-light boost: $name", name = "DivineCamera.LowLight")
    }

    // The last tapped focus point (sensor-normalized), where a focus lock
    // focuses before it holds. Null means the center.
    private var lastFocusPoint: Pair<Float, Float>? = null

    // Whether the bound camera has metered its scene. Until then the held
    // locks stay off, and [applyPictureSettings] runs again once it settles.
    private val meteringGate =
        MeteringSettleGate(SWITCH_SETTLE_FRAMES, METERING_SETTLE_MAX_FRAMES)

    private var recordingStartTime: Long = 0
    private var currentRecordingFile: File? = null
    private var videoQuality: Quality = Quality.FHD
    private val stopArbiter = RecordingStopArbiter(mainHandler)

    // Fires once the incoming camera has produced enough frames after a lens
    // switch (see [switchSettleFramesRemaining]) to resolve the switch. The
    // incoming camera renders onto a brand-new texture, so completing before it
    // carries real pixels would swap the UI onto an empty (black) texture;
    // waiting also keeps the frozen old frame — with its own correct rotation —
    // on screen until then (#5865). Written on the main thread, read on the
    // Camera2 capture thread, so it must be @Volatile.
    @Volatile
    private var onFirstFrameAfterSwitch: (() -> Unit)? = null

    // Preview frames still to let pass before [onFirstFrameAfterSwitch] resolves
    // the switch — see [SWITCH_SETTLE_FRAMES]. Written on the main thread when a
    // switch starts, decremented on the Camera2 capture thread, so @Volatile.
    @Volatile
    private var switchSettleFramesRemaining: Int = 0

    // Fires on the main camera's next frame; see [whenMainCameraStreams].
    // Written on the main thread, read on the Camera2 capture thread.
    @Volatile
    private var onNextMainFrame: (() -> Unit)? = null

    // Quality fallback: when the hardware encoder rejects the requested quality
    // (e.g. device falsely reports FHD support), retry with lower quality.
    private var encoderRetryCount: Int = 0
    private var pendingRecordingParams: RecordingParams? = null

    private data class RecordingParams(
        val maxDurationMs: Int?,
        val useCache: Boolean,
        val outputDirectory: String?,
        val callback: (String?) -> Unit
    )

    /**
     * Which physical cameras back each lens type, derived once from
     * `CameraCharacteristics`. The set of cameras does not change while the
     * process lives, so a fresh controller (one per initialize) reuses it
     * instead of querying every camera's characteristics again.
     */
    private data class CameraInventory(
        val hasFrontCamera: Boolean,
        val hasBackCamera: Boolean,
        val frontCameraId: String?,
        val frontUltraWideCameraId: String?,
        val backCameraId: String?,
        val ultraWideCameraId: String?,
        val telephotoCameraId: String?,
        val macroCameraId: String?,
        val mainCameraFocalLength: Float,
        val ultraWideCameraFocalLength: Float,
        val telephotoCameraFocalLength: Float,
        val mainNativeMaxZoom: Float,
        val ultraWideNativeMaxZoom: Float,
        val telephotoNativeMaxZoom: Float,
    )

    companion object {
        private const val MAX_ENCODER_RETRIES = 2

        // Process-wide result of the camera scan; see [CameraInventory].
        @Volatile
        private var cachedInventory: CameraInventory? = null

        // Safety net: resolve a lens switch even if the incoming camera never
        // reports a frame (rare device quirk), so `await switchCamera` on the
        // Dart side can't hang forever.
        private const val SWITCH_FIRST_FRAME_TIMEOUT_MS = 1200L

        // How long turning dual capture on waits for the main camera to
        // stream before it binds both cameras anyway.
        private const val STREAM_WAIT_TIMEOUT_MS = 600L

        // Preview frames to let pass after a lens switch before resolving it.
        // The incoming camera renders onto a fresh texture; its capture result
        // completes a frame or two before those pixels reach the surface, so
        // resolving on the very first completion would swap the UI onto a still-
        // empty (black) texture. A few settle frames guarantee real pixels are
        // there before the swap. The extra frozen frames are hidden by the
        // switch blur, so they're imperceptible.
        private const val SWITCH_SETTLE_FRAMES = 3

        // Longest a freshly bound camera meters before held exposure and white
        // balance locks are written anyway, in preview frames (about two
        // seconds): a flickering scene may never report converged.
        private const val METERING_SETTLE_MAX_FRAMES = 60

        // Longest the main take's result waits for the second camera's file
        // of a dual-camera take before it goes out without it.
        private const val SECONDARY_FINALIZE_TIMEOUT_MS = 3000L

        // Canonical cross-platform stabilization mode strings, shared with the
        // iOS/macOS implementations so the Dart layer speaks one vocabulary.
        const val STABILIZATION_OFF = "off"
        const val STABILIZATION_STANDARD = "standard"
        const val STABILIZATION_CINEMATIC = "cinematic"
        const val STABILIZATION_CINEMATIC_EXTENDED = "cinematicExtended"
        const val STABILIZATION_PREVIEW_OPTIMIZED = "previewOptimized"
        const val STABILIZATION_LOW_LATENCY = "lowLatency"
        const val STABILIZATION_AUTO = "auto"

        // Cross-platform white balance mode strings and their Camera2 modes.
        const val WHITE_BALANCE_AUTO = "auto"
        private val WHITE_BALANCE_MODES = listOf(
            WHITE_BALANCE_AUTO to CameraMetadata.CONTROL_AWB_MODE_AUTO,
            "daylight" to CameraMetadata.CONTROL_AWB_MODE_DAYLIGHT,
            "cloudy" to CameraMetadata.CONTROL_AWB_MODE_CLOUDY_DAYLIGHT,
            "incandescent" to CameraMetadata.CONTROL_AWB_MODE_INCANDESCENT,
            "fluorescent" to CameraMetadata.CONTROL_AWB_MODE_FLUORESCENT,
        )

        private val CANONICAL_STABILIZATION_MODES = setOf(
            STABILIZATION_OFF,
            STABILIZATION_STANDARD,
            STABILIZATION_CINEMATIC,
            STABILIZATION_CINEMATIC_EXTENDED,
            STABILIZATION_PREVIEW_OPTIMIZED,
            STABILIZATION_LOW_LATENCY,
            STABILIZATION_AUTO,
        )

        /**
         * Decides how a preview surface request should be fulfilled.
         *
         * The Flutter surface producer can be released between registering a
         * surface provider and CameraX actually dispatching the request. When
         * no producer is available the caller must [DECLINE] the request via
         * `willNotProvideSurface()` rather than provide a null surface;
         * otherwise [CREATE] fetches the current surface from the producer.
         *
         * The surface is always re-fetched from the producer rather than
         * cached: a cross-lens resolution change applied via `setSize()` is
         * materialised lazily by `ImageReaderSurfaceProducer` inside
         * `getSurface()`, so reusing a cached surface would strand the preview
         * on the previous lens's reader for the session.
         */
        internal fun decideSurfaceProvision(
            hasTexture: Boolean,
        ): SurfaceProvision =
            if (hasTexture) SurfaceProvision.CREATE else SurfaceProvision.DECLINE

        /**
         * Whether a finalized recording ended without anyone asking for it, so
         * Flutter has to hear about it through the auto-stop listener.
         *
         * CameraX finalizes on its own when the video source goes inactive —
         * the app went to the background, or the camera was taken away. Once
         * Flutter was told the recording started ([trulyStarted]), nothing
         * else would tell it the recording is over: the UI would keep a
         * running timer, and the captured part would stay an orphan file
         * (#10199). A Dart stop, the max-duration auto-stop and a release are
         * all [stopRequested] and report through their own paths.
         */
        internal fun isUnsolicitedFinalize(
            trulyStarted: Boolean,
            stopRequested: Boolean,
        ): Boolean = trulyStarted && !stopRequested

        /**
         * Whether the file a finalized recording left behind is a playable
         * take. CameraX keeps the frames recorded before a lost video source
         * or a reached limit, but documents the output of an unknown, encoder
         * or recorder error as not properly constructed. CameraX also stops
         * on its own for those, so an unrequested finalize must not hand that
         * file to Flutter as the take: it would be saved to the draft and
         * attested like a real recording.
         */
        internal fun isFinalizedOutputPlayable(finalizeError: Int): Boolean =
            when (finalizeError) {
                VideoRecordEvent.Finalize.ERROR_NONE,
                VideoRecordEvent.Finalize.ERROR_SOURCE_INACTIVE,
                VideoRecordEvent.Finalize.ERROR_INSUFFICIENT_STORAGE,
                VideoRecordEvent.Finalize.ERROR_FILE_SIZE_LIMIT_REACHED,
                VideoRecordEvent.Finalize.ERROR_DURATION_LIMIT_REACHED -> true
                else -> false
            }

        /**
         * Whether a recording that stopped before its first keyframe should be
         * retried at a lower quality. That is how a hardware encoder that
         * rejects the requested resolution shows up, but a video source that
         * went inactive (the app went to the background) is not an encoder
         * failure, and retrying would rebuild the camera in the background at
         * a needlessly lower quality.
         */
        internal fun shouldRetryStartAtLowerQuality(finalizeError: Int): Boolean =
            finalizeError != VideoRecordEvent.Finalize.ERROR_NONE &&
                finalizeError != VideoRecordEvent.Finalize.ERROR_SOURCE_INACTIVE

        /**
         * Whether the Recorder that produced a finalized recording has to be
         * replaced before it can record again.
         *
         * When CameraX (1.5.3, unchanged in 1.6.1) stops a recording because
         * the video source went inactive, the Recorder keeps the dead encoder
         * surface as its active surface. The next time the source goes
         * inactive — any unbind, such as the pause on the way back from the
         * background — it waits for a reset that never comes, and every later
         * recording stays in PENDING_RECORDING ("need reset flag = true")
         * until the camera is reopened (#10199). A Recorder that was already
         * swapped out ([isCurrentRecorder] false, e.g. by a lens switch) is
         * gone anyway.
         */
        internal fun isRecorderUnusableAfterFinalize(
            finalizeError: Int,
            isCurrentRecorder: Boolean,
        ): Boolean = isCurrentRecorder &&
            finalizeError == VideoRecordEvent.Finalize.ERROR_SOURCE_INACTIVE

        /** Returns the next lower quality, or null if already at minimum. */
        fun lowerQuality(current: Quality): Quality? = when (current) {
            Quality.UHD -> Quality.FHD
            Quality.FHD -> Quality.HD
            Quality.HIGHEST -> Quality.FHD
            Quality.HD -> Quality.SD
            else -> null
        }

        /** True when [mode] is one of the recognised stabilization strings. */
        fun isCanonicalStabilizationMode(mode: String): Boolean =
            mode in CANONICAL_STABILIZATION_MODES

        /**
         * Builds the supported cross-platform stabilization mode strings from
         * the device's `CONTROL_AVAILABLE_VIDEO_STABILIZATION_MODES`. "off" is
         * always present.
         *
         * Android exposes only two real EIS levels, so the menu surfaces at most
         * two active rungs: "standard" ([onSupported] →
         * `CONTROL_VIDEO_STABILIZATION_MODE_ON`, basic) and "cinematic"
         * ([previewStabilizationSupported] → `PREVIEW_STABILIZATION`, strong,
         * preview AND recording). The finer iOS tiers (`cinematicExtended`,
         * `previewOptimized`, `lowLatency`, `auto`) would map to the identical
         * underlying mode, so they're omitted here to avoid duplicate-looking
         * menu entries.
         */
        fun buildStabilizationModeList(
            onSupported: Boolean,
            previewStabilizationSupported: Boolean,
        ): List<String> {
            val result = mutableListOf(STABILIZATION_OFF)
            if (onSupported) result.add(STABILIZATION_STANDARD)
            if (previewStabilizationSupported) {
                result.add(STABILIZATION_CINEMATIC)
            }
            return result
        }

        /**
         * Derives the supported cross-platform stabilization mode strings from
         * the device's `CONTROL_AVAILABLE_VIDEO_STABILIZATION_MODES`.
         */
        fun availableVideoStabilizationModes(
            availableModes: IntArray?,
        ): List<String> = buildStabilizationModeList(
            onSupported = availableModes?.contains(
                CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_ON
            ) == true,
            previewStabilizationSupported = availableModes?.contains(
                CameraMetadata
                    .CONTROL_VIDEO_STABILIZATION_MODE_PREVIEW_STABILIZATION
            ) == true,
        )

        /**
         * Resolves [requested] into the raw Camera2
         * `CONTROL_VIDEO_STABILIZATION_MODE` value (0=off, 1=on/basic EIS,
         * 2=preview stabilization) for a lens with the given support. A mode
         * the lens cannot apply resolves to off.
         */
        fun camera2StabilizationMode(
            requested: String,
            onSupported: Boolean,
            previewSupported: Boolean,
        ): Int {
            val off = CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_OFF
            val on = CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_ON
            val preview = CameraMetadata
                .CONTROL_VIDEO_STABILIZATION_MODE_PREVIEW_STABILIZATION
            return when (requested) {
                STABILIZATION_STANDARD -> if (onSupported) on else off
                STABILIZATION_CINEMATIC,
                STABILIZATION_CINEMATIC_EXTENDED,
                STABILIZATION_PREVIEW_OPTIMIZED,
                STABILIZATION_LOW_LATENCY,
                STABILIZATION_AUTO -> when {
                    previewSupported -> preview
                    onSupported -> on
                    else -> off
                }
                else -> off
            }
        }

        /**
         * The mode to report for [requested] on a lens with the given
         * support: the request itself, or off where the lens applies none of
         * it, which is what the camera then records with.
         */
        fun reportedStabilizationMode(
            requested: String,
            onSupported: Boolean,
            previewSupported: Boolean,
        ): String {
            val resolved =
                camera2StabilizationMode(requested, onSupported, previewSupported)
            return if (resolved == CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_OFF) {
                STABILIZATION_OFF
            } else {
                requested
            }
        }
    }

    /** Listener for auto-stop events, set by the plugin. */
    var onAutoStopListener: ((Map<String, Any?>) -> Unit)? = null

    /**
     * Listener called on the main thread whenever the screen flash turns on or
     * off, so Flutter can light the UI around the preview while it is on.
     */
    var onScreenFlashChangedListener: ((Boolean) -> Unit)? = null

    /**
     * Initializes the camera with the specified lens and video quality.
     */
    fun initialize(
        lens: String,
        quality: String,
        enableScreenFlash: Boolean = true,
        mirrorFrontCameraOutput: Boolean = true,
        enableAutoLensSwitch: Boolean = true,
        preferUnprocessedAudio: Boolean = false,
        videoStabilizationMode: String = STABILIZATION_OFF,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        DivineCameraLog.d(TAG, "Initializing camera with lens: $lens, quality: $quality, enableScreenFlash: $enableScreenFlash, mirrorFrontCameraOutput: $mirrorFrontCameraOutput, autoLensSwitch: $enableAutoLensSwitch, unprocessedAudio: $preferUnprocessedAudio, stabilization: $videoStabilizationMode (portrait mode 1080x1920)")

        screenFlashFeatureEnabled = enableScreenFlash
        resetPictureSettings()
        this.mirrorFrontCameraOutput = mirrorFrontCameraOutput
        this.autoLensSwitchRequested = enableAutoLensSwitch
        this.prefersUnprocessedAudio = preferUnprocessedAudio

        // Map lens string to lens type and facing
        currentLensType = lens
        currentLens = getLensFacingForType(lens)

        videoQuality = when (quality) {
            "sd" -> Quality.SD
            "hd" -> Quality.HD
            "fhd" -> Quality.FHD
            "uhd" -> Quality.UHD
            "highest" -> Quality.HIGHEST
            "lowest" -> Quality.LOWEST
            else -> Quality.FHD
        }

        checkCameraAvailability()

        // Fallback to available camera if requested camera is not available
        val requestedCameraId = getCameraIdForLens(currentLensType)
        if (requestedCameraId == null) {
            // Fallback: try back camera first, then front
            if (hasBackCamera) {
                DivineCameraLog.w(TAG, "Requested lens $lens not available, falling back to back camera")
                currentLensType = "back"
                currentLens = CameraSelector.LENS_FACING_BACK
            } else if (hasFrontCamera) {
                DivineCameraLog.w(TAG, "Requested lens $lens not available, falling back to front camera")
                currentLensType = "front"
                currentLens = CameraSelector.LENS_FACING_FRONT
            }
        }

        // Applied by the first bind below. Setting it after initialize instead
        // would rebind the whole camera a second time just to change it. Kept
        // even when the opening lens cannot apply it, so switching to a lens
        // that can turns it on.
        requestedStabilizationMode =
            if (isCanonicalStabilizationMode(videoStabilizationMode)) {
                videoStabilizationMode
            } else {
                STABILIZATION_OFF
            }

        val cameraProviderFuture = ProcessCameraProvider.getInstance(context)
        cameraProviderFuture.addListener({
            try {
                cameraProvider = cameraProviderFuture.get()
                DivineCameraLog.d(TAG, "Camera provider obtained")
                startCamera { state, error ->
                    if (state == null) {
                        callback(null, error)
                    } else {
                        // The preview texture is black until the camera's
                        // first pictures are on it.
                        completeOnSettledFrames(callback)
                    }
                }
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "Failed to get camera provider", e)
                mainHandler.post {
                    callback(null, "Failed to get camera provider: ${e.message}")
                }
            }
        }, ContextCompat.getMainExecutor(context))
    }

    /**
     * Checks which cameras are available on the device.
     * Detects front, back, ultra-wide, telephoto, and macro cameras.
     */
    private fun checkCameraAvailability() {
        cachedInventory?.let {
            applyInventory(it)
            return
        }
        try {
            val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            
            // Track focal lengths for cameras to determine lens types
            val backCameraFocalLengths = mutableMapOf<String, Float>()
            val frontCameraFocalLengths = mutableMapOf<String, Float>()
            
            for (cameraId in cameraManager.cameraIdList) {
                val characteristics = cameraManager.getCameraCharacteristics(cameraId)
                val facing = characteristics.get(CameraCharacteristics.LENS_FACING)
                val focalLengths = characteristics.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
                val capabilities = characteristics.get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)
                
                // Check if this is a logical camera (multi-camera on newer devices)
                val isLogicalCamera = capabilities?.contains(
                    CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_LOGICAL_MULTI_CAMERA
                ) == true
                
                when (facing) {
                    CameraCharacteristics.LENS_FACING_FRONT -> {
                        val primaryFocalLength = focalLengths?.firstOrNull() ?: 0f
                        frontCameraFocalLengths[cameraId] = primaryFocalLength
                        DivineCameraLog.d(TAG, "Front camera $cameraId: focalLength=$primaryFocalLength, logical=$isLogicalCamera")
                    }
                    CameraCharacteristics.LENS_FACING_BACK -> {
                        // Get the primary focal length for this camera
                        val primaryFocalLength = focalLengths?.firstOrNull() ?: 0f
                        backCameraFocalLengths[cameraId] = primaryFocalLength
                        DivineCameraLog.d(TAG, "Back camera $cameraId: focalLength=$primaryFocalLength, logical=$isLogicalCamera")
                    }
                }
            }
            
            // Analyze front cameras by focal length
            if (frontCameraFocalLengths.isNotEmpty()) {
                val sorted = frontCameraFocalLengths.entries.sortedByDescending { it.value }
                
                // The camera with the longer focal length is the "normal" front camera
                // The camera with the shorter focal length is the ultra-wide front camera
                hasFrontCamera = true
                frontCameraId = sorted.first().key
                
                if (sorted.size > 1) {
                    // Second camera (shorter focal length) is front ultra-wide
                    val ultraWideCandidate = sorted.last()
                    if (ultraWideCandidate.value < sorted.first().value - 0.3f) {
                        frontUltraWideCameraId = ultraWideCandidate.key
                        DivineCameraLog.d(TAG, "Front ultra-wide camera detected: ${ultraWideCandidate.key}")
                    }
                }
            }
            
            // Analyze back cameras by focal length to determine type
            if (backCameraFocalLengths.isNotEmpty()) {
                // Sort by focal length
                val sorted = backCameraFocalLengths.entries.sortedBy { it.value }
                
                // Find the "normal" lens (typically around 4-6mm on smartphones)
                // This is usually the primary back camera
                val normalRange = 3.0f..8.0f
                val normalCamera = sorted.find { it.value in normalRange }
                
                if (normalCamera != null) {
                    hasBackCamera = true
                    backCameraId = normalCamera.key
                    mainCameraFocalLength = normalCamera.value

                    // Read main camera's max digital zoom
                    try {
                        val mainChars = cameraManager
                            .getCameraCharacteristics(normalCamera.key)
                        mainNativeMaxZoom = mainChars.get(
                            CameraCharacteristics
                                .SCALER_AVAILABLE_MAX_DIGITAL_ZOOM
                        ) ?: 10.0f
                    } catch (e: Exception) {
                        DivineCameraLog.w(TAG, "Could not read main camera max zoom", e)
                    }
                    
                    // Cameras with shorter focal length are ultra-wide
                    sorted.filter { it.value < normalCamera.value - 0.5f && it.key != normalCamera.key }
                        .maxByOrNull { it.value }?.let {
                            ultraWideCameraId = it.key
                            ultraWideCameraFocalLength = it.value
                            DivineCameraLog.d(TAG, "Ultra-wide camera detected: ${it.key} (focal=${it.value}mm)")
                            try {
                                val uwChars = cameraManager
                                    .getCameraCharacteristics(it.key)
                                ultraWideNativeMaxZoom = uwChars.get(
                                    CameraCharacteristics
                                        .SCALER_AVAILABLE_MAX_DIGITAL_ZOOM
                                ) ?: 8.0f
                            } catch (e: Exception) {
                                DivineCameraLog.w(TAG, "Could not read ultra-wide max zoom", e)
                            }
                        }
                    
                    // Cameras with longer focal length are telephoto
                    sorted.filter { it.value > normalCamera.value + 1.0f && it.key != normalCamera.key }
                        .minByOrNull { it.value }?.let {
                            telephotoCameraId = it.key
                            telephotoCameraFocalLength = it.value
                            DivineCameraLog.d(TAG, "Telephoto camera detected: ${it.key} (focal=${it.value}mm)")
                            try {
                                val teleChars = cameraManager
                                    .getCameraCharacteristics(it.key)
                                telephotoNativeMaxZoom = teleChars.get(
                                    CameraCharacteristics
                                        .SCALER_AVAILABLE_MAX_DIGITAL_ZOOM
                                ) ?: 10.0f
                            } catch (e: Exception) {
                                DivineCameraLog.w(TAG, "Could not read telephoto max zoom", e)
                            }
                        }
                } else if (sorted.isNotEmpty()) {
                    // Fallback: use the first back camera as main
                    hasBackCamera = true
                    backCameraId = sorted.first().key
                    mainCameraFocalLength = sorted.first().value
                }
                
                // Check for macro capability (often detected by very short minimum focus distance)
                for ((cameraId, _) in sorted) {
                    val chars = cameraManager.getCameraCharacteristics(cameraId)
                    val minFocusDistance = chars.get(CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE)
                    // Macro cameras typically have minimum focus distance > 10 diopters (< 10cm focus)
                    if (minFocusDistance != null && minFocusDistance > 10.0f && cameraId != backCameraId) {
                        macroCameraId = cameraId
                        DivineCameraLog.d(TAG, "Macro camera detected: $cameraId (minFocusDist=$minFocusDistance)")
                        break
                    }
                }
            }
            
            DivineCameraLog.d(TAG, "Camera availability: front=$hasFrontCamera, " +
                "frontUltraWide=${frontUltraWideCameraId != null}, back=$hasBackCamera, " +
                "ultraWide=${ultraWideCameraId != null}, telephoto=${telephotoCameraId != null}, " +
                "macro=${macroCameraId != null}")

            // An empty scan is not cached: the camera service can briefly
            // report no cameras while it is still coming up.
            if (hasFrontCamera || hasBackCamera) {
                cachedInventory = CameraInventory(
                    hasFrontCamera = hasFrontCamera,
                    hasBackCamera = hasBackCamera,
                    frontCameraId = frontCameraId,
                    frontUltraWideCameraId = frontUltraWideCameraId,
                    backCameraId = backCameraId,
                    ultraWideCameraId = ultraWideCameraId,
                    telephotoCameraId = telephotoCameraId,
                    macroCameraId = macroCameraId,
                    mainCameraFocalLength = mainCameraFocalLength,
                    ultraWideCameraFocalLength = ultraWideCameraFocalLength,
                    telephotoCameraFocalLength = telephotoCameraFocalLength,
                    mainNativeMaxZoom = mainNativeMaxZoom,
                    ultraWideNativeMaxZoom = ultraWideNativeMaxZoom,
                    telephotoNativeMaxZoom = telephotoNativeMaxZoom,
                )
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Error checking camera availability", e)
        }
    }

    /** Restores the fields [checkCameraAvailability] derives from a scan. */
    private fun applyInventory(inventory: CameraInventory) {
        hasFrontCamera = inventory.hasFrontCamera
        hasBackCamera = inventory.hasBackCamera
        frontCameraId = inventory.frontCameraId
        frontUltraWideCameraId = inventory.frontUltraWideCameraId
        backCameraId = inventory.backCameraId
        ultraWideCameraId = inventory.ultraWideCameraId
        telephotoCameraId = inventory.telephotoCameraId
        macroCameraId = inventory.macroCameraId
        mainCameraFocalLength = inventory.mainCameraFocalLength
        ultraWideCameraFocalLength = inventory.ultraWideCameraFocalLength
        telephotoCameraFocalLength = inventory.telephotoCameraFocalLength
        mainNativeMaxZoom = inventory.mainNativeMaxZoom
        ultraWideNativeMaxZoom = inventory.ultraWideNativeMaxZoom
        telephotoNativeMaxZoom = inventory.telephotoNativeMaxZoom
    }

    /**
     * Returns a list of available lens types on this device.
     */
    private fun getAvailableLenses(): List<String> {
        // Dual capture runs one front and one back camera; other lenses
        // would need the cameras rebound one at a time.
        if (isDualCameraEnabled) return listOf("front", "back")
        val lenses = mutableListOf<String>()
        if (hasFrontCamera) lenses.add("front")
        if (frontUltraWideCameraId != null) lenses.add("frontUltraWide")
        if (hasBackCamera) lenses.add("back")
        if (ultraWideCameraId != null) lenses.add("ultraWide")
        if (telephotoCameraId != null) lenses.add("telephoto")
        if (macroCameraId != null) lenses.add("macro")
        return lenses
    }
    
    /**
     * Gets metadata for the currently active camera lens.
     */
    private fun getCurrentLensMetadata(): Map<String, Any?>? {
        val cameraId = getCameraIdForLens(currentLensType) ?: return null
        return try {
            val cameraManager = context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val chars = cameraManager.getCameraCharacteristics(cameraId)
            extractCameraMetadata(chars, currentLensType, cameraId)
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to get metadata for current lens $currentLensType", e)
            null
        }
    }

    /**
     * Extracts metadata from CameraCharacteristics for a specific camera.
     */
    private fun extractCameraMetadata(
        chars: CameraCharacteristics,
        lensType: String,
        cameraId: String
    ): Map<String, Any?> {
        // Focal lengths (mm)
        val focalLengths = chars.get(CameraCharacteristics.LENS_INFO_AVAILABLE_FOCAL_LENGTHS)
        val focalLength = focalLengths?.firstOrNull()?.toDouble()
        
        // Apertures (f-number)
        val apertures = chars.get(CameraCharacteristics.LENS_INFO_AVAILABLE_APERTURES)
        val aperture = apertures?.firstOrNull()?.toDouble()
        
        // Sensor physical size (mm)
        val sensorSize = chars.get(CameraCharacteristics.SENSOR_INFO_PHYSICAL_SIZE)
        val sensorWidth = sensorSize?.width?.toDouble()
        val sensorHeight = sensorSize?.height?.toDouble()
        
        // Sensor pixel dimensions
        val pixelArraySize = chars.get(CameraCharacteristics.SENSOR_INFO_PIXEL_ARRAY_SIZE)
        val pixelArrayWidth = pixelArraySize?.width
        val pixelArrayHeight = pixelArraySize?.height
        
        // Minimum focus distance (diopters: 1/distance in meters)
        val minFocusDistance = chars.get(CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE)?.toDouble()
        
        // Calculate 35mm equivalent focal length
        // 35mm full frame diagonal = 43.27mm
        // Smartphone sensor diagonal = sqrt(width^2 + height^2)
        val focalLengthEquivalent35mm = if (focalLength != null && sensorWidth != null && sensorHeight != null) {
            val sensorDiagonal = kotlin.math.sqrt(sensorWidth * sensorWidth + sensorHeight * sensorHeight)
            val cropFactor = 43.27 / sensorDiagonal
            focalLength * cropFactor
        } else null
        
        // Calculate horizontal field of view (degrees)
        // FOV = 2 * arctan(sensor_width / (2 * focal_length))
        val fieldOfView = if (focalLength != null && sensorWidth != null && focalLength > 0) {
            val fovRadians = 2 * kotlin.math.atan(sensorWidth / (2 * focalLength))
            Math.toDegrees(fovRadians)
        } else null
        
        // Optical stabilization
        val oisModes = chars.get(CameraCharacteristics.LENS_INFO_AVAILABLE_OPTICAL_STABILIZATION)
        val hasOpticalStabilization = oisModes?.contains(
            CameraCharacteristics.LENS_OPTICAL_STABILIZATION_MODE_ON
        ) == true
        
        // Logical camera (multi-camera system)
        val capabilities = chars.get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)
        val isLogicalCamera = capabilities?.contains(
            CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES_LOGICAL_MULTI_CAMERA
        ) == true
        
        // Physical camera IDs for logical cameras (Android 9+)
        val physicalCameraIds = if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.P && isLogicalCamera) {
            chars.physicalCameraIds.toList()
        } else {
            emptyList()
        }
        
        // Exposure time range (nanoseconds) - static capability, not live value
        val exposureTimeRange = chars.get(CameraCharacteristics.SENSOR_INFO_EXPOSURE_TIME_RANGE)
        val exposureTimeMin = exposureTimeRange?.lower?.toDouble()?.div(1_000_000_000.0)  // Convert ns to seconds
        val exposureTimeMax = exposureTimeRange?.upper?.toDouble()?.div(1_000_000_000.0)  // Convert ns to seconds
        
        // ISO sensitivity range - static capability, not live value
        val isoRange = chars.get(CameraCharacteristics.SENSOR_INFO_SENSITIVITY_RANGE)
        val isoMin = isoRange?.lower
        val isoMax = isoRange?.upper
        
        return mapOf(
            "lensType" to lensType,
            "cameraId" to cameraId,
            "focalLength" to focalLength,
            "focalLengthEquivalent35mm" to focalLengthEquivalent35mm,
            "aperture" to aperture,
            "sensorWidth" to sensorWidth,
            "sensorHeight" to sensorHeight,
            "pixelArrayWidth" to pixelArrayWidth,
            "pixelArrayHeight" to pixelArrayHeight,
            "minFocusDistance" to minFocusDistance,
            "fieldOfView" to fieldOfView,
            "hasOpticalStabilization" to hasOpticalStabilization,
            "isLogicalCamera" to isLogicalCamera,
            "physicalCameraIds" to physicalCameraIds,
            "exposureTimeMin" to exposureTimeMin,
            "exposureTimeMax" to exposureTimeMax,
            "isoMin" to isoMin,
            "isoMax" to isoMax
        )
    }

    /**
     * Gets the camera ID for a given lens type.
     */
    private fun getCameraIdForLens(lensType: String): String? {
        return when (lensType) {
            "front" -> frontCameraId
            "frontUltraWide" -> frontUltraWideCameraId
            "back" -> backCameraId
            "ultraWide" -> ultraWideCameraId
            "telephoto" -> telephotoCameraId
            "macro" -> macroCameraId
            else -> backCameraId
        }
    }
    
    /**
     * Gets the lens facing value for CameraSelector based on lens type.
     */
    private fun getLensFacingForType(lensType: String): Int {
        return when (lensType) {
            "front", "frontUltraWide" -> CameraSelector.LENS_FACING_FRONT
            else -> CameraSelector.LENS_FACING_BACK
        }
    }
    
    /**
     * Builds a CameraSelector for the specified lens type.
     * For specialized lenses (ultraWide, telephoto, macro, frontUltraWide), uses Camera2Interop
     * to select a specific camera by ID.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun buildCameraSelectorForLens(
        lensType: String,
        provider: ProcessCameraProvider
    ): CameraSelector {
        val cameraId = getCameraIdForLens(lensType)
        
        // For standard front/back cameras or if no specific ID found, use simple lens facing
        if (cameraId == null || (lensType == "front" && frontUltraWideCameraId == null) || lensType == "back") {
            return CameraSelector.Builder()
                .requireLensFacing(getLensFacingForType(lensType))
                .build()
        }
        
        // For specialized lenses (and front when multiple front cameras exist), filter by camera ID using Camera2Interop
        return CameraSelector.Builder()
            .addCameraFilter { cameras ->
                cameras.filter { cameraInfo ->
                    try {
                        val camera2Info = Camera2CameraInfo.from(cameraInfo)
                        camera2Info.cameraId == cameraId
                    } catch (e: Exception) {
                        DivineCameraLog.w(TAG, "Failed to get Camera2CameraInfo: ${e.message}")
                        false
                    }
                }
            }
            .build()
    }

    /**
     * Creates a Preview with Camera2Interop for exposure monitoring.
     * Uses CaptureCallback to track ISO and exposure time for auto-flash.
     *
     * [stabilizationMode] is the raw Camera2
     * `CONTROL_VIDEO_STABILIZATION_MODE` value (0=off, 1=on, 2=preview). We set
     * it directly on the session via Camera2 interop rather than CameraX's
     * `setPreviewStabilizationEnabled`, because some HALs (notably Samsung)
     * only honour the raw key — CameraX's abstraction produced no crop/effect
     * there. Setting it on the Preview builder applies it to the shared
     * capture session, so it covers the recording stream too.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun buildPreviewWithExposureMonitoring(
        aspectRatio: Int,
        stabilizationMode: Int,
    ): Preview {
        val previewBuilder = Preview.Builder()
            .setTargetAspectRatio(aspectRatio)

        val camera2Extender = Camera2Interop.Extender(previewBuilder)
        // Add Camera2 capture callback to monitor exposure values
        camera2Extender.setSessionCaptureCallback(exposureCaptureCallback)
        camera2Extender.setCaptureRequestOption(
            CaptureRequest.CONTROL_VIDEO_STABILIZATION_MODE,
            stabilizationMode,
        )

        return previewBuilder.build()
    }

    /**
     * Reads `(basicEisSupported, previewStabilizationSupported)` from the
     * current lens's Camera2 `CONTROL_AVAILABLE_VIDEO_STABILIZATION_MODES`.
     *
     * Uses the static camera characteristics (not a pre-bind CameraX
     * `CameraInfo`/`PreviewCapabilities`, which on some devices/CameraX
     * versions throws or under-reports before the use cases are bound — that
     * was disabling stabilization entirely).
     */
    private fun stabilizationSupport(): Pair<Boolean, Boolean> {
        val cameraId = getCameraIdForLens(currentLensType) ?: return false to false
        return try {
            val cameraManager =
                context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val modes = cameraManager.getCameraCharacteristics(cameraId).get(
                CameraCharacteristics.CONTROL_AVAILABLE_VIDEO_STABILIZATION_MODES
            )
            val onSupported = modes?.contains(
                CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_ON
            ) == true
            val previewSupported = modes?.contains(
                CameraMetadata
                    .CONTROL_VIDEO_STABILIZATION_MODE_PREVIEW_STABILIZATION
            ) == true
            onSupported to previewSupported
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Failed to read stabilization support", e)
            false to false
        }
    }

    /**
     * Resolves the requested stabilization mode into the raw Camera2
     * `CONTROL_VIDEO_STABILIZATION_MODE` value to apply at bind time
     * (0=off, 1=on/basic EIS, 2=preview stabilization), gated on the lens's
     * supported modes.
     */
    private fun resolvedCamera2StabilizationMode(): Int {
        // A high-speed session takes no stabilization, and a 60 fps one has
        // no budget for it on most devices.
        if (requestedStabilizationMode == STABILIZATION_OFF ||
            requestedSlowMotionFrameRate != null
        ) {
            return CameraMetadata.CONTROL_VIDEO_STABILIZATION_MODE_OFF
        }
        val (onSupported, previewSupported) = stabilizationSupport()
        val mode = camera2StabilizationMode(
            requestedStabilizationMode,
            onSupported,
            previewSupported,
        )
        DivineCameraLog.info(
            "Stabilization '$requestedStabilizationMode' -> camera2Mode=$mode " +
                "(0=off,1=on,2=preview) " +
                "(previewSupported=$previewSupported onSupported=$onSupported)",
            name = "DivineCamera.Stabilization",
        )
        return mode
    }

    /**
     * Returns a preview [Surface] to hand to a CameraX surface request,
     * fetching the current one from the Flutter [TextureRegistry.SurfaceProducer]
     * each time so a `setSize()` resolution change is picked up. Returns null
     * when no surface can be supplied (the producer was released), so the caller
     * declines the request via `willNotProvideSurface()`.
     */
    private fun resolvePreviewSurface(): Surface? {
        return when (decideSurfaceProvision(hasTexture = surfaceProducer != null)) {
            SurfaceProvision.CREATE -> surfaceProducer?.getSurface()
            SurfaceProvision.DECLINE -> null
        }
    }

    /**
     * Builds the video [Recorder] for the current [videoQuality].
     *
     * Sets an explicit target encoding bitrate — without it CameraX uses the
     * device encoder's default, which for FHD typically lands at 15–25 Mbit/s
     * instead of the intended 8 Mbit/s. Callers that lower [videoQuality]
     * (encoder-failure retry) pick up the matching lower bitrate on rebuild.
     *
     * The bitrate keys off the requested [videoQuality]; if [FallbackStrategy]
     * silently selects a lower resolution the device can actually record, the
     * target is a bounded overshoot for that tier (never above the requested
     * one) — still far below the uncapped device default, so acceptable.
     */
    @SuppressLint("RestrictedApi")
    private fun buildRecorder(aspectRatio: Int): Recorder = Recorder.Builder()
        .setQualitySelector(
            QualitySelector.from(
                videoQuality,
                FallbackStrategy.lowerQualityOrHigherThan(Quality.SD)
            )
        )
        .setAspectRatio(aspectRatio)
        .setExecutor(cameraExecutor)
        .setTargetVideoEncodingBitRate(
            videoEncodingBitRate(videoQuality) * retimedBitRateFactor()
        )
        // setAudioSource is @RestrictTo(LIBRARY): CameraX 1.5.3 publishes no
        // supported way to choose the source, and no way at all to route
        // capture to a specific AudioDeviceInfo. Pinned by
        // AudioInputSourceTest so a CameraX bump that drops it fails the build.
        .setAudioSource(resolveAudioSource())
        .build()

    /**
     * How much more bit rate a slow-motion take needs that is retimed after
     * recording: it records twice the frames a second, and each one should
     * keep the bits a 30 fps frame gets. The high-speed session encodes at
     * the slowed rate already.
     */
    private fun retimedBitRateFactor(): Int {
        val rate = requestedSlowMotionFrameRate ?: return 1
        return if (SlowMotion.needsRetime(rate)) SlowMotion.slowdown(rate) else 1
    }

    /**
     * Builds the VideoCapture use case around a fresh [Recorder], mirroring
     * the front camera's output when [mirrorFrontCameraOutput] asks for it.
     * The fresh Recorder replaces one that lost its video source, so it also
     * clears [recorderNeedsReplacement].
     */
    private fun buildVideoCapture(aspectRatio: Int): VideoCapture<Recorder> {
        recorderNeedsReplacement = false
        videoCaptureBitRateFactor = retimedBitRateFactor()
        return VideoCapture.Builder(buildRecorder(aspectRatio))
            .setMirrorMode(
                if (mirrorFrontCameraOutput &&
                    currentLens == CameraSelector.LENS_FACING_FRONT
                ) {
                    MirrorMode.MIRROR_MODE_ON_FRONT_ONLY
                } else {
                    MirrorMode.MIRROR_MODE_OFF
                }
            )
            .build()
    }

    /**
     * Resolves the audio source for a new Recorder from the input devices
     * connected right now. Falls back to the CameraX default when the
     * AudioManager is unavailable.
     *
     * Evaluated per Recorder build, so initial bind and both lens switches pick
     * up a microphone attached since the last build; a mic plugged in while the
     * camera stays bound is picked up on the next switch or re-entry.
     *
     * Also honours the user's Music mode preference (#8079), which asks for
     * capture without the platform's speech-tuned processing. iOS answers that
     * with an audio-session mode; the audio source is Android's equivalent
     * lever, and this is the only place Android picks one.
     *
     * Logs the decision, both inputs to it, and the inputs the device
     * reported. A report that the external mic or Music mode was ignored is
     * only actionable if it says which source was chosen and from what, and a
     * device naming its mic something we do not route on leaves no other
     * trace (#6171).
     */
    private fun resolveAudioSource(): Int {
        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: run {
                    DivineCameraLog.warning(
                        "AudioManager unavailable — camera-default audio source",
                        name = "DivineCamera.Audio"
                    )
                    return AudioSpec.SOURCE_AUTO
                }
        val types = audioManager
            .getDevices(AudioManager.GET_DEVICES_INPUTS)
            .map { it.type }
            .toIntArray()
        // Only the exact string "true" means supported. The CDD requires an
        // unsupporting device to return null (§5.11 [C-2-1]) while AOSP's own
        // getProperty returns String.valueOf(false) and never null, so both
        // answers are in the field and both must read as unsupported.
        val unprocessedSupported = audioManager
            .getProperty(AudioManager.PROPERTY_SUPPORT_AUDIO_SOURCE_UNPROCESSED)
            .toBoolean()
        val source = audioSourceForInputDeviceTypes(
            types,
            preferUnprocessedAudio = prefersUnprocessedAudio,
            unprocessedSourceSupported = unprocessedSupported,
            preferredInput = preferredAudioInput
        )
        val inputs = types
            .joinToString(", ") { audioInputTypeName(it) }
            .ifEmpty { "none" }
        DivineCameraLog.info(
            "Audio source: ${audioSourceName(source)} " +
                "(chosen mic: ${preferredAudioInput ?: "automatic"}, " +
                "music mode: $prefersUnprocessedAudio, " +
                "unprocessed supported: $unprocessedSupported, " +
                "inputs: $inputs)",
            name = "DivineCamera.Audio"
        )
        return source
    }

    /**
     * Starts the camera with preview and video capture use cases.
     */
    private fun startCamera(callback: (Map<String, Any?>?, String?) -> Unit) {
        val provider = cameraProvider ?: run {
            DivineCameraLog.e(TAG, "Camera provider not available")
            callback(null, "Camera provider not available")
            return
        }

        // Check if activity is a LifecycleOwner
        if (activity !is LifecycleOwner) {
            DivineCameraLog.e(TAG, "Activity is not a LifecycleOwner: ${activity.javaClass.name}")
            callback(null, "Activity must be a LifecycleOwner (use FlutterFragmentActivity)")
            return
        }

        try {
            // Unbind all use cases before rebinding
            unbindCameras(provider)
            DivineCameraLog.d(TAG, "Unbound all previous use cases")

            // Release previous resources only if not already handled (e.g., by switchCamera)
            if (surfaceProducer != null) {
                // The SurfaceProducer owns the Surface, so release() tears it
                // down.
                surfaceProducer?.release()
                surfaceProducer = null
            }
            // Drop any producer still retired from an interrupted switch.
            retiringSurfaceProducer?.release()
            retiringSurfaceProducer = null

            // Create the Flutter surface producer for the preview.
            surfaceProducer = textureRegistry.createSurfaceProducer()

            val textureId = surfaceProducer?.id() ?: run {
                DivineCameraLog.e(TAG, "Failed to create texture entry")
                callback(null, "Failed to create texture")
                return
            }

            DivineCameraLog.d(TAG, "Created Flutter texture with id: $textureId")

            // Build camera selector for the current lens type
            val cameraSelector = buildCameraSelectorForLens(currentLensType, provider)

            // Fixed 16:9 aspect ratio for portrait mode (9:16)
            val targetAspectRatio = AspectRatio.RATIO_16_9

            // Resolve stabilization at bind time (CameraX cannot change it on a
            // running session).
            val stabilizationMode = resolvedCamera2StabilizationMode()

            // Build preview with Camera2Interop for exposure monitoring
            preview = buildPreviewWithExposureMonitoring(
                targetAspectRatio,
                stabilizationMode,
            )

            // Variable to track if callback was already called
            var callbackCalled = false

            // Setup surface provider - provide the surface when CameraX requests it
            preview?.setSurfaceProvider(ContextCompat.getMainExecutor(context)) { request ->
                val resolution = request.resolution
                videoWidth = resolution.width
                videoHeight = resolution.height
                DivineCameraLog.d(
                    TAG,
                    "Surface provider called with resolution: ${videoWidth}x${videoHeight}"
                )

                // Update aspect ratio for portrait mode (height/width gives 9:16 ratio)
                aspectRatio = videoHeight.toFloat() / videoWidth.toFloat()
                DivineCameraLog.d(TAG, "Aspect ratio set to: $aspectRatio (portrait), video dimensions: ${videoWidth}x${videoHeight}")

                surfaceProducer?.setSize(videoWidth, videoHeight)

                val surface = resolvePreviewSurface()

                // Provide the surface
                if (surface != null && surface.isValid) {
                    request.provideSurface(
                        surface,
                        ContextCompat.getMainExecutor(context)
                    ) { result ->
                        DivineCameraLog.d(TAG, "Surface result code: ${result.resultCode}")
                    }

                    // Call the callback NOW after we have the correct resolution
                    if (!callbackCalled) {
                        callbackCalled = true
                        val state = getCameraState().toMutableMap()
                        state["textureId"] = textureId
                        DivineCameraLog.d(TAG, "Camera initialized successfully: $state")
                        callback(state, null)
                    }
                } else {
                    DivineCameraLog.w(TAG, "Preview texture unavailable; declining surface request")
                    request.willNotProvideSurface()
                    if (!callbackCalled) {
                        callbackCalled = true
                        callback(null, "Failed to create preview surface")
                    }
                }
            }

            // Build video capture with same aspect ratio as preview
            videoCapture = buildVideoCapture(targetAspectRatio)

            DivineCameraLog.d(TAG, "Binding use cases to lifecycle...")

            // Bind use cases to camera. The first bind reports through the
            // preview's surface request, which a high-speed session never
            // makes: it starts at normal speed, and Dart asks again.
            camera = bindUseCasesWithPhoto(
                provider,
                cameraSelector,
                targetAspectRatio,
                allowHighSpeedCamera = false,
            )

            DivineCameraLog.d(TAG, "Camera bound successfully")

            // Get camera info
            camera?.let { cam ->
                val cameraInfo = cam.cameraInfo
                val zoomState = cameraInfo.zoomState.value
                minZoom = zoomState?.minZoomRatio ?: 1.0f
                maxZoom = zoomState?.maxZoomRatio ?: 1.0f
                currentZoom = zoomState?.zoomRatio ?: 1.0f
                // Front camera has "flash" via screen brightness when feature is enabled
                hasFlash = cameraInfo.hasFlashUnit() || 
                    (screenFlashFeatureEnabled && currentLens == CameraSelector.LENS_FACING_FRONT)
                isFocusPointSupported = true
                isExposurePointSupported = true
                DivineCameraLog.d(TAG, "Camera info: zoom=$minZoom-$maxZoom, flash=$hasFlash")
            }

            // Compute virtual zoom ranges for auto lens switching
            computeVirtualZoomRanges()

        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to start camera", e)
            mainHandler.post {
                callback(null, "Failed to start camera: ${e.message}")
            }
        }
    }

    /**
     * Switches to a different camera lens.
     * Uses a fresh preview texture for front/back facing flips so the outgoing
     * frozen frame cannot receive incoming-camera pixels with the wrong
     * rotation. Same-facing rebinds reuse the current texture because Dart keeps
     * displaying it.
     *
     * [onBound] runs synchronously once the new camera is bound, before the
     * switch is gated on settled frames and while the preview is still frozen
     * on the old frame. Use it for adjustments (e.g. restoring zoom) that must
     * already be in effect when the incoming frame becomes visible, so the
     * preview doesn't visibly unfreeze at the default and then jump.
     */
    fun switchCamera(
        lens: String,
        onBound: (() -> Unit)? = null,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        DivineCameraLog.d(TAG, "Switching camera to: $lens")
        
        // Disable screen flash when switching cameras
        disableScreenFlash()

        // The other camera meters its own scene, so a flip starts from auto.
        if (getLensFacingForType(lens) != currentLens) {
            resetPictureSettings()
        }

        // Both cameras already run: a flip swaps their roles instead.
        if (isDualCameraEnabled) {
            swapDualCameras(callback)
            return
        }

        // Only a facing flip (front<->back) needs a fresh preview texture — that
        // sensor-orientation delta is what produced the upside-down flash. A
        // same-facing rebind (a stabilization toggle rebinds through this
        // method) must reuse the existing texture: it reports no new textureId
        // to Dart, so a fresh one would strand the preview on the retired
        // texture and freeze it.
        val previousLens = currentLens

        // Map lens string to lens type and facing
        currentLensType = lens
        currentLens = getLensFacingForType(lens)
        
        // Check if the requested lens is available
        val requestedCameraId = getCameraIdForLens(currentLensType)
        if (requestedCameraId == null) {
            DivineCameraLog.e(TAG, "Requested lens $lens is not available")
            callback(null, "Lens $lens is not available on this device")
            return
        }

        val provider = cameraProvider ?: run {
            DivineCameraLog.e(TAG, "Camera provider not available")
            callback(null, "Camera provider not available")
            return
        }

        if (activity !is LifecycleOwner) {
            DivineCameraLog.e(TAG, "Activity is not a LifecycleOwner")
            callback(null, "Activity must be a LifecycleOwner")
            return
        }

        var didSwapTexture = false
        try {
            // Unbind all use cases
            unbindCameras(provider)

            // Give the incoming camera a brand-new texture and retire the
            // outgoing one (kept alive so the Dart freeze-gate keeps showing its
            // last frame until the swap). The outgoing texture never receives the
            // new camera's frames, so its rotation can't desync mid-switch — this
            // is the structural fix for the upside-down flash. Only done on a
            // facing flip; same-facing rebinds reuse the texture. The previous
            // switch's retired producer is safe to release now: Dart swapped off
            // it a switch ago.
            if (currentLens != previousLens) {
                // Created before the swap mutations: createSurfaceProducer()
                // can throw, and the catch rollback only covers a committed
                // swap — mutating first would alias retiringSurfaceProducer
                // to the live producer, so the next flip would release the
                // on-screen texture.
                val freshSurfaceProducer = textureRegistry.createSurfaceProducer()
                retiringSurfaceProducer?.release()
                retiringSurfaceProducer = surfaceProducer
                surfaceProducer = freshSurfaceProducer
                didSwapTexture = true
            }

            // Build camera selector for the requested lens
            // For specialized lenses (ultraWide, telephoto, macro), we need to use Camera2 interop
            val cameraSelector = buildCameraSelectorForLens(currentLensType, provider)

            // Fixed 16:9 aspect ratio for portrait mode (9:16)
            val targetAspectRatio = AspectRatio.RATIO_16_9

            val stabilizationMode = resolvedCamera2StabilizationMode()

            // Build preview with Camera2Interop for exposure monitoring
            preview = buildPreviewWithExposureMonitoring(
                targetAspectRatio,
                stabilizationMode,
            )

            // Drive the preview texture (fresh on a facing flip, reused on a
            // same-facing rebind); update its buffer size once we get the
            // incoming camera's resolution.
            preview?.setSurfaceProvider(ContextCompat.getMainExecutor(context)) { request ->
                val resolution = request.resolution
                videoWidth = resolution.width
                videoHeight = resolution.height
                DivineCameraLog.d(
                    TAG,
                    "Switch: Surface provider called with resolution: ${videoWidth}x${videoHeight}"
                )

                // Update aspect ratio for portrait mode (height/width gives 9:16 ratio)
                aspectRatio = videoHeight.toFloat() / videoWidth.toFloat()

                surfaceProducer?.setSize(videoWidth, videoHeight)

                val surface = resolvePreviewSurface()
                if (surface != null && surface.isValid) {
                    request.provideSurface(
                        surface,
                        ContextCompat.getMainExecutor(context)
                    ) { result ->
                        DivineCameraLog.d(TAG, "Switch: Surface result code: ${result.resultCode}")
                    }
                } else {
                    DivineCameraLog.w(TAG, "Switch: preview texture unavailable; declining surface request")
                    request.willNotProvideSurface()
                }
            }

            // Create recorder with same quality and aspect ratio
            videoCapture = buildVideoCapture(targetAspectRatio)

            // Bind use cases to the new camera
            camera = bindUseCasesWithPhoto(provider, cameraSelector, targetAspectRatio)

            // Get camera info from new camera
            camera?.let { cam ->
                val cameraInfo = cam.cameraInfo
                val zoomState = cameraInfo.zoomState.value
                minZoom = zoomState?.minZoomRatio ?: 1.0f
                maxZoom = zoomState?.maxZoomRatio ?: 1.0f
                currentZoom = 1.0f
                // Front camera has "flash" via screen brightness when feature is enabled
                hasFlash = cameraInfo.hasFlashUnit() || 
                    (screenFlashFeatureEnabled && currentLens == CameraSelector.LENS_FACING_FRONT)
                isFocusPointSupported = true
                isExposurePointSupported = true
            }

            // Compute virtual zoom ranges for auto lens switching
            computeVirtualZoomRanges()

            // Apply post-bind adjustments (e.g. zoom restore) while the preview
            // is still frozen, so the incoming frame is already correct when it
            // becomes visible instead of unfreezing at the reset default.
            onBound?.invoke()

            // Resolve the switch only once the incoming camera has produced
            // enough frames for its fresh texture to carry pixels. Until then
            // the SurfaceProducer keeps showing the old frame (frozen) and the
            // state (lens/rotation) stays on the old camera, so the frozen
            // frame never flips to the new rotation early. Whichever path runs
            // first (settled frames or the timeout) cancels the other queued
            // copy via removeCallbacks, so this runs exactly once and no stale
            // timeout lingers on the main looper afterwards.
            val finishSwitch = object : Runnable {
                override fun run() {
                    mainHandler.removeCallbacks(this)
                    onFirstFrameAfterSwitch = null
                    DivineCameraLog.d(TAG, "Camera switched successfully")
                    callback(getCameraState(), null)
                }
            }
            switchSettleFramesRemaining = SWITCH_SETTLE_FRAMES
            onFirstFrameAfterSwitch = { mainHandler.post(finishSwitch) }
            mainHandler.postDelayed(finishSwitch, SWITCH_FIRST_FRAME_TIMEOUT_MS)

        } catch (e: Exception) {
            // Roll back a fresh-texture swap so surfaceProducer again matches the
            // texture Dart is still showing; otherwise the next switch would
            // release that on-screen texture (black preview) or a later
            // getCameraState would swap the preview onto the empty producer.
            if (didSwapTexture) {
                surfaceProducer?.release()
                surfaceProducer = retiringSurfaceProducer
                retiringSurfaceProducer = null
            }
            DivineCameraLog.e(TAG, "Failed to switch camera", e)
            mainHandler.post {
                callback(null, "Failed to switch camera: ${e.message}")
            }
        }
    }

    /**
     * The concurrent front and back camera pair, or null when this device
     * cannot run both at once (no `FEATURE_CAMERA_CONCURRENT`, or no listed
     * combination holding one of each). Returns `(main, other)` for the
     * current lens.
     */
    private fun concurrentCameraPair(
        provider: ProcessCameraProvider
    ): Pair<CameraInfo, CameraInfo>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return null
        val combos = try {
            provider.availableConcurrentCameraInfos
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Concurrent camera query failed: ${e.message}")
            return null
        }
        for (combo in combos) {
            val back = combo.firstOrNull { it.lensFacing == CameraSelector.LENS_FACING_BACK }
            val front = combo.firstOrNull { it.lensFacing == CameraSelector.LENS_FACING_FRONT }
            if (back != null && front != null) {
                return if (currentLens == CameraSelector.LENS_FACING_FRONT) {
                    front to back
                } else {
                    back to front
                }
            }
        }
        return null
    }

    // Whether a concurrent front + back pair exists; fixed per device, so
    // asked once per controller.
    private var dualCameraSupported: Boolean? = null

    private fun isDualCameraSupported(): Boolean {
        dualCameraSupported?.let { return it }
        val provider = cameraProvider ?: return false
        return (concurrentCameraPair(provider) != null).also { dualCameraSupported = it }
    }

    /**
     * Turns dual-camera capture on or off.
     *
     * On binds both cameras concurrently: the main camera keeps its preview
     * texture, the other gets a new one and a silent recorder. Off rebinds the
     * main camera alone on the same texture. Both complete once the main
     * camera delivers frames again, like a lens switch.
     */
    fun setDualCameraEnabled(
        enabled: Boolean,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        if (enabled == isDualCameraEnabled) {
            callback(getCameraState(), null)
            return
        }
        if (isRecording || recording != null) {
            callback(null, "Cannot change dual camera while recording")
            return
        }
        if (enabled && requestedSlowMotionFrameRate != null) {
            callback(null, "Cannot use dual camera with slow motion")
            return
        }
        val provider = cameraProvider ?: run {
            callback(null, "Camera provider not available")
            return
        }
        disableScreenFlash()
        disableAutoFlashTorch()
        isAutoFlashMode = false

        if (!enabled) {
            DivineCameraLog.info("Dual camera off", name = "DivineCamera.DualCamera")
            try {
                unbindCameras(provider)
            } catch (e: Exception) {
                DivineCameraLog.w(TAG, "Unbind before leaving dual camera failed: ${e.message}")
            }
            releaseSecondaryCamera()
            isDualCameraEnabled = false
            // Same-facing rebind: reuses the main texture Dart is showing.
            switchCamera(if (currentLens == CameraSelector.LENS_FACING_FRONT) "front" else "back") { state, error ->
                callback(state, error)
            }
            return
        }

        // A camera that has just opened is still configuring its session.
        // Rebinding it then leaves the main camera of the pair without frames
        // (the S26, when the recorder reopens with dual capture on), so wait
        // for its next frame. One that is already streaming sends it within a
        // frame.
        whenMainCameraStreams { bindDualCamerasNow(callback) }
    }

    /** Binds both cameras, once [setDualCameraEnabled] has waited. */
    private fun bindDualCamerasNow(callback: (Map<String, Any?>?, String?) -> Unit) {
        if (isReleased || isDualCameraEnabled) {
            callback(getCameraState(), null)
            return
        }
        if (isRecording || recording != null) {
            callback(null, "Cannot change dual camera while recording")
            return
        }
        val provider = cameraProvider ?: run {
            callback(null, "Camera provider not available")
            return
        }
        val pair = concurrentCameraPair(provider) ?: run {
            callback(null, "Dual camera is not supported on this device")
            return
        }
        try {
            unbindCameras(provider)
            bindDualCameras(provider, pair.first, pair.second)
            isDualCameraEnabled = true
        } catch (e: Exception) {
            DivineCameraLog.error(
                "Dual camera bind failed, back to one camera: ${e.message}",
                name = "DivineCamera.DualCamera"
            )
            releaseSecondaryCamera()
            isDualCameraEnabled = false
            switchCamera(currentLensType) { state, error -> callback(state, error) }
            return
        }
        completeOnSettledFrames(callback)
    }

    /**
     * Runs [action] on the main thread once the main camera delivers its next
     * frame, or after [STREAM_WAIT_TIMEOUT_MS] when none comes, such as from
     * a paused camera.
     */
    private fun whenMainCameraStreams(action: () -> Unit) {
        val run = object : Runnable {
            private var hasRun = false

            override fun run() {
                if (hasRun) return
                hasRun = true
                mainHandler.removeCallbacks(this)
                onNextMainFrame = null
                action()
            }
        }
        onNextMainFrame = { mainHandler.post(run) }
        mainHandler.postDelayed(run, STREAM_WAIT_TIMEOUT_MS)
    }

    /**
     * Resolves [callback] with the new state once the main camera has
     * produced a few frames, or after the switch timeout.
     */
    private fun completeOnSettledFrames(callback: (Map<String, Any?>?, String?) -> Unit) {
        val finish = object : Runnable {
            override fun run() {
                mainHandler.removeCallbacks(this)
                onFirstFrameAfterSwitch = null
                callback(getCameraState(), null)
            }
        }
        switchSettleFramesRemaining = SWITCH_SETTLE_FRAMES
        onFirstFrameAfterSwitch = { mainHandler.post(finish) }
        mainHandler.postDelayed(finish, SWITCH_FIRST_FRAME_TIMEOUT_MS)
    }

    /**
     * Binds the main camera ([mainInfo]) and the other one ([otherInfo])
     * concurrently, each with a preview and a video capture built for its
     * role. Stabilization stays off: concurrent streams do not guarantee it.
     *
     * Each camera draws into the texture already held for its role, so a
     * rebind keeps the texture ids Dart shows; the other camera gets a new
     * one only when dual capture turns on.
     */
    @SuppressLint("RestrictedApi")
    private fun bindDualCameras(
        provider: ProcessCameraProvider,
        mainInfo: CameraInfo,
        otherInfo: CameraInfo
    ) {
        val owner = activity as LifecycleOwner
        val mainProducer = surfaceProducer ?: textureRegistry.createSurfaceProducer().also {
            surfaceProducer = it
        }
        val otherProducer = secondarySurfaceProducer
            ?: textureRegistry.createSurfaceProducer().also {
                secondarySurfaceProducer = it
            }
        secondaryLensType =
            if (otherInfo.lensFacing == CameraSelector.LENS_FACING_FRONT) "front" else "back"
        currentLensType =
            if (mainInfo.lensFacing == CameraSelector.LENS_FACING_FRONT) "front" else "back"
        currentLens = mainInfo.lensFacing

        val mainPreview = buildPreviewWithExposureMonitoring(AspectRatio.RATIO_16_9, 0)
        mainPreview.setSurfaceProvider(ContextCompat.getMainExecutor(context)) { request ->
            val resolution = request.resolution
            val (width, height) = resolution.width to resolution.height
            mainProducer.setSize(width, height)
            if (mainProducer === surfaceProducer) {
                videoWidth = width
                videoHeight = height
                aspectRatio = height.toFloat() / width.toFloat()
            } else {
                secondaryVideoWidth = width
                secondaryVideoHeight = height
                secondaryAspectRatio = height.toFloat() / width.toFloat()
            }
            provideProducerSurface(request, mainProducer)
        }
        val otherPreview = Preview.Builder()
            .setTargetAspectRatio(AspectRatio.RATIO_16_9)
            .build()
        otherPreview.setSurfaceProvider(ContextCompat.getMainExecutor(context)) { request ->
            val resolution = request.resolution
            val (width, height) = resolution.width to resolution.height
            otherProducer.setSize(width, height)
            if (otherProducer === surfaceProducer) {
                videoWidth = width
                videoHeight = height
                aspectRatio = height.toFloat() / width.toFloat()
            } else {
                secondaryVideoWidth = width
                secondaryVideoHeight = height
                secondaryAspectRatio = height.toFloat() / width.toFloat()
            }
            provideProducerSurface(request, otherProducer)
        }

        val mainCapture = buildVideoCapture(AspectRatio.RATIO_16_9)
        val otherCapture = buildSecondaryVideoCapture(otherInfo.lensFacing)

        val concurrent = provider.bindToLifecycle(
            listOf(
                ConcurrentCamera.SingleCameraConfig(
                    mainInfo.cameraSelector,
                    UseCaseGroup.Builder()
                        .addUseCase(mainPreview)
                        .addUseCase(mainCapture)
                        .build(),
                    owner
                ),
                ConcurrentCamera.SingleCameraConfig(
                    otherInfo.cameraSelector,
                    UseCaseGroup.Builder()
                        .addUseCase(otherPreview)
                        .addUseCase(otherCapture)
                        .build(),
                    owner
                ),
            )
        )
        isPaused = false
        preview = mainPreview
        videoCapture = mainCapture
        imageCapture = null
        secondaryPreview = otherPreview
        secondaryVideoCapture = otherCapture
        camera = concurrent.cameras.getOrNull(0)
        secondaryCamera = concurrent.cameras.getOrNull(1)?.also { clearPictureSettings(it) }
        refreshMainCameraInfo()
        DivineCameraLog.info(
            "Dual camera on: main=$currentLensType, second=$secondaryLensType",
            name = "DivineCamera.DualCamera"
        )
    }

    /** Hands [producer]'s surface to a CameraX preview surface request. */
    private fun provideProducerSurface(
        request: SurfaceRequest,
        producer: TextureRegistry.SurfaceProducer
    ) {
        val surface = producer.getSurface()
        if (surface.isValid) {
            request.provideSurface(surface, ContextCompat.getMainExecutor(context)) { result ->
                DivineCameraLog.d(TAG, "Dual: surface result code: ${result.resultCode}")
            }
        } else {
            request.willNotProvideSurface()
        }
    }

    /** The second camera's video capture, mirrored like the main one. */
    private fun buildSecondaryVideoCapture(lensFacing: Int?): VideoCapture<Recorder> =
        VideoCapture.Builder(buildSecondaryRecorder())
            .setMirrorMode(
                if (mirrorFrontCameraOutput &&
                    lensFacing == CameraSelector.LENS_FACING_FRONT
                ) {
                    MirrorMode.MIRROR_MODE_ON_FRONT_ONLY
                } else {
                    MirrorMode.MIRROR_MODE_OFF
                }
            )
            .build()

    /** The second camera's recorder: no audio source, a lower bitrate. */
    @SuppressLint("RestrictedApi")
    private fun buildSecondaryRecorder(): Recorder = Recorder.Builder()
        .setQualitySelector(
            QualitySelector.from(
                Quality.HD,
                FallbackStrategy.lowerQualityOrHigherThan(Quality.SD)
            )
        )
        .setAspectRatio(AspectRatio.RATIO_16_9)
        .setExecutor(cameraExecutor)
        .setTargetVideoEncodingBitRate(videoEncodingBitRate(Quality.HD))
        .build()

    /**
     * Reads zoom, flash and focus support from the main camera after a dual
     * bind or a swap. Auto lens switching stays off while both cameras run:
     * it would rebind a single camera.
     */
    private fun refreshMainCameraInfo() {
        camera?.let { cam ->
            val info = cam.cameraInfo
            val zoomState = info.zoomState.value
            minZoom = zoomState?.minZoomRatio ?: 1.0f
            maxZoom = zoomState?.maxZoomRatio ?: 1.0f
            currentZoom = zoomState?.zoomRatio ?: 1.0f
            hasFlash = info.hasFlashUnit() ||
                (screenFlashFeatureEnabled && currentLens == CameraSelector.LENS_FACING_FRONT)
            isFocusPointSupported = true
            isExposurePointSupported = true
        }
        autoLensSwitchEnabled = false
        virtualMinZoom = minZoom
        virtualMaxZoom = maxZoom
        virtualCurrentZoom = currentZoom
    }

    /**
     * Swaps which camera fills the preview and records with sound.
     *
     * Both cameras are bound again for their new roles: the main role's
     * recorder carries the chosen quality and the resolved audio source, the
     * second one's is a silent HD recorder, and only the main preview feeds
     * the exposure monitor. Each camera keeps its texture across the rebind,
     * so Dart remounts the main preview on the other texture without a jump.
     * Completes once the new main camera delivers frames, like a lens switch.
     */
    private fun swapDualCameras(callback: (Map<String, Any?>?, String?) -> Unit) {
        if (isRecording || recording != null) {
            callback(null, "Cannot swap cameras while recording")
            return
        }
        val provider = cameraProvider ?: run {
            callback(null, "Camera provider not available")
            return
        }
        val newMain = secondaryCamera?.cameraInfo
        val newOther = camera?.cameraInfo
        if (newMain == null || newOther == null) {
            callback(null, "Dual camera lost its cameras")
            return
        }
        // Dart shows the flash off after any switch, and the torch belongs to
        // the camera that leaves the main role.
        disableAutoFlashTorch()
        isAutoFlashMode = false
        isTorchEnabled = false
        currentFlashMode = ImageCapture.FLASH_MODE_OFF

        val previousLensType = currentLensType
        surfaceProducer = secondarySurfaceProducer.also { secondarySurfaceProducer = surfaceProducer }
        try {
            unbindCameras(provider)
            bindDualCameras(provider, newMain, newOther)
        } catch (e: Exception) {
            DivineCameraLog.error(
                "Dual camera swap failed, back to one camera: ${e.message}",
                name = "DivineCamera.DualCamera"
            )
            // Back to the camera and texture Dart still shows.
            surfaceProducer = secondarySurfaceProducer.also { secondarySurfaceProducer = surfaceProducer }
            releaseSecondaryCamera()
            isDualCameraEnabled = false
            currentLensType = previousLensType
            currentLens = getLensFacingForType(previousLensType)
            switchCamera(previousLensType) { state, error -> callback(state, error) }
            return
        }
        DivineCameraLog.info(
            "Dual camera swapped: main=$currentLensType",
            name = "DivineCamera.DualCamera"
        )
        completeOnSettledFrames(callback)
    }

    /** Binds both cameras again after a releasing [pausePreview]. */
    private fun rebindDualAfterPause(provider: ProcessCameraProvider) {
        val owner = activity as LifecycleOwner
        val mainSelector = camera?.cameraInfo?.cameraSelector
        val otherSelector = secondaryCamera?.cameraInfo?.cameraSelector
        if (mainSelector == null || otherSelector == null) {
            throw IllegalStateException("Dual camera lost its cameras")
        }
        val concurrent = provider.bindToLifecycle(
            listOf(
                ConcurrentCamera.SingleCameraConfig(
                    mainSelector,
                    UseCaseGroup.Builder()
                        .addUseCase(preview!!)
                        .addUseCase(videoCapture!!)
                        .build(),
                    owner
                ),
                ConcurrentCamera.SingleCameraConfig(
                    otherSelector,
                    UseCaseGroup.Builder()
                        .addUseCase(secondaryPreview!!)
                        .addUseCase(secondaryVideoCapture!!)
                        .build(),
                    owner
                ),
            )
        )
        camera = concurrent.cameras.getOrNull(0)
        secondaryCamera = concurrent.cameras.getOrNull(1)?.also { clearPictureSettings(it) }
        isPaused = false
        if (currentZoom != 1.0f) {
            camera?.cameraControl?.setZoomRatio(currentZoom)
        }
        if (isTorchEnabled && currentLens != CameraSelector.LENS_FACING_FRONT) {
            camera?.cameraControl?.enableTorch(true)
        }
        DivineCameraLog.d(TAG, "Dual camera rebound after pause")
    }

    /** Drops the second camera's use cases, texture and any open take. */
    private fun releaseSecondaryCamera() {
        secondaryTake?.recording?.stop()
        secondaryTake = null
        secondaryCamera = null
        secondaryPreview = null
        secondaryVideoCapture = null
        secondarySurfaceProducer?.release()
        secondarySurfaceProducer = null
    }

    /** The second camera's state for Dart, null while dual capture is off. */
    private fun secondaryCameraState(): Map<String, Any?>? {
        if (!isDualCameraEnabled) return null
        val producer = secondarySurfaceProducer ?: return null
        val handlesTransform = producer.handlesCropAndRotation()
        return mapOf(
            "lens" to secondaryLensType,
            "textureId" to producer.id(),
            "aspectRatio" to secondaryAspectRatio.toDouble(),
            "previewRotationDegrees" to
                if (handlesTransform) 0 else sensorOrientationOf(secondaryCamera?.cameraInfo),
            "previewHandlesTransform" to handlesTransform,
        )
    }

    /** Sensor orientation of a bound camera, from its Camera2 id. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun sensorOrientationOf(info: CameraInfo?): Int {
        info ?: return 0
        return try {
            val cameraId = Camera2CameraInfo.from(info).cameraId
            sensorOrientationByCameraId.getOrPut(cameraId) {
                val cameraManager =
                    context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
                cameraManager
                    .getCameraCharacteristics(cameraId)
                    .get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
            }
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Failed to read sensor orientation: ${e.message}")
            0
        }
    }

    /**
     * Rebinds the camera at the lowered [videoQuality] before a recording
     * retry: both cameras while dual capture is on, the main one otherwise.
     */
    private fun restartCameraForRetry(callback: (Map<String, Any?>?, String?) -> Unit) {
        val provider = cameraProvider
        val pair = provider?.let { concurrentCameraPair(it) }
        if (!isDualCameraEnabled || provider == null || pair == null) {
            if (isDualCameraEnabled) {
                releaseSecondaryCamera()
                isDualCameraEnabled = false
            }
            startCamera(callback)
            return
        }
        try {
            unbindCameras(provider)
            releaseSecondaryCamera()
            bindDualCameras(provider, pair.first, pair.second)
            callback(getCameraState(), null)
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Dual camera rebind for retry failed", e)
            releaseSecondaryCamera()
            isDualCameraEnabled = false
            startCamera(callback)
        }
    }

    /**
     * The second camera's recording of one dual-camera take. Kept per take so
     * a late finalize of an earlier take (an encoder retry) cannot overwrite
     * the current one.
     */
    private class SecondaryTake(val file: File, val lens: String) {
        var recording: Recording? = null
        var finalized: Boolean = false
        var result: Map<String, Any?>? = null
        var onFinalized: ((Map<String, Any?>?) -> Unit)? = null
        // When its first frame was recorded, on the elapsed-realtime clock.
        var startNs: Long = Long.MAX_VALUE
    }

    /**
     * Starts the second camera's silent file of a dual-camera take, next to
     * the main recording in [outputDir]. Called before the main recording
     * starts, so the file covers the take's first frame.
     */
    private fun startSecondaryRecording(outputDir: File, baseName: String) {
        val capture = secondaryVideoCapture ?: return
        val take = SecondaryTake(File(outputDir, "${baseName}_second.mp4"), secondaryLensType)
        val width = secondaryVideoWidth
        val height = secondaryVideoHeight
        secondaryTake = take
        try {
            take.recording = capture.output
                .prepareRecording(context, FileOutputOptions.Builder(take.file).build())
                .start(ContextCompat.getMainExecutor(context)) { event ->
                    val recordedNanos = event.recordingStats.recordedDurationNanos
                    if (recordedNanos > 0 && event !is VideoRecordEvent.Finalize) {
                        take.startNs = minOf(
                            take.startNs,
                            SystemClock.elapsedRealtimeNanos() - recordedNanos
                        )
                    }
                    if (event !is VideoRecordEvent.Finalize) return@start
                    val playable = !event.hasError() || isFinalizedOutputPlayable(event.error)
                    val result = if (playable && take.file.exists() && take.file.length() > 0) {
                        mapOf(
                            "filePath" to take.file.absolutePath,
                            "durationMs" to (recordedNanos / 1_000_000).toInt(),
                            "width" to width,
                            "height" to height,
                            "lens" to take.lens,
                        )
                    } else {
                        if (event.hasError()) {
                            DivineCameraLog.warning(
                                "Second camera file failed (error ${event.error})",
                                name = "DivineCamera.DualCamera"
                            )
                        }
                        take.file.delete()
                        null
                    }
                    take.recording = null
                    take.finalized = true
                    take.result = result
                    take.onFinalized?.let { waiter ->
                        take.onFinalized = null
                        waiter(result)
                    }
                }
        } catch (e: Exception) {
            DivineCameraLog.warning(
                "Second camera recording failed to start: ${e.message}",
                name = "DivineCamera.DualCamera"
            )
            secondaryTake = null
        }
    }

    /**
     * Runs [deliver] with the second camera's file of the take once it is
     * written, stopping it first: it runs until the main take is finalized.
     * The result carries `startOffsetMs`, how far into the second file the
     * main take begins. Delivers null at once for a single-camera take, and
     * after [SECONDARY_FINALIZE_TIMEOUT_MS] if the second recorder never
     * finalizes.
     */
    private fun awaitSecondaryTake(deliver: (Map<String, Any?>?) -> Unit) {
        val take = secondaryTake ?: run {
            deliver(null)
            return
        }
        secondaryTake = null
        val mainStartNs = mainRecordingStartNs
        val withOffset: (Map<String, Any?>?) -> Map<String, Any?>? = { result ->
            result?.let {
                val leadInNs = if (mainStartNs != Long.MAX_VALUE &&
                    take.startNs != Long.MAX_VALUE
                ) {
                    (mainStartNs - take.startNs).coerceAtLeast(0L)
                } else {
                    0L
                }
                DivineCameraLog.info(
                    "Second camera file leads the take by ${leadInNs / 1_000_000}ms",
                    name = "DivineCamera.DualCamera"
                )
                it + ("startOffsetMs" to (leadInNs / 1_000_000).toInt())
            }
        }
        if (take.finalized) {
            deliver(withOffset(take.result))
            return
        }
        var delivered = false
        val timeout = Runnable {
            if (delivered) return@Runnable
            delivered = true
            take.onFinalized = { result ->
                (result?.get("filePath") as? String)?.let { File(it).delete() }
            }
            DivineCameraLog.warning(
                "Second camera file did not finalize in time — the take keeps " +
                    "the main camera only",
                name = "DivineCamera.DualCamera"
            )
            deliver(null)
        }
        take.onFinalized = { result ->
            mainHandler.removeCallbacks(timeout)
            if (!delivered) {
                delivered = true
                deliver(withOffset(result))
            }
        }
        mainHandler.postDelayed(timeout, SECONDARY_FINALIZE_TIMEOUT_MS)
        try {
            take.recording?.stop()
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Failed to stop the second camera: ${e.message}")
        }
    }

    /**
     * Sets the flash mode.
     * For front camera with torch mode, maximizes screen brightness instead.
     * For "auto" mode, brightness will be checked once when recording starts.
     */
    fun setFlashMode(mode: String): Boolean {
        val cam = camera ?: return false

        DivineCameraLog.d(TAG, "Setting flash mode: $mode (currentLens: ${if (currentLens == CameraSelector.LENS_FACING_FRONT) "front" else "back"})")

        return try {
            // Handle screen brightness for front camera "torch" mode
            if (currentLens == CameraSelector.LENS_FACING_FRONT) {
                if (mode == "torch") {
                    enableScreenFlash()
                    isTorchEnabled = true
                    isAutoFlashMode = false
                    currentFlashMode = ImageCapture.FLASH_MODE_OFF
                    applyPhotoFlashMode()
                    return true
                } else if (mode == "auto") {
                    // Auto mode for front camera - will check brightness when recording starts
                    disableScreenFlash()
                    isTorchEnabled = false
                    isAutoFlashMode = true
                    currentFlashMode = ImageCapture.FLASH_MODE_AUTO
                    applyPhotoFlashMode()
                    DivineCameraLog.d(TAG, "Auto flash mode enabled for front camera")
                    return true
                } else {
                    disableScreenFlash()
                    isAutoFlashMode = false
                }
            }

            when (mode) {
                "off" -> {
                    applyTorch(cam, false)
                    isTorchEnabled = false
                    isAutoFlashMode = false
                    autoFlashTorchEnabled = false
                    currentFlashMode = ImageCapture.FLASH_MODE_OFF
                }

                "auto" -> {
                    // Auto mode - will check brightness when recording starts
                    applyTorch(cam, false)
                    isTorchEnabled = false
                    isAutoFlashMode = true
                    autoFlashTorchEnabled = false
                    currentFlashMode = ImageCapture.FLASH_MODE_AUTO
                    DivineCameraLog.d(TAG, "Auto flash mode enabled - will check brightness when recording starts")
                }

                "on" -> {
                    applyTorch(cam, false)
                    isTorchEnabled = false
                    isAutoFlashMode = false
                    currentFlashMode = ImageCapture.FLASH_MODE_ON
                }

                "torch" -> {
                    isTorchEnabled = true
                    isAutoFlashMode = false
                    currentFlashMode = ImageCapture.FLASH_MODE_OFF
                    // CameraX refuses the torch while the boost is on.
                    applyLowLightBoost(cam)
                    applyTorch(cam, true)
                }
            }
            // A torch put out lets the boost back on.
            applyLowLightBoost(cam)
            applyPhotoFlashMode()
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to set flash mode", e)
            false
        }
    }

    /**
     * Enables screen flash by setting brightness to maximum (for front camera).
     */
    private fun enableScreenFlash() {
        if (!screenFlashFeatureEnabled) return
        
        mainHandler.post {
            try {
                val window = activity.window
                val layoutParams = window.attributes
                
                // Set brightness to maximum (1.0 = 100%)
                layoutParams.screenBrightness = 1.0f
                window.attributes = layoutParams
                val wasEnabled = isScreenFlashEnabled
                isScreenFlashEnabled = true
                if (!wasEnabled) onScreenFlashChangedListener?.invoke(true)

                DivineCameraLog.d(TAG, "Screen flash enabled (brightness set to 100%)")
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "Failed to enable screen flash", e)
            }
        }
    }

    /**
     * Disables screen flash by restoring system brightness control.
     */
    private fun disableScreenFlash() {
        if (!isScreenFlashEnabled) return
        forceDisableScreenFlash()
    }
    
    /**
     * Forces screen brightness to be restored to system control.
     * Used when pausing/releasing to ensure brightness is always restored.
     */
    private fun forceDisableScreenFlash() {
        mainHandler.post {
            try {
                val window = activity.window
                val layoutParams = window.attributes
                
                layoutParams.screenBrightness = WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
                window.attributes = layoutParams

                val wasEnabled = isScreenFlashEnabled
                isScreenFlashEnabled = false
                if (wasEnabled) onScreenFlashChangedListener?.invoke(false)

                DivineCameraLog.d(TAG, "Screen flash disabled (brightness restored to system control)")
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "Failed to disable screen flash", e)
            }
        }
    }

    /**
     * Checks if the current environment is dark based on Camera2 exposure values.
     * Uses ISO and exposure time as indicators.
     * Front camera has lower thresholds since screen flash is less intrusive.
     */
    private fun isEnvironmentDark(): Boolean {
        val isoThreshold = if (currentLens == CameraSelector.LENS_FACING_FRONT) 
            frontCameraIsoThreshold else backCameraIsoThreshold
        val exposureThreshold = if (currentLens == CameraSelector.LENS_FACING_FRONT) 
            frontCameraExposureThreshold else backCameraExposureThreshold
        
        // If ISO is high or exposure time is long, it's dark
        val isDark = currentIso >= isoThreshold || currentExposureTime >= exposureThreshold
        DivineCameraLog.d(TAG, "Auto flash: ISO=$currentIso (threshold=$isoThreshold), " +
                   "ExposureTime=${currentExposureTime/1_000_000}ms (threshold=${exposureThreshold/1_000_000}ms) -> isDark=$isDark")
        return isDark
    }
    
    /**
     * Checks the current exposure values and enables auto-flash if needed.
     * Uses Camera2 exposure data - no ImageAnalysis required.
     */
    private fun checkAndEnableAutoFlash() {
        if (!isAutoFlashMode) return
        // Manual exposure fixes the ISO and exposure time the dark check reads.
        if (appliedManualExposure(camera) != null) {
            DivineCameraLog.d(TAG, "Auto flash: off while exposure is manual")
            return
        }
        
        if (isEnvironmentDark()) {
            DivineCameraLog.d(TAG, "Auto flash: Dark environment detected - enabling flash")
            enableAutoFlashTorch()
        } else {
            DivineCameraLog.d(TAG, "Auto flash: Bright environment - flash not needed")
        }
    }

    /**
     * Enables torch/screen flash for auto flash mode.
     */
    private fun enableAutoFlashTorch() {
        autoFlashTorchEnabled = true
        
        try {
            if (currentLens == CameraSelector.LENS_FACING_FRONT) {
                enableScreenFlash()
                DivineCameraLog.d(TAG, "Auto flash: Screen flash enabled for front camera")
            } else {
                camera?.let { cam ->
                    applyLowLightBoost(cam)
                    applyTorch(cam, true)
                }
                DivineCameraLog.d(TAG, "Auto flash: Torch enabled for back camera")
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Auto flash: Failed to enable torch", e)
        }
    }
    
    /**
     * Disables torch/screen flash if it was enabled by auto flash mode.
     * Called when recording stops.
     */
    private fun disableAutoFlashTorch() {
        if (!autoFlashTorchEnabled) return
        
        autoFlashTorchEnabled = false
        
        try {
            if (currentLens == CameraSelector.LENS_FACING_FRONT) {
                disableScreenFlash()
                DivineCameraLog.d(TAG, "Auto flash: Screen flash disabled for front camera")
            } else {
                camera?.let { cam ->
                    applyTorch(cam, false)
                    applyLowLightBoost(cam)
                }
                DivineCameraLog.d(TAG, "Auto flash: Torch disabled for back camera")
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Auto flash: Failed to disable torch", e)
        }
    }

    /**
     * Sets the focus point in normalized coordinates (0.0-1.0).
     * Uses CameraX FocusMeteringAction with explicit AF+AE flags and spot metering.
     * Focus is locked for 3 seconds, then returns to continuous auto-focus.
     */
    fun setFocusPoint(x: Float, y: Float): Boolean {
        val cam = camera ?: return false
        if (highSpeed != null) return false

        return try {
            // SurfaceOrientedMeteringPointFactory with (1f, 1f) accepts normalized 0-1 coordinates
            val factory = SurfaceOrientedMeteringPointFactory(1f, 1f)
            lastFocusPoint = x to y
            // A tap overrides a held focus and exposure.
            releaseMeteringLocks(cam, focus = true)
            
            // Create a SMALL metering point (10% of frame) for spot-metering like native camera
            // The third parameter is the size of the metering region (0.0 to 1.0)
            // Smaller = more precise exposure adjustment at tap point
            val point = factory.createPoint(x, y, 0.1f)
            
            // Use all three flags for complete metering adjustment:
            // FLAG_AF = Autofocus (focus on tap point)
            // FLAG_AE = Auto Exposure (adjust brightness/contrast based on tap point)
            // FLAG_AWB = Auto White Balance (adjust color temperature)
            val action = FocusMeteringAction.Builder(
                point, 
                FocusMeteringAction.FLAG_AF or FocusMeteringAction.FLAG_AE or FocusMeteringAction.FLAG_AWB
            )
                .setAutoCancelDuration(3, java.util.concurrent.TimeUnit.SECONDS)
                .build()
            
            val future = cam.cameraControl.startFocusAndMetering(action)
            future.addListener({
                try {
                    val result = future.get()
                    DivineCameraLog.d(TAG, "Focus+AE ${if (result.isFocusSuccessful) "successful" else "adjusting"} at: ($x, $y)")
                } catch (e: Exception) {
                    DivineCameraLog.d(TAG, "Focus check: ${e.message}")
                }
            }, ContextCompat.getMainExecutor(context))
            
            DivineCameraLog.d(TAG, "Focus point set: ($x, $y) with FLAG_AF|FLAG_AE, 10% spot metering")
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to set focus point", e)
            false
        }
    }

    /**
     * Sets the exposure point in normalized coordinates (0.0-1.0).
     * For exposure-only adjustment without changing focus.
     */
    fun setExposurePoint(x: Float, y: Float): Boolean {
        val cam = camera ?: return false
        if (highSpeed != null) return false

        return try {
            // SurfaceOrientedMeteringPointFactory with (1f, 1f) accepts normalized 0-1 coordinates
            val factory = SurfaceOrientedMeteringPointFactory(1f, 1f)
            val point = factory.createPoint(x, y)
            releaseMeteringLocks(cam, focus = false)
            
            val action = FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AE)
                // Keep exposure locked for 5 seconds before returning to auto
                .setAutoCancelDuration(5, java.util.concurrent.TimeUnit.SECONDS)
                .build()
            cam.cameraControl.startFocusAndMetering(action)
            DivineCameraLog.d(TAG, "Exposure point set: ($x, $y)")
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to set exposure point", e)
            false
        }
    }
    
    /**
     * Cancels any active focus/metering lock and returns to continuous auto-focus.
     * Call this when you want to reset focus behavior after a tap-to-focus.
     */
    fun cancelFocusAndMetering(): Boolean {
        val cam = camera ?: return false
        
        return try {
            releaseMeteringLocks(cam, focus = true)
            cam.cameraControl.cancelFocusAndMetering()
            DivineCameraLog.d(TAG, "Focus and metering cancelled - returning to continuous auto-focus")
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to cancel focus and metering", e)
            false
        }
    }

    /**
     * Applies the picture settings from the recorder's settings page and
     * returns the camera state with the values the camera accepted.
     *
     * Values the active camera cannot do are dropped: the exposure offset is
     * clamped to the camera's range and rounded to its step, unsupported locks
     * and manual controls stay off, an unsupported white balance mode falls
     * back to auto, and manual values are clamped to the sensor's ranges. A
     * manual value that is missing takes what the camera metered last. A
     * manual value replaces the automatic controls of its kind; manual white
     * balance is iOS only and ignored here. The set is kept and applied again
     * after every bind. Returns null when no camera is bound.
     */
    @SuppressLint("UnsafeOptInUsageError")
    fun setPictureSettings(
        exposureOffset: Float,
        exposureLocked: Boolean,
        focusLocked: Boolean,
        whiteBalanceLocked: Boolean,
        whiteBalanceMode: String,
        manualExposure: Map<String, Any?>? = null,
        manualFocus: Map<String, Any?>? = null
    ): MutableMap<String, Any?>? {
        val cam = camera ?: return null
        val info = Camera2CameraInfo.from(cam.cameraInfo)
        val focusWasLocked = pictureFocusLocked || appliedManualFocusPosition(info) != null

        manualExposureSetting.write(
            manualExposure,
            manualExposureRanges(info),
            metered = ManualExposure(currentIso, currentExposureTime)
        )
        pictureManualFocusPosition = manualFocus?.let {
            repeatedFocusPosition(it, pictureManualFocusPosition)
                ?: requestedManualFocusPosition(it, info)
        }
        pictureExposureOffset = appliedExposureOffset(exposureOffset, cam.cameraInfo.exposureState)
        // A choice this lens cannot apply stays dormant, and the lens runs the
        // automatic controls the page shows for it.
        pictureExposureLocked = exposureLocked &&
            manualExposureSetting.appliedOn(manualExposureRanges(info)) == null &&
            isAeLockAvailable(info)
        pictureFocusLocked = focusLocked &&
            appliedManualFocusPosition(info) == null &&
            isFocusLockAvailable(cam)
        // A preset the bound lens lacks is kept: that lens runs auto, and the
        // preset returns with a lens that has it, so a write made on it (a
        // brightness change) does not lose it.
        pictureWhiteBalanceMode =
            if (WHITE_BALANCE_MODES.any { it.first == whiteBalanceMode }) whiteBalanceMode
            else WHITE_BALANCE_AUTO
        // A preset already fixes the white balance; the lock only holds auto.
        pictureWhiteBalanceLocked = whiteBalanceLocked &&
            pictureWhiteBalanceMode == WHITE_BALANCE_AUTO &&
            isAwbLockAvailable(info)

        if (focusWasLocked && !pictureFocusLocked) {
            logIfFailed(cam.cameraControl.cancelFocusAndMetering(), "focus release")
        }
        applyPictureSettings(cam, refocus = pictureFocusLocked && !focusWasLocked)
        // The boost runs only under auto exposure.
        applyLowLightBoost(cam)
        DivineCameraLog.d(
            TAG,
            "Picture settings: ev=$pictureExposureOffset aeLock=$pictureExposureLocked " +
                "afLock=$pictureFocusLocked awbLock=$pictureWhiteBalanceLocked " +
                "wb=$pictureWhiteBalanceMode " +
                "manualExposure=${pictureManualExposure?.let { "ISO ${it.iso} ${it.exposureTimeNs}ns" } ?: "auto"} " +
                "manualFocus=${pictureManualFocusPosition ?: "auto"}"
        )
        return getCameraState()
    }

    /**
     * The microphones the picker offers right now, one per kind: maps with
     * the kind as `id` and `type`, and the product name of the first device
     * of that kind as `name` (empty for the built-in one).
     */
    fun getAudioInputs(): List<Map<String, Any?>> {
        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: return emptyList()
        val devices = audioManager.getDevices(AudioManager.GET_DEVICES_INPUTS)
        val types = devices.map { it.type }.toIntArray()
        return audioInputKinds(types).map { kind ->
            val name = if (kind == AUDIO_INPUT_BUILT_IN) {
                ""
            } else {
                devices.firstOrNull { audioInputKind(it.type) == kind }
                    ?.productName?.toString().orEmpty()
            }
            mapOf("id" to kind, "type" to kind, "name" to name)
        }
    }

    /**
     * Records from the chosen kind of microphone ([preferredAudioInput]), or
     * lets the source pick with null. Returns false for an unknown kind.
     *
     * CameraX fixes the audio source when it builds a Recorder, so the
     * recorder is rebuilt now, or before the next take when one is running.
     */
    fun setAudioInput(id: String?): Boolean {
        val known = setOf(
            AUDIO_INPUT_BUILT_IN,
            AUDIO_INPUT_WIRED,
            AUDIO_INPUT_USB,
            AUDIO_INPUT_BLUETOOTH
        )
        if (id != null && id !in known) return false
        if (id == preferredAudioInput) return true
        preferredAudioInput = id
        DivineCameraLog.info(
            "Microphone chosen: ${id ?: "automatic"}",
            name = "DivineCamera.Audio"
        )
        updateBluetoothScoLink()
        rebuildRecorderForAudio("the microphone changed")
        return true
    }

    /**
     * Captures the microphone without the platform's speech-tuned processing,
     * or with it again. Like a microphone change, it rebuilds the recorder.
     */
    fun setPreferUnprocessedAudio(enabled: Boolean) {
        if (enabled == prefersUnprocessedAudio) return
        prefersUnprocessedAudio = enabled
        rebuildRecorderForAudio("the audio processing changed")
    }

    /**
     * Rebuilds the recorder so it resolves its audio source again, now or,
     * while a take runs, before the next one.
     */
    private fun rebuildRecorderForAudio(reason: String) {
        val provider = cameraProvider
        if (isRecording || recording != null || provider == null || camera == null) {
            recorderNeedsReplacement = true
            return
        }
        try {
            replaceRecorder(provider, reason)
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to rebuild the recorder: $reason", e)
            recorderNeedsReplacement = true
        }
    }

    /**
     * Mirrors what the front camera records, or stops mirroring it. CameraX
     * fixes the mirroring when it builds a video capture, so a bound front
     * camera is rebound. Completes once it delivers frames again.
     */
    fun setMirrorFrontCameraOutput(
        enabled: Boolean,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        if (enabled == mirrorFrontCameraOutput) {
            callback(getCameraState(), null)
            return
        }
        if (isRecording || recording != null) {
            callback(null, "Cannot change mirroring while recording")
            return
        }
        mirrorFrontCameraOutput = enabled
        DivineCameraLog.info(
            "Front camera mirroring ${if (enabled) "on" else "off"}",
            name = "DivineCamera.Recording"
        )
        val provider = cameraProvider
        if (isDualCameraEnabled && provider != null) {
            // One of the two is the front camera, whichever one leads.
            try {
                replaceRecorder(provider, reason = "the mirroring changed")
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "Failed to rebind for the mirroring", e)
                mirrorFrontCameraOutput = !enabled
                recorderNeedsReplacement = true
                callback(null, "Failed to change mirroring: ${e.message}")
                return
            }
            completeOnSettledFrames(callback)
            return
        }
        // Not bound yet, or the back camera runs: the next bind applies it.
        if (camera == null || isAutoSwitching ||
            currentLens != CameraSelector.LENS_FACING_FRONT
        ) {
            callback(getCameraState(), null)
            return
        }
        // switchCamera disables the screen flash first; keep a lit front torch
        // on across this rebind since the recorder keeps flashMode as torch.
        val restoreScreenFlash = isTorchEnabled &&
            currentLens == CameraSelector.LENS_FACING_FRONT
        rebindKeepingZoom(
            onBound = {
                if (restoreScreenFlash &&
                    isTorchEnabled &&
                    currentLens == CameraSelector.LENS_FACING_FRONT
                ) {
                    enableScreenFlash()
                }
            }
        ) { state, error ->
            // Dart keeps the old choice on an error, so this side must too.
            if (error != null) {
                mirrorFrontCameraOutput = !enabled
                if (restoreScreenFlash &&
                    isTorchEnabled &&
                    currentLens == CameraSelector.LENS_FACING_FRONT
                ) {
                    enableScreenFlash()
                }
            }
            callback(state, error)
        }
    }

    /** Binds the current lens again like a stabilization change, keeping the zoom. */
    private fun rebindKeepingZoom(
        onBound: (() -> Unit)? = null,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        val zoomToRestore =
            if (autoLensSwitchEnabled) virtualCurrentZoom else currentZoom
        switchCamera(
            currentLensType,
            onBound = {
                if (zoomToRestore != 1.0f) {
                    setZoomLevel(zoomToRestore)
                }
                onBound?.invoke()
            },
            callback = callback
        )
    }

    /**
     * Opens a Bluetooth SCO link while a classic Bluetooth headset is chosen
     * and connected, and closes it otherwise. A classic headset carries its
     * microphone only over SCO; the audio policy then records the MIC family
     * from it. LE Audio needs no link.
     */
    @Suppress("DEPRECATION")
    private fun updateBluetoothScoLink() {
        val audioManager =
            context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager ?: return
        val types = audioManager
            .getDevices(AudioManager.GET_DEVICES_INPUTS)
            .map { it.type }
            .toIntArray()
        val wanted = !isPaused &&
            preferredAudioInput == AUDIO_INPUT_BLUETOOTH &&
            needsBluetoothScoLink(types)
        if (wanted == holdsBluetoothScoLink) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                if (wanted) {
                    val headset = audioManager.availableCommunicationDevices
                        .firstOrNull { it.type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO }
                    holdsBluetoothScoLink =
                        headset != null && audioManager.setCommunicationDevice(headset)
                } else {
                    audioManager.clearCommunicationDevice()
                    holdsBluetoothScoLink = false
                }
            } else if (wanted) {
                audioManager.startBluetoothSco()
                audioManager.isBluetoothScoOn = true
                holdsBluetoothScoLink = true
            } else {
                audioManager.isBluetoothScoOn = false
                audioManager.stopBluetoothSco()
                holdsBluetoothScoLink = false
            }
        } catch (e: Exception) {
            DivineCameraLog.warning(
                "Bluetooth microphone link failed: ${e.message}",
                name = "DivineCamera.Audio"
            )
        }
        DivineCameraLog.info(
            "Bluetooth microphone link ${if (holdsBluetoothScoLink) "open" else "closed"}",
            name = "DivineCamera.Audio"
        )
    }

    /**
     * Turns the low-light boost on or off and returns the camera state.
     *
     * The choice is kept and applied to every camera bound later. A camera
     * that cannot boost ignores it, and while the torch is lit or two
     * cameras run the boost waits. Returns null when no camera is bound.
     */
    fun setLowLightBoostEnabled(enabled: Boolean): MutableMap<String, Any?>? {
        lowLightBoostRequested = enabled
        val cam = camera ?: return null
        applyLowLightBoost(cam)
        DivineCameraLog.d(TAG, "Low-light boost requested: $enabled")
        return getCameraState()
    }

    /** Whether the back camera's torch is lit, by the user or by auto flash. */
    private val isTorchLit: Boolean
        get() = currentLens != CameraSelector.LENS_FACING_FRONT &&
            (isTorchEnabled || autoFlashTorchEnabled)

    /**
     * Writes the low-light boost to [cam]: on when the user asked for it, no
     * torch is lit and only one camera runs. Call it before lighting the
     * torch and after putting it out; CameraX runs the two in order.
     */
    private fun applyLowLightBoost(cam: Camera) {
        if (highSpeed != null) return
        val info = cam.cameraInfo
        if (!info.isLowLightBoostSupported) return
        if (lowLightBoostObservedInfo !== info) {
            lowLightBoostObservedInfo?.lowLightBoostState?.removeObserver(lowLightBoostObserver)
            info.lowLightBoostState.observeForever(lowLightBoostObserver)
            lowLightBoostObservedInfo = info
        }
        // The pair's use cases are in place before its main camera is bound.
        val runsTwoCameras = isDualCameraEnabled || secondaryPreview != null
        // The boost lengthens auto exposure; manual exposure has none.
        val wanted = lowLightBoostRequested && !isTorchLit && !runsTwoCameras &&
            appliedManualExposure(cam) == null
        logIfFailed(cam.cameraControl.enableLowLightBoostAsync(wanted), "low-light boost")
    }

    /** Puts every picture setting back to the camera's automatic behavior. */
    private fun resetPictureSettings() {
        pictureExposureOffset = 0f
        pictureExposureLocked = false
        pictureFocusLocked = false
        pictureWhiteBalanceLocked = false
        pictureWhiteBalanceMode = WHITE_BALANCE_AUTO
        manualExposureSetting.clear()
        pictureManualFocusPosition = null
        lastFocusPoint = null
    }

    /**
     * Writes the picture settings to [cam]. With [refocus], a focus lock
     * focuses once at the last tapped point (or the center) and then holds;
     * without it an already-held focus is left alone.
     *
     * What [cam] lacks is skipped and the setting kept, so it comes back with
     * a lens that has it (an automatic lens change while zooming). The
     * exposure and white balance locks wait until [cam] has metered its scene
     * (see [meteringGate]).
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun applyPictureSettings(cam: Camera, refocus: Boolean) {
        try {
            val exposureState = cam.cameraInfo.exposureState
            if (exposureState.isExposureCompensationSupported) {
                logIfFailed(
                    cam.cameraControl.setExposureCompensationIndex(
                        exposureIndexFor(pictureExposureOffset, exposureState)
                    ),
                    "exposure compensation"
                )
            }
            val info = Camera2CameraInfo.from(cam.cameraInfo)
            val holdsLocks = meteringGate.isSettled
            val options = CaptureRequestOptions.Builder()
                .setCaptureRequestOption(
                    CaptureRequest.CONTROL_AWB_MODE,
                    awbModeFor(appliedWhiteBalanceMode(info))
                )
            // A lens without the manual sensor capability (an automatic lens
            // change while zooming) runs auto, and the values come back with
            // a lens that has it.
            val manualExposure = manualExposureSetting.appliedOn(manualExposureRanges(info))
            if (manualExposure != null) {
                options
                    .setCaptureRequestOption(
                        CaptureRequest.CONTROL_AE_MODE,
                        CameraMetadata.CONTROL_AE_MODE_OFF
                    )
                    .setCaptureRequestOption(CaptureRequest.SENSOR_SENSITIVITY, manualExposure.iso)
                    .setCaptureRequestOption(
                        CaptureRequest.SENSOR_EXPOSURE_TIME,
                        manualExposure.exposureTimeNs
                    )
                    .setCaptureRequestOption(
                        CaptureRequest.SENSOR_FRAME_DURATION,
                        MANUAL_FRAME_DURATION_NS
                    )
            } else if (isAeLockAvailable(info)) {
                options.setCaptureRequestOption(
                    CaptureRequest.CONTROL_AE_LOCK,
                    holdsLocks && pictureExposureLocked
                )
            }
            val manualFocusPosition = appliedManualFocusPosition(info)
            if (manualFocusPosition != null) {
                options
                    .setCaptureRequestOption(
                        CaptureRequest.CONTROL_AF_MODE,
                        CameraMetadata.CONTROL_AF_MODE_OFF
                    )
                    .setCaptureRequestOption(
                        CaptureRequest.LENS_FOCUS_DISTANCE,
                        focusDistanceFor(manualFocusPosition, minimumFocusDistance(info))
                    )
            }
            if (isAwbLockAvailable(info)) {
                options.setCaptureRequestOption(
                    CaptureRequest.CONTROL_AWB_LOCK,
                    holdsLocks && pictureWhiteBalanceLocked
                )
            }
            logIfFailed(
                Camera2CameraControl.from(cam.cameraControl)
                    .setCaptureRequestOptions(options.build()),
                "exposure and white balance options"
            )
            if (refocus && pictureFocusLocked && isFocusLockAvailable(cam)) {
                logIfFailed(
                    cam.cameraControl.startFocusAndMetering(focusLockAction()),
                    "focus lock"
                )
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to apply picture settings", e)
        }
    }

    /**
     * Hands a preview result of a freshly bound camera to [meteringGate] and,
     * once it reports the camera metered, writes the held locks on the main
     * thread. Camera2 capture thread.
     */
    private fun checkMeteringSettled(session: CameraCaptureSession, result: TotalCaptureResult) {
        val aeState = result.get(CaptureResult.CONTROL_AE_STATE)
        val awbState = result.get(CaptureResult.CONTROL_AWB_STATE)
        // Manual exposure runs with auto exposure off, which never converges.
        val aeSettled = aeState == null ||
            result.get(CaptureResult.CONTROL_AE_MODE) == CaptureResult.CONTROL_AE_MODE_OFF ||
            aeState == CaptureResult.CONTROL_AE_STATE_CONVERGED ||
            aeState == CaptureResult.CONTROL_AE_STATE_FLASH_REQUIRED ||
            aeState == CaptureResult.CONTROL_AE_STATE_LOCKED
        // A white balance preset reports INACTIVE: it does not meter.
        val awbSettled = awbState == null ||
            awbState == CaptureResult.CONTROL_AWB_STATE_CONVERGED ||
            awbState == CaptureResult.CONTROL_AWB_STATE_LOCKED ||
            result.get(CaptureResult.CONTROL_AWB_MODE) != CaptureResult.CONTROL_AWB_MODE_AUTO
        val frameCameraId = runCatching { session.device.id }.getOrNull()
        val ticket = meteringGate.onFrame(frameCameraId, aeSettled && awbSettled) ?: return
        mainHandler.post {
            if (!meteringGate.settle(ticket)) return@post
            if (highSpeed != null) return@post
            val cam = camera ?: return@post
            if (pictureExposureLocked || pictureWhiteBalanceLocked) {
                applyPictureSettings(cam, refocus = false)
            }
        }
    }

    @SuppressLint("UnsafeOptInUsageError")
    private fun cameraIdOf(cam: Camera): String? =
        runCatching { Camera2CameraInfo.from(cam.cameraInfo).cameraId }.getOrNull()

    /**
     * Puts the second camera of a dual pair back on auto. It keeps the
     * Camera2 options it had as the main camera across the rebind, and the
     * picture settings belong to the main camera alone.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun clearPictureSettings(cam: Camera) {
        logIfFailed(
            Camera2CameraControl.from(cam.cameraControl).clearCaptureRequestOptions(),
            "second camera options"
        )
        if (cam.cameraInfo.exposureState.isExposureCompensationSupported) {
            logIfFailed(
                cam.cameraControl.setExposureCompensationIndex(0),
                "second camera exposure compensation"
            )
        }
        logIfFailed(cam.cameraControl.cancelFocusAndMetering(), "second camera focus")
    }

    /** A focus action at the last tapped point (or the center) that holds. */
    private fun focusLockAction(): FocusMeteringAction {
        val (x, y) = lastFocusPoint ?: (0.5f to 0.5f)
        val point = SurfaceOrientedMeteringPointFactory(1f, 1f).createPoint(x, y, 0.1f)
        return FocusMeteringAction.Builder(point, FocusMeteringAction.FLAG_AF)
            .disableAutoCancel()
            .build()
    }

    /**
     * Logs a camera control call that failed. A newer call cancelling it, as
     * every slider step does to the one before, is not a failure.
     */
    private fun logIfFailed(future: ListenableFuture<*>, what: String) {
        future.addListener({
            try {
                future.get()
            } catch (e: Exception) {
                val cause = (e as? java.util.concurrent.ExecutionException)?.cause ?: e
                if (cause !is CameraControl.OperationCanceledException &&
                    cause !is java.util.concurrent.CancellationException
                ) {
                    DivineCameraLog.w(TAG, "Picture settings: $what failed: ${cause.message}")
                }
            }
        }, ContextCompat.getMainExecutor(context))
    }

    /**
     * Drops the exposure lock and manual exposure, and with [focus] the focus
     * lock and manual focus, before a tap meters a new point. The tap's own
     * metering action replaces a held focus.
     */
    private fun releaseMeteringLocks(cam: Camera, focus: Boolean) {
        val dropFocus = focus && (pictureFocusLocked || pictureManualFocusPosition != null)
        val dropsManualExposure = pictureManualExposure != null
        if (!pictureExposureLocked && !dropsManualExposure && !dropFocus) return
        pictureExposureLocked = false
        manualExposureSetting.clear()
        if (dropFocus) {
            pictureFocusLocked = false
            pictureManualFocusPosition = null
        }
        applyPictureSettings(cam, refocus = false)
        // Auto exposure is back, so the boost may run again.
        if (dropsManualExposure) applyLowLightBoost(cam)
    }

    private fun exposureIndexFor(offset: Float, state: ExposureState): Int {
        val step = state.exposureCompensationStep.toFloat()
        if (step <= 0f) return 0
        val range = state.exposureCompensationRange
        return Math.round(offset / step).coerceIn(range.lower, range.upper)
    }

    private fun appliedExposureOffset(offset: Float, state: ExposureState): Float {
        if (!state.isExposureCompensationSupported) return 0f
        return exposureIndexFor(offset, state) *
            state.exposureCompensationStep.toFloat()
    }

    @SuppressLint("UnsafeOptInUsageError")
    private fun isAeLockAvailable(info: Camera2CameraInfo): Boolean =
        info.getCameraCharacteristic(CameraCharacteristics.CONTROL_AE_LOCK_AVAILABLE) == true

    @SuppressLint("UnsafeOptInUsageError")
    private fun isAwbLockAvailable(info: Camera2CameraInfo): Boolean =
        info.getCameraCharacteristic(CameraCharacteristics.CONTROL_AWB_LOCK_AVAILABLE) == true

    @SuppressLint("UnsafeOptInUsageError")
    private fun hasManualSensor(info: Camera2CameraInfo): Boolean =
        info.getCameraCharacteristic(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)
            ?.contains(CameraMetadata.REQUEST_AVAILABLE_CAPABILITIES_MANUAL_SENSOR) == true

    /**
     * Whether [info]'s camera takes an ISO and exposure time with auto
     * exposure off. Budget phones and most front cameras cannot.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun isManualExposureAvailable(info: Camera2CameraInfo): Boolean {
        val aeModes = info.getCameraCharacteristic(
            CameraCharacteristics.CONTROL_AE_AVAILABLE_MODES
        ) ?: IntArray(0)
        return hasManualSensor(info) &&
            aeModes.contains(CameraMetadata.CONTROL_AE_MODE_OFF) &&
            info.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_SENSITIVITY_RANGE) != null &&
            info.getCameraCharacteristic(CameraCharacteristics.SENSOR_INFO_EXPOSURE_TIME_RANGE) != null
    }

    /**
     * The manual exposure [cam] runs, or null when it runs auto exposure: a
     * lens without a manual sensor leaves the choice dormant.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun appliedManualExposure(cam: Camera?): ManualExposure? {
        val bound = cam ?: return null
        return manualExposureSetting.appliedOn(
            manualExposureRanges(Camera2CameraInfo.from(bound.cameraInfo))
        )
    }

    /**
     * The lens position [info]'s camera holds, or null when it runs
     * autofocus: a lens that cannot hold one leaves the choice dormant.
     */
    private fun appliedManualFocusPosition(info: Camera2CameraInfo): Float? =
        pictureManualFocusPosition?.takeIf { isManualFocusAvailable(info) }

    /** Whether [info]'s camera holds a focus distance with autofocus off. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun isManualFocusAvailable(info: Camera2CameraInfo): Boolean {
        val afModes = info.getCameraCharacteristic(
            CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES
        ) ?: IntArray(0)
        return hasManualSensor(info) &&
            minimumFocusDistance(info) > 0f &&
            afModes.contains(CameraMetadata.CONTROL_AF_MODE_OFF)
    }

    /** The nearest focus distance in diopters; 0 for a fixed-focus lens. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun minimumFocusDistance(info: Camera2CameraInfo): Float =
        info.getCameraCharacteristic(CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE) ?: 0f

    /** [info]'s manual sensor ranges, or null when it has no manual sensor. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun manualExposureRanges(info: Camera2CameraInfo): ManualExposureRanges? {
        if (!isManualExposureAvailable(info)) return null
        val isoRange = info.getCameraCharacteristic(
            CameraCharacteristics.SENSOR_INFO_SENSITIVITY_RANGE
        ) ?: return null
        val timeRange = info.getCameraCharacteristic(
            CameraCharacteristics.SENSOR_INFO_EXPOSURE_TIME_RANGE
        ) ?: return null
        return ManualExposureRanges(
            isoLower = isoRange.lower,
            isoUpper = isoRange.upper,
            exposureTimeLowerNs = timeRange.lower,
            exposureTimeUpperNs = timeRange.upper,
        )
    }

    /**
     * The lens position [request] asks for, or where autofocus has the lens
     * when it sets none; null when [info]'s camera cannot hold a distance.
     */
    private fun requestedManualFocusPosition(
        request: Map<String, Any?>,
        info: Camera2CameraInfo
    ): Float? {
        if (!isManualFocusAvailable(info)) return null
        val position = (request["position"] as? Number)?.toFloat()
            ?: focusPositionFor(currentFocusDistance, minimumFocusDistance(info))
        return position.coerceIn(0f, 1f)
    }

    /**
     * Fixed-focus cameras report a minimum focus distance of 0, and a camera
     * without AF metering regions cannot run the focus action the lock uses.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun isFocusLockAvailable(cam: Camera): Boolean {
        val info = Camera2CameraInfo.from(cam.cameraInfo)
        val minFocus = info.getCameraCharacteristic(
            CameraCharacteristics.LENS_INFO_MINIMUM_FOCUS_DISTANCE
        ) ?: 0f
        val afModes = info.getCameraCharacteristic(
            CameraCharacteristics.CONTROL_AF_AVAILABLE_MODES
        ) ?: IntArray(0)
        return minFocus > 0f &&
            afModes.contains(CameraMetadata.CONTROL_AF_MODE_AUTO) &&
            cam.cameraInfo.isFocusMeteringSupported(focusLockAction())
    }

    @SuppressLint("UnsafeOptInUsageError")
    private fun availableWhiteBalanceModes(info: Camera2CameraInfo): List<String> {
        val modes = info.getCameraCharacteristic(
            CameraCharacteristics.CONTROL_AWB_AVAILABLE_MODES
        ) ?: IntArray(0)
        return WHITE_BALANCE_MODES.filter { (_, awbMode) ->
            awbMode == CameraMetadata.CONTROL_AWB_MODE_AUTO || modes.contains(awbMode)
        }.map { (name, _) -> name }
    }

    /** The white balance mode [info]'s lens runs: the held one, or auto if it lacks it. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun appliedWhiteBalanceMode(info: Camera2CameraInfo): String =
        if (pictureWhiteBalanceMode in availableWhiteBalanceModes(info)) {
            pictureWhiteBalanceMode
        } else {
            WHITE_BALANCE_AUTO
        }

    private fun awbModeFor(mode: String): Int =
        WHITE_BALANCE_MODES.firstOrNull { it.first == mode }?.second
            ?: CameraMetadata.CONTROL_AWB_MODE_AUTO

    /** Picture settings and what the active camera supports, for Dart. */
    @SuppressLint("UnsafeOptInUsageError")
    private fun pictureSettingsState(): Map<String, Any?> {
        // A high-speed session takes none of the picture settings.
        val cam = camera.takeIf { highSpeed == null }
        val exposureState = cam?.cameraInfo?.exposureState
        val info = cam?.let { Camera2CameraInfo.from(it.cameraInfo) }
        val step = if (exposureState?.isExposureCompensationSupported == true) {
            exposureState.exposureCompensationStep.toDouble()
        } else {
            0.0
        }
        val range = exposureState?.exposureCompensationRange
        val settings = mutableMapOf<String, Any?>(
            "exposureOffset" to pictureExposureOffset.toDouble(),
            "isExposureLocked" to pictureExposureLocked,
            "isFocusLocked" to pictureFocusLocked,
            "isWhiteBalanceLocked" to pictureWhiteBalanceLocked,
            "whiteBalanceMode" to pictureWhiteBalanceMode
        )
        val exposureRanges = info?.let { manualExposureRanges(it) }
        // What the bound camera runs; the choice stays for a lens that
        // reaches it.
        manualExposureSetting.shownOn(exposureRanges)?.let {
            settings["manualExposure"] = manualExposureMap(it)
        }
        pictureManualFocusPosition?.let {
            settings["manualFocus"] = mapOf("position" to it.toDouble())
        }
        return mapOf(
            "pictureSettings" to settings,
            "minExposureOffset" to (if (range != null) range.lower * step else 0.0),
            "maxExposureOffset" to (if (range != null) range.upper * step else 0.0),
            "exposureOffsetStep" to step,
            "isExposureLockSupported" to (info?.let { isAeLockAvailable(it) } ?: false),
            "isFocusLockSupported" to (cam?.let { isFocusLockAvailable(it) } ?: false),
            "isWhiteBalanceLockSupported" to (info?.let { isAwbLockAvailable(it) } ?: false),
            "availableWhiteBalanceModes" to
                (info?.let { availableWhiteBalanceModes(it) } ?: listOf(WHITE_BALANCE_AUTO)),
            // A concurrent pair runs without the boost.
            "isLowLightBoostSupported" to
                (!isDualCameraEnabled && cam?.cameraInfo?.isLowLightBoostSupported == true),
            "isManualExposureSupported" to (exposureRanges != null),
            "minIso" to (exposureRanges?.isoLower?.toDouble() ?: 0.0),
            "maxIso" to (exposureRanges?.isoUpper?.toDouble() ?: 0.0),
            "minExposureDurationUs" to (exposureRanges?.shortestUs ?: 0L),
            "maxExposureDurationUs" to (exposureRanges?.longestUs ?: 0L),
            "isManualFocusSupported" to (info?.let { isManualFocusAvailable(it) } ?: false),
            // Android has no color temperature API.
            "isManualWhiteBalanceSupported" to false
        )
    }

    /**
     * Computes the virtual zoom range across all available back-facing lenses.
     * Virtual zoom 1.0 = main camera at native 1x.
     * Below 1.0 = ultra-wide territory.
     * Above telephotoRatio = telephoto territory.
     *
     * Call after camera binds to ensure accurate zoom ranges.
     */
    private fun computeVirtualZoomRanges() {
        // Only for back-facing cameras with multiple lenses
        if (currentLens == CameraSelector.LENS_FACING_FRONT
            || mainCameraFocalLength <= 0f
        ) {
            autoLensSwitchEnabled = false
            virtualMinZoom = minZoom
            virtualMaxZoom = maxZoom
            virtualCurrentZoom = currentZoom
            return
        }

        // If the bound camera already supports zooming below 1.0x,
        // it is a logical multi-camera whose HAL handles smooth
        // cross-fade transitions between physical sensors internally.
        // Skip manual auto-switching for a much smoother experience.
        if (minZoom < 1.0f) {
            autoLensSwitchEnabled = false
            virtualMinZoom = minZoom
            virtualMaxZoom = maxZoom
            virtualCurrentZoom = currentZoom
            DivineCameraLog.d(
                TAG,
                "Logical multi-camera detected " +
                    "(native minZoom=$minZoom, maxZoom=$maxZoom), " +
                    "using native zoom for smooth transitions"
            )
            return
        }

        // Refine max zoom estimates with actual CameraX values
        when (currentLensType) {
            "back" -> mainNativeMaxZoom = maxZoom
            "ultraWide" -> ultraWideNativeMaxZoom = maxZoom
            "telephoto" -> telephotoNativeMaxZoom = maxZoom
        }

        // Focal length ratios relative to main camera
        if (ultraWideCameraFocalLength > 0f
            && ultraWideCameraId != null
        ) {
            ultraWideZoomRatio =
                ultraWideCameraFocalLength / mainCameraFocalLength
        }
        if (telephotoCameraFocalLength > 0f
            && telephotoCameraId != null
        ) {
            telephotoZoomRatio =
                telephotoCameraFocalLength / mainCameraFocalLength
        }

        // Virtual min: ultra-wide at native 1x, or main camera's min
        virtualMinZoom = if (
            ultraWideCameraId != null && ultraWideZoomRatio > 0f
        ) {
            ultraWideZoomRatio
        } else {
            minZoom
        }

        // Virtual max: telephoto at max zoom, or main camera's max
        virtualMaxZoom = if (
            telephotoCameraId != null && telephotoZoomRatio > 0f
        ) {
            telephotoZoomRatio * telephotoNativeMaxZoom
        } else {
            mainNativeMaxZoom
        }

        // Current virtual zoom derived from active lens
        virtualCurrentZoom = when (currentLensType) {
            "ultraWide" -> currentZoom * ultraWideZoomRatio
            "telephoto" -> currentZoom * telephotoZoomRatio
            else -> currentZoom
        }

        autoLensSwitchEnabled = autoLensSwitchRequested &&
            (ultraWideCameraId != null || telephotoCameraId != null)

        DivineCameraLog.d(
            TAG,
            "Virtual zoom: min=$virtualMinZoom, max=$virtualMaxZoom, " +
                "current=$virtualCurrentZoom, uwRatio=$ultraWideZoomRatio, " +
                "teleRatio=$telephotoZoomRatio, enabled=$autoLensSwitchEnabled"
        )
    }

    /**
     * Converts a virtual zoom level to the target lens type and native zoom.
     * Uses hysteresis to prevent oscillation at transition points.
     */
    private fun virtualToNativeZoom(
        virtualZoom: Float
    ): Pair<String, Float> {
        // Ultra-wide range: below 1.0x (with hysteresis)
        if (ultraWideCameraId != null) {
            val useUltraWide = if (currentLensType == "ultraWide") {
                // Stay on ultra-wide until clearly above 1.0
                virtualZoom < 1.0f + LENS_SWITCH_HYSTERESIS
            } else {
                virtualZoom < 1.0f
            }
            if (useUltraWide) {
                return Pair(
                    "ultraWide",
                    virtualZoom / ultraWideZoomRatio
                )
            }
        }

        // Telephoto range (with hysteresis)
        if (telephotoCameraId != null && telephotoZoomRatio > 1.0f) {
            val useTelephoto = if (currentLensType == "telephoto") {
                // Stay on telephoto until clearly below ratio
                virtualZoom >= telephotoZoomRatio - LENS_SWITCH_HYSTERESIS
            } else {
                virtualZoom >= telephotoZoomRatio
            }
            if (useTelephoto) {
                return Pair(
                    "telephoto",
                    virtualZoom / telephotoZoomRatio
                )
            }
        }

        return Pair("back", virtualZoom)
    }

    /**
     * Internally switches the camera lens for zoom-based auto-switching.
     * Reuses the existing Flutter texture for minimal visual disruption.
     * Does NOT switch during recording to avoid interruption.
     */
    private fun autoSwitchToLens(
        targetLensType: String,
        targetNativeZoom: Float
    ) {
        if (isAutoSwitching || isRecording) return

        val provider = cameraProvider ?: return
        if (activity !is LifecycleOwner) return

        isAutoSwitching = true
        DivineCameraLog.d(
            TAG,
            "Auto-switching $currentLensType -> $targetLensType " +
                "(nativeZoom=$targetNativeZoom)"
        )

        try {
            currentLensType = targetLensType
            currentLens = getLensFacingForType(targetLensType)

            unbindCameras(provider)

            val cameraSelector =
                buildCameraSelectorForLens(targetLensType, provider)
            val targetAspectRatio = AspectRatio.RATIO_16_9

            val stabilizationMode = resolvedCamera2StabilizationMode()

            preview = buildPreviewWithExposureMonitoring(
                targetAspectRatio,
                stabilizationMode,
            )
            // Delay surface provision so the zoom is fully applied
            // before the first frame renders. The Flutter texture keeps
            // the last frame from the previous camera (natural freeze)
            // during the brief delay, preventing a visible zoom jump.
            preview?.setSurfaceProvider(
                ContextCompat.getMainExecutor(context)
            ) { request ->
                val resolution = request.resolution
                videoWidth = resolution.width
                videoHeight = resolution.height
                aspectRatio =
                    videoHeight.toFloat() / videoWidth.toFloat()
                surfaceProducer?.setSize(
                    videoWidth,
                    videoHeight
                )

                // Post surface provision to let setZoomRatio settle
                // in the camera pipeline before any frames flow.
                mainHandler.postDelayed({
                    val surface =
                        resolvePreviewSurface()
                    if (surface != null && surface.isValid) {
                        request.provideSurface(
                            surface,
                            ContextCompat.getMainExecutor(
                                context
                            )
                        ) { result ->
                            DivineCameraLog.d(
                                TAG,
                                "AutoSwitch surface: " +
                                    "${result.resultCode}"
                            )
                        }
                        DivineCameraLog.d(
                            TAG,
                            "AutoSwitch surface provided " +
                                "(delayed)"
                        )
                    } else {
                        DivineCameraLog.w(
                            TAG,
                            "AutoSwitch: preview texture " +
                                "unavailable; declining request"
                        )
                        request.willNotProvideSurface()
                    }
                    isAutoSwitching = false
                }, 100)
            }

            videoCapture = buildVideoCapture(targetAspectRatio)

            camera = bindUseCasesWithPhoto(provider, cameraSelector, targetAspectRatio)

            camera?.let { cam ->
                val zoomState =
                    cam.cameraInfo.zoomState.value
                minZoom = zoomState?.minZoomRatio ?: 1.0f
                maxZoom = zoomState?.maxZoomRatio ?: 1.0f
                hasFlash = cam.cameraInfo.hasFlashUnit() ||
                    (screenFlashFeatureEnabled &&
                        currentLens ==
                        CameraSelector.LENS_FACING_FRONT)

                val clampedZoom =
                    targetNativeZoom.coerceIn(minZoom, maxZoom)
                cam.cameraControl.setZoomRatio(clampedZoom)
                currentZoom = clampedZoom
            }

            computeVirtualZoomRanges()

            DivineCameraLog.d(
                TAG,
                "Auto-switch done: $targetLensType " +
                    "native=$currentZoom virtual=$virtualCurrentZoom"
            )
        } catch (e: Exception) {
            DivineCameraLog.e(
                TAG,
                "Failed to auto-switch to $targetLensType",
                e
            )
            isAutoSwitching = false
        }
    }

    /**
     * Sets the zoom level. When auto lens switching is enabled,
     * accepts a virtual zoom level spanning all available back lenses.
     * 1.0 = main at native 1x. Below 1.0 = ultra-wide. Above
     * telephoto ratio = telephoto.
     *
     * Returns the applied zoom plus the currently available range as a
     * map for the platform channel (shared contract with iOS, where the
     * OS can silently clamp the request), or null on failure. A zoom the
     * lens in use cannot show, such as another lens's zoom mid-take, comes
     * back as the nearest zoom it does show.
     */
    fun setZoomLevel(level: Float): Map<String, Double>? {
        // Without auto lens switching, use direct camera zoom
        if (!autoLensSwitchEnabled) {
            val cam = camera ?: return null
            return try {
                // When auto lens switch is disabled, clamp to 1.0 minimum
                // to prevent native HAL from switching to ultra-wide on
                // logical multi-cameras.
                val effectiveMin = if (!autoLensSwitchRequested && minZoom < 1.0f) 1.0f else minZoom
                val clampedLevel =
                    level.coerceIn(effectiveMin, maxZoom)
                applyZoomRatio(cam, clampedLevel)
                currentZoom = clampedLevel
                DivineCameraLog.d(TAG, "Zoom level set: $clampedLevel")
                zoomStateMap(clampedLevel, effectiveMin, maxZoom)
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "Failed to set zoom level", e)
                null
            }
        }

        // Virtual zoom: map across all back lenses
        val clampedVirtual =
            level.coerceIn(virtualMinZoom, virtualMaxZoom)
        virtualCurrentZoom = clampedVirtual

        val (targetLens, nativeZoom) =
            virtualToNativeZoom(clampedVirtual)

        // Switch lens if needed (skip during recording). Slow motion stays on
        // its lens: another one may not record the rate.
        if (targetLens != currentLensType && !isRecording &&
            requestedSlowMotionFrameRate == null
        ) {
            autoSwitchToLens(targetLens, nativeZoom)
            return zoomStateMap(clampedVirtual, virtualMinZoom, virtualMaxZoom)
        }

        // The lens in use takes the zoom. Mid-take a lens switch would end
        // the take, so a zoom that belongs to another lens stays here too,
        // as close as this lens's range allows, rather than taking the other
        // lens's ratio (on the main camera, a 3x telephoto's ratio for 3.5x
        // is 1.17x). Either way the reply is the zoom this lens shows.
        val cam = camera ?: return null
        return try {
            val lensRatio = currentLensZoomRatio()
            val clampedNative =
                nativeZoomOnLens(clampedVirtual, lensRatio, minZoom, maxZoom)
            applyZoomRatio(cam, clampedNative)
            currentZoom = clampedNative
            virtualCurrentZoom =
                virtualZoomShown(clampedVirtual, lensRatio, clampedNative)
            zoomStateMap(virtualCurrentZoom, virtualMinZoom, virtualMaxZoom)
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to set zoom level", e)
            null
        }
    }

    /** How far the lens in use is zoomed in relative to the main camera. */
    private fun currentLensZoomRatio(): Float = when (currentLensType) {
        "ultraWide" -> ultraWideZoomRatio
        "telephoto" -> telephotoZoomRatio
        else -> 1.0f
    }

    private fun zoomStateMap(
        zoom: Float,
        min: Float,
        max: Float
    ): Map<String, Double> = mapOf(
        "zoomLevel" to zoom.toDouble(),
        "minZoomLevel" to min.toDouble(),
        "maxZoomLevel" to max.toDouble()
    )

    /**
     * Sets the requested video stabilization mode.
     *
     * CameraX configures stabilization at bind time only (it cannot be changed
     * on a running session), so a mode change while the camera is live rebinds
     * the use cases via [switchCamera] on the same lens. Returns true once the
     * mode is recorded; the rebind reflects it in both preview and recording.
     */
    fun setVideoStabilizationMode(mode: String): Boolean {
        if (!isCanonicalStabilizationMode(mode)) {
            DivineCameraLog.w(TAG, "Unknown video stabilization mode: $mode")
            return false
        }
        if (mode == requestedStabilizationMode) return true
        // Concurrent streams do not guarantee stabilization, and the rebind
        // below would swap the dual cameras instead. Slow motion records
        // without it.
        if (isDualCameraEnabled || requestedSlowMotionFrameRate != null) return false
        if (isRecording) {
            DivineCameraLog.w(
                TAG,
                "Ignoring stabilization mode change while recording: $mode"
            )
            return false
        }
        requestedStabilizationMode = mode

        // Not bound yet — the mode is applied on the next bind (initialize).
        if (camera == null || isAutoSwitching) return true

        // Rebind the current lens so CameraX reconfigures the session with the
        // new stabilization setting. The switch path resets zoom to 1.0x like a
        // lens switch, but a stabilization toggle should not move the framing —
        // capture the current (reported) zoom and restore it in onBound (right
        // after the rebind, before the frozen preview releases) so the preview
        // never unfreezes at 1.0x and then jumps back. This also keeps the
        // Dart-side zoom (not re-fetched after this call) consistent with the
        // native zoom.
        val zoomToRestore =
            if (autoLensSwitchEnabled) virtualCurrentZoom else currentZoom
        DivineCameraLog.d(TAG, "Rebinding to apply stabilization mode: $mode")
        switchCamera(
            currentLensType,
            onBound = {
                if (zoomToRestore != 1.0f) {
                    setZoomLevel(zoomToRestore)
                }
            }
        ) { _, _ -> }
        return true
    }

    /**
     * Forwards a diagnostic when the CameraX audio-source state changes during
     * recording. Only transitions are reported (Status fires continuously):
     * [AudioStats.AUDIO_STATE_ACTIVE] is info, anything else is a warning
     * because it means the saved clip loses (or never gets) sound.
     */
    private fun logAudioStateTransition(audioStats: AudioStats) {
        val state = audioStats.audioState
        if (state == lastAudioState) return
        lastAudioState = state
        val stateName = audioStateName(state)
        if (state == AudioStats.AUDIO_STATE_ACTIVE) {
            DivineCameraLog.info(
                "Audio source state: $stateName",
                name = "DivineCamera.Audio"
            )
        } else {
            DivineCameraLog.warning(
                "Audio source state: $stateName — clip may have no sound",
                name = "DivineCamera.Audio"
            )
        }
    }

    private fun audioStateName(state: Int): String = when (state) {
        AudioStats.AUDIO_STATE_ACTIVE -> "ACTIVE"
        AudioStats.AUDIO_STATE_DISABLED -> "DISABLED"
        AudioStats.AUDIO_STATE_SOURCE_SILENCED -> "SOURCE_SILENCED"
        AudioStats.AUDIO_STATE_ENCODER_ERROR -> "ENCODER_ERROR"
        AudioStats.AUDIO_STATE_SOURCE_ERROR -> "SOURCE_ERROR"
        else -> "UNKNOWN($state)"
    }

    /**
     * Binds Preview + VideoCapture + ImageCapture, falling back to
     * Preview + VideoCapture when the device cannot support all three
     * concurrently. When the photo use case is dropped, [imageCapture] is left
     * null (photo capture unavailable) and video recording keeps working.
     */
    private fun bindUseCasesWithPhoto(
        provider: ProcessCameraProvider,
        cameraSelector: CameraSelector,
        aspectRatio: Int,
        allowHighSpeedCamera: Boolean = true,
    ): Camera? {
        // Any full bind (initialize, lens switch, stabilization change) leaves
        // the camera running, which supersedes a pause.
        isPaused = false
        val owner = activity as LifecycleOwner

        var slowMotionRate = slowMotionRateToBind(provider, cameraSelector)
        val highSpeedConfig = slowMotionRate?.let {
            highSpeedConfigOf(provider, cameraSelector, it)
        }
        if (highSpeedConfig != null && !allowHighSpeedCamera) {
            requestedSlowMotionFrameRate = null
            slowMotionRate = null
        } else if (slowMotionRate != null && highSpeedConfig != null) {
            try {
                // Without use cases CameraX keeps the camera closed for
                // Camera2 to open, and still answers for its info and zoom.
                val infoOnly = provider.bindToLifecycle(owner, cameraSelector)
                openHighSpeed(highSpeedConfig, zoom = 1f)
                imageCapture = null
                activeSlowMotionFrameRate = slowMotionRate
                DivineCameraLog.info(
                    "Slow motion bound at $slowMotionRate fps through Camera2 " +
                        "(${highSpeedConfig.size}, camera ${highSpeedConfig.cameraId})",
                    name = "DivineCamera.SlowMotion"
                )
                return infoOnly
            } catch (e: Exception) {
                DivineCameraLog.error(
                    "Slow motion at $slowMotionRate fps failed to open through Camera2: " +
                        "${e.message}",
                    name = "DivineCamera.SlowMotion"
                )
                forgetSlowMotionFrameRate(provider, cameraSelector, slowMotionRate)
                requestedSlowMotionFrameRate = null
                unbindCameras(provider)
            }
        } else if (slowMotionRate != null) {
            try {
                // Its sessions take a preview and a video output only.
                val bound = SlowMotion.bind(
                    provider,
                    owner,
                    cameraSelector,
                    checkNotNull(preview),
                    checkNotNull(videoCapture),
                    slowMotionRate,
                )
                imageCapture = null
                activeSlowMotionFrameRate = slowMotionRate
                DivineCameraLog.info(
                    "Slow motion bound at $slowMotionRate fps",
                    name = "DivineCamera.SlowMotion"
                )
                return bound
            } catch (e: Exception) {
                // Reported supported but refused: binds normally, and the
                // camera no longer offers the rate.
                DivineCameraLog.error(
                    "Slow motion at $slowMotionRate fps failed to bind: ${e.message}",
                    name = "DivineCamera.SlowMotion"
                )
                forgetSlowMotionFrameRate(provider, cameraSelector, slowMotionRate)
                requestedSlowMotionFrameRate = null
                unbindCameras(provider)
            }
        }
        activeSlowMotionFrameRate = null
        // Built for a retimed take this lens does not record: a normal take
        // keeps a 30 fps bit rate.
        if (videoCaptureBitRateFactor != retimedBitRateFactor()) {
            videoCapture = buildVideoCapture(aspectRatio)
        }

        val photo = ImageCapture.Builder()
            .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
            .setTargetAspectRatio(AspectRatio.RATIO_16_9)
            .setTargetRotation(currentTargetRotation())
            .setFlashMode(currentFlashMode)
            .build()
        return try {
            val bound = provider.bindToLifecycle(
                owner, cameraSelector, preview, videoCapture, photo
            )
            imageCapture = photo
            bound
        } catch (e: Exception) {
            DivineCameraLog.e(
                TAG,
                "Cannot bind ImageCapture with Preview+VideoCapture; photo " +
                    "capture disabled on this device: ${e.message}"
            )
            imageCapture = null
            unbindCameras(provider)
            provider.bindToLifecycle(owner, cameraSelector, preview, videoCapture)
        }
    }

    /**
     * The slow-motion rate to bind the camera behind [selector] at: the
     * requested one, when that camera can record it. Measures the camera's
     * rates on its first bind, so [getCameraState] can offer them.
     */
    private fun slowMotionRateToBind(
        provider: ProcessCameraProvider,
        selector: CameraSelector
    ): Int? {
        val rates = slowMotionFrameRatesOf(provider, selector)
        val requested = requestedSlowMotionFrameRate ?: return null
        if (requested !in rates) {
            // A lens that cannot record it drops the request, so a later
            // bind never brings slow motion back unasked: the app asks again
            // for a lens that can.
            DivineCameraLog.info(
                "Slow motion at $requested fps unsupported here, turning it off",
                name = "DivineCamera.SlowMotion"
            )
            requestedSlowMotionFrameRate = null
            return null
        }
        return requested
    }

    @SuppressLint("UnsafeOptInUsageError")
    private fun slowMotionCameraId(
        provider: ProcessCameraProvider,
        selector: CameraSelector
    ): Pair<CameraInfo, String>? = runCatching {
        val info = provider.getCameraInfo(selector)
        info to Camera2CameraInfo.from(info).cameraId
    }.getOrNull()

    private fun slowMotionFrameRatesOf(
        provider: ProcessCameraProvider,
        selector: CameraSelector
    ): List<Int> {
        val (info, id) = slowMotionCameraId(provider, selector) ?: return emptyList()
        if (id in slowMotionFrameRatesByCamera) return offeredSlowMotionFrameRates(info, id)
        val unboundPreview = preview ?: return emptyList()
        val unboundCapture = videoCapture ?: return emptyList()
        val cameraXRates = SlowMotion.supportedFrameRates(info, unboundPreview, unboundCapture)
        val highSpeedConfigs = HighSpeedCamera.configs(context, id, highSpeedMaxSize())
            .filterKeys { it !in cameraXRates }
        highSpeedConfigsByCamera[id] = highSpeedConfigs
        val rates = (cameraXRates + highSpeedConfigs.keys).distinct().sorted()
        DivineCameraLog.info(
            "Slow-motion rates of camera $id: $rates" +
                if (highSpeedConfigs.isEmpty()) "" else " (Camera2: ${highSpeedConfigs.values})",
            name = "DivineCamera.SlowMotion"
        )
        slowMotionFrameRatesByCamera[id] = rates
        return offeredSlowMotionFrameRates(info, id)
    }

    /**
     * The measured rates camera [id] can record at now. The Camera2 path
     * cannot mirror, so a mirrored front camera keeps to what CameraX records.
     */
    private fun offeredSlowMotionFrameRates(info: CameraInfo, id: String): List<Int> {
        val rates = slowMotionFrameRatesByCamera[id].orEmpty()
        val mirrors = mirrorFrontCameraOutput &&
            info.lensFacing == CameraSelector.LENS_FACING_FRONT
        return if (mirrors) rates - highSpeedConfigsByCamera[id].orEmpty().keys else rates
    }

    /**
     * How the camera behind [selector] records [rate] through
     * [HighSpeedCamera], or null when CameraX records it, or nothing does.
     */
    private fun highSpeedConfigOf(
        provider: ProcessCameraProvider,
        selector: CameraSelector,
        rate: Int
    ): HighSpeedCamera.Config? {
        val (_, id) = slowMotionCameraId(provider, selector) ?: return null
        slowMotionFrameRatesOf(provider, selector)
        return highSpeedConfigsByCamera[id]?.get(rate)
    }

    /** The largest high-speed size that keeps to the recording quality. */
    private fun highSpeedMaxSize(): android.util.Size = when (videoQuality) {
        Quality.SD, Quality.LOWEST, Quality.HD -> android.util.Size(1280, 720)
        else -> android.util.Size(1920, 1080)
    }

    /**
     * Shows the preview of [config]'s camera on the current texture through
     * a [HighSpeedCamera]. Throws when the session cannot be started.
     */
    private fun openHighSpeed(config: HighSpeedCamera.Config, zoom: Float) {
        val producer = surfaceProducer ?: throw IllegalStateException("No preview texture")
        videoWidth = config.size.width
        videoHeight = config.size.height
        aspectRatio = videoHeight.toFloat() / videoWidth.toFloat()
        producer.setSize(videoWidth, videoHeight)
        val surface = resolvePreviewSurface()?.takeIf { it.isValid }
            ?: throw IllegalStateException("Preview texture unavailable")
        val session = HighSpeedCamera(context, config, exposureCaptureCallback) { message ->
            onHighSpeedFailed(config, message)
        }
        session.open(surface, zoom, isTorchLit, context.cacheDir)
        highSpeed = session
    }

    /** Closes the [HighSpeedCamera] session, if one runs. */
    private fun closeHighSpeed() {
        val session = highSpeed ?: return
        highSpeed = null
        session.close()
    }

    /** Unbinds every CameraX use case and closes a high-speed session. */
    private fun unbindCameras(provider: ProcessCameraProvider) {
        closeHighSpeed()
        provider.unbindAll()
    }

    /**
     * A running high-speed session failed: saves a take in progress, stops
     * offering the rate on that camera and goes back to normal speed.
     */
    private fun onHighSpeedFailed(config: HighSpeedCamera.Config, message: String) {
        if (highSpeed?.config !== config) return
        if (isRecording) autoStopRecording()
        closeHighSpeed()
        highSpeedConfigsByCamera[config.cameraId] =
            highSpeedConfigsByCamera[config.cameraId].orEmpty() - config.frameRate
        slowMotionFrameRatesByCamera[config.cameraId] =
            slowMotionFrameRatesByCamera[config.cameraId].orEmpty() - config.frameRate
        requestedSlowMotionFrameRate = null
        activeSlowMotionFrameRate = null
        DivineCameraLog.error(
            "Slow motion at ${config.frameRate} fps stopped ($message), back to normal speed",
            name = "DivineCamera.SlowMotion"
        )
        if (!isPaused && !isReleased) {
            switchCamera(currentLensType) { _, error ->
                if (error != null) {
                    DivineCameraLog.e(TAG, "Rebinding after the high-speed failure failed: $error")
                }
            }
        }
    }

    private fun applyZoomRatio(cam: Camera, ratio: Float) {
        val session = highSpeed
        if (session != null) {
            session.setZoomRatio(ratio)
        } else {
            cam.cameraControl.setZoomRatio(ratio)
        }
    }

    private fun applyTorch(cam: Camera, on: Boolean) {
        val session = highSpeed
        if (session != null) {
            session.setTorch(on)
        } else {
            cam.cameraControl.enableTorch(on)
        }
    }

    private fun forgetSlowMotionFrameRate(
        provider: ProcessCameraProvider,
        selector: CameraSelector,
        rate: Int
    ) {
        val (_, id) = slowMotionCameraId(provider, selector) ?: return
        slowMotionFrameRatesByCamera[id] =
            slowMotionFrameRatesByCamera[id].orEmpty() - rate
        highSpeedConfigsByCamera[id] = highSpeedConfigsByCamera[id].orEmpty() - rate
    }

    /** The slow-motion rates of the bound main camera, empty before a bind. */
    private fun currentSlowMotionFrameRates(): List<Int> {
        val cam = camera ?: return emptyList()
        val id = cameraIdOf(cam) ?: return emptyList()
        return offeredSlowMotionFrameRates(cam.cameraInfo, id)
    }

    /**
     * Turns slow motion on at [frameRate], or off when it is null, by
     * rebinding the current lens like a stabilization change. Completes once
     * the camera delivers frames again.
     */
    fun setSlowMotionFrameRate(
        frameRate: Int?,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        if (frameRate == requestedSlowMotionFrameRate &&
            frameRate == activeSlowMotionFrameRate
        ) {
            callback(getCameraState(), null)
            return
        }
        if (isRecording || recording != null) {
            callback(null, "Cannot change slow motion while recording")
            return
        }
        if (frameRate != null && isDualCameraEnabled) {
            callback(null, "Cannot record slow motion with dual camera")
            return
        }
        if (frameRate != null && frameRate !in currentSlowMotionFrameRates()) {
            callback(null, "This camera cannot record slow motion at $frameRate fps")
            return
        }
        requestedSlowMotionFrameRate = frameRate
        DivineCameraLog.info(
            "Slow motion ${frameRate?.let { "at $it fps" } ?: "off"}",
            name = "DivineCamera.SlowMotion"
        )

        // Not bound yet: the next bind applies it.
        if (camera == null || isAutoSwitching) {
            callback(getCameraState(), null)
            return
        }

        rebindKeepingZoom(callback = callback)
    }

    /**
     * Captures a single still photo and writes it to disk as JPEG.
     * @param outputDirectory If provided, saves the photo there; otherwise uses
     *   the cache or files directory per [useCache].
     * @param useCache If true, saves to the cache directory (temporary),
     *   otherwise the files directory (permanent).
     * @param callback Result map (`filePath`, `width`, `height`) on success, or
     *   null plus an error message on failure. Invoked on the main thread.
     */
    fun capturePhoto(
        outputDirectory: String?,
        useCache: Boolean,
        callback: (Map<String, Any?>?, String?) -> Unit
    ) {
        val capture = imageCapture
        if (capture == null) {
            callback(null, "Photo capture not available")
            return
        }
        if (isRecording) {
            callback(null, "Cannot capture photo while recording")
            return
        }

        capture.targetRotation = currentTargetRotation()
        capture.flashMode = stillFlashMode()

        val outputDir = when {
            outputDirectory != null -> File(outputDirectory)
            useCache -> context.cacheDir
            else -> context.filesDir
        }
        if (!outputDir.exists()) outputDir.mkdirs()
        val photoFile = File(outputDir, "IMG_${System.currentTimeMillis()}.jpg")
        // Mirror a front still the way VideoCapture mirrors front clips, so a
        // stop-motion frame matches the preview like a recording does. CameraX
        // applies this as an EXIF flip rather than rewriting the pixels.
        val metadata = ImageCapture.Metadata().apply {
            isReversedHorizontal = mirrorFrontCameraOutput &&
                currentLens == CameraSelector.LENS_FACING_FRONT
        }
        val options = ImageCapture.OutputFileOptions.Builder(photoFile)
            .setMetadata(metadata)
            .build()

        capture.takePicture(
            options,
            cameraExecutor,
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(output: ImageCapture.OutputFileResults) {
                    val bounds = BitmapFactory.Options().apply {
                        inJustDecodeBounds = true
                    }
                    BitmapFactory.decodeFile(photoFile.absolutePath, bounds)
                    val map = mapOf(
                        "filePath" to photoFile.absolutePath,
                        "width" to bounds.outWidth.takeIf { it > 0 },
                        "height" to bounds.outHeight.takeIf { it > 0 }
                    )
                    mainHandler.post { callback(map, null) }
                }

                override fun onError(exception: ImageCaptureException) {
                    mainHandler.post {
                        callback(null, exception.message ?: "Photo capture failed")
                    }
                }
            }
        )
    }

    @Suppress("DEPRECATION")
    private fun currentTargetRotation(): Int {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display?.rotation ?: Surface.ROTATION_0
        } else {
            activity.windowManager.defaultDisplay.rotation
        }
    }

    private fun applyPhotoFlashMode() {
        imageCapture?.flashMode = currentFlashMode
    }

    /**
     * The flash mode for a still. A fixed white balance (a preset or the
     * lock) holds auto flash off: before an auto-flash still CameraX waits up
     * to five seconds for auto white balance to converge, which a fixed one
     * never reports, and the fixed balance could not follow the flash's light
     * anyway. A held exposure already keeps auto flash from firing; manual
     * exposure turns auto flash off outright, as it does for video.
     */
    @SuppressLint("UnsafeOptInUsageError")
    private fun stillFlashMode(): Int {
        val appliedMode = camera?.let {
            appliedWhiteBalanceMode(Camera2CameraInfo.from(it.cameraInfo))
        } ?: WHITE_BALANCE_AUTO
        val fixedWhiteBalance = appliedMode != WHITE_BALANCE_AUTO || pictureWhiteBalanceLocked
        // Manual exposure turns auto flash off, for stills as for video.
        val manualExposure = appliedManualExposure(camera) != null
        return if (currentFlashMode == ImageCapture.FLASH_MODE_AUTO &&
            (fixedWhiteBalance || manualExposure)
        ) {
            ImageCapture.FLASH_MODE_OFF
        } else {
            currentFlashMode
        }
    }

    /**
     * Starts video recording.
     * @param maxDurationMs Optional maximum duration in milliseconds. Recording stops automatically when reached.
     * @param useCache If true, saves video to cache directory (temporary). If false, saves to external files directory (permanent).
     * @param outputDirectory If provided, saves video to this directory (overrides useCache when false). Should be Flutter's getApplicationDocumentsDirectory() path.
     */
    @SuppressLint("MissingPermission")
    fun startRecording(maxDurationMs: Int?, useCache: Boolean = true, outputDirectory: String? = null, callback: (String?) -> Unit) {
        val videoCap = videoCapture ?: run {
            callback("Video capture not initialized")
            return
        }

        if (isRecording) {
            callback("Already recording")
            return
        }

        // Reset retry counter for a fresh recording attempt initiated by the user
        encoderRetryCount = 0
        pendingRecordingParams = RecordingParams(maxDurationMs, useCache, outputDirectory, callback)

        // Check audio permission
        if (ActivityCompat.checkSelfPermission(
                context,
                Manifest.permission.RECORD_AUDIO
            ) != PackageManager.PERMISSION_GRANTED
        ) {
            DivineCameraLog.warning(
                "RECORD_AUDIO permission not granted — recording blocked",
                name = "DivineCamera.Recording"
            )
            callback("Audio permission not granted")
            return
        }

        // Normally [resumePreview] has already swapped it; this covers a
        // source lost without a background round trip (the camera was taken
        // by another app).
        if (recorderNeedsReplacement && highSpeed == null) {
            val provider = cameraProvider
            if (provider != null) {
                try {
                    replaceRecorder(provider)
                } catch (e: Exception) {
                    DivineCameraLog.e(TAG, "Failed to replace the recorder before recording", e)
                    callback("Failed to start recording: ${e.message}")
                    return
                }
            }
        }

        startRecordingInternal(maxDurationMs, useCache, outputDirectory, callback)
    }

    /**
     * Internal recording start — also used for encoder-fallback retries.
     */
    @SuppressLint("MissingPermission")
    private fun startRecordingInternal(
        maxDurationMs: Int?,
        useCache: Boolean,
        outputDirectory: String?,
        callback: (String?) -> Unit
    ) {
        val videoCap = videoCapture ?: run {
            callback("Video capture not initialized")
            return
        }

        highSpeed?.let { session ->
            startHighSpeedRecording(session, maxDurationMs, useCache, outputDirectory, callback)
            return
        }

        // Check brightness and enable auto-flash if needed (instant, uses Camera2 exposure values)
        checkAndEnableAutoFlash()

        // A slow-motion take records no sound, and its length and time limit
        // count in slowed time: the wall clock runs `slowdown` times faster.
        val slowMotionRate = activeSlowMotionFrameRate
        val slowdown = slowMotionRate?.let { SlowMotion.slowdown(it) } ?: 1
        val wallMaxDurationMs = maxDurationMs?.let { it / slowdown }

        try {
            // Create output file - use cache, provided directory, or default to filesDir
            val outputDir = when {
                outputDirectory != null -> File(outputDirectory)
                useCache -> context.cacheDir
                else -> context.filesDir
            }
            val timestamp = SimpleDateFormat("yyyyMMdd_HHmmss", Locale.US).format(Date())
            val outputFile = File(outputDir, "VID_$timestamp.mp4")
            currentRecordingFile = outputFile

            DivineCameraLog.d(
                TAG, "Starting recording to: ${outputFile.absolutePath}" +
                        " (useCache: $useCache)" +
                        if (maxDurationMs != null) " (max duration: ${maxDurationMs}ms)" else ""
            )

            val outputOptions = FileOutputOptions.Builder(outputFile).build()

            // Store callback so it can be called from Finalize if recording is stopped early
            startRecordingCallback = callback

            // Dual capture: the second camera starts first and stops after
            // the main take is written, so its silent file covers the whole
            // take; the measured lead-in lines the two up again.
            mainRecordingStartNs = Long.MAX_VALUE
            if (isDualCameraEnabled) {
                startSecondaryRecording(outputDir, "VID_$timestamp")
            }

            val recorder = videoCap.output
            val pendingRecording = recorder.prepareRecording(context, outputOptions)
            recording = (if (slowMotionRate == null) pendingRecording.withAudioEnabled() else pendingRecording)
                .start(ContextCompat.getMainExecutor(context)) { event ->
                    when (event) {
                        is VideoRecordEvent.Start -> {
                            isRecording = true
                            lastAudioState = Int.MIN_VALUE
                            DivineCameraLog.d(
                                TAG,
                                "VideoRecordEvent.Start received - waiting for first frame..."
                            )
                        }

                        is VideoRecordEvent.Status -> {
                            // Forward audio-source state transitions: a mid-
                            // recording switch to SILENCED / SOURCE_ERROR is the
                            // direct cause of clips saved without sound (#4779).
                            if (slowMotionRate == null) {
                                logAudioStateTransition(event.recordingStats.audioStats)
                            }

                            // Status events are sent continuously during recording
                            // When recordedDurationNanos > 0, the encoder is truly recording frames
                            val durationNanos = event.recordingStats.recordedDurationNanos
                            if (durationNanos > 0) {
                                mainRecordingStartNs = minOf(
                                    mainRecordingStartNs,
                                    SystemClock.elapsedRealtimeNanos() - durationNanos
                                )
                            }
                            if (startRecordingCallback != null && durationNanos > 0) {
                                recordingTrulyStarted = true
                                recordingStartTime = System.currentTimeMillis()
                                // Encoder succeeded — clear retry state
                                encoderRetryCount = 0
                                pendingRecordingParams = null
                                DivineCameraLog.d(
                                    TAG,
                                    "Recording truly started - first frame recorded (duration: ${durationNanos / 1_000_000}ms)"
                                )

                                // Schedule auto-stop if maxDuration is set
                                if (wallMaxDurationMs != null && wallMaxDurationMs > 0) {
                                    stopArbiter.scheduleMaxDuration(wallMaxDurationMs.toLong()) {
                                        DivineCameraLog.d(
                                            TAG,
                                            "Max duration reached (${maxDurationMs}ms) - auto-stopping recording"
                                        )
                                        autoStopRecording()
                                    }
                                }

                                // Notify Flutter that recording truly started
                                startRecordingCallback?.invoke(null)
                                startRecordingCallback = null
                            }
                        }

                        is VideoRecordEvent.Finalize -> {
                            val wasTrulyStarted = recordingTrulyStarted
                            val stopRequested = stopArbiter.isStopPending ||
                                isReleased
                            isRecording = false
                            recordingTrulyStarted = false
                            stopArbiter.cancelMaxDuration()

                            if (event.hasError()) {
                                DivineCameraLog.error(
                                    "Recording finalized with error code ${event.error}",
                                    name = "DivineCamera.Recording"
                                )
                            } else {
                                val hadAudio =
                                    event.recordingStats.audioStats.audioState ==
                                        AudioStats.AUDIO_STATE_ACTIVE
                                DivineCameraLog.info(
                                    "Recording finalized (audioActive=$hadAudio)",
                                    name = "DivineCamera.Recording"
                                )
                            }

                            if (isRecorderUnusableAfterFinalize(
                                    finalizeError = event.error,
                                    isCurrentRecorder = videoCapture?.output === recorder
                                )
                            ) {
                                DivineCameraLog.warning(
                                    "Recorder lost its video source — a fresh one will " +
                                        "be bound before the next recording",
                                    name = "DivineCamera.Recording"
                                )
                                recorderNeedsReplacement = true
                            }

                            // If startRecordingCallback is still set, recording was stopped before first keyframe.
                            // This typically means the hardware encoder rejected the resolution.
                            // Try to reinitialize with a lower quality before giving up.
                            if (startRecordingCallback != null &&
                                shouldRetryStartAtLowerQuality(event.error)
                            ) {
                                val lower = lowerQuality(videoQuality)
                                if (lower != null && encoderRetryCount < MAX_ENCODER_RETRIES) {
                                    encoderRetryCount++
                                    DivineCameraLog.warning(
                                        "Encoder failed at $videoQuality, retrying with $lower " +
                                            "(attempt $encoderRetryCount/$MAX_ENCODER_RETRIES)",
                                        name = "DivineCamera.Recording"
                                    )
                                    videoQuality = lower

                                    // Clean up failed recording file
                                    currentRecordingFile?.let { f ->
                                        if (f.exists()) f.delete()
                                    }
                                    currentRecordingFile = null
                                    recording = null

                                    // A stop that is still waiting asked to end the
                                    // recording that just failed, which left no file.
                                    // Left pending, it would refuse every stop of the
                                    // retried recording, the time limit's included.
                                    stopArbiter.finish(null, "Recording stopped before first keyframe")

                                    // Consume the startRecordingCallback so it is not called yet
                                    val savedCallback = startRecordingCallback!!
                                    startRecordingCallback = null

                                    // The second camera's file of the failed take
                                    // goes with it.
                                    if (secondaryTake != null) {
                                        awaitSecondaryTake { secondary ->
                                            (secondary?.get("filePath") as? String)
                                                ?.let { File(it).delete() }
                                        }
                                    }

                                    // Re-initialize camera with lower quality, then retry recording
                                    val params = pendingRecordingParams
                                    restartCameraForRetry { _, error ->
                                        if (error != null) {
                                            DivineCameraLog.e(TAG, "Failed to reinitialize camera at $lower: $error")
                                            savedCallback("Recording failed: encoder not supported")
                                        } else {
                                            DivineCameraLog.d(TAG, "Camera reinitialized at $lower, retrying recording")
                                            startRecordingInternal(
                                                params?.maxDurationMs,
                                                params?.useCache ?: true,
                                                params?.outputDirectory,
                                                savedCallback
                                            )
                                        }
                                    }
                                    return@start
                                }

                                // No more fallback options — report failure
                                startRecordingCallback?.let { startCallback ->
                                    DivineCameraLog.w(TAG, "Recording stopped before first keyframe - no more quality fallbacks")
                                    startCallback("Recording stopped before first keyframe")
                                    startRecordingCallback = null
                                }
                            } else {
                                // Normal finalize — successful, user-stopped, or
                                // the video source went away before the first frame
                                startRecordingCallback?.let { startCallback ->
                                    DivineCameraLog.w(TAG, "Recording stopped before first keyframe - notifying Flutter")
                                    startCallback("Recording stopped before first keyframe")
                                    startRecordingCallback = null
                                }
                            }

                            // Build the result map once
                            val file = currentRecordingFile
                            val wallDurationMs = System.currentTimeMillis() - recordingStartTime
                            fun deliverTake(slowedBy: Int) {
                                val mainResult = if (file != null && file.exists() && file.length() > 0) {
                                    val duration = wallDurationMs * slowedBy
                                    mapOf(
                                        "filePath" to file.absolutePath,
                                        "durationMs" to duration.toInt(),
                                        "width" to videoWidth,
                                        "height" to videoHeight,
                                        "lens" to currentLensType
                                    )
                                } else null

                                // A dual-camera take reports once the second
                                // camera's file is written too.
                                awaitSecondaryTake { secondary ->
                                val result = when {
                                    mainResult == null -> {
                                        (secondary?.get("filePath") as? String)
                                            ?.let { File(it).delete() }
                                        null
                                    }
                                    secondary == null -> mainResult
                                    else -> mainResult + ("secondary" to secondary)
                                }

                                // Only the stop that ended the recording gets the file:
                                // the manual one or the time limit's, never both.
                                stopArbiter.finish(
                                    result,
                                    if (result == null) "Recording file not found or empty" else null
                                )

                                // Nobody asked for this stop (the app went to the
                                // background, or the camera was taken away), so
                                // tell Flutter the recording is over and hand it
                                // what was captured, like the iOS interruption
                                // salvage does.
                                if (isUnsolicitedFinalize(
                                        trulyStarted = wasTrulyStarted,
                                        stopRequested = stopRequested
                                    )
                                ) {
                                    val take = result?.takeIf { isFinalizedOutputPlayable(event.error) }
                                    if (take != null) {
                                        DivineCameraLog.info(
                                            "Recording ended without a stop request " +
                                                "(error ${event.error}) — saving what was " +
                                                "captured: $take",
                                            name = "DivineCamera.Recording"
                                        )
                                    } else {
                                        DivineCameraLog.error(
                                            "Recording ended without a stop request " +
                                                "(error ${event.error}) with nothing to save" +
                                                if (result != null) " (output not playable)" else "",
                                            name = "DivineCamera.Recording"
                                        )
                                    }
                                    // Sent even when nothing was saved: an empty
                                    // map has no filePath, which tells Dart the
                                    // recording is over (#9261).
                                    onAutoStopListener?.invoke(take ?: emptyMap())
                                }
                                }
                            }

                            // A 60 fps take is still at full speed: slow it
                            // off the main thread before handing it over. One
                            // that cannot be slowed stays a 60 fps clip.
                            if (slowMotionRate != null &&
                                SlowMotion.needsRetime(slowMotionRate) &&
                                file != null && file.exists() && file.length() > 0
                            ) {
                                Thread({
                                    val retimed = SlowMotion.retime(file, slowdown)
                                    mainHandler.post { deliverTake(if (retimed) slowdown else 1) }
                                }, "DivineCameraSlowMotion").start()
                            } else {
                                deliverTake(slowdown)
                            }

                            currentRecordingFile = null
                            recording = null
                        }
                    }
                }
            // Callback is now called in Status event when recording truly starts

        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to start recording", e)
            startRecordingCallback = null
            // A second camera file already running belongs to no take.
            awaitSecondaryTake { secondary ->
                (secondary?.get("filePath") as? String)?.let { File(it).delete() }
            }
            callback("Failed to start recording: ${e.message}")
        }
    }

    /**
     * Records a take through the high-speed [session]: at its capture rate,
     * without sound, slowed to 30 fps once written. Like a CameraX take it
     * reports its start once the first frame is captured, and its time
     * limit counts in slowed time.
     */
    private fun startHighSpeedRecording(
        session: HighSpeedCamera,
        maxDurationMs: Int?,
        useCache: Boolean,
        outputDirectory: String?,
        callback: (String?) -> Unit
    ) {
        checkAndEnableAutoFlash()
        val rate = session.config.frameRate
        val slowdown = SlowMotion.slowdown(rate)
        val wallMaxDurationMs = maxDurationMs?.let { it / slowdown }
        val outputDir = when {
            outputDirectory != null -> File(outputDirectory)
            useCache -> context.cacheDir
            else -> context.filesDir
        }
        // Milliseconds, not seconds: two short high-speed takes can start in
        // the same second, and MediaRecorder would overwrite the first.
        val outputFile = File(outputDir, "VID_${System.currentTimeMillis()}.mp4")
        currentRecordingFile = outputFile
        startRecordingCallback = callback
        isRecording = true
        recordingTrulyStarted = false
        val bitRate = HighSpeedCamera.clampedBitRate(
            session.config.size,
            rate,
            videoEncodingBitRate(videoQuality) * slowdown,
        )
        DivineCameraLog.info(
            "High-speed take at $rate fps, ${bitRate / 1_000_000} Mbit/s: ${outputFile.name}",
            name = "DivineCamera.SlowMotion"
        )
        session.startRecording(
            outputFile,
            bitRate,
            session.orientationHint(displayDegrees(currentTargetRotation())),
            onStarted = started@{
                if (!isRecording || currentRecordingFile !== outputFile) return@started
                recordingTrulyStarted = true
                recordingStartTime = System.currentTimeMillis()
                encoderRetryCount = 0
                pendingRecordingParams = null
                if (wallMaxDurationMs != null && wallMaxDurationMs > 0) {
                    stopArbiter.scheduleMaxDuration(wallMaxDurationMs.toLong()) {
                        autoStopRecording()
                    }
                }
                startRecordingCallback?.invoke(null)
                startRecordingCallback = null
            },
            onFailed = { message ->
                isRecording = false
                if (currentRecordingFile === outputFile) currentRecordingFile = null
                disableAutoFlashTorch()
                startRecordingCallback?.invoke("Failed to start recording: $message")
                startRecordingCallback = null
            },
        )
    }

    /**
     * Ends the high-speed take, slows its file to 30 fps off the main thread
     * and hands it to the stop that owns it.
     */
    private fun finishHighSpeedTake(session: HighSpeedCamera) {
        val file = currentRecordingFile
        val slowdown = SlowMotion.slowdown(session.config.frameRate)
        val wasTrulyStarted = recordingTrulyStarted
        val wallDurationMs =
            if (wasTrulyStarted) System.currentTimeMillis() - recordingStartTime else 0L
        session.stopRecording { written ->
            isRecording = false
            recordingTrulyStarted = false
            stopArbiter.cancelMaxDuration()
            if (currentRecordingFile === file) currentRecordingFile = null
            startRecordingCallback?.let { startCallback ->
                startCallback("Recording stopped before first keyframe")
                startRecordingCallback = null
            }
            val take = file?.takeIf {
                written && wasTrulyStarted && it.exists() && it.length() > 0
            }
            if (take == null) {
                file?.delete()
                stopArbiter.finish(null, "Recording file not found or empty")
                return@stopRecording
            }
            val width = videoWidth
            val height = videoHeight
            val lens = currentLensType
            Thread({
                val retimed = SlowMotion.retime(take, slowdown)
                val durationMs = wallDurationMs * if (retimed) slowdown else 1
                mainHandler.post {
                    DivineCameraLog.info(
                        "High-speed take written: ${durationMs}ms slowed " +
                            "(${wallDurationMs}ms recorded, retimed=$retimed)",
                        name = "DivineCamera.SlowMotion"
                    )
                    stopArbiter.finish(
                        mapOf(
                            "filePath" to take.absolutePath,
                            "durationMs" to durationMs.toInt(),
                            "width" to width,
                            "height" to height,
                            "lens" to lens
                        ),
                        null
                    )
                }
            }, "DivineCameraSlowMotion").start()
        }
    }

    /** The clockwise rotation of a display at [rotation], in degrees. */
    private fun displayDegrees(rotation: Int): Int = when (rotation) {
        Surface.ROTATION_90 -> 90
        Surface.ROTATION_180 -> 180
        Surface.ROTATION_270 -> 270
        else -> 0
    }

    /**
     * Auto-stops recording when max duration is reached.
     * This is called internally and notifies Flutter via method channel.
     */
    private fun autoStopRecording() {
        val currentRecording = recording
        val session = highSpeed

        if ((currentRecording == null && session == null) || !isRecording) {
            return
        }

        // Invoked by the Finalize event.
        val claimed = stopArbiter.beginStop(automatic = true) { result, error ->
            if (result != null) {
                DivineCameraLog.d(TAG, "Auto-stop completed, notifying listener: $result")
            } else {
                DivineCameraLog.error(
                    "Auto-stop finished with nothing to save: $error",
                    name = "DivineCamera.Recording"
                )
            }
            // Sent even when nothing was saved: an empty map has no filePath,
            // which tells Dart the recording is over (#9261).
            onAutoStopListener?.invoke(result ?: emptyMap())
        }
        if (!claimed) {
            DivineCameraLog.d(TAG, "Max duration reached while another stop is finishing - leaving the take to it")
            return
        }

        DivineCameraLog.d(TAG, "Auto-stopping recording...")

        // Disable auto-flash torch if it was enabled
        disableAutoFlashTorch()

        if (session != null) {
            finishHighSpeedTake(session)
        } else {
            checkNotNull(currentRecording).stop()
        }
    }

    /**
     * Stops video recording and returns the result.
     * Waits for the Finalize event to ensure the file is fully written.
     *
     * If max duration already fired, this request receives its final result
     * instead of the separate auto-stop callback.
     */
    fun stopRecording(callback: (Map<String, Any?>?, String?) -> Unit) {
        if (stopArbiter.handoffAutomaticStop(callback)) return

        val currentRecording = recording
        val session = highSpeed

        if ((currentRecording == null && session == null) || !isRecording) {
            callback(null, "Not recording")
            return
        }

        // If recording hasn't truly started yet (no keyframe), we need to handle this
        if (!recordingTrulyStarted) {
            DivineCameraLog.w(TAG, "Stopping recording before first keyframe - will return empty result")
            // The startRecordingCallback will be notified via Finalize event
            // We still need to call the stop callback, but it will get null result
        }

        // Invoked by the Finalize event. Claiming the stop cancels the
        // max-duration timer, which could otherwise fire while CameraX
        // finalizes and stop the same take a second time.
        val claimed = stopArbiter.beginStop { result, error ->
            if (result != null) {
                DivineCameraLog.d(TAG, "Manual stop recording result: $result")
            } else {
                DivineCameraLog.w(TAG, "Manual stop: $error")
            }
            callback(result, error)
        }
        if (!claimed) {
            DivineCameraLog.d(TAG, "Stop requested while another stop is finishing - leaving the take to it")
            callback(null, "Not recording")
            return
        }

        try {
            DivineCameraLog.d(TAG, "Stopping recording...")

            // Disable auto-flash torch if it was enabled
            disableAutoFlashTorch()

            if (session != null) {
                finishHighSpeedTake(session)
            } else {
                checkNotNull(currentRecording).stop()
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to stop recording", e)
            stopArbiter.abandonStop()
            callback(null, "Failed to stop recording: ${e.message}")
        }
    }

    /**
     * Pauses the camera preview.
     *
     * With [releaseCamera] the use cases are unbound, which closes the camera
     * and stops the capture stream, so a recorder screen that stays in the
     * foreground without a preview (the Upload tab) stops burning the sensor,
     * the ISP and the battery, and the OS camera indicator goes out. A
     * transient interruption (`releaseCamera = false`, e.g. the notification
     * shade) keeps the camera running: rebinding costs a visible restart on
     * every pull.
     *
     * A recording in progress is never interrupted — the pause is skipped.
     */
    fun pausePreview(releaseCamera: Boolean = true) {
        DivineCameraLog.d(TAG, "Pausing preview (releaseCamera=$releaseCamera)")
        forceDisableScreenFlash()
        if (!releaseCamera || isPaused) return
        if (isRecording || recording != null) {
            DivineCameraLog.d(TAG, "Recording in progress — keeping the camera bound")
            return
        }
        val provider = cameraProvider ?: return
        if (camera == null) return
        try {
            unbindCameras(provider)
            isPaused = true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to unbind camera for pause", e)
        }
        // A link held in the background would keep the headset in call mode.
        updateBluetoothScoLink()
    }

    /**
     * Resumes the camera preview, rebinding the use cases a releasing
     * [pausePreview] unbound. The preview keeps its Flutter texture, so the
     * Dart side needs no rebuild; zoom and torch are restored because
     * reopening the camera resets both. A Recorder that lost its video
     * source while the app was away is replaced here, so the next recording
     * starts on a working one.
     */
    fun resumePreview(callback: (Map<String, Any?>?, String?) -> Unit) {
        DivineCameraLog.d(TAG, "Resuming preview")

        // Re-enable screen flash if front camera torch mode was active
        if (currentLens == CameraSelector.LENS_FACING_FRONT && isTorchEnabled) {
            enableScreenFlash()
        }

        val provider = cameraProvider
        if (provider == null || camera == null) {
            isPaused = false
            callback(null, "Camera not initialized")
            return
        }

        try {
            if (recorderNeedsReplacement && recording == null) {
                replaceRecorder(provider)
            }
            if (isPaused) {
                rebindAfterPause(provider)
            }
            updateBluetoothScoLink()
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Failed to rebind camera on resume", e)
            callback(null, "Failed to resume preview: ${e.message}")
            return
        }
        callback(getCameraState(), null)
    }

    /**
     * Swaps in a fresh Recorder for one that lost its video source (see
     * [isRecorderUnusableAfterFinalize]). While paused only the use case is
     * swapped and the resume binds it; otherwise the camera is rebound,
     * which restarts it. A failed rebind leaves the camera paused, so the
     * next resume retries it.
     */
    private fun replaceRecorder(
        provider: ProcessCameraProvider,
        reason: String = "it lost its video source"
    ) {
        DivineCameraLog.info(
            "Replacing the recorder: $reason",
            name = "DivineCamera.Recording"
        )
        val wasBound = !isPaused
        if (wasBound) {
            unbindCameras(provider)
            isPaused = true
        }
        videoCapture = buildVideoCapture(AspectRatio.RATIO_16_9)
        if (isDualCameraEnabled) {
            secondaryVideoCapture =
                buildSecondaryVideoCapture(secondaryCamera?.cameraInfo?.lensFacing)
        }
        if (wasBound) {
            rebindAfterPause(provider)
        }
    }

    /**
     * Binds the existing use cases again after a releasing [pausePreview].
     * Clears [isPaused] only once the bind succeeded, so a failed resume can
     * be retried.
     */
    private fun rebindAfterPause(provider: ProcessCameraProvider) {
        if (isDualCameraEnabled) {
            rebindDualAfterPause(provider)
            return
        }
        val owner = activity as LifecycleOwner
        val selector = buildCameraSelectorForLens(currentLensType, provider)
        val photo = imageCapture
        val slowMotionRate = activeSlowMotionFrameRate
        val highSpeedConfig = slowMotionRate?.let { highSpeedConfigOf(provider, selector, it) }
        if (highSpeedConfig != null) {
            camera = provider.bindToLifecycle(owner, selector)
            openHighSpeed(highSpeedConfig, currentZoom)
            isPaused = false
            DivineCameraLog.d(TAG, "High-speed camera reopened after pause")
            return
        }
        val bound = when {
            slowMotionRate != null -> SlowMotion.bind(
                provider,
                owner,
                selector,
                checkNotNull(preview),
                checkNotNull(videoCapture),
                slowMotionRate,
            )
            photo != null ->
                provider.bindToLifecycle(owner, selector, preview, videoCapture, photo)
            else -> provider.bindToLifecycle(owner, selector, preview, videoCapture)
        }
        camera = bound
        isPaused = false

        if (currentZoom != 1.0f) {
            bound.cameraControl.setZoomRatio(currentZoom)
        }
        if (isTorchEnabled && currentLens != CameraSelector.LENS_FACING_FRONT) {
            bound.cameraControl.enableTorch(true)
        }
        DivineCameraLog.d(TAG, "Camera rebound after pause")
    }

    // SENSOR_ORIENTATION is immutable per camera id, so cache it and avoid a
    // fresh getCameraCharacteristics() lookup on every getCameraState() call.
    private val sensorOrientationByCameraId = mutableMapOf<String, Int>()

    /**
     * Reads the clockwise sensor orientation (degrees) of the current lens.
     * The recorder is portrait-locked, so this doubles as the rotation the UI
     * must apply to the preview when the surface producer does not rotate it.
     * Returns 0 if the characteristic is unavailable.
     */
    private fun currentSensorOrientation(): Int {
        return try {
            val cameraId = getCameraIdForLens(currentLensType) ?: return 0
            sensorOrientationByCameraId.getOrPut(cameraId) {
                val cameraManager =
                    context.getSystemService(Context.CAMERA_SERVICE) as CameraManager
                cameraManager
                    .getCameraCharacteristics(cameraId)
                    .get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0
            }
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Failed to read sensor orientation: ${e.message}")
            0
        }
    }

    /**
     * Gets the current camera state as a map.
     */
    fun getCameraState(): MutableMap<String, Any?> {
        val textureId = surfaceProducer?.id() ?: -1L
        // When the surface producer applies its transform matrix itself (the
        // API<29 SurfaceTexture path), that matrix already carries both the
        // preview rotation and the front-camera mirror, so Flutter must apply
        // neither. Otherwise (API 29+ ImageReader path) frames arrive raw and
        // the UI reconstructs both (issue #5865).
        val handlesTransform = surfaceProducer?.handlesCropAndRotation() == true
        val previewRotation = when {
            handlesTransform -> 0
            // The concurrent pair can be other camera ids than the lens map's.
            isDualCameraEnabled -> sensorOrientationOf(camera?.cameraInfo)
            else -> currentSensorOrientation()
        }
        // Dual capture binds both cameras without stabilization and refuses a
        // change, so it reports that rather than the mode it keeps for later.
        val (onSupported, previewSupported) =
            if (isDualCameraEnabled || requestedSlowMotionFrameRate != null) {
                false to false
            } else {
                stabilizationSupport()
            }
        val stabilizationModes =
            buildStabilizationModeList(onSupported, previewSupported)
        return mutableMapOf(
            "isInitialized" to (camera != null),
            "isRecording" to isRecording,
            "flashMode" to getFlashModeString(),
            "lens" to currentLensType,
            "zoomLevel" to (if (autoLensSwitchEnabled) virtualCurrentZoom else currentZoom).toDouble(),
            "minZoomLevel" to (if (autoLensSwitchEnabled) virtualMinZoom
                else if (!autoLensSwitchRequested && minZoom < 1.0f) 1.0f
                else minZoom).toDouble(),
            "maxZoomLevel" to (if (autoLensSwitchEnabled) virtualMaxZoom else maxZoom).toDouble(),
            "aspectRatio" to aspectRatio.toDouble(),
            "hasFlash" to hasFlash,
            "hasFrontCamera" to hasFrontCamera,
            "hasBackCamera" to hasBackCamera,
            "isFocusPointSupported" to (isFocusPointSupported && highSpeed == null),
            "isExposurePointSupported" to (isExposurePointSupported && highSpeed == null),
            "textureId" to textureId,
            "previewRotationDegrees" to previewRotation,
            "previewHandlesTransform" to handlesTransform,
            "availableLenses" to getAvailableLenses(),
            "currentLensMetadata" to getCurrentLensMetadata(),
            "videoStabilizationMode" to reportedStabilizationMode(
                requestedStabilizationMode,
                onSupported,
                previewSupported,
            ),
            "availableVideoStabilizationModes" to stabilizationModes,
            "isVideoStabilizationSupported" to (stabilizationModes.size > 1),
            "isDualCameraSupported" to isDualCameraSupported(),
            "secondaryCamera" to secondaryCameraState(),
            "slowMotionFrameRates" to currentSlowMotionFrameRates(),
            "slowMotionFrameRate" to activeSlowMotionFrameRate
        ).apply { putAll(pictureSettingsState()) }
    }

    /**
     * Gets the current flash mode as a string.
     */
    private fun getFlashModeString(): String {
        if (isTorchEnabled) return "torch"
        return when (currentFlashMode) {
            ImageCapture.FLASH_MODE_OFF -> "off"
            ImageCapture.FLASH_MODE_AUTO -> "auto"
            ImageCapture.FLASH_MODE_ON -> "on"
            else -> "off"
        }
    }

    /**
     * Releases all camera resources.
     */
    fun release() {
        DivineCameraLog.d(TAG, "Releasing camera resources")
        
        // Always restore screen brightness
        forceDisableScreenFlash()
        
        isReleased = true
        try {
            recording?.stop()
            recording = null
            isRecording = false

            releaseSecondaryCamera()
            isDualCameraEnabled = false
            lowLightBoostObservedInfo?.lowLightBoostState?.removeObserver(lowLightBoostObserver)
            lowLightBoostObservedInfo = null
            preferredAudioInput = null
            updateBluetoothScoLink()
            closeHighSpeed()
            cameraProvider?.unbindAll()
            cameraProvider = null
            camera = null
            preview = null
            videoCapture = null

            // The SurfaceProducer owns the Surface; release() tears it down.
            surfaceProducer?.release()
            surfaceProducer = null
            retiringSurfaceProducer?.release()
            retiringSurfaceProducer = null

            // Delay shutdown so CameraX can drain in-flight encoder/muxer
            // tasks. cameraExecutor is rejection-tolerant, so any callback
            // that still arrives after shutdown is dropped, not crashed.
            if (!cameraExecutor.isShutdown) {
                mainHandler.postDelayed({
                    try {
                        if (!cameraExecutor.isShutdown) {
                            cameraExecutor.shutdown()
                        }
                    } catch (e: Exception) {
                        DivineCameraLog.w(TAG, "Error shutting down executor: ${e.message}")
                    }
                }, 500)
            }
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Error releasing camera", e)
        }
    }
}
