package co.openvine.app.videoeffects

import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max

/**
 * When the fireworks' rockets rise and burst, as the particles shader reads
 * them from `uBursts0` to `uBursts3`: up to [SLOTS] bursts at a time, each as
 * how many seconds of its own have passed since it burst, negative while its
 * rocket still rises, and the seed that places and colours it.
 *
 * All through, a rocket bursts every [gapOf] seconds, a little early or late
 * by [burstTime], never closer than 0.38 s to the one before: no more than
 * three bursts a second, at any speed. A burst's own time runs `speed` times
 * as fast as real time. On the beat, a rocket bursts on each beat, which the
 * Dart editor keeps a third of a second apart, and a burst's own time runs at
 * least as fast as real time, so no more than [SLOTS] show at once.
 *
 * The Swift `FireworksShow` follows the same schedule, so the preview and the
 * export burst alike on Android, iOS and macOS.
 */
object FireworksShow {
    /** Seconds of its own a rocket rises before it bursts: the shader's `kRocketRise`. */
    const val ROCKET_RISE = 0.7

    /** Seconds of its own a burst lasts: the shader's `kBurstLife`. */
    const val BURST_LIFE = 1.8

    /** How many bursts the shader draws at once. */
    const val SLOTS = 8

    /** The age of an empty slot, which draws nothing. */
    const val UNUSED = -1000f

    /** How early or late each burst lands, in steps of 0.15 gaps, by its number. */
    private val JITTER = doubleArrayOf(0.4, -0.7, 0.9, -0.2, 0.6, -1.0, 0.1)

    /** Seconds between bursts at [speed] while they do not follow the beat. */
    fun gapOf(speed: Double): Double = max(0.8 / speed, 0.5)

    /** When the [k]th burst bursts at [speed] all through, in seconds into the effect. */
    fun burstTime(k: Int, speed: Double): Double =
        (k + 0.5 + 0.15 * JITTER[k % JITTER.size]) * gapOf(speed)

    /**
     * The bursts showing [seconds] into the effect at [speed]: [SLOTS] pairs of
     * age and seed, the youngest first, and [UNUSED] ages in the slots left
     * over. They burst on [beatsUs], microseconds into the effect, when they
     * are given, and every [gapOf] seconds otherwise.
     */
    fun at(seconds: Double, speed: Double, beatsUs: LongArray?): FloatArray {
        val pace = if (beatsUs == null) speed else max(speed, 1.0)
        val bursts = ArrayList<Pair<Double, Int>>()
        if (beatsUs == null) {
            val gap = gapOf(speed)
            val first = max(0, floor((seconds - BURST_LIFE / pace) / gap).toInt() - 1)
            val last = ceil((seconds + ROCKET_RISE / pace) / gap).toInt() + 1
            for (k in first..last) bursts.add(burstTime(k, speed) to k)
        } else {
            beatsUs.forEachIndexed { index, us -> bursts.add(us / 1_000_000.0 to index) }
        }
        val slots = FloatArray(SLOTS * 2) { if (it % 2 == 0) UNUSED else 0f }
        bursts
            .map { (time, seed) -> (seconds - time) * pace to seed }
            .filter { (age, _) -> age >= -ROCKET_RISE && age < BURST_LIFE }
            .sortedBy { (age, _) -> age }
            .take(SLOTS)
            .forEachIndexed { slot, (age, seed) ->
                slots[2 * slot] = age.toFloat()
                slots[2 * slot + 1] = seed.toFloat()
            }
        return slots
    }
}
