package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Film burn: glowing holes open in the picture and eat through it, as film
 * stuck in a projector's gate melts from the heat of the lamp.
 *
 * Three spots catch one after another, a third of the way apart, and from three
 * tenths of the way in the frame's edges catch too, in patches that burn
 * inward. Each hole grows from nothing when it catches to its widest at the
 * window's end, its front made ragged by noise that drifts slowly, so the holes
 * seem to bubble as they spread. Through a hole shows the lamp, white-hot and
 * yellower near the front; along the front glows a hot orange rim, and beyond
 * it the picture scorches brown.
 *
 * The holes grow over the window and shrink only as the effect fades out or
 * follows the sound, which pulses at most twice a second, and the drift is far
 * slower than three changes a second: it does not flash (see the Dart
 * `isFlashingCustomVideoEffect`).
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far the holes reach by the window's end), `seed` (where the spots catch: 0
 * for the default arrangement, another number for another) and `durationUs`
 * (how long its window lasts, which the holes take to grow; three seconds
 * without it). `fadeInUs` and `fadeOutUs` fade its strength in and out.
 */
class FilmBurnVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val seed = seedOf(params)

    private val windowUs = windowOf(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uProgress", progressOf(effectTimeUs, windowUs))
        shader.setFloat("uTime", effectTimeUs.coerceAtLeast(0L) / 1_000_000f)
        shader.setFloat("uSeed", seed)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.filmBurn"

        /** How long the holes take to grow without a window length. */
        const val DEFAULT_WINDOW_US = 3_000_000L

        /** How many arrangements of the spots the seed picks from. */
        const val ARRANGEMENTS = 256

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FilmBurnVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> FilmBurnVideoEffect(params) }
        }

        /**
         * The arrangement `seed` picks, 0 to [ARRANGEMENTS] - 1, kept small so
         * the shader's hash stays exact.
         */
        fun seedOf(params: Map<String, Any?>): Float {
            val seed = (params["seed"] as? Number)?.toLong() ?: 0L
            return Math.floorMod(seed, ARRANGEMENTS.toLong()).toFloat()
        }

        /** How long the window lasts, from `durationUs`, or [DEFAULT_WINDOW_US]. */
        fun windowOf(params: Map<String, Any?>): Long =
            (params["durationUs"] as? Number)?.toLong()?.takeIf { it > 0L } ?: DEFAULT_WINDOW_US

        /** How far the holes have grown [effectTimeUs] into a window of [windowUs], 0 to 1. */
        fun progressOf(effectTimeUs: Long, windowUs: Long): Float =
            (effectTimeUs.toDouble() / windowUs.coerceAtLeast(1L)).coerceIn(0.0, 1.0).toFloat()

        // Lengths are in shares of the frame's shorter side `s`; `q` is the
        // pixel there, `size` the frame's size. `w` warps the holes' shapes
        // with slow noise. Each spot's `grow` runs from 0 when it catches to 1
        // at the window's end, and `alive` keeps a spot that has not caught
        // from glowing. `d0` is how far outside the nearest front the pixel
        // lies, negative inside a hole.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uProgress;
uniform float uTime;
uniform float uSeed;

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

float fbm(vec2 q) {
  return 0.5 * noise(q) + 0.3 * noise(2.03 * q + 17.0) + 0.2 * noise(4.01 * q + 41.0);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 color = tap(p);
  if (uIntensity <= 0.0) {
    gl_FragColor = vec4(color, 1.0);
    return;
  }
  float s = min(uSize.x, uSize.y);
  vec2 size = uSize / s;
  vec2 q = p / s;
  vec2 o = uSeed * vec2(0.37, 0.61);
  float drift = 0.2 * uTime;
  vec2 w = vec2(fbm(3.0 * q + o + vec2(0.0, drift)), fbm(3.0 * q + o + vec2(5.2, 1.3 - drift))) - 0.5;
  vec2 r = q + 0.12 * w;
  float rough = noise(14.0 * q + o + vec2(drift, 0.0)) - 0.5;
  float reach = 0.45 * uIntensity;
  float d0 = 1000.0;
  float glow = 0.0;
  float scorch = 0.0;
  for (int k = 0; k < 3; k++) {
    float n = float(k);
    vec2 c = 0.15 + (size - 0.3) * vec2(hash(vec2(n + 1.0, uSeed + 3.0)), hash(vec2(n + 7.0, uSeed + 11.0)));
    float start = n / 3.0;
    float grow = clamp((uProgress - start) / (1.0 - start), 0.0, 1.0);
    float radius = reach * (1.0 - 0.25 * n) * grow * (3.0 - 2.0 * grow) * grow;
    float alive = smoothstep(0.0, 0.03, radius);
    float d = length(r - c) - radius + 0.035 * rough * alive;
    d0 = min(d0, d);
    glow = max(glow, alive * (1.0 - smoothstep(0.0, 0.06, d)));
    scorch = max(scorch, alive * (1.0 - smoothstep(0.0, 0.16, d)));
  }
  float edgeGrow = clamp((uProgress - 0.3) / 0.7, 0.0, 1.0);
  float tongue = smoothstep(0.52, 0.64, fbm(1.3 * r + o + 9.0));
  float edgeReach = 0.6 * reach * edgeGrow * tongue;
  float edgeAlive = smoothstep(0.0, 0.02, edgeReach);
  vec2 inside = min(r, size - r);
  float e = min(inside.x, inside.y) - edgeReach + 0.03 * rough * edgeAlive + 0.1 * (1.0 - edgeAlive);
  d0 = min(d0, e);
  glow = max(glow, edgeAlive * (1.0 - smoothstep(0.0, 0.06, e)));
  scorch = max(scorch, edgeAlive * (1.0 - smoothstep(0.0, 0.16, e)));
  vec3 burnt = color * mix(vec3(1.0), vec3(0.45, 0.28, 0.16), 0.85 * scorch);
  burnt += glow * glow * vec3(1.2, 0.5, 0.1);
  vec3 lamp = mix(vec3(1.0, 0.72, 0.3), vec3(1.0, 0.97, 0.9), smoothstep(0.0, 0.08, -d0));
  float hole = 1.0 - smoothstep(-0.01, 0.0, d0);
  gl_FragColor = vec4(clamp(mix(burnt, lamp, hole), 0.0, 1.0), 1.0);
}
"""
    }
}
