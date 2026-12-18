package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.roundToLong

/**
 * Speed lines: comic-style lines rush in from the edges of the frame towards
 * a centre, all the time or in a burst on each beat.
 *
 * Each line is a thin wedge in its own slice of the turn around the centre,
 * at its own angle in its slice, its own thickness and reaching its
 * own way in. It rushes in from the edge, its point easing out to where it
 * reaches in over the first quarter of its life, and fades over the rest. A
 * line's place along its ray is measured as a share of the way from the centre
 * to the frame's edge, so every line starts at the edge however far it is.
 * All the time each line lives [SpeedLines.CYCLE_US] at its own phase; on the
 * beat they all rush in at once, up to 60 ms apart, and fade within
 * [SpeedLines.BURST_US]. Each new life of a line, a new cycle or a new beat,
 * takes new values from Dave Hoskins' "hash without sine", with 3.33 in place
 * of its 33.33, as the blasts use it. Even at their thickest and longest the
 * lines cover under a quarter of the picture, so they do not flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the lines show), `color` (an ARGB integer, white by default),
 * `centerX` and `centerY` (0–1: where they point; the middle by default),
 * `count` (16–96: how many lines; 48 by default), `width` (0.4–1.5: how thick
 * they are, as a share of the default), `reach` (0.2–0.9: how far in the
 * longest reach, as a share of the way to the centre; 0.55 by default),
 * `speed` (0.25–2: how fast they rush in all the time, as a share of the
 * default), `durationUs`, how long its window lasts, into which a whole number
 * of cycles fits so the lines loop without a jump, and, for an effect on the
 * beat, `beatsUs`: the beats, in microseconds after the effect's start.
 * `fadeInUs` and `fadeOutUs` fade them in and out; see [EffectFade].
 * `centerPath` moves the centre along a followed object; see [EffectCenter].
 */
class SpeedLinesVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val center = EffectCenter.of(params)

    private val color = colorOf(params, "color", DEFAULT_COLOR)

    private val lines = numberOf(params, "count", 48f, 16f, 96f).let { floor(it + 0.5f) }

    private val width = numberOf(params, "width", 1f, 0.4f, 1.5f)

    private val reach = numberOf(params, "reach", 0.55f, 0.2f, 0.9f)

    private val speed = numberOf(params, "speed", 1f, 0.25f, 2f)

    private val loopUs = (params[EffectFade.DURATION_PARAM] as? Number)?.toLong() ?: 0L

    private val beatsUs = BlurHits.beatsOf(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val burst = SpeedLines.burst(beatsUs, effectTimeUs)
        val shows = beatsUs == null || burst[0] in 0f..SpeedLines.LAST_BURST_SECONDS
        shader.setFloat("uIntensity", if (shows) intensity * fade.at(effectTimeUs) else 0f)
        shader.setFloats("uCenter", center.at(effectTimeUs))
        shader.setFloat("uLines", lines)
        shader.setFloats("uColor", color)
        shader.setFloat("uWidth", width)
        shader.setFloat("uReach", reach)
        shader.setFloats("uClock", SpeedLines.clock(effectTimeUs, loopUs, speed))
        shader.setFloats("uBurst", burst)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.speedLines"

        /** The lines' colour unless the user picked another: white. */
        const val DEFAULT_COLOR = 0xFFFFFFFFL

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> SpeedLinesVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> SpeedLinesVideoEffect(params) }
        }

        // `rho` is how far a pixel lies from the centre, as a share of the way
        // to the frame's edge along its ray; `slot` the angle each line has to
        // itself, and `k` the line of a slot, one either side of the pixel's
        // own checked too. A line lives from `age` 0 to 1: its point rushes in
        // from the edge to `tip` over the first quarter and it fades over the
        // rest. `hw` is its half width, as an angle, at the pixel.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uCenter;
uniform float uLines;
uniform vec3 uColor;
uniform float uWidth;
uniform float uReach;
uniform vec2 uClock;
uniform vec2 uBurst;

float hash(vec2 q) {
  vec3 r = fract(vec3(q.xyx) * 0.1031);
  r += dot(r, r.yzx + 3.33);
  return fract((r.x + r.y) * r.z);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 picture = tap(p);
  vec2 c = vec2(uCenter.x, 1.0 - uCenter.y) * uSize;
  vec2 v = p - c;
  float r = length(v);
  if (uIntensity <= 0.0 || r < 1.0) {
    gl_FragColor = vec4(picture, 1.0);
    return;
  }
  vec2 u = v / r;
  float ex = u.x > 0.0 ? (uSize.x - c.x) / u.x : (u.x < 0.0 ? -c.x / u.x : 1.0e6);
  float ey = u.y > 0.0 ? (uSize.y - c.y) / u.y : (u.y < 0.0 ? -c.y / u.y : 1.0e6);
  float rho = r / max(min(ex, ey), 1.0);
  float slot = 6.2831853 / uLines;
  float a = atan(v.y, v.x) + 3.1415927;
  float k0 = floor(a / slot);
  float cover = 0.0;
  for (int j = -1; j <= 1; j++) {
    float k = k0 + float(j);
    k -= uLines * floor(k / uLines);
    float age;
    float seed;
    if (uBurst.x >= 0.0) {
      age = (uBurst.x - 0.06 * hash(vec2(k, -1.0))) / 0.5;
      seed = uBurst.y;
    } else {
      float tau = uClock.x + hash(vec2(k, -2.0));
      float n = floor(tau);
      age = tau - n;
      seed = n - uClock.y * floor(n / uClock.y);
    }
    if (age >= 0.0 && age < 1.0) {
      float tip = 1.0 - uReach * (0.55 + 0.45 * hash(vec2(k + 157.0, seed)));
      float rush = min(age / 0.25, 1.0);
      rush = 1.0 - (1.0 - rush) * (1.0 - rush);
      float front = mix(1.0, tip, rush);
      float fade = 1.0 - smoothstep(0.25, 1.0, age);
      float hw = 0.15 * uWidth * slot * (0.35 + 0.65 * hash(vec2(k + 313.0, seed)))
        * max(rho - front, 0.0) / (1.0 - tip);
      float d = a - (k + 0.5 + 0.7 * (hash(vec2(k, seed)) - 0.5)) * slot;
      d -= 6.2831853 * floor(d / 6.2831853 + 0.5);
      cover = max(cover, clamp(r * (hw - abs(d)) + 0.5, 0.0, 1.0) * fade);
    }
  }
  gl_FragColor = vec4(mix(picture, uColor, cover * uIntensity), 1.0);
}
"""
    }
}

/**
 * When the speed lines rush in. Mirrors the Swift `SpeedLines`.
 *
 * All the time each line lives [CYCLE_US], at the speed set, and a whole number
 * of lives fits into the effect's window, so one over the whole video loops
 * without a jump; the shader takes a line's values from its life's number
 * counted around the loop. On the beat every line rushes in on each beat, up
 * to [STAGGER_US] after it, and is gone [BURST_US] later; before the first beat
 * there are none.
 */
object SpeedLines {
    /** How long a line lives all the time, at the default speed. */
    const val CYCLE_US = 500_000L

    /** How long the lines of one beat take to rush in and fade. */
    const val BURST_US = 500_000L

    /** How long after a beat the last of its lines starts to rush in, at most. */
    const val STAGGER_US = 60_000L

    /** The seconds after a beat by which all its lines are gone. */
    const val LAST_BURST_SECONDS = (BURST_US + STAGGER_US) / 1_000_000f

    /** The loop of lines whose window is unknown: the longest video. */
    const val DEFAULT_LOOP_US = 6_300_000L

    /**
     * How many lives of the lines have passed [effectTimeUs] after the effect
     * started, counted around a loop [loopUs] long, and how many fit into the
     * loop at [speed]: the whole number nearest to how many would at that
     * speed, at least one.
     */
    fun clock(effectTimeUs: Long, loopUs: Long, speed: Float): FloatArray {
        val loop = if (loopUs > 0L) loopUs else DEFAULT_LOOP_US
        val cycles = max(1L, (loop * speed.toDouble() / CYCLE_US).roundToLong()).toDouble()
        val share = effectTimeUs.toDouble() / loop
        return floatArrayOf(((share - floor(share)) * cycles).toFloat(), cycles.toFloat())
    }

    /**
     * The seconds since the last of [beatsUs] at or before [effectTimeUs], and
     * its number, from 0; -1 and 0 all the time, without beats, or before the
     * first.
     */
    fun burst(beatsUs: LongArray?, effectTimeUs: Long): FloatArray {
        val index = beatsUs?.indexOfLast { it <= effectTimeUs } ?: -1
        if (index < 0) return floatArrayOf(-1f, 0f)
        return floatArrayOf((effectTimeUs - beatsUs!![index]) / 1_000_000f, index.toFloat())
    }
}
