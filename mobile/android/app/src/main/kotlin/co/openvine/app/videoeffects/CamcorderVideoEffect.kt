package co.openvine.app.videoeffects

import android.content.res.AssetManager
import android.graphics.Bitmap
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * Camcorder: the picture as a home video camera recorded it, with a blinking
 * REC in the top left corner and the date stamped in the bottom right one.
 *
 * The picture goes slightly soft, its colour smears sideways and turns a
 * little too rich and warm, the blacks lift, fine grain moves over it and the
 * corners darken. The grain changes 24 times a second, stepping through
 * [NOISE_PATTERNS] patterns, as night vision's does. The REC's red dot is lit
 * for half a second and off for the next, once a second; both move with the
 * time since the effect started, so they are the same in the preview and in
 * the export.
 *
 * The REC and the date are drawn from the glyph atlas in the Flutter assets,
 * which `tools/generate_date_stamp_glyphs.dart` writes: nineteen cells of
 * 12×16 texels side by side, `0123456789./-RECAM:`, each a 5×7 dot character two
 * texels to a dot, red the character and green its outline, a texel wide. It is uploaded as a second texture and read at its texel centres,
 * blended across a frame pixel at their edges, as the Swift
 * `CamcorderVideoEffect` and the picker tile's `shaders/camcorder.frag` read
 * it, so the characters stay blocky at any size. They are dark-outlined, so
 * they read on any picture, and show in full from a quarter of the intensity.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the picture turns into home video), `grain` (0–3: how much grain the tape
 * adds, as a share of the default), `rec` (`false` to leave the REC out),
 * `color` (the REC's and the date's colour, as an ARGB integer: off-white by
 * default) and `stamp` (the glyphs the date stamp writes, as the Dart editor
 * writes its day: none to leave it out).
 * `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in and out.
 */
class CamcorderVideoEffect(glyphs: Bitmap, params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val glyphTexture = AssetTextures.upload(glyphs)

    private val grain = numberOf(params, "grain", 1f, 0f, 3f)

    private val rec = params["rec"] != false

    private val color = colorOf(params, "color", DEFAULT_COLOR)

    private val stamp = stampOf(params)

    private val length = stamp.count { it >= 0f }.toFloat()

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setTexture("uGlyphs", glyphTexture, 1)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloat("uNoiseFrame", noiseFrameOf(effectTimeUs))
        shader.setFloat("uGrain", grain)
        shader.setFloat("uRec", if (rec) 1f else 0f)
        shader.setFloat("uBlink", if (isLit(effectTimeUs)) 1f else 0f)
        shader.setFloat("uLength", length)
        shader.setFloats("uColor", color)
        shader.setFloats("uStamp0", stamp.copyOfRange(0, 4))
        shader.setFloats("uStamp1", stamp.copyOfRange(4, 8))
        shader.setFloats("uStamp2", stamp.copyOfRange(8, 12))
    }

    override fun release() {
        super.release()
        AssetTextures.delete(glyphTexture)
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.camcorder"

        /** The REC's and the date's colour unless the user picks another, as an ARGB integer. */
        private const val DEFAULT_COLOR = 0xFFF2F2F2

        /** How many grain patterns the effect steps through, 24 a second. */
        const val NOISE_PATTERNS = 64L

        /** How long the REC's dot stays lit, and then off. */
        const val BLINK_US = 500_000L

        /** How many glyphs of the atlas there are. */
        const val GLYPHS = 19

        /** How many glyphs of a date stamp the shader draws. */
        const val SLOTS = 12

        /** The atlas, decoded once on first use. */
        @Volatile
        private var glyphs: Bitmap? = null

        /**
         * Registers the effect for exports and for the editor preview.
         * [assets] are the app's, which hold the Flutter assets.
         */
        fun register(assets: AssetManager) {
            CustomVideoEffects.register(ID) { params -> CamcorderVideoEffect(glyphsOf(assets), params) }
            VideoFrameEffects.register(ID) { params -> CamcorderVideoEffect(glyphsOf(assets), params) }
        }

        /** The atlas, which the security cam draws its text from too. */
        @Synchronized
        fun glyphsOf(assets: AssetManager): Bitmap = glyphs
            ?: AssetTextures.bitmapOf(assets, "assets/effects/date_stamp_glyphs.png").also { glyphs = it }

        /** Which grain pattern shows [effectTimeUs] after the effect started. */
        fun noiseFrameOf(effectTimeUs: Long): Float =
            (effectTimeUs.coerceAtLeast(0L) * 24L / 1_000_000L % NOISE_PATTERNS).toFloat()

        /** Whether the REC's dot is lit [effectTimeUs] after the effect started. */
        fun isLit(effectTimeUs: Long): Boolean = effectTimeUs.coerceAtLeast(0L) / BLINK_US % 2L == 0L

        /**
         * The date stamp's glyphs from `stamp`, [SLOTS] of them, -1 after the
         * last; a stamp with a glyph the atlas does not hold, or too many,
         * is left out whole rather than drawn garbled.
         */
        fun stampOf(params: Map<String, Any?>): FloatArray {
            val slots = FloatArray(SLOTS) { -1f }
            val glyphs = (params["stamp"] as? List<*>)?.map { (it as? Number)?.toInt() } ?: return slots
            if (glyphs.size > SLOTS || glyphs.any { it == null || it < 0 || it >= GLYPHS }) return slots
            glyphs.forEachIndexed { slot, glyph -> slots[slot] = glyph!!.toFloat() }
            return slots
        }

        // `s` is the frame's shorter side, `e` a grain cell, `u` one texel of
        // the atlas and `m` the stamp's margin, all in pixels. The atlas's
        // first row, the glyphs' top, is at t = 0, as GLUtils uploads a
        // bitmap top row first. A glyph's slot picks its component of the
        // stamp's three vectors by comparison, which GLSL ES 1.0 and Metal
        // both allow.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + """
uniform float uIntensity;
uniform float uNoiseFrame;
uniform float uGrain;
uniform float uRec;
uniform float uBlink;
uniform float uLength;
uniform vec3 uColor;
uniform vec4 uStamp0;
uniform vec4 uStamp1;
uniform vec4 uStamp2;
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
  vec4 four = slot < 4.0 ? uStamp0 : (slot < 8.0 ? uStamp1 : uStamp2);
  float k = slot - 4.0 * floor(slot / 4.0);
  return k < 1.0 ? four.x : (k < 2.0 ? four.y : (k < 3.0 ? four.z : four.w));
}

vec2 line(vec2 p, vec2 o, float u, float count, float rec) {
  vec2 t = (p - o) / u;
  float slot = clamp(floor(t.x / kCellWidth), 0.0, max(count - 1.0, 0.0));
  float glyph = rec > 0.5 ? 13.0 + slot : stampGlyph(slot);
  vec2 cell = vec2(t.x - slot * kCellWidth, kCellHeight - t.y);
  vec2 texel = floor(cell) + 0.5 + clamp((fract(cell) - 0.5) * u, -0.5, 0.5);
  texel = clamp(texel, vec2(0.5), vec2(kCellWidth, kCellHeight) - 0.5);
  vec2 atlas = vec2(kGlyphs * kCellWidth, kCellHeight);
  vec2 ink = texture2D(uGlyphs, (vec2(glyph * kCellWidth, 0.0) + texel) / atlas).rg;
  float inside = step(0.0, t.x) * step(t.x, count * kCellWidth) * step(0.0, t.y) *
    step(t.y, kCellHeight) * step(0.0, glyph);
  return ink * inside;
}

void main() {
  vec2 p = vTexCoord * uSize;
  float s = min(uSize.x, uSize.y);
  float e = max(1.0, s / 540.0);
  vec3 color = tap(p);
  vec3 soft = 0.4 * color + 0.15 * (tap(p + vec2(1.5 * e, 0.0)) + tap(p - vec2(1.5 * e, 0.0)) +
    tap(p + vec2(0.0, 1.5 * e)) + tap(p - vec2(0.0, 1.5 * e)));
  vec3 smear = 0.5 * (tap(p + vec2(5.0 * e, 0.0)) + tap(p - vec2(5.0 * e, 0.0)));
  vec3 bleed = 0.5 * (soft + smear);
  vec3 video = bleed + (luma(soft) - luma(bleed));
  video = mix(vec3(luma(video)), video, 1.25) * vec3(1.05, 1.0, 0.92);
  float noise = grain(floor(p / e) + uNoiseFrame * vec2(37.0, 17.0)) - 0.5;
  float corner = length(p / uSize - 0.5);
  video = (0.03 + 0.94 * video + 0.08 * uGrain * noise) * (1.0 - 0.3 * smoothstep(0.45, 0.85, corner));
  vec3 look = mix(color, clamp(video, 0.0, 1.0), uIntensity);
  float u = s / 400.0;
  float m = 24.0 * u;
  float a = min(1.0, 4.0 * uIntensity);
  vec2 rec = uRec * line(p, vec2(m + 16.0 * u, uSize.y - m - kCellHeight * u), u, 3.0, 1.0);
  vec2 date = line(p, vec2(uSize.x - m - uLength * kCellWidth * u, m), u, uLength, 0.0);
  float d = length(p - vec2(m + 7.0 * u, uSize.y - m - 8.0 * u));
  float lit = uRec * uBlink;
  float spot = lit * clamp(6.0 * u - d + 0.5, 0.0, 1.0);
  float ring = lit * clamp(7.0 * u - d + 0.5, 0.0, 1.0);
  vec3 drawn = mix(look, vec3(0.0), 0.75 * a * max(ring, max(rec.y, date.y)));
  drawn = mix(drawn, vec3(0.9, 0.1, 0.08), a * spot);
  drawn = mix(drawn, uColor, a * max(rec.x, date.x));
  gl_FragColor = vec4(drawn, 1.0);
}
"""
    }
}
