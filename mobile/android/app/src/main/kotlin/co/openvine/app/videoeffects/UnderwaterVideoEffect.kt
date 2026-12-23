package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Underwater: the picture as if filmed under water. Red goes first, then green,
 * more of both towards the bottom, a net of light dances over the picture, soft
 * rays fall in from above, and everything sways gently.
 *
 * The net is the border between points that wander about in the cells of two
 * grids, laid over each other. The rays are noise along slanting lines,
 * strongest at the top. The sway shifts each pixel by under 1.5% of the shorter
 * side, and the picture is scaled up by up to 5% so its edges stay out of
 * sight.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * of the water shows), `depth` (0–2: how much colour the water swallows, as a
 * share of the default) and `speed` (0–3: how fast the light and the water
 * move, as a share of the default; 0 holds them still). `fadeInUs`, `fadeOutUs`
 * and `durationUs` fade its strength in and out.
 */
class UnderwaterVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val depth = numberOf(params, "depth", 1f, 0f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uDepth", depth)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.underwater"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> UnderwaterVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> UnderwaterVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/underwater.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uDepth;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash3(i).x;
  float b = hash3(i + vec2(1.0, 0.0)).x;
  float c = hash3(i + vec2(0.0, 1.0)).x;
  float d = hash3(i + vec2(1.0, 1.0)).x;
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

// How far x lies from the nearest of the points that wander about in each
// cell of the unit grid at the moment t: 0 at a point, up to about 1 on the
// net between them.
float cells(vec2 x, float t) {
  vec2 id = floor(x);
  vec2 f = x - id;
  float d = 8.0;
  for (int j = -1; j <= 1; j++) {
    for (int i = -1; i <= 1; i++) {
      vec2 g = vec2(float(i), float(j));
      vec3 h = hash3(id + g);
      vec2 o = g + 0.5 + 0.4 * sin(t * (0.7 + 0.5 * h.z) + 6.2831853 * h.xy) - f;
      d = min(d, dot(o, o));
    }
  }
  return sqrt(d);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float t = uTime;
  vec2 x = p / s;
  vec2 sway = vec2(sin(7.0 * x.y + 1.1 * t) + 0.5 * sin(15.0 * x.y - 1.7 * t + 1.0), sin(6.0 * x.x + 0.9 * t) + 0.5 * sin(13.0 * x.x + 1.4 * t + 2.0));
  vec2 c = 0.5 * uSize;
  vec2 q = c + (p - c) * (1.0 - 0.05 * k) + 0.009 * s * k * sway;
  vec3 base = tap(q);
  // Water swallows red first, then green, and more of all the deeper.
  float high = p.y / uSize.y;
  float deep = uDepth * (1.25 - 0.5 * high);
  vec3 wet = base * exp(-deep * vec3(1.15, 0.28, 0.12));
  vec3 water = mix(vec3(0.0, 0.16, 0.26), vec3(0.05, 0.5, 0.58), high);
  wet = mix(wet, water, clamp(0.36 * deep, 0.0, 0.8));
  vec2 net = x * 4.2 + 0.25 * sway;
  float web = min(cells(net, t), cells(0.8 * net.yx + 11.0, 1.2 * t));
  web = smoothstep(0.38, 0.8, web);
  web *= web;
  float level = dot(base, vec3(0.299, 0.587, 0.114));
  float fall = (p.x + 0.45 * p.y) / s;
  float rays = smoothstep(0.45, 0.95, 0.65 * noise(vec2(5.0 * fall + 0.12 * t, 0.2 * t)) + 0.35 * noise(vec2(13.0 * fall - 0.1 * t, 0.25 * t + 5.0)));
  vec3 light = vec3(0.55, 0.95, 0.9) * (web * (0.16 + 0.44 * level) * (0.5 + 0.5 * high) + 0.45 * rays * high * high);
  wet = 1.0 - (1.0 - clamp(wet, 0.0, 1.0)) * (1.0 - clamp(light, 0.0, 1.0));
  gl_FragColor = vec4(mix(base, wet, k), 1.0);
}
"""
    }
}
