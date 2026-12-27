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

    override fun configure(audioSinkConfig: AudioSink.AudioSinkConfig) {
        super.configure(audioSinkConfig)
        format = audioSinkConfig.format
    }

    // The first buffer of the next episode triggers the drain of the last
    // one. This is the last chance to see both sides of the cut together.
    override fun handleBuffer(buffer: ByteBuffer, presentationTimeUs: Long, encodedAccessUnitCount: Int): Boolean {
        val next = format
        if (processor.awaitingPreview && next != null && next.pcmEncoding == C.ENCODING_PCM_16BIT) {
            processor.previewNextStream(buffer, next.sampleRate, next.channelCount, next.encoderDelay)
        }
        return super.handleBuffer(buffer, presentationTimeUs, encodedAccessUnitCount)
    }

    override fun reset() {
        format = null
        super.reset()
    }

    override fun handleDiscontinuity() {
        processor.onStreamChanged()
        super.handleDiscontinuity()
    }
}
