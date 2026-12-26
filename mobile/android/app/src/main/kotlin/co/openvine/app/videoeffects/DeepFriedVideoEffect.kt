package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Deep fried: the picture as a meme saved as a low-quality JPEG over and
 * over, with blown-out colours, a warm red-orange cast, bright halos on its
 * edges, posterized tones, blocky compression and grain.
 *
 * The picture is read as one about 360 pixels on its shorter side, each of
 * its pixels [DeepFriedSettings.size] times 1/360 of the frame's shorter
 * side, and cut into blocks of 8 × 8 of them, as a JPEG is. Each block keeps
 * the 16 coarsest frequencies of its brightness, from a cosine transform of
 * its 64 pixels, each quantized by the JPEG luminance table at a quality of
 * about 8 and boosted the more the finer it is: dropping the finer ones makes
 * edges ring, and the boost oversharpens them into bright halos. Of its
 * colour each block keeps only the mean, quantized by the JPEG chrominance
 * table, so the colour turns blocky. The block's brightness and colour means
 * are quantized with a fixed dither of their own, so a flat area breaks into a
 * patchwork of blocks one step apart instead of all of it crossing a step at
 * once as the picture slowly changes.
 *
 * The block is drawn back from those coefficients at each point inside it,
 * smoothly within the block and with a jump at its edges. Then the picture
 * is fried: pushed towards the cast colour, its contrast and saturation
 * cranked up, given grain on its 360-pixel grid and posterized into seven levels
 * a channel. Nothing in it moves, so it does not flash; the grain stays put.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into the deep fried one) and those [DeepFriedSettings]
 * reads. `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and
 * out.
 *
 * Mirrors the Swift `DeepFriedVideoEffect`.
 */
class DeepFriedVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = DeepFriedSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uColor", settings.color)
        shader.setFloat("uBlock", settings.size)
        shader.setFloat("uGrain", settings.grain)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.deepFried"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> DeepFriedVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> DeepFriedVideoEffect(params) }
        }

        // `j` is one pixel of the 360-pixel picture and `cell` the block a
        // point lies in, 8 `j` wide, counted from the bottom left. `k[i]`
        // holds 1, cos a, cos 2a and cos 3a for the block's pixel `i` at
        // a = (2i + 1)π/16, the cosine transform's terms; `m0`–`m3` sum each
        // row's brightness times them, so `mv[u]` is the block's coefficient
        // at u across and v up, before its scale. `band` quantizes one v of
        // them by a row of the JPEG luminance table, at 6 times its steps (a
        // quality of about 8), boosts each by 0.8 per step up in u + v, and
        // sums them back at the point. The brightness's mean (u = v = 0) and
        // the colour's means round with the block's own dither rather than at
        // 0.5. The colour is in JPEG's YCbCr. The picture is pushed towards
        // `uColor` by multiplying it by 0.7–1.3, its contrast and saturation
        // raised by 1.55 and 2, and posterized into seven levels. `j` never
        // drops below one of the frame's pixels, as no re-save of the video
        // could have finer blocks.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec3 uColor;
uniform float uBlock;
uniform float uGrain;

float hash(vec2 q) {
  vec3 p = fract(q.xyx * 0.1031);
  p += dot(p, p.yzx + 3.33);
  return fract((p.x + p.y) * p.z);
}

vec4 waves(float c) {
  return vec4(1.0, c, 2.0 * c * c - 1.0, c * (4.0 * c * c - 3.0));
}

float band(vec4 sums, float v, vec4 table, vec4 across, float dither) {
  vec4 scale = vec4(0.70710678, 1.0, 1.0, 1.0) * (v == 0.0 ? 0.70710678 : 1.0) * 0.25;
  vec4 boost = 1.0 + 0.8 * (vec4(0.0, 1.0, 2.0, 3.0) + v);
  vec4 quant = table * (6.0 / 255.0);
  vec4 n = floor(sums * scale * boost / quant + vec4(dither, 0.5, 0.5, 0.5));
  return dot(n * quant * scale, across);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float j = max(1.0, s / 360.0 * uBlock);
  vec2 cell = floor(p / (8.0 * j));
  vec2 origin = cell * 8.0 * j;
  vec4 k[8];
  for (int i = 0; i < 8; i++) {
    k[i] = waves(cos((float(i) + 0.5) * 0.39269908));
  }
  vec4 m0 = vec4(0.0);
  vec4 m1 = vec4(0.0);
  vec4 m2 = vec4(0.0);
  vec4 m3 = vec4(0.0);
  vec2 chroma = vec2(0.0);
  for (int y = 0; y < 8; y++) {
    vec4 row = vec4(0.0);
    for (int x = 0; x < 8; x++) {
      vec3 c = tap(origin + (vec2(float(x), float(y)) + 0.5) * j);
      row += dot(c, vec3(0.299, 0.587, 0.114)) * k[x];
      chroma += vec2(
        dot(c, vec3(-0.168736, -0.331264, 0.5)),
        dot(c, vec3(0.5, -0.418688, -0.081312)));
    }
    m0 += row * k[y].x;
    m1 += row * k[y].y;
    m2 += row * k[y].z;
    m3 += row * k[y].w;
  }
  vec2 at = (p - origin) / j * 0.39269908;
  vec4 across = waves(cos(at.x));
  vec4 up = waves(cos(at.y));
  float luma = up.x * band(m0, 0.0, vec4(16.0, 11.0, 10.0, 16.0), across, hash(cell))
    + up.y * band(m1, 1.0, vec4(12.0, 12.0, 14.0, 19.0), across, 0.5)
    + up.z * band(m2, 2.0, vec4(14.0, 13.0, 16.0, 24.0), across, 0.5)
    + up.w * band(m3, 3.0, vec4(14.0, 17.0, 22.0, 29.0), across, 0.5);
  float quant = 17.0 * 6.0 / 255.0 / 8.0;
  vec2 dither = vec2(hash(cell + vec2(37.0, 11.0)), hash(cell + vec2(71.0, 53.0)));
  vec2 cbcr = floor(chroma / 64.0 / quant + dither) * quant;
  vec3 c = luma + vec3(1.402 * cbcr.y, -0.344136 * cbcr.x - 0.714136 * cbcr.y, 1.772 * cbcr.x);
  c *= 0.7 + 0.6 * uColor;
  c = (c - 0.5) * 1.55 + 0.56;
  float l = dot(c, vec3(0.299, 0.587, 0.114));
  c = l + (c - l) * 2.0;
  c += (hash(floor(p / j) + 0.5) - 0.5) * 0.2 * uGrain;
  c = clamp(floor(c * 6.0 + 0.5) / 6.0, 0.0, 1.0);
  gl_FragColor = vec4(mix(tap(p), c, uIntensity), 1.0);
}
"""
    }
}

/**
 * Deep fried's settings in [params], with the ranges and defaults the Dart
 * effect settings catalog gives them, so an effect that holds none draws as a
 * new one does.
 */
class DeepFriedSettings(params: Map<String, Any?>) {

    /**
     * The colour the picture is pushed towards, from `color` (an ARGB
     * integer, red-orange by default), as red, green and blue from 0 to 1.
     */
    val color = ShaderVideoEffect.colorOf(params, "color", DEFAULT_COLOR)

    /**
     * How large the blocks are, from `size` (0.5–3), as a share of the
     * default 45 across the frame's shorter side.
     */
    val size = ShaderVideoEffect.numberOf(params, "size", 1f, 0.5f, 3f)

    /** How much grain it adds, from `grain` (0–3), as a share of the default. */
    val grain = ShaderVideoEffect.numberOf(params, "grain", 1f, 0f, 3f)

    companion object {
        /** The colour the picture is pushed towards unless the user picks another. */
        const val DEFAULT_COLOR = 0xFFFF5914
    }
}
