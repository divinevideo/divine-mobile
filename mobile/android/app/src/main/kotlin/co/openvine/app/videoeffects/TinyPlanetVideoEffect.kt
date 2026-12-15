package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.roundToInt

/**
 * Tiny planet: the picture is rolled up into a little planet, its bottom edge
 * squeezed into the middle as the ground and its top edge running round it as
 * the sky.
 *
 * Each pixel's distance from the middle picks a row of the picture and its
 * direction a column. The picture wraps the top half of the planet and its
 * mirror image the bottom half, so its left and right edges, which in an
 * ordinary video never match, meet themselves and the planet has no seam:
 * what stands in the middle of the picture stands on top of the planet and
 * hangs upside down below it. The planet is a circle in pixels, half the
 * shorter side across at the default size, so it stays round in a tall or a
 * wide frame. Its radius maps onto the height along a curve that gives the
 * sky more room than the ground, as a photo of a tiny planet does, more so as
 * the intensity rises. Beyond the top edge the sky goes on, mirrored back, the
 * further out the less of the picture's top it shows, up to 40% of it, so a
 * tall frame's corners show sky, never smeared edge pixels.
 *
 * As the effect fades in the picture rolls up from flat: its rows bend into
 * ever tighter arcs around a centre that rises from far below the frame to
 * its middle, until the bottom edge closes into the planet's core; fading out
 * unrolls it.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the planet squeezes the ground into its middle), `size` (0.5–2: the planet,
 * as a share of half the shorter side), `angle` (-180–180: how far it is
 * turned clockwise, in degrees), `spin` (0–3: how many whole turns it spins
 * through over its window), `direction` (-1 to spin it anticlockwise) and
 * `durationUs`, how long its window lasts, so a spin over the whole video ends
 * where it began and loops without a jump. It turns with the time since the
 * effect started, so it stands at the same angle in the preview and in the
 * export, and nothing in it flashes. `fadeInUs` and `fadeOutUs` roll it up
 * and unroll it; see [EffectFade]. Following the sound rolls it up and flat,
 * and its angle with it, while its spin keeps turning steadily.
 */
class TinyPlanetVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    // The spin rolls in and out with the fades alone: scaled by the sound, a
    // loud or quiet stretch late in the window would swing it several turns.
    private val spinFade = EffectFade.of(params - EffectFade.SOUND_LEVELS_PARAM)

    private val size = numberOf(params, "size", 1f, 0.5f, 2f)

    private val turn = TinyPlanetTurn(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val rolled = if (intensity > 0f) fade.at(effectTimeUs) else 0f
        val spun = if (intensity > 0f) spinFade.at(effectTimeUs) else 0f
        shader.setFloat("uIntensity", intensity)
        // No intensity leaves the frame flat, as iOS and macOS skip drawing it.
        shader.setFloat("uFade", rolled)
        shader.setFloat("uRadius", size)
        shader.setFloat("uAngle", turn.at(effectTimeUs, rolled.toDouble(), spun.toDouble()))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.tinyPlanet"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> TinyPlanetVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> TinyPlanetVideoEffect(params) }
        }

        // `f` is how far the picture has rolled up. Its width wraps `span`
        // radians of a circle around a centre `top` below where its top
        // middle lands, which rises from the frame's top to the planet's;
        // `band` is how far its bottom row lies inside its top one. As `f`
        // shrinks towards 0 the circle grows without bound and both scales go
        // back to 1, so the picture lies flat. `x` is the pixel's distance
        // out from the centre, 0 at the bottom row and 1 at the top one,
        // worked out without subtracting two large radii, which loses the
        // pixel at a small `f`. `g` keeps the picture's own columns at their
        // width and squeezes its mirrored continuation into the rest of the
        // turn, so the two always meet without a seam below the planet. Flat
        // and unturned it passes the frame through; flattened by silence
        // while it spins, it keeps turning.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uFade;
uniform float uRadius;
uniform float uAngle;

float mirrored(float x) {
  return 1.0 - abs(1.0 - (x - 2.0 * floor(0.5 * x)));
}

void main() {
  vec2 p = vTexCoord * uSize;
  if (uFade <= 0.0 && uAngle == 0.0) {
    gl_FragColor = vec4(tap(p), 1.0);
    return;
  }
  float pi = 3.14159265;
  float f = max(uFade, 0.001);
  float radius = 0.5 * uRadius * min(uSize.x, uSize.y);
  vec2 middle = 0.5 * uSize;
  float a = uAngle;
  vec2 m = p - middle;
  p = middle + vec2(cos(a) * m.x - sin(a) * m.y, sin(a) * m.x + cos(a) * m.y);
  float span = pi * f;
  float top = uSize.x * pow(pi * radius / uSize.x, f) / span;
  float band = top * (1.0 - pow(max(1.0 - f, 0.000001), pi * uSize.y / uSize.x));
  vec2 e = p - vec2(middle.x, mix(uSize.y, middle.y + radius, f));
  float dy = e.y + top;
  float r = length(vec2(e.x, dy));
  float x = 1.0 + (dot(e, e) + 2.0 * e.y * top) / ((r + top) * band);
  float phi = abs(e.x) + abs(dy) < 0.0001 ? 0.0 : atan(e.x, dy);
  float side = abs(phi);
  float halfSpan = 0.5 * span;
  float g = side <= halfSpan ? side / span : 0.5 + 0.5 * (side - halfSpan) / (pi - halfSpan);
  float u = 0.5 + sign(phi) * g;
  float k = max(2.0 * uIntensity * f, 0.001);
  float v = atan(k * x) / atan(k);
  if (x > 1.0) {
    float slope = k / ((1.0 + k * k) * atan(k));
    v = 1.0 + 0.4 * 0.63662 * atan(1.5708 * slope * (x - 1.0) / 0.4);
  }
  gl_FragColor = vec4(tap(vec2(mirrored(u), mirrored(v)) * uSize), 1.0);
}
"""
    }
}

/**
 * How far the tiny planet is turned at a moment of its window, in radians
 * clockwise: its `angle`, plus `spin` whole turns, `direction` -1 the other
 * way, spread evenly over its `durationUs` window, or over
 * [NATURAL_WINDOW_US] when it has none. Mirrors the Swift `TinyPlanetTurn`.
 */
class TinyPlanetTurn(params: Map<String, Any?>) {

    private val angle =
        ShaderVideoEffect.numberOf(params, "angle", 0f, -180f, 180f) * PI / 180

    private val turns = ShaderVideoEffect.numberOf(params, "spin", 0f, 0f, 3f).roundToInt()

    private val direction = ShaderVideoEffect.directionOf(params).toDouble()

    private val windowUs: Double =
        (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
            ?.takeIf { it.isFinite() && it > 0 }
            ?: NATURAL_WINDOW_US.toDouble()

    /**
     * The planet's turn [effectTimeUs] after its window started, its angle
     * scaled by [rolled] and its spin by [spun].
     */
    fun at(effectTimeUs: Long, rolled: Double = 1.0, spun: Double = rolled): Float {
        if (turns == 0) return (angle * rolled).toFloat()
        val spin = 2 * PI * direction * turns * (effectTimeUs / windowUs)
        val scaled = angle * rolled + spin * spun
        // Reduce mod 2*PI after scaling so whole turns never jump below 1.
        val turnsOut = scaled / (2 * PI)
        return (2 * PI * (turnsOut - Math.floor(turnsOut))).toFloat()
    }

    companion object {
        /** The window the turns spread over when its length is unknown. */
        const val NATURAL_WINDOW_US = 6_000_000L
    }
}
