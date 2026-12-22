package co.openvine.app

import org.junit.Assert.assertEquals
import org.junit.Test

/** Temporary: proves that a failing test turns Mobile CI red. Reverted in the next commit. */
class MobileCiGateProofTest {
    @Test
    fun failsOnPurpose() {
        assertEquals("expected", "actual")
    }
}
