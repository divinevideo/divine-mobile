package com.divinevideo.divine_video_player

import androidx.media3.common.C
import androidx.media3.common.GlTextureInfo
import androidx.media3.common.VideoFrameProcessingException
import androidx.media3.common.util.Size
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Test

/** Pins what a stage leaves out of what Media3 queues as frames. */
class SingleTextureShaderProgramTest {
    /** Records the frame sizes it is set up for, and stops there, short of any GL. */
    private class RecordingProgram : SingleTextureShaderProgram(/* useHdr= */ false) {
        val sizes = mutableListOf<Pair<Int, Int>>()

        override fun configure(
            inputWidth: Int,
            inputHeight: Int,
        ): Size {
            sizes += inputWidth to inputHeight
            throw VideoFrameProcessingException("no GL in this test")
        }

        override fun drawFrame(
            inputTexId: Int,
            presentationTimeUs: Long,
        ) = Unit
    }

    @Test
    fun `leaves out the end of a clip queued as a frame, and no frame after it`() {
        val program = RecordingProgram()
        program.setErrorListener({ it.run() }) {}
        val frame = GlTextureInfo(/* texId= */ 1, /* fboId= */ 1, /* rboId= */ C.INDEX_UNSET, 720, 1280)

        program.queueInputFrame(mockk(), GlTextureInfo.UNSET, C.TIME_END_OF_SOURCE)
        program.queueInputFrame(mockk(), frame, 33_333)

        assertEquals(listOf(720 to 1280), program.sizes)
    }
}
