package co.openvine.app.videoeffects

import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.opengl.GLES20
import android.opengl.GLUtils
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import io.flutter.FlutterInjector
import java.util.concurrent.ConcurrentHashMap

/**
 * A colour-graded look: every colour of the picture is mapped through the
 * look's 33×33×33 lookup table, as a film stock or a colourist's grade would
 * map it.
 *
 * The table is a PNG as `tools/generate_looks.dart` writes it: 33 slices of
 * 33×33 side by side, one per blue level, with red growing to the right and
 * green downwards. A look the app carries has it in the Flutter assets, one
 * loaded from the effect catalog in a file on the device. It is uploaded as a
 * second texture; red and green interpolate within a slice
 * through the texture's bilinear filtering, and blue between the two nearest
 * slices. That is the trilinear interpolation Core Image's `CIColorCube` does
 * in the Swift `LookVideoEffect`, and both run on the sRGB-encoded values the
 * frames carry, so the preview and the export look the same on every
 * platform. The picker tile's `shaders/look.frag` is the same lookup.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * much of the look is mixed over the picture) and the `fadeInUs`, `fadeOutUs`
 * and `durationUs` that fade its strength in and out.
 */
class LookVideoEffect(table: Bitmap, params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val tableTexture = upload(table)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setTexture("uTable", tableTexture, 1)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
    }

    override fun release() {
        super.release()
        GLES20.glDeleteTextures(1, intArrayOf(tableTexture), 0)
    }

    /** Each look, under the id the Dart `CustomVideoEffect` names. */
    enum class Look(val id: String, val asset: String) {
        TEAL_ORANGE("divine.look.tealOrange", "teal_orange"),
        WARM_FILM("divine.look.warmFilm", "warm_film"),
        SLIDE_FILM("divine.look.slideFilm", "slide_film"),
        COOL_FILM("divine.look.coolFilm", "cool_film"),
        MATTE("divine.look.matte", "matte"),
        BLEACH_BYPASS("divine.look.bleachBypass", "bleach_bypass"),
        CROSS_PROCESS("divine.look.crossProcess", "cross_process"),
        GOLDEN_HOUR("divine.look.goldenHour", "golden_hour"),
        MOONLIGHT("divine.look.moonlight", "moonlight"),
        SILVER("divine.look.silver", "silver"),
        INFRARED("divine.look.infrared", "infrared"),
        HORROR("divine.look.horror", "horror"),
    }

    companion object {
        /**
         * The id every look loaded from the effect catalog is drawn under:
         * its table is the file its `tablePath` param names, so a new look
         * needs no id of its own here.
         */
        const val TABLE_FILE_ID = "divine.lookTable"

        /** The size of a table: 33 slices of 33×33 side by side. */
        private const val TABLE_WIDTH = 33 * 33
        private const val TABLE_HEIGHT = 33

        /** Decoded tables, kept once read: 12 of them take about 1.7 MB. */
        private val tables = ConcurrentHashMap<Look, Bitmap>()

        /**
         * The tables read from files last, 144 KB each. A file is named after
         * its content, so what was read from a path never goes out of date.
         */
        private val fileTables = LookTableFileCache(read = ::decodeFile)

        /**
         * Registers every look the app carries, each under its own id, and
         * the looks loaded from the effect catalog under [TABLE_FILE_ID], for
         * exports and for the editor preview. [assets] are the app's, which
         * hold the Flutter assets.
         */
        fun register(assets: AssetManager) {
            for (look in Look.values()) {
                CustomVideoEffects.register(look.id) { params -> LookVideoEffect(tableOf(assets, look), params) }
                VideoFrameEffects.register(look.id) { params -> LookVideoEffect(tableOf(assets, look), params) }
            }
            CustomVideoEffects.register(TABLE_FILE_ID) { params -> ofTableFile(params) }
            VideoFrameEffects.register(TABLE_FILE_ID) { params -> ofTableFile(params) }
        }

        /**
         * A look whose table is the file the `tablePath` in [params] names.
         * One that cannot be read leaves the picture as it is, as on iOS,
         * since throwing here would stop the whole preview.
         */
        private fun ofTableFile(params: Map<String, Any?>): LookVideoEffect {
            val table = (params["tablePath"] as? String)?.let(fileTables::get)
            return if (table != null) {
                LookVideoEffect(table, params)
            } else {
                LookVideoEffect(
                    Bitmap.createBitmap(1, 1, Bitmap.Config.ARGB_8888),
                    params + ("intensity" to 0.0),
                )
            }
        }

        private fun decodeFile(path: String): Bitmap? =
            BitmapFactory.decodeFile(path, decodeOptions())
                ?.takeIf { it.width == TABLE_WIDTH && it.height == TABLE_HEIGHT }

        private fun decodeOptions() = BitmapFactory.Options().apply {
            inPreferredConfig = Bitmap.Config.ARGB_8888
            inScaled = false
        }

        /**
         * The table of [look], read on first use. The PNG carries no colour
         * profile, so it decodes to exactly the values it holds.
         */
        private fun tableOf(assets: AssetManager, look: Look): Bitmap = tables.getOrPut(look) {
            val key = FlutterInjector.instance().flutterLoader()
                .getLookupKeyForAsset("assets/looks/${look.asset}.png")
            assets.open(key).use { stream ->
                checkNotNull(BitmapFactory.decodeStream(stream, null, decodeOptions())) {
                    "Could not decode the table of $look"
                }
            }
        }

        /** Uploads [table] as a texture, filtered bilinearly and clamped. */
        private fun upload(table: Bitmap): Int {
            val ids = IntArray(1)
            GLES20.glGenTextures(1, ids, 0)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, ids[0])
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
            GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, table, 0)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, 0)
            return ids[0]
        }

        // The lookup is `shaders/look.frag`'s line for line. The table's
        // first row, green 0, is at t = 0, as GLUtils uploads a bitmap top
        // row first. The frame is read through `tap`, which keeps `uSize`
        // in use: ShaderVideoEffect sets it, and Media3 throws when a set
        // uniform was compiled out.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform sampler2D uTable;
uniform float uIntensity;

const float kPoints = 33.0;

vec3 lookUp(vec3 color) {
  vec3 p = clamp(color, 0.0, 1.0) * (kPoints - 1.0);
  float lower = floor(p.b);
  float upper = min(lower + 1.0, kPoints - 1.0);
  vec2 texel = p.rg + 0.5;
  vec2 tableSize = vec2(kPoints * kPoints, kPoints);
  vec3 a = texture2D(uTable, vec2(lower * kPoints + texel.x, texel.y) / tableSize).rgb;
  vec3 b = texture2D(uTable, vec2(upper * kPoints + texel.x, texel.y) / tableSize).rgb;
  return mix(a, b, p.b - lower);
}

void main() {
  vec3 color = tap(vTexCoord * uSize);
  gl_FragColor = vec4(mix(color, lookUp(color), uIntensity), 1.0);
}
"""
    }
}

/**
 * What [read] made of the files asked for last: only [capacity] of them, as any
 * number of looks can be loaded from the effect catalog.
 */
internal class LookTableFileCache<T : Any>(
    private val capacity: Int = 8,
    private val read: (String) -> T?,
) {
    private val tables = LinkedHashMap<String, T>(capacity, 0.75f, true)

    /**
     * The table at [path], read when it is not among the last ones, or null
     * when it cannot be read, which the next call tries again.
     */
    @Synchronized
    fun get(path: String): T? {
        tables[path]?.let { return it }
        val table = read(path) ?: return null
        tables[path] = table
        if (tables.size > capacity) tables.remove(tables.keys.first())
        return table
    }
}
