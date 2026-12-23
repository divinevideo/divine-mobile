package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Passing car: a dark room that the headlights of a car driving by sweep
 * across, through a window.
 *
 * The picture is dimmed to a blue night. Once every five seconds the light of
 * the window's four panes slides over it from left to right, leaning over as
 * the car passes, and shows the picture in full where it falls. It comes and
 * goes softly, so it does not flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how dark
 * the room is), `speed` (0–3: how fast the cars drive by, as a share of the
 * default; 0 stops the light) and `color` (the headlights'). `fadeInUs`,
 * `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class PassingCarVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val color = colorOf(params, "color", 0xFFFFE0A8)

    private val speed = numberOf(params, "speed", 1f, 0f, 3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloats("uColor", color)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.passingCar"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> PassingCarVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> PassingCarVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/passing_car.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform vec3 uColor;

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = uIntensity;
  vec3 base = tap(p);
  // The car passes once every five seconds, the light quickest when nearest.
  float way = fract(uTime / 5.0 + 0.32);
  float pass = 2.0 * way - 1.0;
  float x = (p.x - 0.5 * uSize.x) / uSize.x;
  float y = p.y / uSize.y;
  float at = 1.15 * (0.55 * pass + 0.45 * pass * pass * pass);
  float lean = 0.42 * (y - 0.5) * pass + 0.1 * (y - 0.5);
  float wide = 0.17 + 0.07 * (1.0 - pass * pass);
  float across = (x - at - lean) / wide;
  // The window's two panes throw the beam in two with a bar between.
  float soft = 0.16 + 0.1 * abs(pass);
  float beam = smoothstep(-1.0 - soft, -1.0 + soft, across) * (1.0 - smoothstep(1.0 - soft, 1.0 + soft, across));
  beam *= 1.0 - 0.75 * exp(-across * across / 0.012);
  float v = (y - 0.55 - 0.04 * pass) / 0.4;
  beam *= smoothstep(-1.12, -0.88, v) * (1.0 - smoothstep(0.88, 1.12, v)) * (1.0 - 0.7 * exp(-v * v / 0.0022));
  float spill = exp(-(x - at) * (x - at) / 0.16);
  float come = smoothstep(0.0, 0.16, way) * (1.0 - smoothstep(0.84, 1.0, way));
  float level = dot(base, vec3(0.299, 0.587, 0.114));
  vec3 night = mix(vec3(level), base, 0.45) * vec3(0.12, 0.15, 0.25);
  vec3 lit = base * uColor * (1.25 * beam + 0.22 * spill) + uColor * 0.07 * beam;
  vec3 color = mix(base, min(night + come * lit, vec3(1.0)), k);
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
