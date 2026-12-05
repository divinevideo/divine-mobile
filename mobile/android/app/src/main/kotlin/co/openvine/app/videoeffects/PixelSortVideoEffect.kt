package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Pixel sort: the bright parts of the picture are sorted by brightness along
 * its columns or rows, so they run into long streaks from dark to bright.
 *
 * Each column, or each row, is cut into segments, each starting at its own
 * place and about a quarter of the frame long, so the streaks do not line
 * up. A segment is read at [SLOTS] points along its length, and the points
 * at least as bright as a threshold trade places among themselves, sorted
 * from the darkest to the brightest, while the darker ones stay where they
 * are. A bright pixel then shows the sorted colours at its place, blended
 * between the two nearest points, and a darker one stays as it is. A true
 * sort of every pixel is too much work for one pass of a GPU; the points
 * sort the same way in the preview and the export, so both match.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * much of the sorted picture shows over the plain one), `sensitivity` (0–1:
 * how bright a pixel must be to be sorted; 0.5 by default, higher sorts
 * darker ones too), `length` (0.3–2: how long the segments are, as a share of
 * the default quarter of the frame) and `direction` (which way the streaks
 * run from dark to bright: 0 down, 1 up, 2 right, 3 left; see [axisOf]).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the streaks in and out; see
 * [EffectFade].
 *
 * Mirrors the Swift `PixelSortVideoEffect`.
 */
class PixelSortVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val threshold = thresholdOf(numberOf(params, "sensitivity", 0.5f, 0f, 1f))

    private val length = numberOf(params, "length", 1f, 0.3f, 2f)

    private val axis = axisOf((params["direction"] as? Number)?.toInt() ?: 0)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uThreshold", threshold)
        shader.setFloat("uLength", length)
        shader.setFloats("uAxis", axis)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.pixelSort"

        /** How many points of each segment are sorted. */
        const val SLOTS = 32

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> PixelSortVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> PixelSortVideoEffect(params) }
        }

        /**
         * The luma a pixel needs to be sorted at [sensitivity]: 0.5 by
         * default, down to 0.2 at the highest and up to 0.8 at the lowest.
         */
        fun thresholdOf(sensitivity: Float): Float = 0.8f - 0.6f * sensitivity

        /**
         * How far a point lies along the streaks, as a share of the frame
         * from the edge they start at, as `dot(uv, axis.xy) + axis.z` for a
         * point uv in shares of the frame with y up: for [direction] 0 from
         * the top down, 1 from the bottom up, 2 from the left to the right,
         * 3 from the right to the left. `axis.xy` is also the way along the
         * streaks, in pixels.
         */
        fun axisOf(direction: Int): FloatArray = when (direction) {
            1 -> floatArrayOf(0f, 1f, 0f)
            2 -> floatArrayOf(1f, 0f, 0f)
            3 -> floatArrayOf(-1f, 0f, 1f)
            else -> floatArrayOf(0f, -1f, 1f)
        }

        // `t` is how far along the streaks the pixel lies, in pixels; a
        // line is a column or row of a 1080p frame, and its hashes move and
        // stretch its segments. `u` is where the pixel lies among the
        // segment's points, `q` how many bright points lie before it, and
        // `r` which of the sorted bright points it shows. A point's rank is
        // how many bright points are darker, or as bright and before it.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uThreshold;
uniform float uLength;
uniform vec3 uAxis;

float hash(float n) {
  n = fract(n * 0.1031);
  n *= n + 33.33;
  n *= n + n;
  return fract(n);
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 weights = vec3(0.299, 0.587, 0.114);
  float extent = abs(dot(uSize, uAxis.xy));
  float t = (dot(vTexCoord, uAxis.xy) + uAxis.z) * extent;
  float line = floor(abs(dot(p, uAxis.yx)) * 1080.0 / min(uSize.x, uSize.y));
  float len = uLength * 0.25 * extent * (0.6 + 0.8 * hash(line + 517.5));
  float offset = hash(line + 0.5) * len;
  float start = floor((t + offset) / len) * len - offset;
  float u = (t - start) / len * 32.0;

  vec3 c[32];
  float y[32];
  float bright[32];
  float count = 0.0;
  float q = 0.0;
  for (int m = 0; m < 32; m++) {
    float at = start + (float(m) + 0.5) * len / 32.0;
    c[m] = tap(p + (at - t) * uAxis.xy);
    y[m] = dot(c[m], weights);
    bright[m] = at >= 0.0 && at < extent && y[m] >= uThreshold ? 1.0 : 0.0;
    count += bright[m];
    q += bright[m] * clamp(u - float(m), 0.0, 1.0);
  }

  vec3 own = tap(p);
  vec3 sorted = own;
  if (count > 0.0 && dot(own, weights) >= uThreshold) {
    float r = clamp(q - 0.5, 0.0, count - 1.0);
    float r0 = floor(r);
    float r1 = min(r0 + 1.0, count - 1.0);
    vec3 c0 = own;
    vec3 c1 = own;
    for (int j = 0; j < 32; j++) {
      if (bright[j] > 0.5) {
        float rank = 0.0;
        for (int k = 0; k < 32; k++) {
          rank += bright[k] * (y[k] < y[j] || (y[k] == y[j] && k < j) ? 1.0 : 0.0);
        }
        if (rank == r0) c0 = c[j];
        if (rank == r1) c1 = c[j];
      }
    }
    sorted = mix(c0, c1, r - r0);
  }
  gl_FragColor = vec4(mix(own, sorted, uIntensity), 1.0);
}
"""
    }
}
