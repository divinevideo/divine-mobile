package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.abs
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToLong

/**
 * Hologram: the picture as a translucent cyan-blue projection from a sci-fi
 * hologram emitter, with drifting scanlines, a slight colour offset, a soft
 * glow on its outlines, a band that rolls down through it and now and then a
 * flicker.
 *
 * The brightness becomes the beam's colour over a dark blue, so dark parts
 * turn see-through. Red, green and blue each read the picture a little apart
 * sideways, which fringes its outlines, and the outlines, found where the
 * brightness changes, glow paler on top. Soft scanlines drift slowly upward.
 *
 * The band and the flickers move with the time since the effect started,
 * counted around its window, `durationUs` (see [Hologram.clock]): the band
 * rolls through a whole number of times and the flickers sit at the same
 * places in each pass, so an effect over the whole video loops without a jump.
 *
 * It keeps its flicker and band gentle and slow (WCAG 2.3.1). The band
 * passes any one place at most once every [Hologram.BAND_GAP_US] of a longer
 * window, or once a loop in a shorter one. A flicker dims the beam by at
 * most 3 %, jumps it sideways by at most 0.6 % of the shorter side and adds
 * interference stripes whose mean is zero, and flickers are at least
 * [Hologram.FLICKER_SLOT_US] apart, so even where the jump moves fine detail it
 * flickers at most twice a second. With a bright beam colour on a frame up
 * to 540 pixels on its shorter side, the scanlines are exactly 3 pixels
 * apart and the beam clips at full brightness, so the picture's mean
 * brightness can swing by about a tenth as they drift. That, and a loop
 * under a second, is left to the flash check every video goes through
 * before posting.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into the hologram), `color` (the beam's colour, as an ARGB
 * integer: cyan-blue by default), `scanlines` (0–2: how dark the gaps between
 * the scanlines are, as a share of the default), `fringe` (0–2: how far the
 * colours part, as a share of the default) and `flicker` (0–2: how strongly
 * the band and the flickers show, as a share of the default; 0 holds the
 * hologram steady). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength
 * in and out.
 */
class HologramVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val color = colorOf(params, "color", DEFAULT_COLOR)

    private val scanlines = numberOf(params, "scanlines", 1f, 0f, 2f)

    private val fringe = numberOf(params, "fringe", 1f, 0f, 2f)

    private val flicker = numberOf(params, "flicker", 1f, 0f, 2f)

    private val loopUs = (params[EffectFade.DURATION_PARAM] as? Number)?.toLong() ?: 0L

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val clock = Hologram.clock(effectTimeUs, loopUs, flicker.toDouble())
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uColor", color)
        shader.setFloat("uScanlines", scanlines)
        shader.setFloat("uFringe", fringe)
        shader.setFloat("uScan", clock[0])
        shader.setFloats("uBand", floatArrayOf(clock[1], clock[2]))
        shader.setFloat("uGain", clock[3])
        shader.setFloat("uJitter", clock[4])
        shader.setFloats("uStripes", floatArrayOf(clock[5], clock[6]))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.hologram"

        /** The beam's colour unless the user picks another, as an ARGB integer. */
        private const val DEFAULT_COLOR = 0xFF40D0FF

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> HologramVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> HologramVideoEffect(params) }
        }

        // `s` is the frame's shorter side and `e` a pixel of a 540p frame, in
        // pixels. The band is a bell 0.035 of the height wide either side of
        // its centre, which shifts the beam sideways and brightens it. Each of
        // red, green and blue reads the brightness `f` apart; the outlines are
        // where it changes over `g` either way. The scanlines are 3 `e` apart
        // and the interference stripes 8 `e`. The brightness is clamped
        // before its power, which GLSL and Metal leave undefined for a
        // negative base.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec3 uColor;
uniform float uScanlines;
uniform float uFringe;
uniform float uScan;
uniform vec2 uBand;
uniform float uGain;
uniform float uJitter;
uniform vec2 uStripes;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  float d = (p.y / uSize.y - uBand.x) / 0.035;
  float band = uBand.y * exp(-d * d);
  vec2 q = p + vec2((uJitter + 0.02 * band) * s, 0.0);
  vec2 f = vec2(2.0 * e * uFringe, 0.0);
  vec2 g = vec2(4.0 * e, 0.0);
  vec3 bright = vec3(luma(tap(q + f)), luma(tap(q)), luma(tap(q - f)));
  vec3 level = pow(clamp(bright, 0.0, 1.0), vec3(0.8));
  float gx = luma(tap(q + g)) - luma(tap(q - g));
  float gy = luma(tap(q + g.yx)) - luma(tap(q - g.yx));
  float edge = smoothstep(0.04, 0.4, length(vec2(gx, gy)));
  float lines = 0.5 + 0.5 * cos(6.2831853 * (p.y / (3.0 * e) + uScan));
  float scan = 1.0 - min(0.4 * uScanlines, 0.8) * lines;
  float stripes = 1.0 + uStripes.x * sin(6.2831853 * (p.y / (8.0 * e) + uStripes.y));
  vec3 beam = uColor * (0.1 + level) + mix(uColor, vec3(1.0), 0.5) * 0.5 * edge;
  vec3 holo = vec3(0.01, 0.03, 0.06) + beam * scan * stripes * uGain * (1.0 + 0.25 * band);
  gl_FragColor = vec4(mix(tap(p), clamp(holo, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}

/**
 * When the hologram's band rolls and when it flickers: shared by the export
 * and the editor preview. Mirrors the Swift `Hologram`.
 */
object Hologram {
    /** The loop of a hologram whose window is unknown: the longest video. */
    const val DEFAULT_LOOP_US = 6_300_000L

    /** How many scanlines drift past a point each second. */
    const val SCANLINES_PER_SECOND = 2.0

    /**
     * The least time between two passes of the band, unless the window is
     * shorter: a whole number of passes fits into the window.
     */
    const val BAND_GAP_US = 2_400_000L

    /**
     * The least time between two flickers: the window is cut into a whole
     * number of slots at least this long, and a flicker can only start at the
     * same point of each. A window shorter than one slot never flickers.
     */
    const val FLICKER_SLOT_US = 500_000L

    /** How long a flicker lasts. */
    const val FLICKER_US = 100_000L

    /** How far into its slot a flicker starts, as a share of the slot. */
    const val FLICKER_START = 0.35

    /**
     * Which slots flicker, eight at a time, and how hard: 0 for none, and for
     * the others the share of the strongest flicker, its sign the way the beam
     * jumps sideways. Three in eight, so about one flicker every 1.3 s.
     */
    val FLICKERS = doubleArrayOf(0.9, 0.0, 0.0, -0.6, 0.0, 1.0, 0.0, 0.0)

    /** How far the strongest flicker dims the beam, at a `flicker` of 1. */
    const val DIP = 0.015

    /**
     * How far the strongest flicker jumps the beam sideways, at a `flicker`
     * of 1, as a share of the frame's shorter side.
     */
    const val JITTER = 0.003

    /** How strong the strongest flicker's interference stripes are, at a `flicker` of 1. */
    const val STRIPES = 0.12

    /**
     * The hologram [effectTimeUs] after the effect started, counted around a
     * loop [loopUs] long, with its `flicker` at [flicker]: how far the
     * scanlines have drifted, as a share of their spacing; where the band's
     * centre is, as a share of the frame's height from the bottom (above the
     * top before it rolls in, below the bottom after it rolls out); how
     * strongly it shows; and, during a flicker, how bright the beam is, how
     * far it jumps sideways as a share of the shorter side, and how strong
     * its interference stripes are and where they lie, as a share of their
     * spacing. Outside a flicker the beam is at full brightness, in place and
     * without stripes.
     */
    fun clock(effectTimeUs: Long, loopUs: Long, flicker: Double): FloatArray {
        val loop = if (loopUs > 0L) loopUs else DEFAULT_LOOP_US
        val share = fract(effectTimeUs.toDouble() / loop)
        val scanlines = max(1L, (loop * SCANLINES_PER_SECOND / 1_000_000.0).roundToLong())
        val bands = max(1L, loop / BAND_GAP_US)
        val scan = fract(share * scanlines)
        val band = 1.15 - 1.3 * fract(share * bands)
        var gain = 1.0
        var jitter = 0.0
        var stripes = 0.0
        var phase = 0.0
        val slots = loop / FLICKER_SLOT_US
        if (slots > 0L) {
            val slotUs = loop.toDouble() / slots
            val at = share * loop
            val slot = minOf(floor(at / slotUs).toLong(), slots - 1)
            val into = at - slot * slotUs - FLICKER_START * slotUs
            val strength = FLICKERS[(slot % FLICKERS.size).toInt()]
            if (strength != 0.0 && into >= 0.0 && into < FLICKER_US) {
                gain = 1.0 - DIP * flicker * abs(strength)
                jitter = JITTER * flicker * strength
                stripes = STRIPES * flicker * abs(strength)
                phase = fract(0.618 * slot)
            }
        }
        return floatArrayOf(
            scan.toFloat(),
            band.toFloat(),
            flicker.toFloat(),
            gain.toFloat(),
            jitter.toFloat(),
            stripes.toFloat(),
            phase.toFloat(),
        )
    }

    private fun fract(x: Double): Double = x - floor(x)
}
