package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Webcam 2005: the picture as an early webcam sent it. It has 135 soft pixels
 * across the shorter side, noise that is stronger in the dark, flat areas
 * broken into square blocks of one level, colours smeared over those blocks and
 * pale, greyish blacks.
 *
 * Each sensor pixel is the mean of four taps, and the picture is drawn between
 * them bilinearly. A block of 8 by 8 pixels falls back to its own level where
 * the picture hardly differs from it, as a hard-compressed video call does, so
 * edges stay readable. The noise changes 12 times a second, too weak to flash.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * of the webcam shows over the picture), `size` (0.5–2: how large its pixels
 * are, as a share of the default) and `grain` (0–2: how strong the noise is, as
 * a share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class WebcamVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val pixel = numberOf(params, "size", 1f, 0.5f, 2f)

    private val noise = numberOf(params, "grain", 1f, 0f, 2f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uPixel", pixel)
        shader.setFloat("uNoise", noise)
        shader.setFloat("uClock", (effectTimeUs * NOISE_PER_SECOND / 1_000_000L % NOISE_PATTERNS).toFloat())
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.webcam"

        /** How many noise patterns show each second. */
        private const val NOISE_PER_SECOND = 12L

        /** After how many patterns the noise starts over. */
        private const val NOISE_PATTERNS = 240L

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> WebcamVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> WebcamVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/webcam.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uPixel;
uniform float uNoise;
uniform float uClock;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

// The sensor's pixel `id`, `cell` wide: the mean of four taps, with the noise
// of the moment `clock`, more of it in the dark.
vec3 sensor(vec2 id, float cell, float noise, float clock) {
  vec2 q = (id + 0.5) * cell;
  float r = 0.25 * cell;
  vec3 c = 0.25 * (tap(q + vec2(r, r)) + tap(q + vec2(-r, r)) + tap(q + vec2(r, -r)) + tap(q - vec2(r, r)));
  vec3 h = hash3(id + clock * vec2(19.0, 7.0)) - 0.5;
  return c + noise * (0.16 - 0.1 * luma(c)) * mix(vec3(h.x), h, 0.6);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec3 base = tap(p);
  float cell = max(1.0, s / 135.0 * uPixel);
  vec2 g = p / cell - 0.5;
  vec2 id = floor(g);
  vec2 f = g - id;
  vec3 low = mix(sensor(id, cell, uNoise, uClock), sensor(id + vec2(1.0, 0.0), cell, uNoise, uClock), f.x);
  vec3 high = mix(sensor(id + vec2(0.0, 1.0), cell, uNoise, uClock), sensor(id + vec2(1.0, 1.0), cell, uNoise, uClock), f.x);
  vec3 soft = mix(low, high, f.y);
  float side = 8.0 * cell;
  vec2 block = floor(p / side);
  vec2 o = (block + 0.5) * side;
  float r = 0.25 * side;
  vec3 mean = 0.25 * (tap(o + vec2(r, r)) + tap(o + vec2(-r, r)) + tap(o + vec2(r, -r)) + tap(o - vec2(r, r)));
  float flatness = 1.0 - smoothstep(0.02, 0.12, abs(luma(soft) - luma(mean)));
  float level = mix(luma(soft), floor(luma(mean) * 18.0 + 0.5) / 18.0, 0.7 * flatness);
  vec3 chroma = mix(soft - luma(soft), mean - luma(mean), 0.75);
  vec3 cam = vec3(level) + 0.56 * chroma;
  cam = 1.0 - (1.0 - clamp(cam, 0.0, 1.0)) * (1.0 - 0.32 * clamp(cam, 0.0, 1.0));
  cam = 0.07 + 0.93 * cam + vec3(-0.015, 0.012, 0.022);
  gl_FragColor = vec4(mix(base, clamp(cam, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}
