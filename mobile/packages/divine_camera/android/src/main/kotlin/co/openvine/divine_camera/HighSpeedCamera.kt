package co.openvine.divine_camera

import android.annotation.SuppressLint
import android.content.Context
import android.graphics.Rect
import android.hardware.camera2.CameraAccessException
import android.hardware.camera2.CameraCaptureSession
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraConstrainedHighSpeedCaptureSession
import android.hardware.camera2.CameraDevice
import android.hardware.camera2.CameraManager
import android.hardware.camera2.CameraMetadata
import android.hardware.camera2.CaptureFailure
import android.hardware.camera2.CaptureRequest
import android.hardware.camera2.TotalCaptureResult
import android.hardware.camera2.params.OutputConfiguration
import android.hardware.camera2.params.SessionConfiguration
import android.media.MediaCodec
import android.media.MediaCodecList
import android.media.MediaFormat
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.HandlerThread
import android.os.Looper
import android.util.Range
import android.util.Size
import android.view.Surface
import java.io.File
import java.util.concurrent.CountDownLatch
import java.util.concurrent.Executor
import java.util.concurrent.TimeUnit

/**
 * Slow motion at a high-speed rate the CameraX Recorder cannot record.
 *
 * CameraX records 120 and 240 fps only through the device's high-speed
 * video profiles, and Samsung publishes none, although its cameras run a
 * constrained high-speed session at both rates. This runs that session
 * through Camera2 while CameraX is unbound: the preview goes to the Flutter
 * texture, and a take to a [MediaRecorder] fed through a persistent input
 * surface. The take is written at its capture rate and slowed afterwards by
 * [SlowMotion.retime], like a 60 fps one.
 *
 * Every camera call runs on its own thread; the callbacks given to the
 * public methods run on the main thread.
 */
internal class HighSpeedCamera(
    private val context: Context,
    val config: Config,
    private val frameCallback: CameraCaptureSession.CaptureCallback,
    private val onError: (String) -> Unit,
) {
    /** Where and how a camera records one high-speed rate. */
    data class Config(
        val cameraId: String,
        val frameRate: Int,
        val size: Size,
        /** The range the preview runs at between takes. */
        val previewFpsRange: Range<Int>,
    )

    private val mainHandler = Handler(Looper.getMainLooper())
    private val thread = HandlerThread("DivineCameraHighSpeed").apply { start() }
    private val handler = Handler(thread.looper)
    private val executor = Executor { handler.post(it) }

    // Owned by [thread].
    private var device: CameraDevice? = null
    private var session: CameraConstrainedHighSpeedCaptureSession? = null
    private var previewSurface: Surface? = null
    private var encoderSurface: Surface? = null
    private var recorder: MediaRecorder? = null
    // Whether the burst feeds the encoder: from a take's start until its stop.
    private var feedsEncoder = false
    private var recordRequests: List<CaptureRequest> = emptyList()
    private var onFirstRecordedFrame: (() -> Unit)? = null
    private var zoomRatio = 1f
    private var torch = false
    private var isOpening = false
    private var isClosing = false
    private var closeLatch: CountDownLatch? = null

    private val characteristics: CameraCharacteristics =
        cameraManager(context).getCameraCharacteristics(config.cameraId)

    private val callback = object : CameraCaptureSession.CaptureCallback() {
        override fun onCaptureCompleted(
            session: CameraCaptureSession,
            request: CaptureRequest,
            result: TotalCaptureResult,
        ) {
            frameCallback.onCaptureCompleted(session, request, result)
            val started = onFirstRecordedFrame ?: return
            if (recordRequests.none { it === request }) return
            onFirstRecordedFrame = null
            mainHandler.post(started)
        }

        override fun onCaptureFailed(
            session: CameraCaptureSession,
            request: CaptureRequest,
            failure: CaptureFailure,
        ) {
            frameCallback.onCaptureFailed(session, request, failure)
        }
    }

    /**
     * Opens the camera and starts the preview on [preview], zoomed to
     * [zoom] and with the torch [torchOn]. Throws when the encoder refuses
     * the size and rate or the camera cannot be opened; a failure after
     * that reaches [onError].
     */
    @SuppressLint("MissingPermission")
    fun open(preview: Surface, zoom: Float, torchOn: Boolean, scratchDir: File) {
        val encoder = MediaCodec.createPersistentInputSurface()
        try {
            // The surface gets its buffers from a recorder prepared on it;
            // the session refuses it without them.
            val scratch = File(scratchDir, "high_speed_prime_${System.nanoTime()}.mp4")
            val primer = createRecorder(encoder, scratch, bitRate = 1_000_000, orientationHint = 0)
            try {
                primer.prepare()
            } finally {
                primer.release()
                scratch.delete()
            }
        } catch (e: Exception) {
            encoder.release()
            quitThread()
            throw e
        }
        val opened = CountDownLatch(1)
        var failure: Exception? = null
        handler.post {
            previewSurface = preview
            encoderSurface = encoder
            zoomRatio = zoom
            torch = torchOn
            isOpening = true
            try {
                cameraManager(context).openCamera(config.cameraId, deviceCallback, handler)
            } catch (e: Exception) {
                isOpening = false
                failure = e
            }
            opened.countDown()
        }
        opened.await(OPEN_TIMEOUT_MS, TimeUnit.MILLISECONDS)
        failure?.let {
            close()
            throw it
        }
    }

    /**
     * The rotation to write into a take so it plays upright with the
     * display turned [displayDegrees].
     */
    fun orientationHint(displayDegrees: Int): Int = orientationHint(
        characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 0,
        displayDegrees,
        characteristics.get(CameraCharacteristics.LENS_FACING) ==
            CameraMetadata.LENS_FACING_FRONT,
    )

    /** Zooms the preview and the takes to [ratio]. */
    fun setZoomRatio(ratio: Float) {
        handler.post {
            zoomRatio = ratio
            repeat()
        }
    }

    /** Lights the torch, or puts it out. */
    fun setTorch(on: Boolean) {
        handler.post {
            torch = on
            repeat()
        }
    }

    /**
     * Records a take to [file]. [onStarted] runs once its first frame is
     * captured, [onFailed] when the recorder cannot start.
     */
    fun startRecording(
        file: File,
        bitRate: Int,
        orientationHint: Int,
        onStarted: () -> Unit,
        onFailed: (String) -> Unit,
    ) {
        handler.post {
            val encoder = encoderSurface
            if (session == null || encoder == null) {
                mainHandler.post { onFailed("High-speed session not running") }
                return@post
            }
            val take = try {
                createRecorder(encoder, file, bitRate, orientationHint).apply {
                    prepare()
                    start()
                }
            } catch (e: Exception) {
                DivineCameraLog.e(TAG, "High-speed recorder failed to start", e)
                file.delete()
                mainHandler.post { onFailed(e.message ?: "Recorder failed to start") }
                return@post
            }
            recorder = take
            feedsEncoder = true
            onFirstRecordedFrame = onStarted
            if (!repeat()) {
                feedsEncoder = false
                stopRecorder()
                file.delete()
                mainHandler.post { onFailed("Camera refused the recording burst") }
            }
        }
    }

    /**
     * Ends the take. [onStopped] gets whether the file was written; a take
     * stopped before its first frames leaves none.
     */
    fun stopRecording(onStopped: (Boolean) -> Unit) {
        handler.post {
            onFirstRecordedFrame = null
            // Back to the preview first, so the encoder gets no frame after
            // its end of stream.
            feedsEncoder = false
            recordRequests = emptyList()
            repeat()
            val written = stopRecorder()
            mainHandler.post { onStopped(written) }
        }
    }

    /**
     * Ends any take, closes the camera and waits until it is closed, so
     * CameraX can open it again right away.
     */
    fun close() {
        if (!thread.isAlive) return
        val latch = CountDownLatch(1)
        handler.post {
            isClosing = true
            onFirstRecordedFrame = null
            feedsEncoder = false
            stopRecorder()
            runCatching { session?.close() }
            session = null
            val open = device
            device = null
            when {
                open != null -> {
                    closeLatch = latch
                    open.close()
                }
                // An open still in flight closes the camera when it lands.
                isOpening -> closeLatch = latch
                else -> latch.countDown()
            }
        }
        if (!latch.await(CLOSE_TIMEOUT_MS, TimeUnit.MILLISECONDS)) {
            DivineCameraLog.w(TAG, "High-speed camera did not report closed in time")
        }
        handler.post {
            encoderSurface?.release()
            encoderSurface = null
            previewSurface = null
        }
        quitThread()
    }

    private fun quitThread() {
        thread.quitSafely()
    }

    private val deviceCallback = object : CameraDevice.StateCallback() {
        override fun onOpened(camera: CameraDevice) {
            isOpening = false
            if (isClosing) {
                camera.close()
                return
            }
            device = camera
            createSession(camera)
        }

        override fun onClosed(camera: CameraDevice) {
            closeLatch?.countDown()
            closeLatch = null
        }

        override fun onDisconnected(camera: CameraDevice) {
            isOpening = false
            camera.close()
            if (device === camera) device = null
            if (!isClosing) fail("Camera disconnected")
        }

        override fun onError(camera: CameraDevice, error: Int) {
            isOpening = false
            camera.close()
            if (device === camera) device = null
            if (!isClosing) fail("Camera error $error")
            closeLatch?.countDown()
            closeLatch = null
        }
    }

    @Suppress("DEPRECATION")
    private fun createSession(camera: CameraDevice) {
        val preview = previewSurface ?: return
        val encoder = encoderSurface ?: return
        val stateCallback = object : CameraCaptureSession.StateCallback() {
            override fun onConfigured(configured: CameraCaptureSession) {
                if (isClosing) return
                session = configured as CameraConstrainedHighSpeedCaptureSession
                if (!repeat()) fail("Camera refused the preview burst")
            }

            override fun onConfigureFailed(failed: CameraCaptureSession) {
                if (!isClosing) fail("High-speed session configuration failed")
            }
        }
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                camera.createCaptureSession(
                    SessionConfiguration(
                        SessionConfiguration.SESSION_HIGH_SPEED,
                        listOf(OutputConfiguration(preview), OutputConfiguration(encoder)),
                        executor,
                        stateCallback,
                    )
                )
            } else {
                camera.createConstrainedHighSpeedCaptureSession(
                    listOf(preview, encoder),
                    stateCallback,
                    handler,
                )
            }
        } catch (e: Exception) {
            fail("High-speed session could not be created: ${e.message}")
        }
    }

    /**
     * Sends the repeating burst: the preview alone, or the preview and the
     * encoder while a take records. Returns false when the camera refuses it.
     */
    private fun repeat(): Boolean {
        val running = session ?: return true
        return try {
            val requests = requests(running, record = feedsEncoder)
            if (feedsEncoder) recordRequests = requests
            running.setRepeatingBurst(requests, callback, handler)
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "High-speed burst refused", e)
            false
        }
    }

    private fun requests(
        running: CameraConstrainedHighSpeedCaptureSession,
        record: Boolean,
    ): List<CaptureRequest> {
        val builder = running.device.createCaptureRequest(
            if (record) CameraDevice.TEMPLATE_RECORD else CameraDevice.TEMPLATE_PREVIEW
        )
        builder.addTarget(checkNotNull(previewSurface))
        if (record) builder.addTarget(checkNotNull(encoderSurface))
        // A take needs a fixed rate; the preview may slow down in the dark.
        builder.set(
            CaptureRequest.CONTROL_AE_TARGET_FPS_RANGE,
            if (record) Range(config.frameRate, config.frameRate) else config.previewFpsRange,
        )
        applyZoom(builder)
        builder.set(
            CaptureRequest.FLASH_MODE,
            if (torch) CameraMetadata.FLASH_MODE_TORCH else CameraMetadata.FLASH_MODE_OFF,
        )
        return running.createHighSpeedRequestList(builder.build())
    }

    private fun applyZoom(builder: CaptureRequest.Builder) {
        // The high-speed sizes come off the main camera, which sees nothing
        // wider than 1x.
        val ratio = zoomRatio.coerceAtLeast(1f)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val range = characteristics.get(CameraCharacteristics.CONTROL_ZOOM_RATIO_RANGE)
            if (range != null) {
                builder.set(
                    CaptureRequest.CONTROL_ZOOM_RATIO,
                    ratio.coerceIn(maxOf(1f, range.lower), range.upper),
                )
                return
            }
        }
        if (ratio == 1f) return
        val active = characteristics.get(CameraCharacteristics.SENSOR_INFO_ACTIVE_ARRAY_SIZE)
            ?: return
        val maxZoom =
            characteristics.get(CameraCharacteristics.SCALER_AVAILABLE_MAX_DIGITAL_ZOOM) ?: 1f
        val (left, top, right, bottom) = cropRegion(
            active.left,
            active.top,
            active.width(),
            active.height(),
            ratio.coerceAtMost(maxZoom),
        )
        builder.set(CaptureRequest.SCALER_CROP_REGION, Rect(left, top, right, bottom))
    }

    /** Ends the running take; returns whether its file was written. */
    private fun stopRecorder(): Boolean {
        val take = recorder ?: return false
        recorder = null
        return try {
            take.stop()
            true
        } catch (e: RuntimeException) {
            // Thrown when the take got no frame to write.
            DivineCameraLog.w(TAG, "High-speed take ended without frames: ${e.message}")
            false
        } finally {
            take.release()
        }
    }

    @Suppress("DEPRECATION")
    private fun createRecorder(
        surface: Surface,
        file: File,
        bitRate: Int,
        orientationHint: Int,
    ): MediaRecorder {
        val recorder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(context)
        } else {
            MediaRecorder()
        }
        return recorder.apply {
            setVideoSource(MediaRecorder.VideoSource.SURFACE)
            setOutputFormat(MediaRecorder.OutputFormat.MPEG_4)
            setOutputFile(file.absolutePath)
            setVideoEncodingBitRate(bitRate)
            setVideoFrameRate(config.frameRate)
            setVideoSize(config.size.width, config.size.height)
            setVideoEncoder(MediaRecorder.VideoEncoder.H264)
            setInputSurface(surface)
            setOrientationHint(orientationHint)
        }
    }

    private fun fail(message: String) {
        DivineCameraLog.error(
            "High-speed camera ${config.cameraId} at ${config.frameRate} fps: $message",
            name = "DivineCamera.SlowMotion"
        )
        mainHandler.post { onError(message) }
    }

    companion object {
        private const val TAG = "HighSpeedCamera"
        private const val OPEN_TIMEOUT_MS = 2_000L
        private const val CLOSE_TIMEOUT_MS = 2_000L

        /** The high-speed rates this path can record, lowest first. */
        val FRAME_RATES = listOf(120, 240)

        private fun cameraManager(context: Context): CameraManager =
            context.getSystemService(Context.CAMERA_SERVICE) as CameraManager

        /**
         * How camera [cameraId] records each rate of [FRAME_RATES] at a 16:9
         * size no larger than [maxSize], by rate. Leaves out a rate the
         * camera or the H.264 encoder cannot record. Empty when the camera
         * runs no constrained high-speed session or the query fails.
         */
        fun configs(context: Context, cameraId: String, maxSize: Size): Map<Int, Config> =
            try {
                val characteristics = cameraManager(context).getCameraCharacteristics(cameraId)
                val capabilities = characteristics
                    .get(CameraCharacteristics.REQUEST_AVAILABLE_CAPABILITIES)
                    ?: intArrayOf()
                val map = characteristics.get(CameraCharacteristics.SCALER_STREAM_CONFIGURATION_MAP)
                if (map == null || CameraMetadata.REQUEST_AVAILABLE_CAPABILITIES_CONSTRAINED_HIGH_SPEED_VIDEO !in capabilities) {
                    emptyMap()
                } else {
                    val sizes = map.highSpeedVideoSizes
                        .filter { it.width * 9 == it.height * 16 && it.width <= maxSize.width }
                        .sortedByDescending { it.width }
                    FRAME_RATES.mapNotNull { rate ->
                        val cameraSizes = sizes.filter { size ->
                            Range(rate, rate) in map.getHighSpeedVideoFpsRangesFor(size)
                        }
                        val size = cameraSizes.firstOrNull { encoderSupports(it, rate) } ?: run {
                            DivineCameraLog.info(
                                "Camera $cameraId: no high-speed size for $rate fps " +
                                    "(camera: $cameraSizes)",
                                name = "DivineCamera.SlowMotion"
                            )
                            return@mapNotNull null
                        }
                        val previewRange = map.getHighSpeedVideoFpsRangesFor(size)
                            .filter { it.upper == rate && it.lower < it.upper }
                            .minByOrNull { it.lower }
                            ?: Range(rate, rate)
                        rate to Config(cameraId, rate, size, previewRange)
                    }.toMap()
                }
            } catch (e: CameraAccessException) {
                DivineCameraLog.w(TAG, "High-speed query of camera $cameraId failed: ${e.message}")
                emptyMap()
            } catch (e: IllegalArgumentException) {
                DivineCameraLog.w(TAG, "High-speed query of camera $cameraId failed: ${e.message}")
                emptyMap()
            }

        private fun encoderSupports(size: Size, rate: Int): Boolean =
            MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos.any { info ->
                info.isEncoder &&
                    info.supportedTypes.any { it.equals(MediaFormat.MIMETYPE_VIDEO_AVC, true) } &&
                    runCatching {
                        info.getCapabilitiesForType(MediaFormat.MIMETYPE_VIDEO_AVC)
                            .videoCapabilities
                            .areSizeAndRateSupported(size.width, size.height, rate.toDouble())
                    }.getOrDefault(false)
            }

        /**
         * The bit rate an H.264 encoder can take for a take at [size] and
         * [rate], as close to [wanted] as it allows.
         */
        fun clampedBitRate(size: Size, rate: Int, wanted: Int): Int {
            val ranges = MediaCodecList(MediaCodecList.REGULAR_CODECS).codecInfos
                .filter { info ->
                    info.isEncoder &&
                        info.supportedTypes.any { it.equals(MediaFormat.MIMETYPE_VIDEO_AVC, true) }
                }
                .mapNotNull { info ->
                    runCatching {
                        info.getCapabilitiesForType(MediaFormat.MIMETYPE_VIDEO_AVC).videoCapabilities
                    }.getOrNull()
                }
                .filter { it.areSizeAndRateSupported(size.width, size.height, rate.toDouble()) }
                .map { it.bitrateRange }
            val range = ranges.firstOrNull() ?: return wanted
            return wanted.coerceIn(range.lower, range.upper)
        }

        /**
         * The centered crop, as left, top, right and bottom, that zooms an
         * active array of [width] by [height] at [left], [top] in by [ratio].
         */
        fun cropRegion(left: Int, top: Int, width: Int, height: Int, ratio: Float): IntArray {
            val cropWidth = (width / ratio).toInt()
            val cropHeight = (height / ratio).toInt()
            val cropLeft = left + (width - cropWidth) / 2
            val cropTop = top + (height - cropHeight) / 2
            return intArrayOf(cropLeft, cropTop, cropLeft + cropWidth, cropTop + cropHeight)
        }

        /**
         * The rotation to write into a take from a camera mounted at
         * [sensorDegrees], so it plays upright with the display turned
         * [displayDegrees].
         */
        fun orientationHint(sensorDegrees: Int, displayDegrees: Int, frontFacing: Boolean): Int =
            if (frontFacing) {
                (sensorDegrees + displayDegrees) % 360
            } else {
                (sensorDegrees - displayDegrees + 360) % 360
            }
    }
}
