package co.openvine.app.videoeffects

import android.content.res.AssetManager
import android.graphics.Bitmap
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Security cam: the picture as a surveillance camera records it, with CAM 01
 * in the bottom left corner and a running timestamp in the top left one.
 *
 * The picture bulges slightly, as through a wide lens, loses its colour to a
 * grey that turns faintly green with `tint`, flattens, picks up sensor noise
 * and darkens towards the corners. The noise changes 24 times a second,
 * stepping through [NOISE_PATTERNS] patterns, as the camcorder's grain does.
 * The timestamp writes the day, then the time of day on a 24-hour clock,
 * which runs on with the time since the effect started, so it reads the same
 * in the preview and in the export.
 *
 * The text is drawn from the camcorder's glyph atlas in the Flutter assets
 * (see `CamcorderVideoEffect`), whose `A`, `M` and `:` it adds to: blocky
 * characters with a dark outline, which read on any picture and show in full
 * from a quarter of the intensity.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * far the picture turns into surveillance footage), `tint` (0–1: how green
 * the grey turns), `grain` (0–3: how much noise the sensor adds, as a share of
 * the default), `stamp` (the glyphs of the day the timestamp writes, as the
 * Dart editor writes it: none for a timestamp without a day) and `time` (the
 * time of day the clock starts at, in seconds since midnight: none to leave
 * the timestamp out). `fadeInUs`, `fadeOutUs` and `durationUs` fade its
 * strength in and out.
 */
class CctvVideoEffect(glyphs: Bitmap, params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val glyphTexture = AssetTextures.upload(glyphs)

    private val grain = numberOf(params, "grain", 1f, 0f, 3f)

    private val tint = numberOf(params, "tint", 0.35f, 0f, 1f)

    private val date = dateOf(params)

    private val time = timeOf(params)

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        val line = lineOf(date, time, effectTimeUs)
        shader.setTexture("uGlyphs", glyphTexture, 1)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uNoiseFrame", CamcorderVideoEffect.noiseFrameOf(effectTimeUs))
        shader.setFloat("uGrain", grain)
        shader.setFloat("uTint", tint)
        shader.setFloat("uLength", line.count { it != EMPTY }.toFloat())
        shader.setFloats("uStamp0", line.copyOfRange(0, 4))
        shader.setFloats("uStamp1", line.copyOfRange(4, 8))
        shader.setFloats("uStamp2", line.copyOfRange(8, 12))
        shader.setFloats("uStamp3", line.copyOfRange(12, 16))
        shader.setFloats("uStamp4", line.copyOfRange(16, 20))
    }

    override fun release() {
        super.release()
        AssetTextures.delete(glyphTexture)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.cctv"

        /** How many noise patterns the effect steps through, 24 a second. */
        const val NOISE_PATTERNS = CamcorderVideoEffect.NOISE_PATTERNS

        /** How many glyphs of the timestamp the shader draws. */
        const val SLOTS = 20

        /** The longest day the timestamp writes, leaving room for the clock. */
        const val MAX_DATE = SLOTS - 9

        /** How many seconds a day has. */
        const val SECONDS_PER_DAY = 86_400L

        /** The glyph of `:` in the atlas. */
        const val COLON = 18

        /** A slot that holds a space: drawn as nothing, but counted. */
        const val SPACE = -1f

        /** A slot past the end of the timestamp. */
        const val EMPTY = -2f

        /**
         * Registers the effect for exports and for the editor preview.
         * [assets] are the app's, which hold the Flutter assets.
         */
        fun register(assets: AssetManager) {
            CustomVideoEffects.register(ID) { params ->
                CctvVideoEffect(CamcorderVideoEffect.glyphsOf(assets), params)
            }
            VideoFrameEffects.register(ID) { params ->
                CctvVideoEffect(CamcorderVideoEffect.glyphsOf(assets), params)
            }
        }

        /**
         * The glyphs of the day from `stamp`, or none when it has none, a
         * glyph the atlas does not hold, or more than [MAX_DATE].
         */
        fun dateOf(params: Map<String, Any?>): IntArray {
            val glyphs = (params["stamp"] as? List<*>)?.map { (it as? Number)?.toInt() }
                ?: return IntArray(0)
            if (glyphs.size > MAX_DATE ||
                glyphs.any { it == null || it < 0 || it >= CamcorderVideoEffect.GLYPHS }
            ) {
                return IntArray(0)
            }
            return IntArray(glyphs.size) { glyphs[it]!! }
        }

        /** The time of day the clock starts at, from `time`, or `null` for none. */
        fun timeOf(params: Map<String, Any?>): Long? =
            (params["time"] as? Number)?.toLong()?.takeIf { it in 0L until SECONDS_PER_DAY }

        /**
         * The timestamp's glyphs [effectTimeUs] after the effect started, in
         * [SLOTS] slots: [date], a space and the clock as `hh:mm:ss`, started
         * at [time] and run on by whole seconds; then [EMPTY]. Without a
         * [time] there is no timestamp at all, and without a [date] the clock
         * stands alone.
         */
        fun lineOf(date: IntArray, time: Long?, effectTimeUs: Long): FloatArray {
            val slots = FloatArray(SLOTS) { EMPTY }
            if (time == null) return slots
            var slot = 0
            for (glyph in date) slots[slot++] = glyph.toFloat()
            if (date.isNotEmpty()) slots[slot++] = SPACE
            val second = (time + effectTimeUs.coerceAtLeast(0L) / 1_000_000L) % SECONDS_PER_DAY
            val clock = longArrayOf(second / 3600L, second / 60L % 60L, second % 60L)
            clock.forEachIndexed { part, value ->
                if (part > 0) slots[slot++] = COLON.toFloat()
                slots[slot++] = (value / 10L).toFloat()
                slots[slot++] = (value % 10L).toFloat()
            }
            return slots
        }

        // `s` is the frame's shorter side, `e` a noise cell, `u` one texel of
        // the atlas and `m` the text's margin, all in pixels. The picture is
        // read at `q`, pulled towards the middle the more the nearer to it,
        // which bulges it while its corners stay put. Text is drawn as the
        // camcorder's is; a slot of -1 is a space, and the CAM 01 line picks
        // its fixed glyphs by comparison, as the timestamp's slots are picked
        // from its five vectors.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uNoiseFrame;
uniform float uGrain;
uniform float uTint;
uniform float uLength;
uniform vec4 uStamp0;
uniform vec4 uStamp1;
uniform vec4 uStamp2;
uniform vec4 uStamp3;
uniform vec4 uStamp4;
uniform sampler2D uGlyphs;

const float kGlyphs = 19.0;
const float kCellWidth = 12.0;
const float kCellHeight = 16.0;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

float grain(vec2 q) {
  return fract(52.9829189 * fract(dot(q, vec2(0.06711056, 0.00583715))));
}

float stampGlyph(float slot) {
  vec4 four = slot < 4.0 ? uStamp0 : (slot < 8.0 ? uStamp1 : (slot < 12.0 ? uStamp2 :
    (slot < 16.0 ? uStamp3 : uStamp4)));
  float k = slot - 4.0 * floor(slot / 4.0);
  return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
}

float camGlyph(float slot) {
  return slot < 1.0 ? 15.0 : (slot < 2.0 ? 16.0 : (slot < 3.0 ? 17.0 :
    (slot < 4.0 ? -1.0 : (slot < 5.0 ? 0.0 : 1.0))));
}

vec2 line(vec2 p, vec2 o, float u, float count, float cam) {
  vec2 t = (p - o) / u;
  float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
  float glyph = cam > 0.5 ? camGlyph(slot) : stampGlyph(slot);
  vec2 cell = vec2(t.x - slot * kCellWidth, kCellHeight - t.y);
  vec2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * u, -0.5, 0.5);
  texel = clamp(texel, vec2(0.5), vec2(kCellWidth, kCellHeight) - 0.5);
  vec2 atlas = vec2(kGlyphs * kCellWidth, kCellHeight);
  vec2 ink = texture2D(uGlyphs, (vec2(max(glyph, 0.0) * kCellWidth, 0.0) + texel) / atlas).rg;
  float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
    step(t.y, kCellHeight) * step(0.0, glyph);
  return ink * inside;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  vec2 centre = 0.5 * uSize;
  vec2 r = (p - centre) / (0.5 * length(uSize));
  float k = 0.12 * uIntensity;
  vec2 q = centre + (p - centre) * (1.0 + k * dot(r, r)) / (1.0 + k);
  vec3 color = tap(q);
  vec3 soft = 0.5 * color + 0.125 * (tap(q + vec2(e, 0.0)) + tap(q - vec2(e, 0.0)) +
    tap(q + vec2(0.0, e)) + tap(q - vec2(0.0, e)));
  float grey = 0.05 + 0.88 * clamp(1.15 * (luma(soft) - 0.5) + 0.5, 0.0, 1.0);
  float noise = grain(floor(p / e) + uNoiseFrame * vec2(37.0, 17.0)) - 0.5;
  float corner = length(p / uSize - 0.5);
  grey = (grey + 0.1 * uGrain * noise) * (1.0 - 0.35 * smoothstep(0.4, 0.85, corner));
  vec3 cctv = clamp(grey * mix(vec3(1.0), vec3(0.8, 1.04, 0.82), uTint), 0.0, 1.0);
  vec3 look = mix(color, cctv, uIntensity);
  float u = s / 480.0;
  float m = 20.0 * u;
  float a = min(1.0, 4.0 * uIntensity);
  vec2 stamp = line(p, vec2(m, uSize.y - m - kCellHeight * u), u, uLength, 0.0);
  vec2 cam = line(p, vec2(m, m), u, 6.0, 1.0);
  vec3 drawn = mix(look, vec3(0.0), 0.75 * a * max(stamp.y, cam.y));
  drawn = mix(drawn, vec3(0.94), a * max(stamp.x, cam.x));
  gl_FragColor = vec4(drawn, 1.0);
}
"""
    }
}
