import AVFoundation

/// Looks for loud sound cut to silence on the assembled timeline, after
/// empty edits and track-end trims. A blind fade would notch a split take.
enum SeriesAudioJoins {
    private static let rate: CMTimeScale = 48_000
    private static let window = CMTime(value: 240, timescale: rate) // 5 ms per side

    /// Indices of outgoing episodes. Run off the main actor, one short
    /// read at a time. A failed or incomplete read leaves that join alone.
    static func fadeOuts(in asset: AVAsset, durations: [CMTime]) async -> Set<Int> {
        guard durations.count > 1,
            let tracks = try? await asset.loadTracks(withMediaType: .audio), !tracks.isEmpty
        else { return [] }
        var result = Set<Int>()
        var cut = CMTime.zero
        for (index, duration) in durations.dropLast().enumerated() {
            if Task.isCancelled { break }
            cut = CMTimeAdd(cut, duration)
            guard duration >= window, durations[index + 1] >= window else { continue }
            if autoreleasepool(invoking: { cutsToSilence(asset, tracks: tracks, at: cut) }) {
                result.insert(index)
            }
        }
        return result
    }

    private static func cutsToSilence(_ asset: AVAsset, tracks: [AVAssetTrack], at cut: CMTime) -> Bool {
        guard let reader = try? AVAssetReader(asset: asset) else { return false }
        reader.timeRange = CMTimeRange(start: cut - window, end: cut + window)
        let output = AVAssetReaderAudioMixOutput(audioTracks: tracks, audioSettings: [
            AVFormatIDKey: kAudioFormatLinearPCM,
            AVSampleRateKey: Double(rate),
            AVNumberOfChannelsKey: 2,
            AVLinearPCMBitDepthKey: 32,
            AVLinearPCMIsFloatKey: true,
            AVLinearPCMIsNonInterleaved: false,
            AVLinearPCMIsBigEndianKey: false,
        ])
        guard reader.canAdd(output) else { return false }
        reader.add(output)
        guard reader.startReading() else { return false }
        defer { reader.cancelReading() }

        let half = Int(window.value) * 2
        var samples = [Float](repeating: 0, count: 2 * half)
        var copied = 0
        while !Task.isCancelled, let buffer = output.copyNextSampleBuffer() {
            guard let block = CMSampleBufferGetDataBuffer(buffer) else { return false }
            let length = CMBlockBufferGetDataLength(block)
            let ok = samples.withUnsafeMutableBytes { bytes in
                length <= bytes.count - copied && CMBlockBufferCopyDataBytes(
                    block, atOffset: 0, dataLength: length,
                    destination: bytes.baseAddress!.advanced(by: copied)
                ) == noErr
            }
            guard ok else { return false }
            copied += length
        }
        // About -26 dBFS into less than -54 dBFS in BOTH channels.
        // Check a window because a decoder can pad the very last millisecond.
        return reader.status == .completed && copied == samples.count * MemoryLayout<Float>.size
            && samples[..<half].contains { abs($0) >= 0.05 }
            && samples[half...].allSatisfy { abs($0) <= 0.002 }
    }
}
