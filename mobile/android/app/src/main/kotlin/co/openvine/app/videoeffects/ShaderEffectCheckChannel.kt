package co.openvine.app.videoeffects

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ThumbnailUtils
import android.opengl.EGL14
import android.opengl.EGLConfig
import android.opengl.EGLContext
import android.opengl.EGLDisplay
import android.opengl.EGLSurface
import android.opengl.GLES20
import android.opengl.GLUtils
import android.os.Handler
import android.os.Looper
import android.util.Log
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.IOException
import java.nio.ByteBuffer
import java.util.concurrent.Executors

/**
 * Draws loaded shader effects (#12856) on this phone's GPU away from the
 * preview and any export: to try one out before the editor offers it, as a
 * shader the driver does not compile, or one that is too slow, must never reach
 * either, and for its tile in the effects picker.
 *
 * `check` takes the params the effect would be drawn with and answers with
 * `compiled` and, for one that does, `frameUs`: how long the GPU takes for one
 * frame of 1080×1920 pixels, or else the `reason`. It fails with an error when
 * the effect could not be tried out at all, as when its file cannot be read,
 * which says nothing about the effect.
 *
 * `drawTile` takes the same params as `effect` and the path of a picture as
 * `picturePath`, and answers with the middle of the picture with the effect on
 * it: a square JPEG.
 */
class ShaderEffectCheckChannel(messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, NAME)
    private val executor = Executors.newSingleThreadExecutor { Thread(it, "ShaderEffectCheck") }
    private val mainThread = Handler(Looper.getMainLooper())

    init {
        channel.setMethodCallHandler { call, result ->
            val arguments = call.arguments<Map<String, Any?>>().orEmpty()
            val draw: () -> Any = when (call.method) {
                "check" -> { -> check(arguments) }
                "drawTile" -> { -> drawTile(arguments) }
                else -> return@setMethodCallHandler result.notImplemented()
            }
            executor.execute {
                val answer = runCatching(draw)
                mainThread.post {
                    answer.fold(result::success) { error ->
                        result.error("NOT_DRAWN", error.message, null)
                    }
                }
            }
        }
    }

    /** Stops answering, once the activity is gone. */
    fun dispose() {
        channel.setMethodCallHandler(null)
        executor.shutdown()
    }

    private fun check(params: Map<String, Any?>): Map<String, Any?> = OffscreenGl().use { gl ->
        val effect = try {
            ShaderFileVideoEffect.compile(params)
        } catch (error: IOException) {
            throw error
        } catch (error: Exception) {
            Log.e(TAG, "A loaded shader effect does not compile", error)
            return@use mapOf("compiled" to false, "reason" to "$error, ${error.cause}")
        }
        try {
            mapOf("compiled" to true, "frameUs" to frameTimeUs(gl, effect))
        } finally {
            effect.release()
        }
    }

    /**
     * How long one full frame takes at the slowest of [TIMES_US]. A small one is
     * drawn first: a shader that is far too slow already shows there, before a
     * full frame of it could hang the GPU. The first full one that is far too
     * slow is the last, as each keeps the GPU from drawing anything else.
     */
    private fun frameTimeUs(gl: OffscreenGl, effect: ShaderVideoEffect): Long {
        // Twice, as the driver may finish compiling during the first.
        val small = (1..2).minOf {
            gl.drawTimeUs(effect, WIDTH / SMALLER, HEIGHT / SMALLER, TIMES_US.first())
        }
        if (small > FAR_TOO_SLOW_US) return small * SMALLER * SMALLER
        return TIMES_US.maxOf { timeUs ->
            (1..DRAWS).minOf {
                val full = gl.drawTimeUs(effect, WIDTH, HEIGHT, timeUs)
                if (full > FAR_TOO_SLOW_FULL_US) return full
                full
            }
        }
    }

    @Suppress("UNCHECKED_CAST")
    private fun drawTile(arguments: Map<String, Any?>): ByteArray {
        val path = arguments["picturePath"] as String
        val picture = checkNotNull(BitmapFactory.decodeFile(path)) { "No picture" }
        val tile = OffscreenGl().use { gl ->
            val effect = ShaderFileVideoEffect.compile(arguments["effect"] as Map<String, Any?>)
            try {
                gl.drawOver(ThumbnailUtils.extractThumbnail(picture, TILE, TILE), effect, TILE_TIME_US)
            } finally {
                effect.release()
            }
        }
        return ByteArrayOutputStream()
            .also { tile.compress(Bitmap.CompressFormat.JPEG, TILE_QUALITY, it) }
            .toByteArray()
    }

    private companion object {
        const val NAME = "divine/shader_effect_check"
        const val TAG = "ShaderEffectCheck"
        const val WIDTH = 1080
        const val HEIGHT = 1920
        const val SMALLER = 8
        const val FAR_TOO_SLOW_US = 30_000L

        /** Five times what `ShaderEffectCheck.maxFrameTime` in Dart allows. */
        const val FAR_TOO_SLOW_FULL_US = 100_000L
        const val DRAWS = 3
        val TIMES_US = longArrayOf(100_000L, 700_000L, 1_900_000L)

        /** Pixels a side: a tile is 48 dp large. */
        const val TILE = 192
        const val TILE_QUALITY = 90

        /** Late enough for an effect that builds up to be there. */
        const val TILE_TIME_US = 1_000_000L
    }
}

/** An EGL context of its own to draw effects in that nobody sees. */
private class OffscreenGl : AutoCloseable {
    private val display: EGLDisplay = EGL14.eglGetDisplay(EGL14.EGL_DEFAULT_DISPLAY)
    private val context: EGLContext
    private val surface: EGLSurface

    init {
        val version = IntArray(2)
        check(EGL14.eglInitialize(display, version, 0, version, 1)) { "No EGL display" }
        val configs = arrayOfNulls<EGLConfig>(1)
        val attributes = intArrayOf(
            EGL14.EGL_RENDERABLE_TYPE, EGL14.EGL_OPENGL_ES2_BIT,
            EGL14.EGL_SURFACE_TYPE, EGL14.EGL_PBUFFER_BIT,
            EGL14.EGL_RED_SIZE, 8, EGL14.EGL_GREEN_SIZE, 8, EGL14.EGL_BLUE_SIZE, 8,
            EGL14.EGL_NONE,
        )
        EGL14.eglChooseConfig(display, attributes, 0, configs, 0, 1, IntArray(1), 0)
        val config = checkNotNull(configs[0]) { "No EGL config" }
        context = EGL14.eglCreateContext(
            display, config, EGL14.EGL_NO_CONTEXT,
            intArrayOf(EGL14.EGL_CONTEXT_CLIENT_VERSION, 2, EGL14.EGL_NONE), 0,
        )
        surface = EGL14.eglCreatePbufferSurface(
            display, config,
            intArrayOf(EGL14.EGL_WIDTH, 1, EGL14.EGL_HEIGHT, 1, EGL14.EGL_NONE), 0,
        )
        if (!EGL14.eglMakeCurrent(display, surface, surface, context)) {
            close()
            error("No EGL context")
        }
    }

    /** How long the GPU takes to draw [effect] over a frame of [width] by [height] pixels. */
    fun drawTimeUs(effect: ShaderVideoEffect, width: Int, height: Int, timeUs: Long): Long =
        intoFrame(texture(width, height, testPicture(width, height)), width, height) { frame ->
            GLES20.glFinish()
            val start = System.nanoTime()
            effect.render(frame, width, height, emptyList(), timeUs, timeUs)
            GLES20.glFinish()
            (System.nanoTime() - start) / 1_000
        }

    /** [picture] with [effect] on it, as it looks [timeUs] after the effect started. */
    fun drawOver(picture: Bitmap, effect: ShaderVideoEffect, timeUs: Long): Bitmap {
        val width = picture.width
        val height = picture.height
        val frame = texture(width, height, null)
        // Its first row is the bottom one, as in the frames of a video.
        GLUtils.texSubImage2D(GLES20.GL_TEXTURE_2D, 0, 0, 0, picture.upsideDown())
        return intoFrame(frame, width, height) {
            effect.render(frame, width, height, emptyList(), timeUs, timeUs)
            val pixels = ByteBuffer.allocateDirect(width * height * 4)
            GLES20.glReadPixels(0, 0, width, height, GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, pixels)
            val error = GLES20.glGetError()
            check(error == GLES20.GL_NO_ERROR) { "GL error $error" }
            Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                .apply { copyPixelsFromBuffer(pixels) }
                .upsideDown()
        }
    }

    private fun Bitmap.upsideDown(): Bitmap =
        Bitmap.createBitmap(this, 0, 0, width, height, Matrix().apply { setScale(1f, -1f) }, false)

    /**
     * Runs [draw] on the texture [frame], which it deletes, with another one of
     * [width] by [height] pixels to draw into.
     */
    private fun <T> intoFrame(frame: Int, width: Int, height: Int, draw: (frame: Int) -> T): T {
        val textures = intArrayOf(frame, texture(width, height, null))
        val framebuffer = IntArray(1)
        try {
            GLES20.glGenFramebuffers(1, framebuffer, 0)
            GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, framebuffer[0])
            GLES20.glFramebufferTexture2D(
                GLES20.GL_FRAMEBUFFER, GLES20.GL_COLOR_ATTACHMENT0, GLES20.GL_TEXTURE_2D, textures[1], 0,
            )
            GLES20.glViewport(0, 0, width, height)
            return draw(frame)
        } finally {
            GLES20.glDeleteFramebuffers(1, framebuffer, 0)
            GLES20.glDeleteTextures(2, textures, 0)
        }
    }

    private fun texture(width: Int, height: Int, pixels: ByteBuffer?): Int {
        val id = IntArray(1)
        GLES20.glGenTextures(1, id, 0)
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, id[0])
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexImage2D(
            GLES20.GL_TEXTURE_2D, 0, GLES20.GL_RGBA, width, height, 0,
            GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, pixels,
        )
        return id[0]
    }

    private val pictures = HashMap<Pair<Int, Int>, ByteBuffer>()

    /** Colours that change from pixel to pixel, so no step of a shader is skipped for want of any. */
    private fun testPicture(width: Int, height: Int): ByteBuffer {
        val picture = pictures.getOrPut(width to height) {
            val bytes = ByteArray(width * height * 4)
            for (i in 0 until width * height) {
                val x = i % width
                val y = i / width
                bytes[4 * i] = (x * 255 / width).toByte()
                bytes[4 * i + 1] = (y * 255 / height).toByte()
                bytes[4 * i + 2] = (x * 7 xor y * 13).toByte()
                bytes[4 * i + 3] = -1
            }
            ByteBuffer.allocateDirect(bytes.size).put(bytes)
        }
        picture.position(0)
        return picture
    }

    override fun close() {
        EGL14.eglMakeCurrent(display, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_SURFACE, EGL14.EGL_NO_CONTEXT)
        EGL14.eglDestroySurface(display, surface)
        EGL14.eglDestroyContext(display, context)
        EGL14.eglReleaseThread()
    }
}
