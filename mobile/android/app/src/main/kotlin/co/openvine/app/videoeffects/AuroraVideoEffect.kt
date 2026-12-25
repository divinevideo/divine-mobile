package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Aurora: soft curtains of green light, violet towards their tops, ripple and
 * drift slowly across the upper part of the picture, as if the night sky above
 * the scene were glowing.
 *
 * Three curtains hang one behind the other, the front one lowest and
 * brightest. Each has a lower edge that waves across the picture as three
 * sine waves travel along it at their own pace, so the curtains swing and
 * cross. Along that edge runs a bright green rim; above it the green fades up
 * and gives way to violet, which fades more slowly, and just below it the
 * light is cut off softly. Upright rays comb each curtain, drifting sideways,
 * and a faint violet haze lies over the top of the picture. The light is added
 * with a screen blend, so the picture is only ever brightened.
 *
 * Across, the curtains are measured in the frame's shorter side, so an upright
 * and a wide video show folds of the same size; down, in shares of the height,
 * so the curtains stay in the upper part of either. Every term is a smooth
 * function of the position and the time since the effect started, so the
 * preview and the export draw the same curtains, and nothing flashes.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strong the light is) and those [AuroraSettings] reads. `fadeInUs`,
 * `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class AuroraVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = AuroraSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloats("uHue", settings.hue)
        shader.setFloat("uReach", settings.reach)
        shader.setFloat("uSpeed", settings.speed)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.aurora"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> AuroraVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> AuroraVideoEffect(params) }
        }

        // `x` runs across in shorter sides from the left, `d` down in shares
        // of the height from the top.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform vec2 uHue;
uniform float uReach;
uniform float uSpeed;

// c turned around the grey axis of the colour cube by the angle whose cosine
// and sine hue holds.
vec3 turnHue(vec3 c, vec2 hue) {
  vec3 k = vec3(0.57735);
  return c * hue.x + cross(k, c) * hue.y + k * dot(k, c) * (1.0 - hue.x);
}

vec3 curtain(float x, float d, float t, float edge, float rise, float phase) {
  float wave = 0.5 * sin(1.3 * x + 0.21 * t + phase) +
    0.32 * sin(3.1 * x - 0.33 * t + 2.0 * phase) +
    0.18 * sin(7.7 * x + 0.57 * t + 3.0 * phase);
  float h = edge * (1.0 + 0.3 * wave) - d;
  float below = max(-h, 0.0) / (0.05 * edge);
  float above = max(h, 0.0) / rise;
  float comb = 0.5 + 0.5 * sin(37.0 * x + 2.5 * sin(5.3 * x + 0.5 * t + phase) + 0.9 * t);
  float fine = 0.5 + 0.5 * sin(83.0 * x - 1.3 * t + 2.0 * phase);
  float rays = 0.35 + 0.45 * comb * comb + 0.2 * fine;
  float along = 0.55 + 0.45 * sin(2.3 * x - 0.29 * t + 4.0 * phase);
  vec3 green = vec3(0.2, 1.0, 0.55) * (exp(-above) * (0.7 + 0.6 * exp(-6.0 * above)));
  vec3 violet = vec3(0.7, 0.3, 1.0) * (0.6 * smoothstep(0.3, 1.6, above) * exp(-0.4 * above));
  return (green + violet) * (exp(-below * below) * rays * along);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float x = p.x / min(uSize.x, uSize.y);
  float d = 1.0 - p.y / uSize.y;
  float t = uTime * uSpeed;
  vec3 light = curtain(x, d, t, uReach, 0.3 * uReach, 0.0) +
    0.75 * curtain(0.83 * x + 0.37, d, t, 0.72 * uReach, 0.26 * uReach, 1.7) +
    0.55 * curtain(1.21 * x - 0.61, d, t, 0.5 * uReach, 0.22 * uReach, 3.9);
  light += vec3(0.28, 0.16, 0.55) * (0.3 * exp(-2.0 * d / uReach));
  vec3 lit = clamp(turnHue(light, uHue) * uIntensity, 0.0, 1.0);
  vec3 base = tap(p);
  gl_FragColor = vec4(1.0 - (1.0 - base) * (1.0 - lit), 1.0);
}
"""
    }
}

/**
 * The aurora's settings in [params], with the ranges and defaults the Dart
 * effect settings catalog gives them, so an effect that holds none draws as a
 * new one does.
 */
class AuroraSettings(params: Map<String, Any?>) {

    /**
     * How far the light's colours turn around the colour wheel, from `hue`
     * (0–360 degrees), as the cosine and sine the shader turns them by.
     */
    val hue = ShaderVideoEffect.turnOf(ShaderVideoEffect.numberOf(params, "hue", 0f, 0f, 360f))

    /**
     * How far down the front curtain hangs, from `reach` (0.2–0.8), as a share
     * of the height from the top; the curtains behind it hang higher.
     */
    val reach = ShaderVideoEffect.numberOf(params, "reach", 0.45f, 0.2f, 0.8f)

    /**
     * How fast the curtains ripple and drift, from `speed` (0–3), as a share
     * of the default; 0 holds them still.
     */
    val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f)
}
