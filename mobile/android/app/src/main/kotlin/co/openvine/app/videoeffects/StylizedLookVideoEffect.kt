package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * The cyberpunk and vaporwave looks: a colour grade with a glow, which the
 * lookup tables of [LookVideoEffect] cannot hold.
 *
 * Each look grades every colour by its brightness: it sets the black and
 * white points and the contrast, keeps part of the colour, tints it from a
 * ramp of three colours running from the shadows to the highlights and
 * saturates or mutes the result, all without moving its brightness, then maps
 * it between a floor and a ceiling. A soft glow spreads from the brightest
 * parts on top.
 *
 * Cyberpunk: deep blacks and high contrast, teal shadows, violet mids and hot
 * pink highlights, vivid, with a strong pink glow round the lights. Vaporwave:
 * lifted lavender blacks and low contrast, lavender shadows, pink mids and
 * turquoise highlights, muted to pastel, with a wide, faint haze.
 *
 * The glow sums 32 taps spread over a disc on a golden-angle spiral, each
 * counted by how far it is above the look's glow threshold and less towards
 * the edge of the disc. The spiral is turned by a fixed noise per pixel, so a
 * small light spreads into a soft, slightly grainy halo rather than a ring of
 * copies; the noise depends only on the position, so it holds still. Nothing
 * in it moves, so it does not flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * much of the look is mixed over the picture) and the `fadeInUs`,
 * `fadeOutUs` and `durationUs` that fade its strength in and out.
 */
class StylizedLookVideoEffect(private val style: Style, params: Map<String, Any?>) :
    ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uStyle", style.shaderValue)
    }

    /**
     * Each look, under the id the Dart `CustomVideoEffect` names, and the
     * value the shader tells it apart by.
     */
    enum class Style(val id: String, val shaderValue: Float) {
        CYBERPUNK("divine.cyberpunk", 0f),
        VAPORWAVE("divine.vaporwave", 1f),
    }

    companion object {
        /** Registers every look, each under its own id, for exports and for the editor preview. */
        fun register() {
            for (style in Style.values()) {
                CustomVideoEffects.register(style.id) { params -> StylizedLookVideoEffect(style, params) }
                VideoFrameEffects.register(style.id) { params -> StylizedLookVideoEffect(style, params) }
            }
        }

        // The picker tile's `shaders/stylized_look.frag`, line for line.
        // `pick` takes the cyberpunk value at style 0 and the vaporwave value
        // at style 1. `p` is in pixels with y up, from the bottom left; `s`
        // is the shorter side.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uStyle;

const float kTurnCos = -0.7373688;
const float kTurnSin = 0.6754903;

float luma(vec3 c) {
  return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

float pick(float a, float b) {
  return mix(a, b, uStyle);
}

vec3 pick3(vec3 a, vec3 b) {
  return mix(a, b, uStyle);
}

vec3 grade(vec3 c) {
  float black = pick(0.07, 0.0);
  float white = pick(0.95, 1.0);
  vec3 x = clamp((c - black) / (white - black), 0.0, 1.0);
  x = clamp(mix(x, x * x * (3.0 - 2.0 * x), pick(0.6, -0.4)), 0.0, 1.0);
  float y = luma(x);
  vec3 tint = mix(
    mix(pick3(vec3(0.0, 0.65, 0.9), vec3(0.55, 0.35, 0.95)),
        pick3(vec3(0.4, 0.3, 1.0), vec3(1.0, 0.5, 0.8)),
        smoothstep(pick(0.2, 0.1), pick(0.5, 0.4), y)),
    pick3(vec3(1.0, 0.2, 0.7), vec3(0.35, 0.95, 0.95)),
    smoothstep(0.5, 0.85, y));
  float tinted = smoothstep(0.0, 0.08, y) * (1.0 - 0.5 * smoothstep(0.85, 1.0, y));
  vec3 toned = mix(vec3(y), x, pick(0.8, 0.55)) +
    (tint - luma(tint)) * (pick(0.5, 0.65) * tinted);
  vec3 vivid = clamp(vec3(y) + (toned - y) * pick(1.35, 0.85), 0.0, 1.0);
  return mix(pick3(vec3(0.0, 0.0, 0.015), vec3(0.17, 0.11, 0.25)),
             pick3(vec3(1.0), vec3(0.94, 0.96, 0.98)),
             vivid);
}

vec3 glowAt(vec2 p, float radius, float threshold) {
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  float angle = 6.2831853 * jitter;
  vec2 dir = vec2(cos(angle), sin(angle));
  vec3 sum = vec3(0.0);
  for (int i = 0; i < 32; i++) {
    float t = (float(i) + 0.5) / 32.0;
    vec3 c = tap(p + dir * (radius * sqrt(t)));
    sum += c * (smoothstep(threshold, 1.0, luma(c)) * (1.0 - t));
    dir = vec2(dir.x * kTurnCos - dir.y * kTurnSin, dir.x * kTurnSin + dir.y * kTurnCos);
  }
  return sum / 16.0;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec3 base = tap(p);
  vec3 graded = grade(base);
  vec3 light = glowAt(p, pick(0.035, 0.06) * s, pick(0.75, 0.55));
  vec3 glowTint = pick3(vec3(1.0, 0.3, 0.85), vec3(0.92, 0.88, 1.0));
  vec3 glow = mix(light, glowTint * (luma(light) / luma(glowTint)), 0.5) * pick(0.75, 0.45);
  vec3 look = 1.0 - (1.0 - graded) * (1.0 - clamp(glow, 0.0, 1.0));
  gl_FragColor = vec4(mix(base, look, uIntensity), 1.0);
}
"""
    }
}
