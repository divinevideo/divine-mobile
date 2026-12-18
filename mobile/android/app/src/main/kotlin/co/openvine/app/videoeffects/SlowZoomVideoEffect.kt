package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.pow

/**
 * Slow zoom: the picture zooms slowly and smoothly in or out over the
 * effect's window, a Ken Burns move, drifting towards a point if one is set.
 * Unlike the zoom blur it stays sharp, and it never shows an edge of the
 * frame.
 *
 * How far it is zoomed and where the middle of what shows lies come from
 * [SlowZoom], on the CPU; the shader only zooms the picture by that much about
 * that point.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * it zooms), `direction` (1 to zoom in, -1 to zoom out), `centerX` and
 * `centerY` (the point it zooms towards, the middle by default) and
 * `durationUs`, how long its window lasts: it zooms once over it. It moves
 * with the time since the effect started, so it is zoomed as far in the
 * preview as in the export at the same moment. `fadeInUs` and `fadeOutUs`
 * fade it in and out, zoom and all; see [EffectFade].
 * `centerPath` moves the centre along a followed object; see [EffectCenter].
 */
class SlowZoomVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val windowUs = (params[EffectFade.DURATION_PARAM] as? Number)?.toLong() ?: 0L

    private val center = EffectCenter.of(params)

    private val zoom = center.at(0L).let { (x, y) ->
        SlowZoom(directionOf(params) > 0f, x.toDouble(), y.toDouble())
    }

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val strength = (intensity * fade.at(effectTimeUs)).toDouble()
        val (x, y) = center.at(effectTimeUs)
        val at = zoom.at(
            SlowZoom.progressOf(effectTimeUs, windowUs),
            strength,
            x.toDouble(),
            y.toDouble(),
        )
        shader.setFloat("uZoom", at[0].toFloat())
        shader.setFloats("uFocus", floatArrayOf(at[1].toFloat(), at[2].toFloat()))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.slowZoom"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> SlowZoomVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> SlowZoomVideoEffect(params) }
        }

        // `uFocus` is the middle of what shows, as shares of the width from
        // the left and of the height from the top.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uZoom;
uniform vec2 uFocus;

void main() {
  vec2 p = vTexCoord * uSize;
  vec2 c = vec2(uFocus.x, 1.0 - uFocus.y) * uSize;
  gl_FragColor = vec4(tap(c + (p - 0.5 * uSize) / uZoom), 1.0);
}
"""
    }
}

/**
 * How far the slow zoom has zoomed the picture in, and where the middle of
 * what shows lies, at each moment of its window. Mirrors the Swift `SlowZoom`
 * and the Dart one, which the picker tile zooms with.
 *
 * Over its window the picture zooms once, smoothly, towards [centerX] and
 * [centerY], shares of the frame's width from its left edge and of its height
 * from its top edge: a Ken Burns move. It starts and ends without a jolt (the
 * progress is eased with a smoothstep), and it zooms by the same factor in
 * each moment, as a camera's zoom does, so it never seems to speed up as it
 * closes in. The middle of what shows drifts in a straight line from the
 * middle of the frame towards the point, which is pulled in from the edges by
 * just enough that the zoomed picture still covers the frame: since the zoom
 * grows faster than the drift early on, no edge of the frame shows at any
 * moment in between either. Zoomed out ([zoomIn] `false`) it plays the same
 * move backwards.
 */
class SlowZoom(
    private val zoomIn: Boolean,
    private val centerX: Double,
    private val centerY: Double,
) {

    /**
     * How far the picture is zoomed in, 1 or more, and the middle of what
     * shows, as shares of the frame's width from its left edge and of its
     * height from its top edge, [progress] of the way through the move at
     * [strength], from 0 to 1: how far it zooms grows with it, up to [REACH].
     * It zooms towards [x] and [y], the point it was made with unless a
     * followed object has moved it.
     */
    fun at(
        progress: Double,
        strength: Double,
        x: Double = centerX,
        y: Double = centerY,
    ): DoubleArray {
        val p = progress.coerceIn(0.0, 1.0)
        val eased = p * p * (3 - 2 * p)
        val share = if (zoomIn) eased else 1 - eased
        val furthest = 1 + REACH * strength.coerceIn(0.0, 1.0)
        val half = 0.5 / furthest
        return doubleArrayOf(
            furthest.pow(share),
            0.5 + share * (x.coerceIn(half, 1 - half) - 0.5),
            0.5 + share * (y.coerceIn(half, 1 - half) - 0.5),
        )
    }

    companion object {
        /**
         * How far the picture is zoomed in at the end of the move at full
         * strength, beyond its own size: 40%, so 28% at the default intensity.
         */
        const val REACH = 0.4

        /** The window of a zoom whose window is unknown: the longest video. */
        const val DEFAULT_WINDOW_US = 6_300_000L

        /**
         * How far through a window [windowUs] long the move is [effectTimeUs]
         * into it, from 0 to 1; a window of zero or less lasts
         * [DEFAULT_WINDOW_US].
         */
        fun progressOf(effectTimeUs: Long, windowUs: Long): Double {
            val window = if (windowUs > 0L) windowUs else DEFAULT_WINDOW_US
            return (effectTimeUs.toDouble() / window).coerceIn(0.0, 1.0)
        }
    }
}
