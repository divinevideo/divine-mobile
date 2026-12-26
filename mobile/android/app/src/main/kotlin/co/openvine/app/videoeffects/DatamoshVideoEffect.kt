package co.openvine.app.videoeffects

import android.opengl.GLES20
import ch.waio.pro_video_editor.effects.CustomVideoEffectFrame
import ch.waio.pro_video_editor.effects.CustomVideoEffectRenderer
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import com.divinevideo.divine_video_player.VideoFrameEffect
import kotlin.math.roundToInt

/**
 * Datamosh: the picture goes without a refresh for a few frames, and only
 * the motion carries it on, as a video does whose keyframe was cut out. So
 * what moves drags its pixels along with it, and where something moved
 * away, what was there before stays behind and smears into what comes next.
 *
 * The effect draws an earlier source frame, the reference, carried along by
 * the motion of every frame since, three steps of it: [DatamoshMotion] finds
 * how each block of the picture moved between the reference and the two
 * frames between it and now, and between those and the current frame, and
 * each pixel follows those blocks back to the reference. A block whose
 * picture changed beyond recognition, as across a cut, does not move, so the
 * old picture stays where it was. Every block moves as a whole, so the
 * picture tears along the block edges, as a broken video does.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far back the reference lies, from 3 to 12 frames, so how long the smears
 * last) and `fadeInUs`, `fadeOutUs` and `durationUs`, which mix the moshed
 * picture in from the plain one at the start of the effect's window and out
 * at its end; see [EffectFade]. The reference is drawn, so it is kept whole.
 *
 * Mirrors the Swift `DatamoshVideoEffect`.
 */
class DatamoshVideoEffect(params: Map<String, Any?>) : CustomVideoEffectRenderer(), VideoFrameEffect {

    private val fade = EffectFade.of(params)

    override val historyOffsetsUs =
        framesBackOf(ShaderVideoEffect.intensityOf(params)).map { TimeVideoEffects.frameOffsetUs(it) }.toLongArray()

    // The reference is the picture, so it is kept whole.
    override val historyScale = 1f

    private val motion = DatamoshMotion()

    private val shader = CustomVideoEffectShader(FRAGMENT_SHADER)

    override fun render(frame: CustomVideoEffectFrame) {
        draw(frame.textureId, frame.width, frame.height, frame.history.map { it?.textureId }, frame.effectTimeUs)
    }

    override fun render(
        frameTextureId: Int,
        width: Int,
        height: Int,
        history: List<Int?>,
        timeUs: Long,
        effectTimeUs: Long,
    ) {
        draw(frameTextureId, width, height, history, effectTimeUs)
    }

    // The player calls the timed render; this draws the effect as it starts.
    override fun render(frameTextureId: Int, width: Int, height: Int, history: List<Int?>) {
        draw(frameTextureId, width, height, history, 0L)
    }

    private fun draw(frameTexture: Int, width: Int, height: Int, history: List<Int?>, effectTimeUs: Long) {
        // A frame the clip has not played far enough back for yet is the
        // current one, so a clip starts out as if nothing moved.
        val earlier = IntArray(FRAMES) { history.getOrNull(it) ?: frameTexture }
        motion.estimate(frameTexture, earlier, width, height)
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        shader.setTexture("uReference", earlier[FRAMES - 1], 1)
        shader.setTexture("uMotion", motion.motionTexture, 2)
        shader.setFloats("uSize", floatArrayOf(width.toFloat(), height.toFloat()))
        shader.setFloats("uGrid", floatArrayOf(motion.across.toFloat(), motion.up.toFloat()))
        shader.setFloat("uShown", fade.at(effectTimeUs))
        shader.draw()
    }

    override fun release() {
        shader.release()
        motion.release()
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.datamosh"

        /** How many earlier frames the effect reads, the oldest the reference. */
        const val FRAMES = 3

        /**
         * How many frames back the earlier frames lie at [intensity], newest
         * first: the reference 3 to 12 frames back, and two frames a third
         * and two thirds of the way there. Mirrors the Swift
         * `DatamoshVideoEffect.framesBack`.
         */
        fun framesBackOf(intensity: Float): IntArray {
            val reference = (3 + 9 * intensity.coerceIn(0f, 1f)).roundToInt()
            return IntArray(FRAMES) { k -> ((k + 1) * reference / FRAMES.toFloat()).roundToInt() }
        }

        // `x` follows the blocks back one step at a time, from the current
        // frame to the reference; a block's vector is in cells, a quarter of
        // a block.
        private val FRAGMENT_SHADER = """
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
uniform sampler2D uFrame;
uniform sampler2D uReference;
uniform sampler2D uMotion;
uniform vec2 uSize;
uniform vec2 uGrid;
uniform float uShown;
varying vec2 vTexCoord;
""" + LensFlareSearch.PACKING + """
void main() {
  vec2 p = vTexCoord * uSize;
  vec2 cell = uSize / (4.0 * uGrid);
  vec2 x = p;
  for (int k = 0; k < 3; k++) {
    vec2 b = clamp(floor(x / (4.0 * cell)), vec2(0.0), uGrid - 1.0);
    vec4 m = texture2D(uMotion, vec2((b.x + float(k) * uGrid.x + 0.5) / (3.0 * uGrid.x), (b.y + 0.5) / uGrid.y));
    x -= (vec2(unpack16(m.rg), unpack16(m.ba)) * 64.0 - 32.0) * cell;
  }
  vec3 now = texture2D(uFrame, clamp(p, vec2(0.5), uSize - 0.5) / uSize).rgb;
  vec3 moshed = texture2D(uReference, clamp(x, vec2(0.5), uSize - 0.5) / uSize).rgb;
  gl_FragColor = vec4(mix(now, moshed, uShown), 1.0);
}
"""
    }
}

/**
 * Finds how each block of the picture moved, for [DatamoshVideoEffect], in
 * three passes before its shader runs, as the Swift `DatamoshVideoEffect`
 * does.
 *
 * The frame is split into a grid of about square blocks, [GRID] along its
 * longer side, and each block into 4 by 4 cells. The first pass stores each
 * cell's mean luma, of the current frame and the three earlier ones, one
 * frame per channel; the second the same for each block. The third finds,
 * for each block and each step back (current to first earlier frame, first
 * to second, second to third), where the block's picture came from: it
 * compares the 5 by 5 blocks around it with those up to [REACH] blocks away
 * in the older frame, then the block's 16 cells with those up to 3 cells
 * around the best place found. Each search takes the mean of its candidates,
 * weighed by how well each matches, `e^(-difference / 0.002)` and then
 * `e^(-difference / 0.001)`, so it settles on the best match and still moves
 * smoothly from one to the next. A block stays where it is when its best
 * match is not clearly better than staying, by more than an 8-bit step of
 * brightness, so a still picture does not shimmer; and when its best match
 * still differs by more than a fifth of how much its own cells differ from
 * each other, as across a cut or where it uncovers what was behind something
 * that moved, so the old picture stays there.
 *
 * All three passes keep their values in textures of 8-bit channels, the
 * vectors two channels each, which every GPU can draw into.
 */
internal class DatamoshMotion {

    private val cells = CustomVideoEffectShader(CELLS_SHADER)

    private val blocks = CustomVideoEffectShader(BLOCKS_SHADER)

    private val vectors = CustomVideoEffectShader(MOTION_SHADER)

    /** How many blocks the grid has across and up; 0 before the first estimate. */
    var across = 0
        private set

    var up = 0
        private set

    private var cellTexture = 0

    private var cellFramebuffer = 0

    private var blockTexture = 0

    private var blockFramebuffer = 0

    /**
     * Where each block's picture came from, from the last estimate: [across]
     * times 3 by [up] pixels, the vectors of the newest step first, each as x
     * and y in cells, `(v + 32) / 64` in two channels. 0 before the first
     * estimate, which creates it.
     */
    var motionTexture = 0
        private set

    private var motionFramebuffer = 0

    /** Estimates the motion between [frameTexture] and [earlier], newest first. */
    fun estimate(frameTexture: Int, earlier: IntArray, width: Int, height: Int) {
        val framebuffer = IntArray(1)
        GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, framebuffer, 0)
        val viewport = IntArray(4)
        GLES20.glGetIntegerv(GLES20.GL_VIEWPORT, viewport, 0)
        // Blending would mix the stored values with the last estimate's.
        val blend = GLES20.glIsEnabled(GLES20.GL_BLEND)
        if (blend) GLES20.glDisable(GLES20.GL_BLEND)

        val (blocksAcross, blocksUp) = gridOf(width, height)
        if (blocksAcross != across || blocksUp != up) {
            delete(cellTexture, cellFramebuffer)
            delete(blockTexture, blockFramebuffer)
            delete(motionTexture, motionFramebuffer)
            cellTexture = texture(4 * blocksAcross, 4 * blocksUp, GLES20.GL_LINEAR)
            cellFramebuffer = framebufferOf(cellTexture)
            blockTexture = texture(blocksAcross, blocksUp, GLES20.GL_NEAREST)
            blockFramebuffer = framebufferOf(blockTexture)
            motionTexture = texture(3 * blocksAcross, blocksUp, GLES20.GL_NEAREST)
            motionFramebuffer = framebufferOf(motionTexture)
            across = blocksAcross
            up = blocksUp
        }
        val size = floatArrayOf(width.toFloat(), height.toFloat())
        val grid = floatArrayOf(across.toFloat(), up.toFloat())

        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, cellFramebuffer)
        GLES20.glViewport(0, 0, 4 * across, 4 * up)
        cells.use()
        cells.setTexture("uFrame", frameTexture, 0)
        earlier.forEachIndexed { k, texture -> cells.setTexture("uEarlier$k", texture, k + 1) }
        cells.setFloats("uSize", size)
        cells.setFloats("uGrid", grid)
        cells.draw()

        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, blockFramebuffer)
        GLES20.glViewport(0, 0, across, up)
        blocks.use()
        blocks.setTexture("uCells", cellTexture, 0)
        blocks.setFloats("uGrid", grid)
        blocks.draw()

        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, motionFramebuffer)
        GLES20.glViewport(0, 0, 3 * across, up)
        vectors.use()
        vectors.setTexture("uCells", cellTexture, 0)
        vectors.setTexture("uBlocks", blockTexture, 1)
        vectors.setFloats("uGrid", grid)
        vectors.draw()

        if (blend) GLES20.glEnable(GLES20.GL_BLEND)
        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, framebuffer[0])
        GLES20.glViewport(viewport[0], viewport[1], viewport[2], viewport[3])
    }

    /** Deletes the shaders, textures and framebuffers. */
    fun release() {
        cells.release()
        blocks.release()
        vectors.release()
        delete(cellTexture, cellFramebuffer)
        delete(blockTexture, blockFramebuffer)
        delete(motionTexture, motionFramebuffer)
    }

    companion object {
        /** How many blocks the grid has along the frame's longer side. */
        const val GRID = 60

        /** How many blocks away, in each direction, the first search looks. */
        const val REACH = 6

        /**
         * How many blocks across and up a frame of [width] by [height] pixels
         * is split into: [GRID] along its longer side, and along the other
         * as many as keep the blocks about square. Mirrors the Swift
         * `DatamoshVideoEffect.grid`.
         */
        fun gridOf(width: Int, height: Int): Pair<Int, Int> {
            val longer = maxOf(width, height, 1)
            val shorter = (GRID * minOf(width, height).toDouble() / longer).roundToInt().coerceIn(1, GRID)
            return if (width >= height) GRID to shorter else shorter to GRID
        }

        /** An RGBA texture of 8-bit channels, read with [filter]. */
        private fun texture(width: Int, height: Int, filter: Int): Int {
            val ids = IntArray(1)
            GLES20.glGenTextures(1, ids, 0)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, ids[0])
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, filter)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, filter)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_S, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_WRAP_T, GLES20.GL_CLAMP_TO_EDGE)
            GLES20.glTexImage2D(
                GLES20.GL_TEXTURE_2D, 0, GLES20.GL_RGBA, width, height, 0,
                GLES20.GL_RGBA, GLES20.GL_UNSIGNED_BYTE, null,
            )
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, 0)
            return ids[0]
        }

        /** A framebuffer drawing into [texture]; it stays bound. */
        private fun framebufferOf(texture: Int): Int {
            val ids = IntArray(1)
            GLES20.glGenFramebuffers(1, ids, 0)
            GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, ids[0])
            GLES20.glFramebufferTexture2D(
                GLES20.GL_FRAMEBUFFER, GLES20.GL_COLOR_ATTACHMENT0, GLES20.GL_TEXTURE_2D, texture, 0,
            )
            return ids[0]
        }

        private fun delete(texture: Int, framebuffer: Int) {
            if (framebuffer != 0) GLES20.glDeleteFramebuffers(1, intArrayOf(framebuffer), 0)
            if (texture != 0) GLES20.glDeleteTextures(1, intArrayOf(texture), 0)
        }

        private const val HEADER = """
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
varying vec2 vTexCoord;
"""

        // One fragment per cell: the mean luma of 4 by 4 points across it,
        // each a filtered read between four pixels, so every pixel counts.
        private const val CELLS_SHADER = HEADER + """
uniform sampler2D uFrame;
uniform sampler2D uEarlier0;
uniform sampler2D uEarlier1;
uniform sampler2D uEarlier2;
uniform vec2 uSize;
uniform vec2 uGrid;

void main() {
  vec2 cells = 4.0 * uGrid;
  vec2 cell = uSize / cells;
  vec2 corner = floor(vTexCoord * cells) * cell;
  vec3 weights = vec3(0.299, 0.587, 0.114);
  vec4 sum = vec4(0.0);
  for (int b = 0; b < 4; b++) {
    for (int a = 0; a < 4; a++) {
      vec2 uv = (corner + (vec2(float(a), float(b)) + 0.5) * 0.25 * cell) / uSize;
      sum += vec4(
          dot(texture2D(uFrame, uv).rgb, weights),
          dot(texture2D(uEarlier0, uv).rgb, weights),
          dot(texture2D(uEarlier1, uv).rgb, weights),
          dot(texture2D(uEarlier2, uv).rgb, weights));
    }
  }
  gl_FragColor = sum / 16.0;
}
"""

        // One fragment per block: the mean of its 4 by 4 cells, four
        // filtered reads each between four cells.
        private const val BLOCKS_SHADER = HEADER + """
uniform sampler2D uCells;
uniform vec2 uGrid;

void main() {
  vec2 cells = 4.0 * uGrid;
  vec2 corner = floor(vTexCoord * uGrid) * 4.0;
  vec4 sum = texture2D(uCells, (corner + vec2(1.0, 1.0)) / cells);
  sum += texture2D(uCells, (corner + vec2(3.0, 1.0)) / cells);
  sum += texture2D(uCells, (corner + vec2(1.0, 3.0)) / cells);
  sum += texture2D(uCells, (corner + vec2(3.0, 3.0)) / cells);
  gl_FragColor = sum / 4.0;
}
"""

        // One fragment per block and step, `pair`: `now` and `before` pick the two
        // frames of the step from the four channels. `top` is the smallest
        // difference so far, and `sum` and `at` add up each candidate's
        // weight, and its offset times its weight, both scaled to `top` as
        // it falls. `still` is the difference if the block stayed put, and
        // `contrast` how much its own cells differ from their mean. The
        // vector is where the block's picture lies in the older frame,
        // `x - v`, in cells.
        private val MOTION_SHADER = HEADER + """
uniform sampler2D uCells;
uniform sampler2D uBlocks;
uniform vec2 uGrid;
""" + LensFlareSearch.PACKING + """
float block(vec2 b, vec4 pick) {
  return dot(texture2D(uBlocks, (b + 0.5) / uGrid), pick);
}

float cellAt(vec2 c, vec4 pick) {
  return dot(texture2D(uCells, c / (4.0 * uGrid)), pick);
}

void main() {
  float pair = floor(vTexCoord.x * 3.0);
  vec2 b = floor(vec2(vTexCoord.x * 3.0 - pair, vTexCoord.y) * uGrid);
  vec4 now = vec4(equal(vec4(pair), vec4(0.0, 1.0, 2.0, 3.0)));
  vec4 before = vec4(equal(vec4(pair + 1.0), vec4(0.0, 1.0, 2.0, 3.0)));

  float near[25];
  for (int j = 0; j < 5; j++) {
    for (int i = 0; i < 5; i++) {
      near[j * 5 + i] = block(b + vec2(float(i - 2), float(j - 2)), now);
    }
  }
  float top = 1000.0;
  float sum = 0.0;
  vec2 at = vec2(0.0);
  for (int cy = -$REACH; cy <= $REACH; cy++) {
    for (int cx = -$REACH; cx <= $REACH; cx++) {
      vec2 c = vec2(float(cx), float(cy));
      float d = 0.0;
      for (int j = 0; j < 5; j++) {
        for (int i = 0; i < 5; i++) {
          d += abs(near[j * 5 + i] - block(b + vec2(float(i - 2), float(j - 2)) - c, before));
        }
      }
      d /= 25.0;
      float next = min(top, d);
      float keep = exp((next - top) / 0.002);
      float w = exp((next - d) / 0.002);
      sum = sum * keep + w;
      at = at * keep + c * w;
      top = next;
    }
  }
  vec2 coarse = 4.0 * at / sum;

  float own[16];
  float mean = 0.0;
  for (int j = 0; j < 4; j++) {
    for (int i = 0; i < 4; i++) {
      own[j * 4 + i] = cellAt(4.0 * b + vec2(float(i), float(j)) + 0.5, now);
      mean += own[j * 4 + i] / 16.0;
    }
  }
  float contrast = 0.0;
  float still = 0.0;
  for (int j = 0; j < 4; j++) {
    for (int i = 0; i < 4; i++) {
      contrast += abs(own[j * 4 + i] - mean) / 16.0;
      still += abs(own[j * 4 + i] - cellAt(4.0 * b + vec2(float(i), float(j)) + 0.5, before)) / 16.0;
    }
  }
  top = 1000.0;
  sum = 0.0;
  at = vec2(0.0);
  for (int cy = -3; cy <= 3; cy++) {
    for (int cx = -3; cx <= 3; cx++) {
      vec2 c = coarse + vec2(float(cx), float(cy));
      float d = 0.0;
      for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
          d += abs(own[j * 4 + i] - cellAt(4.0 * b + vec2(float(i), float(j)) + 0.5 - c, before));
        }
      }
      d /= 16.0;
      float next = min(top, d);
      float keep = exp((next - top) / 0.001);
      float w = exp((next - d) / 0.001);
      sum = sum * keep + w;
      at = at * keep + c * w;
      top = next;
    }
  }
  float trust = 1.0 - smoothstep(0.2, 0.4, top / (contrast + 0.005));
  vec2 v = at / sum * trust * smoothstep(0.002, 0.006, still - top);
  vec2 stored = (clamp(v, -31.0, 31.0) + 32.0) / 64.0;
  gl_FragColor = vec4(pack16(stored.x), pack16(stored.y));
}
"""
    }
}
