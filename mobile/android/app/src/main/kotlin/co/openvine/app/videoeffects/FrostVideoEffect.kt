package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Frost: ice flowers grow over the picture from its edges towards the middle,
 * as on a cold window.
 *
 * The ice is thickest at the edges and ends at a ragged line that moves in as
 * it grows. Its feathers lie in the cells of two grids, each turned at random,
 * with a spine and barbs that slant off it. Under the ice the picture is
 * blurred, bent a little and whitened.
 *
 * The ice grows as an instant photo develops; see [InstantPhotoDevelopment].
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * in the ice reaches) and `developUs` (0–5 s: how long it takes to grow, at
 * most 80% of the window; 0 shows it grown). `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade its strength in and out.
 */
class FrostVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val growth = InstantPhotoDevelopment(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uGrown", growth.at(effectTimeUs))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.frost"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FrostVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FrostVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/frost.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uGrown;

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash1(i);
  float b = hash1(i + vec2(1.0, 0.0));
  float c = hash1(i + vec2(0.0, 1.0));
  float d = hash1(i + vec2(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

// How strongly a feather of ice shows at x, 0 to 1: a spine across each cell
// of the unit grid, turned at random, with barbs that slant off it.
float feathers(vec2 x) {
  vec2 id = floor(x);
  float ice = 0.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = id + vec2(float(i), float(j));
      vec3 h = hash3(g);
      vec2 d = x - g - 0.2 - 0.6 * h.xy;
      float a = 6.2831853 * h.z;
      d = vec2(d.x * cos(a) + d.y * sin(a), d.y * cos(a) - d.x * sin(a));
      float along = 1.0 - smoothstep(0.35, 1.0, length(d));
      float spine = exp(-abs(d.y) / 0.022);
      float barb = abs(fract(7.0 * (d.x - 0.9 * abs(d.y))) - 0.5);
      float comb = (1.0 - smoothstep(0.06, 0.24, barb)) * exp(-abs(d.y) / 0.2);
      ice = max(ice, along * max(spine, 0.75 * comb));
    }
  }
  return ice;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 x = p / s;
  // How far in from the edges the pixel lies, round where two of them meet.
  vec2 low = exp(-x / 0.12);
  vec2 high = exp(-(uSize - p) / (0.12 * s));
  float in0 = -0.12 * log(low.x + low.y + high.x + high.y);
  float ragged = 0.17 * (noise(4.0 * x) - 0.5) + 0.07 * (noise(13.0 * x + 5.0) - 0.5);
  // How thick the ice is here: whole at the edge, none past where it has grown.
  float thick = smoothstep(0.0, 0.22, 0.5 * k * uGrown - in0 + ragged) * min(5.0 * k * uGrown, 1.0);
  vec2 bent = x + 0.05 * vec2(noise(6.0 * x + 3.0), noise(6.0 * x + 19.0));
  float ice = max(feathers(3.6 * bent), 0.8 * feathers(8.5 * bent + 7.0));
  float grit = noise(p / max(0.006 * s, 1.5));
  vec2 slip = 0.03 * s * thick * vec2(noise(28.0 * x) - 0.5, noise(28.0 * x + 40.0) - 0.5);
  vec3 seen = tap(p + slip);
  vec3 haze = 0.25 * (tap(p + slip + vec2(0.018, 0.0) * s * thick) + tap(p + slip - vec2(0.018, 0.0) * s * thick) + tap(p + slip + vec2(0.0, 0.018) * s * thick) + tap(p + slip - vec2(0.0, 0.018) * s * thick));
  float white = thick * (0.3 + 0.55 * ice + 0.12 * grit);
  vec3 color = mix(mix(seen, haze, thick), vec3(0.88, 0.95, 1.0), clamp(white, 0.0, 0.92));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
