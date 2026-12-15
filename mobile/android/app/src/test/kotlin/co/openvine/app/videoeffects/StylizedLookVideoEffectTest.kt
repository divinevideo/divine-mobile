package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class StylizedLookVideoEffectTest {

    @Test
    fun drawsCyberpunkAndVaporwaveAsTheEditorNamesThemAndTheTilesPickThem() {
        // The Dart model registers the looks under these ids, and the picker
        // tiles hand `shaders/stylized_look.frag` the same style values.
        assertEquals("divine.cyberpunk", StylizedLookVideoEffect.Style.CYBERPUNK.id)
        assertEquals(0f, StylizedLookVideoEffect.Style.CYBERPUNK.shaderValue)
        assertEquals("divine.vaporwave", StylizedLookVideoEffect.Style.VAPORWAVE.id)
        assertEquals(1f, StylizedLookVideoEffect.Style.VAPORWAVE.shaderValue)
    }
}
