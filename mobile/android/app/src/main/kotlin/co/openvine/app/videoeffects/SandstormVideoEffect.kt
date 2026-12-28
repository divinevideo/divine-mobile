package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Sandstorm: sand blows across the picture in gusts and swallows what lies
 * furthest away.
 *
 * Four layers of noise, each finer and faster than the one before, make the
 * veils, which gusts thicken and thin over a few seconds. They hang heavier the
 * higher in the frame, where a landscape is further off. Grains streak by in
 * three sheets on top. The sand is as bright as the light of the scene, which
 * five spots of the picture tell, so it does not glow in the dark.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * thick the storm is), `speed` (0–3: how fast it blows, as a share of the
 * default; 0 holds it still), `direction` (-1 to blow to the left) and `color`
 * (the sand's). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
 * and out.
 */
class SandstormVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val color = colorOf(params, "color", 0xFFD19E5C)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    private val direction = directionOf(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed * direction).toFloat())
        shader.setFloats("uColor", color)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.sandstorm"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> SandstormVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> SandstormVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/sandstorm.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform vec3 uColor;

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

float bright(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 x = p / s;
  float k = uIntensity;
  float t = uTime;
  // Gusts come and go over a few seconds.
  float gust = 0.55 + 0.7 * noise(vec2(0.6 * t, 3.0));
  // Veils of sand, each finer and faster than the one before.
  float lean = x.y + 0.12 * x.x;
  float low = noise(vec2(1.2 * x.x - 0.9 * t, 2.3 * lean));
  float mid = noise(vec2(2.9 * x.x - 2.4 * t + 1.5 * lean, 6.1 * lean + 0.7 * low + 11.0));
  float dust = noise(vec2(7.0 * x.x - 4.6 * t - 3.0 * lean, 15.0 * lean + 0.8 * mid + 23.0));
  float fine = noise(vec2(4.0 * x.x - 7.0 * t, 60.0 * lean + 1.5 * mid));
  float veil = 0.42 * low + 0.29 * mid + 0.17 * dust + 0.12 * fine;
  // Hot air bends what lies behind it.
  vec3 color = tap(p + 0.006 * s * k * vec2(mid - 0.5, fine - 0.5));
  // Sand is as bright as the light the scene has.
  float day = 0.2 * (bright(tap(0.5 * uSize)) + bright(tap(vec2(0.2, 0.75) * uSize)) + bright(tap(vec2(0.8, 0.75) * uSize)) + bright(tap(vec2(0.25, 0.3) * uSize)) + bright(tap(vec2(0.75, 0.3) * uSize)));
  vec3 sand = uColor * (0.38 + 0.68 * day);
  // What is further off, higher in the frame, sinks deeper into it.
  float height = p.y / uSize.y;
  float thick = smoothstep(0.22, 0.78, veil);
  float haze = k * (0.14 + 0.36 * height + gust * (0.95 * thick - 0.08));
  color *= mix(vec3(1.0), uColor * 1.12, 0.6 * k);
  color = mix(color, sand * (0.74 + 0.36 * thick + 0.12 * fine), clamp(haze, 0.0, 0.92));
  // Grains in three sheets, streaked by their speed.
  for (int n = 0; n < 3; n++) {
    float layer = float(n);
    float cell = 0.014 + 0.013 * layer;
    vec2 q = vec2(x.x - (1.5 + 0.7 * layer) * t, x.y + 0.05 * layer * x.x + 0.02 * low);
    vec2 g = vec2(q.x / (3.4 * cell), q.y / cell + 19.0 * layer);
    g.x += 0.61 * floor(g.y);
    vec2 id = floor(g);
    vec3 h = hash3(id + 51.0 * layer);
    vec2 d = g - id - vec2(0.5, 0.25 + 0.5 * h.y);
    float grain = (1.0 - smoothstep(0.05, 0.2 + 0.25 * h.z, abs(d.x))) * (1.0 - smoothstep(0.03, 0.13, abs(d.y) * (1.1 - 0.2 * layer)));
    grain *= step(h.x, k * gust * (0.62 - 0.1 * layer)) * (0.35 + 0.5 * h.z);
    color = mix(color, sand * (0.75 + 0.75 * h.z), grain * min(4.0 * k, 1.0));
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
