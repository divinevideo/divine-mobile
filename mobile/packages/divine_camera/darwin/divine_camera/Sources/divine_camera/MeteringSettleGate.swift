// ABOUTME: Decides when a freshly configured camera has metered its scene
// ABOUTME: Held exposure, focus and white balance locks wait until it has

import Foundation

/// Decides when a freshly configured camera has metered its scene, so the
/// held exposure, focus and white balance locks can be set. A lock set before
/// then holds the values the device started with, not the scene's.
///
/// One device at a time: `bind(deviceID:)` starts a new one, a frame of
/// another device never counts toward it, and a ticket issued for an earlier
/// bind never settles it. Every call takes the same lock, so a bind is never
/// seen half reset: binds and settles run on the session queue, frames on
/// the video output queue.
public final class MeteringSettleGate {
    private let lock = NSLock()
    private let minFrames: Int
    private let maxFrames: Int
    private var generation = 0
    private var deviceID: String?
    private var frames = 0
    private var settled = true
    private var ticketIssued = false

    /// - Parameters:
    ///   - minFrames: frames a bind skips before its metering counts, since
    ///     the previous device's frames can still arrive.
    ///   - maxFrames: frames after which a bind settles anyway: a flickering
    ///     scene may never stop adjusting.
    public init(minFrames: Int, maxFrames: Int) {
        self.minFrames = minFrames
        self.maxFrames = maxFrames
    }

    /// Whether the configured device has metered; true before the first bind.
    public var isSettled: Bool {
        lock.lock()
        defer { lock.unlock() }
        return settled
    }

    /// Starts a bind of the device with `deviceID`; its locks wait until it
    /// settles.
    public func bind(deviceID: String?) {
        lock.lock()
        defer { lock.unlock() }
        generation += 1
        self.deviceID = deviceID
        frames = 0
        settled = false
        ticketIssued = false
    }

    /// Counts a frame of the device with `deviceID`, with `isAdjusting`
    /// telling whether that device was still adjusting. Returns a ticket for
    /// `settle(_:)` once the bound device has metered (or after `maxFrames`),
    /// and nil otherwise or once a ticket is out.
    public func onFrame(deviceID frameDeviceID: String?, isAdjusting: Bool) -> Int? {
        lock.lock()
        defer { lock.unlock() }
        if settled || ticketIssued { return nil }
        if let deviceID, let frameDeviceID, frameDeviceID != deviceID { return nil }
        frames += 1
        if frames < minFrames { return nil }
        if isAdjusting, frames < maxFrames { return nil }
        ticketIssued = true
        return generation
    }

    /// Settles the bind `ticket` was issued for. Returns false when a newer
    /// bind has replaced it, or it has settled already.
    public func settle(_ ticket: Int) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        if ticket != generation || settled { return false }
        settled = true
        return true
    }
}
