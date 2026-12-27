package com.divinevideo.divine_video_player

import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.MimeTypes
import androidx.media3.common.audio.AudioProcessor
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import io.mockk.every
import io.mockk.mockk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertSame
import org.junit.Assert.assertTrue
import org.junit.Test
import java.nio.ByteBuffer
import java.nio.ByteOrder

@UnstableApi
class LoopDeclickAudioSinkTest {
    private val processor = LoopDeclickAudioProcessor().apply {
        series = true
        configure(AudioProcessor.AudioFormat(44_100, 1, C.ENCODING_PCM_16BIT))
        flush(AudioProcessor.StreamMetadata.DEFAULT)
    }
    private val inner = mockk<AudioSink>(relaxed = true)
    private val sink = LoopDeclickAudioSink(inner, processor)
    private val timestamps = mutableListOf<Long>()

    private fun buffer(level: Short) =
        ByteBuffer.allocateDirect(2048).order(ByteOrder.nativeOrder()).apply {
            repeat(1024) { putShort(level) }
            flip()
        }

    private fun startJoin() {
        processor.queueInput(buffer(20_000))
        processor.output
        sink.handleDiscontinuity()
        val format = Format.Builder()
            .setSampleMimeType(MimeTypes.AUDIO_RAW)
            .setPcmEncoding(C.ENCODING_PCM_16BIT)
            .setSampleRate(44_100)
            .setChannelCount(1)
            .setEncoderDelay(1024)
            .build()
        sink.configure(AudioSink.AudioSinkConfig.Builder(format).build())
        val priming = buffer(123)
        assertTrue(sink.handleBuffer(priming, 0L, 1))
        assertFalse(priming.hasRemaining())
        assertTrue(timestamps.isEmpty())
    }

    @Test
    fun `one whole buffer of priming before silence still fades the outgoing sound on drain`() {
        var lastSample = -1
        val silence = buffer(0)
        lateinit var held: ByteBuffer
        every { inner.handleBuffer(any(), any(), any()) } answers {
            val data = firstArg<ByteBuffer>()
            when (timestamps.size) {
                0 -> {
                    held = data
                    assertEquals(2048, data.remaining())
                    assertEquals(123, data.short.toInt())
                    processor.queueEndOfStream()
                    val tail = processor.output
                    lastSample = tail.getShort(tail.limit() - 2).toInt()
                }
                1 -> {
                    assertSame(held, data)
                    assertEquals(2, data.position())
                }
                else -> assertSame(silence, data)
            }
            timestamps.add(secondArg())
            if (timestamps.size == 1) {
                false
            } else {
                data.position(data.limit())
                true
            }
        }
        startJoin()
        assertFalse(sink.handleBuffer(silence, 23_220L, 1))
        assertEquals(0, silence.position())
        assertTrue(sink.handleBuffer(silence, 23_220L, 1))
        assertEquals(listOf(0L, 0L, 23_220L), timestamps)
        assertEquals(0, lastSample)
    }

    @Test
    fun `priming before continuous sound is not mistaken for silence`() {
        every { inner.handleBuffer(any(), any(), any()) } returns true
        startJoin()
        assertTrue(sink.handleBuffer(buffer(20_000), 23_220L, 1))
        processor.queueEndOfStream()
        val tail = processor.output
        assertEquals(20_000, tail.getShort(tail.limit() - 2).toInt())
    }

    @Test
    fun `a seek discards pending priming`() {
        every { inner.handleBuffer(any(), any(), any()) } answers {
            timestamps.add(secondArg())
            true
        }
        startJoin()
        sink.flush()
        assertTrue(sink.handleBuffer(buffer(0), 500_000L, 1))
        assertEquals(listOf(500_000L), timestamps)
    }
}
