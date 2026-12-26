@file:OptIn(ExperimentalHighSpeedVideo::class, ExperimentalSessionConfig::class)

package co.openvine.divine_camera

import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.util.Range
import androidx.camera.core.Camera
import androidx.camera.core.CameraInfo
import androidx.camera.core.CameraSelector
import androidx.camera.core.DynamicRange
import androidx.camera.core.ExperimentalSessionConfig
import androidx.camera.core.Preview
import androidx.camera.core.SessionConfig
import androidx.camera.lifecycle.ProcessCameraProvider
import androidx.camera.video.ExperimentalHighSpeedVideo
import androidx.camera.video.HighSpeedVideoSessionConfig
import androidx.camera.video.Recorder
import androidx.camera.video.VideoCapture
import androidx.lifecycle.LifecycleOwner
import java.io.File
import java.nio.ByteBuffer

/**
 * Slow-motion capture: a take recorded above 30 fps and saved slowed to
 * 30 fps, so the editor gets an ordinary 30 fps clip that plays
 * `frameRate / 30` times slower.
 *
 * Three session kinds carry it:
 * - 120 and 240 fps run a constrained high-speed session, where CameraX
 *   encodes the frames slowed itself ([HighSpeedVideoSessionConfig] with slow
 *   motion on). Such a session takes only a preview and a video output.
 * - Where CameraX has no high-speed recording (Samsung publishes no profiles
 *   for it), [HighSpeedCamera] runs that session through Camera2 instead, and
 *   [retime] slows the file afterwards.
 * - 60 fps is no high-speed rate on Android: a regular session records 60
 *   fps, and [retime] stretches the file's timestamps afterwards.
 *
 * Neither records sound; a slowed take would only carry a stretched one.
 */
internal object SlowMotion {
    /** The frame rate every saved clip plays at. */
    const val OUTPUT_FRAME_RATE = 30

    /** The capture rates CameraX can offer, lowest first. */
    val FRAME_RATES = listOf(60, 120, 240)

    private const val TAG = "SlowMotion"

    /** How many times slower a take recorded at [frameRate] plays. */
    fun slowdown(frameRate: Int): Int = frameRate / OUTPUT_FRAME_RATE

    /**
     * Whether [frameRate] needs the constrained high-speed session, which
     * also slows the file while encoding it.
     */
    fun usesHighSpeedSession(frameRate: Int): Boolean = frameRate > 60

    /**
     * The rates of [FRAME_RATES] the camera behind [cameraInfo] can record
     * with these unbound use cases, lowest first. Empty when it can record
     * none of them or the query fails.
     */
    fun supportedFrameRates(
        cameraInfo: CameraInfo,
        preview: Preview,
        videoCapture: VideoCapture<Recorder>,
    ): List<Int> = FRAME_RATES.filter { rate ->
        try {
            if (usesHighSpeedSession(rate)) {
                supportsHighSpeed(cameraInfo, preview, videoCapture, rate)
            } else {
                Range(rate, rate) in cameraInfo.getSupportedFrameRateRanges(
                    SessionConfig(listOf(preview, videoCapture))
                )
            }
        } catch (e: Exception) {
            DivineCameraLog.w(TAG, "Slow-motion query for $rate fps failed: ${e.message}")
            false
        }
    }

    private fun supportsHighSpeed(
        cameraInfo: CameraInfo,
        preview: Preview,
        videoCapture: VideoCapture<Recorder>,
        rate: Int,
    ): Boolean {
        val qualities = Recorder.getHighSpeedVideoCapabilities(cameraInfo)
            ?.getSupportedQualities(DynamicRange.SDR)
        if (qualities.isNullOrEmpty()) return false
        return Range(rate, rate) in cameraInfo.getSupportedFrameRateRanges(
            HighSpeedVideoSessionConfig(videoCapture, preview)
        )
    }

    /** Binds [preview] and [videoCapture] to record slow motion at [frameRate]. */
    fun bind(
        provider: ProcessCameraProvider,
        owner: LifecycleOwner,
        selector: CameraSelector,
        preview: Preview,
        videoCapture: VideoCapture<Recorder>,
        frameRate: Int,
    ): Camera {
        val range = Range(frameRate, frameRate)
        val config = if (usesHighSpeedSession(frameRate)) {
            HighSpeedVideoSessionConfig(
                videoCapture,
                preview,
                range,
                true,
            )
        } else {
            SessionConfig(listOf(preview, videoCapture), null, emptyList(), range)
        }
        return provider.bindToLifecycle(owner, selector, config)
    }

    /**
     * Whether a take recorded at [frameRate] still has to be slowed after
     * recording, because its session wrote it at full speed.
     */
    fun needsRetime(frameRate: Int): Boolean = !usesHighSpeedSession(frameRate)

    /**
     * Rewrites the video file [file] in place with every timestamp
     * multiplied by [factor], so it plays [factor] times slower. Copies the
     * compressed samples without decoding them. Keeps only the video track.
     *
     * Returns false, leaving [file] as it was, when the rewrite fails.
     */
    fun retime(file: File, factor: Int): Boolean {
        val output = File(file.parentFile, "${file.nameWithoutExtension}_slow.mp4")
        val extractor = MediaExtractor()
        var muxer: MediaMuxer? = null
        return try {
            extractor.setDataSource(file.absolutePath)
            val track = (0 until extractor.trackCount).firstOrNull { index ->
                extractor.getTrackFormat(index)
                    .getString(MediaFormat.KEY_MIME)
                    ?.startsWith("video/") == true
            } ?: run {
                DivineCameraLog.w(TAG, "No video track to slow down in ${file.name}")
                return false
            }
            val format = extractor.getTrackFormat(track)
            extractor.selectTrack(track)

            val mux = MediaMuxer(output.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            muxer = mux
            if (format.containsKey(MediaFormat.KEY_ROTATION)) {
                mux.setOrientationHint(format.getInteger(MediaFormat.KEY_ROTATION))
            }
            val outTrack = mux.addTrack(format)
            mux.start()

            val capacity = if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
                format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
            } else {
                4 * 1024 * 1024
            }
            val buffer = ByteBuffer.allocate(capacity)
            val info = MediaCodec.BufferInfo()
            var firstUs = -1L
            while (true) {
                info.size = extractor.readSampleData(buffer, 0)
                if (info.size < 0) break
                val sampleUs = extractor.sampleTime
                if (firstUs < 0) firstUs = sampleUs
                info.offset = 0
                info.presentationTimeUs = (sampleUs - firstUs) * factor
                info.flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
                    MediaCodec.BUFFER_FLAG_KEY_FRAME
                } else {
                    0
                }
                mux.writeSampleData(outTrack, buffer, info)
                extractor.advance()
            }
            mux.stop()
            mux.release()
            muxer = null

            if (!output.renameTo(file)) {
                output.copyTo(file, overwrite = true)
                output.delete()
            }
            true
        } catch (e: Exception) {
            DivineCameraLog.e(TAG, "Slowing down ${file.name} failed", e)
            output.delete()
            false
        } finally {
            try {
                muxer?.release()
            } catch (_: Exception) {
                // The muxer failed mid-write; its output is deleted above.
            }
            extractor.release()
        }
    }
}
