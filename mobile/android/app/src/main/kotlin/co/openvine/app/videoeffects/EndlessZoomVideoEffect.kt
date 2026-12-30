package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.max

/**
 * Endless zoom: a print of the picture lies in the picture, with a print of its
 * own in it, and so on, and the eye flies into it for ever, or out of it.
 *
 * One step of the flight takes the frame onto the print in it, so a whole step
 * looks as none does. A whole number of steps fills the effect's window, so an
 * effect over the whole video ends where it began and loops without a jump.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how large
 * the print is; none leaves the picture alone), `speed` (0–3: how fast the
 * flight is, as a share of the default; 0 holds it still), `direction` (1 into
 * the print, -1 out of it), `angle` (-45–45: how far each print is turned in its
 * picture, in degrees anticlockwise) and `centerX` and `centerY`, where the print
 * lies. `durationUs` is what the steps are fitted into; see [ZoomFlight].
 * `fadeInUs` and `fadeOutUs` blend the flight with the picture, and `centerPath`
 * moves the print along a followed object; see [EffectCenter].
 */
class EndlessZoomVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val share = shareOf(intensity)

    private val flight = ZoomFlight(params)

    private val twist = (numberOf(params, "angle", 0f, -45f, 45f) * PI / 180).toFloat()

    private val center = EffectCenter.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", if (intensity > 0f) fade.at(effectTimeUs) else 0f)
        shader.setFloat("uShare", share)
        shader.setFloat("uPhase", flight.at(effectTimeUs).toFloat())
        shader.setFloat("uTwist", twist)
        // The print stays inside the picture.
        val at = center.at(effectTimeUs)
        shader.setFloats("uCenter", FloatArray(2) { at[it].coerceIn(0.5f * share, 1f - 0.5f * share) })
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.endlessZoom"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> EndlessZoomVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> EndlessZoomVideoEffect(params) }
        }

        /** How large the print is at [intensity], as a share of the frame. */
        fun shareOf(intensity: Float): Float = 0.2f + 0.4f * intensity

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/endless_zoom.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uShare;
uniform float uPhase;
uniform float uTwist;
uniform vec2 uCenter;

// q turned by the angle whose cosine and sine are a.
vec2 turned(vec2 q, vec2 a) {
  return vec2(a.x * q.x - a.y * q.y, a.y * q.x + a.x * q.y);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  vec3 plain = tap(p);
  vec2 a = vec2(cos(uTwist), sin(uTwist));
  vec2 o = vec2(uCenter.x - 0.5, 0.5 - uCenter.y) * uSize;
  // The point a step leaves where it is: x = o + share * turned(x).
  vec2 m = vec2(1.0 - uShare * a.x, uShare * a.y);
  vec2 still = vec2(m.x * o.x - m.y * o.y, m.y * o.x + m.x * o.y) / dot(m, m);
  float near0 = pow(uShare, uPhase);
  vec2 b = vec2(cos(uTwist * uPhase), sin(uTwist * uPhase));
  float rim = 0.011 * s;
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 4; i++) {
    vec2 at = i == 0 ? vec2(-0.125, -0.375) : (i == 1 ? vec2(0.375, -0.125) : (i == 2 ? vec2(0.125, 0.375) : vec2(-0.375, 0.125)));
    vec2 x = still + near0 * turned(p + at - c - still, b);
    // Off the picture: on the one it is a print in.
    for (int n = 0; n < 3; n++) {
      vec2 off = abs(x) - c;
      if (max(off.x, off.y) <= 0.0) break;
      x = o + uShare * turned(x, a);
    }
    float shade = 1.0;
    for (int n = 0; n < 7; n++) {
      vec2 y = turned(x - o, vec2(a.x, -a.y)) / uShare;
      vec2 off = abs(y) - c;
      if (max(off.x, off.y) > 0.0) {
        // The shadow the print casts on the picture it lies on.
        vec2 q = abs(y - vec2(0.0, -0.02 * s)) - c;
        float away = length(max(q, vec2(0.0)));
        shade = 1.0 - 0.5 * exp(-away / (0.05 * s));
        break;
      }
      x = y;
    }
    vec2 inside = c - abs(x);
    float edge = min(inside.x, inside.y);
    // Prints have a white border.
    vec3 seen = tap(x + c) * shade;
    sum += mix(vec3(0.97, 0.96, 0.94), seen, step(rim, edge));
  }
  gl_FragColor = vec4(mix(plain, 0.25 * sum, uIntensity), 1.0);
}
"""
    }
}

/**
 * How far into a step the endless zoom is: one step every three seconds at the
 * default `speed`, and always a whole number of steps over the effect's window,
 * at least one, so it ends where it began. Mirrors the Swift `ZoomFlight`.
 */
class ZoomFlight(params: Map<String, Any?>) {

    private val round = EffectRound(params)

    private val steps: Double

    private val outwards = ((params["direction"] as? Number)?.toDouble() ?: 1.0) < 0

    init {
        val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f).toDouble()
        steps = if (speed > 0) max(1.0, floor(speed * round.windowUs / STEP_US + 0.5)) else 0.0
    }

    /** How much of a step is behind it, 0 to 1, [effectTimeUs] after its window started. */
    fun at(effectTimeUs: Long): Double {
        val flown = steps * round.at(effectTimeUs)
        val step = flown - floor(flown)
        return if (outwards && step > 0) 1 - step else step
    }

    private companion object {
        /** How long a step takes at the default speed. */
        const val STEP_US = 3_000_000.0
    }
}
