package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.roundToLong

/**
 * Rainbow cycle: every hue of the picture turns slowly round the colour
 * wheel, red through yellow, green, cyan, blue and magenta back to red, while
 * its luminance stays exactly where it was.
 *
 * It works in linear light. A colour is its luminance, as grey, plus a colour
 * part that adds no luminance; the colour part is turned round the axis of
 * the luminance weights, which keeps it adding none. A turned colour that
 * leaves the range a screen can show is pulled towards the grey of its
 * luminance until it fits, so it loses some colour but never brightens or
 * darkens. The intensity mixes the turned colours over the picture, in linear
 * light too, so it does not move the luminance either.
 *
 * It must not flash (WCAG 2.3.1). Only the hue moves, so the general flash
 * rule, which follows luminance, cannot trip. The red flash rule can: on a
 * saturated red picture the reds come and go once a turn, one rise and one
 * fall of the red the flash detector follows. It flags seven such
 * changes within a second, so [RainbowCycle.MAX_TURNS_PER_SECOND] keeps the
 * cycle far below that, however its speed and window are set, and a window
 * shorter than [RainbowCycle.MIN_CYCLE_SECONDS] holds the hues still, at full
 * strength. The angle is worked out on the CPU from the effect's own time, so
 * the preview and the export turn alike.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * much of the turned colours is mixed over the picture) and those
 * [RainbowCycleSettings] reads. `fadeInUs`, `fadeOutUs` and `durationUs` fade
 * its strength in and out, except in a window too short to turn (see
 * [RainbowCycle.strengthAt]), and `durationUs` is the window a whole number of
 * turns is fitted into. It does not follow the sound; see
 * [RainbowCycle.fadeOf].
 */
class RainbowCycleVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = RainbowCycle.fadeOf(params)

    private val turnsPerSecond = RainbowCycleSettings(params).turnsPerSecond

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat(
            "uIntensity",
            intensity * RainbowCycle.strengthAt(fade, effectTimeUs, turnsPerSecond),
        )
        shader.setFloat("uAngle", RainbowCycle.angleAt(effectTimeUs, turnsPerSecond))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.rainbowCycle"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> RainbowCycleVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> RainbowCycleVideoEffect(params) }
        }

        // The picker tile's `shaders/rainbow_cycle.frag`, line for line.
        // `room` is how much of a colour part may be added to a grey before a
        // channel leaves 0 to 1.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uAngle;

const vec3 kLuma = vec3(0.2126, 0.7152, 0.0722);

float linearChannel(float c) {
  return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4);
}

vec3 linearRgb(vec3 c) {
  return vec3(linearChannel(c.r), linearChannel(c.g), linearChannel(c.b));
}

float srgbChannel(float c) {
  return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055;
}

float room(float y, float d) {
  return d > 0.0 ? (1.0 - y) / d : (d < 0.0 ? y / -d : 1.0);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 c = linearRgb(tap(p));
  float y = dot(c, kLuma);
  vec3 d = c - y;
  vec3 axis = normalize(kLuma);
  vec3 turned = d * cos(uAngle) + cross(axis, d) * sin(uAngle);
  float fit = min(1.0, min(room(y, turned.r), min(room(y, turned.g), room(y, turned.b))));
  vec3 cycled = clamp(y + turned * fit, 0.0, 1.0);
  vec3 lit = mix(c, cycled, uIntensity);
  gl_FragColor = vec4(srgbChannel(lit.r), srgbChannel(lit.g), srgbChannel(lit.b), 1.0);
}
"""
    }
}

/**
 * The rainbow cycle's settings in [params], with the range and default the
 * Dart effect settings catalog gives them, so an effect that holds none turns
 * as a new one does.
 */
class RainbowCycleSettings(params: Map<String, Any?>) {

    /**
     * How fast the hues turn, from `speed` (0.25–3), as a share of
     * [RainbowCycle.TURNS_PER_SECOND]. It stays a Double, as on iOS and macOS,
     * so both fit the same whole number of turns into a window: in a Float a
     * speed of 1.92 over 3.90625 s holds just under one and a half turns
     * instead of exactly that, and rounds to one turn instead of two.
     */
    val speed: Double =
        (params["speed"] as? Number)?.toDouble()?.takeUnless { it.isNaN() }?.coerceIn(0.25, 3.0)
            ?: 1.0

    /**
     * How long the effect's window lasts, from `durationUs`, in seconds; 0
     * when the window is not known.
     */
    val loopSeconds =
        (((params[EffectFade.DURATION_PARAM] as? Number)?.toDouble() ?: 0.0) / 1_000_000.0)
            .coerceAtLeast(0.0)

    /** How many turns a second the hues make; see [RainbowCycle.turnsPerSecond]. */
    val turnsPerSecond = RainbowCycle.turnsPerSecond(speed, loopSeconds)
}

/** How fast and how far the rainbow cycle turns the hues. */
object RainbowCycle {
    /** The turns a second at the default speed: one turn every five seconds. */
    const val TURNS_PER_SECOND = 0.2

    /**
     * The most turns a second the hues ever make, whatever the speed and the
     * window: the catalog's fastest speed, three times the default. A
     * saturated red then changes 1.2 times a second, one rise and one fall a
     * turn, where the flash detector flags seven changes within one.
     */
    const val MAX_TURNS_PER_SECOND = 3 * TURNS_PER_SECOND

    /**
     * Windows shorter than this hold the hues still instead of turning them.
     * A video that short loops more than twice a second, and a hue that
     * turned would swing back at every loop: on a saturated red, where a turn
     * of a single degree is a red change, three loops a second already make a
     * flash. Held still, the effect shows through the loop like any other
     * look, and at full strength; see [strengthAt].
     */
    const val MIN_CYCLE_SECONDS = 0.5

    /**
     * How far round the colour wheel the hues stand in a window too short to
     * turn them: a third of a turn, as the picker tile stands with reduced
     * motion.
     */
    const val STILL_TURN = 1.0 / 3

    /**
     * The turns a second at [speed] times the default, over a window
     * [loopSeconds] long, 0 when it is not known.
     *
     * Where a whole number of turns fits into the window, the nearest one is
     * taken, so an effect over the whole video ends where it began and loops
     * without a jump. Rounding up must not turn it faster than
     * [MAX_TURNS_PER_SECOND], so the whole number below is taken then; a
     * window too short for a single turn at that pace keeps the pace asked
     * for and jumps back once at the loop. A window shorter than
     * [MIN_CYCLE_SECONDS] gets 0: it does not turn at all.
     */
    fun turnsPerSecond(speed: Double, loopSeconds: Double): Double {
        if (loopSeconds > 0.0 && loopSeconds < MIN_CYCLE_SECONDS) return 0.0
        val wanted = (TURNS_PER_SECOND * speed).coerceIn(0.0, MAX_TURNS_PER_SECOND)
        if (loopSeconds <= 0.0) return wanted
        val nearest = (loopSeconds * wanted).roundToLong()
        val turns = if (nearest / loopSeconds <= MAX_TURNS_PER_SECOND) {
            nearest
        } else {
            floor(loopSeconds * wanted).toLong()
        }
        return if (turns >= 1) turns / loopSeconds else wanted
    }

    /**
     * The fades in [params], without the sound levels: the rainbow cycle does
     * not follow the sound, and the Dart editor offers it no sound to follow.
     * On a window too short for a whole turn the hues turn away from the
     * picture and jump back at every loop, two red changes a loop; the
     * sound's pulses, at most two a second, could add two more a loop, and a
     * half-second loop then changes a saturated red eight times a second,
     * past the seven the flash detector flags.
     */
    fun fadeOf(params: Map<String, Any?>): EffectFade =
        EffectFade.of(params - EffectFade.SOUND_LEVELS_PARAM)

    /**
     * How much of the effect's intensity shows [effectTimeUs] into its
     * window: what [fade] leaves of it while the hues turn, and all of it at a
     * [turnsPerSecond] of 0, in a window too short to turn them.
     *
     * A hue held still and faded in would swing the reds just as turning
     * does, at every loop of a video that short: the first frames of each
     * loop show the picture as it is and the next ones the turned hues. A
     * 0.3 s video of a saturated red faded in over 0.1 s flashes. Where the
     * hues turn, a fade is safe: they turn from where the picture is, and a
     * window at least [MIN_CYCLE_SECONDS] long loops at most twice a second,
     * so its reds rise and fall at most once a loop either way.
     */
    fun strengthAt(fade: EffectFade, effectTimeUs: Long, turnsPerSecond: Double): Float =
        if (turnsPerSecond > 0.0) fade.at(effectTimeUs) else 1f

    /**
     * How far round the colour wheel the hues have turned [effectTimeUs]
     * after the effect started, in radians from 0 up to a whole turn; at a
     * [turnsPerSecond] of 0, which only a window too short to turn gets, they
     * stand [STILL_TURN] round.
     */
    fun angleAt(effectTimeUs: Long, turnsPerSecond: Double): Float {
        val turns = if (turnsPerSecond > 0.0) {
            effectTimeUs / 1_000_000.0 * turnsPerSecond
        } else {
            STILL_TURN
        }
        return (2 * PI * (turns - floor(turns))).toFloat()
    }
}
