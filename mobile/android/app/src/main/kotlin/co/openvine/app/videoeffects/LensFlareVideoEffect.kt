package co.openvine.app.videoeffects

import android.opengl.GLES20
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import kotlin.math.roundToInt

/**
 * Lens flare: a flare with a glow, a six-pointed star, a long streak, a
 * rainbow ring and ghosts sits on the brightest spot of the picture and
 * follows it.
 *
 * The spot is found anew in every frame, from that frame alone, so the
 * preview and the export put the flare in the same place: [LensFlareSearch]
 * reads every pixel of the frame in two passes before the shader runs, and
 * hands it where the light is and how bright. The flare fades in as that
 * brightness rises past a threshold, so a dull picture gets none.
 *
 * The ghosts lie along the line from the light through the middle of the
 * frame, as a camera's do. The flare is added with a screen blend.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how
 * bright the flare is), `color` (the glow's, the star's and the streak's
 * colour, as an ARGB integer), `size` (0.5–2: how large the flare is, as a
 * share of the default) and `sensitivity` (0–1: how dim the brightest spot may
 * be and still flare; 0.5 by default). The flare follows the picture, so it
 * needs no time. `fadeInUs`, `fadeOutUs` and `durationUs` fade its strength in
 * and out.
 */
class LensFlareVideoEffect(params: Map<String, Any?>) : ShaderVideoEffect(FRAGMENT_SHADER) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val color = colorOf(params, "color", DEFAULT_COLOR)

    private val flareSize = numberOf(params, "size", 1f, 0.5f, 2f)

    private val sensitivity = numberOf(params, "sensitivity", 0.5f, 0f, 1f)

    private val search = LensFlareSearch()

    // Searches even a frame the flare has faded out of: the shader's sampler
    // needs the light's texture, which the first search creates.
    override fun prepare(frameTexture: Int, width: Int, height: Int, effectTimeUs: Long) {
        search.search(frameTexture, width, height)
    }

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        shader.setTexture("uLight", search.lightTexture, 1)
        shader.setFloat("uIntensity", intensity * fade.at(effectTimeUs))
        shader.setFloats("uColor", color)
        shader.setFloat("uFlareSize", flareSize)
        shader.setFloat("uSensitivity", sensitivity)
    }

    override fun release() {
        super.release()
        search.release()
    }

    companion object {
        /** The id the Dart `CustomVideoEffect` names. */
        const val ID = "divine.lensFlare"

        /** The flare's colour unless the user picks another, as an ARGB integer. */
        private const val DEFAULT_COLOR = 0xFFFFD49E

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> LensFlareVideoEffect(params) }
            VideoFrameEffects.register(ID) { params -> LensFlareVideoEffect(params) }
        }

        // `l` is the frame's longer side and `s` the flare's scale.
        private const val FRAGMENT_SHADER = ShaderVideoEffect.PRELUDE + LensFlareSearch.PACKING + """
uniform sampler2D uLight;
uniform float uIntensity;
uniform vec3 uColor;
uniform float uFlareSize;
uniform float uSensitivity;

vec3 spectrum(float x) {
  return clamp(abs(fract(x + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
}

float ghost(vec2 p, vec2 centre, float radius) {
  float x = length(p - centre) / radius;
  return (0.55 + 0.45 * smoothstep(0.3, 0.95, x)) * (1.0 - smoothstep(0.85, 1.0, x));
}

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 base = tap(p);
  vec4 at = texture2D(uLight, vec2(0.25, 0.5));
  vec2 light = vec2(unpack16(at.rg), unpack16(at.ba)) * uSize;
  float bright = unpack16(texture2D(uLight, vec2(0.75, 0.5)).rg);
  float threshold = 1.0 - 0.4 * uSensitivity;
  float shown = uIntensity * smoothstep(threshold - 0.25, threshold, bright);
  if (shown <= 0.0) {
    gl_FragColor = vec4(base, 1.0);
    return;
  }
  float l = max(uSize.x, uSize.y);
  float s = l * uFlareSize;
  vec2 d = p - light;
  float r = length(d);
  float glow = exp(-r * r / (0.0009 * s * s)) + 0.35 * exp(-r / (0.07 * s));
  float c = abs(cos(3.0 * atan(d.y, abs(d.x) + 0.001)));
  float c4 = c * c * c * c;
  float star = 0.45 * c4 * c4 * c4 * exp(-r / (0.06 * s));
  float streak = 0.8 * exp(-abs(d.y) / (0.004 * s)) * exp(-abs(d.x) / (0.28 * s));
  float edge = (r - 0.16 * s) / (0.018 * s);
  float ring = 0.22 * exp(-edge * edge);
  vec2 axis = 0.5 * uSize - light;
  vec3 ghosts = vec3(0.35, 1.0, 0.55) * 0.12 * ghost(p, light + 0.45 * axis, 0.035 * s);
  ghosts += vec3(1.0, 0.75, 0.4) * 0.22 * ghost(p, light + 0.8 * axis, 0.012 * s);
  ghosts += vec3(0.7, 0.45, 1.0) * 0.08 * ghost(p, light + 1.3 * axis, 0.08 * s);
  ghosts += vec3(0.4, 0.65, 1.0) * 0.06 * ghost(p, light + 1.7 * axis, 0.13 * s);
  ghosts += vec3(1.0, 0.5, 0.3) * 0.12 * ghost(p, light + 2.0 * axis, 0.045 * s);
  vec3 flare = uColor * (glow + star + streak) + ring * spectrum(0.33 - 0.33 * clamp(edge, -1.0, 1.0)) + ghosts;
  vec3 lit = clamp(flare * shown, 0.0, 1.0);
  gl_FragColor = vec4(1.0 - (1.0 - base) * (1.0 - lit), 1.0);
}
"""
    }
}

/**
 * Finds the brightest spot of a frame for [LensFlareVideoEffect], in two
 * passes before its shader runs, as the Swift `LensFlareVideoEffect` does.
 *
 * The first pass splits the frame into a grid of about square cells, [GRID]
 * along its longer side, and reads each cell at 32 by 32 points, close
 * enough together that every pixel counts.
 * A cell keeps how bright its brightest part is, a soft maximum of its
 * points' luma, and where that part lies, the centre of its points weighed
 * by `e^(400 · luma)`. So a light of a few pixels is found wherever it is.
 *
 * The second pass weighs every cell by `e^(400 · brightness)`, a little more
 * the higher up it lies, and starts from their weighted centre, the centre
 * of the brightest pixels of the whole frame. Four times it then weighs
 * every cell the same way but less the further it lies from where the
 * search stands, with a sixteenth of the frame's longer side as the standard
 * deviation, and moves to their weighted centre. So it settles on one light,
 * the brightest, largest and highest near where it started, even when it
 * started between two, and finds that light's centre however it straddles
 * the cells; their weighted brightness is how bright it is. Every step is
 * continuous, so the flare follows a light as it moves, and moves over to
 * another once that one outshines it. Between two lights exactly as bright,
 * as large and as high up it stays in the middle.
 *
 * Both passes keep their values in textures of 8-bit channels, two channels
 * to a value that needs more precision, which every GPU can draw into, and
 * read them back unfiltered.
 */
internal class LensFlareSearch {

    private val cells = CustomVideoEffectShader(CELLS_SHADER)

    private val spot = CustomVideoEffectShader(LIGHT_SHADER)

    private var across = 0

    private var up = 0

    private var cellTexture = 0

    private var cellFramebuffer = 0

    /**
     * Where the light is and how bright, from the last search: two pixels,
     * the first holding the light's position as shares of the frame's width
     * and height, the second its brightness, each in two channels. 0 before
     * the first search, which creates it.
     */
    var lightTexture = 0
        private set

    private var lightFramebuffer = 0

    /** Searches the frame [frameTexture], [width] by [height] pixels, into [lightTexture]. */
    fun search(frameTexture: Int, width: Int, height: Int) {
        val framebuffer = IntArray(1)
        GLES20.glGetIntegerv(GLES20.GL_FRAMEBUFFER_BINDING, framebuffer, 0)
        val viewport = IntArray(4)
        GLES20.glGetIntegerv(GLES20.GL_VIEWPORT, viewport, 0)
        // Blending would mix the stored values with the last search's.
        val blend = GLES20.glIsEnabled(GLES20.GL_BLEND)
        if (blend) GLES20.glDisable(GLES20.GL_BLEND)

        val (cellsAcross, cellsUp) = gridOf(width, height)
        if (cellsAcross != across || cellsUp != up) {
            delete(cellTexture, cellFramebuffer)
            cellTexture = texture(cellsAcross, cellsUp)
            cellFramebuffer = framebufferOf(cellTexture)
            across = cellsAcross
            up = cellsUp
        }
        if (lightTexture == 0) {
            lightTexture = texture(2, 1)
            lightFramebuffer = framebufferOf(lightTexture)
        }
        val size = floatArrayOf(width.toFloat(), height.toFloat())
        val grid = floatArrayOf(across.toFloat(), up.toFloat())

        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, cellFramebuffer)
        GLES20.glViewport(0, 0, across, up)
        cells.use()
        cells.setTexture("uFrame", frameTexture, 0)
        cells.setFloats("uSize", size)
        cells.setFloats("uGrid", grid)
        cells.draw()

        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, lightFramebuffer)
        GLES20.glViewport(0, 0, 2, 1)
        spot.use()
        spot.setTexture("uCells", cellTexture, 0)
        spot.setFloats("uSize", size)
        spot.setFloats("uGrid", grid)
        spot.draw()

        if (blend) GLES20.glEnable(GLES20.GL_BLEND)
        GLES20.glBindFramebuffer(GLES20.GL_FRAMEBUFFER, framebuffer[0])
        GLES20.glViewport(viewport[0], viewport[1], viewport[2], viewport[3])
    }

    /** Deletes the shaders, textures and framebuffers. */
    fun release() {
        cells.release()
        spot.release()
        delete(cellTexture, cellFramebuffer)
        delete(lightTexture, lightFramebuffer)
    }

    companion object {
        /** How many cells the first pass splits the frame's longer side into. */
        const val GRID = 32

        /**
         * How many cells across and up the first pass splits a frame of
         * [width] by [height] pixels into: [GRID] along its longer side, and
         * along the other as many as keep the cells about square.
         */
        fun gridOf(width: Int, height: Int): Pair<Int, Int> {
            val longer = maxOf(width, height, 1)
            val shorter = (GRID * minOf(width, height).toDouble() / longer).roundToInt().coerceIn(1, GRID)
            return if (width >= height) GRID to shorter else shorter to GRID
        }

        /** An RGBA texture of 8-bit channels, read unfiltered. */
        private fun texture(width: Int, height: Int): Int {
            val ids = IntArray(1)
            GLES20.glGenTextures(1, ids, 0)
            GLES20.glBindTexture(GLES20.GL_TEXTURE_2D, ids[0])
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MIN_FILTER, GLES20.GL_NEAREST)
            GLES20.glTexParameteri(GLES20.GL_TEXTURE_2D, GLES20.GL_TEXTURE_MAG_FILTER, GLES20.GL_NEAREST)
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

        /**
         * A value from 0 to 1 in two 8-bit channels, the high byte first, and
         * back; and one in a single channel. Every stored value is a whole
         * number of 255ths, which the channels hold exactly.
         */
        const val PACKING = """
vec2 pack16(float x) {
  float n = floor(clamp(x, 0.0, 1.0) * 65535.0 + 0.5);
  float high = floor(n / 256.0);
  return vec2(high, n - 256.0 * high) / 255.0;
}

float unpack16(vec2 c) {
  vec2 n = floor(c * 255.0 + 0.5);
  return (256.0 * n.x + n.y) / 65535.0;
}

float pack8(float x) {
  return floor(clamp(x, 0.0, 1.0) * 255.0 + 0.5) / 255.0;
}

float unpack8(float c) {
  return floor(c * 255.0 + 0.5) / 255.0;
}
"""

        // One fragment per cell. `top` is the brightest luma read so far, and
        // `sum` and `at` add up each point's weight, and its place in the cell
        // times its weight, both scaled to `top` as it rises. `peak` is the
        // soft maximum: the mean of the points' `e^(400 · luma)`, as a luma.
        private const val CELLS_SHADER = ShaderVideoEffect.PRELUDE + PACKING + """
uniform vec2 uGrid;

float luma(vec3 c) {
  return dot(c, vec3(0.299, 0.587, 0.114));
}

void main() {
  vec2 cell = uSize / uGrid;
  vec2 corner = floor(vTexCoord * uGrid) * cell;
  float top = -1.0;
  float sum = 0.0;
  vec2 at = vec2(0.0);
  for (int b = 0; b < 32; b++) {
    for (int a = 0; a < 32; a++) {
      vec2 o = (vec2(float(a), float(b)) + 0.5) / 32.0;
      float v = luma(tap(corner + o * cell));
      float next = max(top, v);
      float keep = exp(400.0 * (top - next));
      float w = exp(400.0 * (v - next));
      sum = sum * keep + w;
      at = at * keep + o * w;
      top = next;
    }
  }
  vec2 spot = at / sum;
  float peak = top + log(sum / 1024.0) / 400.0;
  gl_FragColor = vec4(pack16(peak), pack8(spot.x), pack8(spot.y));
}
"""

        // Two fragments, which find the same light: the first stores where it
        // is, the second how bright. `top`, `picked` and `seed` weigh the
        // cells as the cells shader weighs its points, by a `score` that
        // rises a little the higher up a cell lies. Each round, `near`,
        // `shift` and `shine` add up each cell's weight around the light, and
        // its offset from the light and its brightness times its weight.
        // Should no cell lie near the light, it stays where it is.
        private const val LIGHT_SHADER = """
#ifdef GL_FRAGMENT_PRECISION_HIGH
precision highp float;
#else
precision mediump float;
#endif
uniform sampler2D uCells;
uniform vec2 uSize;
uniform vec2 uGrid;
varying vec2 vTexCoord;
""" + PACKING + """
void main() {
  vec2 cell = uSize / uGrid;
  float best = 0.0;
  float top = -1.0;
  float picked = 0.0;
  vec2 seed = vec2(0.0);
  for (int j = 0; j < 32; j++) {
    if (float(j) >= uGrid.y) break;
    for (int i = 0; i < 32; i++) {
      if (float(i) >= uGrid.x) break;
      vec2 c = vec2(float(i), float(j));
      vec4 v = texture2D(uCells, (c + 0.5) / uGrid);
      float peak = unpack16(v.rg);
      vec2 q = (c + vec2(unpack8(v.b), unpack8(v.a))) * cell;
      float score = peak + 0.005 * q.y / uSize.y;
      float next = max(top, score);
      float keep = exp(400.0 * (top - next));
      float w = exp(400.0 * (score - next));
      picked = picked * keep + w;
      seed = seed * keep + q * w;
      top = next;
      best = max(best, peak);
    }
  }
  float reach = max(uSize.x, uSize.y) / 16.0;
  vec2 light = seed / picked;
  float bright = best;
  for (int k = 0; k < 4; k++) {
    float near = 0.0;
    vec2 shift = vec2(0.0);
    float shine = 0.0;
    for (int j = 0; j < 32; j++) {
      if (float(j) >= uGrid.y) break;
      for (int i = 0; i < 32; i++) {
        if (float(i) >= uGrid.x) break;
        vec2 c = vec2(float(i), float(j));
        vec4 v = texture2D(uCells, (c + 0.5) / uGrid);
        float peak = unpack16(v.rg);
        vec2 d = (c + vec2(unpack8(v.b), unpack8(v.a))) * cell - light;
        float w = exp(400.0 * (peak - best) - 0.5 * dot(d, d) / (reach * reach));
        near += w;
        shift += d * w;
        shine += peak * w;
      }
    }
    light += shift / (near + 1e-20);
    bright = (shine + bright * 1e-20) / (near + 1e-20);
  }
  gl_FragColor = vTexCoord.x < 0.5
    ? vec4(pack16(light.x / uSize.x), pack16(light.y / uSize.y))
    : vec4(pack16(bright), 0.0, 0.0);
}
"""
    }
}
