package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sin

/**
 * Handheld sway: the picture drifts and rolls slightly, as if filmed by hand,
 * more calmly than the shake.
 *
 * Where the picture stands comes from [HandheldSway], on the CPU: the shader
 * moves it by that much, rolls it about its middle and zooms in by just
 * enough that the furthest the sway goes over its loop never shows an edge
 * of the frame.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * it sways), `roll` (0–2: how far it rolls, as a share of the default),
 * `speed` (0.25–2: how fast it drifts, as a share of the default) and
 * `durationUs`, how long its window lasts: the sway repeats over it, so over
 * the whole video it ends where it began and loops without a jump. It moves
 * with the time since the effect started, so it is in the same place in the
 * preview and in the export. `fadeInUs` and `fadeOutUs` fade it in and out,
 * zoom and all; see [EffectFade].
 */
class HandheldSwayVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val sway = HandheldSway(
        (params[EffectFade.DURATION_PARAM] as? Number)?.toLong() ?: 0L,
        numberOf(params, "speed", 1f, 0.25f, 2f).toDouble(),
        numberOf(params, "roll", 1f, 0f, 2f).toDouble(),
    )

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val strength = (intensity * fade.at(effectTimeUs)).toDouble()
        val at = sway.at(effectTimeUs)
        shader.setFloats("uSway", FloatArray(3) { (at[it] * strength).toFloat() })
        shader.setFloats("uBound", FloatArray(3) { (sway.bound[it] * strength).toFloat() })
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.handheldSway"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> HandheldSwayVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> HandheldSwayVideoEffect(params) }
        }

        // `m` is how far the sway goes over its loop, in pixels, and `lean`
        // the sine of how far it rolls. Turned by up to `lean` and moved by
        // up to `m`, a picture zoomed by `zoom` still covers the frame.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform vec3 uSway;
uniform vec3 uBound;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 m = uBound.xy * s;
  float lean = sin(uBound.z);
  float zoom = max(
    1.0 + (2.0 * m.x + (uSize.y + 2.0 * m.y) * lean) / uSize.x,
    1.0 + (2.0 * m.y + (uSize.x + 2.0 * m.x) * lean) / uSize.y
  );
  vec2 c = 0.5 * uSize;
  vec2 d = (p - c - uSway.xy * s) / zoom;
  float co = cos(uSway.z);
  float si = sin(uSway.z);
  vec2 q = c + vec2(co * d.x + si * d.y, co * d.y - si * d.x);
  gl_FragColor = vec4(tap(q), 1.0);
}
"""
    }
}

/**
 * How far the handheld sway moves and rolls the picture at each moment of a
 * loop [loopUs] long. Mirrors the Swift `HandheldSway` and the Dart one, which
 * the picker tile sways with.
 *
 * Each of its three channels, sideways, up and down and the roll, is value
 * noise read along a closed circle: a slow drift and a faster, weaker wobble.
 * The circle's length is how many cells of noise the sway passes in one loop,
 * so it drifts as fast whatever the loop's length and comes back to where it
 * began at the loop's end. Each channel is centred on its average over the
 * loop, so the picture sways around where it stands, and scaled so that its
 * furthest point over the loop is its reach, so it sways as far on a short
 * video as on a long one; [bound] holds that. [speed] scales how fast it
 * drifts and [roll] how far it rolls, as shares of the default. A loop of zero
 * or less lasts [DEFAULT_LOOP_US].
 */
class HandheldSway(loopUs: Long, private val speed: Double, roll: Double) {

    private val loopUs = if (loopUs > 0L) loopUs else DEFAULT_LOOP_US

    private val scales = doubleArrayOf(REACH_X, REACH_Y, ROLL_RADIANS * roll)

    private val mean = DoubleArray(3)

    private val spread = DoubleArray(3)

    /**
     * The furthest the picture moves sideways and up or down, as shares of the
     * frame's shorter side, and rolls, in radians, over the loop at full
     * intensity: the reaches, widened by [BOUND_MARGIN].
     */
    val bound = DoubleArray(3)

    init {
        val samples = Array(BOUND_SAMPLES) { raw(it.toDouble() / BOUND_SAMPLES) }
        for (c in 0 until 3) mean[c] = samples.sumOf { it[c] } / BOUND_SAMPLES
        for (c in 0 until 3) {
            spread[c] = max(samples.maxOf { abs(it[c] - mean[c]) }, MINIMUM_SPREAD)
            bound[c] = BOUND_MARGIN * scales[c]
        }
    }

    /**
     * Where the picture stands [effectTimeUs] after the effect started, at full
     * intensity: moved to the right and up, as shares of the frame's shorter
     * side, and rolled anticlockwise, in radians.
     */
    fun at(effectTimeUs: Long): DoubleArray {
        val raw = raw(effectTimeUs.toDouble() / loopUs)
        return DoubleArray(3) { (raw[it] - mean[it]) / spread[it] * scales[it] }
    }

    /** The three channels [share] of the way through the loop, from -1 to 1. */
    private fun raw(share: Double): DoubleArray {
        val angle = 2 * PI * (share - floor(share))
        val seconds = loopUs / 1_000_000.0
        fun loop(cellsPerSecond: Double, x: Double, y: Double): Double {
            val radius = cellsPerSecond * speed * seconds / (2 * PI)
            return 2 * valueNoise(x + radius * cos(angle), y + radius * sin(angle)) - 1
        }
        return DoubleArray(3) {
            val o = OFFSETS[it]
            (loop(DRIFT_CELLS_PER_SECOND, o[0], o[1]) +
                WOBBLE_SHARE * loop(WOBBLE_CELLS_PER_SECOND, o[2], o[3])) / (1 + WOBBLE_SHARE)
        }
    }

    companion object {
        /**
         * The furthest the picture moves at full intensity: sideways and up or
         * down, as shares of the frame's shorter side, and the roll, in
         * radians (2°).
         */
        const val REACH_X = 0.03
        const val REACH_Y = 0.025
        const val ROLL_RADIANS = 2 * PI / 180

        /** Cells of noise the drift and the wobble pass each second at the default speed. */
        const val DRIFT_CELLS_PER_SECOND = 0.6
        const val WOBBLE_CELLS_PER_SECOND = 1.8

        /** The wobble's share of each channel. */
        const val WOBBLE_SHARE = 0.3

        /**
         * Where each channel's drift and wobble read the noise, picked so that
         * the three move about as much for videos of one and a half to six
         * seconds.
         */
        val OFFSETS = arrayOf(
            doubleArrayOf(61.4, 189.3, 2.1, 79.6),
            doubleArrayOf(142.4, 121.5, 166.6, 130.0),
            doubleArrayOf(174.5, 193.6, 172.4, 120.5),
        )

        /**
         * How many moments of the loop the average and the furthest point are
         * taken over, and how much [bound] is widened to cover the peaks
         * between them.
         */
        const val BOUND_SAMPLES = 256
        const val BOUND_MARGIN = 1.01

        /**
         * The least a channel is taken to move over the loop, so one that
         * barely moves is not blown up from nothing.
         */
        const val MINIMUM_SPREAD = 1e-9

        /** The loop of a sway whose window is unknown: the longest video. */
        const val DEFAULT_LOOP_US = 6_300_000L

        /** Value noise over [hash], eased with the quintic fade. */
        private fun valueNoise(x: Double, y: Double): Double {
            val ix = floor(x)
            val iy = floor(y)
            val fx = fade(x - ix)
            val fy = fade(y - iy)
            val a = hash(ix, iy)
            val b = hash(ix + 1, iy)
            val c = hash(ix, iy + 1)
            val d = hash(ix + 1, iy + 1)
            val bottom = a + (b - a) * fx
            val top = c + (d - c) * fx
            return bottom + (top - bottom) * fy
        }

        private fun fade(t: Double): Double = t * t * t * (t * (6 * t - 15) + 10)

        private fun fract(x: Double): Double = x - floor(x)

        /** Dave Hoskins' "hash without sine", 0 to 1. */
        private fun hash(x: Double, y: Double): Double {
            var a = fract(x * 0.1031)
            var b = fract(y * 0.1031)
            var c = fract(x * 0.1031)
            val d = a * (b + 33.33) + b * (c + 33.33) + c * (a + 33.33)
            a += d
            b += d
            c += d
            return fract((a + b) * c)
        }
    }
}
