package co.openvine.app.videoeffects

import kotlin.math.ceil
import kotlin.math.floor
import kotlin.math.max
import kotlin.math.min

/**
 * When the fireworks' rockets rise and burst, as the particles shader reads
 * them from `uBursts0` to `uBursts5`: up to [SLOTS] bursts at a time, each as
 * how many seconds of its own have passed since it burst, negative while its
 * rocket still rises, and the seed that places and colours it.
 *
 * All through, rockets go up every [gapOf] seconds, a little early or late by
 * [burstTime], never closer than 0.38 s to the launch before: no more than
 * three bursts a second, at any speed. A burst's own time runs `speed` times
 * as fast as real time. On the beat, rockets go up on each beat, and a burst's
 * own time runs at least as fast as real time.
 *
 * Each launch sends up [rocketsOf] rockets together, more the higher the
 * intensity, one to three: they burst at the same moment, so a salvo is one
 * flash, not several. The extra rockets get seeds of their own, [SALVO_STEP]
 * apart from the launch's, which places and colours them elsewhere: kept
 * that close, the seeds stay small, as the GPU's sine needs them to. Where the
 * launches crowd, as on a fast beat, a salvo is cut to its share of the
 * [SLOTS]; the beats come at least a quarter of a second apart (the Dart
 * side's `fireworksMinimumBeatGap`), so every rocket in the air is drawn until
 * it has faded.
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
    const val SLOTS = 12

    /** The age of an empty slot, which draws nothing. */
    const val UNUSED = -1000f

    /** How far apart the seeds of the rockets of one salvo are, short of the next launch's. */
    const val SALVO_STEP = 0.25

    /** How many rockets a launch sends up at most. */
    private const val MAX_SALVO = 3

    /** How early or late each burst lands, in steps of 0.15 gaps, by its number. */
    private val JITTER = doubleArrayOf(0.4, -0.7, 0.9, -0.2, 0.6, -1.0, 0.1)

    /** Seconds between launches at [speed] while they do not follow the beat. */
    fun gapOf(speed: Double): Double = max(0.8 / speed, 0.5)

    /** When the [k]th launch bursts at [speed] all through, in seconds into the effect. */
    fun burstTime(k: Int, speed: Double): Double =
        (k + 0.5 + 0.15 * JITTER[k % JITTER.size]) * gapOf(speed)

    /**
     * How many rockets the [k]th launch sends up at [intensity], 0 to 1: one
     * to three, on average one and twice the intensity, spread evenly over the
     * launches by the golden ratio.
     */
    fun rocketsOf(k: Int, intensity: Double): Int {
        val spread = (k * 0.6180339887) % 1.0
        val extra = floor(2 * intensity.coerceIn(0.0, 1.0) + spread).toInt()
        return 1 + min(extra, MAX_SALVO - 1)
    }

    /**
     * The bursts showing [seconds] into the effect at [speed] and [intensity]:
     * [SLOTS] pairs of age and seed, the youngest first, and [UNUSED] ages in
     * the slots left over. Rockets go up on [beatsUs], microseconds into the
     * effect, when they are given, and every [gapOf] seconds otherwise. None
     * go up at no intensity.
     */
    fun at(seconds: Double, speed: Double, intensity: Double, beatsUs: LongArray?): FloatArray {
        val slots = FloatArray(SLOTS * 2) { if (it % 2 == 0) UNUSED else 0f }
        if (intensity <= 0.0) return slots
        val pace = if (beatsUs == null) speed else max(speed, 1.0)
        // How long, in real time, a launch shows: from its rockets rising to
        // its sparks fading.
        val showing = (ROCKET_RISE + BURST_LIFE) / pace
        // The launches that show now, and those close enough to crowd them.
        val from = seconds - BURST_LIFE / pace - showing
        val to = seconds + ROCKET_RISE / pace + showing
        val launches = ArrayList<Pair<Double, Int>>()
        if (beatsUs == null) {
            val gap = gapOf(speed)
            val first = max(0, floor(from / gap).toInt() - 1)
            val last = ceil(to / gap).toInt() + 1
            for (k in first..last) launches.add(burstTime(k, speed) to k)
        } else {
            beatsUs.forEachIndexed { index, us ->
                val time = us / 1_000_000.0
                if (time in from..to) launches.add(time to index)
            }
            launches.sortBy { it.first }
        }
        val times = launches.map { it.first }
        val bursts = ArrayList<Pair<Double, Double>>()
        launches.forEachIndexed { i, (time, k) ->
            val share = max(1, SLOTS / crowdAt(times, i, showing))
            val rockets = min(rocketsOf(k, intensity), share)
            val age = (seconds - time) * pace
            if (age >= -ROCKET_RISE && age < BURST_LIFE) {
                for (j in 0 until rockets) bursts.add(age to k + j * SALVO_STEP)
            }
        }
        bursts
            .sortedBy { (age, _) -> age }
            .take(SLOTS)
            .forEachIndexed { slot, (age, seed) ->
                slots[2 * slot] = age.toFloat()
                slots[2 * slot + 1] = seed.toFloat()
            }
        return slots
    }

    /**
     * The most launches of [times], sorted, that can show at once with the
     * [i]th: those within [showing] seconds of each other, counted from each
     * launch at most that long before it. Counting both ends in errs towards
     * more, which only ever cuts a salvo shorter.
     */
    private fun crowdAt(times: List<Double>, i: Int, showing: Double): Int {
        var most = 1
        var j = i
        while (j >= 0 && times[j] >= times[i] - showing) {
            var m = j
            while (m < times.size && times[m] <= times[j] + showing) m++
            most = max(most, m - j)
            j--
        }
        return most
    }
}
