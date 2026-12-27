// ABOUTME: Base of the player's GL stages: one output texture, without the frame of a former
// ABOUTME: clip and the end of a clip that Media3 can hand over as frames after a seek

package com.divinevideo.divine_video_player

import androidx.media3.common.C
import androidx.media3.common.GlObjectsProvider
import androidx.media3.common.GlTextureInfo
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.BaseGlShaderProgram
import androidx.media3.effect.GlShaderProgram

/**
 * A GL stage that draws into one output texture and leaves out what Media3 can
 * hand it by mistake after a seek near the end of a clip: the frame that
 * [FormerInputFilter] finds, and the end of the clip.
 *
 * While frames wait for the stage, Media3 queues the end of a clip behind them
 * as an entry without a texture, and skips one such entry, not two in a row.
 * The early end described at [FormerInputFilter] and the clip's own one can be
 * two in a row, and the second then comes here as a frame (1.11.1,
 * `FrameConsumptionManager.onReadyToAcceptInputFrame`). Drawing it fails with
 * "width or height is less than 0". The stage has passed on the end by then,
 * and the next frame comes from the next input or after a flush.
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
        if (presentationTimeUs == C.TIME_END_OF_SOURCE) return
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
 *
 * The texture tells the inputs apart because Media3 builds a new sampling stage
 * for every clip. Once it reuses one, as a TODO in
 * `InputSwitcher.switchToInput` plans, this would leave out the first frame of
 * every clip, so check that when upgrading Media3.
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
