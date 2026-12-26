package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Blueprint: the picture drawn as an architectural blueprint, its outlines in
 * thin white and pale cyan lines on deep Prussian-blue paper, over a faint
 * grid.
 *
 * The outlines follow where the brightness changes sharply, found with a
 * Sobel filter whose taps stay about the same share of the frame at every
 * resolution; the strongest ones draw white, fainter ones pale cyan. Behind
 * them a faint grid of fine lines, every fifth one a little brighter, is
 * centred on the frame and measured in its shorter side, so the preview and
 * the export draw the same number of cells. The paper is mottled and grained
 * like a print, a shade lighter where the picture is bright and darker
 * towards its corners. It holds still.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into the blueprint) and those [BlueprintSettings] reads.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class BlueprintVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = BlueprintSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uSensitivity", settings.sensitivity)
        shader.setFloat("uDensity", settings.density)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.blueprint"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> BlueprintVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> BlueprintVideoEffect(params) }
        }

        // `s` is the frame's shorter side, `e` the Sobel filter's step, `g`
        // the gap between grid lines and `w` their width, all in pixels; the
        // grid runs from the frame's centre `q`. `lo` is the outline strength
        // where a line starts to show, lower the more sensitive.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uSensitivity;
uniform float uDensity;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float grain(vec2 q) {
  return fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
}

// Smooth noise: the grain of the four cells around `q`, blended.
float mottle(vec2 q) {
  vec2 i = floor(q);
  vec2 f = q - i;
  f = f * f * (3.0 - 2.0 * f);
  float a = grain(i);
  float b = grain(i + vec2(1.0, 0.0));
  float c = grain(i + vec2(0.0, 1.0));
  float d = grain(i + vec2(1.0, 1.0));
  return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// How much of the pixel at `x` the grid lines `g` apart and `w` wide cover,
// one of them at 0.
float rule(float x, float g, float w) {
  float d = abs(fract(x / g + 0.5) - 0.5) * g;
  return clamp(0.5 * w - d + 0.5, 0.0, 1.0);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  vec3 color = tap(p);
  float tl = luma(tap(p + vec2(-e, e)));
  float tc = luma(tap(p + vec2(0.0, e)));
  float tr = luma(tap(p + vec2(e, e)));
  float ml = luma(tap(p + vec2(-e, 0.0)));
  float mr = luma(tap(p + vec2(e, 0.0)));
  float bl = luma(tap(p + vec2(-e, -e)));
  float bc = luma(tap(p + vec2(0.0, -e)));
  float br = luma(tap(p + vec2(e, -e)));
  float gx = tr + 2.0 * mr + br - tl - 2.0 * ml - bl;
  float gy = tl + 2.0 * tc + tr - bl - 2.0 * bc - br;
  float edge = length(vec2(gx, gy));
  float lo = 0.5 - 0.4 * uSensitivity;
  float ink = smoothstep(lo, lo + 0.2, edge);
  float white = smoothstep(lo + 0.2, lo + 0.8, edge);
  float tone = (luma(color) + tl + tc + tr + ml + mr + bl + bc + br) / 9.0;
  vec2 q = p - 0.5 * uSize;
  float g = max(6.0, s / 24.0 / uDensity);
  float w = max(1.0, s / 1080.0);
  float minor = max(rule(q.x, g, w), rule(q.y, g, w));
  float major = max(rule(q.x, 5.0 * g, w), rule(q.y, 5.0 * g, w));
  float grid = max(0.12 * minor, 0.3 * major);
  float fibre = grain(floor(p / e));
  float cloud = mottle(q / (0.25 * s));
  vec2 corner = q / s;
  float shade = (0.86 + 0.12 * cloud + 0.06 * fibre + 0.16 * tone) * max(0.0, 1.0 - 0.15 * dot(corner, corner));
  vec3 paper = vec3(0.04, 0.2, 0.38) * shade;
  vec3 board = mix(paper, vec3(0.66, 0.86, 0.98), grid);
  vec3 chalk = mix(vec3(0.62, 0.87, 0.98), vec3(0.97, 0.99, 1.0), white);
  vec3 blueprint = mix(board, chalk, ink * (0.85 + 0.15 * fibre));
  gl_FragColor = vec4(mix(color, blueprint, uIntensity), 1.0);
}
"""
    }
}

/**
 * The blueprint's settings in [params], with the ranges and defaults the Dart
 * effect settings catalog gives them, so an effect that holds none draws as a
 * new one does. Mirrors the Swift `BlueprintVideoEffect`.
 */
class BlueprintSettings(params: Map<String, Any?>) {

    /**
     * How faint an outline still draws a line, from `sensitivity` (0–1): 0
     * keeps only the strongest outlines, 1 draws fine detail too.
     */
    val sensitivity = ShaderVideoEffect.numberOf(params, "sensitivity", 0.5f, 0f, 1f)

    /**
     * How close together the grid lines lie, from `density` (0.5–2), as a
     * share of the default 24 cells across the frame's shorter side.
     */
    val density = ShaderVideoEffect.numberOf(params, "density", 1f, 0.5f, 2f)
}
