package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Burning motion: flames rise from wherever something in the picture moves.
 *
 * The flames over a pixel come from what moved below it: points down a column
 * that sways with rising noise are checked for movement, the difference
 * between two earlier frames, the lower ones in the newer pair and the higher
 * ones in the older, so the fire goes on rising after what lit it has passed.
 * The earlier frames are read an eighth of the size, where noise and grain do
 * not count as movement.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strong the fire is), `sensitivity` (0–1: how little movement lights it),
 * `size` (0.5–1.5: how high the flames reach, as a share of the default) and
 * `speed` (0–2: how fast they rise, as a share of the default; any faster they
 * could flash). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
 * and out.
 */
class BurningMotionVideoEffect(params: Map<String, Any?>) :
    EarlierFramesShaderEffect(
        FRAGMENT_SHADER,
        longArrayOf(
            TimeVideoEffects.frameOffsetUs(3),
            TimeVideoEffects.frameOffsetUs(6),
            TimeVideoEffects.frameOffsetUs(12),
        ),
        historyScale = 0.125f,
    ) {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val fade = EffectFade.of(params)

    private val spread = spreadOf(ShaderVideoEffect.numberOf(params, "sensitivity", 0.5f, 0f, 1f))

    private val reach = ShaderVideoEffect.numberOf(params, "size", 1f, 0.5f, 1.5f)

    private val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 2f)

    override val repeatsNewer = true

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0 * speed).toFloat())
        shader.setFloat("uSpread", spread)
        shader.setFloat("uReach", reach)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.burningMotion"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> BurningMotionVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> BurningMotionVideoEffect(params) }
        }

        /**
         * How far the change that counts as movement is scaled at
         * [sensitivity]: 0.6 at the default 0.5, smaller as it rises.
         */
        fun spreadOf(sensitivity: Float): Float = maxOf(0.2f, 1.2f - 1.2f * sensitivity)

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/burning_motion.frag` line for
        // line, but for where the earlier frames come from.
        private val FRAGMENT_SHADER = EarlierFramesShaderEffect.prelude(3) + """
uniform float uIntensity;
uniform float uTime;
uniform float uSpread;
uniform float uReach;

// The earlier frame n at q, 0 the newest.
vec3 earlier(vec2 q, float n) {
  vec2 uv = clamp(q, vec2(0.5), uSize - 0.5) / uSize;
  if (n < 0.5) return texture2D(uEarlier0, uv).rgb;
  if (n < 1.5) return texture2D(uEarlier1, uv).rgb;
  return texture2D(uEarlier2, uv).rgb;
}

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

float noise(vec2 p) {
  vec2 i = floor(p);
  vec2 f = p - i;
  f = f * f * (3.0 - 2.0 * f);
  return mix(mix(hash3(i).x, hash3(i + vec2(1.0, 0.0)).x, f.x), mix(hash3(i + vec2(0.0, 1.0)).x, hash3(i + vec2(1.0, 1.0)).x, f.x), f.y);
}

// How much moved at q between two earlier frames, older ones once `age` is
// past a half.
float moved(vec2 q, float age, float spread) {
  float n = step(0.5, age);
  return smoothstep(0.09 * spread, 0.3 * spread, length(earlier(q, n) - earlier(q, n + 1.0)));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  vec3 color = tap(p);
  float reach = 0.42 * uReach * s;
  vec2 x = p / s;
  // The air the flames rise in: it bends them, more the higher they are.
  float t = uTime;
  vec2 flow = vec2(noise(vec2(5.0 * x.x + 9.0, 4.0 * x.y - 2.2 * t)), noise(vec2(11.0 * x.x, 9.0 * x.y - 4.1 * t + 30.0))) - 0.5;
  // Tongues that stretch upwards and split.
  vec2 lick = vec2(15.0 * x.x + 3.2 * flow.x + 1.5 * flow.y, 4.2 * x.y - 3.1 * t);
  float tongue = 0.62 * noise(lick) + 0.38 * noise(vec2(2.3 * lick.x + 7.0, 2.1 * lick.y - 1.3 * t));
  float heat = 0.0;
  float glow = 0.0;
  for (int i = 0; i < 36; i++) {
    float age = (float(i) + 0.5) / 36.0;
    float m = moved(p - vec2((0.5 * flow.x + 0.22 * flow.y) * age * reach, age * reach), age, uSpread);
    // The higher above what moved, the narrower the tongues that get there.
    float gate = smoothstep(0.2 + 0.62 * age, 0.5 + 0.55 * age, tongue);
    heat += m * gate * (1.0 - 0.6 * age) * smoothstep(0.0, 0.2, age + 0.05);
    glow += m * (1.0 - age) / 18.0;
  }
  heat = (1.0 - exp(-0.165 * heat)) * uIntensity;
  // From a dark red edge through orange to a yellow heart.
  float cover = smoothstep(0.04, 0.4, heat);
  vec3 fire = mix(vec3(0.72, 0.07, 0.0), vec3(1.0, 0.42, 0.03), smoothstep(0.08, 0.42, heat));
  fire = mix(fire, vec3(1.0, 0.82, 0.28), smoothstep(0.4, 0.72, heat));
  fire = mix(fire, vec3(1.0, 0.97, 0.78), 0.8 * smoothstep(0.76, 1.0, heat));
  color = mix(color, color * vec3(1.0, 0.72, 0.5) + vec3(0.2, 0.05, 0.0), 0.7 * min(glow, 1.0) * uIntensity);
  color = 1.0 - (1.0 - clamp(color, 0.0, 1.0) * (1.0 - 0.55 * cover)) * (1.0 - fire * cover);
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
    }
}
