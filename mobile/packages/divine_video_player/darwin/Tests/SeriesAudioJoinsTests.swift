import AVFoundation

@main
enum SeriesAudioJoinsTests {
    static func main() async throws {
        // An abrupt stop just before the cut, a continuous take, and a
        // quiet recording. Keep the incoming channel that carries sound
        // distinct so a mono downmix would miss it.
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: directory) }
        let composition = AVMutableComposition()
        let track = composition.addMutableTrack(
            withMediaType: .audio, preferredTrackID: kCMPersistentTrackID_Invalid
        )!
        let duration = CMTime(value: 1, timescale: 4)
        let levels: [(Float, Float)] = [(0.5, 0.5), (0, 0.5), (0.5, 0.01), (0, 0)]
        var start = CMTime.zero
        for (index, level) in levels.enumerated() {
            let url = directory.appendingPathComponent("\(index).caf")
            try write(url, start: level.0, end: level.1, padding: index == 0 ? 60 : 0)
            let source = AVURLAsset(url: url)
            let audio = try await source.loadTracks(withMediaType: .audio)[0]
            try track.insertTimeRange(
                CMTimeRange(start: .zero, duration: duration), of: audio, at: start
            )
            start = CMTimeAdd(start, duration)
        }

        let fades = await SeriesAudioJoins.fadeOuts(
            in: composition, durations: Array(repeating: duration, count: levels.count)
        )
        guard fades == [0] else {
            print("Expected only the loud cut to silence to fade, got \(fades)")
            exit(1)
        }
        print("Series audio join tests passed")
    }

    static func write(_ url: URL, start: Float, end: Float, padding: Int) throws {
        let format = AVAudioFormat(standardFormatWithSampleRate: 48_000, channels: 2)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 12_000)!
        buffer.frameLength = buffer.frameCapacity
        for frame in 0..<12_000 {
            let level = frame < 6000 ? start : (frame < 12_000 - padding ? end : 0)
            buffer.floatChannelData![0][frame] = level
            buffer.floatChannelData![1][frame] = -level
        }
        var settings = format.settings
        settings[AVLinearPCMIsNonInterleaved] = false
        let file = try AVAudioFile(forWriting: url, settings: settings)
        try file.write(from: buffer)
    }
}
