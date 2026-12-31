package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class LookVideoEffectTest {

    @Test
    fun drawsLoadedLooksUnderTheIdTheEditorHandsThemOver() {
        // `lookTableRendererId` in the Dart model.
        assertEquals("divine.lookTable", LookVideoEffect.TABLE_FILE_ID)
    }

    @Test
    fun readsATableFileOnceWhileItIsAmongTheLastOnes() {
        val reads = mutableListOf<String>()
        val cache = LookTableFileCache(capacity = 2) { path -> path.also { reads += it } }

        listOf("a", "b", "a", "c", "a", "b").forEach { assertEquals(it, cache.get(it)) }

        // "b" had to make room for "c", as "a" was used after it.
        assertEquals(listOf("a", "b", "c", "b"), reads)
    }

    @Test
    fun triesAgainToReadATableFileThatFailed() {
        var readable = false
        val cache = LookTableFileCache { path -> path.takeIf { readable } }

        assertNull(cache.get("a"))
        readable = true
        assertEquals("a", cache.get("a"))
    }
}
