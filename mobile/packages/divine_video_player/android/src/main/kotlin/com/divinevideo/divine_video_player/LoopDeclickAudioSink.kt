package com.divinevideo.divine_video_player

import androidx.media3.common.C
import androidx.media3.common.Format
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.audio.AudioSink
import androidx.media3.exoplayer.audio.ForwardingAudioSink
import java.nio.ByteBuffer

/**
 * Tells [LoopDeclickAudioProcessor] where a looping video restarts.
 *
 * The only signal a seamless loop sends the audio path is the stream change
 * ExoPlayer reports when it moves from one media period to the next —
 * including the repeat of a single item under `REPEAT_MODE_ALL`.
 * `MediaCodecAudioRenderer` raises it from `onProcessedStreamChange` *after*
 * the last buffer of the finished stream has been handed to the sink and
 * *before* the first buffer of the next one, so the anchor lands exactly on
 * the join.
 *
 * In media3 1.10 the sink then handles the rest itself before that first
 * buffer: `handleDiscontinuity` sets `startMediaTimeUsNeedsSync`, and the next
 * `handleBuffer` runs `drainToEndOfStream()` — which is what releases the
 * held-back tail, faded — and then `setupAudioProcessors()`, which flushes the
 * pipeline and re-anchors the frame counter.
 *
 * One job is left that the flush cannot do, and it is load-bearing: this is
 * the only point that can tell a loop restart from a seek, so it is where the
 * seek offset is retired.
 */
@UnstableApi
internal class LoopDeclickAudioSink(
    sink: AudioSink,
    private val processor: LoopDeclickAudioProcessor,
) : ForwardingAudioSink(sink) {

    private var format: Format? = null
    private var priming: Priming? = null

    private class Priming(val data: ByteBuffer, val timeUs: Long, val count: Int)

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        super.configure(audioSinkConfig)
        if (format != audioSinkConfig.format) priming = null
        format = audioSinkConfig.format
    }

    // The first buffer of the next episode triggers the drain of the last
    // one. This is the last chance to see both sides of the cut together.
    override fun handleBuffer(
        buffer: ByteBuffer,
        presentationTimeUs: Long,
        encodedAccessUnitCount: Int,
    ): Boolean {
        val next = format
        val pending = priming
        if (processor.awaitingPreview && next != null && next.pcmEncoding == C.ENCODING_PCM_16BIT) {
            // AAC priming can occupy an entire decoder buffer. Forwarding
            // it now drains the previous clip before we can hear the next.
            // Keep at most one priming-only buffer, never playable audio.
            if (pending == null && next.encoderDelay in 1..4096 && next.channelCount in 1..8 &&
                buffer.remaining() == next.encoderDelay * next.channelCount * 2
            ) {
                val copy = ByteBuffer.allocateDirect(buffer.remaining()).order(buffer.order())
                copy.put(buffer)
                copy.flip()
                priming = Priming(copy, presentationTimeUs, encodedAccessUnitCount)
                return true
            }
            val delay = if (pending == null) next.encoderDelay else 0
            processor.previewNextStream(buffer, next.sampleRate, next.channelCount, delay)
        }
        if (pending != null) {
            // Media3 can apply backpressure. Retry the very same buffer
            // before consuming any of the renderer's incoming buffer.
            if (!super.handleBuffer(pending.data, pending.timeUs, pending.count)) return false
            priming = null
        }
        return super.handleBuffer(buffer, presentationTimeUs, encodedAccessUnitCount)
    }

    override fun flush() {
        priming = null
        processor.cancelPreview()
        super.flush()
    }

    override fun playToEndOfStream() {
        priming = null
        super.playToEndOfStream()
    }

    override fun reset() {
        priming = null
        processor.cancelPreview()
        format = null
        super.reset()
    }

    override fun handleDiscontinuity() {
        processor.onStreamChanged()
        super.handleDiscontinuity()
    }
}
