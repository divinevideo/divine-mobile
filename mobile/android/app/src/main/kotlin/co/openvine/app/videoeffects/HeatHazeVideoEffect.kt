package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.floor

/**
 * Heat haze: the picture shimmers as air does over hot asphalt, most at the
 * bottom.
 *
 * Each pixel is pushed sideways by thin bands of noise, 3% of the frame's
 * shorter side high, and up and down by rounder waves 1.6 times as large, both
 * rising; see [HeatHaze]. The push reaches 1.6% of the shorter side at the
 * bottom and 15% of that at the top. A point pushed past an edge is mirrored
 * back in. The noise is value noise over Dave Hoskins' "hash without sine",
 * with its rows repeating every 256 cells so the bands can rise without end.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the haze pushes the picture), `size` (0.5–2: how large the waves are, as a
 * share of the default) and `speed` (0–2: how fast they rise, as a share of the
 * default; 0 holds them still). The waves move with the time since the effect
 * started, so they are in the same place in the preview and in the export.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out; see
 * [EffectFade].
 */
class HeatHazeVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val wave = numberOf(params, "size", 1f, 0.5f, 2f)

    private val speed = numberOf(params, "speed", 1f, 0f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uRise", HeatHaze.rise(speed, effectTimeUs))
        shader.setFloat("uWave", wave)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.heatHaze"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> HeatHazeVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> HeatHazeVideoEffect(params) }
        }

        // `s` is the frame's shorter side and `cell` the height of a band, in
        // pixels.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uRise;
uniform float uWave;

float hash(vec2 q) {
  vec3 r = fract(vec3(q.xyx) * 0.1031);
  r += dot(r, r.yzx + 3.33);
  return fract((r.x + r.y) * r.z);
}

float rowOf(float y) {
  return y - 256.0 * floor(y / 256.0);
}

float noise(vec2 q) {
  vec2 i = floor(q);
  vec2 f = q - i;
  f = f * f * (3.0 - 2.0 * f);
  float y0 = rowOf(i.y);
  float y1 = rowOf(i.y + 1.0);
  float bottom = mix(hash(vec2(i.x, y0)), hash(vec2(i.x + 1.0, y0)), f.x);
  float top = mix(hash(vec2(i.x, y1)), hash(vec2(i.x + 1.0, y1)), f.x);
  return mix(bottom, top, f.y);
}

void main() {
  vec2 p = vTexCoord * uSize;
  if (uIntensity <= 0.0) {
    gl_FragColor = vec4(tap(p), 1.0);
    return;
  }
  float s = min(uSize.x, uSize.y);
  float cell = 0.03 * s * uWave;
  float low = 1.0 - p.y / uSize.y;
  float reach = 0.016 * s * uIntensity * (0.15 + 0.85 * low * low);
  float bands = noise(vec2(p.x / (4.0 * cell), p.y / cell - uRise.x)) - 0.5;
  float waves = noise(vec2(p.x / (1.6 * cell) + 23.0, p.y / (1.6 * cell) - uRise.y)) - 0.5;
  vec2 q = p + reach * vec2(1.4 * bands + 0.6 * waves, 0.8 * waves);
  q = uSize - abs(uSize - abs(q));
  gl_FragColor = vec4(tap(q), 1.0);
}
"""
    }
}

/**
 * How far the heat haze's bands and round waves have risen at a moment, in
 * rows of their noise. Mirrors the Swift `HeatHaze`.
 *
 * The bands rise [BAND_ROWS_PER_SECOND] rows a second and the waves
 * [WAVE_ROWS_PER_SECOND], both scaled by the speed set. The shader's noise
 * repeats every [ROWS] rows, so each is kept below that, computed in double
 * precision, where a long video's time stays exact.
 */
object HeatHaze {
    const val BAND_ROWS_PER_SECOND = 4.0

    const val WAVE_ROWS_PER_SECOND = 1.5

    const val ROWS = 256.0

    /** The bands' and the waves' rise [effectTimeUs] after the effect started. */
    fun rise(speed: Float, effectTimeUs: Long): FloatArray {
        val seconds = effectTimeUs / 1_000_000.0 * speed
        return floatArrayOf(
            wrap(seconds * BAND_ROWS_PER_SECOND),
            wrap(seconds * WAVE_ROWS_PER_SECOND),
        )
    }

    private fun wrap(rows: Double): Float = (rows - ROWS * floor(rows / ROWS)).toFloat()
}
