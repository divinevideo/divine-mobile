package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Emboss: the picture pressed into a grey metal plate, raised where it is
 * bright and sunk where it is dark, lit from the top left.
 *
 * The relief's slope is the brightness's gradient, found with a Sobel filter
 * whose taps stay about the same share of the frame at every resolution, so
 * the plate rises where the picture brightens. Light falling from the top
 * left catches the slopes that face it and leaves those turned away in
 * shadow, with a metallic glint where a slope tilts halfway towards it.
 * Sunken parts darken a little, as in a stamped plate, and the whole plate is
 * a shade lighter at the top left. It holds still.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into the plate) and those [EmbossSettings] reads.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class EmbossVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = EmbossSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uDepth", settings.depth)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.emboss"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> EmbossVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> EmbossVideoEffect(params) }
        }

        // `s` is the frame's shorter side and `r` the Sobel filter's step, 2
        // pixels of a 540p frame. `n` is the plate's normal, `l` the
        // direction of the light, from the top left 35° above the plate, and
        // `h` lies halfway between it and the viewer. A flat plate is lit to
        // its own grey. The glint's base is kept at 0 or above before its
        // power, which GLSL and Metal leave undefined for a negative base.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uDepth;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float r = 2.0 * max(1.0, s / 540.0);
  vec3 color = tap(p);
  float tl = luma(tap(p + vec2(-r, r)));
  float tc = luma(tap(p + vec2(0.0, r)));
  float tr = luma(tap(p + vec2(r, r)));
  float ml = luma(tap(p + vec2(-r, 0.0)));
  float mr = luma(tap(p + vec2(r, 0.0)));
  float bl = luma(tap(p + vec2(-r, -r)));
  float bc = luma(tap(p + vec2(0.0, -r)));
  float br = luma(tap(p + vec2(r, -r)));
  float gx = tr + 2.0 * mr + br - tl - 2.0 * ml - bl;
  float gy = tl + 2.0 * tc + tr - bl - 2.0 * bc - br;
  float height = (luma(color) + tl + tc + tr + ml + mr + bl + bc + br) / 9.0;
  vec3 n = normalize(vec3(-0.5 * uDepth * gx, -0.5 * uDepth * gy, 1.0));
  vec3 l = vec3(-0.57735027, 0.57735027, 0.57735027);
  vec3 h = vec3(-0.32505758, 0.32505758, 0.88807383);
  float lit = max(dot(n, l), 0.0) / l.z;
  float shine = pow(max(dot(n, h), 0.0), 16.0);
  float sheen = 1.0 + 0.14 * dot(p / uSize - 0.5, vec2(-1.0, 1.0));
  vec3 metal = vec3(0.56, 0.58, 0.61) * (0.8 + 0.3 * height) * sheen;
  vec3 plate = metal * (0.1 + 0.9 * lit) + 0.6 * shine;
  gl_FragColor = vec4(mix(color, clamp(plate, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}

/**
 * The emboss's settings in [params], with the range and default the Dart
 * effect settings catalog gives them, so an effect that holds none draws as a
 * new one does. Mirrors the Swift `EmbossVideoEffect`.
 */
class EmbossSettings(params: Map<String, Any?>) {

    /**
     * How steep the relief is, from `depth` (0–2), as a share of the default;
     * 0 leaves the plate flat.
     */
    val depth = ShaderVideoEffect.numberOf(params, "depth", 1f, 0f, 2f)
}
