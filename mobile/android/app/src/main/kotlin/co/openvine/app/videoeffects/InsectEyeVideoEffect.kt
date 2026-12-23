package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Insect eye: the picture as a fly sees it, through many small hexagonal
 * lenses, each showing its own small view of what lies around it.
 *
 * Each lens samples the picture from its own middle outwards, further than it
 * covers and further still towards its rim, so it bulges and overlaps what its
 * neighbours show. Dark seams run between the lenses, a small light sits on
 * each, and the picture darkens towards its corners.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * each lens looks and how strongly the seams show) and `size` (0.5–2: how large
 * the lenses are, as a share of the default). `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade its strength in and out.
 */
class InsectEyeVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.insectEye"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> InsectEyeVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> InsectEyeVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/insect_eye.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uScale;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  float size = 0.17 * s * uScale;
  vec2 c = 0.5 * uSize;
  // The nearer of two grids of middles makes the facets hexagons.
  vec2 step2 = vec2(1.0, 1.7320508) * size;
  vec2 q = p - c;
  vec2 a = q - step2 * floor(q / step2 + 0.5);
  vec2 b = q - step2 * (floor(q / step2) + 0.5);
  vec2 g = dot(a, a) < dot(b, b) ? a : b;
  vec2 m = abs(g) / (0.5 * size);
  float e = max(m.x, 0.5 * m.x + 0.8660254 * m.y);
  float bulge = dot(g, g) / (size * size);
  // Each facet looks from its own place and sees far more than it covers.
  vec2 seen = p - g + g * (2.6 + 2.4 * bulge);
  vec3 color = tap(mix(p, seen, k));
  float pixel = 2.0 / size;
  float seam = smoothstep(0.955 - pixel, 0.975, e);
  color *= 1.0 - k * 0.4 * smoothstep(0.6, 1.0, e);
  vec2 shine = g / size - vec2(-0.17, 0.2);
  color += k * 0.28 * exp(-dot(shine, shine) / 0.008);
  color = mix(color, vec3(0.03, 0.02, 0.035), k * 0.92 * seam);
  float far = dot(q, q) / dot(c, c);
  color *= 1.0 - k * 0.35 * far;
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
    }
}
