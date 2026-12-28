package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectFrame
import ch.waio.pro_video_editor.effects.CustomVideoEffectRenderer
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffect
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.PI
import kotlin.math.ceil
import kotlin.math.cos
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.pow
import kotlin.math.roundToInt
import kotlin.math.sqrt

/**
 * The Time effects besides the echo trail, and the datamosh listed with the
 * glitches: each builds the picture from earlier source frames of the same
 * clip as well as the current one, so all but the time mirror, which mirrors a
 * still picture too, only show where something moves.
 * Mirrors the Swift `TimeVideoEffects`.
 *
 * The earlier frames come as [EchoVideoEffect]'s do: pro_video_editor hands
 * them to the export, and divine_video_player to the editor preview. They lie
 * whole frames back, [frameOffsetUs], so effects that ask for the same moment
 * share it, and the iOS export decodes each moment once.
 */
object TimeVideoEffects {
    /** Registers every Time effect for exports and for the editor preview. */
    fun register() {
        register(TimeSplitVideoEffect.ID) { TimeSplitVideoEffect(it) }
        register(TimeMirrorVideoEffect.ID) { TimeMirrorVideoEffect(it) }
        register(LenticularVideoEffect.ID) { LenticularVideoEffect(it) }
        register(LongExposureVideoEffect.ID) { LongExposureVideoEffect(it) }
        register(MotionOnlyVideoEffect.ID) { MotionOnlyVideoEffect(it) }
        register(StutterVideoEffect.ID) { StutterVideoEffect(it) }
        register(TimeWarpVideoEffect.ID) { TimeWarpVideoEffect(it) }
        register(CloneTrailVideoEffect.ID) { CloneTrailVideoEffect(it) }
        register(TapeRewindVideoEffect.ID) { TapeRewindVideoEffect(it) }
        register(DatamoshVideoEffect.ID) { DatamoshVideoEffect(it) }
    }

    private fun <T> register(id: String, factory: (Map<String, Any?>) -> T)
        where T : CustomVideoEffectRenderer, T : VideoFrameEffect {
        CustomVideoEffects.register(id) { params -> factory(params) }
        VideoFrameEffects.register(id) { params -> factory(params) }
    }

    /**
     * How far back the frame [frames] frames before the current one lies, at
     * the 30 fps Divine records and exports at: rounded down to the
     * microsecond, so a frame that starts a fraction of a microsecond later
     * still counts. Mirrors the Swift `TimeVideoEffects.frameOffsetUs`.
     */
    fun frameOffsetUs(frames: Int): Long = frames * 100_000L / 3

    /** How long one frame lasts at 30 fps. */
    const val FRAME_US = 1_000_000.0 / 30
}

/**
 * An effect drawn with one fragment shader over the current frame and
 * [historyOffsetsUs] earlier ones, in the export (pro_video_editor) and in
 * the editor preview (divine_video_player) alike.
 *
 * The shader gets the frame as `uFrame`, its size in pixels as `uSize` and
 * the earlier frames as `uEarlier0`, `uEarlier1`, ..., newest first. An
 * earlier frame the clip has not played far enough back for yet is the
 * current frame, so a clip starts out as if nothing moved. [setUniforms]
 * sets the rest for each frame.
 *
 * Each subclass's shader is the Swift effect's Metal kernel of the same
 * name, line for line.
 */
abstract class EarlierFramesShaderEffect(
    fragmentShader: String,
    final override val historyOffsetsUs: LongArray,
    final override val historyScale: Float,
) : CustomVideoEffectRenderer(), VideoFrameEffect {

    private val shader = CustomVideoEffectShader(fragmentShader)

    /**
     * Whether the next newer frame stands in for one the clip has not played
     * far enough back for yet, rather than the current frame: for an effect
     * that looks for movement between the earlier frames, and would find some
     * between a small copy and the sharp current frame.
     */
    protected open val repeatsNewer: Boolean = false

    /**
     * Sets the shader's uniforms beyond the textures and `uSize`, for a
     * frame [effectTimeUs] after the effect started.
     */
    protected abstract fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long)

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
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        boundHistory(history, historyOffsetsUs.size, frameTexture, repeatsNewer).forEachIndexed { k, texture ->
            shader.setTexture("uEarlier$k", texture, k + 1)
        }
        shader.setFloats("uSize", floatArrayOf(width.toFloat(), height.toFloat()))
        setUniforms(shader, effectTimeUs)
        shader.draw()
    }

    override fun release() {
        shader.release()
    }

    companion object {
        /**
         * The textures to bind for [count] earlier frames, newest first: a
         * sampler must be bound even when the clip has not played that far
         * yet, so the [current] frame stands in for a missing one in
         * [history], or with [repeatsNewer] the next newer one there is.
         */
        fun boundHistory(history: List<Int?>, count: Int, current: Int, repeatsNewer: Boolean): List<Int> {
            var standIn = current
            return List(count) { k ->
                (history.getOrNull(k) ?: standIn).also { if (repeatsNewer) standIn = it }
            }
        }

        /**
         * [ShaderVideoEffect.PRELUDE] and a sampler per earlier frame,
         * `uEarlier0` the newest.
         */
        fun prelude(earlier: Int): String = buildString {
            append(ShaderVideoEffect.PRELUDE)
            for (k in 0 until earlier) append("uniform sampler2D uEarlier$k;\n")
        }
    }
}

/**
 * Time split: red shows the current frame, green the frame 100 ms earlier
 * and blue the one 200 ms earlier, or as many times that as the delay set, so
 * still parts keep their colours and moving parts get rainbow ghosts.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far the colours split, from the plain picture to the full split), `delay`
 * (0.34–3: how far back green and blue lag, as a share of the default; see
 * [framesOf]) and, for an effect on the beat, `beatsUs`: the beats, in
 * microseconds after the effect's start. On the beat the colours only split on each hit and come
 * back together over half a second, as the zoom blur's streaks fade; see
 * [BlurHits]. `fadeInUs`, `fadeOutUs` and `durationUs` split the colours
 * from none at the start of the effect's window and bring them back together
 * at its end; see [EffectFade].
 *
 * The earlier frames are kept whole: green and blue carry every still part of
 * the picture too, and a smaller copy would blur them.
 */
class TimeSplitVideoEffect(params: Map<String, Any?>) :
    EarlierFramesShaderEffect(
        FRAGMENT_SHADER,
        framesOf(params).let { (green, blue) ->
            longArrayOf(TimeVideoEffects.frameOffsetUs(green), TimeVideoEffects.frameOffsetUs(blue))
        },
        historyScale = 1f,
    ) {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val beatsUs = BlurHits.beatsOf(params)

    private val fade = EffectFade.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat(
            "uStrength",
            BlurHits.strength(intensity, beatsUs, effectTimeUs) * fade.at(effectTimeUs),
        )
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.timeSplit"

        /**
         * How many frames back green and blue lag: three and six times the
         * `delay` in [params], at least one and one more. Mirrors the Swift
         * `TimeSplitVideoEffect.frames`.
         */
        fun framesOf(params: Map<String, Any?>): Pair<Int, Int> {
            val delay = ShaderVideoEffect.numberOf(params, "delay", 1f, 0.34f, 3f)
            val green = maxOf(1, (3 * delay).roundToInt())
            return green to maxOf(green + 1, (6 * delay).roundToInt())
        }

        private val FRAGMENT_SHADER = EarlierFramesShaderEffect.prelude(2) + """
uniform float uStrength;

void main() {
  vec3 now = tap(vTexCoord * uSize);
  vec3 split = vec3(
      now.r, texture2D(uEarlier0, vTexCoord).g, texture2D(uEarlier1, vTexCoord).b);
  gl_FragColor = vec4(mix(now, split, uStrength), 1.0);
}
"""
    }
}

/**
 * Time mirror: the right half of the picture is the left half mirrored, as it
 * was a moment ago, so whoever moves on the left does it again on the right a
 * little later.
 *
 * The two halves meet in the middle. A still part looks the same in every
 * frame, so there it is a plain mirror.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the mirrored half shows over the picture's own) and `delay` (0.34–3: how far
 * back it lags, as a share of the default 0.4 seconds; see [framesOf]).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade it in and out; see
 * [EffectFade]. The earlier frame is kept whole, as half the picture is drawn
 * from it, up to a lag of [WHOLE_FRAMES]; see [historyScaleOf].
 */
class TimeMirrorVideoEffect(params: Map<String, Any?>) :
    EarlierFramesShaderEffect(
        FRAGMENT_SHADER,
        longArrayOf(TimeVideoEffects.frameOffsetUs(framesOf(params))),
        historyScale = historyScaleOf(framesOf(params)),
    ) {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val fade = EffectFade.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uStrength", intensity * fade.at(effectTimeUs))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.timeMirror"

        /**
         * How many frames back the mirrored half lags: twelve times the
         * `delay` in [params]. Mirrors the Swift `TimeMirrorVideoEffect.frames`.
         */
        fun framesOf(params: Map<String, Any?>): Int =
            (12 * ShaderVideoEffect.numberOf(params, "delay", 1f, 0.34f, 3f)).roundToInt()

        /** The most frames back the mirrored half lags at full size: 0.6 s. */
        private const val WHOLE_FRAMES = 18

        /**
         * The size the earlier frames are kept at for a lag of [frames]. The
         * preview keeps every frame in between, so past [WHOLE_FRAMES], as far
         * back as the time split reaches, they shrink to take no more memory.
         * Mirrors the Swift `TimeMirrorVideoEffect.scale`.
         */
        fun historyScaleOf(frames: Int): Float =
            if (frames <= WHOLE_FRAMES) 1f else sqrt(WHOLE_FRAMES.toFloat() / frames)

        private val FRAGMENT_SHADER = EarlierFramesShaderEffect.prelude(1) + """
uniform float uStrength;

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 now = tap(p);
  vec3 late = texture2D(uEarlier0, vec2(1.0 - vTexCoord.x, vTexCoord.y)).rgb;
  float right = clamp(p.x - 0.5 * uSize.x + 0.5, 0.0, 1.0);
  gl_FragColor = vec4(mix(now, late, right * uStrength), 1.0);
}
"""
    }
}

/**
 * Lenticular: the picture as a ribbed postcard that tilts to and fro and shows
 * one of two pictures, the current one and the one from a moment ago, so
 * whoever moves jumps between the two.
 *
 * Under every rib a little of both pictures shows, whichever the tilt turns
 * towards the eye, so the change sweeps across the card. The ribs magnify,
 * their valleys are dark and light runs over them with the tilt.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * strongly the ribs show), `delay` (0.34–3: how far back the second picture
 * lies, as a share of the default 0.4 seconds; see
 * [TimeMirrorVideoEffect.framesOf]), `size` (0.5–2: how wide the ribs are, as a
 * share of the default), `speed` (0–3: how fast the card tilts, as a share of
 * the default; 0 holds it halfway) and `durationUs`, which a whole number of
 * tilts is fitted into; see [LenticularTilt]. `fadeInUs` and `fadeOutUs` fade
 * it in and out; see [EffectFade].
 */
class LenticularVideoEffect(params: Map<String, Any?>) :
    EarlierFramesShaderEffect(
        FRAGMENT_SHADER,
        longArrayOf(TimeVideoEffects.frameOffsetUs(TimeMirrorVideoEffect.framesOf(params))),
        historyScale = TimeMirrorVideoEffect.historyScaleOf(TimeMirrorVideoEffect.framesOf(params)),
    ) {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val fade = EffectFade.of(params)

    private val scale = ShaderVideoEffect.numberOf(params, "size", 1f, 0.5f, 2f)

    private val tilt = LenticularTilt(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uStrength", intensity * fade.at(effectTimeUs))
        shader.setFloat("uTilt", tilt.at(effectTimeUs))
        shader.setFloat("uScale", scale)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.lenticular"

        private val FRAGMENT_SHADER = EarlierFramesShaderEffect.prelude(1) + """
uniform float uStrength;
uniform float uTilt;
uniform float uScale;

vec3 earlier(vec2 q) {
  return texture2D(uEarlier0, q / uSize).rgb;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float k = min(2.0 * uStrength, 1.0);
  float pitch = 0.021 * s * uScale;
  float rib = floor(p.x / pitch);
  float lens = p.x / pitch - rib - 0.5;
  float across = p.x / uSize.x - 0.5;
  // Which of the two pictures the ribs show here: the current one below 0,
  // the earlier one above.
  float seen = 1.5 * uTilt + 0.9 * across + 0.42 * lens;
  float turned = smoothstep(-0.14, 0.14, seen);
  // Every rib magnifies the strip under it, and the two pictures lie at
  // different depths, so they slide against each other as the card tilts.
  vec2 q = vec2((rib + 0.5 + lens * (1.0 - 0.55 * k)) * pitch, p.y);
  vec2 slide = vec2(0.012 * s * k * uTilt, 0.0);
  vec3 now = tap(q + slide);
  vec3 late = earlier(q - slide);
  vec3 color = mix(now, late, turned * k);
  float valley = 4.0 * lens * lens;
  color *= 1.0 - 0.3 * uStrength * valley * valley;
  float gleam = lens - 0.3 * uTilt;
  float band = across - 0.55 * uTilt;
  float sheen = exp(-70.0 * gleam * gleam) * (0.35 + 0.65 * exp(-14.0 * band * band));
  vec3 tint = 0.5 + 0.5 * cos(6.2831853 * (1.6 * across - 0.8 * uTilt + vec3(0.0, 0.33, 0.67)));
  float edge = 4.0 * turned * (1.0 - turned);
  color += (1.0 - clamp(color, 0.0, 1.0)) * uStrength * (0.3 * sheen + 0.22 * edge * tint);
  gl_FragColor = vec4(color, 1.0);
}
"""
    }
}

/**
 * How far the lenticular card is tilted: to and fro once every 2.4 seconds at
 * the default `speed`, and always a whole number of times over the effect's
 * window, at least once, so a card over the whole video ends where it began and
 * loops without a jump.
 */
class LenticularTilt(params: Map<String, Any?>) {

    private val speed = ShaderVideoEffect.numberOf(params, "speed", 1f, 0f, 3f).toDouble()

    private val windowUs: Double =
        (params[EffectFade.DURATION_PARAM] as? Number)?.toDouble()
            ?.takeIf { it.isFinite() && it > 0 }
            ?: NATURAL_WINDOW_US

    /**
     * The card's tilt [effectTimeUs] after its window started: from -1, where
     * it shows the current picture, to 1, where it shows the earlier one.
     */
    fun at(effectTimeUs: Long): Float {
        if (speed == 0.0) return 0f
        val rounds = max(1.0, floor(windowUs * speed / PERIOD_US + 0.5))
        return (-cos(2 * PI * rounds * effectTimeUs / windowUs)).toFloat()
    }

    companion object {
        /** How long one tilt to and fro takes at the default speed. */
        const val PERIOD_US = 2_400_000.0

        /** The window the tilts spread over when its length is unknown. */
        const val NATURAL_WINDOW_US = 4_800_000.0
    }
}

/**
 * Long exposure: bright parts leave trails, so a torch or a sparkler can
 * paint light in a dark room.
 *
 * Each pixel takes the brightest of itself and of up to six earlier frames,
 * two frames apart, each counted only as far as it is bright and fading the
 * further back it lies. A still part looks the same in every frame and stays
 * as it is.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1:
 * longer trails, fading slower, and of less bright parts), `length` (0.5–3:
 * how far apart the earlier frames lie, as a share of the default two frames,
 * so how far back the trails reach) and `sensitivity` (0–1: how bright a part
 * must be to leave a trail; 0.5 by default, higher leaves trails sooner). The
 * trails are soft anyway, so the earlier frames are kept at half size.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the trails in from none at the
 * start of the effect's window and out at its end, as many as ever; see
 * [EffectFade].
 */
class LongExposureVideoEffect private constructor(
    private val intensity: Float,
    copies: Int,
    length: Float,
    private val sensitivity: Float,
    private val fade: EffectFade,
) :
    EarlierFramesShaderEffect(
        fragmentShader(copies),
        LongArray(copies) { TimeVideoEffects.frameOffsetUs(framesBack(it, length)) },
        historyScale = 0.5f,
    ) {

    constructor(params: Map<String, Any?>) : this(
        ShaderVideoEffect.intensityOf(params),
        copiesOf(ShaderVideoEffect.intensityOf(params)),
        ShaderVideoEffect.numberOf(params, "length", 1f, 0.5f, 3f),
        ShaderVideoEffect.numberOf(params, "sensitivity", 0.5f, 0f, 1f),
        EffectFade.of(params),
    )

    /** How much of each earlier frame counts, newest first. */
    private val weights = FloatArray(copies) { k -> (0.7f + 0.25f * intensity).pow(k + 1) }

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        // A part starts to count from this brightness, fully 0.25 above it.
        shader.setFloat("uThreshold", 0.7f - 0.25f * intensity - 0.4f * (sensitivity - 0.5f))
        val shown = fade.at(effectTimeUs)
        weights.forEachIndexed { k, weight -> shader.setFloat("uWeight$k", weight * shown) }
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.longExposure"

        /** How many earlier frames an effect at [intensity] reads: 2 to 6. */
        fun copiesOf(intensity: Float): Int = (2 + 4 * intensity).roundToInt().coerceIn(2, 6)

        /**
         * How many frames back earlier frame [k] lies, newest first: two
         * frames apart, times [length], and at least one further back than
         * the one before.
         */
        fun framesBack(k: Int, length: Float): Int =
            maxOf(k + 1, (2 * (k + 1) * length).roundToInt())

        private fun fragmentShader(copies: Int): String = buildString {
            append(EarlierFramesShaderEffect.prelude(copies))
            for (k in 0 until copies) append("uniform float uWeight$k;\n")
            append("uniform float uThreshold;\n")
            append("\n")
            append("vec3 trail(vec3 c, float weight) {\n")
            append("  float bright = smoothstep(uThreshold, uThreshold + 0.25, dot(c, vec3(0.299, 0.587, 0.114)));\n")
            append("  return c * (bright * weight);\n")
            append("}\n")
            append("\n")
            append("void main() {\n")
            append("  vec3 color = tap(vTexCoord * uSize);\n")
            for (k in 0 until copies) {
                append("  color = max(color, trail(texture2D(uEarlier$k, vTexCoord).rgb, uWeight$k));\n")
            }
            append("  gl_FragColor = vec4(color, 1.0);\n")
            append("}\n")
        }
    }
}

/**
 * Motion only: still parts go dark and moving parts glow, from the
 * difference to the frame before. Where a part moves, its edges differ the
 * most, so they light up as outlines.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * dark the still parts go, down to black, and how much the moving parts glow)
 * and `sensitivity` (0–1: how small a change counts as movement; 0.5 by
 * default, higher counts smaller ones). The frame before is kept whole, so
 * fine still detail does not count as movement. `fadeInUs`, `fadeOutUs` and
 * `durationUs` darken and light the picture from not at all at the start of
 * the effect's window and back at its end; see [EffectFade].
 */
class MotionOnlyVideoEffect(params: Map<String, Any?>) :
    EarlierFramesShaderEffect(
        FRAGMENT_SHADER,
        longArrayOf(TimeVideoEffects.frameOffsetUs(1)),
        historyScale = 1f,
    ) {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val spread = spreadOf(ShaderVideoEffect.numberOf(params, "sensitivity", 0.5f, 0f, 1f))

    private val fade = EffectFade.of(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uSpread", spread)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.motionOnly"

        /**
         * How far the change that counts as movement is scaled at
         * [sensitivity]: 1 at the default 0.5, smaller as it rises.
         */
        fun spreadOf(sensitivity: Float): Float = maxOf(0.2f, 2f - 2f * sensitivity)

        // A difference below 0.05 is the sensor's noise, not movement.
        private val FRAGMENT_SHADER = EarlierFramesShaderEffect.prelude(1) + """
uniform float uIntensity;
uniform float uSpread;

void main() {
  vec3 now = tap(vTexCoord * uSize);
  vec3 before = texture2D(uEarlier0, vTexCoord).rgb;
  float moved = smoothstep(0.05 * uSpread, 0.15 * uSpread, length(now - before));
  vec3 glow = min(now * (1.0 + 0.5 * uIntensity) + 0.1 * uIntensity, vec3(1.0));
  gl_FragColor = vec4(mix(now * (1.0 - uIntensity), glow, moved), 1.0);
}
"""
    }
}

/**
 * Stutter: the picture holds frames, so it plays at 6 to 12 frames a second
 * instead of the clip's 30.
 *
 * Each held frame is the first of its hold, at most four frames back, so the
 * effect draws one of the earlier frames whole; see [StutterHolds]. A frame
 * the clip has not played far enough back for yet is drawn as it is.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: from
 * 12 frames a second down to 6) and, for an effect on the beat, `beatsUs`:
 * the beats, in microseconds after the effect's start. On the beat it only
 * stutters for half a second after each beat, its holds starting on the beat.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the held frames in over the
 * playing picture at the start of the effect's window and out at its end,
 * holding at the same pace all the while; see [EffectFade].
 */
class StutterVideoEffect(params: Map<String, Any?>) : CustomVideoEffectRenderer(), VideoFrameEffect {

    private val intensity = ShaderVideoEffect.intensityOf(params)

    private val beatsUs = BlurHits.beatsOf(params)

    private val fade = EffectFade.of(params)

    override val historyOffsetsUs = LongArray(StutterHolds.MAX_BACK) { TimeVideoEffects.frameOffsetUs(it + 1) }

    // The held frame is the picture, so it is kept whole.
    override val historyScale = 1f

    private val shader = CustomVideoEffectShader(FRAGMENT_SHADER)

    override fun render(frame: CustomVideoEffectFrame) {
        draw(frame.textureId, frame.history.map { it?.textureId }, frame.effectTimeUs)
    }

    override fun render(
        frameTextureId: Int,
        width: Int,
        height: Int,
        history: List<Int?>,
        timeUs: Long,
        effectTimeUs: Long,
    ) {
        draw(frameTextureId, history, effectTimeUs)
    }

    override fun render(frameTextureId: Int, width: Int, height: Int, history: List<Int?>) {
        draw(frameTextureId, history, 0L)
    }

    private fun draw(frameTexture: Int, history: List<Int?>, effectTimeUs: Long) {
        val back = StutterHolds.framesBack(intensity, beatsUs, effectTimeUs)
        val held = if (back == 0) frameTexture else history.getOrNull(back - 1) ?: frameTexture
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        shader.setTexture("uHeld", held, 1)
        shader.setFloat("uHold", fade.at(effectTimeUs))
        shader.draw()
    }

    override fun release() {
        shader.release()
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.stutter"

        // `uHold` is how much of the held frame shows over the current one;
        // in full, the held frame is drawn as it is.
        private const val FRAGMENT_SHADER = """
precision mediump float;
uniform sampler2D uFrame;
uniform sampler2D uHeld;
uniform float uHold;
varying vec2 vTexCoord;

void main() {
  vec3 held = texture2D(uHeld, vTexCoord).rgb;
  if (uHold < 1.0) {
    held = mix(texture2D(uFrame, vTexCoord).rgb, held, uHold);
  }
  gl_FragColor = vec4(held, 1.0);
}
"""
    }
}

/**
 * Which earlier frame the stutter shows at a moment. Mirrors the Swift
 * `StutterHolds`.
 *
 * The picture holds a frame for a period of `1 / (12 - 6 × intensity)`
 * seconds, from the start of the effect's window or, on the beat, from each
 * beat for [BlurHits.HIT_US]. Within a hold it shows the hold's first frame,
 * as many frames back as have gone by since, rounded down with a millisecond
 * to spare.
 */
object StutterHolds {
    /** The furthest back a hold reaches: at 6 frames a second, five frames are held. */
    const val MAX_BACK = 4

    /**
     * How many frames back the frame shown [effectTimeUs] after the effect
     * started lies: 0 for the current frame, up to [MAX_BACK].
     */
    fun framesBack(intensity: Float, beatsUs: LongArray?, effectTimeUs: Long): Int {
        val sinceUs = if (beatsUs == null) {
            effectTimeUs
        } else {
            val last = beatsUs.lastOrNull { it <= effectTimeUs } ?: return 0
            (effectTimeUs - last).takeIf { it < BlurHits.HIT_US } ?: return 0
        }
        val periodUs = 1_000_000.0 / (12.0 - 6.0 * intensity)
        // Frame times are rounded down to the microsecond, so a frame can
        // start a hair before the hold it opens.
        val since = sinceUs + 1_000.0
        val intoHoldUs = since - floor(since / periodUs) * periodUs
        return floor(intoHoldUs / TimeVideoEffects.FRAME_US).toInt().coerceIn(0, MAX_BACK)
    }
}

/**
 * Time warp: each band of the picture comes from a different moment, the
 * top from now and each band below it from two frames further back, or the
 * same from whichever edge the user picks, so moving people bend and
 * stretch, as in a slit-scan photograph.
 *
 * Neighbouring bands blend over the middle 30% of the way from one band's
 * middle to the next, so a moving edge steps rather than tears. Up to seven
 * earlier frames are read, as many as the intensity reaches down to; with the
 * current frame they take the eight texture units OpenGL ES 2.0 guarantees.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * back the far edge of the picture reaches, up to 7 bands of two frames each,
 * 467 ms) and `direction` (which way across the picture leads further back: 0
 * down, 1 up, 2 right, 3 left; see [axisOf]). The earlier frames are kept at
 * half size, which keeps seven of them, and the frames between them the preview
 * keeps, to a quarter of the memory. `fadeInUs`, `fadeOutUs` and `durationUs`
 * let the far edge reach back from now to its full depth at the start of the
 * effect's window and return at its end, from the same earlier frames; see
 * [EffectFade].
 */
class TimeWarpVideoEffect private constructor(
    private val depth: Float,
    copies: Int,
    private val axis: FloatArray,
    private val fade: EffectFade,
) :
    EarlierFramesShaderEffect(
        fragmentShader(copies),
        LongArray(copies) { TimeVideoEffects.frameOffsetUs(2 * (it + 1)) },
        historyScale = 0.5f,
    ) {

    constructor(params: Map<String, Any?>) : this(
        depthOf(ShaderVideoEffect.intensityOf(params)),
        copiesOf(ShaderVideoEffect.intensityOf(params)),
        axisOf((params["direction"] as? Number)?.toInt() ?: 0),
        EffectFade.of(params),
    )

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uDepth", depth * fade.at(effectTimeUs))
        shader.setFloats("uAxis", axis)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.timeWarp"

        private const val MAX_BANDS_BACK = 7

        /** How many bands back the bottom of the picture lies at [intensity]. */
        fun depthOf(intensity: Float): Float = MAX_BANDS_BACK * intensity

        /** How many earlier frames an effect at [intensity] reads: 1 to 7. */
        fun copiesOf(intensity: Float): Int = ceil(depthOf(intensity)).toInt().coerceIn(1, MAX_BANDS_BACK)

        /**
         * How far a point lies towards the past edge, from 0 at the present
         * edge to 1, as `dot(uv, axis.xy) + axis.z` for a point uv in shares
         * of the frame with y up: for [direction] 0 the top is now and the
         * bottom furthest back, 1 the other way round, 2 the left now and the
         * right furthest back, 3 the other way round.
         */
        fun axisOf(direction: Int): FloatArray = when (direction) {
            1 -> floatArrayOf(0f, 1f, 0f)
            2 -> floatArrayOf(1f, 0f, 0f)
            3 -> floatArrayOf(-1f, 0f, 1f)
            else -> floatArrayOf(0f, -1f, 1f)
        }

        private fun fragmentShader(copies: Int): String = buildString {
            append(EarlierFramesShaderEffect.prelude(copies))
            append("uniform float uDepth;\n")
            append("uniform vec3 uAxis;\n")
            append("\n")
            append("// How much of band k a pixel t bands down shows: all of it near the band's\n")
            append("// middle, none from a whole band away, and in between the weights of two\n")
            append("// neighbouring bands add up to 1.\n")
            append("float band(float t, float k) {\n")
            append("  return 1.0 - smoothstep(0.35, 0.65, abs(t - k));\n")
            append("}\n")
            append("\n")
            append("void main() {\n")
            append("  float t = (dot(vTexCoord, uAxis.xy) + uAxis.z) * uDepth;\n")
            append("  vec3 color = tap(vTexCoord * uSize) * band(t, 0.0);\n")
            for (k in 0 until copies) {
                append("  color += texture2D(uEarlier$k, vTexCoord).rgb * band(t, ${k + 1}.0);\n")
            }
            append("  gl_FragColor = vec4(color, 1.0);\n")
            append("}\n")
        }
    }
}

/**
 * Clone trail: solid copies of the moving parts follow them at fixed
 * intervals, so a person walking leaves a row of clones behind.
 *
 * Each copy is an earlier frame, drawn only where it stands out from the
 * background: the median of the current frame and every earlier one, which a
 * passing subject covers in fewer than half of them. The newer copies cover
 * the older ones, and whatever stands out in the current frame covers them
 * all, so the subject stays in front of its clones. The copies follow the
 * subject rather than standing where it was: a renderer only gets frames a
 * fixed time back, and a frozen copy would need one more for every frame it
 * stands.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: from
 * two copies up to six; see [copiesOf]), `spacing` (0.4–1.8: how far apart in
 * time the copies lie, as a share of the default five frames; see
 * [intervalOf]) and `sensitivity` (0–1: how small a difference from the
 * background counts as a moving part; 0.5 by default, higher counts smaller
 * ones). The copies are kept at half size, as the echo's are. Six of them at
 * most nine frames apart reach 54 frames back, within what the preview keeps
 * at any clip speed (see [TapeRewindSweep.stepOf]); the
 * current frame is softened as much before it is compared with them, so its
 * fine detail does not count as movement. `fadeInUs`, `fadeOutUs` and
 * `durationUs` fade the copies in at the start of the effect's window and out
 * at its end; see [EffectFade].
 */
class CloneTrailVideoEffect private constructor(
    copies: Int,
    interval: Int,
    sensitivity: Float,
    private val fade: EffectFade,
) :
    EarlierFramesShaderEffect(
        fragmentShader(copies),
        LongArray(copies) { TimeVideoEffects.frameOffsetUs((it + 1) * interval) },
        historyScale = 0.5f,
    ) {

    constructor(params: Map<String, Any?>) : this(
        copiesOf(ShaderVideoEffect.intensityOf(params)),
        intervalOf(ShaderVideoEffect.numberOf(params, "spacing", 1f, 0.4f, 1.8f)),
        ShaderVideoEffect.numberOf(params, "sensitivity", 0.5f, 0f, 1f),
        EffectFade.of(params),
    )

    private val spread = MotionOnlyVideoEffect.spreadOf(sensitivity)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setFloat("uLow", 0.08f * spread)
        shader.setFloat("uHigh", 0.2f * spread)
        shader.setFloat("uShown", fade.at(effectTimeUs))
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.cloneTrail"

        /** How many copies an effect at [intensity] draws: 2 to 6. */
        fun copiesOf(intensity: Float): Int = (2 + 4 * intensity).roundToInt().coerceIn(2, 6)

        /**
         * How many frames apart the copies lie at [spacing]: five frames
         * times it, 2 to 9. Mirrors the Swift `CloneTrailVideoEffect.interval`.
         */
        fun intervalOf(spacing: Float): Int = (5 * spacing).roundToInt().coerceIn(2, 9)

        // Each pass of the network puts the largest of the rest last, so
        // after all of them `m0` to `m$last` run from darkest to brightest,
        // each channel on its own.
        private fun fragmentShader(copies: Int): String = buildString {
            val samples = copies + 1
            append(EarlierFramesShaderEffect.prelude(copies))
            append("uniform float uLow;\n")
            append("uniform float uHigh;\n")
            append("uniform float uShown;\n")
            append("\n")
            append("// The frame as soft as the half-size earlier frames: the four taps between\n")
            append("// its pixels weigh its 3x3 neighbourhood.\n")
            append("vec3 soft(vec2 p) {\n")
            append("  return 0.25 * (tap(p + vec2(-0.5, -0.5)) + tap(p + vec2(0.5, -0.5))\n")
            append("      + tap(p + vec2(-0.5, 0.5)) + tap(p + vec2(0.5, 0.5)));\n")
            append("}\n")
            append("\n")
            append("void order(inout vec3 a, inout vec3 b) {\n")
            append("  vec3 low = min(a, b);\n")
            append("  b = max(a, b);\n")
            append("  a = low;\n")
            append("}\n")
            append("\n")
            append("// How far c stands out from the background, 0 to 1.\n")
            append("float stands(vec3 c, vec3 background) {\n")
            append("  return smoothstep(uLow, uHigh, length(c - background));\n")
            append("}\n")
            append("\n")
            append("void main() {\n")
            append("  vec2 p = vTexCoord * uSize;\n")
            append("  vec3 now = tap(p);\n")
            append("  vec3 s = soft(p);\n")
            for (k in 0 until copies) append("  vec3 c$k = texture2D(uEarlier$k, vTexCoord).rgb;\n")
            append("  vec3 m0 = s;\n")
            for (k in 0 until copies) append("  vec3 m${k + 1} = c$k;\n")
            for (pass in 0 until samples - 1) {
                for (j in 0 until samples - 1 - pass) append("  order(m$j, m${j + 1});\n")
            }
            append("  vec3 background = ${medianOf(samples)};\n")
            append("  vec3 color = now;\n")
            for (k in copies - 1 downTo 0) append("  color = mix(color, c$k, stands(c$k, background));\n")
            append("  color = mix(color, now, stands(s, background));\n")
            append("  gl_FragColor = vec4(mix(now, color, uShown), 1.0);\n")
            append("}\n")
        }

        /** The median of `m0` to `m${samples - 1}`, sorted. */
        private fun medianOf(samples: Int): String {
            val middle = samples / 2
            return if (samples % 2 == 1) "m$middle" else "0.5 * (m${middle - 1} + m$middle)"
        }
    }
}

/**
 * Tape rewind: the picture runs backwards fast, with the tracking lines and
 * the wobble of a tape searched backwards, in sweeps of
 * [TapeRewindSweep.SWEEP_FRAMES] frames, each from just before the current
 * frame back as far as the effect reaches.
 *
 * Each sweep reads [TapeRewindSweep.EARLIER_FRAMES] earlier frames in turn,
 * each for two frames, each [TapeRewindSweep.stepOf] frames further back than
 * the one before; see [TapeRewindSweep]. An earlier frame lies a fixed time
 * behind the current one, so on the second frame of each pair the picture
 * steps one frame forward before it jumps further back, the jitter of a tape
 * searched backwards. A renderer only gets frames a fixed time back, and a
 * rewind that never turned back would need one more for every frame it runs,
 * so the sweep starts over from the present instead, with the tracking bands
 * tearing wider over the jump. An earlier frame the clip has not played far
 * enough back for yet is the current frame.
 *
 * The picture wobbles sideways, two tracking bands roll down it, tearing and
 * snowing, and the bottom lines flicker as a tape head switching does; its
 * colours smear sideways, wash out and lose their deepest blacks. The noise
 * changes with every frame, the bands and the wobble with the time since the
 * effect started, so the preview and the export look the same. Only the
 * tearing widens over the jump: the bands darken and snow at their usual
 * width, so the jump back never dims the picture.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how fast
 * it rewinds, from 1.5 to 3 times as fast as the video plays, so how far
 * back a sweep reaches, 35 to 56 frames). The earlier frames are kept at a
 * quarter of their size, as soft as a tape's picture.
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade the rewinding picture in over
 * the playing one at the start of the effect's window and out at its end; see
 * [EffectFade].
 */
class TapeRewindVideoEffect(params: Map<String, Any?>) : CustomVideoEffectRenderer(), VideoFrameEffect {

    private val fade = EffectFade.of(params)

    private val step = TapeRewindSweep.stepOf(ShaderVideoEffect.intensityOf(params))

    override val historyOffsetsUs = LongArray(TapeRewindSweep.EARLIER_FRAMES) { TimeVideoEffects.frameOffsetUs((it + 1) * step) }

    // A tape's picture is soft anyway.
    override val historyScale = 0.25f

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
        val frame = TapeRewindSweep.frameOf(effectTimeUs)
        val shown = TapeRewindSweep.shownOf(frame)
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        shader.setTexture("uTape", history.getOrNull(shown - 1) ?: frameTexture, 1)
        shader.setFloats("uSize", floatArrayOf(width.toFloat(), height.toFloat()))
        shader.setFloat("uShown", fade.at(effectTimeUs))
        shader.setFloat("uTime", effectTimeUs.coerceAtLeast(0L) / 1_000_000f)
        shader.setFloat("uNoise", (frame % TapeRewindSweep.NOISE_PATTERNS).toFloat())
        shader.setFloat("uBurst", TapeRewindSweep.burstOf(frame))
        shader.draw()
    }

    override fun release() {
        shader.release()
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.tapeRewind"

        // `tracking` is how much of a band covers the row, widened as a sweep
        // starts over, and `steady` how much of the band at its usual width
        // does; `head` is how close the row lies to the bottom. A band tears
        // the row sideways by its own `jitter`, and only at its usual width
        // darkens it and snows on it, so the burst moves no brightness.
        private val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform sampler2D uTape;
uniform float uShown;
uniform float uTime;
uniform float uNoise;
uniform float uBurst;

float hash(vec2 q) {
  vec3 r = fract(vec3(q.xyx) * 0.1031);
  r += dot(r, r.yzx + 3.33);
  return fract((r.x + r.y) * r.z);
}

vec3 tape(vec2 q) {
  return texture2D(uTape, clamp(q, vec2(0.5), uSize - 0.5) / uSize).rgb;
}

// How much of a tracking band centred at the height c, reaching h above and
// below it, covers the height v, both shares of the frame from its bottom; a
// band that leaves the bottom comes in again at the top.
float band(float v, float c, float h) {
  return 1.0 - smoothstep(0.3 * h, h, abs(fract(v - c + 0.5) - 0.5));
}

void main() {
  vec2 p = vTexCoord * uSize;
  float v = p.y / uSize.y;
  float row = floor(v * 240.0);
  float h = 0.03 + 0.2 * uBurst;
  float tracking = max(band(v, 0.3 - 0.45 * uTime, h), band(v, 0.8 - 0.7 * uTime, 0.6 * h));
  float steady = max(band(v, 0.3 - 0.45 * uTime, 0.03), band(v, 0.8 - 0.7 * uTime, 0.018));
  float head = 1.0 - smoothstep(0.0, 0.05, v);
  float jitter = hash(vec2(row, uNoise)) - 0.5;
  float wobble = 0.004 * sin(6.2831853 * (3.0 * v + 1.3 * uTime))
      + 0.002 * sin(6.2831853 * (11.0 * v - 2.9 * uTime));
  float shift = wobble + 0.003 * jitter + tracking * (0.02 + 0.06 * jitter)
      + head * (0.02 + 0.04 * jitter);
  float x = p.x + shift * uSize.x;
  float smear = 0.0025 * uSize.x;
  vec3 color = 0.25 * (tape(vec2(x - smear, p.y)) + 2.0 * tape(vec2(x, p.y))
      + tape(vec2(x + smear, p.y)));
  color.r = mix(color.r, tape(vec2(x - 3.0 * smear, p.y)).r, 0.5);
  color.b = mix(color.b, tape(vec2(x + 3.0 * smear, p.y)).b, 0.5);
  color = mix(color, vec3(dot(color, vec3(0.299, 0.587, 0.114))), 0.25);
  color = color * 0.9 + 0.05;
  color *= 1.0 - 0.3 * steady;
  float specks = step(0.8, hash(vec2(floor(p.x / uSize.x * 160.0), row + 61.0 * uNoise)));
  color = mix(color, vec3(0.95), 0.85 * specks * max(steady, 0.5 * head));
  gl_FragColor = vec4(mix(tap(p), color, uShown), 1.0);
}
"""
    }
}

/**
 * Which earlier frame the tape rewind shows at a moment, and how much wider
 * its bands tear over the jump back to the present. Mirrors the Swift `TapeRewindSweep`.
 *
 * A sweep lasts [SWEEP_FRAMES] frames from the start of the effect's window
 * and reads the [EARLIER_FRAMES] earlier frames in turn, newest first, each
 * for [HOLD] frames, so the picture runs back by `step - HOLD` frames every
 * [HOLD] frames, stepping one frame forward within each pair.
 */
object TapeRewindSweep {
    /** How many earlier frames a sweep shows. */
    const val EARLIER_FRAMES = 7

    /** How many frames each earlier frame shows for. */
    const val HOLD = 2

    /** How many frames a sweep lasts. */
    const val SWEEP_FRAMES = EARLIER_FRAMES * HOLD

    /** How many noise patterns the effect steps through, one a frame. */
    const val NOISE_PATTERNS = 64L

    /**
     * How many frames further back each earlier frame lies than the one
     * before at [intensity]: 5 to 8, so a sweep reaches 35 to 56 frames back.
     * Mirrors the Swift `TapeRewindSweep.step`.
     *
     * The preview keeps 64 earlier frames, at least 30 ms of playback apart.
     * Up to about 1.11x clip speed that is every frame of a 30 fps clip, 2.1 s
     * of the clip, and the effect's reach grows with the speed: 56 frames at
     * 1.11x still fit, 60 would not.
     */
    fun stepOf(intensity: Float): Int = (5 + 3 * intensity.coerceIn(0f, 1f)).roundToInt()

    /**
     * Which frame of the effect's window lies [effectTimeUs] after its start,
     * rounded down with a millisecond to spare, as frame times are rounded
     * down to the microsecond.
     */
    fun frameOf(effectTimeUs: Long): Long =
        floor((effectTimeUs.coerceAtLeast(0L) + 1_000.0) / TimeVideoEffects.FRAME_US).toLong()

    /** Which earlier frame [frame] of the window shows: 1, the newest, to [EARLIER_FRAMES]. */
    fun shownOf(frame: Long): Int = (frame % SWEEP_FRAMES / HOLD).toInt() + 1

    /** How much wider the bands tear on [frame] of the window: in full as a sweep starts, half on its next frame. */
    fun burstOf(frame: Long): Float = when (frame % SWEEP_FRAMES) {
        0L -> 1f
        1L -> 0.5f
        else -> 0f
    }
}
