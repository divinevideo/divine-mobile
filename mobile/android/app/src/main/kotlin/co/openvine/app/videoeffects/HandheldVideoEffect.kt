package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Handheld screen: the picture on the screen of an early handheld console,
 * in chunky pixels and four shades between a dark and a light green.
 *
 * The shorter side is cut into 144 pixels, as many as the console's screen
 * had, each the average of four taps inside it. Its brightness, its contrast
 * raised a little, picks one of four shades, a 4 × 4 ordered dither mixing
 * neighbouring ones. The shades lie at 0, 0.3, 0.85 and 1 of the way from the
 * dark colour to the light one, as on the console's screen, whose two light
 * shades are close and two dark ones far apart. Thin gaps along each pixel's
 * right and bottom edge let the light colour through, as between the pixels
 * of its LCD. Unlike the 8-bit effect, it keeps none of the picture's colour.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into the handheld screen), `size` (0.5–3: how large the
 * pixels are, as a share of the default), `pixelGrid` (0–2: how strongly the
 * gaps between them show, as a share of the default), `color` (the lightest
 * shade) and `color2` (the darkest), as ARGB integers: pea green by default.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class HandheldVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val pixel = numberOf(params, "size", 1f, 0.5f, 3f)

    private val grid = numberOf(params, "pixelGrid", 1f, 0f, 2f)

    private val light = colorOf(params, "color", 0xFF9BBC0F)

    private val dark = colorOf(params, "color2", 0xFF0F380F)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uPixel", pixel)
        shader.setFloat("uGrid", grid)
        shader.setFloats("uLight", light)
        shader.setFloats("uDark", dark)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.handheld"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> HandheldVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> HandheldVideoEffect(params) }
        }

        // `s` is the frame's shorter side, `cell` one screen pixel's size and
        // `w` a gap's width, in frame pixels. `bayer` is one step of the
        // ordered dither, as the 8-bit effect's; two steps make the 4 × 4
        // threshold.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uPixel;
uniform float uGrid;
uniform vec3 uLight;
uniform vec3 uDark;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float bayer(vec2 a) {
  a = floor(a);
  return fract(a.x * 0.5 + a.y * a.y * 0.75);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float cell = max(2.0, s / 144.0 * uPixel);
  vec2 index = floor(p / cell);
  vec2 centre = (index + 0.5) * cell;
  float q = 0.25 * cell;
  vec3 color = tap(p);
  vec3 block = 0.25 * (tap(centre + vec2(-q, -q)) + tap(centre + vec2(q, -q)) +
    tap(centre + vec2(-q, q)) + tap(centre + vec2(q, q)));
  float level = clamp(1.2 * (luma(block) - 0.5) + 0.5, 0.0, 1.0);
  float threshold = 0.25 * bayer(0.5 * index) + bayer(index);
  float shade = clamp(floor(3.0 * level + threshold), 0.0, 3.0);
  float t = shade < 0.5 ? 0.0 : (shade < 1.5 ? 0.3 : (shade < 2.5 ? 0.85 : 1.0));
  vec3 lcd = mix(uDark, uLight, t);
  vec2 inCell = p - index * cell;
  float w = max(1.0, 0.12 * cell);
  float gap = max(step(cell - w, inCell.x), step(inCell.y, w));
  lcd = mix(lcd, uLight, min(1.0, 0.35 * uGrid) * gap);
  gl_FragColor = vec4(mix(color, lcd, uIntensity), 1.0);
}
"""
    }
}
