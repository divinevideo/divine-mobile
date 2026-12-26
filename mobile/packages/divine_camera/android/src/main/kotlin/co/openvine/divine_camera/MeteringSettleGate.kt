package co.openvine.divine_camera

/**
 * Decides when a freshly bound camera has metered its scene, so the held
 * exposure and white balance locks can be written. A lock written before
 * then holds the values the session started with, not the scene's.
 *
 * One bind at a time: [bind] starts a new one, a frame of another camera
 * never counts toward it, and a ticket issued for an earlier bind never
 * settles it. Every call takes the same lock, so a bind is never seen half
 * reset: binds and settles run on the main thread, frames on the Camera2
 * capture thread.
 *
 * @param minFrames frames a bind skips before its metering counts, since
 *   results of the previous session can still arrive.
 * @param maxFrames frames after which a bind settles anyway: a flickering
 *   scene may never report converged.
 */
internal class MeteringSettleGate(
    private val minFrames: Int,
    private val maxFrames: Int,
) {
    private var generation = 0
    private var cameraId: String? = null
    private var frames = 0
    private var settled = true
    private var ticketIssued = false

    /** Whether the bound camera has metered; true before the first bind. */
    val isSettled: Boolean
        @Synchronized get() = settled

    /** Starts a bind of [cameraId]; its locks wait until it settles. */
    @Synchronized
    fun bind(cameraId: String?) {
        generation++
        this.cameraId = cameraId
        frames = 0
        settled = false
        ticketIssued = false
    }

    /**
     * Counts a frame of [frameCameraId], with [converged] telling whether its
     * auto exposure and white balance had settled. Returns a ticket for
     * [settle] once the bound camera has metered (or after [maxFrames]), and
     * null otherwise or once a ticket is out.
     */
    @Synchronized
    fun onFrame(frameCameraId: String?, converged: Boolean): Int? {
        if (settled || ticketIssued) return null
        if (cameraId != null && frameCameraId != null && frameCameraId != cameraId) return null
        frames++
        if (frames < minFrames) return null
        if (!converged && frames < maxFrames) return null
        ticketIssued = true
        return generation
    }

    /**
     * Settles the bind [ticket] was issued for. Returns false when a newer
     * bind has replaced it, or it has settled already.
     */
    @Synchronized
    fun settle(ticket: Int): Boolean {
        if (ticket != generation || settled) return false
        settled = true
        return true
    }
}
