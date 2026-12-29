package com.divinevideo.divine_video_player

import android.content.Context
import android.graphics.Bitmap
import android.opengl.GLES20
import android.opengl.GLUtils
import androidx.annotation.VisibleForTesting
import androidx.media3.common.VideoFrameProcessingException
import androidx.media3.common.util.GlProgram
import androidx.media3.common.util.GlUtil
import androidx.media3.common.util.Size
import androidx.media3.common.util.UnstableApi
import androidx.media3.effect.GlEffect
import androidx.media3.effect.GlShaderProgram
import java.util.concurrent.ConcurrentHashMap
import java.util.IdentityHashMap
import java.util.concurrent.atomic.AtomicReference
import kotlin.math.abs
import kotlin.math.roundToLong

/**
 * An effect the app draws on the player's frames, registered by id with
 * [VideoFrameEffects] and switched on from Dart with `setFrameEffects`.
 *
 * It receives earlier frames of the same clip, as many as [historyOffsetsUs]
 * asks for, so an effect such as an echo trail can be previewed. While
 * playing they come from what the player showed; after a seek the missing
 * ones are decoded from the clip's file.
 *
 * Every method runs on the player's GL thread with its context current.
 */
interface VideoFrameEffect {
    /** How far before the current frame each earlier frame lies, in µs of playback. */
    val historyOffsetsUs: LongArray

    /** The size earlier frames are kept at, relative to the video, 0.05..1. */
    val historyScale: Float get() = 1f

    /**
     * Draws the frame in [frameTextureId], a `GL_TEXTURE_2D` with its origin
     * at the bottom left, with the effect into the bound framebuffer.
     * [history] has one texture per offset, or null when the player has not
     * shown that far back in this clip.
     */
    fun render(frameTextureId: Int, width: Int, height: Int, history: List<Int?>)

    /**
     * Draws like the other [render], for an effect that changes over time:
     * [timeUs] is where the frame lies on the player's timeline, and
     * [effectTimeUs] how far past the start of the effect's window, as on iOS
     * and in pro_video_editor's export. The player calls this one; an effect
     * that looks the same at every moment need not override it.
     */
    fun render(
        frameTextureId: Int,
        width: Int,
        height: Int,
        history: List<Int?>,
        timeUs: Long,
        effectTimeUs: Long,
    ) = render(frameTextureId, width, height, history)

    /** Releases the effect's GL objects. */
    fun release() {}
}

/**
 * Limits a frame effect to a shape, as pro_video_editor's export limits an
 * effect with a `shapeMask`, registered with [VideoFrameEffects.registerMasks].
 *
 * The effect draws into [beginPicture]'s intermediate instead of its output;
 * [finish] lays that picture over the effect's input through the mask.
 *
 * Every method runs on the player's GL thread with its context current.
 */
interface VideoFrameEffectMask {
    /** Points the next draw at an intermediate of [width] x [height], cleared. */
    fun beginPicture(width: Int, height: Int)

    /**
     * Writes [inputTextureId] with the picture drawn since [beginPicture]
     * laid over it through the mask, as the mask is [keyframeTimeUs] into its
     * keyframes, to the framebuffer [outputFramebuffer].
     */
    fun finish(inputTextureId: Int, keyframeTimeUs: Long, outputFramebuffer: Int)

    /** Releases the mask's GL objects. */
    fun release() {}
}

/** The frame effects the app registered, by id. */
object VideoFrameEffects {
    private val factories = ConcurrentHashMap<String, (Map<String, Any?>) -> VideoFrameEffect>()
    private val maskFactory = AtomicReference<((Map<String, Any?>) -> VideoFrameEffectMask?)?>(null)

    /**
     * Registers [factory] under [id]. The player calls it on its GL thread
     * with the params Dart sends, so the effect may compile shaders there.
     */
    @JvmStatic
    fun register(id: String, factory: (Map<String, Any?>) -> VideoFrameEffect) {
        factories[id] = factory
    }

    internal fun factory(id: String): ((Map<String, Any?>) -> VideoFrameEffect)? = factories[id]

    /**
     * Registers what limits an effect with a `shapeMask` to its shape. The
     * player calls [factory] on its GL thread with the mask Dart sends;
     * without one, a masked effect covers the whole frame.
     */
    @JvmStatic
    fun registerMasks(factory: (Map<String, Any?>) -> VideoFrameEffectMask?) {
        maskFactory.set(factory)
    }

    internal fun maskFactory(): ((Map<String, Any?>) -> VideoFrameEffectMask?)? = maskFactory.get()
}

/**
 * What the player's main thread tells the frame-effect stage on the GL
 * thread: which effects, which of them are in their window now, the clip's
 * speed, where the last seek went, and earlier frames decoded after it.
 */
internal class FrameEffectsState {
    /**
     * An effect and its window on the player's timeline, either end open,
     * and the shape it is limited to, in pieces whose keyframes are timed
     * from [startUs]; none for the whole frame.
     */
    data class Config(
        val id: String,
        val params: Map<String, Any?>,
        val startUs: Long?,
        val endUs: Long?,
        val shapeMasks: List<MaskPiece> = emptyList(),
    )

    /**
     * The shape an effect is limited to from [fromUs] on the player's
     * timeline until the next piece; the first piece also holds before it.
     */
    data class MaskPiece(val fromUs: Long?, val shapeMask: Map<String, Any?>)

    /** A seek to [sourceUs] of clip [clipIndex]'s file. */
    class Seek(val generation: Int, val clipIndex: Int, val sourceUs: Long)

    /** A frame decoded from a clip's file: wanted for [targetUs], shown from [frameUs]. */
    class DecodedFrame(val targetUs: Long, val frameUs: Long, val bitmap: Bitmap)

    /** Earlier frames decoded from clip [clipIndex]'s file; they replace the previous ones. */
    class Fill(val clipIndex: Int, val frames: List<DecodedFrame>)

    @Volatile var configs: List<Config> = emptyList()
        private set
    @Volatile var configVersion = 0
        private set

    /** Per config, whether the playhead is inside its window. */
    @Volatile var enabled: BooleanArray = BooleanArray(0)

    /** The current clip's speed, which turns playback offsets into media time. */
    @Volatile var speed = 1f

    /** The offsets the effects ask for, published by the GL thread once it built them. */
    @Volatile var historyOffsetsUs: LongArray = LongArray(0)

    /**
     * The largest size any effect keeps its earlier frames at, which frames
     * decoded after a seek are decoded at, so each effect gets them at least
     * as sharp as it asked.
     */
    @Volatile var historyScale = 1f

    /** The [configVersion] [historyOffsetsUs] and [historyScale] belong to. */
    @Volatile var publishedConfigVersion = -1

    /** Called on the GL thread once it published the offsets of new effects. */
    @Volatile var onConfigPublished: (() -> Unit)? = null

    /** What [drawFrame] produced for a frame: its [version] and whether every earlier frame it asked for was there. */
    private data class DrawnFrame(val version: Int, val completeHistory: Boolean)

    /** What each of the last frames was drawn with, by presentation time. */
    private val drawnFrames = LinkedHashMap<Long, DrawnFrame>()

    /** Records that the frame at [presentationTimeUs] was drawn with [version]. */
    fun recordDrawn(presentationTimeUs: Long, version: Int, completeHistory: Boolean = true) {
        synchronized(drawnFrames) {
            // Taken out first, so a frame drawn again counts as the newest.
            drawnFrames.remove(presentationTimeUs)
            drawnFrames[presentationTimeUs] = DrawnFrame(version, completeHistory)
            if (drawnFrames.size > MAX_DRAWN_VERSIONS) drawnFrames.remove(drawnFrames.keys.first())
        }
    }

    /** Whether the frame at [presentationTimeUs] was drawn with the current [configs]. */
    fun drawnWithCurrentConfigs(presentationTimeUs: Long): Boolean = synchronized(drawnFrames) {
        drawnFrames[presentationTimeUs]?.version == configVersion
    }

    /** Whether the frame at [presentationTimeUs] was drawn with the current [configs] and every earlier frame they asked for. */
    fun drawnWithCompleteHistory(presentationTimeUs: Long): Boolean = synchronized(drawnFrames) {
        val drawn = drawnFrames[presentationTimeUs]
        drawn != null && drawn.version == configVersion && drawn.completeHistory
    }

    /** The last seek, which the first frame the player shows after it belongs to. */
    @Volatile var seek = Seek(0, NO_CLIP, 0L)
        private set

    /** Decoded frames the GL thread has not taken yet. */
    val pendingFill = AtomicReference<Fill?>()

    /**
     * A move of the player to [timelineUs] on its timeline, which the first
     * frame after the next flush shows; null when that place is not known.
     */
    class Reposition(val generation: Int, val timelineUs: Long?)

    /**
     * The player's timeline as its frames step through it: its [clips] one
     * after the other, starting over at the end when [looping].
     *
     * Frames step through each clip's media time, which a clip at a speed
     * of its own plays faster or slower than the timeline.
     */
    class Timeline(val clips: List<Clip>, val looping: Boolean) {
        /** A clip [mediaUs] of media long, played at [speed]. */
        data class Clip(val mediaUs: Long, val speed: Float) {
            /** How long the clip lasts on the timeline. */
            val timelineUs: Long = (mediaUs / speed.toDouble()).roundToLong()
        }

        /** How long the timeline lasts. */
        val lengthUs: Long = clips.sumOf { it.timelineUs }

        /** How much media the frames of one pass through the timeline span. */
        val mediaLengthUs: Long = clips.sumOf { it.mediaUs }

        /** How far into the media of all clips [timelineUs] lies. */
        fun mediaUsAt(timelineUs: Long): Long {
            var timelineStartUs = 0L
            var mediaStartUs = 0L
            for ((index, clip) in clips.withIndex()) {
                if (timelineUs < timelineStartUs + clip.timelineUs || index == clips.lastIndex) {
                    return mediaStartUs + ((timelineUs - timelineStartUs) * clip.speed.toDouble()).roundToLong()
                }
                timelineStartUs += clip.timelineUs
                mediaStartUs += clip.mediaUs
            }
            return timelineUs
        }

        /** Where on the timeline [mediaUs] into the media of all clips lies. */
        fun timelineUsAt(mediaUs: Long): Long {
            var timelineStartUs = 0L
            var mediaStartUs = 0L
            for ((index, clip) in clips.withIndex()) {
                if (mediaUs < mediaStartUs + clip.mediaUs || index == clips.lastIndex) {
                    return timelineStartUs + ((mediaUs - mediaStartUs) / clip.speed.toDouble()).roundToLong()
                }
                timelineStartUs += clip.timelineUs
                mediaStartUs += clip.mediaUs
            }
            return mediaUs
        }
    }

    /** The last move of the player, see [repositionTo]. */
    @Volatile var reposition = Reposition(0, null)
        private set

    /** The timeline frames step through, or null while it is not known. */
    @Volatile var timeline: Timeline? = null

    /** Where the main thread last saw the playhead, in µs on the timeline. */
    @Volatile var playheadUs = 0L

    fun setConfigs(configs: List<Config>) {
        this.configs = configs
        enabled = BooleanArray(configs.size) { true }
        configVersion++
    }

    /** Records a seek to [sourceUs] of clip [clipIndex]'s file. Call before the player seeks. */
    @Synchronized
    fun seekTo(clipIndex: Int, sourceUs: Long) {
        seek = Seek(seek.generation + 1, clipIndex, sourceUs)
    }

    /**
     * Records that the player moves to [timelineUs] on its timeline. Call
     * before every seek or prepare, so the frame-effect stage can tell where
     * each frame lies.
     */
    @Synchronized
    fun repositionTo(timelineUs: Long?) {
        reposition = Reposition(reposition.generation + 1, timelineUs)
    }

    companion object {
        const val NO_CLIP = -1

        /** More than the few frames the stage draws ahead of the screen. */
        private const val MAX_DRAWN_VERSIONS = 32
    }
}

/**
 * The player's frame-effect stage: draws the active [VideoFrameEffect]s on
 * every frame and keeps the earlier frames they ask for.
 */
@UnstableApi
internal class FrameEffectsGlEffect(@get:VisibleForTesting val state: FrameEffectsState) : GlEffect {
    override fun toGlShaderProgram(context: Context, useHdr: Boolean): GlShaderProgram {
        if (useHdr) throw VideoFrameProcessingException("Frame effects do not support HDR")
        return Program(state)
    }

    override fun isNoOp(inputWidth: Int, inputHeight: Int): Boolean = false

    /**
     * Earlier frames come from two places. While playing, the frames the
     * player showed are kept, by their presentation time. After a seek, the
     * frames decoded from the clip's file stand in for the ones not shown
     * yet; they are matched by time in the file, which the first frame shown
     * after the seek ties to the presentation times.
     */
    @UnstableApi
    private class Program(private val state: FrameEffectsState) : SingleTextureShaderProgram(useHdr = false) {

        private data class Entry(val timeUs: Long, val slot: Int)

        /**
         * The frames the player showed, kept at one size for the effects
         * that ask for it; see [FrameEffectsHistoryPlan].
         */
        private class Store(val scale: Float) {
            var maxOffsetUs = 0L
            var width = 0
            var height = 0
            val entries = ArrayList<Entry>()
            val slotTextures = ArrayList<Int>()
            val slotFbos = ArrayList<Int>()
            val freeSlots = ArrayDeque<Int>()
        }

        private class Decoded(val targetUs: Long, val frameUs: Long, val texture: Int)

        private val copy = GlProgram(VERTEX_SHADER, COPY_SHADER)
        private var effects: List<VideoFrameEffect?> = emptyList()
        /** The mask pieces of each effect, none for one over the whole frame. */
        private var masks: List<List<VideoFrameEffectMask?>> = emptyList()
        /** The configs [effects] were built from, one per effect. */
        private var configs: List<FrameEffectsState.Config> = emptyList()
        private var version = -1

        /** The seek [anchorUs] belongs to, and the last seek a flush followed. */
        private var seek: FrameEffectsState.Seek? = null
        private var anchorUs: Long? = null
        private var flushedGeneration = -1

        /**
         * The move the next frame shows, taken at a flush and at the first
         * frame; and the frame that showed the last move, by its presentation
         * time and its place on the timeline.
         */
        private var pendingReposition: FrameEffectsState.Reposition? = null
        private var timelineAnchor: Pair<Long, Long>? = null
        private var lastPresentationUs: Long? = null

        private var width = 0
        private var height = 0
        private var stores: List<Store> = emptyList()
        /** Per effect, the store in [stores] its earlier frames come from. */
        private var storeOfEffect: List<Int?> = emptyList()
        private var decodedClip = FrameEffectsState.NO_CLIP
        private val decoded = ArrayList<Decoded>()
        private val tempTextures = intArrayOf(NONE, NONE)
        private val tempFbos = intArrayOf(NONE, NONE)

        override fun configure(inputWidth: Int, inputHeight: Int): Size {
            if (inputWidth != width || inputHeight != height) {
                width = inputWidth
                height = inputHeight
                deleteTextures()
                updateStoreSizes()
            }
            return Size(inputWidth, inputHeight)
        }

        override fun drawFrame(inputTexId: Int, presentationTimeUs: Long) {
            try {
                val outputFbo = currentFramebuffer()
                syncEffects()
                anchor(presentationTimeUs)
                anchorTimeline(presentationTimeUs)
                applyFill()

                val speed = state.speed.coerceAtLeast(0.01f)
                val sourceUs = frameSourceUs(presentationTimeUs)
                val frameUs = frameTimelinePosition(presentationTimeUs)
                val enabled = frameUs?.let { effectWindowsAt(state.configs, it) } ?: state.enabled
                val timeUs = frameUs ?: state.playheadUs
                val active = effects.indices.filter { i ->
                    effects[i] != null && enabled.getOrElse(i) { true }
                }
                var completeHistory = true
                if (active.isEmpty()) {
                    drawCopy(inputTexId)
                } else {
                    var source = inputTexId
                    active.forEachIndexed { n, i ->
                        val effect = effects[i]!!
                        val last = n == active.lastIndex
                        val target = if (last) {
                            GlUtil.focusFramebufferUsingCurrentContext(outputFbo, width, height)
                            outputFbo
                        } else {
                            focusTemp(n % 2)
                            tempFbos[n % 2]
                        }
                        // A masked effect draws into the mask's picture,
                        // which is then laid over its input into the target.
                        val mask = configs.getOrNull(i)
                            ?.let { maskPieceAt(it.shapeMasks, timeUs) }
                            ?.let { masks.getOrNull(i)?.getOrNull(it) }
                        mask?.beginPicture(width, height)
                        val store = storeOfEffect.getOrNull(i)?.let { stores.getOrNull(it) }
                        val earlier = effect.historyOffsetsUs.map { offset ->
                            val backUs = (offset * speed).toLong()
                            val limit = presentationTimeUs - backUs + TOLERANCE_US
                            store?.entries?.lastOrNull { it.timeUs <= limit }?.let { store.slotTextures[it.slot] }
                                ?: sourceUs?.let { decodedTexture(it - backUs) }
                        }
                        if (earlier.any { it == null }) completeHistory = false
                        val startUs = configs.getOrNull(i)?.startUs ?: 0L
                        effect.render(source, width, height, earlier, timeUs, timeUs - startUs)
                        GLES20.glActiveTexture(GLES20.GL_TEXTURE0)
                        mask?.finish(source, timeUs - startUs, target)
                        if (!last) source = tempTextures[n % 2]
                    }
                }

                // One frame per [KEEP_INTERVAL_US] of playback is plenty for
                // a trail and bounds the history: a fast clip at a high frame
                // rate would otherwise keep a hundred frames and more.
                val keepIntervalUs = (KEEP_INTERVAL_US * speed).toLong()
                for (store in stores) {
                    if (store.entries.none { abs(it.timeUs - presentationTimeUs) < keepIntervalUs }) {
                        keep(store, inputTexId, presentationTimeUs, speed)
                    }
                }
                GlUtil.focusFramebufferUsingCurrentContext(outputFbo, width, height)
                GlUtil.checkGlError()
                state.recordDrawn(presentationTimeUs, version, completeHistory)
            } catch (e: Exception) {
                throw VideoFrameProcessingException(e, presentationTimeUs)
            }
        }

        /**
         * Ties the first frame after a seek's flush to that seek. Frames of
         * the previous position can still arrive after the main thread
         * recorded a seek, and only the flush tells them apart. The player's
         * own seeks, such as a loop's, record none and tie nothing.
         */
        private fun anchor(presentationTimeUs: Long) {
            val current = state.seek
            if (flushedGeneration == current.generation && seek?.generation != current.generation) {
                seek = current
                anchorUs = presentationTimeUs
                clearHistory()
            } else if (newestKeptUs()?.let { presentationTimeUs < it - REDRAW_SLACK_US } == true) {
                // A new clip or loop starts its stream over, and the time in
                // the file no longer follows from the anchor.
                clearHistory()
                anchorUs = null
            }
        }

        /** Where the frame at [presentationTimeUs] lies in the decoded clip's file, if that is known. */
        private fun frameSourceUs(presentationTimeUs: Long): Long? {
            val anchor = anchorUs ?: return null
            val seek = seek ?: return null
            if (seek.clipIndex != decodedClip) return null
            return seek.sourceUs + (presentationTimeUs - anchor)
        }

        /**
         * Ties the first frame after a flush, and the very first frame, to
         * the player's last move. From there frames step through the
         * timeline in step with their presentation times, across clip
         * changes and loops; a stream that starts over unasked unties them.
         */
        private fun anchorTimeline(presentationTimeUs: Long) {
            val last = lastPresentationUs
            if (last == null) pendingReposition = state.reposition
            val pending = pendingReposition
            if (pending != null) {
                timelineAnchor = pending.timelineUs?.let { presentationTimeUs to it }
                pendingReposition = null
            } else if (last != null && presentationTimeUs < last - REDRAW_SLACK_US) {
                timelineAnchor = null
            }
            lastPresentationUs = presentationTimeUs
        }

        /**
         * Where the frame itself lies on the timeline, or null when that is
         * not known; the playhead the main thread last saw stands in then.
         * The pipeline runs a few frames ahead of the playhead, so only the
         * frame's own time puts a window on the frames it covers.
         */
        private fun frameTimelinePosition(presentationTimeUs: Long): Long? {
            val (anchorPresentationUs, anchorTimelineUs) = timelineAnchor ?: return null
            val timeline = state.timeline ?: return null
            val timelineUs = frameTimelineUs(
                presentationTimeUs, anchorPresentationUs, anchorTimelineUs, timeline,
            )
            if (!isNearPlayhead(timelineUs, state.playheadUs, timeline)) return null
            return timelineUs
        }

        /**
         * The decoded frame for [sourceUs]: the one decoded for the nearest
         * time, if that lies close enough. While scrubbing, the frames
         * decoded for where the playhead just was serve the next positions.
         */
        private fun decodedTexture(sourceUs: Long): Int? =
            nearestDecodedFrame(decoded.map { it.targetUs to it.frameUs }, sourceUs)
                ?.let { decoded[it].texture }

        /** Builds the effects again when Dart switched to others. */
        private fun syncEffects() {
            val current = state.configVersion
            if (current == version) return
            version = current
            effects.forEach { it?.release() }
            masks.forEach { pieces -> pieces.forEach { it?.release() } }
            configs = state.configs
            masks = configs.map { config -> config.shapeMasks.map { maskOf(it.shapeMask) } }
            effects = configs.map { config ->
                val effect = VideoFrameEffects.factory(config.id)?.invoke(config.params)
                if (effect == null) {
                    DivineVideoPlayerLog.warning(
                        "No frame effect is registered under ${config.id}",
                        name = "DivineVideoPlayer.Effects",
                    )
                }
                effect
            }
            val offsets = effects.filterNotNull().flatMap { it.historyOffsetsUs.toList() }
            state.historyOffsetsUs = offsets.distinct().sorted().toLongArray()
            val plan = FrameEffectsHistoryPlan.of(
                effects.map { effect -> effect?.let { it.historyOffsetsUs to it.historyScale } },
            )
            // A store already kept at a size keeps its frames: they are keyed by time.
            val kept = plan.scales.map { scale -> stores.firstOrNull { it.scale == scale } ?: Store(scale) }
            stores.filter { it !in kept }.forEach { deleteSlots(it) }
            kept.forEachIndexed { index, store -> store.maxOffsetUs = plan.maxOffsetsUs[index] }
            stores = kept
            storeOfEffect = plan.storeOfEffect
            state.historyScale = plan.largestScale
            updateStoreSizes()
            state.publishedConfigVersion = current
            state.onConfigPublished?.invoke()
        }

        /** The mask for [shapeMask], or null, with a warning, when none can draw it. */
        private fun maskOf(shapeMask: Map<String, Any?>): VideoFrameEffectMask? {
            val mask = VideoFrameEffects.maskFactory()?.invoke(shapeMask)
            if (mask == null) {
                DivineVideoPlayerLog.warning(
                    "No mask is registered for a frame effect's shape; it covers the whole frame",
                    name = "DivineVideoPlayer.Effects",
                )
            }
            return mask
        }

        private fun updateStoreSizes() {
            for (store in stores) {
                val w = maxOf(1, Math.round(width * store.scale))
                val h = maxOf(1, Math.round(height * store.scale))
                if (w != store.width || h != store.height) {
                    deleteSlots(store)
                    store.width = w
                    store.height = h
                }
            }
        }

        private fun clearHistory() {
            for (store in stores) {
                for (entry in store.entries) store.freeSlots += entry.slot
                store.entries.clear()
            }
        }

        /** When the newest frame kept at any size was shown, or null when none is kept. */
        private fun newestKeptUs(): Long? = stores.mapNotNull { it.entries.lastOrNull()?.timeUs }.maxOrNull()

        /** Swaps in the frames decoded last, each bitmap uploaded once. */
        private fun applyFill() {
            val fill = state.pendingFill.getAndSet(null) ?: return
            deleteDecoded()
            decodedClip = fill.clipIndex
            val textures = IdentityHashMap<Bitmap, Int>()
            for (frame in fill.frames) {
                val texture = textures.getOrPut(frame.bitmap) { upload(frame.bitmap) }
                decoded += Decoded(frame.targetUs, frame.frameUs, texture)
            }
            textures.keys.forEach { it.recycle() }
        }

        private fun upload(bitmap: Bitmap): Int {
            val ids = IntArray(1)
            GLES20.glGenTextures(1, ids, 0)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, ids[0])
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_LINEAR)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
            GLUtils.texImage2D(GLES20.GL_TEXTURE_2D, 0, bitmap, 0)
            return ids[0]
        }

        /** Copies the frame into a slot of [store] and drops what no later frame needs from it. */
        private fun keep(store: Store, inputTexId: Int, timeUs: Long, speed: Float) {
            val slot = store.freeSlots.removeFirstOrNull() ?: newSlot(store)
            GlUtil.focusFramebufferUsingCurrentContext(store.slotFbos[slot], store.width, store.height)
            drawCopy(inputTexId)
            val entries = store.entries
            val index = entries.indexOfFirst { it.timeUs > timeUs }.let { if (it < 0) entries.size else it }
            entries.add(index, Entry(timeUs, slot))
            val limit = timeUs - (store.maxOffsetUs * speed).toLong() + TOLERANCE_US
            val oldestNeeded = entries.indexOfLast { it.timeUs <= limit }
            repeat(maxOf(0, oldestNeeded)) { store.freeSlots += entries.removeAt(0).slot }
            while (entries.size > MAX_FRAMES) store.freeSlots += entries.removeAt(0).slot
        }

        private fun drawCopy(textureId: Int) {
            copy.use()
            copy.setSamplerTexIdUniform("uTexSampler", textureId, 0)
            val vertices = GlUtil.getNormalizedCoordinateBounds()
            copy.setBufferAttribute("aFramePosition", vertices, if (vertices.size == 8) 2 else 4)
            copy.bindAttributesAndUniforms()
            GLES20.glDrawArrays(GLES20.GL_TRIANGLE_STRIP, 0, 4)
        }

        private fun focusTemp(index: Int) {
            if (tempTextures[index] == NONE) {
                tempTextures[index] = GlUtil.createTexture(width, height, false)
                tempFbos[index] = GlUtil.createFboForTexture(tempTextures[index])
            }
            GlUtil.focusFramebufferUsingCurrentContext(tempFbos[index], width, height)
        }

        private fun newSlot(store: Store): Int {
            val texture = GlUtil.createTexture(store.width, store.height, false)
            store.slotTextures += texture
            store.slotFbos += GlUtil.createFboForTexture(texture)
            return store.slotTextures.size - 1
        }

        private fun deleteSlots(store: Store) {
            for (fbo in store.slotFbos) GlUtil.deleteFbo(fbo)
            for (texture in store.slotTextures) GlUtil.deleteTexture(texture)
            store.slotFbos.clear()
            store.slotTextures.clear()
            store.freeSlots.clear()
            store.entries.clear()
        }

        private fun deleteDecoded() {
            decoded.map { it.texture }.distinct().forEach { GlUtil.deleteTexture(it) }
            decoded.clear()
            decodedClip = FrameEffectsState.NO_CLIP
        }

        private fun deleteTextures() {
            stores.forEach { deleteSlots(it) }
            deleteDecoded()
            for (i in 0..1) {
                if (tempFbos[i] != NONE) GlUtil.deleteFbo(tempFbos[i])
                if (tempTextures[i] != NONE) GlUtil.deleteTexture(tempTextures[i])
                tempFbos[i] = NONE
                tempTextures[i] = NONE
            }
        }

        // A seek flushes the stage; the first frame after it is the one the
        // seek asked for, which [anchor] ties to the seek. The history stays
        // until then, so a flush of a paused redraw does not lose it.
        override fun flush() {
            super.flush()
            flushedGeneration = state.seek.generation
            pendingReposition = state.reposition
            timelineAnchor = null
        }

        override fun release() {
            super.release()
            try {
                effects.forEach { it?.release() }
                masks.forEach { pieces -> pieces.forEach { it?.release() } }
                deleteTextures()
                copy.delete()
            } catch (e: Exception) {
                throw VideoFrameProcessingException(e)
            }
        }

        private fun currentFramebuffer(): Int {
            val binding = IntArray(1)
            GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, binding, 0)
            return binding[0]
        }

        companion object {
            private const val NONE = -1
            private const val TOLERANCE_US = 1_000L
            private const val REDRAW_SLACK_US = 100_000L

            private const val KEEP_INTERVAL_US = 30_000L
            private const val MAX_FRAMES = 64

            private const val VERTEX_SHADER =
                "attribute vec4 aFramePosition;\n" +
                "varying vec2 vTexCoord;\n" +
                "void main() {\n" +
                "  gl_Position = aFramePosition;\n" +
                "  vTexCoord = aFramePosition.xy * 0.5 + 0.5;\n" +
                "}"

            private const val COPY_SHADER =
                "#ifdef GL_FRAGMENT_PRECISION_HIGH\n" +
                "precision highp float;\n" +
                "#else\n" +
                "precision mediump float;\n" +
                "#endif\n" +
                "uniform sampler2D uTexSampler;\n" +
                "varying vec2 vTexCoord;\n" +
                "void main() {\n" +
                "  gl_FragColor = texture2D(uTexSampler, vTexCoord);\n" +
                "}"
        }
    }
}

/** How far from the time it was decoded for a decoded frame may stand in. */
internal const val MAX_DECODED_DRIFT_US = 150_000L

/**
 * The index of the decoded frame to show for [sourceUs], from frames given
 * as `(targetUs, frameUs)`: the one decoded for the nearest target, if that
 * lies within [MAX_DECODED_DRIFT_US], and never one shown after [sourceUs].
 * While scrubbing, the frames decoded for where the playhead just was serve
 * the next positions.
 */
/**
 * Where the frame effects' earlier frames are kept: one store per size they
 * ask for, each back as far as the furthest of its effects reaches.
 *
 * Each effect gets its earlier frames at the size it asked for, as each
 * stage of pro_video_editor's export keeps its own: an effect that compares
 * the frame with an earlier one needs that frame whole, and a smaller copy
 * kept for another effect would show its lost detail as change. Separate
 * stores also keep only as far back as their own effects reach.
 */
internal class FrameEffectsHistoryPlan(
    /** The size of each store, relative to the video, from 0.05 to 1, largest first. */
    val scales: List<Float>,
    /** How far back each store reaches, in µs of playback. */
    val maxOffsetsUs: List<Long>,
    /** Per effect, the store in [scales] its earlier frames come from; null for none. */
    val storeOfEffect: List<Int?>,
) {
    /** The largest size kept, which frames decoded after a seek are decoded at; 1 when none is. */
    val largestScale: Float get() = scales.firstOrNull() ?: 1f

    companion object {
        /**
         * The plan for effects asking for these offsets at these sizes, in
         * order; null for an effect that is not there.
         */
        fun of(requests: List<Pair<LongArray, Float>?>): FrameEffectsHistoryPlan {
            val wanted = requests.map { request ->
                request?.takeIf { it.first.isNotEmpty() }?.let { (offsets, scale) ->
                    scale.coerceIn(0.05f, 1f) to offsets.max()
                }
            }
            val scales = wanted.filterNotNull().map { it.first }.distinct().sortedDescending()
            return FrameEffectsHistoryPlan(
                scales = scales,
                maxOffsetsUs = scales.map { scale ->
                    wanted.filterNotNull().filter { it.first == scale }.maxOf { it.second }
                },
                storeOfEffect = wanted.map { it?.let { (scale, _) -> scales.indexOf(scale) } },
            )
        }
    }
}

internal fun nearestDecodedFrame(frames: List<Pair<Long, Long>>, sourceUs: Long): Int? =
    frames.indices
        .filter { i ->
            val (targetUs, frameUs) = frames[i]
            abs(targetUs - sourceUs) <= MAX_DECODED_DRIFT_US && frameUs <= sourceUs + 1_000L
        }
        .minByOrNull { abs(frames[it].first - sourceUs) }

/**
 * Where a frame lies on the player's timeline: as far into the clips' media
 * past [anchorTimelineUs], where the anchoring frame lies, as the frame's
 * presentation time is past that frame's, wrapped at the end of a looping
 * [timeline].
 */
internal fun frameTimelineUs(
    presentationTimeUs: Long,
    anchorPresentationUs: Long,
    anchorTimelineUs: Long,
    timeline: FrameEffectsState.Timeline,
): Long {
    val mediaUs = timeline.mediaUsAt(anchorTimelineUs) + (presentationTimeUs - anchorPresentationUs)
    val wrappedUs = if (timeline.looping && timeline.mediaLengthUs > 0) {
        Math.floorMod(mediaUs, timeline.mediaLengthUs)
    } else {
        mediaUs
    }
    return timeline.timelineUsAt(wrappedUs)
}

/**
 * Whether [timelineUs] lies close enough to [playheadUs] for its anchor to
 * be trusted. Frames run a few frames ahead of a playhead the main thread
 * reads every 200 ms; one farther off was anchored to a move it does not
 * belong to.
 */
internal fun isNearPlayhead(timelineUs: Long, playheadUs: Long, timeline: FrameEffectsState.Timeline): Boolean {
    var distanceUs = abs(timelineUs - playheadUs)
    if (timeline.looping && timeline.lengthUs > 0) {
        distanceUs = minOf(distanceUs, timeline.lengthUs - distanceUs.coerceAtMost(timeline.lengthUs))
    }
    return distanceUs <= MAX_PLAYHEAD_DISTANCE_US
}

/** How far a frame may lie from the playhead the main thread last saw. */
internal const val MAX_PLAYHEAD_DISTANCE_US = 600_000L

/**
 * The index of the piece of [pieces] that holds at [timelineUs]: the last one
 * that starts there or before, or the first one when none does; null without
 * pieces.
 */
internal fun maskPieceAt(pieces: List<FrameEffectsState.MaskPiece>, timelineUs: Long): Int? {
    if (pieces.isEmpty()) return null
    val index = pieces.indexOfLast { it.fromUs == null || it.fromUs <= timelineUs }
    return if (index < 0) 0 else index
}

/** Per config, whether [timelineUs] lies in its window. */
internal fun effectWindowsAt(configs: List<FrameEffectsState.Config>, timelineUs: Long): BooleanArray =
    BooleanArray(configs.size) { i ->
        val config = configs[i]
        (config.startUs == null || timelineUs >= config.startUs) &&
            (config.endUs == null || timelineUs < config.endUs)
    }
