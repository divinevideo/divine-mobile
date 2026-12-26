package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Broken screen: the picture on a display that was dropped. Black ink leaks out
 * where it was hit, with a violet and blue rim, cracks run out from there and
 * shift the picture along them, columns next to it are stuck at one colour, and
 * a band of rows has lost the order of its colours.
 *
 * The leak is a disc whose edge three layers of noise fray. The nine cracks
 * each leave in their own direction and bend along noise as they go, thinning
 * out. Which columns are stuck depends only on their place, so nothing moves.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the damage shows and how large the leak is), `centerX` and `centerY`
 * (0–1: where it was hit, as shares of the width from the left and of the
 * height from the top; the middle by default), `size` (0.5–2: how far the
 * damage reaches, as a share of the default) and `density` (0–2: how many
 * columns are stuck, as a share of the default). `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade its strength in and out. `centerPath` moves the centre
 * along a followed object; see [EffectCenter].
 */
class BrokenScreenVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val center = EffectCenter.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val density = numberOf(params, "density", 1f, 0f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uCenter", center.at(effectTimeUs))
        shader.setFloat("uScale", scale)
        shader.setFloat("uDensity", density)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.brokenScreen"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> BrokenScreenVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> BrokenScreenVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/broken_screen.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uCenter;
uniform float uScale;
uniform float uDensity;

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

// The colour a dead column of the display is stuck at, picked by `h`.
vec3 stuck(float h) {
  vec3 c = vec3(1.0, 0.1, 0.75);
  c = mix(c, vec3(0.15, 1.0, 0.3), step(0.28, h));
  c = mix(c, vec3(0.1, 0.85, 1.0), step(0.5, h));
  c = mix(c, vec3(0.95), step(0.72, h));
  return mix(c, vec3(0.02), step(0.86, h));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = vec2(uCenter.x, 1.0 - uCenter.y) * uSize;
  vec2 d = p - c;
  float r = length(d);
  vec2 q = p;
  // Cracks run out from where it was hit, each a jagged line that shifts the
  // picture on one side of it a little.
  float crack = 0.0;
  float glint = 0.0;
  for (int i = 0; i < 9; i++) {
    float n = float(i);
    vec3 h = hash3(vec2(n, 41.0));
    float angle = 6.2831853 * (n + 0.8 * h.x) / 9.0;
    vec2 way = vec2(cos(angle), sin(angle));
    float along = dot(d, way);
    float reach = s * uScale * (0.45 + 0.75 * h.y);
    if (along <= 0.0 || along >= reach) continue;
    float bend = 0.1 * s * (noise(vec2(along / (0.11 * s), 7.0 * n)) - 0.5) + 0.02 * s * (noise(vec2(along / (0.025 * s), 7.0 * n + 3.0)) - 0.5);
    float across = d.x * way.y - d.y * way.x + bend * smoothstep(0.0, 0.15 * s, along);
    float fade = 1.0 - along / reach;
    float w = max(0.7, 0.0022 * s);
    crack = max(crack, fade * (1.0 - smoothstep(w, w + 1.0, abs(across))));
    glint = max(glint, fade * (1.0 - smoothstep(w, w + 1.0, abs(across - 2.0 * w))));
    q += way.yx * vec2(1.0, -1.0) * (0.012 * s * k * fade * exp(-abs(across) / (0.03 * s)) * sign(across));
  }
  vec3 color = tap(q);
  // A band of rows that lost its colours' order.
  float row = (p.y - c.y - 0.06 * s * uScale) / (0.055 * s * uScale);
  color = mix(color, color.brg * 0.75 + vec3(0.05, 0.0, 0.1), k * step(abs(row), 1.0));
  // Dead columns, thickest around the blot.
  float w = max(1.0, 0.0045 * s);
  float column = floor(p.x / w);
  vec3 h = hash3(vec2(column, 5.0));
  vec3 g = hash3(vec2(column, 23.0));
  float near = exp(-abs((column + 0.5) * w - c.x) / (0.12 * s * uScale));
  float dead = step(1.0 - uDensity * (0.02 + 0.3 * near), h.x);
  float whole = step(0.45, g.x);
  float upward = step(0.5, g.y);
  float side = mix(1.0 - step(0.0, d.y), step(0.0, d.y), upward);
  float lit = dead * max(whole, side) * (0.6 + 0.4 * g.z);
  color = mix(color, stuck(h.y), k * lit);
  color = mix(color, vec3(0.05), 0.75 * k * crack);
  color = mix(color, vec3(0.95), 0.6 * k * glint);
  // The leaked ink: black, with a violet rim where it thins out.
  float ragged = 0.6 * noise(d / (0.09 * s * uScale) + 9.0) + 0.3 * noise(d / (0.035 * s * uScale)) + 0.1 * noise(d / (0.012 * s));
  float size = 0.17 * s * uScale * k;
  float edge = r - size * (0.55 + 0.95 * ragged);
  float rim = exp(-max(edge, 0.0) / (0.022 * s * uScale));
  color = mix(color, mix(vec3(0.32, 0.08, 0.6), vec3(0.1, 0.35, 0.95), smoothstep(0.35, 0.75, rim)), 0.75 * k * rim);
  color = mix(color, vec3(0.012, 0.01, 0.018), clamp(k * 20.0, 0.0, 1.0) * (1.0 - smoothstep(-0.008 * s, 0.002 * s, edge)));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
