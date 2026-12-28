package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Ghosts: see-through ghosts drift over the picture, which wobbles behind
 * them, and turns a little colder and darker.
 *
 * They drift in three layers from far to near, bob, lean into their way,
 * blink, and fade in and out as they go.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * many ghosts there are), `size` (0.5–2: how large they are, as a share of the
 * default) and `speed` (0–3: how fast they drift, as a share of the default).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class GhostsVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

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
        const val ID = "divine.ghosts"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> GhostsVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> GhostsVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/ghosts.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uScale;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

// Distance to two upright eyes around q, below zero outside them, open as far
// as `shut` says: 1 all the way.
float eyes(vec2 q, float shut) {
  vec2 d = vec2(abs(q.x) - 0.17, q.y) + 0.0001;
  vec2 r = vec2(0.082, 0.125 * shut);
  float k = length(d / r);
  return k * (1.0 - k) / length(d / (r * r));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec3 plain = tap(p);
  // The air turns a little colder and darker.
  float grey = dot(plain, vec3(0.299, 0.587, 0.114));
  vec3 color = mix(plain, mix(plain, vec3(grey), 0.4) * vec3(0.74, 0.8, 0.95), 0.6 * min(2.0 * k, 1.0));
  float t = uTime;
  for (int n = 0; n < 3; n++) {
    float l = float(n);
    float wide = (0.105 + 0.05 * l) * uScale * s;
    vec2 cell = vec2(4.3, 4.4) * wide;
    float way = n == 1 ? -1.0 : 1.0;
    float row = floor(p.y / cell.y + 0.33 * l);
    vec3 r0 = hash3(vec2(row + 3.0, 19.0 * l));
    float gone = way * t * (0.055 + 0.03 * l) * (0.8 + 0.4 * r0.x) * s / cell.x + 7.0 * r0.y;
    float col = floor(p.x / cell.x - gone);
    vec3 h = hash3(vec2(col + 5.0, row + 31.0 * l));
    vec3 e = hash3(vec2(row + 11.0, col + 47.0 * l));
    if (h.z > 0.25 + 0.75 * k || k <= 0.0) continue;
    float bob = 1.1 * t + 6.2831853 * h.x;
    vec2 at = vec2((col + 0.5 + gone + 0.2 * (h.y - 0.5)) * cell.x, (row + 0.5 - 0.33 * l + 0.2 * (e.x - 0.5)) * cell.y + 0.3 * wide * sin(bob));
    float lean = way * (0.16 + 0.07 * sin(0.8 * bob)) * -1.0;
    vec2 d = (p - at) / wide;
    vec2 q = vec2(cos(lean) * d.x + sin(lean) * d.y, cos(lean) * d.y - sin(lean) * d.x);
    // The sheet trails behind and its hem flutters.
    float low = max(0.15 - q.y, 0.0);
    q.x += way * 0.16 * low * low + 0.05 * low * sin(2.6 * t + 3.0 * q.y + 6.0 * h.y);
    float hem = -1.12 + 0.11 * sin(7.2 * q.x + 2.4 * t + 9.0 * h.x) + 0.05 * sin(13.0 * q.x - 1.7 * t);
    float broad = 0.62 + 0.1 * low;
    float body = q.y > 0.15 ? length((q - vec2(0.0, 0.15)) / vec2(1.0, 1.08)) - 0.62 : abs(q.x) - broad;
    body = max(body, hem - q.y);
    if (body > 0.35) continue;
    float soft = 1.5 / wide + 0.012;
    float in0 = 1.0 - smoothstep(-soft, soft, body);
    float fade = 0.5 + 0.5 * sin(0.42 * t + 6.2831853 * e.y);
    fade = (0.42 + 0.58 * smoothstep(0.1, 0.7, fade)) * smoothstep(0.0, 0.25, k);
    float rim = exp(body / 0.16);
    float folds = 0.5 + 0.5 * sin(9.0 * q.x + 1.5 * sin(2.0 * q.y + t) + 5.0 * h.y);
    float fall = smoothstep(-1.15, 0.2, q.y);
    float veil = (0.4 + 0.42 * rim + 0.1 * folds * (1.0 - fall)) * (0.55 + 0.45 * fall);
    vec3 behind = tap(p + 0.12 * wide * rim * normalize(d + 0.001)) * vec3(0.84, 0.92, 1.0);
    vec3 sheet = mix(vec3(0.72, 0.85, 1.0), vec3(0.97, 0.99, 1.0), clamp(0.4 + 0.5 * q.y + 0.3 * rim, 0.0, 1.0));
    vec3 ghost = mix(behind, sheet, clamp(veil, 0.0, 1.0));
    color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - vec3(0.55, 0.75, 1.0) * 0.3 * fade * exp(-max(body, 0.0) / 0.1) * (1.0 - in0));
    color = mix(color, ghost, in0 * fade);
    // The face, turned the way it drifts.
    vec2 f = q - vec2(way * 0.12, 0.2);
    float blink = 1.0 - 0.84 * smoothstep(0.96, 0.985, sin(0.9 * t + 20.0 * e.z));
    float look = eyes(f, blink);
    float mouth = (1.0 - length((f + vec2(0.0, 0.27)) / vec2(0.085, 0.11 + 0.03 * sin(1.7 * bob)))) * 0.085;
    float ink = max(clamp(look / soft + 0.5, 0.0, 1.0), clamp(mouth / soft + 0.5, 0.0, 1.0));
    color = mix(color, vec3(0.05, 0.07, 0.15), 0.86 * ink * fade);
    vec2 g = vec2(abs(f.x) - 0.17, f.y) - vec2(0.02, 0.045);
    color = mix(color, vec3(1.0), 0.85 * fade * step(0.5, blink) * (1.0 - smoothstep(0.014, 0.03, length(g))));
  }
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
    }
}
