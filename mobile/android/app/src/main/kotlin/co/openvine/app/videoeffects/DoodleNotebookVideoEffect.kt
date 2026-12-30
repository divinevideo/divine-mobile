package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Doodle notebook: the picture drawn with a ballpoint pen on squared paper, by a
 * hand that draws it anew eight times a second.
 *
 * The lines are where the picture is darker than what lies around it, each gone
 * over twice, a little off. Dark parts are scribbled in with slanted lines, the
 * darkest crossed.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * of the picture is drawn), `size` (0.5–2: how large the squares of the paper
 * are, as a share of the default) and `color` (the ink's, as an ARGB integer).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class DoodleNotebookVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val square = numberOf(params, "size", 1f, 0.5f, 2f)

    private val ink = colorOf(params, "color", DEFAULT_INK)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uStroke", strokeOf(effectTimeUs).toFloat())
        shader.setFloat("uSquare", square)
        shader.setFloats("uInk", ink)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.doodleNotebook"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> DoodleNotebookVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> DoodleNotebookVideoEffect(params) }
        }

        /** The ink of a blue ballpoint pen. */
        private const val DEFAULT_INK = 0xFF172B9E

        /**
         * Which drawing shows [effectTimeUs] after the effect started: a new one
         * every eighth of a second, and after 16 the first again, as the noise
         * would grow coarse further out.
         */
        fun strokeOf(effectTimeUs: Long): Long = Math.floorMod(Math.floorDiv(effectTimeUs, 125_000L), 16L)

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/doodle_notebook.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uStroke;
uniform float uSquare;
uniform vec3 uInk;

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

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// How far the hand is off at q, from -1 to 1 each way, in its nth line of the
// drawing `stroke`.
vec2 shake(vec2 q, float n, float stroke) {
  return 2.0 * vec2(noise(q + 17.3 * stroke + 5.1 * n), noise(q + 41.7 + 23.9 * stroke + 3.7 * n)) - 1.0;
}

// How much of a line there is at q, how much darker it is close by than further
// out, and how bright it is all around.
vec2 line(vec2 q, float e) {
  float near0 = 0.0;
  float wide = 0.0;
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 8; i++) {
    near0 += luma(tap(q + 0.75 * e * dir));
    wide += luma(tap(q + 2.6 * e * dir));
    dir = vec2(0.70710678 * (dir.x - dir.y), 0.70710678 * (dir.x + dir.y));
  }
  near0 /= 8.0;
  wide /= 8.0;
  float drop = (wide - near0) / (0.14 + 0.5 * wide);
  return vec2(smoothstep(0.045, 0.15, drop), wide);
}

// Slanted lines `gap` apart and `wide` wide, in a hand that shakes; `d` is the
// way across them.
float scribble(vec2 q, vec2 d, float gap, float wide, float seed) {
  float across = dot(q, d);
  float along = dot(q, vec2(-d.y, d.x));
  across += gap * (0.9 * (noise(vec2(along / (9.0 * gap), across / (6.0 * gap)) + seed) - 0.5));
  float n = floor(across / gap);
  float off = abs(fract(across / gap) - 0.5 + 0.34 * (hash1(vec2(n, seed)) - 0.5)) * gap;
  float press = 0.55 + 0.45 * noise(vec2(along / (5.0 * gap), 3.7 * n + seed));
  return press * (1.0 - smoothstep(0.35 * wide, 1.1 * wide, off));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, 0.0034 * s);
  vec3 color = tap(p);
  // Squared paper, a little uneven.
  float square = 0.0525 * s * uSquare;
  vec2 g = abs(fract(p / square) - 0.5) * square;
  float ruled = max(1.0 - smoothstep(0.3, 1.0, (0.5 * square - max(g.x, g.y)) / max(0.0013 * s, 0.6)), 0.0);
  float fibre = 0.6 * noise(p / (0.006 * s)) + 0.4 * noise(p / (0.0022 * s));
  vec3 paper = vec3(0.985, 0.98, 0.955) * (0.965 + 0.035 * fibre) * (1.0 - 0.05 * noise(2.0 * p / s + 3.0));
  paper = mix(paper, vec3(0.62, 0.76, 0.9), 0.62 * ruled);
  // The lines, gone over twice.
  vec2 one = line(p + 0.0055 * s * shake(p / (0.075 * s), 0.0, uStroke) + 0.0016 * s * shake(p / (0.016 * s), 0.0, uStroke), e);
  vec2 two = line(p + 0.0085 * s * shake(p / (0.11 * s), 1.0, uStroke) + 0.0016 * s * shake(p / (0.016 * s), 1.0, uStroke), e);
  float press = 0.72 + 0.28 * noise(p / (0.03 * s) + uStroke);
  float mark = 1.0 - (1.0 - 0.92 * press * one.x) * (1.0 - 0.6 * press * two.x);
  // The dark parts, scribbled in.
  float dark = 0.5 * (one.y + two.y) + 0.1 * (noise(p / (0.035 * s) + 2.0 * uStroke) - 0.5);
  float gap = 0.0135 * s;
  float pen = max(0.0026 * s, 0.8);
  vec2 q = p + 0.002 * s * shake(p / (0.05 * s), 2.0, uStroke);
  float fill = scribble(q, vec2(0.76604444, 0.64278761), gap, pen, uStroke) * (1.0 - smoothstep(0.3, 0.44, dark));
  fill = max(fill, scribble(q, vec2(0.93969262, -0.34202014), 0.9 * gap, pen, uStroke + 7.0) * (1.0 - smoothstep(0.14, 0.24, dark)));
  mark = 1.0 - (1.0 - mark) * (1.0 - 0.72 * fill);
  // A ballpoint skips on the grain of the paper.
  mark *= 0.86 + 0.14 * smoothstep(0.25, 0.5, fibre);
  vec3 page = mix(paper, uInk * (0.82 + 0.3 * fibre), mark);
  gl_FragColor = vec4(mix(color, page, uIntensity), 1.0);
}
"""
    }
}
