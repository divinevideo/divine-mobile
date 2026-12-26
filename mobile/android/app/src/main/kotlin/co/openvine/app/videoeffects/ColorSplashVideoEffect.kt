package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.sqrt

/**
 * Colour splash: the picture in black and white except for one colour the
 * user picks, such as a red dress in a grey street.
 *
 * Every colour has a place on a colour wheel ([wheelOf]): its hue is the
 * direction, red at 0°, yellow at 60°, green at 120° and so on, and how
 * colourful it is the distance from the middle. A pixel keeps its colour in
 * full within `range` degrees of the picked hue, measured the short way round
 * so the reds on either side of 0° are close, and fades to grey over
 * `softness` degrees more. Greys have no hue: a pixel near the middle of the
 * wheel turns grey whatever its hue, and so does the whole picture for a grey
 * pick ([keyOf]).
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the rest of the picture turns black and white), `color` (the colour kept,
 * as an ARGB integer: red by default), `range` (0–90: degrees to either side
 * of it that keep their colour in full) and `softness` (0–45: degrees more
 * over which colours fade to grey). `fadeInUs`, `fadeOutUs` and `durationUs`
 * fade its strength in and out.
 */
class ColorSplashVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val key = keyOf(colorOf(params, "color", DEFAULT_COLOR))

    private val range = numberOf(params, "range", 15f, 0f, 90f)

    private val softness = numberOf(params, "softness", 10f, 0f, 45f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uKey", key)
        shader.setFloat("uRange", range)
        shader.setFloat("uSoftness", softness)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.colorSplash"

        /** The colour kept unless the user picks another: a strong red. */
        const val DEFAULT_COLOR = 0xFFE0242CL

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> ColorSplashVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> ColorSplashVideoEffect(params) }
        }

        /**
         * Where [rgb] (red, green and blue from 0 to 1) lies on the colour
         * wheel: red along x, yellow at 60°, green at 120°, cyan at 180° and
         * so on, 1 out for a pure hue and 0 for a grey.
         */
        fun wheelOf(rgb: FloatArray): FloatArray = floatArrayOf(
            rgb[0] - 0.5f * (rgb[1] + rgb[2]),
            0.8660254f * (rgb[1] - rgb[2]),
        )

        /**
         * How much of a colour [distance] from the middle of the wheel has a
         * hue: none below 0.04, all from 0.12, eased between, so noise in the
         * greys of a video never matches.
         */
        fun colorfulOf(distance: Float): Float {
            val x = ((distance - 0.04f) / 0.08f).coerceIn(0f, 1f)
            return x * x * (3f - 2f * x)
        }

        /**
         * The picked colour [rgb] as the shader's `uKey`: the direction of
         * its hue on the wheel, and how much of it has a hue
         * ([colorfulOf]). A grey has none, so it keeps no colour anywhere.
         */
        fun keyOf(rgb: FloatArray): FloatArray {
            val (x, y) = wheelOf(rgb)
            val distance = sqrt(x * x + y * y)
            if (distance <= 0f) return floatArrayOf(1f, 0f, 0f)
            return floatArrayOf(x / distance, y / distance, colorfulOf(distance))
        }

        // `wheel` and `colorful` are the companion's [wheelOf] and
        // [colorfulOf]. The turn between a pixel and the picked hue is the
        // angle between their places on the wheel, the short way round; the
        // 0.0001 keeps the angle of a grey, which `colorful` drops anyway,
        // defined.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec3 uKey;
uniform float uRange;
uniform float uSoftness;

vec2 wheel(vec3 c) {
  return vec2(c.r - 0.5 * (c.g + c.b), 0.8660254 * (c.g - c.b));
}

float ease(float x) {
  x = clamp(x, 0.0, 1.0);
  return x * x * (3.0 - 2.0 * x);
}

float colorful(vec2 w) {
  return ease((length(w) - 0.04) / 0.08);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 color = tap(p);
  vec2 w = wheel(color);
  float turn = abs(atan(w.x * uKey.y - w.y * uKey.x, dot(w, uKey.xy) + 0.0001)) *
    57.29577951;
  // Softness 0 is a hard edge that still keeps the hues within Range,
  // the picked hue itself at Range 0.
  float soft = max(uSoftness, 0.01);
  float keep = ease((uRange + soft - turn) / soft) * colorful(w) * uKey.z;
  float grey = dot(color, vec3(0.299, 0.587, 0.114));
  vec3 splash = mix(vec3(grey), color, keep);
  gl_FragColor = vec4(mix(color, splash, uIntensity), 1.0);
}
"""
    }
}
