package co.openvine.app.videoeffects

import android.opengl.GLES20
import android.util.Log
import ch.waio.pro_video_editor.effects.CustomVideoEffectShader
import ch.waio.pro_video_editor.effects.CustomVideoEffects
import com.divinevideo.divine_video_player.VideoFrameEffects
import java.io.File

/**
 * A shader effect the effect catalog loaded (#12856): the text of its shader is
 * in a file on the device, not in the app.
 *
 * The file holds `vec3 effect(vec2 p)`, the colour of the pixel at `p`, with
 * any functions and constants it needs. [ShaderFileText] says what it can read
 * and puts the rest of the fragment shader around it. The Swift
 * `ShaderFileVideoEffect` does the same with the effect's Metal text.
 *
 * Its params, from the Dart `CustomVideoEffect`, are `shaderPath`, the file,
 * `shaderInputs`, the effect's settings as the shader reads them, `intensity`
 * (0–1), `centerX` and `centerY` and the `centerPath` that moves them, and the
 * `fadeInUs`, `fadeOutUs` and `durationUs` that fade its strength in and out.
 */
class ShaderFileVideoEffect private constructor(
    text: String,
    private val inputs: List<ShaderFileInput>,
    params: Map<String, Any?>,
) : ShaderVideoEffect(text) {

    private val intensity = intensityOf(params)

    private val fade = EffectFade.of(params)

    private val center = EffectCenter.of(params)

    private var activeUniforms: Set<String>? = null

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {
        // An effect need not read everything it can, and Media3 throws when a
        // set uniform was compiled out.
        val active = activeUniforms ?: readActiveUniforms().also { activeUniforms = it }
        fun set(name: String, vararg values: Float) {
            if (name !in active) return
            if (values.size == 1) shader.setFloat(name, values[0]) else shader.setFloats(name, values)
        }
        set("uIntensity", intensity * fade.at(effectTimeUs))
        set("uTime", (effectTimeUs / 1_000_000.0).toFloat())
        set("uCenterShare", *center.at(effectTimeUs))
        for (input in inputs) set(input.name, *input.values)
    }

    companion object {
        /** The id every loaded shader effect is drawn under, as the Dart editor names it. */
        const val ID = "divine.shaderFile"

        private const val TAG = "ShaderFileVideoEffect"

        /** Registers the effect for exports and for the editor preview. */
        fun register() {
            CustomVideoEffects.register(ID) { params -> of(params) }
            VideoFrameEffects.register(ID) { params -> of(params) }
        }

        /**
         * The effect [params] describe, or one that leaves the picture as it
         * is when its file cannot be read or does not compile: throwing here
         * would stop the whole preview or the export.
         */
        fun of(params: Map<String, Any?>): ShaderVideoEffect = try {
            compile(params)
        } catch (error: Exception) {
            Log.e(TAG, "A loaded shader effect does not draw", error)
            PlainVideoEffect()
        }

        /** As [of], but throws when the file cannot be read or does not compile. */
        fun compile(params: Map<String, Any?>): ShaderVideoEffect {
            val path = requireNotNull(params["shaderPath"] as? String) { "No shader file" }
            val inputs = ShaderFileInput.listOf(params["shaderInputs"])
            return ShaderFileVideoEffect(
                ShaderFileText.of(File(path).readText(), inputs),
                inputs,
                params,
            )
        }

        /** The uniforms the program in use reads. */
        private fun readActiveUniforms(): Set<String> {
            val value = IntArray(1)
            GLES20.glGetIntegerv(GLES20.GL_CURRENT_PROGRAM, value, 0)
            val program = value[0]
            GLES20.glGetProgramiv(program, GLES20.GL_ACTIVE_UNIFORMS, value, 0)
            val size = IntArray(1)
            val type = IntArray(1)
            return (0 until value[0]).mapTo(HashSet()) { index ->
                GLES20.glGetActiveUniform(program, index, size, 0, type, 0)
            }
        }
    }
}

/** Draws the frame as it is. */
private class PlainVideoEffect :
    ShaderVideoEffect(PRELUDE + "void main() { gl_FragColor = vec4(tap(vTexCoord * uSize), 1.0); }") {

    override fun setUniforms(shader: CustomVideoEffectShader, effectTimeUs: Long) {}
}

/**
 * A setting of a loaded shader effect as its shader reads it: a number under
 * [name], or a colour as red, green and blue from 0 to 1.
 */
class ShaderFileInput(val name: String, val values: FloatArray) {

    companion object {
        /** The inputs a channel sends: a list of maps of a `name` and its `values`. */
        fun listOf(value: Any?): List<ShaderFileInput> = (value as? List<*>).orEmpty().map { entry ->
            val map = entry as Map<*, *>
            val values = when (val sent = map["values"]) {
                is DoubleArray -> FloatArray(sent.size) { sent[it].toFloat() }
                is List<*> -> FloatArray(sent.size) { (sent[it] as Number).toFloat() }
                else -> throw IllegalArgumentException("An input without values")
            }
            require(values.size == 1 || values.size == 3) { "An input of ${values.size} values" }
            val name = map["name"] as String
            require(NAME.matches(name)) { "An input without a name" }
            ShaderFileInput(name, values)
        }

        /** `p` and a setting's key, as `inputName` in the Dart `ShaderSetting` writes it. */
        private val NAME = Regex("p[A-Z][A-Za-z0-9]{0,30}")
    }
}

/**
 * The fragment shader around the text of a loaded shader effect.
 *
 * The text defines `vec3 effect(vec2 p)`, which returns the colour of the
 * pixel at `p`, in pixels of the frame with y up from the bottom left. It can
 * read:
 *
 * - `tap(vec2 q)`: the frame's colour at a point in pixels, clamped to its edge
 * - `uSize`: the frame's size in pixels
 * - `uCenter`: where the effect sits, in pixels
 * - `uIntensity`: how strong it is, above 0 and up to 1
 * - `uTime`: the seconds since it started
 * - each setting under `p` and its key, so `speed` as `pSpeed`: a `float`, or a
 *   `vec3` for a colour
 *
 * At an intensity of 0 the frame is drawn as it is, without the effect. This is
 * what `kind: "shader1"` of the effect catalog means, so once an effect is
 * published it must not change: installed apps and drafts hold texts written
 * for it. The Swift `ShaderFileText` is the same for Metal, and
 * `tools/check_shader_effect.dart` reads both templates.
 */
object ShaderFileText {
    /** The fragment shader that draws [effect] with [inputs]. */
    fun of(effect: String, inputs: List<ShaderFileInput>): String {
        val declarations = inputs.joinToString("\n") { input ->
            "uniform ${if (input.values.size == 1) "float" else "vec3"} ${input.name};"
        }
        return ShaderVideoEffect.PRELUDE + TEMPLATE
            .replace("//INPUTS//", declarations)
            .replace("//EFFECT//", effect)
    }

    private const val TEMPLATE = """
uniform float uIntensity;
uniform float uTime;
uniform vec2 uCenterShare;
//INPUTS//

#define uCenter (vec2(uCenterShare.x, 1.0 - uCenterShare.y) * uSize)

//EFFECT//

void main() {
  vec2 p = vTexCoord * uSize;
  vec3 color = uIntensity > 0.0 ? effect(p) : tap(p);
  gl_FragColor = vec4(clamp(color, 0.0, 1.0), 1.0);
}
"""
}
