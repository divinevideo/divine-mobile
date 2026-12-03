package co.openvine.app.videoeffects

import android.graphics.Bitmap
import android.graphics.BitmapFactory
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import java.util.Base64

/**
 * Emoji rain: an emoji the creator picked falling over the picture, or
 * floating up it.
 *
 * As the particles, the picture is covered by a grid of cells in three
 * layers, a far one with small, slow emoji and nearer ones with larger,
 * faster ones; each cell holds at most one emoji, swaying and rocking, placed
 * by a hash of the cell. The emoji is the picture the Dart editor drew of it
 * once, in the emoji font of the phone it was picked on, so the preview and
 * the export show the same emoji, and so does a draft opened on an iPhone. It
 * is uploaded as a second texture, its colours premultiplied as GLUtils
 * uploads them, and read with four bilinear taps a pixel, as the Swift
 * `EmojiRainVideoEffect` and the picker tile's `shaders/emoji_rain.frag` read
 * it.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * many of the cells hold an emoji), `emoji` (a map of the emoji's `text` and
 * its `image`: a square PNG, base64-encoded), `direction` (1 for the emoji to
 * fall, -1 for them to float up), `size` (0.5–2.5), `speed` (0.1–3) and
 * `wind` (-1–1), the last three as the particles read them. Without a
 * picture it draws no emoji.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the emoji in and out.
 */
class EmojiRainVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2.5f)

    private val speed = numberOf(params, "speed", 1f, 0.1f, 3f)

    private val wind = numberOf(params, "wind", 0f, -1f, 1f)

    private val direction = directionOf(params)

    private val hasPicture: Boolean

    private val emojiTexture: Int

    init {
        val picture = pictureBytesOf(params)?.let(::decode)
        hasPicture = picture != null
        val bitmap = picture ?: emptyPicture()
        emojiTexture = AssetTextures.upload(bitmap)
        bitmap.recycle()
    }

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setTexture("uEmoji", emojiTexture, 1)
        shader.setFloat("uIntensity", if (hasPicture) intensity else 0f)
        shader.setFloat("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        shader.setFloat("uScale", scale)
        shader.setFloat("uSpeed", speed)
        shader.setFloat("uWind", wind)
        shader.setFloat("uDirection", direction)
        shader.setFloat("uFade", fade.at(effectTimeUs))
    }

    override fun release() {
        super.release()
        AssetTextures.delete(emojiTexture)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.emojiRain"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> EmojiRainVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> EmojiRainVideoEffect(params) }
        }

        /**
         * The PNG of the emoji's picture in [params], or `null` when there is
         * none or it is not base64.
         */
        fun pictureBytesOf(params: Map<String, Any?>): ByteArray? {
            val image = (params["emoji"] as? Map<*, *>)?.get("image") as? String
            if (image.isNullOrEmpty()) return null
            return try {
                Base64.getDecoder().decode(image)
            } catch (error: IllegalArgumentException) {
                null
            }
        }

        /** [png] decoded to exactly the colours it holds, premultiplied, or `null`. */
        private fun decode(png: ByteArray): Bitmap? {
            val options = BitmapFactory.Options().apply {
                inPreferredConfig = Bitmap.Config.ARGB_8888
                inScaled = false
            }
            return BitmapFactory.decodeByteArray(png, 0, png.size, options)
        }

        /** A transparent pixel, bound in place of a missing picture. */
        private fun emptyPicture(): Bitmap = Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888)

        // Sizes within a cell are in cells; `s` is the frame's shorter side.
        // The picture's first row, the emoji's top, is at t = 0, as GLUtils
        // uploads a bitmap top row first. The hash is the particles'.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uTime;
uniform float uScale;
uniform float uSpeed;
uniform float uWind;
uniform float uDirection;
uniform float uFade;
uniform sampler2D uEmoji;

vec3 hash3(vec2 p) {
  vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
  q += dot(q, q.yxz + 3.33);
  return fract((q.xxy + q.yzz) * q.zyx);
}

vec2 turn(vec2 d, float angle) {
  float c = cos(angle);
  float n = sin(angle);
  return vec2(c * d.x + n * d.y, c * d.y - n * d.x);
}

// The emoji's picture at u, from 0 to 1 across it with y up, transparent
// outside it.
vec4 emojiAt(vec2 u) {
  if (u.x < 0.0 || u.x > 1.0 || u.y < 0.0 || u.y > 1.0) return vec4(0.0);
  return texture2D(uEmoji, vec2(u.x, 1.0 - u.y));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float t = uTime;
  vec3 color = tap(p);
  float drift = 0.3 * uWind;
  float rise = (uDirection < 0.0 ? 0.09 : -0.16) * uSpeed;
  for (int k = 0; k < 3; k++) {
    float depth = 0.55 + 0.225 * float(k);
    float cell = s * 0.32 * uScale * depth;
    vec2 q = (p - vec2(drift * depth * t * s, rise * depth * t * s)) / cell + vec2(0.37 * float(k), 0.0);
    vec2 id = floor(q) + vec2(131.0, 71.0) * float(k);
    vec3 h = hash3(id);
    if (h.z >= 0.5 * uIntensity) continue;
    vec3 g = hash3(id + 17.0);
    vec2 d = fract(q) - (0.25 + 0.5 * h.xy);
    d.x -= 0.08 * sin(t * (0.6 + 0.6 * g.x) + 6.2832 * g.y);
    float radius = 0.09 + 0.03 * g.z;
    vec2 u = turn(d, 0.35 * sin(t * (0.8 + 0.8 * g.x) + 6.2832 * h.y)) / (2.0 * radius) + 0.5;
    float pixel = 0.25 / (2.0 * radius * cell);
    vec4 e = 0.25 * (emojiAt(u + vec2(-pixel, -pixel)) + emojiAt(u + vec2(pixel, -pixel)) +
      emojiAt(u + vec2(-pixel, pixel)) + emojiAt(u + vec2(pixel, pixel)));
    float alpha = (0.7 + 0.3 * depth) * uFade;
    color = color * (1.0 - e.a * alpha) + e.rgb * alpha;
  }
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}
