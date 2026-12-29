// ABOUTME: Verifies when the main-thread watchdog samples and what it hands over.
package co.openvine.app

import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class MainThreadWatchdogTest {
    private var now = 0L
    private var beforeClockReturns: (() -> Unit)? = null
    private val posted = ArrayDeque<Runnable>()
    private var acceptPosts = true
    private var stackReads = 0
    private var stack = arrayOf(StackTraceElement("co.openvine.app.Slow", "work", "Slow.kt", 7))
    private val watchdog = MainThreadWatchdog(
        postToMain = {
            if (!acceptPosts) {
                false
            } else {
                posted.add(it)
                true
            }
        },
        mainStack = {
            stackReads++
            stack
        },
        nowMs = { now.also { beforeClockReturns?.invoke() } },
    )

    private fun pollAt(ms: Long) {
        now = ms
        watchdog.poll()
    }

    @Test
    fun `takes no samples while the main thread answers`() {
        for (ms in 0L..2_000L step 500) {
            pollAt(ms)
            posted.removeFirstOrNull()?.run()
        }
        assertTrue(watchdog.take().isEmpty())
    }

    @Test
    fun `samples a blocked main thread and hands each sample over once`() {
        pollAt(0)
        pollAt(500)
        pollAt(1_000)
        now = 1_200

        val samples = watchdog.take()

        assertEquals(listOf(700L, 200L), samples.map { it["age_ms"] })
        assertEquals(listOf("co.openvine.app.Slow.work(Slow.kt:7)"), samples.first()["frames"])
        assertTrue(watchdog.take().isEmpty())
    }

    @Test
    fun `a new hang replaces samples nobody took`() {
        pollAt(0)
        pollAt(500)
        posted.removeFirst().run()
        pollAt(1_000)
        pollAt(1_500)

        assertEquals(listOf(0L), watchdog.take().map { it["age_ms"] })
    }

    @Test
    fun `stops reading the main thread stack at the sample limit`() {
        for (poll in 0L..100L) pollAt(poll * MainThreadWatchdog.INTERVAL_MS)

        assertEquals(MainThreadWatchdog.MAXIMUM_SAMPLES, stackReads)
        assertEquals(MainThreadWatchdog.MAXIMUM_SAMPLES, watchdog.take().size)
    }

    @Test
    fun `reset clears an unanswered ping so resuming starts a fresh probe`() {
        pollAt(0)
        watchdog.reset()

        // Resuming long after backgrounding must post a fresh ping rather than
        // immediately suspending the main thread to capture a stale stack.
        pollAt(60_000)
        assertEquals(0, stackReads)
        assertTrue(watchdog.take().isEmpty())
        assertEquals(2, posted.size)

        // Running the stale ping from before reset must not clear the new ping.
        posted.removeFirst().run()
        pollAt(60_500)
        assertEquals(1, stackReads)
        assertEquals(1, watchdog.take().size)
    }

    @Test
    fun `a poll interrupted by reset cannot leave a stale ping on resume`() {
        // Stop after the poll found no ping but before it publishes one.
        beforeClockReturns = { watchdog.reset() }
        pollAt(0)
        beforeClockReturns = null

        pollAt(60_000)
        assertEquals(0, stackReads)
        assertEquals(1, posted.size)
        pollAt(60_500)
        assertEquals(1, stackReads)
    }

    @Test
    fun `rejected post does not leave the watchdog stuck sampling`() {
        acceptPosts = false
        pollAt(0)
        pollAt(1_000)

        assertEquals(0, stackReads)
        assertTrue(watchdog.take().isEmpty())
    }
}
