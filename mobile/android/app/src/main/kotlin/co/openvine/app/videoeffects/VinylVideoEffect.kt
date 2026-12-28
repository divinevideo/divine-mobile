package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.floor
import kotlin.math.max

/**
 * Vinyl: the picture is pressed on a record that turns under a tone arm, with
 * light on its grooves.
 *
 * The record is a circle in pixels with the middle of the picture across it,
 * dark in its grooves and plain on its label. Two beams of light lie across it
 * and stay where they are while it turns, faintly in the colours of a rainbow,
 * brighter on some grooves than on others. Around it the picture is out of
 * focus and dark.
 *
 * As the effect fades in, the record shrinks from the whole frame into place,
 * and the arm comes down last.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * brightly the grooves shine), `size` (0.5–2: how large the record is, as a
 * share of the default) and `speed` (0–3: how fast it turns, as a share of the
 * default; 0 holds it still). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out. `durationUs` is also what a whole number of turns is
 * fitted into; see [VinylTurn]. Following the sound, only the shine swells and
 * the record stays whole.
 */
class VinylVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    // The sound would otherwise unroll the record in every quiet stretch.
    private val formFade = EffectFade.of(params - EffectFade.SOUND_LEVELS_PARAM)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val turn = VinylTurn(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        // No intensity leaves the frame whole, as iOS and macOS skip drawing it.
        shader.setFloat("uFormed", if (intensity > 0f) formFade.at(effectTimeUs) else 0f)
        shader.setFloat("uScale", scale)
        shader.setFloat("uTurn", turn.at(effectTimeUs))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.vinyl"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> VinylVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> VinylVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/vinyl.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uFormed;
uniform float uScale;
uniform float uTurn;

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

// Distance to the segment from a to b.
float segment(vec2 p, vec2 a, vec2 b) {
  vec2 pa = p - a;
  vec2 ba = b - a;
  float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
  return length(pa - ba * h);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec2 c = 0.5 * uSize;
  float ready = uFormed * uFormed * (3.0 - 2.0 * uFormed);
  float full = 0.47 * s * uScale;
  float radius = mix(1.06 * length(c), full, ready);
  vec2 d = p - c;
  float r = length(d);
  // What lies around the record: the picture, out of focus and dark.
  vec3 around = vec3(0.0);
  vec2 dir = vec2(1.0, 0.0);
  for (int i = 0; i < 16; i++) {
    around += tap(p + 0.11 * s * ready * sqrt((float(i) + 0.5) / 16.0) * dir);
    dir = vec2(dir.x * -0.73736888 - dir.y * 0.67549029, dir.x * 0.67549029 + dir.y * -0.73736888);
  }
  around *= mix(1.0, 0.3, ready) / 16.0;
  float under = max(length(d + vec2(-0.015, 0.03) * s) - radius, 0.0);
  around *= 1.0 - 0.6 * ready * exp(-under / (0.045 * s));
  // The picture on the record, whole across it, turned with it.
  float cs = cos(uTurn * ready);
  float sn = sin(uTurn * ready);
  float zoom = mix(1.0, 0.495 * s / full, ready);
  vec3 disc = tap(c + zoom * vec2(cs * d.x + sn * d.y, cs * d.y - sn * d.x));
  float q = r / radius;
  float grooved = smoothstep(0.345, 0.355, q) * (1.0 - smoothstep(0.965, 0.975, q));
  // Bare rings between the tracks.
  float gap = exp(-abs(q - 0.52) / 0.004) + exp(-abs(q - 0.67) / 0.004) + exp(-abs(q - 0.84) / 0.004);
  float pitch = 0.0085 * s * uScale;
  float fine = clamp(0.4 * pitch - 0.8, 0.0, 1.0);
  float ring = floor(r / pitch);
  float wave = fine * cos(6.2831853 * r / pitch);
  float press = 0.6 + 0.8 * hash1(vec2(ring, 7.0)) * fine + 0.4 * (1.0 - fine);
  vec3 pressed = disc * (0.66 + 0.15 * wave) * (1.0 - 0.45 * min(gap, 1.0));
  // The light stays where it is while the record turns under it.
  vec2 n = d / max(r, 0.001);
  float lean = 0.03 * sin(uTurn);
  float beam = abs(dot(n, normalize(vec2(0.62 + lean, 0.78))));
  float beam2 = abs(dot(n, normalize(vec2(-0.93, 0.36 + lean))));
  float sheen = pow(beam, 20.0) + 0.6 * pow(beam2, 44.0) + 0.14 * pow(beam, 4.0);
  vec3 tint = 0.82 + 0.18 * cos(6.2831853 * (2.2 * q + vec3(0.0, 0.33, 0.67)));
  float lit = uIntensity * sheen * press * (0.8 + 0.3 * wave) * (1.0 - 0.7 * min(gap, 1.0));
  pressed += (1.0 - clamp(pressed, 0.0, 1.0)) * tint * 0.95 * lit;
  // The label in the middle, the hole and the rim.
  vec3 label = mix(disc, vec3(0.95, 0.94, 0.9), 0.85 * smoothstep(0.315, 0.32, q)) * (1.0 - 0.6 * exp(-abs(q - 0.35) / 0.005));
  vec3 record = mix(label, pressed, grooved);
  record *= 1.0 - 0.55 * smoothstep(0.965, 1.0, q);
  float hole = q * radius - 0.028 * full;
  float pin = clamp(0.5 - hole, 0.0, 1.0);
  record = mix(record, vec3(0.75, 0.77, 0.8) * (0.7 + 0.5 * n.y), pin);
  record *= 1.0 - 0.8 * exp(-abs(hole) / (0.006 * s));
  record = mix(disc, record, ready);
  vec3 color = mix(around, record, clamp(0.5 + radius - r, 0.0, 1.0));
  // The arm, once the record lies there: from its pivot to the needle.
  float arm = smoothstep(0.7, 1.0, ready);
  vec2 pivot = c + full * vec2(0.88, 1.08);
  vec2 bend = c + full * vec2(0.71, 0.48);
  vec2 head = c + full * vec2(0.47 + 0.004 * sin(uTurn), 0.27);
  vec2 cast0 = p + vec2(-0.012, 0.022) * s;
  float shadow = min(segment(cast0, pivot, bend), segment(cast0, bend, head));
  color *= 1.0 - 0.45 * arm * exp(-max(shadow - 0.008 * s, 0.0) / (0.01 * s));
  float tube = min(segment(p, pivot, bend), segment(p, bend, head)) - 0.0085 * s;
  vec3 metal0 = vec3(0.82, 0.84, 0.87) * (0.55 + 0.6 * clamp(-tube / (0.0085 * s), 0.0, 1.0));
  color = mix(color, metal0, arm * clamp(0.5 - tube, 0.0, 1.0));
  vec2 way = normalize(head - bend);
  vec2 e = p - head;
  vec2 shell = vec2(dot(e, vec2(-way.y, way.x)), dot(e, way));
  float cart = max(abs(shell.x) - 0.021 * s, abs(shell.y) - 0.038 * s);
  color = mix(color, vec3(0.13, 0.13, 0.15) + 0.25 * exp(-abs(cart + 0.004 * s) / (0.002 * s)), arm * clamp(0.5 - cart, 0.0, 1.0));
  float base = length(p - pivot) - 0.062 * s;
  vec3 plate = vec3(0.2, 0.2, 0.22) + 0.35 * exp(-abs(base + 0.012 * s) / (0.004 * s));
  color = mix(color, plate, arm * clamp(0.5 - base, 0.0, 1.0));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}

/**
 * How far the vinyl record has turned: clockwise, one turn every four seconds
 * at the default `speed`, and always a whole number of turns over the effect's
 * window, at least one, so a record over the whole video ends where it began
 * and loops without a jump.
 */
class VinylTurn(params: Map<String, Any?>) {

    private val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f).toDouble()

    private val windowUs: Double

    private val split: Double

    init {
        val rawDuration =
            (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
                ?.takeIf { it.isFinite() && it > 0 }
        windowUs = rawDuration ?: NATURAL_WINDOW_US
        var fadeIn =
            (params[EffectFade.FADE_IN_PARAM] as? Number)?.toDouble()
                ?.takeIf { it.isFinite() && it > 0 } ?: 0.0
        var fadeOut =
            if (rawDuration != null) {
                (params[EffectFade.FADE_OUT_PARAM] as? Number)?.toDouble()
                    ?.takeIf { it.isFinite() && it > 0 } ?: 0.0
            } else {
                0.0
            }
        val total = fadeIn + fadeOut
        if (rawDuration != null && total > rawDuration) {
            fadeIn *= rawDuration / total
            fadeOut *= rawDuration / total
        }
        // Switch between winding from the start and winding back to the end in
        // the middle of the stretch where the record is fully formed, so the
        // full-turn shift happens at ready == 1 even when a fade reaches past
        // the window's midpoint.
        split = ((fadeIn + (windowUs - fadeOut)) / (2.0 * windowUs)).coerceIn(0.0, 1.0)
    }

    /**
     * The record's turn, in radians, [effectTimeUs] after its window started.
     *
     * It counts from the window's start while fading in and from its end while
     * fading out, switching where the record is fully formed so a fade that
     * scales it winds the record up from level and back to it without a jump.
     */
    fun at(effectTimeUs: Long): Float {
        if (speed == 0.0) return 0f
        val turns = max(1.0, floor(windowUs * speed / PERIOD_US + 0.5))
        val passed = effectTimeUs / windowUs
        val share = passed - floor(passed)
        return (-2 * PI * turns * (if (share < split) share else share - 1)).toFloat()
    }

    companion object {
        /** How long one turn takes at the default speed. */
        const val PERIOD_US = 4_000_000.0

        /** The window the turns spread over when its length is unknown. */
        const val NATURAL_WINDOW_US = 8_000_000.0
    }
}
