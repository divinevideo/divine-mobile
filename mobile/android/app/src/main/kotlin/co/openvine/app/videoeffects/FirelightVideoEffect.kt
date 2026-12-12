package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Firelight: the picture is lit as by a campfire just below its bottom edge,
 * warm and brightest near the fire, darker and cooler away from it and in the
 * corners, and the fire's glow flickers.
 *
 * The picture is graded towards the fire's colour and lit by an ambient light
 * that dims and cools with the distance from the fire and towards the
 * corners. The fire's glow is a soft ellipse around a point a little below
 * the bottom edge, spreading half as far again sideways as it rises: it
 * brightens and warms what it falls on, multiplying the picture, so dark
 * parts stay dark, and hangs as a faint haze just above the fire.
 *
 * The flicker is three wobbles of time: the glow reaches further and less
 * far, the fire sways a little from side to side, and its light brightens and
 * dims, a little later further along the picture, so licks of light run
 * across it. Each wobble is three sine waves at unrelated paces, each bent by
 * a slower one, so it never settles into a regular pulse. Over the last
 * second of the effect's window, or its last third when that is shorter, the
 * wobbles blend into the ones it started with, so an effect over the whole
 * video loops without a jump.
 *
 * It must not flash (WCAG 2.3.1): the picture is drawn twice, with a steady
 * and with a flickering fire, and the difference is softly limited so no
 * pixel's luminance strays more than about 0.04 from the steady picture's,
 * however strongly or fast it is set to flicker. WCAG counts a change of 0.1
 * as half a flash. Every term is a function of the position, the time since
 * the effect started and its window, so the preview and the export flicker
 * alike.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strong the effect is) and those [FirelightSettings] reads. `fadeInUs`,
 * `fadeOutUs` and `durationUs` fade its strength in and out, and
 * `durationUs` is the window its flicker loops over.
 */
class FirelightVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = FirelightSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloat("uLoop", settings.loopSeconds)
        shader.setFloat("uCenter", settings.center)
        shader.setFloats("uColor", settings.color)
        shader.setFloat("uReach", settings.reach)
        shader.setFloat("uFlicker", settings.flicker)
        shader.setFloat("uSpeed", settings.speed)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.firelight"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FirelightVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FirelightVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left; `s` is the
        // shorter side.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uLoop;
uniform float uCenter;
uniform vec3 uColor;
uniform float uReach;
uniform float uFlicker;
uniform float uSpeed;

float wobble(float t, float seed) {
  return 0.5 * sin(3.1 * t + 1.7 * sin(0.83 * t + seed) + seed) +
    0.3 * sin(7.3 * t + 1.1 * sin(1.9 * t + 2.0 * seed) + 3.0 * seed) +
    0.2 * sin(13.1 * t + 0.6 * sin(3.7 * t + 3.0 * seed) + 5.0 * seed);
}

float flicker(float lead, float seed) {
  float t = uTime * uSpeed + lead;
  float blend = uLoop > 0.0
    ? smoothstep(uLoop - min(1.0, 0.3 * uLoop), uLoop, uTime)
    : 0.0;
  return mix(wobble(t, seed), wobble(t - uLoop * uSpeed, seed), blend);
}

vec3 firelit(vec3 base, vec3 ambient, vec2 q, float lick) {
  float glow = exp(-dot(q, q));
  vec3 heat = mix(uColor, vec3(1.0, 0.85, 0.6), 0.4 * glow);
  vec3 lit = clamp(base * (ambient + heat * (0.9 * glow * lick)), 0.0, 1.0);
  vec3 haze = clamp(heat * (0.3 * glow * glow * lick), 0.0, 1.0);
  return 1.0 - (1.0 - lit) * (1.0 - haze);
}

float luminance(vec3 c) {
  return dot(c * c, vec3(0.2126, 0.7152, 0.0722));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 radii = vec2(1.5, 1.0) * (uReach * uSize.y);
  vec2 fire = vec2(uCenter * uSize.x, -0.15 * radii.y);
  vec2 still = (p - fire) / radii;
  vec3 base = tap(p);
  vec3 tint = mix(vec3(1.0), uColor / max(max(uColor.r, uColor.g), max(uColor.b, 0.001)), 0.35);
  float corner = smoothstep(0.5, 1.4, length(p / uSize * 2.0 - 1.0));
  float far = smoothstep(0.6, 1.8, length(still));
  float shade = clamp(0.6 * far + 0.4 * corner, 0.0, 1.0);
  vec3 ambient = mix(vec3(0.8), vec3(0.4, 0.46, 0.6), shade) * tint;
  vec3 steady = firelit(base, ambient, still, 1.0);
  float sway = 0.03 * s * uFlicker * flicker(0.0, 4.1);
  float reach = 1.0 + 0.12 * uFlicker * flicker(0.0, 0.0);
  float lick = 1.0 + 0.1 * uFlicker * flicker(0.4 * p.x / s, 2.3);
  vec3 flickering = firelit(base, ambient, (p - fire - vec2(sway, 0.0)) / (radii * reach), lick);
  float swing = abs(luminance(flickering) - luminance(steady));
  vec3 lit = steady + (flickering - steady) / (1.0 + swing / 0.035);
  gl_FragColor = vec4(mix(base, lit, uIntensity), 1.0);
}
"""
    }
}

/**
 * The firelight's settings in [params], with the ranges and defaults the
 * Dart effect settings catalog gives them, so an effect that holds none draws
 * as a new one does.
 */
class FirelightSettings(params: Map<String, Any?>) {

    /** The fire's colour, from `color` (ARGB), amber by default. */
    val color = ShaderVideoEffect.colorOf(params, "color", 0xFFFF8A2E)

    /**
     * Where the fire sits along the bottom edge, from `centerX` (0–1), as a
     * share of the width from the left.
     */
    val center = ShaderVideoEffect.numberOf(params, "centerX", 0.35f, 0f, 1f)

    /** How far up the glow rises, from `reach` (0.25–1), as a share of the height. */
    val reach = ShaderVideoEffect.numberOf(params, "reach", 0.55f, 0.25f, 1f)

    /**
     * How strongly the fire flickers, from `flicker` (0–2), as a share of the
     * default; 0 holds it steady.
     */
    val flicker = ShaderVideoEffect.numberOf(params, "flicker", 1f, 0f, 2f)

    /**
     * How fast it flickers, from `speed` (0–3), as a share of the default; 0
     * holds it still.
     */
    val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f)

    /**
     * How long the effect's window lasts, from `durationUs`, in seconds, which
     * its flicker loops over; 0 when the window is not known, and then it
     * does not loop.
     */
    val loopSeconds =
        (((params[EffectFade.DURATION_PARAM] as? Number)?.toDouble() ?: 0.0) / 1_000_000.0)
            .coerceAtLeast(0.0)
            .toFloat()
}
