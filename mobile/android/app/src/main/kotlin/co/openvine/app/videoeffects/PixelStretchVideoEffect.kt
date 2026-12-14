package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Pixel stretch: past a cut line across the picture, one line of its pixels
 * smears in long streaks to the edge of the frame, the classic pixel-drag
 * glitch.
 *
 * Every pixel past the cut line shows the colour the cut line has in its
 * column (or row, when the streaks run sideways); the pixels before it stay
 * as they are. Unlike the pixel sort, nothing is reordered: the streaks are
 * the cut line's own colours, held all the way to the edge.
 *
 * The cut line drifts slowly back and forth, up to 5% of the frame either
 * way from where [PixelStretchSettings.reach] puts it, along two sine
 * waves at unrelated paces, 7 s and 3.1 s at the default speed. It moves with
 * the time since the effect started, so it is in the same place in the
 * preview, when seeking and in the export. Over the effect's window the drift
 * blends, along a smoothstep, into the drift one window earlier, which is
 * where it began, so an effect over the whole video loops without a jump; in
 * a window shorter than 3 s it drifts less far, in proportion, so the blend
 * never hurries it.
 *
 * The cut line moves smoothly and never jumps, so the effect itself does not
 * flash. What it shows comes from one line of the picture, though, so detail
 * that line drifts over would sweep across the whole streak: each streak
 * shows the line's colours averaged over 2% of the frame either way along the
 * streaks, weighted towards the line. At the fastest drift, stripes of any
 * width under the line then stay within the flash thresholds (the Dart
 * `pixel_stretch_test`); flashing footage still gets the final render's flash
 * check, as for any effect.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * much of the streaks shows over the plain picture) and those
 * [PixelStretchSettings] reads. `fadeInUs`, `fadeOutUs` and `durationUs` fade
 * its strength in and out, and `durationUs` is the window the drift loops
 * over.
 *
 * Mirrors the Swift `PixelStretchVideoEffect`.
 */
class PixelStretchVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val settings = PixelStretchSettings(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloat("uLoop", settings.loopSeconds)
        shader.setFloat("uReach", settings.reach)
        shader.setFloat("uSpeed", settings.speed)
        shader.setFloats("uAxis", settings.axis)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.pixelStretch"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> PixelStretchVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> PixelStretchVideoEffect(params) }
        }

        // `extent` is how long the frame is along the streaks, `along` how far
        // the pixel lies along them and `cut` how far the cut line does, in
        // pixels. `drift` is the two sine waves, from -1 to 1. A streak's
        // colour is a tent of taps along the streaks around the point on the
        // cut line, one pixel apart and reaching 2% of `extent` either way:
        // 39 a side in a 1920-pixel frame. Taps further apart would all land
        // on the same phase of stripes whose width they divide, which would
        // then sweep across the whole streak unaveraged.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uLoop;
uniform float uReach;
uniform float uSpeed;
uniform vec3 uAxis;

float drift(float t) {
  return 0.65 * sin(t * 0.8975979) + 0.35 * sin(t * 2.0268536);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 own = tap(p);
  float extent = abs(dot(uSize, uAxis.xy));
  float along = (dot(p / uSize, uAxis.xy) + uAxis.z) * extent;
  float t = uTime * uSpeed;
  float blend = uLoop > 0.0 ? smoothstep(0.0, uLoop, uTime) : 0.0;
  float wander = mix(drift(t), drift(t - uLoop * uSpeed), blend);
  float cut = (1.0 - uReach - 0.05 * clamp(uLoop / 3.0, 0.0, 1.0) * wander) * extent;
  vec3 color = own;
  if (along > cut) {
    vec2 onCut = p + (cut - along) * uAxis.xy;
    float span = extent * 0.02;
    float count = min(ceil(span), 39.0);
    vec2 gap = uAxis.xy * max(1.0, span / 39.0);
    vec3 streak = vec3(0.0);
    for (int i = 0; i <= 78; i++) {
      float k = float(i) - count;
      if (k > count) break;
      streak += (count + 1.0 - abs(k)) * tap(onCut + k * gap);
    }
    color = mix(own, streak / ((count + 1.0) * (count + 1.0)), uIntensity);
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}

/**
 * The pixel stretch's settings in [params], with the ranges and defaults the
 * Dart effect settings catalog gives them, so an effect that holds none draws
 * as a new one does.
 */
class PixelStretchSettings(params: Map<String, Any?>) {

    /**
     * How much of the frame lies past the cut line before it drifts, from
     * `reach` (0.2–0.8), as a share of the frame along the streaks.
     */
    val reach = ShaderVideoEffect.numberOf(params, "reach", 0.5f, 0.2f, 0.8f)

    /**
     * How fast the cut line drifts, from `speed` (0–2), as a share of the
     * default pace: 0 holds it still.
     */
    val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 2f)

    /**
     * Which way the streaks run from the cut line, from `direction`: 0 down
     * (the default), 1 up, 2 right, 3 left, as the pixel sort's axis.
     */
    val axis = PixelSortVideoEffect.axisOf((params["direction"] as? Number)?.toInt() ?: 0)

    /**
     * How long the effect's window lasts, in seconds, from `durationUs`, the
     * window the drift loops over; [DEFAULT_LOOP_US] when it is not known.
     */
    val loopSeconds = run {
        val durationUs = (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
        val loopUs = if (durationUs != null && durationUs.isFinite() && durationUs > 0.0) {
            durationUs
        } else {
            DEFAULT_LOOP_US
        }
        (loopUs / 1_000_000.0).toFloat()
    }

    companion object {
        /** The window of an effect whose window is not known: the longest video. */
        const val DEFAULT_LOOP_US = 6_300_000.0
    }
}
