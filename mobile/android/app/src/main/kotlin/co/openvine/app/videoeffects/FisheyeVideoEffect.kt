package co.openvine.app.videoeffects

import ch.waio.pro_video_editor.effects.CustomVideoEffectFrame
import ch.waio.pro_video_editor.effects.CustomVideoEffectRenderer
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffect
import com.divinevideo.divine_video_player.VideoFrameEffects

/**
 * The fisheye and the pinch: the middle of the picture bulges out, as through
 * a wide-angle lens, or is pulled in, the fisheye turned the other way round,
 * while the corners stay where they are.
 *
 * Both follow Core Image's `CIBumpDistortion`, which iOS and macOS drew the
 * fisheye with before the pinch. This shader is that filter's mapping,
 * measured to within 0.002 px either way round, and iOS and macOS now run it
 * line for line as a Metal kernel, so all platforms look the same: every pixel
 * samples the picture
 *
 *     source = centre + offset * (1 - scale * (1 - smoothstep(0, 1, t)))
 *
 * where t is the pixel's distance from the centre over the radius, half the
 * frame's diagonal at the fisheye's default size and a quarter of it at the
 * pinch's. The fisheye's scale is positive, so every pixel samples closer to
 * the centre; the pinch's is negative, so every pixel samples further out,
 * and where that lies past the frame's edge the picture is mirrored back in.
 * Mirrors the Swift `FisheyeVideoEffect`.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `intensity` (0–1: how far
 * the middle bulges out or is pulled in), `centerX` and `centerY` (0–1: where
 * the bulge sits, as shares of the width from the left and of the height from
 * the top; the middle by default) and `size` (0.3–1.5: the radius, as a share
 * of half the diagonal). `fadeInUs`, `fadeOutUs` and `durationUs` swell the
 * bulge from flat at the start of the effect's window and flatten it back at
 * its end; see [EffectFade].
 * `centerPath` moves the centre along a followed object; see [EffectCenter].
 */
class FisheyeVideoEffect(
    pinch: Boolean,
    params: Map<String, Any?>,
) : CustomVideoEffectRenderer(), VideoFrameEffect {

    private val scale = (if (pinch) -MAX_SCALE else MAX_SCALE) *
        ((params["intensity"] as? Number)?.toFloat()?.coerceIn(0f, 1f) ?: DEFAULT_INTENSITY)

    private val center = EffectCenter.of(params)

    private val radius = ShaderVideoEffect.numberOf(
        params,
        "size",
        if (pinch) DEFAULT_PINCH_SIZE else 1f,
        0.3f,
        1.5f,
    )

    private val fade = EffectFade.of(params)

    override val historyOffsetsUs = LongArray(0)

    override val historyScale = 1f

    private val shader = CustomVideoEffectShader(FRAGMENT_SHADER)

    override fun render(frame: CustomVideoEffectFrame) {
        draw(frame.textureId, frame.width, frame.height, frame.effectTimeUs)
    }

    override fun render(
        frameTextureId: Int,
        width: Int,
        height: Int,
        history: List<Int?>,
        timeUs: Long,
        effectTimeUs: Long,
    ) {
        draw(frameTextureId, width, height, effectTimeUs)
    }

    // The player calls the timed render; this draws the effect as it starts.
    override fun render(frameTextureId: Int, width: Int, height: Int, history: List<Int?>) {
        draw(frameTextureId, width, height, 0L)
    }

    private fun draw(frameTexture: Int, width: Int, height: Int, effectTimeUs: Long) {
        shader.use()
        shader.setTexture("uFrame", frameTexture, 0)
        shader.setFloats("uSize", floatArrayOf(width.toFloat(), height.toFloat()))
        shader.setFloat("uScale", scale * fade.at(effectTimeUs))
        // The shader counts y up from the bottom, the param down from the top.
        val at = center.at(effectTimeUs)
        shader.setFloats("uCenter", floatArrayOf(at[0], 1f - at[1]))
        shader.setFloat("uRadius", radius)
        shader.draw()
    }

    override fun release() {
        shader.release()
    }

    companion object {
        /** The ids the Dart `CustomVideoEffect` names. */
        const val ID = "divine.fisheye"
        const val PINCH_ID = "divine.pinch"

        private const val DEFAULT_INTENSITY = 0.7f

        /**
         * The pinch's radius, as a share of half the diagonal, when the user
         * set none: about half the shorter side of a portrait or landscape
         * frame, so it pulls the middle in without reading past the edges.
         */
        private const val DEFAULT_PINCH_SIZE = 0.5f

        /** The `CIBumpDistortion` scale at intensity 1; 1 would pinch the centre to a point. */
        private const val MAX_SCALE = 0.8f

        /** Registers the fisheye and the pinch for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> FisheyeVideoEffect(false, params) }
            VideoFrameEffects.register(ID) { params -> FisheyeVideoEffect(false, params) }
            CustomVideoEffects.register(PINCH_ID) { params -> FisheyeVideoEffect(true, params) }
            VideoFrameEffects.register(PINCH_ID) { params -> FisheyeVideoEffect(true, params) }
        }

        // Pixel coordinates need highp: mediump cannot address a 1080p frame
        // to the pixel. A point past an edge, which only the pinch reads, is
        // mirrored back in.
        private const val FRAGMENT_SHADER =
            "#ifdef GL_FRAGMENT_PRECISION_HIGH\n" +
            "precision highp float;\n" +
            "#else\n" +
            "precision mediump float;\n" +
            "#endif\n" +
            "uniform sampler2D uFrame;\n" +
            "uniform vec2 uSize;\n" +
            "uniform float uScale;\n" +
            "uniform vec2 uCenter;\n" +
            "uniform float uRadius;\n" +
            "varying vec2 vTexCoord;\n" +
            "void main() {\n" +
            "  vec2 center = uCenter * uSize;\n" +
            "  vec2 offset = vTexCoord * uSize - center;\n" +
            "  float t = length(offset) / (uRadius * length(0.5 * uSize));\n" +
            "  float pull = 1.0 - uScale * (1.0 - smoothstep(0.0, 1.0, t));\n" +
            "  vec2 q = center + offset * pull;\n" +
            "  q = uSize - abs(uSize - abs(q));\n" +
            "  gl_FragColor = texture2D(uFrame, q / uSize);\n" +
            "}\n"
    }
}
