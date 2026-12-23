package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.sin

/**
 * 3D tilt: the picture floats as a card in front of a dark, blurred copy of
 * itself and slowly tilts back and forth, with a sheen that slides across it.
 *
 * The card is a plane that turns about its upright and its level axis, seen in
 * perspective from 2.6 times the shorter side away. Its shadow falls away from
 * the side that comes nearer. See [Tilt3dSway] for how it moves.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the card stands off and tilts) and those [Tilt3dSway] reads. `fadeInUs`,
 * `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class Tilt3dVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val sway = Tilt3dSway(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val strength = intensity * fade.at(effectTimeUs)
        shader.setFloat("uIntensity", strength)
        shader.setFloats("uTilt", sway.at(effectTimeUs, strength))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.tilt3d"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> Tilt3dVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> Tilt3dVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/tilt_3d.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uTilt;

// The picture behind the card: far out of focus and dark.
vec3 backdrop(vec2 p, vec2 size, float s) {
  vec2 c = 0.5 * size;
  vec2 q = c + 0.8 * (p - c);
  vec3 sum = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  for (int i = 0; i < 24; i++) {
    sum += tap(q + 0.13 * s * sqrt((float(i) + jitter) / 24.0) * dir);
    dir = vec2(-0.73736888 * dir.x - 0.67549029 * dir.y, 0.67549029 * dir.x - 0.73736888 * dir.y);
  }
  return sum / 24.0 * 0.5;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  // The card turns by the angles in uTilt about its upright and its level
  // axis, 2.6 shorter sides away from the eye.
  float far = 2.6 * s;
  float cy = cos(uTilt.x);
  float sy = sin(uTilt.x);
  float cx = cos(uTilt.y);
  float sx = sin(uTilt.y);
  vec3 right = vec3(cy, 0.0, -sy);
  vec3 up = vec3(sy * sx, cx, cy * sx);
  vec3 facing = vec3(sy * cx, -sx, cy * cx);
  float scale = 1.0 - 0.2 * k;
  vec3 eye = vec3(0.0, 0.0, -far);
  vec3 ray = vec3(p - c, far);
  vec3 hit = eye + ray * (far * facing.z / max(dot(ray, facing), 0.001));
  vec2 q = vec2(dot(hit, right), dot(hit, up)) / scale;
  float corner = 0.045 * s * k;
  vec2 m = abs(q) - c + corner;
  float d = length(max(m, vec2(0.0))) + min(max(m.x, m.y), 0.0) - corner;
  float cover = k <= 0.0 ? 1.0 : clamp(0.5 - d * scale, 0.0, 1.0);
  // Its shadow falls away from the side that comes nearer.
  vec2 fallen = p - c - s * k * vec2(0.09 * sy, -0.035 - 0.09 * sx);
  vec2 n = abs(fallen) - scale * c + 0.05 * s;
  float below = length(max(n, vec2(0.0))) + min(max(n.x, n.y), 0.0) - 0.05 * s;
  vec3 color = vec3(0.0);
  if (cover < 1.0) {
    color = backdrop(p, uSize, s) * (1.0 - 0.6 * (1.0 - smoothstep(-0.06 * s, 0.07 * s, below)));
  }
  vec3 card = tap(c + q);
  // A sheen slides across as the card turns.
  float sheen = (q.x + 0.5 * q.y) / s + 2.4 * sy - 1.2 * sx;
  card += k * 0.13 * exp(-sheen * sheen / 0.05);
  card *= 1.0 - k * 0.22 * clamp(0.6 * sy + sx, -0.4, 0.8);
  card += k * 0.22 * (1.0 - smoothstep(0.0, 0.006 * s, -d));
  gl_FragColor = vec4(mix(color, clamp(card, 0.0, 1.0), cover), 1.0);
}
"""
    }
}

/**
 * How far the 3D tilt's card is turned at a moment of its window: up to
 * `angle` (5-30 degrees) to the left and right and a little less up and down,
 * once around every [PERIOD_US] at a `speed` (0-3) of 1. It goes round a whole
 * number of times over its `durationUs` window, so one over the whole video
 * loops without a jump, and leans to one side without moving at a speed of 0.
 * Mirrors the Swift `Tilt3dSway`.
 */
class Tilt3dSway(params: Map<String, Any?>) {

    private val reach = ShaderVideoEffect.numberOf(params, "angle", 16f, 5f, 30f) * PI / 180

    private val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f).toDouble()

    private val windowUs: Double =
        (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
            ?.takeIf { it.isFinite() && it > 0 }
            ?: NATURAL_WINDOW_US

    /**
     * The card's turns about its upright and its level axis, in radians,
     * [effectTimeUs] after its window started, scaled by [strength].
     */
    fun at(effectTimeUs: Long, strength: Float): FloatArray {
        val phase = if (speed > 0.0) {
            val rounds = max(1.0, floor(windowUs * speed / PERIOD_US + 0.5))
            2 * PI * rounds * effectTimeUs / windowUs
        } else {
            PI / 2
        }
        return floatArrayOf(
            (strength * reach * sin(phase)).toFloat(),
            (strength * reach * 0.6 * sin(phase + 1.2)).toFloat(),
        )
    }

    companion object {
        /** How long one round takes at the default speed. */
        const val PERIOD_US = 3_200_000.0

        /** The window the rounds spread over when its length is unknown. */
        const val NATURAL_WINDOW_US = 6_400_000.0
    }
}
