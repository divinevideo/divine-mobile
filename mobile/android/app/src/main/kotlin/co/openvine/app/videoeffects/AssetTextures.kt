package co.openvine.app.videoeffects

import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.opengl.GLES20
import android.opengl.GLUtils
import io.flutter.FlutterInjector

/**
 * Textures the effects read from the Flutter assets besides the frame, such
 * as the ASCII effect's glyph atlas and the camcorder's.
 */
internal object AssetTextures {
    /**
     * The Flutter asset [asset], a PNG without a colour profile, decoded to
     * exactly the values it holds. [assets] are the app's.
     */
    fun bitmapOf(assets: AssetManager, asset: String): Bitmap {
        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
        val options = BitmapFactory.Options().apply {
            inPreferredConfig = Bitmap.Config.ARGB_8888
            inScaled = false
        }
        return assets.open(key).use { stream ->
            checkNotNull(BitmapFactory.decodeStream(stream, null, options)) {
                "Could not decode $asset"
            }
        }
    }

    /**
     * Uploads [bitmap] as a texture, filtered bilinearly and clamped, its top
     * row first, at t = 0.
     */
    fun upload(bitmap: Bitmap): Int {
        val ids = IntArray(1)
        GLES20.glGenTextures(1, ids, 0)
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, ids[0])
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
        GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
        GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0)
        GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, 0)
        return ids[0]
    }

    /** Deletes the texture [id], which [upload] made. */
    fun delete(id: Int) {
        GLES20.glDeleteTextures(1, intArrayOf(id), 0)
    }
}
