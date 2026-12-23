package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Pixel dust: the picture crumbles into square grains from the right, and the
 * wind blows them away.
 *
 * A ragged front runs down the frame, which noise lets wander. Left of it the
 * picture is whole; right of it each cell of a grid falls out once a hash says
 * so, all of them within 45% of the shorter side. Four layers of grains fly
 * over the gap, each at a pace of its own, in the colours the picture has near
 * the front.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * into the picture the front reaches), `size` (0.5–2: how large the grains are,
 * as a share of the default) and `speed` (0–3: how fast they fly, as a share of
 * the default; 0 holds them still). `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class PixelDustVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.pixelDust"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> PixelDustVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> PixelDustVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/pixel_dust.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uScale;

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

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float t = uTime;
  float grain = max(0.011 * s * uScale, 2.0);
  vec2 id = floor(p / grain);
  vec2 at = (id + 0.5) * grain;
  float reach = 0.45 * s;
  // Where the picture ends: it is whole left of the front and gone reach later.
  float front = uSize.x + 0.05 * s - k * (0.62 * uSize.x + 0.05 * s);
  float ragged = 0.3 * s * k * (noise(vec2(3.0 * at.y / s, 0.35 * t)) - 0.5);
  float gone = (at.x - front - ragged) / reach + 0.35 * (noise(5.0 * at / s + vec2(-0.5 * t, 0.0)) - 0.5) * min(4.0 * k, 1.0);
  float left = step(gone, 0.6 * hash1(id + 7.0));
  vec3 color = mix(tap(p) * 0.06, mix(tap(p), tap(at), clamp(6.0 * gone + 1.0, 0.0, 1.0) * min(4.0 * k, 1.0)), left);
  // The grains blown off it, in four layers, the faster ones the denser.
  for (int j = 0; j < 4; j++) {
    float n = float(j);
    float cell = grain * (2.4 - 0.3 * n);
    vec2 q = p - vec2((0.16 + 0.07 * n) * s * t, 0.035 * s * sin(0.9 * t + 1.7 * n + 4.0 * p.x / s) + 0.02 * n * s * t);
    vec2 cid = floor(q / cell);
    vec3 h = hash3(cid + 53.0 * n);
    vec2 d = abs(q - (cid + 0.25 + 0.5 * h.xy) * cell);
    float beyond = (p.x - front - ragged) / reach;
    float dense = smoothstep(-0.05, 0.25, beyond) * (0.7 - 0.45 * clamp(beyond - 0.3, 0.0, 1.0)) * min(4.0 * k, 1.0);
    float size = 0.5 * grain * (0.95 - 0.35 * clamp(beyond, 0.0, 1.2));
    float dust = (1.0 - step(dense, h.z)) * clamp(size + 0.5 - max(d.x, d.y), 0.0, 1.0);
    color = mix(color, tap(vec2(p.x - (0.55 + 0.45 * h.x) * reach * max(beyond, 0.0), p.y - 0.06 * s * beyond)), dust);
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
