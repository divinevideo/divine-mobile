package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Line relief: the picture as lines across black, which its bright parts lift
 * into a mountain range.
 *
 * The lines lie 2.4% of the shorter side apart, and the brightness under each
 * lifts it by up to nine times that. Each hides what lies behind it, so a pixel
 * looks at the twelve lines that can reach it, from the nearest back, until one
 * covers it. A steep line is drawn wider, so it keeps its thickness.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how high
 * the bright parts lift the lines), `spacing` (0.5–2: how far apart the lines
 * lie, as a share of the default) and `color` (the lines'). `fadeInUs`,
 * `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class LineReliefVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val spacing = numberOf(params, "spacing", 1f, 0.5f, 2f)

    private val color = colorOf(params, "color", 0xFFFFFFFF)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uScale", spacing)
        shader.setFloats("uColor", color)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.lineRelief"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> LineReliefVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> LineReliefVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/line_relief.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uScale;
uniform vec3 uColor;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float gap = max(0.024 * s * uScale, 5.0);
  float pen = max(0.07 * gap, 0.6);
  float lift = 9.0 * gap * uIntensity;
  float first = floor(p.y / gap) - 10.0;
  float ink = 0.0;
  float open = 1.0;
  // From the nearest line back: each hides what is behind and below it.
  for (int i = 0; i < 12; i++) {
    float y = (first + float(i)) * gap;
    float a = dot(tap(vec2(p.x - gap, y)), vec3(0.299, 0.587, 0.114));
    float m = dot(tap(vec2(p.x, y)), vec3(0.299, 0.587, 0.114));
    float b = dot(tap(vec2(p.x + gap, y)), vec3(0.299, 0.587, 0.114));
    float level = 0.25 * (a + b) + 0.5 * m;
    float d = p.y - y - lift * level * sqrt(level);
    float slope = 0.75 * lift * sqrt(level) * (b - a) / gap;
    float wide = pen * min(sqrt(1.0 + slope * slope), 5.0) + 0.5;
    ink += open * clamp(wide - abs(d), 0.0, 1.0) * (0.45 + 0.55 * level);
    open *= 1.0 - clamp(wide - d, 0.0, 1.0);
  }
  vec3 color = mix(tap(p), uColor * min(ink, 1.0), min(2.0 * uIntensity, 1.0));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
