// ABOUTME: Picks and applies stereo capture from the iPhone's built-in microphones
// ABOUTME: Mono for dual camera, other inputs, macOS and devices without a stereo data source

import AVFoundation

/// The audio track format of a recording.
enum RecordingAudioFormat {
    /// The channel count to encode: stereo only when the capture delivers two
    /// channels, so a mono capture is never written as two copies of itself,
    /// and anything else as the single channel the recorder always wrote.
    ///
    /// `delivered` is the count in the newest buffer the audio session
    /// delivered; `hint` is the capture port's format, used when no buffer
    /// has arrived since the session last started.
    static func channelCount(delivered: Int?, hint: Int?) -> Int {
        (delivered ?? hint) == 2 ? 2 : 1
    }

    /// AAC settings for the recording's audio track. Mono keeps the exact
    /// settings the recorder always used; stereo doubles the bitrate so each
    /// channel keeps its share.
    static func settings(channels: Int) -> [String: Any] {
        [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: channels,
            AVEncoderBitRateKey: channels == 2 ? 128_000 : 64000,
        ]
    }
}

#if os(iOS)

/// How the built-in microphones should capture for the main camera.
///
/// Both capture sessions run with
/// `automaticallyConfiguresApplicationAudioSession = false`, and
/// `AVCaptureSession.h` says such a session "will use the application's
/// audio session, but will not change any of its properties". So stereo is
/// asked of the app's `AVAudioSession`: the stereo polar pattern of a
/// built-in microphone data source plus the input orientation that places
/// left and right (iOS 14). `AVCaptureDeviceInput.multichannelAudioMode`
/// (iOS 18) is the capture-side switch, but the SDK documents it only for the
/// automatic configuration, and our audio input sits in its own audio-only
/// session without the camera.
enum StereoInputLayout: Equatable {
    /// No stereo request: the system's own single-channel choice, which is
    /// what the recorder always captured.
    case mono(reason: String)
    /// Two channels from the built-in data source facing `facing`, with left
    /// and right placed for `orientation`.
    case stereo(
        facing: AVAudioSession.Orientation,
        orientation: AVAudioSession.StereoOrientation
    )

    /// The layout whose left and right match the main camera's recorded
    /// picture. The recorder always writes portrait frames, however the phone
    /// is held, so the orientation is portrait too.
    ///
    /// The back data source listens out of the back, the way the back camera
    /// looks, so its left is the picture's left. The front data source faces
    /// the user and, in WWDC20 "Record stereo audio with AVAudioSession",
    /// "left and right are now in the opposite direction": its left is the
    /// side-button edge, which is the left of the front camera's own,
    /// unmirrored picture. A mirrored front picture swaps left and right, and
    /// so does turning the stereo orientation upside down, which keeps the
    /// front data source aimed at the user.
    ///
    /// Dual-camera capture stays mono: its two pictures face opposite ways,
    /// and one stereo image cannot match both.
    static func forMainCamera(
        position: AVCaptureDevice.Position,
        mirrored: Bool,
        dualCamera: Bool
    ) -> StereoInputLayout {
        if dualCamera { return .mono(reason: "dualCamera") }
        switch position {
        case .back:
            return .stereo(facing: .back, orientation: .portrait)
        case .front:
            return .stereo(
                facing: .front,
                orientation: mirrored ? .portraitUpsideDown : .portrait
            )
        default:
            return .mono(reason: "noCameraPosition")
        }
    }
}

/// Reads and changes the shared session's built-in microphone selection.
///
/// Changing a data source or polar pattern of the routed microphone
/// reconfigures the route, so callers stop the audio capture session first:
/// a capture session left running across a route change is how the
/// recorder's silent-track bugs happened (see
/// `CameraController.attachAudioToSessionIfNeeded()`).
enum StereoAudioInput {
    /// Whether applying `layout` would change anything right now.
    ///
    /// Stereo is only ever asked of the built-in microphone while it is the
    /// routed input; a wired, USB or other input keeps whatever it delivers.
    /// Mono only undoes a stereo pattern this recorder set and never touches
    /// a selection it did not make.
    static func needsUpdate(
        _ layout: StereoInputLayout,
        session: AVAudioSession
    ) -> Bool {
        guard let mic = builtInMic(session) else { return false }
        switch layout {
        case .mono:
            return hasStereoPreference(mic)
        case let .stereo(facing, orientation):
            guard routedInput(session)?.portType == .builtInMic,
                  let source = stereoDataSource(facing: facing, on: mic) else {
                return false
            }
            return mic.preferredDataSource?.dataSourceID != source.dataSourceID
                || source.preferredPolarPattern != .stereo
                || session.preferredInputOrientation != orientation
        }
    }

    /// What applying a layout did.
    struct Outcome {
        /// The selection, for the log.
        let description: String
        /// The system threw on the stereo request, so the mic was put back
        /// to mono. Asking again would only restart the capture on every
        /// attach, so the caller stops asking.
        let refused: Bool
    }

    /// Applies `layout`. Never throws: a refused stereo request falls back
    /// to mono, because a recording must keep its sound whatever happens to
    /// the stereo image.
    static func apply(
        _ layout: StereoInputLayout,
        session: AVAudioSession
    ) -> Outcome {
        switch layout {
        case let .mono(reason):
            clearStereoPreference(session)
            return Outcome(description: "mono(\(reason))", refused: false)
        case let .stereo(facing, orientation):
            guard let routed = routedInput(session) else {
                return Outcome(description: "mono(noRoutedInput)", refused: false)
            }
            guard routed.portType == .builtInMic else {
                return Outcome(
                    description: "mono(input=\(routed.portType.rawValue))",
                    refused: false
                )
            }
            guard let mic = builtInMic(session),
                  let source = stereoDataSource(facing: facing, on: mic) else {
                clearStereoPreference(session)
                return Outcome(
                    description: "mono(noStereoSource=\(facing.rawValue))",
                    refused: false
                )
            }
            do {
                try source.setPreferredPolarPattern(.stereo)
                try mic.setPreferredDataSource(source)
                try session.setPreferredInputOrientation(orientation)
            } catch {
                clearStereoPreference(session)
                return Outcome(
                    description: "mono(stereoRefused: \(error.localizedDescription))",
                    refused: true
                )
            }
            return Outcome(
                description: "stereo(source=\(source.dataSourceName), "
                    + "orientation=\(describe(orientation)))",
                refused: false
            )
        }
    }

    /// What the route reports, for the log: the selected data source and
    /// pattern, the input orientation and the input channel count.
    static func routeDescription(_ session: AVAudioSession) -> String {
        let routed = routedInput(session)
        let source = routed?.selectedDataSource
        return "selected=\(source?.dataSourceName ?? "none")"
            + "/\(source?.selectedPolarPattern?.rawValue ?? "none"), "
            + "inputOrientation=\(describe(session.inputOrientation)), "
            + "inputChannels=\(session.inputNumberOfChannels)"
    }

    private static func routedInput(
        _ session: AVAudioSession
    ) -> AVAudioSessionPortDescription? {
        session.currentRoute.inputs.first
    }

    private static func builtInMic(
        _ session: AVAudioSession
    ) -> AVAudioSessionPortDescription? {
        session.availableInputs?.first { $0.portType == .builtInMic }
    }

    private static func stereoDataSource(
        facing: AVAudioSession.Orientation,
        on mic: AVAudioSessionPortDescription
    ) -> AVAudioSessionDataSourceDescription? {
        mic.dataSources?.first {
            $0.orientation == facing
                && ($0.supportedPolarPatterns?.contains(.stereo) ?? false)
        }
    }

    private static func hasStereoPreference(
        _ mic: AVAudioSessionPortDescription
    ) -> Bool {
        mic.dataSources?.contains { $0.preferredPolarPattern == .stereo } ?? false
    }

    /// Undoes a stereo request so the system picks the microphone the way it
    /// did before this recorder asked for stereo. A failure here is left to
    /// the route description in the log: the capture records either way.
    private static func clearStereoPreference(_ session: AVAudioSession) {
        guard let mic = builtInMic(session), hasStereoPreference(mic) else {
            return
        }
        for source in mic.dataSources ?? []
        where source.preferredPolarPattern == .stereo {
            try? source.setPreferredPolarPattern(nil)
        }
        try? mic.setPreferredDataSource(nil)
    }

    private static func describe(
        _ orientation: AVAudioSession.StereoOrientation
    ) -> String {
        switch orientation {
        case .none: return "none"
        case .portrait: return "portrait"
        case .portraitUpsideDown: return "portraitUpsideDown"
        case .landscapeLeft: return "landscapeLeft"
        case .landscapeRight: return "landscapeRight"
        @unknown default: return "raw(\(orientation.rawValue))"
        }
    }
}
#endif
