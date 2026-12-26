// ABOUTME: Keeps the manual ISO and shutter the user chose across lens changes
// ABOUTME: Each camera runs them within its own ranges and Dart sees what runs

import CoreMedia
import Foundation

/// The ISO and exposure duration manual exposure holds.
public struct ManualExposure: Equatable {
    public let iso: Float
    public let duration: CMTime

    public init(iso: Float, duration: CMTime) {
        self.iso = iso
        self.duration = duration
    }

    public static func == (lhs: ManualExposure, rhs: ManualExposure) -> Bool {
        lhs.iso == rhs.iso && CMTimeCompare(lhs.duration, rhs.duration) == 0
    }
}

/// The ISO and exposure duration ranges of one camera format.
public struct ManualExposureRanges {
    public let minISO: Float
    public let maxISO: Float
    public let minDuration: CMTime
    /// The longest exposure manual mode allows on the format.
    public let maxDuration: CMTime

    public init(minISO: Float, maxISO: Float, minDuration: CMTime, maxDuration: CMTime) {
        self.minISO = minISO
        self.maxISO = maxISO
        self.minDuration = minDuration
        self.maxDuration = maxDuration
    }

    /// [exposure] within these ranges. Values outside them raise an
    /// exception in `setExposureModeCustom`.
    public func clamp(_ exposure: ManualExposure) -> ManualExposure {
        let shortest = CMTimeMinimum(minDuration, maxDuration)
        return ManualExposure(
            iso: min(max(exposure.iso, minISO), maxISO),
            duration: exposure.duration.isNumeric
                ? CMTimeMinimum(CMTimeMaximum(exposure.duration, shortest), maxDuration)
                : maxDuration
        )
    }
}

/// The manual exposure the user chose, kept across lens changes. Each camera
/// runs it within its own ranges and Dart is shown what the bound camera
/// runs, so a lens that reaches the chosen values runs them again.
public struct ManualExposureSetting {
    /// The exposure the user chose, or nil for auto exposure.
    public private(set) var chosen: ManualExposure?

    public init() {}

    /// What a camera with [ranges] runs, or nil for auto exposure. Nil
    /// [ranges] is a camera without custom exposure.
    public func applied(on ranges: ManualExposureRanges?) -> ManualExposure? {
        guard let chosen, let ranges else { return nil }
        return ranges.clamp(chosen)
    }

    /// What Dart is shown on a camera with [ranges]: what it runs, or the
    /// choice on a camera that runs auto exposure.
    public func shown(on ranges: ManualExposureRanges?) -> ManualExposure? {
        applied(on: ranges) ?? chosen
    }

    /// Takes [request] from Dart on a camera with [ranges], its missing
    /// values from [metered]; a nil [request] returns to auto exposure. Dart
    /// writes every picture setting back with each change, so a request that
    /// repeats what it was shown keeps the choice.
    public mutating func write(
        _ request: [String: Any]?,
        ranges: ManualExposureRanges?,
        metered: ManualExposure
    ) {
        if let request, let shown = shown(on: ranges), Self.repeats(request, shown) {
            return
        }
        guard let request, let ranges else {
            chosen = nil
            return
        }
        let iso = Self.number(request["iso"]).map(Float.init) ?? metered.iso
        let duration = Self.number(request["exposureDurationUs"]).map {
            CMTime(value: CMTimeValue($0.rounded()), timescale: 1_000_000)
        } ?? metered.duration
        chosen = ranges.clamp(ManualExposure(iso: iso, duration: duration))
    }

    /// Returns to auto exposure.
    public mutating func clear() {
        chosen = nil
    }

    /// [exposure] as Dart carries it: the ISO and whole microseconds.
    public static func map(of exposure: ManualExposure) -> [String: Any] {
        [
            "iso": Double(exposure.iso),
            "exposureDurationUs": microseconds(exposure.duration),
        ]
    }

    /// A duration in whole microseconds, as Dart carries it. Rounding a
    /// lower bound up keeps it inside the range when it comes back.
    public static func microseconds(_ time: CMTime, roundingUp: Bool = false) -> Int {
        let us = CMTimeGetSeconds(time) * 1_000_000
        guard us.isFinite else { return 0 }
        return Int(roundingUp ? us.rounded(.up) : us.rounded(.down))
    }

    private static func repeats(_ request: [String: Any], _ shown: ManualExposure) -> Bool {
        number(request["iso"]).map(Float.init) == shown.iso &&
            number(request["exposureDurationUs"]).map { Int($0.rounded()) } ==
            microseconds(shown.duration)
    }

    private static func number(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue
    }
}

/// The manual focus position the user chose, kept across lens changes.
public enum ManualFocusPosition {
    /// [chosen] when Dart's manual focus [request] repeats it, else nil. Dart
    /// writes the position back with every other change, so a lens that
    /// cannot hold one keeps it for a lens that can.
    public static func repeated(in request: [String: Any], chosen: Float?) -> Float? {
        guard let chosen,
              let position = (request["position"] as? NSNumber)?.doubleValue,
              Float(position) == chosen else { return nil }
        return chosen
    }
}
