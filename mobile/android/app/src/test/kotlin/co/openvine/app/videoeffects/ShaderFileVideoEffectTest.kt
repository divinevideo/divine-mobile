package co.openvine.app.videoeffects

import java.io.IOException
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test

class ShaderFileVideoEffectTest {

    @Test
    fun drawsLoadedShadersUnderTheIdTheEditorHandsThemOver() {
        // `shaderFileRendererId` in the Dart model.
        assertEquals("divine.shaderFile", ShaderFileVideoEffect.ID)
    }

    @Test
    fun readsTheInputsAChannelSends() {
        // A list of doubles comes over the channel as either of the two.
        val inputs = ShaderFileInput.listOf(
            listOf(
                mapOf("name" to "pSize", "values" to listOf(0.5)),
                mapOf("name" to "pTint", "values" to doubleArrayOf(1.0, 0.0, 0.25)),
            ),
        )

        assertEquals(listOf("pSize", "pTint"), inputs.map { it.name })
        assertArrayEquals(floatArrayOf(0.5f), inputs[0].values, 0f)
        assertArrayEquals(floatArrayOf(1f, 0f, 0.25f), inputs[1].values, 0f)
        assertTrue(ShaderFileInput.listOf(null).isEmpty())
    }

    @Test
    fun refusesAnInputThatIsNeitherANumberNorAColour() {
        assertThrows(IllegalArgumentException::class.java) {
            ShaderFileInput.listOf(listOf(mapOf("name" to "pSize", "values" to listOf(1.0, 2.0))))
        }
    }

    @Test
    fun refusesAnInputWhoseNameIsMoreThanAName() {
        for (name in listOf("", "size", "psize", "pSize;", "pSize\n", "pSize = 1.0", "p" + "A".repeat(32))) {
            assertThrows(name, IllegalArgumentException::class.java) {
                ShaderFileInput.listOf(listOf(mapOf("name" to name, "values" to listOf(1.0))))
            }
        }
    }

    @Test
    fun saysWhenTheFileCannotBeReadRatherThanThatItDoesNotCompile() {
        assertThrows(IOException::class.java) {
            ShaderFileVideoEffect.compile(mapOf("shaderPath" to "/no/such/file.glsl"))
        }
    }

    @Test
    fun declaresEveryInputBeforeTheTextThatReadsIt() {
        val text = "vec3 effect(vec2 p) { return tap(p) * pTint * pSize; }"

        val shader = ShaderFileText.of(
            text,
            listOf(
                ShaderFileInput("pSize", floatArrayOf(1f)),
                ShaderFileInput("pTint", floatArrayOf(1f, 1f, 1f)),
            ),
        )

        val size = shader.indexOf("uniform float pSize;")
        val tint = shader.indexOf("uniform vec3 pTint;")
        assertTrue(size >= 0 && tint > size && shader.indexOf(text) > tint)
        assertTrue(shader.indexOf("void main()") > shader.indexOf(text))
    }
}
