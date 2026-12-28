package co.openvine.app.videoeffects

import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Emoji mosaic: the picture put together from small emoji, each the one whose
 * own colour comes closest to what the picture shows there.
 *
 * Every other row is shifted by half a cell, and each cell picks one of the
 * three closest emoji, so no pattern repeats. Behind its emoji each cell keeps
 * the picture's colour, a little darker, which holds the picture together. The
 * emoji come from [EmojiAtlas], in the emoji font of the phone that draws the
 * effect.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into emoji) and `size` (0.5–2: how large they are, as a
 * share of the default). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class EmojiMosaicVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = numberOf(params, "size", 1f, 0.5f, 2f)

    private val atlas = AssetTextures.upload(EmojiAtlas.bitmap)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setTexture("uEmoji", atlas, 1)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uScale", scale)
    }

    override fun release() {
        super.release()
        AssetTextures.delete(atlas)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.emojiMosaic"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> EmojiMosaicVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> EmojiMosaicVideoEffect(params) }
        }

        // `p` is in pixels with y up, from the bottom left, `s` is the shorter
        // side and `c` a cell's side. The shader is `shaders/emoji_mosaic.frag`
        // line for line.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uScale;
uniform sampler2D uEmoji;

// The atlas at q, in its pixels from its top left.
vec4 atlas(vec2 q) {
  return texture2D(uEmoji, q / vec2(768.0, 784.0));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float c = max(8.0, s / 24.0 * uScale);
  // Every other row is shifted by half a cell, so no gaps line up.
  float row = floor(p.y / c);
  float shift = fract(0.5 * row);
  vec2 cell = vec2(floor(p.x / c + shift), row);
  vec2 middle = (cell + 0.5 - vec2(shift, 0.0)) * c;
  vec3 mean = vec3(0.0);
  for (int i = 0; i < 9; i++) {
    float up = floor(float(i) / 3.0);
    mean += tap(middle + 0.33 * c * vec2(float(i) - 3.0 * up - 1.0, up - 1.0));
  }
  mean /= 9.0;
  vec3 step0 = floor(clamp(mean, 0.0, 1.0) * 15.0 + 0.5);
  vec3 names = floor(atlas(vec2(step0.b * 16.0 + step0.r + 0.5, 768.0 + step0.g + 0.5)).rgb * 255.0 + 0.5);
  float lot = fract(sin(dot(cell, vec2(12.9898, 78.233))) * 43758.5453);
  float which = lot < 0.45 ? names.r : (lot < 0.75 ? names.g : names.b);
  vec2 name = vec2(which - 16.0 * floor(which / 16.0), floor(which / 16.0));
  vec2 inCell = (p - middle) / c * 0.92 + 0.5;
  vec4 emoji = atlas(48.0 * name + clamp(48.0 * vec2(inCell.x, 1.0 - inCell.y), 0.5, 47.5));
  vec3 back = mean * 0.88;
  // The emoji takes on a little of the cell's own light, so slopes stay smooth.
  vec3 drawn = back * (1.0 - emoji.a) + emoji.rgb * (0.72 + 0.4 * dot(mean, vec3(0.299, 0.587, 0.114)));
  gl_FragColor = vec4(mix(tap(p), clamp(drawn, 0.0, 1.0), uIntensity), 1.0);
}
"""
    }
}

/**
 * The emoji the mosaic is made of, drawn once in this phone's emoji font: 16 by
 * 16 of them, and below them a table that names the three closest for each of
 * 16 x 16 x 16 colours, blue in 16 squares side by side, red across and green
 * down. A pixel of the table holds their numbers in red, green and blue.
 *
 * Mirrors the Swift `EmojiAtlas` and the Dart `emoji_atlas.dart`, which draws
 * the picker tile's.
 */
internal object EmojiAtlas {
    /** An emoji's side, in pixels. */
    const val GLYPH = 48

    /** How many emoji lie across the atlas and down it. */
    const val SIDE = 16

    /** How many shades of each channel the table tells apart. */
    const val SHADES = 16

    /** How wide an emoji is drawn, so none reaches the next cell. */
    private const val DRAWN = 46f

    /** The emoji, in the atlas's order. */
    val EMOJI: List<String> = """
        😀 😂 😍 🥳 😎 🤩 😴 🤢 🤮 🥶 🥵 😡 😈 👿 👻 💀
        👽 🤖 💩 🎃 😺 🙈 🐵 🐶 🐺 🦊 🦝 🐱 🦁 🐯 🐴 🦄
        🦓 🦌 🐮 🐷 🐗 🐭 🐹 🐰 🐻 🐨 🐼 🐸 🐲 🐔 🐧 🐦
        🐤 🦆 🦉 🦇 🐝 🐛 🦋 🐌 🐞 🐜 🦗 🕷 🦂 🐢 🐍 🦎
        🐙 🦑 🦐 🦀 🐡 🐠 🐟 🐬 🐳 🐋 🦈 🐊 🐅 🐆 🦍 🐘
        🦏 🐪 🦒 🐃 🐂 🐄 🐎 🐖 🐏 🐑 🐐 🐕 🐩 🐈 🐓 🦃
        🕊 🐇 🐁 🐀 🐿 🦔 🌵 🎄 🌲 🌳 🌴 🌱 🌿 ☘️ 🍀 🍃
        🍂 🍁 🍄 🌾 💐 🌷 🌹 🥀 🌺 🌸 🌼 🌻 🌞 🌝 🌚 🌕
        🌑 🌍 🌎 💫 ⭐️ 🌟 ✨ ⚡️ 🔥 🌪 🌈 ☀️ ⛅️ ☁️ 🌧 ❄️
        ⛄️ 💧 💦 🌊 🍏 🍎 🍐 🍊 🍋 🍌 🍉 🍇 🍓 🍈 🍒 🍑
        🥭 🍍 🥥 🥝 🍅 🍆 🥑 🥦 🥬 🥒 🌶 🌽 🥕 🥔 🍠 🥐
        🍞 🥖 🥨 🧀 🥚 🍳 🥞 🥓 🥩 🍗 🍔 🍟 🍕 🌭 🥪 🌮
        🌯 🥗 🍝 🍜 🍣 🍱 🍚 🍙 🍘 🍡 🍧 🍨 🍦 🥧 🧁 🍰
        🎂 🍮 🍭 🍬 🍫 🍿 🍩 🍪 🌰 🥜 🍯 🥛 ☕️ 🍵 🥤 🍺
        🍷 🍸 🍹 ⚽️ 🏀 🏈 ⚾️ 🎾 🏐 🎱 🏓 🎨 🎬 🎤 🎧 🎹
        🥁 🎷 🎸 🎻 🎲 🎯 🎳 🎮 🚗 🚕 🚙 🚌 🚓 🚑 🚒 🚜
    """.trim().split(Regex("\\s+"))

    /** The atlas and its table, its colours premultiplied. */
    val bitmap: Bitmap by lazy {
        val width = GLYPH * SIDE
        val bitmap = Bitmap.createBitmap(width, width + SHADES, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG or Paint.FILTER_BITMAP_FLAG)
        paint.textSize = 100f
        paint.textSize = 100f * DRAWN / paint.measureText(EMOJI.first())
        val bounds = Rect()
        for ((index, emoji) in EMOJI.withIndex()) {
            // An older phone's font misses the newest ones: their cells stay
            // empty, and the table never names them.
            if (!paint.hasGlyph(emoji)) continue
            val left = index % SIDE * GLYPH
            val top = index / SIDE * GLYPH
            paint.getTextBounds(emoji, 0, emoji.length, bounds)
            canvas.save()
            canvas.clipRect(left, top, left + GLYPH, top + GLYPH)
            canvas.drawText(
                emoji,
                left + GLYPH / 2f - bounds.exactCenterX(),
                top + GLYPH / 2f - bounds.exactCenterY(),
                paint,
            )
            canvas.restore()
        }
        val pixels = IntArray(width * width)
        bitmap.getPixels(pixels, 0, width, 0, 0, width, width)
        val shades = SHADES * SHADES
        bitmap.setPixels(tableOf(coloursOf(pixels)), 0, shades, 0, width, shades, SHADES)
        bitmap
    }

    /**
     * Each emoji's own colour in the atlas's [pixels], ARGB and not
     * premultiplied: red, green and blue, and the share of its cell it covers,
     * all from 0 to 1.
     */
    private fun coloursOf(pixels: IntArray): List<FloatArray> = List(SIDE * SIDE) { index ->
        val sum = FloatArray(4)
        for (y in 0 until GLYPH) {
            var at = (index / SIDE * GLYPH + y) * GLYPH * SIDE + index % SIDE * GLYPH
            repeat(GLYPH) {
                val argb = pixels[at++]
                val alpha = (argb ushr 24) / 255f
                sum[0] += alpha * (argb shr 16 and 0xFF) / 255f
                sum[1] += alpha * (argb shr 8 and 0xFF) / 255f
                sum[2] += alpha * (argb and 0xFF) / 255f
                sum[3] += alpha
            }
        }
        val cover = maxOf(sum[3], 1e-6f)
        floatArrayOf(sum[0] / cover, sum[1] / cover, sum[2] / cover, sum[3] / (GLYPH * GLYPH))
    }

    /** The table's pixels, ARGB, for emoji of these [colours]; see [coloursOf]. */
    fun tableOf(colours: List<FloatArray>): IntArray = IntArray(SHADES * SHADES * SHADES) { index ->
        val red = index % SHADES
        val blue = index / SHADES % SHADES
        val green = index / (SHADES * SHADES)
        val top = (SHADES - 1).toFloat()
        val names = closest(red / top, green / top, blue / top, colours)
        (0xFF shl 24) or (names[0] shl 16) or (names[1] shl 8) or names[2]
    }

    /**
     * The numbers of the three emoji of [colours] closest to a colour, the
     * closest first: by how far their channels and their brightness lie from
     * it, with a small advantage for one that fills more of its cell. One that
     * fills less than 30% is never taken.
     */
    fun closest(red: Float, green: Float, blue: Float, colours: List<FloatArray>): IntArray {
        val names = IntArray(3)
        val far = FloatArray(3) { Float.MAX_VALUE }
        for ((index, colour) in colours.withIndex()) {
            if (colour[3] <= 0.3f) continue
            val dr = colour[0] - red
            val dg = colour[1] - green
            val db = colour[2] - blue
            val light = 0.3f * dr + 0.59f * dg + 0.11f * db
            val distance = 2f * dr * dr + 3f * dg * dg + 1.5f * db * db + 3f * light * light + 0.12f * (1f - colour[3])
            var place = 3
            while (place > 0 && distance < far[place - 1]) place--
            if (place > 2) continue
            for (later in 2 downTo place + 1) {
                names[later] = names[later - 1]
                far[later] = far[later - 1]
            }
            names[place] = index
            far[place] = distance
        }
        return names
    }
}
