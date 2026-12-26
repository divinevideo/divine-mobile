package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Mirror lake: the lower part of the picture is a lake that mirrors the rest of
 * it.
 *
 * Below the shore the picture is shown upside down, stretched if there is more
 * water than picture above it. Two layers of noise, which look larger the
 * nearer the water is, move the reflection and glint on the waves. The water is
 * a little darker and bluer than what it mirrors, darkest along the shore.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * rough the water is), `position` (0.15–0.8: how high the water stands, as a
 * share of the height) and `speed` (0–3: how fast the waves move, as a share of
 * the default; 0 holds them still). `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class MirrorLakeVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val level = numberOf(params, "position", 0.42f, 0.15f, 0.8f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uLevel", level)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.mirrorLake"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> MirrorLakeVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> MirrorLakeVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/mirror_lake.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uLevel;

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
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
  float shore = uLevel * uSize.y;
  float under = shore - p.y;
  vec3 base = tap(p);
  // How near the water lies, 0 at the far shore, and its waves, which look
  // larger and further apart the nearer they are.
  float near = clamp(under / max(shore, 1.0), 0.0, 1.0);
  float far = 1.0 / (0.12 + near);
  vec2 w = vec2(p.x / s * (0.6 + 0.5 * far), 3.2 * far);
  float wave = noise(vec2(3.0 * w.x + 0.3 * t, 4.0 * w.y + 1.3 * t)) + 0.5 * noise(vec2(7.0 * w.x - 0.4 * t, 9.0 * w.y + 1.9 * t)) - 0.75;
  float swell = (0.012 + 0.075 * near) * s * k;
  vec2 q = vec2(p.x + 0.55 * swell * wave, shore + under * min((uSize.y - shore - 0.065 * s * k) / max(shore, 1.0), 1.0) + swell * wave);
  q.y = max(q.y, shore);
  vec3 water = tap(q) * vec3(0.66, 0.8, 0.86) + vec3(0.0, 0.02, 0.035);
  water += 0.2 * smoothstep(0.32, 0.62, wave) * (0.35 + 0.65 * near) * (0.3 + water);
  water *= 1.0 - 0.35 * exp(-max(under, 0.0) / (0.012 * s));
  float wet = clamp(under + 0.5, 0.0, 1.0) * min(3.0 * k, 1.0);
  vec3 color = mix(base, min(water, vec3(1.0)), wet);
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
