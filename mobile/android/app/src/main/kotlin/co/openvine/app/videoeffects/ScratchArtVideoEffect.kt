package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Scratch art: the picture scratched into black wax, with bands of bright paint
 * showing in every line.
 *
 * The needle follows the picture's edges, which a Sobel filter finds, and
 * hatches its bright parts: the brighter they are, the wider the strokes, with
 * a second set across the first where it is brightest. Noise lets the needle
 * shake and press harder in places. The paint runs through the colours across
 * the frame and stands still while the picture moves over it.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * of the wax covers the picture, all of it from 0.4, and how wide the strokes
 * are) and `size` (0.5–2: how thick and how far apart the lines are, as a share
 * of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
 * in and out.
 */
class ScratchArtVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.scratchArt"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> ScratchArtVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> ScratchArtVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/scratch_art.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uScale;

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

float bright(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec3 now = tap(p);
  // The needle never runs quite straight.
  vec2 x = p / s;
  vec2 q = p + 0.007 * s * (vec2(noise(22.0 * x), noise(22.0 * x + 40.0)) - 0.5);
  float e = 0.0032 * s * uScale;
  float a = bright(tap(q + vec2(-e, e)));
  float b = bright(tap(q + vec2(0.0, e)));
  float c = bright(tap(q + vec2(e, e)));
  float d = bright(tap(q + vec2(-e, 0.0)));
  float f = bright(tap(q + vec2(e, 0.0)));
  float g = bright(tap(q + vec2(-e, -e)));
  float h = bright(tap(q + vec2(0.0, -e)));
  float i = bright(tap(q + vec2(e, -e)));
  float edge = length(vec2(c + 2.0 * f + i - a - 2.0 * d - g, a + 2.0 * b + c - g - 2.0 * h - i));
  float far = 4.0 * e;
  float tone = 0.125 * (a + c + g + i) + 0.125 * (bright(tap(q + vec2(far, 0.0))) + bright(tap(q - vec2(far, 0.0))) + bright(tap(q + vec2(0.0, far))) + bright(tap(q - vec2(0.0, far))));
  float grip = noise(vec2(140.0 * x.x, 140.0 * x.y));
  float lines = smoothstep(0.24, 0.5, edge * (0.75 + 0.5 * grip) * (0.7 + 0.6 * k));
  // Hatching: the brighter the picture, the wider the strokes, and a second
  // set across the first where it is brightest.
  float pitch = 0.0165 * s * uScale;
  float soft = 1.0 / pitch;
  float shown = 0.55 + 0.6 * k;
  for (int n = 0; n < 2; n++) {
    vec2 along = n == 0 ? vec2(0.81915, 0.57358) : vec2(-0.5, 0.86603);
    float u = dot(q, vec2(-along.y, along.x)) / pitch;
    float v = dot(q, along) / (0.13 * s * uScale);
    float stroke = floor(u);
    float press = noise(vec2(v + 7.0 * hash1(vec2(stroke, 3.0)), 5.0 * stroke));
    float light = n == 0 ? smoothstep(0.2, 0.95, tone) : smoothstep(0.55, 1.05, tone);
    float wide = shown * light * (0.45 + 0.75 * press) * 0.62;
    float off = abs(fract(u) - 0.5);
    lines = max(lines, clamp(0.5 + (0.5 * wide - off) / soft, 0.0, 1.0) * step(0.05, wide));
  }
  // Bands of bright paint under the wax.
  float hue = 0.62 * x.x + 0.5 * x.y + 0.35 * noise(1.7 * x + 3.0);
  vec3 paint = 0.56 + 0.5 * cos(6.2831853 * (hue + vec3(0.0, 0.34, 0.67)));
  paint = mix(paint, vec3(1.0), 0.08) * (0.86 + 0.14 * noise(60.0 * x));
  vec3 wax = vec3(0.045, 0.042, 0.05) * (0.7 + 0.6 * noise(vec2(35.0 * (x.x + x.y), 160.0 * (x.y - x.x))));
  vec3 color = mix(now, mix(wax, paint, lines), smoothstep(0.0, 0.4, k));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
