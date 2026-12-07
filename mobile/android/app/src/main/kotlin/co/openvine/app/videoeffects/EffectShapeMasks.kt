package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.ShapeMaskEffectBlend
import com.divinevideo.divine_video_player.VideoFrameEffectMask
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Lets the editor preview limit an effect to a shape (#11692).
 *
 * The player hands each masked effect's `shapeMask` here; pro_video_editor's
 * [ShapeMaskEffectBlend] draws it, so the preview limits the effect exactly
 * where the export does.
 */
object EffectShapeMasks {
    /** Registers the masks with the editor preview's player. */
    fun register() {
        VideoFrameEffects.registerMasks { map -> ShapeMaskEffectBlend.fromMap(map)?.let(::Mask) }
    }

    private class Mask(private val blend: ShapeMaskEffectBlend) : VideoFrameEffectMask {
        override fun beginPicture(width: Int, height: Int) = blend.beginPicture(width, height)

        override fun finish(inputTextureId: Int, keyframeTimeUs: Long, outputFramebuffer: Int) =
            blend.finish(inputTextureId, keyframeTimeUs, outputFramebuffer)

        override fun release() = blend.release()
    }
}
