package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Funhouse mirror: the picture in a wavy mirror that makes it thick in one
 * place and thin in another.
 *
 * Two sines down the frame bend the glass. Where it bulges the picture is drawn
 * wider about the middle, where it is hollow narrower, and what is missing at
 * the sides there is the picture mirrored. A third sine pulls it up and down,
 * and a soft sheen follows the bends.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how bent
 * the mirror is), `size` (0.5–2: how long its waves are, as a share of the
 * default) and `speed` (0–3: how fast they move, as a share of the default; 0
 * holds them still). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
 * in and out.
 */
class FunhouseMirrorVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.funhouseMirror"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FunhouseMirrorVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FunhouseMirrorVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/funhouse_mirror.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uScale;

void main() {
  vec2 p = vTexCoord * uSize;
  vec2 c = 0.5 * uSize;
  float k = uIntensity;
  float t = uTime;
  float y = p.y / uSize.y / uScale;
  // How bent the glass is here: bulging at 1, hollow at -1.
  float bend = 0.65 * sin(7.5 * y + 0.7 * t) + 0.35 * sin(12.5 * y - 0.45 * t + 1.3);
  float tall = sin(6.2831853 * y - 0.5 * t);
  vec2 q = vec2(c.x + (p.x - c.x) * (1.0 - 0.62 * k * bend), p.y);
  // Where the glass squeezes the picture, it repeats mirrored beside itself.
  q.x = uSize.x - abs(uSize.x - abs(q.x));
  q.y = c.y + (p.y - c.y) * (1.0 - 0.1 * k) + 0.045 * k * uSize.y * uScale * tall;
  float x = (p.x - c.x) / c.x;
  float sheen = exp(-(x - 0.55 * bend) * (x - 0.55 * bend) / 0.05) * (0.5 + 0.5 * bend);
  vec3 color = tap(q) * (1.0 - 0.18 * k * x * x * (1.0 - bend)) + 0.09 * k * sheen;
  color = min(color, vec3(1.0));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
