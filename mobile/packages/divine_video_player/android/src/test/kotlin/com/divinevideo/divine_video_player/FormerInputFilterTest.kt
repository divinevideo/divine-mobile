package com.divinevideo.divine_video_player

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Pins which frames the frame-effect stage draws around a switch of its input:
 * all but the one a former input still had on its way.
 */
class FormerInputFilterTest {
    // Every input hands over all its frames in the same texture object.
    private val firstClip = Any()
    private val secondClip = Any()
    private val filter = FormerInputFilter()

    @Test
    fun `turns away the frame the former input still had on its way`() {
        filter.onInputSwitched()
        assertTrue(filter.accepts(firstClip))

        filter.onInputSwitched()

        assertFalse(filter.accepts(firstClip))
        assertTrue(filter.accepts(secondClip))
        assertTrue(filter.accepts(secondClip))
    }

    @Test
    fun `draws every frame when the former input had none on its way`() {
        filter.onInputSwitched()
        assertTrue(filter.accepts(firstClip))
        assertTrue(filter.accepts(firstClip))

        filter.onInputSwitched()

        assertTrue(filter.accepts(secondClip))
        assertTrue(filter.accepts(secondClip))
    }

    @Test
    fun `loses one frame at most to an input that stays the same`() {
        assertTrue(filter.accepts(firstClip))

        filter.onInputSwitched()

        assertEquals(
            listOf(false, true, true),
            List(3) { filter.accepts(firstClip) },
        )
    }

    @Test
    fun `draws the first frame after a flush, which drops what was on its way`() {
        assertTrue(filter.accepts(firstClip))
        filter.onInputSwitched()

        filter.clear()

        assertTrue(filter.accepts(firstClip))
    }
}
