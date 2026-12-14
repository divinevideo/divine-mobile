package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Black light: the picture as under a UV lamp at a party. It darkens to a
 * deep violet, while whites and light, vivid colours fluoresce, with a soft
 * glow around the brightest parts.
 *
 * What fluoresces is what is bright, or light and vivid. Whites glow a cool
 * violet; colours glow violet and blue, turning neon green or pink where the
 * colour leans towards green or yellow, or towards red or magenta. The rest
 * of the picture keeps only its brightness, in deep violet, lifted above
 * black so dark parts stay visible.
 *
 * The glow is what fluoresces around each pixel, read at 32 points spread
 * evenly over a disc, what fluoresces most strongly and what lies nearest
 * counting most, and laid over the picture with a screen blend. The points
 * lie on a golden-angle spiral that interleaved gradient noise turns from
 * pixel to pixel, so they leave a fine grain rather than ghost copies of hard
 * edges. It holds still: nothing depends on time, so it cannot flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far the picture turns into the black light) and those [BlackLightSettings]
 * reads. `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and
 * out.
 */
class BlackLightVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = BlackLightSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uGlow", settings.glow)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.blackLight"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> BlackLightVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> BlackLightVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left; `s` is the
        // shorter side and `reach` the glow's radius, a share of it. `hue` is
        // the colour stretched to span 0 to 1, so how far it leans towards
        // pink, green or blue does not depend on how bright it is; where there
        // is little colour, as in a grey, the colour its hue picks fades back to
        // violet.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uGlow;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// How `c` fluoresces: the colour it glows in, and in `a` how strongly, 0 to 1.
vec4 fluoresce(vec3 c) {
  float hi = max(max(c.r, c.g), c.b);
  float lo = min(min(c.r, c.g), c.b);
  float chroma = hi - lo;
  float white = smoothstep(0.55, 0.95, luma(c));
  float vivid = smoothstep(0.4, 0.9, hi) * smoothstep(0.25, 0.65, chroma);
  vec3 hue = (c - lo) / max(chroma, 0.001);
  float lean = smoothstep(0.1, 0.4, chroma);
  float pink = hue.r * (1.0 - hue.g);
  float green = hue.g * hue.g * (1.0 - hue.b);
  float blue = hue.b * (1.0 - hue.r);
  vec3 violet = vec3(0.55, 0.3, 1.0);
  vec3 neon = (0.15 * violet + pink * vec3(1.0, 0.2, 0.7) +
    green * vec3(0.3, 1.0, 0.25) + blue * vec3(0.25, 0.45, 1.0)) /
    (0.15 + pink + green + blue);
  neon = mix(violet, neon, lean);
  neon = mix(neon, vec3(0.75, 0.75, 1.0), 0.5 * white * (1.0 - lean));
  return vec4(neon, max(white, vivid));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  float l = luma(color);
  vec4 glow = fluoresce(color);
  vec3 dark = vec3(0.06, 0.02, 0.13) + l * (0.3 + 0.7 * l) * vec3(0.22, 0.08, 0.4);
  vec3 lit = 1.0 - (1.0 - dark) * (1.0 - glow.a * glow.rgb);
  float reach = s * (0.035 + 0.025 * uGlow);
  float spin = 6.2832 * fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  vec3 halo = glow.a * glow.a * glow.rgb;
  float total = 1.0;
  for (int i = 0; i < 32; i++) {
    float n = float(i);
    float r = sqrt((n + 0.5) / 32.0);
    float angle = n * 2.399963 + spin;
    vec4 f = fluoresce(tap(p + reach * r * vec2(cos(angle), sin(angle))));
    float w = exp(-3.0 * r * r);
    halo += w * f.a * f.a * f.rgb;
    total += w;
  }
  vec3 bloom = clamp(0.7 * uGlow * halo / total, 0.0, 1.0);
  vec3 black = 1.0 - (1.0 - lit) * (1.0 - bloom);
  gl_FragColor = vec4(mix(color, black, uIntensity), 1.0);
}
"""
    }
}

/**
 * The black light's settings in [params], with the range and default the
 * Dart effect settings catalog gives them, so an effect that holds none draws
 * as a new one does. Mirrors the Swift `BlackLightVideoEffect`.
 */
class BlackLightSettings(params: Map<String, Any?>) {

    /**
     * How strongly and how far the glow around what fluoresces spreads, from
     * `glow` (0–2), as a share of the default; 0 leaves no glow.
     */
    val glow = ShaderVideoEffect.numberOf(params, "glow", 1f, 0f, 2f)
}
