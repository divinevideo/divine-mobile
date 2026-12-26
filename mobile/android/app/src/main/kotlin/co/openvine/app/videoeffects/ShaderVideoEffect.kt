package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectFrame
import ch.waio.pro_video_editor.effects.CustomVideoEffectRenderer
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import com.divinevideo.divine_video_player.VideoFrameEffect
import kotlin.math.cos
import kotlin.math.sin

/**
 * An effect Divine draws with one fragment shader over the current frame, in
 * the export (pro_video_editor) and in the editor preview
 * (divine_video_player) alike.
 *
 * The shader gets the frame as `uFrame` and its size in pixels as `uSize`;
 * [setUniforms] sets the rest for each frame. [PRELUDE] declares both, and a
 * `tap` that reads the frame at a point in pixels with y up from the bottom
 * left, clamped to the frame's edge pixels.
 *
 * Each subclass's shader is the Swift effect's Metal kernel of the same name,
 * line for line, and the picker tile's `shaders/<name>.frag`.
 */
abstract class ShaderVideoEffect(fragmentShader: String) :
    CustomVideoEffectRenderer(), VideoFrameEffect {

    override val historyOffsetsUs = LongArray(0)

    override val historyScale = 1f

    private val shader = CustomVideoEffectShader(fragmentShader)

    /**
     * Sets the shader's uniforms beyond `uFrame` and `uSize`, for a frame
     * [effectTimeUs] after the effect started.
     */
    protected abstract fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long)

    /**
     * Draws what the shader reads besides the frame, such as a search of the
     * whole frame, before the shader runs on a frame [effectTimeUs] after the
     * effect started; nothing by default. It may draw into framebuffers of its
     * own, and binds the one it found, with its viewport, again before it
     * returns.
     */
    protected open fun prepare(frameTexture: Int, width: Int, height: Int, effectTimeUs: Long) {}

    override fun render(frame: CustomVideoEffectFrame) {
        draw(frame.textureId, frame.width, frame.height, frame.effectTimeUs)
    }

    override fun render(
        frameTextureId: Int,
        width: Int,
        height: Int,
        history: List<Int?>,
        timeUs: Long,
        effectTimeUs: Long,
    ) {
        draw(frameTextureId, width, height, effectTimeUs)
    }

    // The player calls the timed render; this draws the effect as it starts.
    override fun render(frameTextureId: Int, width: Int, height: Int, history: List<Int?>) {
        draw(frameTextureId, width, height, 0L)
    }

    private fun draw(frameTexture: Int, width: Int, height: Int, effectTimeUs: Long) {
        prepare(frameTexture, width, height, effectTimeUs)
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        shader.setFloats("uSize", floatArrayOf(width.toFloat(), height.toFloat()))
        setUniforms(shader, effectTimeUs)
        shader.draw()
    }

    override fun release() {
        shader.release()
    }

    companion object {
        /** Reads `intensity` from [params], clamped to 0–1, or [fallback]. */
        fun intensityOf(params: Map<String, Any?>, fallback: Float = DEFAULT_INTENSITY): Float =
            (params["intensity"] as? Number)?.toFloat()?.coerceIn(0f, 1f) ?: fallback

        /** The intensity a new effect starts at, as in the Dart editor. */
        const val DEFAULT_INTENSITY = 0.7f

        /**
         * Reads the number [key] from [params], clamped to [min]–[max], or
         * [fallback] when it is missing. The Dart effect settings catalog
         * stores each setting with the same range and default.
         */
        fun numberOf(
            params: Map<String, Any?>,
            key: String,
            fallback: Float,
            min: Float,
            max: Float,
        ): Float =
            (params[key] as? Number)?.toFloat()?.takeUnless { it.isNaN() }?.coerceIn(min, max)
                ?: fallback

        /**
         * Where the effect sits, from `centerX` and `centerY`: shares of the
         * frame's width from its left edge and of its height from its top
         * edge, the middle unless the user moved it.
         */
        fun centerOf(params: Map<String, Any?>): FloatArray = floatArrayOf(
            numberOf(params, "centerX", 0.5f, 0f, 1f),
            numberOf(params, "centerY", 0.5f, 0f, 1f),
        )

        /**
         * Reads the colour [key] from [params], an ARGB integer, as red, green
         * and blue from 0 to 1, or those of [fallback] when it is missing.
         */
        fun colorOf(params: Map<String, Any?>, key: String, fallback: Long): FloatArray {
            val argb = (params[key] as? Number)?.toLong() ?: fallback
            return floatArrayOf(
                ((argb shr 16) and 0xFF) / 255f,
                ((argb shr 8) and 0xFF) / 255f,
                (argb and 0xFF) / 255f,
            )
        }

        /** The cosine and sine of [degrees]. */
        fun turnOf(degrees: Float): FloatArray {
            val radians = Math.toRadians(degrees.toDouble())
            return floatArrayOf(cos(radians).toFloat(), sin(radians).toFloat())
        }

        /** `direction`: -1 for an effect the user turned the other way, 1 otherwise. */
        fun directionOf(params: Map<String, Any?>): Float =
            if (((params["direction"] as? Number)?.toFloat() ?: 1f) < 0f) -1f else 1f

        // Pixel coordinates need highp: mediump cannot address a 1080p frame
        // to the pixel.
        const val PRELUDE = """
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
uniform sampler2D uFrame;
uniform vec2 uSize;
varying vec2 vTexCoord;

vec3 tap(vec2 q) {
  return texture2D(uFrame, clamp(q, vec2(0.5), uSize - 0.5) / uSize).rgb;
}
"""
    }
}

/**
 * How far an effect has faded in or out at a moment of its window, from 0
 * (none of it) to 1 (all of it), read from the `fadeInUs`, `fadeOutUs` and
 * `durationUs` params the Dart editor adds to an effect that fades (#11690),
 * times how loud the sound it follows is (#11693).
 *
 * The effect's strength rises along an ease-in-out curve over the first
 * `fadeInUs` of its window and falls back over the last `fadeOutUs` of its
 * `durationUs`; fades that together outlast the window shrink in proportion
 * until they meet. Without a window length a fade out is dropped, and
 * without any fade it stays at 1. The Swift `EffectFade` and
 * pro_video_editor's built-in effects ramp along the same curve.
 *
 * An effect that follows the sound also gets `soundLevels`, the share of its
 * strength the sound leaves it from 0 to 1, one every `soundLevelStepUs` of
 * its window from its start, and is scaled by them on a straight line
 * between two; past the last one it keeps the last.
 */
class EffectFade(
    fadeInUs: Double,
    fadeOutUs: Double,
    durationUs: Double,
    soundLevels: FloatArray? = null,
    soundLevelStepUs: Double = 0.0,
) {
    private val inUs: Double
    private val outUs: Double
    private val durationUs: Double = if (durationUs.isFinite()) durationUs.coerceAtLeast(0.0) else 0.0
    private val levels: FloatArray? =
        if (soundLevels != null && soundLevels.isNotEmpty() && soundLevelStepUs.isFinite() &&
            soundLevelStepUs > 0.0
        ) {
            soundLevels
        } else {
            null
        }
    private val levelStepUs = soundLevelStepUs

    init {
        var fadeIn = if (fadeInUs.isFinite()) fadeInUs.coerceAtLeast(0.0) else 0.0
        // A fade out needs to know where the window ends.
        var fadeOut =
            if (fadeOutUs.isFinite() && this.durationUs > 0.0) fadeOutUs.coerceAtLeast(0.0) else 0.0
        val total = fadeIn + fadeOut
        if (this.durationUs > 0.0 && total > this.durationUs) {
            fadeIn *= this.durationUs / total
            fadeOut *= this.durationUs / total
        }
        inUs = fadeIn
        outUs = fadeOut
    }

    /** Whether the effect always shows at full strength. */
    val isNone: Boolean get() = inUs <= 0.0 && outUs <= 0.0 && levels == null

    /** The share of the effect's strength [effectTimeUs] after its window started. */
    fun at(effectTimeUs: Long): Float {
        if (isNone) return 1f
        val t = effectTimeUs.toDouble()
        var x = 1.0
        if (inUs > 0.0) x = minOf(x, t / inUs)
        if (outUs > 0.0) x = minOf(x, (durationUs - t) / outUs)
        x = x.coerceIn(0.0, 1.0)
        return (x * x * (3.0 - 2.0 * x) * levelAt(t)).toFloat()
    }

    /** How loud the sound the effect follows is [t] µs into its window; 1 without one. */
    private fun levelAt(t: Double): Double {
        val levels = levels ?: return 1.0
        val position = (t / levelStepUs).coerceIn(0.0, (levels.size - 1).toDouble())
        val index = position.toInt()
        val next = minOf(index + 1, levels.size - 1)
        val level = levels[index] + (levels[next] - levels[index]) * (position - index)
        return level.coerceIn(0.0, 1.0)
    }

    companion object {
        const val FADE_IN_PARAM = "fadeInUs"
        const val FADE_OUT_PARAM = "fadeOutUs"
        const val DURATION_PARAM = "durationUs"
        const val SOUND_LEVELS_PARAM = "soundLevels"
        const val SOUND_LEVEL_STEP_PARAM = "soundLevelStepUs"

        /** The fade in [params]; one that [isNone] when they hold none. */
        fun of(params: Map<String, Any?>): EffectFade {
            fun number(key: String) = (params[key] as? Number)?.toDouble() ?: 0.0
            return EffectFade(
                number(FADE_IN_PARAM),
                number(FADE_OUT_PARAM),
                number(DURATION_PARAM),
                levelsOf(params[SOUND_LEVELS_PARAM]),
                number(SOUND_LEVEL_STEP_PARAM),
            )
        }

        /** The levels a channel sends: a list of numbers, or a typed array of them. */
        private fun levelsOf(value: Any?): FloatArray? = when (value) {
            is FloatArray -> value
            is DoubleArray -> FloatArray(value.size) { value[it].toFloat() }
            is List<*> -> FloatArray(value.size) { (value[it] as? Number)?.toFloat() ?: 0f }
            else -> null
        }
    }
}

/**
 * Where an effect's centre is at each moment of its window, in shares of the
 * frame's width from its left edge and of its height from its top edge.
 *
 * It sits where `centerX` and `centerY` put it, unless its centre follows an
 * object tracked in the video (#11691): then the Dart editor adds
 * `centerPath`, the centre's two shares one place after the other, one place
 * every `centerPathStepUs` of the window from its start, and the centre moves
 * between two on a straight line; past the last one it keeps the last, as
 * [EffectFade] does with the sound's levels. Mirrors the Swift `EffectCenter`.
 */
class EffectCenter(
    private val fixed: FloatArray,
    path: FloatArray? = null,
    stepUs: Double = 0.0,
) {
    private val path: FloatArray? =
        if (path != null && path.size >= 2 && path.size % 2 == 0 && stepUs.isFinite() &&
            stepUs > 0.0
        ) {
            path
        } else {
            null
        }
    private val stepUs = stepUs

    /** Whether the centre moves over the window. */
    val moves: Boolean get() = path != null

    /** Where the centre is [effectTimeUs] after the effect's window started. */
    fun at(effectTimeUs: Long): FloatArray {
        val path = path ?: return fixed
        val last = path.size / 2 - 1
        val position = (effectTimeUs.toDouble() / stepUs).coerceIn(0.0, last.toDouble())
        val index = position.toInt()
        val next = minOf(index + 1, last)
        val t = (position - index).toFloat()
        return floatArrayOf(
            (path[2 * index] + (path[2 * next] - path[2 * index]) * t).coerceIn(0f, 1f),
            (path[2 * index + 1] + (path[2 * next + 1] - path[2 * index + 1]) * t).coerceIn(0f, 1f),
        )
    }

    companion object {
        const val PATH_PARAM = "centerPath"
        const val PATH_STEP_PARAM = "centerPathStepUs"

        /**
         * The centre in [params]: on its `centerPath` when it follows an
         * object, and otherwise at [fixed], `centerX` and `centerY` by default.
         */
        fun of(
            params: Map<String, Any?>,
            fixed: FloatArray = ShaderVideoEffect.centerOf(params),
        ): EffectCenter = EffectCenter(
            fixed,
            pathOf(params[PATH_PARAM]),
            (params[PATH_STEP_PARAM] as? Number)?.toDouble() ?: 0.0,
        )

        /** The places a channel sends: a list of numbers, or a typed array of them. */
        private fun pathOf(value: Any?): FloatArray? = when (value) {
            is FloatArray -> value
            is DoubleArray -> FloatArray(value.size) { value[it].toFloat() }
            is List<*> -> FloatArray(value.size) { (value[it] as? Number)?.toFloat() ?: 0.5f }
            else -> null
        }
    }
}
