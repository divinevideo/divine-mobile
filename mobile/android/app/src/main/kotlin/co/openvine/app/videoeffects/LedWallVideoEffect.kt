package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * LED wall: the picture as round glowing lights on a dark grid, as on a
 * stadium screen.
 *
 * The frame is cut into square cells, each lit with the mean of four samples
 * around its centre, a little brighter and richer than the picture. A light
 * is hottest in its middle and glows faintly past its rim into the dark
 * between the cells; an unlit one still shows as a dim lens, so the grid
 * reads in black parts of the picture too.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far the picture turns into the wall) and `size` (0.5–2.5: how large the
 * lights are, as a share of the default, a 64th of the frame's shorter side).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class LedWallVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val size = numberOf(params, "size", 1f, 0.5f, 2.5f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uDot", size)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.ledWall"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> LedWallVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> LedWallVideoEffect(params) }
        }

        // `s` is the frame's shorter side and `cell` one light's cell, in
        // pixels; `d` is the distance from the cell's centre in cells, and a
        // light's lens is 0.38 of a cell across from its centre.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uDot;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float cell = max(3.0, s / 64.0 * uDot);
  vec2 index = floor(p / cell);
  vec2 centre = (index + 0.5) * cell;
  float q = 0.25 * cell;
  vec3 color = tap(p);
  vec3 block = 0.25 * (tap(centre + vec2(-q, -q)) + tap(centre + vec2(q, -q)) +
    tap(centre + vec2(-q, q)) + tap(centre + vec2(q, q)));
  vec3 led = clamp(1.2 * block - 0.02, 0.0, 1.0);
  float d = length(p - centre) / cell;
  float lens = clamp((0.38 - d) * cell + 0.5, 0.0, 1.0);
  float hot = 1.0 + 0.3 * (1.0 - smoothstep(0.0, 0.38, d));
  float halo = 0.35 * (1.0 - smoothstep(0.3, 0.7, d));
  vec3 wall = vec3(0.012, 0.012, 0.016) + lens * (0.05 + led * hot) + (1.0 - lens) * halo * led;
  gl_FragColor = vec4(mix(color, clamp(wall, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}
