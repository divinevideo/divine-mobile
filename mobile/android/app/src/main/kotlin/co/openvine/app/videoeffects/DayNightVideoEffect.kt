package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.floor

/**
 * Day and night: the light over the picture goes once round the day over the
 * effect's window, from noon through a warm evening into a blue night with a
 * moon and stars, and back through a rosy morning to noon, so a video that
 * loops goes on without a jump.
 *
 * Stars only show in the upper part, and only where the picture is smooth, so
 * they lie in a sky rather than over a face.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the light changes the picture) and `durationUs`, the window the day
 * goes round in; see [EffectRound]. `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class DayNightVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val round = EffectRound(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uPhase", round.at(effectTimeUs).toFloat())
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.dayNight"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> DayNightVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> DayNightVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/day_night.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uPhase;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

vec3 screen(vec3 a, vec3 b) {
  return 1.0 - (1.0 - clamp(a, 0.0, 1.0)) * (1.0 - clamp(b, 0.0, 1.0));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 uv = p / uSize;
  float turn = 6.2831853 * uPhase;
  float high = cos(turn);
  float side = sin(turn) > 0.0 ? 0.0 : 1.0;
  float night = 1.0 - smoothstep(-0.55, 0.12, high);
  float low = exp(-high * high / 0.13);
  vec3 plain = tap(p);

  // How much the picture changes close to the pixel.
  float rough = 0.0;
  float grey = luma(plain);
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 8; i++) {
    rough = max(rough, abs(luma(tap(p + 0.02 * s * dir)) - grey));
    dir = vec2(dir.x * 0.70710678 - dir.y * 0.70710678, dir.x * 0.70710678 + dir.y * 0.70710678);
  }

  // The low sun: warm light that comes in from its side, long and soft.
  vec3 warm = side < 0.5 ? vec3(1.16, 0.84, 0.56) : vec3(1.13, 0.88, 0.78);
  vec3 glow = side < 0.5 ? vec3(1.0, 0.46, 0.13) : vec3(1.0, 0.55, 0.42);
  vec3 lit = plain * mix(vec3(1.0), warm, 0.9 * low);
  lit = mix(lit, lit * lit * (3.0 - 2.0 * lit), 0.35 * low);
  vec2 sun = vec2(mix(-0.04, 1.04, side) * uSize.x, (0.6 + 0.35 * high) * uSize.y);
  float away = length((p - sun) / s);
  lit = screen(lit, glow * low * (0.62 * exp(-2.1 * away) + 0.2 * exp(-0.8 * away)));

  // The night: dark, blue and less coloured, lighter where the moon shines.
  vec3 dim = mix(plain, vec3(grey), 0.55);
  dim = pow(dim, vec3(1.25)) * vec3(0.17, 0.27, 0.52);

  // The moon goes over the sky in an arc while the sun is down.
  float across = clamp((uPhase - 0.27) / 0.46, 0.0, 1.0);
  vec2 moon = vec2(mix(0.98, 0.02, across), 0.7 + 0.72 * across * (1.0 - across)) * uSize;
  vec2 d = (p - moon) / (0.062 * s);
  float r = length(d);
  float disc = clamp((1.0 - r) * 0.062 * s + 0.5, 0.0, 1.0);
  float seas = 0.13 * exp(-5.0 * dot(d - vec2(-0.3, 0.25), d - vec2(-0.3, 0.25))) + 0.1 * exp(-8.0 * dot(d - vec2(0.32, -0.1), d - vec2(0.32, -0.1))) + 0.09 * exp(-9.0 * dot(d - vec2(-0.1, -0.45), d - vec2(-0.1, -0.45)));
  float up = smoothstep(0.55, 0.95, night);
  dim += vec3(0.1, 0.15, 0.24) * exp(-0.16 * r) * up;

  // Stars, one to a cell of two grids at most, that twinkle gently.
  float sky = smoothstep(0.66, 0.9, uv.y) * (1.0 - smoothstep(0.05, 0.13, rough)) * smoothstep(0.6, 1.0, night);
  float stars = 0.0;
  for (int i = 0; i < 2; i++) {
    float n = float(i);
    vec2 g = p / ((0.055 + 0.05 * n) * s) + 13.7 * n;
    vec3 h = hash3(floor(g) + 7.0 + 31.0 * n);
    vec2 off = (fract(g) - 0.2 - 0.6 * h.xy) * (0.055 + 0.05 * n) * s;
    float size = max(0.0016 + 0.0022 * h.z * h.z, 0.7 / s) * s;
    float twinkle = 0.75 + 0.25 * sin(turn * floor(5.0 + 6.0 * h.x) + 40.0 * h.y);
    stars += step(0.45, h.z) * twinkle * exp(-dot(off, off) / (size * size));
  }
  dim = screen(dim, vec3(0.92, 0.95, 1.0) * stars * sky);
  dim = mix(dim, vec3(0.98, 0.96, 0.88) * (1.0 - seas) * (1.0 - 0.12 * r * r), disc * up);

  vec3 color = mix(lit, dim, night);
  gl_FragColor = vec4(mix(plain, clamp(color, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}

/**
 * How far round an effect is that goes once round over its window, so it ends
 * where it began and a video that loops goes on without a jump. Mirrors the
 * Swift `EffectRound`.
 */
class EffectRound(params: Map<String, Any?>) {

    /** How long the round takes, in microseconds: `durationUs` of the params. */
    val windowUs: Double =
        (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
            ?.takeIf { it.isFinite() && it > 0 } ?: NATURAL_WINDOW_US

    /** How far round it is, 0 to 1, [effectTimeUs] after its window started. */
    fun at(effectTimeUs: Long): Double {
        val passed = effectTimeUs / windowUs
        return passed - floor(passed)
    }

    companion object {
        /** The round's length when the window's is unknown. */
        const val NATURAL_WINDOW_US = 6_300_000.0
    }
}
