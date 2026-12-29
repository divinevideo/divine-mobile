// ABOUTME: Samples the main thread's call stack while it is blocked.
// ABOUTME: Dart logs the samples with the hang they belong to (AppHangMonitor).

package co.openvine.app

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

/**
 * Posts to the main thread and samples its stack while the post goes unanswered.
 *
 * The stack holds Java and Kotlin frames only. A hang in Dart code shows the
 * Flutter call that entered it, not the Dart function.
 */
internal class MainThreadWatchdog(
    private val postToMain: (Runnable) -> Boolean,
    private val mainStack: () -> Array<StackTraceElement>,
    private val nowMs: () -> Long,
) {
    private class Sample(val takenAtMs: Long, val frames: List<String>)

    private val lock = Any()
    private var postedAtMs: Long? = null
    private var postGeneration = 0L
    private var sampledPostMs: Long? = null
    private var samples = mutableListOf<Sample>()

    /** Runs every [INTERVAL_MS] on a background thread. */
    fun poll() {
        val (postedAt, isFull, observedGeneration) = synchronized(lock) {
            val posted = postedAtMs
            val full = posted != null && sampledPostMs == posted && samples.size >= MAXIMUM_SAMPLES
            Triple(posted, full, postGeneration)
        }
        if (postedAt == null) {
            val now = nowMs()
            val generation = synchronized(lock) {
                // shutdownNow does not wait for a running poll. A reset or
                // a resumed poll may have won while we read the clock.
                if (postGeneration != observedGeneration) return
                postedAtMs = now
                ++postGeneration
            }
            val ping = Runnable {
                synchronized(lock) {
                    if (postGeneration == generation) postedAtMs = null
                }
            }
            if (!postToMain(ping)) {
                synchronized(lock) {
                    if (postGeneration == generation) postedAtMs = null
                }
            }
            return
        }
        // Calling mainStack() suspends the main thread in ART to walk its stack.
        // Stop capturing once the hang has reached MAXIMUM_SAMPLES (matching iOS).
        if (isFull || nowMs() - postedAt < INTERVAL_MS) return
        val sample = Sample(nowMs(), mainStack().take(MAXIMUM_FRAMES).map { it.toString() })
        synchronized(lock) {
            if (postGeneration != observedGeneration || postedAtMs != postedAt) return
            if (sampledPostMs != postedAt) {
                sampledPostMs = postedAt
                samples = mutableListOf()
            }
            if (samples.size < MAXIMUM_SAMPLES) samples.add(sample)
        }
    }

    /** Clears an unanswered ping when watching stops, so resuming starts fresh. */
    fun reset() {
        synchronized(lock) {
            postedAtMs = null
            postGeneration++
        }
    }

    /** Returns the latest hang's samples, oldest first, and forgets them. */
    fun take(): List<Map<String, Any>> {
        val taken = synchronized(lock) { samples.also { samples = mutableListOf() } }
        val now = nowMs()
        return taken.map { mapOf("age_ms" to now - it.takenAtMs, "frames" to it.frames) }
    }

    companion object {
        const val INTERVAL_MS = 500L

        /** Ten seconds' worth. The first samples of a longer hang are kept. */
        const val MAXIMUM_SAMPLES = 20

        /** Dart knows this limit too: `MainThreadSample.maximumFrames`. */
        const val MAXIMUM_FRAMES = 1024
    }
}

/** Lets Dart start and stop a [MainThreadWatchdog] and take its samples. */
class MainThreadWatchdogPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private val main = Handler(Looper.getMainLooper())
    private val watchdog = MainThreadWatchdog(
        postToMain = { main.post(it) },
        mainStack = { Looper.getMainLooper().thread.stackTrace },
        nowMs = { SystemClock.uptimeMillis() },
    )
    private var channel: MethodChannel? = null
    private var poller: ScheduledExecutorService? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "org.openvine/main_thread_stacks").also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        stop()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                start()
                result.success(null)
            }
            "stop" -> {
                stop()
                result.success(null)
            }
            "take" -> result.success(watchdog.take())
            else -> result.notImplemented()
        }
    }

    private fun start() {
        if (poller != null) return
        poller = Executors.newSingleThreadScheduledExecutor { Thread(it, "main-thread-watchdog") }.also {
            it.scheduleWithFixedDelay(
                watchdog::poll,
                MainThreadWatchdog.INTERVAL_MS,
                MainThreadWatchdog.INTERVAL_MS,
                TimeUnit.MILLISECONDS,
            )
        }
    }

    private fun stop() {
        poller?.shutdownNow()
        poller = null
        watchdog.reset()
    }
}
