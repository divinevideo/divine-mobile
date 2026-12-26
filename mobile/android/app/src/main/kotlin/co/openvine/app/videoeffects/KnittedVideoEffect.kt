package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Knitted: the picture as a knitted jumper, a stitch of one colour each.
 *
 * The stitches stand in columns 3.6% of the shorter side wide. Each is a V: its
 * rows rise towards both sides of the column, so a pixel's row depends on how
 * far it is from the column's middle. A stitch takes the mean colour of its
 * place, and its two legs are lit as rounded strands with the twist of the yarn
 * across them.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * of the wool shows) and `size` (0.5–2: how large the stitches are, as a share
 * of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
 * in and out.
 */
class KnittedVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.knitted"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> KnittedVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> KnittedVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/knitted.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uScale;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 cell = max(vec2(0.036, 0.031) * s * uScale, vec2(5.0));
  float col = floor(p.x / cell.x);
  // How far from the middle of the stitch, whose two legs rise outwards.
  float side = abs(2.0 * (p.x / cell.x - col) - 1.0);
  float y = p.y / cell.y - 0.85 * side;
  float row = floor(y);
  float v = 2.0 * (y - row) - 1.0;
  vec2 o = vec2(col + 0.5, row + 0.95) * cell;
  vec2 e = 0.25 * cell;
  vec3 yarn = 0.25 * (tap(o + e) + tap(o - e) + tap(o + vec2(e.x, -e.y)) + tap(o + vec2(-e.x, e.y)));
  float across = 1.0 - (2.0 * side - 1.0) * (2.0 * side - 1.0);
  float round0 = sqrt(max(1.0 - v * v, 0.0)) * sqrt(sqrt(max(across, 0.0)));
  float fiber = 0.5 + 0.5 * sin(6.2831853 * (1.6 * v + 2.2 * side));
  float light = (0.3 + 0.82 * round0) * (0.86 + 0.14 * fiber) + 0.08 * v * round0;
  vec3 color = mix(tap(p), min(yarn * light + 0.03 * round0, vec3(1.0)), uIntensity);
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
