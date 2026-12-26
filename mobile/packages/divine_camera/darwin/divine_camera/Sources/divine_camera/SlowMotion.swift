import AVFoundation
import CoreMedia
import CoreVideo

/// Slow motion (#11682): a take captured above 30 fps and written slowed to
/// 30 fps, so the editor gets an ordinary 30 fps clip that plays
/// `frameRate / 30` times slower.
///
/// The camera switches to a capture format that runs at the rate, the take
/// is written at that rate, and `retime` then stretches each frame's
/// distance from the first one by the slowdown, copying the encoded frames
/// untouched. An encoder told 30 fps cannot keep up with 240 frames a
/// second. A slowed take records no sound.
public enum SlowMotion {
    /// The frame rate every saved clip plays at.
    public static let outputFrameRate = 30

    /// The capture rates offered, lowest first.
    public static let frameRates = [60, 120, 240]

    /// The time scale a slow-motion take is written in. The writer's
    /// default, 600, cannot hold 1/240 s: frames would land 2 and 3 ticks
    /// apart, and slowed, alternate 27 and 40 ms. Every rate offered
    /// divides this one.
    public static let mediaTimeScale: CMTimeScale = 9600

    /// How many times slower a take captured at `frameRate` plays.
    public static func slowdown(_ frameRate: Int) -> Int {
        max(1, frameRate / outputFrameRate)
    }

    /// What slow motion compares capture formats by.
    public struct Candidate: Equatable {
        public let width: Int32
        public let height: Int32
        public let pixelFormat: FourCharCode
        public let maxFrameRate: Double
        public let isBinned: Bool

        public init(
            width: Int32,
            height: Int32,
            pixelFormat: FourCharCode,
            maxFrameRate: Double,
            isBinned: Bool
        ) {
            self.width = width
            self.height = height
            self.pixelFormat = pixelFormat
            self.maxFrameRate = maxFrameRate
            self.isBinned = isBinned
        }
    }

    /// The 8-bit formats a take may use: the video is written as BGRA, so
    /// either range converts the same way.
    static let eightBitPixelFormats: Set<FourCharCode> = [
        kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
        kCVPixelFormatType_420YpCbCr8BiPlanarFullRange,
    ]

    /// The candidate to capture each rate of `frameRates` with, by rate, as
    /// an index into `candidates`. Keeps to the size of the normal
    /// recording and takes its pixel format, else another 8-bit one; then
    /// the lowest maximum rate that reaches the rate, an unbinned one before
    /// a binned one. Leaves out a rate no candidate reaches.
    public static func formatIndices(
        _ candidates: [Candidate],
        width: Int32,
        height: Int32,
        pixelFormat: FourCharCode
    ) -> [Int: Int] {
        var chosen: [Int: Int] = [:]
        for rate in frameRates {
            let matching = candidates.indices.filter { index in
                let candidate = candidates[index]
                return candidate.width == width &&
                    candidate.height == height &&
                    (candidate.pixelFormat == pixelFormat ||
                        eightBitPixelFormats.contains(candidate.pixelFormat)) &&
                    candidate.maxFrameRate >= Double(rate)
            }
            let best = matching.min { lhs, rhs in
                let left = candidates[lhs]
                let right = candidates[rhs]
                let leftKeeps = left.pixelFormat == pixelFormat
                if leftKeeps != (right.pixelFormat == pixelFormat) {
                    return leftKeeps
                }
                if left.maxFrameRate != right.maxFrameRate {
                    return left.maxFrameRate < right.maxFrameRate
                }
                return !left.isBinned && right.isBinned
            }
            if let best { chosen[rate] = best }
        }
        return chosen
    }

    /// What became of the frames a slow-motion take captured, for its log.
    struct TakeFrames {
        /// Frames delivered inside the take.
        var delivered = 0
        /// Frames the writer took.
        var written = 0
        /// Frames left out because the encoder was not ready for them.
        var encoderBusy = 0
        /// Frames the camera dropped before delivering them, by reason.
        var droppedByCamera: [String: Int] = [:]

        var summary: String {
            let dropped = droppedByCamera.isEmpty
                ? "0"
                : droppedByCamera.sorted { $0.key < $1.key }
                    .map { "\($0.value) \($0.key)" }.joined(separator: ", ")
            return "written \(written) of \(delivered) delivered, "
                + "encoder busy \(encoderBusy), dropped by camera \(dropped)"
        }
    }

    /// Rewrites the video file at `url` slowed `slowdown` times: every
    /// sample keeps its encoded frame and has its time stretched from the
    /// first sample's. Blocks until the file is replaced, so never call it
    /// on the main thread. Returns why it could not, leaving the file as it
    /// was.
    public static func retime(fileAt url: URL, slowdown: Int) -> String? {
        let asset = AVURLAsset(url: url)
        guard let track = asset.tracks(withMediaType: .video).first,
              let format = track.formatDescriptions.first else {
            return "The take has no video track"
        }
        let slowedURL = url.deletingLastPathComponent()
            .appendingPathComponent(".slowed-\(url.lastPathComponent)")
        try? FileManager.default.removeItem(at: slowedURL)
        let reader: AVAssetReader
        let writer: AVAssetWriter
        do {
            reader = try AVAssetReader(asset: asset)
            writer = try AVAssetWriter(outputURL: slowedURL, fileType: .mp4)
        } catch {
            return error.localizedDescription
        }
        let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
        output.alwaysCopiesSampleData = false
        let input = AVAssetWriterInput(
            mediaType: .video,
            outputSettings: nil,
            // A format description is a CoreFoundation type: the cast
            // cannot fail.
            sourceFormatHint: (format as! CMFormatDescription)
        )
        input.transform = track.preferredTransform
        // Slowed times are whole multiples of the take's times.
        input.mediaTimeScale = track.naturalTimeScale
        guard reader.canAdd(output), writer.canAdd(input) else {
            return "Cannot copy the take's video"
        }
        reader.add(output)
        writer.add(input)
        guard reader.startReading(), writer.startWriting() else {
            let reason = (reader.error ?? writer.error)?.localizedDescription
            reader.cancelReading()
            writer.cancelWriting()
            return reason ?? "Cannot start copying the take"
        }

        // The callback runs on its own serial queue while this thread
        // waits, so these need no lock.
        var anchor: CMTime?
        var end = CMTime.invalid
        var appended = 0
        let copied = DispatchSemaphore(value: 0)
        input.requestMediaDataWhenReady(on: DispatchQueue(label: "DivineCamera.SlowMotion")) {
            while input.isReadyForMoreMediaData {
                guard let sample = output.copyNextSampleBuffer() else {
                    input.markAsFinished()
                    copied.signal()
                    return
                }
                // A sample without media, such as a marker, has no time.
                guard let slowed = slowed(sample, anchor: &anchor, slowdown: slowdown, end: &end),
                      let start = anchor
                else { continue }
                if appended == 0 {
                    writer.startSession(atSourceTime: start)
                }
                guard input.append(slowed) else {
                    input.markAsFinished()
                    copied.signal()
                    return
                }
                appended += 1
            }
        }
        copied.wait()

        guard reader.status != .failed, writer.status == .writing, appended > 0 else {
            let reason = (reader.error ?? writer.error)?.localizedDescription
            reader.cancelReading()
            writer.cancelWriting()
            try? FileManager.default.removeItem(at: slowedURL)
            return reason ?? "The take has no frames to slow"
        }
        writer.endSession(atSourceTime: end)
        let written = DispatchSemaphore(value: 0)
        writer.finishWriting { written.signal() }
        written.wait()
        guard writer.status == .completed else {
            try? FileManager.default.removeItem(at: slowedURL)
            return writer.error?.localizedDescription ?? "Cannot write the slowed take"
        }
        do {
            _ = try FileManager.default.replaceItemAt(url, withItemAt: slowedURL)
        } catch {
            try? FileManager.default.removeItem(at: slowedURL)
            return error.localizedDescription
        }
        return nil
    }

    /// `sample` with its times stretched `slowdown` times from `anchor`,
    /// the first sample's presentation time, which it sets when nil.
    /// Moves `end` to the latest frame end. Nil for a sample without time.
    private static func slowed(
        _ sample: CMSampleBuffer,
        anchor: inout CMTime?,
        slowdown: Int,
        end: inout CMTime
    ) -> CMSampleBuffer? {
        guard CMSampleBufferGetNumSamples(sample) > 0 else { return nil }
        var count: CMItemCount = 0
        guard CMSampleBufferGetSampleTimingInfoArray(
            sample, entryCount: 0, arrayToFill: nil, entriesNeededOut: &count
        ) == noErr, count > 0 else { return nil }
        var timing = [CMSampleTimingInfo](repeating: CMSampleTimingInfo(), count: count)
        guard CMSampleBufferGetSampleTimingInfoArray(
            sample, entryCount: count, arrayToFill: &timing, entriesNeededOut: &count
        ) == noErr, timing[0].presentationTimeStamp.isValid else { return nil }

        let start = anchor ?? timing[0].presentationTimeStamp
        anchor = start
        for index in timing.indices {
            let time = writerTime(timing[index].presentationTimeStamp, anchor: start, slowdown: slowdown)
            timing[index].presentationTimeStamp = time
            if timing[index].decodeTimeStamp.isValid {
                timing[index].decodeTimeStamp = writerTime(
                    timing[index].decodeTimeStamp, anchor: start, slowdown: slowdown
                )
            }
            let duration = timing[index].duration
            timing[index].duration = duration.isValid && duration > .zero
                ? CMTimeMultiply(duration, multiplier: Int32(slowdown))
                : CMTime(value: 1, timescale: CMTimeScale(outputFrameRate))
            let frameEnd = time + timing[index].duration
            if !end.isValid || frameEnd > end { end = frameEnd }
        }
        var slowedSample: CMSampleBuffer?
        guard CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault,
            sampleBuffer: sample,
            sampleTimingEntryCount: count,
            sampleTimingArray: &timing,
            sampleBufferOut: &slowedSample
        ) == noErr else { return nil }
        return slowedSample
    }

    /// Where a frame captured at `time` goes in a take that began at
    /// `anchor` and is slowed `slowdown` times.
    public static func writerTime(_ time: CMTime, anchor: CMTime, slowdown: Int) -> CMTime {
        guard slowdown > 1 else { return time }
        return anchor + CMTimeMultiply(time - anchor, multiplier: Int32(slowdown))
    }
}
