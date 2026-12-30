package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/**
 * Confetti cannon: a cannon in each bottom corner fires a fan of paper up and
 * inwards, which the air brakes hard and then lets flutter down.
 *
 * They fire as the effect starts and about every three seconds after, or on the
 * beat, and what is still in the air is gone as the effect ends; see
 * [ConfettiShots].
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how much
 * confetti there is), `size` (0.5–2: how large the pieces are, as a share of the
 * default; the larger, the fewer), `reach` (0.5–1.3: how far the cannons shoot,
 * as a share of the default) and, for an effect on the beat, `beatsUs`: the beats
 * they fire on, in microseconds after the effect's start. `durationUs` is how long
 * the effect lasts. `fadeInUs` and `fadeOutUs` fade its strength in and out.
 */
class ConfettiCannonVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val shots = ConfettiShots(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val reach = numberOf(params, "reach", 1f, 0.5f, 1.3f)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val shown = shots.at(effectTimeUs)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uAges", shown.ages)
        shader.setFloats("uLives", shown.lives)
        shader.setFloat("uShot", shown.number.toFloat())
        shader.setFloat("uScale", scale)
        shader.setFloat("uReach", reach)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.confettiCannon"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> ConfettiCannonVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> ConfettiCannonVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/confetti_cannon.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform vec2 uAges;
uniform vec2 uLives;
uniform float uShot;
uniform float uScale;
uniform float uReach;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

vec3 paper(float n) {
  if (n < 1.0) return vec3(0.98, 0.24, 0.36);
  if (n < 2.0) return vec3(1.0, 0.77, 0.14);
  if (n < 3.0) return vec3(0.15, 0.68, 0.96);
  if (n < 4.0) return vec3(0.24, 0.82, 0.5);
  if (n < 5.0) return vec3(0.98, 0.45, 0.78);
  if (n < 6.0) return vec3(0.56, 0.38, 0.95);
  return vec3(1.0, 0.52, 0.18);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  vec2 whole = uSize / s;
  float pixel = 1.0 / s;
  // The larger the pieces, the fewer of them.
  float many = 1.15 * uIntensity / max(uScale * uScale, 1.0);
  for (int shot = 0; shot < 2; shot++) {
    float age = shot == 0 ? uAges.y : uAges.x;
    float life = shot == 0 ? uLives.y : uLives.x;
    float turn = uShot - 1.0 + float(shot);
    if (age <= 0.0 || age >= life) continue;
    for (int n = 0; n < 6; n++) {
      float l = floor(float(n) / 2.0);
      float side = float(n) - 2.0 * l;
      // Mirrored for the cannon on the right.
      vec2 x = vec2(side < 0.5 ? p.x / s : whole.x - p.x / s, p.y / s) - vec2(-0.03, -0.03);
      float brake = 2.6 - 0.35 * l;
      float reached = (1.0 - exp(-brake * age)) / brake;
      float sink = (0.42 + 0.1 * l) * (age - reached);
      float cell = 0.5;
      vec2 v = (x + vec2(0.0, sink)) / reached;
      vec2 id = floor(v / cell) - 1.0;
      float size = (0.019 + 0.005 * l) * uScale * min(7.0 * age, 1.0);
      for (int i = 0; i < 9; i++) {
        float row = floor(float(i) / 3.0);
        vec2 at = id + vec2(float(i) - 3.0 * row, row);
        vec3 h = hash3(at + vec2(31.0 * float(n) + 11.0, 47.0 * turn + 5.0));
        vec3 g = hash3(at + vec2(17.0 * float(n) + 3.0, 29.0 * turn + 61.0));
        vec2 speed = (at + 0.5 + 0.8 * (h.xy - 0.5)) * cell;
        float fast = length(speed);
        // A fan that leans inwards, thinner at its sides and its end.
        float lean = dot(speed, vec2(0.36, 0.933)) / max(fast, 0.001);
        float full = 5.6 * uReach * (0.7 + 0.3 * g.y);
        if (h.z > many * smoothstep(0.84, 0.95, lean) || fast > full || fast < 0.5) continue;
        float swing = 6.2831853 * g.x + (3.0 + 3.0 * g.y) * age;
        vec2 q = x - speed * reached + vec2(0.0, sink);
        q += 0.02 * min(age, 1.0) * vec2(sin(swing), 0.4 * cos(1.7 * swing));
        // It spins, and shows its edge as it tumbles.
        float spin = 6.2831853 * g.z + (g.y - 0.5) * 9.0 * age;
        q = vec2(cos(spin) * q.x + sin(spin) * q.y, cos(spin) * q.y - sin(spin) * q.x);
        float tumble = cos(6.2831853 * g.y + (3.4 + 2.6 * g.x) * age);
        vec2 half0 = size * vec2(1.0, 0.62 * max(abs(tumble), 0.12));
        float off = max(abs(q.x) - half0.x, abs(q.y) - half0.y);
        if (g.x > 0.72) off = length(q / vec2(1.0, max(abs(tumble), 0.12))) * max(abs(tumble), 0.35) - 0.72 * size * max(abs(tumble), 0.35);
        float there = clamp(0.5 - off / pixel, 0.0, 1.0) * (1.0 - smoothstep(life - 0.8, life, age));
        vec3 hue = paper(floor(7.0 * g.z)) * (0.84 + 0.18 * tumble) + 0.22 * smoothstep(0.75, 1.0, tumble);
        color = mix(color, clamp(hue, 0.0, 1.0), there);
      }
    }
    // The puff of the shot itself.
    float puff = exp(-7.0 * age) * uIntensity;
    vec2 left0 = p / s;
    vec2 right0 = vec2(whole.x - left0.x, left0.y);
    float cloud = exp(-dot(left0, left0) / (0.012 + 0.25 * age)) + exp(-dot(right0, right0) / (0.012 + 0.25 * age));
    color = mix(color, vec3(0.95, 0.94, 0.92), clamp(0.7 * cloud * puff, 0.0, 1.0));
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}

/**
 * When the confetti cannons fire: on the beats in `beatsUs`, which the Dart side
 * spaces, or else as the effect starts and again about every three seconds, as
 * often as evenly fits its window.
 *
 * The pieces of a shot show for four seconds, or until the window ends, so an
 * effect over the whole video leaves none in the air where it loops. Mirrors the
 * Swift `ConfettiShots`.
 */
class ConfettiShots(params: Map<String, Any?>) {

    /**
     * The shots to draw: how long ago the last one and the one before it were
     * fired, in seconds, below 0 for none, how long the pieces of each show, and
     * the [number] of the last, -1 before the first.
     */
    class Shown(val ages: FloatArray, val lives: FloatArray, val number: Int)

    private val windowUs = EffectRound(params).windowUs

    private val shotsUs: List<Double> =
        BlurHits.beatsOf(params)?.map { it.toDouble() } ?: run {
            val count = max(1, floor(windowUs / GAP_US + 0.5).toInt())
            List(count) { it * windowUs / count }
        }

    /** What shows [effectTimeUs] after the effect started. */
    fun at(effectTimeUs: Long): Shown {
        val last = shotsUs.indexOfLast { it <= effectTimeUs }
        val shown = listOf(last, last - 1)
        return Shown(
            ages = FloatArray(2) { k ->
                shotsUs.getOrNull(shown[k])?.let { ((effectTimeUs - it) / 1_000_000).toFloat() } ?: -1f
            },
            lives = FloatArray(2) { k ->
                shotsUs.getOrNull(shown[k])?.let { min(LIFE, (windowUs - it) / 1_000_000).toFloat() } ?: 0f
            },
            number = last,
        )
    }

    companion object {
        /** How long after one shot the next comes, about, off the beat. */
        const val GAP_US = 3_150_000.0

        /** How many seconds the pieces of a shot show at most. */
        const val LIFE = 4.0
    }
}
