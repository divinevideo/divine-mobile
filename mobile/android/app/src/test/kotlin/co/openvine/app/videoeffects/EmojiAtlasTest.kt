package co.openvine.app.videoeffects

import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Test

class EmojiAtlasTest {

    private val red = floatArrayOf(1f, 0f, 0f, 0.8f)
    private val green = floatArrayOf(0f, 1f, 0f, 0.8f)
    private val blue = floatArrayOf(0f, 0f, 1f, 0.8f)
    private val grey = floatArrayOf(0.5f, 0.5f, 0.5f, 0.8f)

    @Test
    fun fillsItsCellsWithADifferentEmojiEach() {
        assertEquals(EmojiAtlas.SIDE * EmojiAtlas.SIDE, EmojiAtlas.EMOJI.size)
        assertEquals(EmojiAtlas.EMOJI.size, EmojiAtlas.EMOJI.toSet().size)
    }

    @Test
    fun namesTheThreeClosestEmojiTheClosestFirst() {
        // The Swift test pins the same numbers.
        val colours = listOf(red, green, blue, grey)
        assertArrayEquals(intArrayOf(0, 3, 2), EmojiAtlas.closest(0.9f, 0.1f, 0.1f, colours))
        assertArrayEquals(intArrayOf(3, 2, 0), EmojiAtlas.closest(0.4f, 0.4f, 0.5f, colours))
    }

    @Test
    fun neverNamesAnEmojiThatHardlyCoversItsCell() {
        val specks = floatArrayOf(1f, 0f, 0f, 0.3f)
        assertArrayEquals(intArrayOf(1, 2, 3), EmojiAtlas.closest(1f, 0f, 0f, listOf(specks, red, grey, blue)))
    }

    @Test
    fun theTableRunsRedAcrossGreenDownAndBlueInSquares() {
        val table = EmojiAtlas.tableOf(listOf(red, green, blue, grey))
        fun closestAt(r: Int, g: Int, b: Int) = table[g * 256 + b * 16 + r] shr 16 and 0xFF

        assertEquals(4096, table.size)
        assertEquals(0, closestAt(15, 0, 0))
        assertEquals(1, closestAt(0, 15, 0))
        assertEquals(2, closestAt(0, 0, 15))
        assertEquals(3, closestAt(8, 8, 8))
        assertEquals("opaque", 0xFF, table[0] ushr 24)
    }
}
