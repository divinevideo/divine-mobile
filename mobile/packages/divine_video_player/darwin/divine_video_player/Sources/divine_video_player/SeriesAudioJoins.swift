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
        // Resampling 44.1 kHz can shorten or extend the returned buffers.
        // Read some margin and place their frames by presentation time.
        let margin = window + window
        reader.timeRange = CMTimeRange(start: max(.zero, cut - margin), end: cut + margin)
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

        let frames = Int(window.value)
        let bytesPerFrame = 2 * MemoryLayout<Float>.size
        var samples = [Float](repeating: .nan, count: 4 * frames)
        while !Task.isCancelled, let buffer = output.copyNextSampleBuffer() {
            guard let block = CMSampleBufferGetDataBuffer(buffer) else { return false }
            let delta = CMSampleBufferGetPresentationTimeStamp(buffer) - cut
            guard delta.isNumeric else { return false }
            let offset = Int(CMTimeConvertScale(delta, timescale: rate, method: .default).value)
            let count = CMBlockBufferGetDataLength(block) / bytesPerFrame
            guard offset < frames, offset > -frames - count else { continue }
            let start = max(-frames, offset)
            let end = min(frames, offset + count)
            let status = samples.withUnsafeMutableBytes { bytes in
                CMBlockBufferCopyDataBytes(
                    block, atOffset: (start - offset) * bytesPerFrame,
                    dataLength: (end - start) * bytesPerFrame,
                    destination: bytes.baseAddress!.advanced(by: (frames + start) * bytesPerFrame)
                )
            }
            guard status == noErr else { return false }
        }
        // About -26 dBFS into less than -54 dBFS in BOTH channels.
        // Check a window because a decoder can pad the very last millisecond.
        // Ignore 0.25 ms of resampler ringing just inside the silent clip.
        return reader.status == .completed && samples.allSatisfy(\.isFinite)
            && samples.prefix(frames * 2).contains { abs($0) >= 0.05 }
            && samples.dropFirst((frames + 12) * 2).allSatisfy { abs($0) <= 0.002 }
    }
}
