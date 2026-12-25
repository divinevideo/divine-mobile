package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Black hole: the picture bends around a black hole, and a thin glowing disc of
 * gas turns around it.
 *
 * Distances are measured in radii of the hole. Each pixel samples the picture
 * further in the closer it lies to the hole, so the picture stretches into a
 * ring around it and shows upside down inside that ring. Near the hole each
 * pixel's light is followed back in 48 steps along the way the hole's pull
 * curves it, as it does around one that does not spin. That way meets the disc,
 * seen almost from its edge, up to twice: as a band in front of the hole, and
 * where the light from its far half is bent over the hole and under it. The
 * disc is white hot at its inner edge and brighter on the side that comes
 * towards the viewer.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * large the hole has grown), `centerX` and `centerY` (0–1: where it sits, as
 * shares of the width from the left and of the height from the top; the middle
 * by default), `size` (0.5–2: its size, as a share of the default), `speed`
 * (0–3: how fast the gas turns, as a share of the default; 0 holds it still)
 * and `color` (the gas's). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out. `centerPath` moves the centre along a followed object;
 * see [EffectCenter].
 */
class BlackHoleVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val center = EffectCenter.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    private val color = colorOf(params, "color", 0xFFFF8C26)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uCenter", center.at(effectTimeUs))
        shader.setFloat("uScale", scale)
        shader.setFloat("uTurn", (effectTimeUs / 1_000_000.0 * speed * RADIANS_PER_SECOND).toFloat())
        shader.setFloats("uColor", color)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.blackHole"

        /** How fast the gas turns at the default speed. */
        private const val RADIANS_PER_SECOND = 0.9

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> BlackHoleVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> BlackHoleVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/black_hole.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uCenter;
uniform float uScale;
uniform float uTurn;
uniform vec3 uColor;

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

// The disc of hot gas at `at`, seen from above, in units where light is caught
// at 1: its colour, white hot at its inner edge and dark at its outer one, and
// how much of what lies behind it hides. Its streaks turn by `turn`, and the
// side that comes towards the viewer is brighter.
vec4 gas(vec2 at, float turn, vec3 tone) {
  float r = length(at);
  float cover = smoothstep(2.5, 3.3, r) * (1.0 - smoothstep(4.0, 12.0, r));
  if (cover <= 0.0) return vec4(0.0);
  vec2 way = at / r;
  float a = turn + 2.2 * log(r);
  vec2 v = vec2(way.x * cos(a) - way.y * sin(a), way.x * sin(a) + way.y * cos(a));
  float streaks = 0.65 * noise(2.2 * v + vec2(1.7 * r, 7.0)) + 0.35 * noise(5.0 * v + vec2(4.6 * r, 1.0));
  float heat = clamp((12.0 - r) / 9.0, 0.0, 1.0);
  heat *= heat;
  heat *= (0.5 + 0.95 * streaks) * (1.0 - 0.32 * way.x);
  vec3 glow = tone * smoothstep(0.0, 0.75, heat) + (vec3(1.0) - tone) * smoothstep(0.5, 1.15, heat);
  return vec4(glow, cover * smoothstep(0.0, 0.55, heat));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float hole = 0.115 * s * uScale * uIntensity;
  vec3 base = tap(p);
  if (hole < 0.5) {
    gl_FragColor = vec4(base, 1.0);
    return;
  }
  vec2 c = vec2(uCenter.x, 1.0 - uCenter.y) * uSize;
  vec2 d = (p - c) / hole;
  float r = max(length(d), 0.001);
  // The picture behind bends around the hole: a ring where it meets itself,
  // inside it the picture upside down, and less and less further out.
  float bend = 3.0 / (r * r) * exp(-0.05 * r * r);
  float pixel = 1.0 / hole;
  vec3 color = tap(c + d * (1.0 - bend) * hole) * smoothstep(1.0, 2.2, r);
  color *= smoothstep(1.0 - pixel, 1.0 + pixel, r);
  vec3 light = vec3(0.0);
  float through = 1.0;
  if (r < 4.8) {
    // The way the light took to this pixel, followed back past the hole, whose
    // pull curves it. It meets the disc in front of the hole, and once more
    // where the far half shows bent up over the hole and under it.
    vec2 v = 2.598 * vec2(0.9903 * d.x + 0.1392 * d.y, -0.1392 * d.x + 0.9903 * d.y);
    vec3 at = vec3(v, -15.0);
    vec3 way = vec3(0.0, 0.0, 1.0);
    vec3 up = vec3(0.0, 0.9703, -0.2419);
    float spin = dot(v, v);
    float side = dot(at, up);
    float met = 0.0;
    for (int i = 0; i < 48; i++) {
      float far = length(at);
      if (far < 1.0 || met > 1.5 || (far > 15.0 && at.z > 0.0)) break;
      float pace = 0.14 * far;
      way -= 1.5 * spin * at / (far * far * far * far * far) * pace;
      vec3 next = at + way * pace;
      float beyond = dot(next, up);
      if (side * beyond < 0.0) {
        vec3 hit = mix(at, next, side / (side - beyond));
        vec4 seen = gas(vec2(hit.x, dot(hit, vec3(0.0, 0.2419, 0.9703))), uTurn, uColor);
        light += through * seen.a * seen.rgb;
        through *= 1.0 - seen.a;
        met += 1.0;
      }
      at = next;
      side = beyond;
    }
  }
  // The light caught going round and round leaves a thin ring at the edge.
  float rim = exp(-(r - 1.03) * (r - 1.03) / 0.0009);
  light += through * (uColor * 0.14 * exp(-0.8 * max(r - 1.0, 0.0)) * smoothstep(0.96, 1.1, r) + (0.5 + 0.5 * uColor) * 0.45 * rim);
  gl_FragColor = vec4(clamp(color * through + light, 0.0, 1.0), 1.0);
}
"""
    }
}
