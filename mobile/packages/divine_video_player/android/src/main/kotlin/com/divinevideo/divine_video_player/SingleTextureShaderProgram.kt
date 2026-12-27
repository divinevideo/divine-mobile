// ABOUTME: Base of the player's GL stages: one output texture, and no frame of a former clip
// ABOUTME: in it once Media3 has switched the stage to the next clip

package com.divinevideo.divine_video_player

import androidx.media3.common.GlObjectsProvider
import androidx.media3.common.GlTextureInfo
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BaseGlShaderProgram
import androidx.media3.effect.GlShaderProgram

/**
 * A GL stage that draws into one output texture and leaves out the frame that
 * [FormerInputFilter] finds.
 */
@UnstableApi
internal abstract class SingleTextureShaderProgram(useHdr: Boolean) :
    BaseGlShaderProgram(/* useHighPrecisionColorComponents= */ useHdr, /* texturePoolCapacity= */ 1) {
    private val formerInput = FormerInputFilter()

    override fun setInputListener(inputListener: GlShaderProgram.InputListener) {
        formerInput.onInputSwitched()
        super.setInputListener(inputListener)
    }

    override fun queueInputFrame(
        glObjectsProvider: GlObjectsProvider,
        inputTexture: GlTextureInfo,
        presentationTimeUs: Long,
    ) {
        if (!formerInput.accepts(inputTexture)) return
        super.queueInputFrame(glObjectsProvider, inputTexture, presentationTimeUs)
    }

    override fun flush() {
        super.flush()
        formerInput.clear()
    }
}

/**
 * Finds the one frame of a former input that can still reach the stage after
 * Media3 switched it to the next input.
 *
 * Media3 announces the next clip while it reads ahead, and notes that the
 * current one ended. A seek does not reset that note (1.11.1,
 * `ExternalTextureManager.flush`), so the clip played after the seek counts as
 * ended early and the switch comes while one of its frames is on its way. The
 * frame's texture is gone by then, and drawing it takes the output texture
 * promised to the new input: playback fails with "Textures are all in use".
 *
 * Only the first frame after a switch can be such a frame: the stage has one
 * output texture, so no more than one is on its way.
 */
internal class FormerInputFilter {
    private var current: Any? = null
    private var former: Any? = null

    fun onInputSwitched() {
        former = current
    }

    /** Whether to draw a frame that came in [texture], the input's own object. */
    fun accepts(texture: Any): Boolean {
        val isFormer = texture === former
        former = null
        current = if (isFormer) null else texture
        return !isFormer
    }

    /** A flush drops every frame on its way. */
    fun clear() {
        current = null
        former = null
    }
}
