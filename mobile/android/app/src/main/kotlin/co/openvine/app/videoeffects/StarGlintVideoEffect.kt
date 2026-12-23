package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Star glint: small bright points of the picture, such as lamps, sequins and
 * reflections, sparkle as four-pointed stars, as through a star filter on the
 * lens.
 *
 * Each pixel looks out along the four rays for a light that is brighter than
 * the sensitivity asks for and brighter than what lies to either side of it, so
 * a white wall or the sky makes no star. The rays keep the light's own colour,
 * warm near it and cooler towards their tips. Interleaved gradient noise shifts
 * the 18 steps of each ray from pixel to pixel, so they leave a fine grain
 * rather than dots.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * bright the stars are), `length` (0.3–2: how long their rays are, as a share
 * of the default), `sensitivity` (0–1: how dim a light may be and still make a
 * star) and `angle` (-45–45: how far the rays are turned, in degrees
 * anticlockwise). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
 * and out.
 */
class StarGlintVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val length = numberOf(params, "length", 1f, 0.3f, 2f)

    private val threshold = 0.85f - 0.5f * numberOf(params, "sensitivity", 0.5f, 0f, 1f)

    private val turn = turnOf(numberOf(params, "angle", 20f, -45f, 45f))

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uLength", length)
        shader.setFloat("uThreshold", threshold)
        shader.setFloats("uTurn", turn)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.starGlint"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> StarGlintVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> StarGlintVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/star_glint.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uLength;
uniform float uThreshold;
uniform vec2 uTurn;

float glare(vec3 c) {
  return 0.5 * max(max(c.r, c.g), c.b) + 0.5 * dot(c, vec3(0.299, 0.587, 0.114));
}

// How much of the light at q makes a star, in its own colour: none below
// `threshold`, and none of a wide bright area, whose surroundings `e` to
// either side are bright as well.
vec3 spark(vec2 q, float threshold, vec2 e) {
  vec3 c = tap(q);
  float bright = glare(c);
  if (bright <= threshold) return vec3(0.0);
  float around = max(glare(tap(q + e)), glare(tap(q - e)));
  return c * smoothstep(threshold, threshold + 0.1, bright) * smoothstep(0.08, 0.35, bright - around);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float reach = 0.16 * s * uLength;
  float jitter = fract(52.9829189 * fract(dot(p, vec2(0.06711056, 0.00583715))));
  vec2 one = uTurn;
  vec2 two = vec2(-uTurn.y, uTurn.x);
  vec2 e = 0.028 * s * vec2(0.8, 0.6);
  vec3 star = vec3(0.0);
  for (int i = 0; i < 18; i++) {
    float t = (float(i) + jitter) / 18.0;
    float far = reach * t;
    float w = (1.0 - t) * (1.0 - t);
    vec3 sum = spark(p + one * far, uThreshold, e) + spark(p - one * far, uThreshold, e);
    sum += spark(p + two * far, uThreshold, e) + spark(p - two * far, uThreshold, e);
    star += sum * w * mix(vec3(1.0, 0.96, 0.88), vec3(0.72, 0.86, 1.0), t);
  }
  star *= uIntensity;
  vec3 color = 1.0 - (1.0 - tap(p)) * (1.0 - clamp(star, 0.0, 1.0));
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
