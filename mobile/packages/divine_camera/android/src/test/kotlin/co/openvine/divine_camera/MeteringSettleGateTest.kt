package co.openvine.divine_camera

import org.junit.Test
import kotlin.test.assertFalse
import kotlin.test.assertNotNull
import kotlin.test.assertNull
import kotlin.test.assertTrue

/*
 * The held exposure and white balance locks wait until a newly bound camera
 * has metered. A frame of the previous camera arriving during a rapid rebind
 * must never settle the new one, or its locks would hold the values its
 * session started with (#11722).
 */
internal class MeteringSettleGateTest {
    private val gate = MeteringSettleGate(minFrames = 3, maxFrames = 60)

    /** Feeds [count] frames and returns the last frame's ticket. */
    private fun frames(count: Int, cameraId: String = "0", converged: Boolean = true): Int? {
        var ticket: Int? = null
        repeat(count) { ticket = gate.onFrame(cameraId, converged) ?: ticket }
        return ticket
    }

    @Test
    fun beforeAnyBind_isSettled() {
        assertTrue(gate.isSettled)
    }

    @Test
    fun convergedFrames_settleTheBindOnceTheFirstFramesPassed() {
        gate.bind("0")

        assertNull(frames(2))
        val ticket = assertNotNull(frames(1))

        assertTrue(gate.settle(ticket))
        assertTrue(gate.isSettled)
    }

    @Test
    fun unconvergedFrames_settleOnlyAfterTheMaximum() {
        gate.bind("0")

        assertNull(frames(59, converged = false))

        assertNotNull(frames(1, converged = false))
    }

    @Test
    fun aTicketIsIssuedOncePerBind() {
        gate.bind("0")
        assertNotNull(frames(3))

        assertNull(frames(5))
    }

    @Test
    fun framesOfAnotherCamera_doNotCount() {
        gate.bind("2")

        assertNull(frames(10, cameraId = "0"))
        assertFalse(gate.isSettled)
    }

    @Test
    fun aTicketForAnEarlierBind_doesNotSettleARapidRebind() {
        gate.bind("0")
        val oldTicket = assertNotNull(frames(3))

        gate.bind("2")

        assertFalse(gate.settle(oldTicket))
        assertFalse(gate.isSettled)
    }

    @Test
    fun aLateFrameOfThePreviousCamera_doesNotAdvanceTheNewBind() {
        gate.bind("0")
        frames(2)
        gate.bind("2")

        // The old camera's converged frames keep arriving after the rebind.
        assertNull(frames(5, cameraId = "0"))

        assertNull(frames(2, cameraId = "2"))
        val ticket = assertNotNull(frames(1, cameraId = "2"))
        assertTrue(gate.settle(ticket))
    }

    @Test
    fun aRebindOfTheSameCamera_startsCountingAgain() {
        gate.bind("0")
        frames(2)
        gate.bind("0")

        assertNull(frames(2))
        assertNotNull(frames(1))
    }

    @Test
    fun settlingTwice_isRefused() {
        gate.bind("0")
        val ticket = assertNotNull(frames(3))

        assertTrue(gate.settle(ticket))
        assertFalse(gate.settle(ticket))
        assertTrue(gate.isSettled)
    }
}
