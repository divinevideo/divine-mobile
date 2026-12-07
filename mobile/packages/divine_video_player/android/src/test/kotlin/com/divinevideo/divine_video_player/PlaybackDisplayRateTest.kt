package com.divinevideo.divine_video_player

import android.os.Handler
import android.view.MotionEvent
import io.mockk.every
import io.mockk.mockk
import io.mockk.slot
import io.mockk.verify
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test

/**
 * Pins when the display is asked for 60 Hz (#11765): only while a player
 * plays and no finger is on the screen or has just lifted.
 */
class PlaybackDisplayRateTest {

    private class FakeTarget : DisplayRateTarget {
        var onTouch: ((Int) -> Unit)? = null
        var onSurfaceCreated: (() -> Unit)? = null
        var hasSurface = true
        var stopped = false
        val declarations = mutableListOf<Boolean>()

        override fun start(onTouch: (Int) -> Unit, onSurfaceCreated: () -> Unit) {
            this.onTouch = onTouch
            this.onSurfaceCreated = onSurfaceCreated
        }

        override fun stop() {
            stopped = true
        }

        override fun declare(passivePlayback: Boolean): Boolean {
            if (!hasSurface) return false
            declarations += passivePlayback
            return true
        }
    }

    private lateinit var handler: Handler
    private lateinit var target: FakeTarget
    private lateinit var displayRate: PlaybackDisplayRate
    private val holdEnd = slot<Runnable>()

    @Before
    fun setUp() {
        handler = mockk(relaxed = true)
        every {
            handler.postDelayed(capture(holdEnd), PlaybackDisplayRate.TOUCH_RELEASE_HOLD_MS)
        } returns true
        target = FakeTarget()
        displayRate = PlaybackDisplayRate(handler)
        displayRate.attach(target)
    }

    private fun touch(vararg actions: Int) = actions.forEach { target.onTouch!!(it) }

    @Test
    fun `declares while a player plays and clears when it stops`() {
        displayRate.setPlaying(1, true)
        assertTrue(displayRate.isDeclared)

        displayRate.setPlaying(1, false)

        assertFalse(displayRate.isDeclared)
        assertEquals(listOf(true, false), target.declarations)
    }

    @Test
    fun `stays declared until the last playing player stops`() {
        displayRate.setPlaying(1, true)
        displayRate.setPlaying(2, true)
        displayRate.setPlaying(1, false)
        assertTrue(displayRate.isDeclared)

        displayRate.setPlaying(2, false)

        assertFalse(displayRate.isDeclared)
        assertEquals(listOf(true, false), target.declarations)
    }

    @Test
    fun `a stop from a player that was not playing changes nothing`() {
        displayRate.setPlaying(1, true)
        displayRate.setPlaying(2, false)

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true), target.declarations)
    }

    @Test
    fun `a touch clears the declaration until the hold after the finger lifts ends`() {
        displayRate.setPlaying(1, true)

        touch(MotionEvent.ACTION_DOWN)
        assertFalse(displayRate.isDeclared)
        touch(MotionEvent.ACTION_MOVE, MotionEvent.ACTION_UP)
        assertFalse(displayRate.isDeclared)

        holdEnd.captured.run()

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true, false, true), target.declarations)
    }

    @Test
    fun `a new touch during the hold cancels the hold`() {
        displayRate.setPlaying(1, true)
        touch(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)
        val firstHold = holdEnd.captured

        touch(MotionEvent.ACTION_DOWN)

        verify { handler.removeCallbacks(firstHold) }
        assertFalse(displayRate.isDeclared)
    }

    @Test
    fun `a gesture first seen mid-move still counts as a touch`() {
        displayRate.setPlaying(1, true)

        touch(MotionEvent.ACTION_MOVE)

        assertFalse(displayRate.isDeclared)
    }

    @Test
    fun `a lifted finger whose touch went unseen still holds the full rate`() {
        displayRate.setPlaying(1, true)
        assertTrue(displayRate.isDeclared)

        touch(MotionEvent.ACTION_UP)
        assertFalse(displayRate.isDeclared)

        holdEnd.captured.run()

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true, false, true), target.declarations)
    }

    @Test
    fun `a cancelled gesture ends the touch like a lifted finger`() {
        displayRate.setPlaying(1, true)
        touch(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_CANCEL)

        holdEnd.captured.run()

        assertTrue(displayRate.isDeclared)
    }

    @Test
    fun `playback that starts while a finger is down waits for the hold`() {
        touch(MotionEvent.ACTION_DOWN)
        displayRate.setPlaying(1, true)
        assertFalse(displayRate.isDeclared)

        touch(MotionEvent.ACTION_UP)
        holdEnd.captured.run()

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true), target.declarations)
    }

    @Test
    fun `a declaration without a surface is made once the surface is created`() {
        target.hasSurface = false
        displayRate.setPlaying(1, true)
        assertFalse(displayRate.isDeclared)

        target.hasSurface = true
        target.onSurfaceCreated!!()

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true), target.declarations)
    }

    @Test
    fun `a recreated surface gets the declaration again`() {
        displayRate.setPlaying(1, true)

        target.onSurfaceCreated!!()

        assertTrue(displayRate.isDeclared)
        assertEquals(listOf(true, true), target.declarations)
    }

    @Test
    fun `detach clears the declaration, cancels the hold and stops the target`() {
        displayRate.setPlaying(1, true)
        touch(MotionEvent.ACTION_DOWN, MotionEvent.ACTION_UP)
        val hold = holdEnd.captured
        hold.run()
        assertTrue(displayRate.isDeclared)

        displayRate.detach()

        assertFalse(displayRate.isDeclared)
        assertTrue(target.stopped)
        assertEquals(false, target.declarations.last())
        verify { handler.removeCallbacks(hold) }
    }

    @Test
    fun `a new target is declared on at once when a player is already playing`() {
        displayRate.setPlaying(1, true)
        val next = FakeTarget()

        displayRate.attach(next)

        assertTrue(target.stopped)
        assertEquals(false, target.declarations.last())
        assertEquals(listOf(true), next.declarations)
    }
}
