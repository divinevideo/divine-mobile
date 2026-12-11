package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.exp
import kotlin.math.min

/**
 * Heartbeat: the picture pumps in a double pulse, a strong beat and a weaker
 * one, like a pounding heart in a tense moment, while a red vignette swells in
 * its corners with each.
 *
 * How far it pumps and swells comes from [HeartbeatPulse], on the CPU. The
 * shader zooms the picture in towards its middle by up to 4% on the lub at the
 * default punch, and darkens and reddens its corners: always a little while
 * the effect plays, deeper and slightly further in as the vignette swells.
 * Where the picture is dark the vignette glows red instead, so it shows on
 * any picture. The swell stays in the corners, so even at full strength on the
 * fastest beat it changes too little of the picture to count as a flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strong it is), `strikesUs`, when each beat starts, in microseconds after the
 * effect's start, `hitUs`, how long one beat lasts, and `punch` (0–2: how far
 * the picture pumps, as a share of the default). The Dart side times the
 * beats, on the beat of the music, once or again and again, as it does the
 * bass hits; see [BassHits]. `fadeInUs`, `fadeOutUs` and `durationUs` soften it
 * towards the ends of the effect's window; see [EffectFade].
 */
class HeartbeatVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val punch = HitLook(params, defaultColor = 0L).punch

    private val beatsUs = LightningStrikes.strikesOf(params)

    private val beatUs = BassHits.hitOf(params, HeartbeatPulse.BEAT_US)

    private val fade = EffectFade.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val age = BassHits.ageOf(
            beatsUs, beatUs, HeartbeatPulse.BEAT_US, effectTimeUs, fitToNextHit = true,
        )?.toDouble()
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uPump", if (age == null) 0f else (punch * HeartbeatPulse.pumpAt(age)).toFloat())
        shader.setFloat("uSwell", if (age == null) 0f else HeartbeatPulse.swellAt(age).toFloat())
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.heartbeat"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> HeartbeatVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> HeartbeatVideoEffect(params) }
        }

        // `d` is 1 at the middle of each edge and about 1.41 in the corners,
        // whatever the frame's shape. `k` is how far a pixel turns towards the
        // vignette's red, and `luma` lets the red glow where the picture is
        // dark. At no intensity each pixel is read as it is.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uPump;
uniform float uSwell;

void main() {
  if (uIntensity <= 0.0) {
    gl_FragColor = vec4(texture2D(uFrame, vTexCoord).rgb, 1.0);
    return;
  }
  vec2 p = vTexCoord * uSize;
  vec2 m = uSize * 0.5;
  float zoom = 1.0 + 0.04 * uIntensity * uPump;
  vec3 color = tap(m + (p - m) / zoom);
  float d = length(p / uSize * 2.0 - 1.0);
  float mask = smoothstep(0.9 - 0.1 * uSwell, 1.42, d);
  float k = uIntensity * (0.45 + 0.35 * uSwell) * mask * mask;
  float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
  color = color * mix(vec3(1.0), vec3(0.75, 0.08, 0.1), k) +
    vec3(0.3, 0.0, 0.018) * (k * (1.0 - luma));
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
    }
}

/**
 * How one beat of the heartbeat plays out. Mirrors the Swift and Dart
 * `HeartbeatPulse`.
 *
 * A beat is a lub-dub: a strong pulse, then, [DUB_SECONDS] later, a weaker
 * one. Each pulse rises within a few hundredths of a second and dies away over
 * the next tenths. The picture pumps in with each ([pumpAt]), the dub
 * [DUB_PUMP] as far as the lub, and the red vignette swells with each, more
 * slowly ([swellAt]). Both ease to nothing over the last fifth of a second of
 * the beat's [BEAT_US], so one beat ends where the next starts.
 */
object HeartbeatPulse {
    /** How long one beat's own animation lasts: about 86 beats a minute. */
    const val BEAT_US = 700_000L

    private const val BEAT_SECONDS = BEAT_US / 1_000_000.0

    /** How long after the lub the dub comes. */
    const val DUB_SECONDS = 0.24

    /** How long each pulse takes to pump the picture in, and to swell the vignette, all the way. */
    const val PUMP_RISE_SECONDS = 0.045
    const val SWELL_RISE_SECONDS = 0.07

    /** How far the dub pumps the picture in, and swells the vignette, as shares of the lub. */
    const val DUB_PUMP = 0.65
    const val DUB_SWELL = 0.8

    /** When the beat starts easing to nothing. */
    const val EASE_OUT_SECONDS = 0.5

    /** How far the picture is pumped in [seconds] into the beat, 0 to 1. */
    fun pumpAt(seconds: Double): Double =
        (pulse(seconds, PUMP_RISE_SECONDS) + DUB_PUMP * pulse(seconds - DUB_SECONDS, PUMP_RISE_SECONDS)) *
            easeOut(seconds)

    /** How far the vignette has swollen [seconds] into the beat, 0 to 1. */
    fun swellAt(seconds: Double): Double =
        min(1.0, pulse(seconds, SWELL_RISE_SECONDS) + DUB_SWELL * pulse(seconds - DUB_SECONDS, SWELL_RISE_SECONDS)) *
            easeOut(seconds)

    /** A pulse [seconds] after it started that peaks at 1 after [rise] and dies away: none before it starts. */
    private fun pulse(seconds: Double, rise: Double): Double {
        if (seconds <= 0) return 0.0
        val x = seconds / rise
        return x * exp(1 - x)
    }

    /** 1 until [EASE_OUT_SECONDS], then down to 0 along a smoothstep by the end of the beat. */
    private fun easeOut(seconds: Double): Double {
        val t = ((seconds - EASE_OUT_SECONDS) / (BEAT_SECONDS - EASE_OUT_SECONDS)).coerceIn(0.0, 1.0)
        return 1 - t * t * (3 - 2 * t)
    }
}
