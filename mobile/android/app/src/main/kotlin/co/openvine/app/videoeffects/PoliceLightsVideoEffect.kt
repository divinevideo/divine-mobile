package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Police lights: red and blue light washes in from the left and the right
 * edge of the slightly dimmed picture in turn.
 *
 * Each light sits just beyond its edge, a little above the middle, and lights
 * the picture with a broad glow and a brighter core, more where the picture
 * is bright. The strikes take turns, the first the left light: each lights
 * its side up and lets it go dark again, one flash; see [PoliceLightsPulses].
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how dim
 * the picture gets and how bright the lights are), `color` and `color2` (the
 * left light's and the right light's colour, as ARGB integers), `size`
 * (0.5–2: how far the lights reach, as a share of the default) and
 * `strikesUs`, when it strikes, in microseconds after the effect's start. The
 * Dart side times the strikes, on the beat or every half second, within three
 * flashes a second together with the video's other flashes, so this draws
 * them as they come. `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class PoliceLightsVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val strikesUs = LightningStrikes.strikesOf(params)

    private val left = colorOf(params, "color", DEFAULT_LEFT)

    private val right = colorOf(params, "color2", DEFAULT_RIGHT)

    private val spread = numberOf(params, "size", 1f, 0.5f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uPulse", PoliceLightsPulses.at(strikesUs, effectTimeUs))
        shader.setFloats("uLeft", left)
        shader.setFloats("uRight", right)
        shader.setFloat("uSpread", spread)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.policeLights"

        /** The lights' colours unless the user picks others, as ARGB integers. */
        private const val DEFAULT_LEFT = 0xFFFF1F1F
        private const val DEFAULT_RIGHT = 0xFF1F4FFF

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> PoliceLightsVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> PoliceLightsVideoEffect(params) }
        }

        // `q` is a pixel's distance from a light's centre in shares of the
        // light's reach, which grows with the frame's width and height.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uPulse;
uniform vec3 uLeft;
uniform vec3 uRight;
uniform float uSpread;

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 base = tap(p);
  vec2 reach = vec2(0.5, 0.55) * uSize * uSpread;
  float y = (p.y - 0.62 * uSize.y) / reach.y;
  vec2 qLeft = vec2((p.x + 0.1 * uSize.x) / reach.x, y);
  vec2 qRight = vec2((1.1 * uSize.x - p.x) / reach.x, y);
  float left = dot(qLeft, qLeft);
  float right = dot(qRight, qRight);
  vec3 light = uPulse.x * (0.8 * exp(-left) + 0.7 * exp(-5.0 * left)) * uLeft;
  light += uPulse.y * (0.8 * exp(-right) + 0.7 * exp(-5.0 * right)) * uRight;
  vec3 lit = base * (1.0 - 0.3 * uIntensity) + uIntensity * light * (0.4 + 0.8 * base);
  gl_FragColor = vec4(clamp(lit, 0.0, 1.0), 1.0);
}
"""
    }
}

/**
 * How far the police lights are lit at a moment. Mirrors the Swift
 * `PoliceLightsPulses`.
 *
 * The strikes take turns: the first, the third and so on light the left
 * light, the others the right one. Each lights its side up over [RISE_US],
 * holds it until [FALL_AT_US] after the strike, and lets it go dark over
 * [FALL_US], eased in and out, so it flashes once and is dark again long
 * before its side's next strike, at least two thirds of a second later. The
 * other side may light up while it is still going dark. Before the first
 * strike both are dark.
 */
object PoliceLightsPulses {
    /** How long a light takes to come on. */
    const val RISE_US = 50_000L

    /** When after its strike a light starts to go dark. */
    const val FALL_AT_US = 150_000L

    /** How long a light takes to go dark. */
    const val FALL_US = 250_000L

    /** How far a light that struck [sinceUs] ago is lit, from 0 to 1. */
    fun lit(sinceUs: Long): Float {
        if (sinceUs < 0) return 0f
        val rise = ease(sinceUs.toFloat() / RISE_US)
        val fall = 1f - ease((sinceUs - FALL_AT_US).toFloat() / FALL_US)
        return rise * fall
    }

    /**
     * How far the left light and the right one are lit [effectTimeUs] after
     * the effect started, struck at [strikesUs]: the latest strike and the
     * one before it, which may still be going dark on the other side.
     */
    fun at(strikesUs: LongArray, effectTimeUs: Long): FloatArray {
        val pulse = FloatArray(2)
        val index = LightningStrikes.indexAt(strikesUs, effectTimeUs)
        for (k in maxOf(0, index - 1)..index) {
            pulse[k % 2] = maxOf(pulse[k % 2], lit(effectTimeUs - strikesUs[k]))
        }
        return pulse
    }

    private fun ease(x: Float): Float {
        val c = x.coerceIn(0f, 1f)
        return c * c * (3f - 2f * c)
    }
}
