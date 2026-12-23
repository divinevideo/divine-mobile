package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Neon frame: a glowing neon tube runs round the picture, just inside its edge,
 * and lights it.
 *
 * The tube is a rounded rectangle with a core that is nearly white and a glow
 * in two widths, which gets wider and brighter with the intensity, so it swells
 * when it follows the sound. Two brighter stretches wander round it by an
 * eighth at most, too little to flash. The picture is darkened a little and lit
 * in the tube's colour near it.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * brightly the tube glows), `size` (0.5–2: how thick it is, as a share of the
 * default) and `color` (the glow's). `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class NeonFrameVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val color = colorOf(params, "color", 0xFF1AD9FF)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloat("uScale", scale)
        shader.setFloats("uColor", color)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.neonFrame"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> NeonFrameVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> NeonFrameVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/neon_frame.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uScale;
uniform vec3 uColor;

// Signed distance to a box of half-size b around the origin.
float box(vec2 p, vec2 b) {
  vec2 q = abs(p) - b;
  return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec2 c = 0.5 * uSize;
  float inset = 0.065 * s;
  float corner = 0.09 * s;
  float d = abs(box(p - c, c - inset - corner) - corner);
  float tube = 0.0065 * s * uScale * (0.7 + 0.6 * k);
  // Two brighter stretches wander round the tube, slowly enough not to flash.
  float a = atan(p.y - c.y, p.x - c.x + 0.0001);
  float run = 0.88 + 0.12 * cos(2.0 * a - 1.4 * uTime);
  float core = clamp(tube + 0.5 - d, 0.0, 1.0);
  float halo = 0.75 * exp(-max(d - tube, 0.0) / (0.016 * s * uScale)) + 0.4 * exp(-max(d - tube, 0.0) / (0.075 * s * uScale * (0.5 + 0.8 * k)));
  vec3 base = tap(p);
  vec3 color = base * (1.0 - 0.3 * k) + uColor * base * 0.5 * k * exp(-d / (0.2 * s));
  vec3 light = clamp(uColor * halo * run * k, 0.0, 1.0);
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0)) * (1.0 - light);
  color = mix(color, mix(uColor, vec3(1.0), 0.95 * exp(-0.9 * d * d / (tube * tube))), core * min(3.0 * k, 1.0));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
