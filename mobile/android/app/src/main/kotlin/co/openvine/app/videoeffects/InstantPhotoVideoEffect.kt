package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Instant photo: the picture as an instant photo that is still developing. It
 * sits in a white paper frame, wider at the bottom, and comes up out of a pale
 * grey-green haze, first in grey and then in the film's faded colours, a little
 * sooner in some patches than in others.
 *
 * The frame, the haze and the shade along the photo's edge scale with the
 * shorter side. The photo is the whole picture, scaled up just enough to fill
 * the opening, so nothing stretches. Once it has developed it stands still.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * faded the film is; below the default the frame shrinks and the haze thins as
 * well) and `developUs` (0–5 s: how long the photo takes to develop; 0 shows it
 * finished). `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and
 * out.
 */
class InstantPhotoVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val development = InstantPhotoDevelopment(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uDeveloped", development.at(effectTimeUs))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.instantPhoto"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> InstantPhotoVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> InstantPhotoVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, and `s` is the
        // shorter side. The shader is `shaders/instant_photo.frag` line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uDeveloped;

float hash1(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * 0.1031);
  q += dot(q, q.yzx + 3.33);
  return fract((q.x + q.y) * q.z);
}

float noise(vec2 x) {
  vec2 i = floor(x);
  vec2 f = fract(x);
  vec2 w = f * f * (3.0 - 2.0 * f);
  float a = hash1(i);
  float b = hash1(i + vec2(1.0, 0.0));
  float c = hash1(i + vec2(0.0, 1.0));
  float d = hash1(i + vec2(1.0, 1.0));
  return mix(mix(a, b, w.x), mix(c, d, w.x), w.y);
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  // The frame is whole from the default intensity on; beyond it the film
  // only gets more faded.
  float k = min(1.45 * uIntensity, 1.0);
  vec2 low = vec2(0.055, 0.21) * s * k;
  vec2 high = uSize - vec2(0.055, 0.06) * s * k;
  vec2 middle = 0.5 * (low + high);
  vec2 extent = 0.5 * (high - low);
  float zoom = 0.5 * min(uSize.x / extent.x, uSize.y / extent.y);
  vec3 photo = tap(0.5 * uSize + (p - middle) * zoom);
  float level = dot(photo, vec3(0.299, 0.587, 0.114));
  vec3 film = mix(vec3(level), photo, 0.8) * 0.84 + 0.09;
  film += mix(vec3(-0.015, 0.02, 0.035), vec3(0.05, 0.025, -0.05), level);
  vec2 v = vec2(0.8 * p.x + 0.6 * p.y, 0.8 * p.y - 0.6 * p.x) / s;
  float blotch = 0.6 * noise(5.0 * v + 3.0) + 0.28 * noise(11.0 * v.yx) + 0.12 * noise(25.0 * v);
  float ready = smoothstep(0.0, 1.0, clamp(1.35 * uDeveloped - 0.35 * blotch, 0.0, 1.0));
  vec3 milk = vec3(0.56, 0.61, 0.6);
  vec3 developed = mix(vec3(level * 0.84 + 0.09), film, ready);
  float corner = 0.012 * s * k;
  vec2 q = abs(p - middle) - extent + corner;
  float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - corner;
  photo = mix(photo, mix(milk, mix(photo, developed, uIntensity), ready), k);
  photo *= 1.0 - 0.3 * k * exp(min(d, 0.0) / (0.01 * s));
  float fiber = noise(p / (0.006 * s)) - 0.5;
  vec3 paper = vec3(0.955, 0.945, 0.92) * (1.0 + 0.025 * fiber);
  paper *= 1.0 - 0.16 * exp(-max(d, 0.0) / (0.006 * s));
  gl_FragColor = vec4(mix(paper, photo, clamp(0.5 - d, 0.0, 1.0)), 1.0);
}
"""
    }
}

/**
 * How far an instant photo has developed at a moment of its window: evenly
 * from 0 to 1 over its `developUs`, or over [SHARE] of its `durationUs` when
 * the window is too short for that, so the finished photo always shows. The
 * frost's ice grows the same way.
 * Mirrors the Swift `InstantPhotoDevelopment`.
 */
class InstantPhotoDevelopment(params: Map<String, Any?>) {

    private val timeUs: Double

    init {
        val developUs = ShaderVideoEffect.numberOf(params, "developUs", DEFAULT_US, 0f, MAX_US)
        val windowUs = (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
            ?.takeIf { it.isFinite() && it > 0 }
        timeUs = minOf(developUs.toDouble(), windowUs?.times(SHARE) ?: MAX_US.toDouble())
    }

    /** How far the photo has developed [effectTimeUs] after its window started. */
    fun at(effectTimeUs: Long): Float =
        if (timeUs <= 0.0) 1f else (effectTimeUs / timeUs).coerceIn(0.0, 1.0).toFloat()

    companion object {
        private const val DEFAULT_US = 2_000_000f
        private const val MAX_US = 5_000_000f

        /** The most of its window a photo may take to develop. */
        const val SHARE = 0.8
    }
}
