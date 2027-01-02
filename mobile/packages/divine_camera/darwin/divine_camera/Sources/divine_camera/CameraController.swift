// ABOUTME: AVFoundation-based camera controller for iOS and macOS
// ABOUTME: Handles camera initialization, preview, recording, and controls

import AVFoundation
// CocoaPods builds the Objective-C files into this module; SwiftPM into their own.
#if canImport(divine_camera_objc)
import divine_camera_objc
#endif
#if os(iOS)
import Flutter
import UIKit
#elseif os(macOS)
import FlutterMacOS
#endif

/// Controller for AVFoundation-based camera operations.
/// Handles camera initialization, preview, video recording, and camera controls.
class CameraController: NSObject {
    private var captureSession: AVCaptureSession?
    /// Separate AVCaptureSession used solely for audio capture during recording.
    /// flutter's camera_avfoundation plugin uses this two-session pattern to
    /// avoid reconfiguring the running video session when audio is added,
    /// which would otherwise cause a black-frame stall and a Main-thread
    /// freeze (~200-500ms) on the first record tap.
    private var audioCaptureSession: AVCaptureSession?
    private var videoDevice: AVCaptureDevice?
    private var audioDevice: AVCaptureDevice?
    private var videoInput: AVCaptureDeviceInput?
    private var audioInput: AVCaptureDeviceInput?
    private var videoOutput: AVCaptureVideoDataOutput?
    private var audioOutput: AVCaptureAudioDataOutput?

    /// Optional second, preview-sized video data output dedicated to the live
    /// preview texture. Runs `.previewOptimized` stabilization (iOS 17+) so the
    /// preview stays smooth and does not jump/jerk when recording starts, while
    /// `videoOutput` keeps the user-selected overscan mode for the recorded
    /// file. Nil when the dual-output path is unavailable (older iOS,
    /// unsupported device, or the session rejects a second video data output);
    /// the controller then drives the texture from `videoOutput` as before.
    private var previewOutput: AVCaptureVideoDataOutput?

    /// Still-photo output for single-frame capture (stop-motion). Added at
    /// session setup alongside the video data output; AVCapturePhotoOutput
    /// coexists with AVCaptureVideoDataOutput (unlike AVCaptureMovieFileOutput).
    private var photoOutput: AVCapturePhotoOutput?
    /// Retains in-flight photo capture delegates until their completion fires —
    /// AVCapturePhotoOutput does not retain its delegate.
    private var activePhotoDelegates: [PhotoCaptureDelegate] = []

    /// Dual-camera capture: whether the session runs the front and the back
    /// camera at once (an `AVCaptureMultiCamSession`, iOS only).
    /// `videoDevice` / `videoInput` / `videoOutput` keep meaning the main
    /// camera, the one that fills the preview and records with sound; the
    /// `secondary*` set is the other camera. A swap exchanges the two sets.
    private var isDualCameraEnabled = false
    /// Slow motion (see `SlowMotion`): the rate the camera captures at above
    /// 30 fps, nil at normal speed. A lens switch ends it; Dart asks again
    /// for a lens that can record it.
    private var slowMotionFrameRate: Int?
    /// The session preset slow motion replaced by choosing a format by hand.
    private var presetBeforeSlowMotion: AVCaptureSession.Preset?
    /// The main camera before slow motion: a multi-lens camera, whose wide
    /// lens slow motion may record with instead.
    private var slowMotionHomeDevice: AVCaptureDevice?
    /// The size and pixel format a take has at normal speed, which slow
    /// motion keeps, by device. Read while the preset's format is active.
    private var normalFormatByDevice: [String: (width: Int32, height: Int32, pixelFormat: FourCharCode)] = [:]
    /// How many times slower the current take is written (1 at normal
    /// speed). Set as each take starts; `videoOutputQueue` only.
    private var recordingSlowdown = 1
    /// What became of the current slow-motion take's frames.
    /// `videoOutputQueue` only.
    private var slowMotionTakeFrames = SlowMotion.TakeFrames()
    /// When the preview texture last told Flutter about a frame, on capture
    /// time. A slow-motion camera delivers up to 240 frames a second; the
    /// screen shows 60.
    private var lastPreviewNotifyPTS: CMTime?
    /// Guards `normalFormatByDevice`, read from the main thread, the
    /// session queue and the video output queue.
    private let slowMotionLock = NSLock()
    /// The devices whose slow-motion rates were logged.
    private var slowMotionLoggedDevices: Set<String> = []
    private var secondaryDevice: AVCaptureDevice?
    private var secondaryInput: AVCaptureDeviceInput?
    private var secondaryOutput: AVCaptureVideoDataOutput?
    private var secondaryStream: SecondaryCameraStream?
    /// The main camera's lens when the current take started. A take keeps the
    /// lens it started with even if the roles change before it is written.
    private var recordingLensType: String?

    // AVAssetWriter for video recording (replaces AVCaptureMovieFileOutput)
    private var assetWriter: AVAssetWriter?
    private var videoWriterInput: AVAssetWriterInput?
    private var audioWriterInput: AVAssetWriterInput?
    private var pixelBufferAdaptor: AVAssetWriterInputPixelBufferAdaptor?

    /// When true the shared AVAudioSession is configured with
    /// `.measurement`, the mode Apple documents as minimising system-supplied
    /// signal processing on the input signal. The default `.videoRecording`
    /// mode runs speech-tuned noise suppression that gates instruments away
    /// (#7796). Set by `initialize(preferUnprocessedAudio:)` and
    /// `setPreferUnprocessedAudio(_:completion:)`.
    private var prefersUnprocessedAudio = false

    #if os(iOS)
    /// The AVAudioSession mode this controller wants for capture.
    private var desiredAudioSessionMode: AVAudioSession.Mode {
        prefersUnprocessedAudio ? .measurement : .videoRecording
    }
    #endif

    /// The id the microphone picker gives every Bluetooth headset: its
    /// microphone has no port until the category allows Bluetooth input.
    static let bluetoothAudioInputId = "bluetooth"

    /// The microphone the user chose: an input port's `uid`, or
    /// `bluetoothAudioInputId`. Nil lets iOS pick. `sessionQueue` only.
    private var preferredAudioInputId: String?

    /// Set when the chosen microphone changed, so the next attach
    /// reconfigures the audio session even though its category and mode
    /// still match. `sessionQueue` only.
    private var audioRouteNeedsUpdate = false

    #if os(iOS)
    /// The category options for recording. A chosen Bluetooth headset adds
    /// Bluetooth input (HFP), which records at phone-call quality; without
    /// that choice the mic stays on the phone (see
    /// `configureAudioSessionForRecording`).
    private var audioSessionCategoryOptions: AVAudioSession.CategoryOptions {
        var options: AVAudioSession.CategoryOptions = [.defaultToSpeaker, .allowBluetoothA2DP]
        if preferredAudioInputId == Self.bluetoothAudioInputId {
            options.insert(.allowBluetoothHFP)
        }
        return options
    }

    /// The picker kind of an input port, or nil for one it does not offer.
    private static func audioInputType(of port: AVAudioSession.Port) -> String? {
        switch port {
        case .builtInMic: return "builtIn"
        case .headsetMic: return "wired"
        case .usbAudio, .lineIn: return "usb"
        case .bluetoothHFP: return "bluetooth"
        default: return nil
        }
    }

    /// The port the chosen microphone records through right now, or nil.
    private func preferredInputPort(in session: AVAudioSession) -> AVAudioSessionPortDescription? {
        guard let id = preferredAudioInputId else { return nil }
        let inputs = session.availableInputs ?? []
        if id == Self.bluetoothAudioInputId {
            return inputs.first { $0.portType == .bluetoothHFP }
        }
        return inputs.first { $0.uid == id }
    }

    /// Points the session at the chosen microphone, or back at iOS's own pick
    /// when none is chosen or the chosen one is gone.
    private func applyPreferredInput(to session: AVAudioSession) {
        let port = preferredInputPort(in: session)
        do {
            try session.setPreferredInput(port)
        } catch {
            DivineCameraLog.shared.warning(
                "Could not choose the microphone: \(error.localizedDescription)",
                name: "DivineCamera.AudioSession"
            )
        }
        let input = session.currentRoute.inputs.first
        DivineCameraLog.shared.info(
            "Microphone: chosen=\(preferredAudioInputId ?? "automatic"), "
                + "recording from \(input?.portType.rawValue ?? "none")",
            name: "DivineCamera.AudioSession"
        )
    }
    #endif

    /// The microphones the picker offers right now: maps with `id`, `type`
    /// and `name`. A connected Bluetooth headset shows by its output while
    /// the category does not allow its microphone yet.
    func getAudioInputs() -> [[String: Any]] {
        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        var inputs: [[String: Any]] = []
        var hasBluetooth = false
        for port in session.availableInputs ?? [] {
            guard let type = Self.audioInputType(of: port.portType) else { continue }
            if type == "bluetooth" {
                guard !hasBluetooth else { continue }
                hasBluetooth = true
                inputs.append(["id": Self.bluetoothAudioInputId, "type": type, "name": port.portName])
                continue
            }
            inputs.append(["id": port.uid, "type": type, "name": type == "builtIn" ? "" : port.portName])
        }
        let bluetoothOutputs: Set<AVAudioSession.Port> = [.bluetoothA2DP, .bluetoothHFP, .bluetoothLE]
        if !hasBluetooth,
           let output = session.currentRoute.outputs.first(where: { bluetoothOutputs.contains($0.portType) }) {
            inputs.append(["id": Self.bluetoothAudioInputId, "type": "bluetooth", "name": output.portName])
        }
        return inputs
        #else
        return []
        #endif
    }

    /// Records from the microphone with `id` from `getAudioInputs()`, or lets
    /// iOS pick with nil. Reconfigures the audio session now unless a take,
    /// a pause or a countdown has the mic, so the record tap does not pay
    /// for it. `completion` runs on the main queue.
    func setAudioInput(_ id: String?, completion: @escaping (Bool) -> Void) {
        #if os(iOS)
        sessionQueue.async { [weak self] in
            guard let self else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            if id != self.preferredAudioInputId {
                self.preferredAudioInputId = id
                self.audioRouteNeedsUpdate = true
                self.reattachIdleAudio()
            }
            DispatchQueue.main.async { completion(true) }
        }
        #else
        completion(false)
        #endif
    }

    /// Captures the microphone without the speech-tuned processing, or with
    /// it again, by changing the audio session's mode. Like a microphone
    /// change, it reconfigures the session now unless the mic is busy.
    /// `completion` runs on the main queue.
    func setPreferUnprocessedAudio(_ enabled: Bool, completion: @escaping (Bool) -> Void) {
        #if os(iOS)
        sessionQueue.async { [weak self] in
            guard let self else {
                DispatchQueue.main.async { completion(false) }
                return
            }
            if enabled != self.prefersUnprocessedAudio {
                self.prefersUnprocessedAudio = enabled
                self.reattachIdleAudio()
            }
            let applied = self.prefersUnprocessedAudio == enabled
            DispatchQueue.main.async { completion(applied) }
        }
        #else
        completion(false)
        #endif
    }

    #if os(iOS)
    /// Applies a changed microphone or audio mode to the audio capture that
    /// already runs, unless a take, a pause or a countdown has the mic: the
    /// next attach applies it then. `sessionQueue` only.
    private func reattachIdleAudio() {
        guard !isRecording, !isPaused, !isAudioCaptureSuspended,
              audioCaptureSession != nil else { return }
        _ = attachAudioToSessionIfNeeded()
    }
    #endif

    /// Set by the AVAudioSession interruption observer. While true the
    /// audio capture path is known to be silent and we skip appending
    /// audio buffers to the asset writer.
    ///
    /// Synchronized via `audioInterruptedLock` because writes happen on
    /// `sessionQueue` (interruption handler) but reads happen on
    /// `videoOutputQueue` (`captureOutput`) — without a lock those
    /// cross-queue accesses are an unsynchronized data race on a plain
    /// `Bool`.
    private let audioInterruptedLock = NSLock()
    private var _audioInterrupted: Bool = false
    private var audioInterrupted: Bool {
        get {
            audioInterruptedLock.lock()
            defer { audioInterruptedLock.unlock() }
            return _audioInterrupted
        }
        set {
            audioInterruptedLock.lock()
            _audioInterrupted = newValue
            audioInterruptedLock.unlock()
        }
    }

    /// Set by the AVCaptureSession interruption observer the moment iOS
    /// revokes camera hardware access (e.g. `.videoDeviceNotAvailableInBackground`
    /// when the app backgrounds mid-recording). While true, `captureOutput`
    /// stops appending buffers to the asset writer — this is the fast path
    /// that has to win a race against `pausePreview()`, which only runs
    /// after Dart's async app-lifecycle round trip and is not guaranteed to
    /// beat the OS revoking the hardware encoder session out from under an
    /// in-progress append. Once that happens the writer fails irrecoverably
    /// (#9210), so closing this window is what actually prevents the loss.
    ///
    /// Synchronized via `captureSessionInterruptedLock` for the same reason
    /// as `audioInterrupted`: the notification can land on any thread, but
    /// `captureOutput` always reads on `videoOutputQueue`.
    private let captureSessionInterruptedLock = NSLock()
    private var _captureSessionInterrupted: Bool = false
    private var captureSessionInterrupted: Bool {
        get {
            captureSessionInterruptedLock.lock()
            defer { captureSessionInterruptedLock.unlock() }
            return _captureSessionInterrupted
        }
        set {
            captureSessionInterruptedLock.lock()
            _captureSessionInterrupted = newValue
            captureSessionInterruptedLock.unlock()
        }
    }

    /// Diagnostics for the finished-clip audio log (#4779 family): how many
    /// audio buffers reached the writer and the loudest peak seen during
    /// the recording (dBFS, 0 = full scale). A populated track whose peak
    /// stayed near -160 is the silent-AAC signature. Written on
    /// `videoOutputQueue`, read once after the writer finished — same loose
    /// cross-queue convention as `lastVideoFrameEndPTS`.
    private var appendedAudioBufferCount = 0
    private var maxAudioPeakDb: Float = -160
    /// The same peak per capture channel, so a stereo file whose second
    /// channel never carried sound shows up in the log.
    private var maxAudioPeakDbByChannel: [Float] = []

    /// Channels in the newest buffer the audio capture session delivered,
    /// nil until one arrives after the microphone selection or the audio
    /// route last changed.
    /// The audio track is encoded with this count, so a recording is only
    /// stereo when the capture really is. `videoOutputQueue` only.
    private var deliveredAudioChannelCount: Int?
    /// Channel counts of the current recording, for the finished-clip log:
    /// the audio track's encoding and the first buffer captured for it.
    /// `videoOutputQueue` only, read once after the writer finished.
    private var recordingAudioChannelCount = 1
    private var firstRecordedAudioChannelCount: Int?

    #if os(iOS)
    /// The built-in microphone selection last applied by
    /// `applyStereoInputLayout(to:)`, for the per-recording log.
    /// `sessionQueue` only.
    private var appliedStereoInput = "untouched"
    /// Set when the system threw on a stereo request. Left unset, every
    /// attach would read the mono fallback as out of date and restart the
    /// audio capture to ask again, the record tap included. A new controller
    /// (the next camera open) asks again. `sessionQueue` only.
    private var isStereoRefused = false

    /// The built-in microphone capture whose left and right match the main
    /// camera's recorded picture. See `StereoInputLayout`.
    private var desiredStereoInputLayout: StereoInputLayout {
        if isStereoRefused { return .mono(reason: "stereoRefused") }
        // The installed camera, not `currentLens`: a failed flip leaves
        // `currentLens` on the requested camera while the old one records.
        return StereoInputLayout.forMainCamera(
            position: videoDevice?.position ?? currentLens,
            mirrored: mirrorFrontCameraOutput,
            dualCamera: isDualCameraEnabled
        )
    }
    #endif

    /// Audio-alignment diagnostics (#7888). "Recording starts, but the first
    /// couple of seconds have no sound" is not reproducible in-house — five
    /// captures on an M4 iPad all put the audio track at 0ms — so the finished
    /// clip has to carry its own evidence, or every such report costs another
    /// blind investigation.
    ///
    /// Nothing in the capture path couples the two tracks: the writer session
    /// is anchored on the first video frame, while audio comes from a separate
    /// AVCaptureSession whose first buffer can land either side of that anchor
    /// (measured -66ms to +35ms). A device whose mic takes longer to deliver
    /// pushes that gap into audible territory, and only the numbers below can
    /// tell that apart from the alternatives — a slow attach on the record
    /// tap, or a mic that delivered nothing at all.
    ///
    /// Both audio PTS fields hold the timestamp *after*
    /// `retimedToVideoClock(_:)`, so they are comparable with the anchor. The
    /// raw audio-clock reading is preserved separately in `audioClockOffset`.
    ///
    /// Written on `videoOutputQueue`, read once after the writer finished —
    /// same loose cross-queue convention as `lastVideoFrameEndPTS`.
    private var writerAnchorPTS: CMTime?
    private var firstAppendedAudioPTS: CMTime?
    /// How far the audio capture session's clock sat from the video capture
    /// session's clock when this recording's first audio buffer was retimed
    /// (`converted - raw`). The two sessions stamp their buffers on different
    /// clocks, and a field log from an iPhone on iOS 26.6 measured the audio
    /// clock 0.9–1.8s *behind* the video clock. Appended unconverted, that
    /// offset makes the writer edit out the first 0.9–1.8s of sound, play the
    /// rest that far ahead of the picture, and leave the tail silent (#7888).
    private var audioClockOffset: CMTime?
    /// How many audio buffers this recording could not retime onto the video
    /// clock: the session clock was unavailable, the buffer's own timing
    /// could not be read, the converted timestamp came back non-numeric, or
    /// the retimed copy failed. Each one reached the writer on its own
    /// unconverted audio-clock PTS, so a nonzero count here means
    /// `audioClockOffset` does not describe every buffer in the file the way
    /// a reader of `clockOffsetMs` would otherwise assume.
    private var audioRetimeFailureCount = 0
    /// PTS of the first audio buffer the delegate saw for this recording,
    /// recorded before every gate that can drop it — the writer session not
    /// being open yet, an interruption in progress, or no audio writer input
    /// at all. Inside those gates a clip whose mic never delivered and a clip
    /// whose buffers were all discarded report the same nothing, which is the
    /// one distinction this field exists to make.
    private var firstSeenAudioPTS: CMTime?
    /// Wall-clock instant the record request entered the native layer, and how
    /// long `attachAudioToSessionIfNeeded()` blocked. A slow attach delays the
    /// *whole* recording — video included — so it loses leading content
    /// without shifting audio against video. Distinguishing that from real
    /// leading silence is the point of measuring both.
    private var recordRequestTime: Date?
    private var lastAudioAttachMs: Double = 0
    /// Which branch the most recent `attachAudioToSessionIfNeeded()` took, and
    /// what the shared session looked like on entry. A drifted category forces
    /// the slow deactivate/reconfigure/activate cycle inline on the record tap,
    /// which delays the whole recording rather than just audio.
    ///
    /// Process-wide, not per recording: the deferred pre-warm, the
    /// interruption-ended handler and `resumePreview()` all attach again and
    /// can land mid-recording.
    private var lastAudioAttachPath = "unknown"
    private var lastAudioEntryRoute = "unknown"
    /// The pair above as it stood for *this* recording, snapshotted at the
    /// record tap next to `lastAudioAttachMs`. Reading the live values at
    /// stop time would print one attach's path beside another attach's
    /// duration: `sessionQueue` is serial, so the deferred pre-warm cannot
    /// overlap the tap's attach — it becomes ready at its deadline and runs
    /// straight after it, mid-recording, overwriting the pair while
    /// `lastAudioAttachMs` still holds the tap's own cost.
    private var recordingAudioAttachPath = "unknown"
    private var recordingAudioEntryRoute = "unknown"
    /// Wall clock at which the frame the writer session was anchored on was
    /// captured, i.e. when the recorded picture begins. Against
    /// `recordRequestTime` this is the tap-to-capture delay the user
    /// experiences as lost leading content.
    private var writerSessionStartedAt: Date?
    /// Frames delivered after the recording began but captured before it,
    /// and dropped for that reason. A look-ahead stabilization mode delivers
    /// every frame ~1s late, so this counts its latency in frames; without
    /// one it stays at zero or one.
    private var preRollFrameCount = 0
    /// How late the video pipeline delivered the frame the writer session
    /// was anchored on — capture-to-delivery latency, measured on the video
    /// session's clock.
    private var videoDeliveryLatency: CMTime?
    /// How long the stop waited for the video pipeline to deliver the last
    /// frames captured before it, and what ended the wait: `delivered` (a
    /// frame from after the stop arrived), `none` (nothing was outstanding),
    /// `timeout`, or the reason the camera went away mid-wait.
    private var stopDrainMs: Double?
    private var stopDrainEnd = "n/a"

    private var textureRegistry: FlutterTextureRegistry

    /// Re-asserts the owning (UI) engine's diagnostics sink before emitting
    /// native-only diagnostics that fire without a method call — the
    /// audio-session interruption observer, the sample-buffer delegate's
    /// first-frame / writer-start breadcrumbs, the frame watchdog and
    /// init-timeout timers, and the max-duration auto-stop's recording-
    /// finalization breadcrumbs. iOS has no Activity-attachment lifecycle to
    /// bind sink ownership to, so this keeps a background engine that
    /// registered the plugin from stealing these UI-only events. See #5128.
    private let reclaimLogSink: (() -> Void)?

    private var textureId: Int64 = -1
    private var pixelBufferRef: CVPixelBuffer?
    private var latestSampleBuffer: CMSampleBuffer?
    private let pixelBufferLock = NSLock()
    
    private var currentLens: AVCaptureDevice.Position = .back
    private var currentFlashMode: AVCaptureDevice.FlashMode = .off
    private var currentTorchMode: AVCaptureDevice.TorchMode = .off
    private var isRecording: Bool = false
    /// True from the moment a stop ends the recording until its asset
    /// writer has finished. The writer still needs the audio session then:
    /// deactivating it under a running `finishWriting` fails the file with
    /// "Operation Interrupted" (#10195). Main queue only.
    private var isFinalizingRecording = false
    // Main-thread ownership of a stop initiated by the camera. A Flutter
    // stop may take over the same completion while the writer finalizes.
    private typealias RecordingStopCompletion = ([String: Any]?, String?) -> Void
    private var automaticStopCompletion: RecordingStopCompletion?
    private var canClaimAutomaticStop = false
    private var isPaused: Bool = false
    /// Set by `suspendAudioCapture()` and cleared by everything that reopens
    /// the mic on purpose — `resumeAudioCapture()`, the record tap and
    /// `resumePreview()`. While set, the deferred pre-warm and the
    /// interruption-ended recovery leave the mic closed, so nothing reopens
    /// it while the countdown beeps are still playing. Read and written on
    /// `sessionQueue` only.
    private var isAudioCaptureSuspended = false
    
    // Screen brightness for front camera "torch" mode
    private var originalBrightness: CGFloat?
    private var screenFlashFeatureEnabled: Bool = true

    /// Called on the main queue whenever the screen flash turns on or off, so
    /// Flutter can light the UI around the preview while it is on.
    var onScreenFlashChanged: ((Bool) -> Void)?

    // Whether to mirror front camera video output
    private var mirrorFrontCameraOutput: Bool = true

    #if os(iOS)
    // Requested video stabilization mode. Applied to the video connection,
    // so it affects both the live preview texture and the recorded file.
    // Defaults to .off to preserve existing behaviour until the user opts in.
    // Kept across lens switches: a lens that cannot take it records with off,
    // and the next lens that can gets it back.
    // macOS has no stabilization API, so the mode only exists on iOS.
    private var requestedStabilizationMode: AVCaptureVideoStabilizationMode = .off

    /// Whether the current lens took `requestedStabilizationMode`. When it did
    /// not, the camera records with off and reports off.
    private var requestedStabilizationApplied = true
    #endif

    /// True once `previewOutput` is wired and able to carry `.previewOptimized`.
    private var previewOptimizedActive = false

    /// True while the preview texture should be fed from `previewOutput` rather
    /// than `videoOutput` — i.e. the dual-output path is active AND the user has
    /// a non-off stabilization mode selected.
    ///
    /// Synchronized because writes happen while applying stabilization on
    /// `sessionQueue`, while reads happen on `videoOutputQueue` in
    /// `captureOutput`.
    private let previewDrivesTextureLock = NSLock()
    private var _previewDrivesTexture = false
    private var previewDrivesTexture: Bool {
        get {
            previewDrivesTextureLock.lock()
            defer { previewDrivesTextureLock.unlock() }
            return _previewDrivesTexture
        }
        set {
            previewDrivesTextureLock.lock()
            _previewDrivesTexture = newValue
            previewDrivesTextureLock.unlock()
        }
    }

    // Auto lens switching via zoom
    // When true, uses a virtual multi-camera device (builtInTripleCamera,
    // builtInDualWideCamera, etc.) for smooth cross-fade between lenses as
    // the zoom changes (see `restrictLensSwitchingToZoom`).
    private var autoLensSwitchRequested: Bool = true
    
    // Auto flash mode - checks brightness once when recording starts
    private var isAutoFlashMode: Bool = false
    private var autoFlashTorchEnabled: Bool = false
    
    // Thresholds for "dark" detection:
    // iOS keeps ISO low and uses longer exposure times, so we need higher exposure thresholds
    // Front camera: Higher exposure threshold since screen flash is less intrusive
    // Back camera: Higher thresholds to avoid triggering in normal indoor light
    private let frontCameraIsoThreshold: Float = 500
    private let frontCameraExposureThreshold: Float = 0.040  // 40ms
    private let backCameraIsoThreshold: Float = 600
    private let backCameraExposureThreshold: Float = 0.030  // 30ms
    
    private var minZoom: CGFloat = 1.0
    private var maxZoom: CGFloat = 1.0
    private var currentZoom: CGFloat = 1.0
    // Scale factor to convert native videoZoomFactor to user-facing zoom.
    // Virtual multi-camera devices (builtInTripleCamera, builtInDualWideCamera)
    // start at ultra-wide where native 1.0 = 0.5x user. Wide angle = native 2.0 = 1.0x user.
    // So scale = 0.5 for those devices, 1.0 for single-lens cameras.
    private var nativeToUserZoomScale: CGFloat = 1.0
    // Portrait-Modus: 9:16, e.g: 1080x1920
    private var aspectRatio: CGFloat = 9.0 / 16.0
    
    private var hasFrontCamera: Bool = false
    private var hasBackCamera: Bool = false
    private var hasFlash: Bool = false
    private var isFocusPointSupported: Bool = false
    private var isExposurePointSupported: Bool = false
    
    // Multi-lens support
    private var hasUltraWideCamera: Bool = false
    private var hasTelephotoCamera: Bool = false
    private var hasMacroCamera: Bool = false
    private var hasFrontUltraWideCamera: Bool = false
    
    // Current lens type (more granular than just position)
    private var currentLensType: String = "back"

    // Picture settings from the recorder's settings page. They follow a
    // device change and reset when the camera flips between front and back.
    private var pictureExposureOffset: Float = 0
    private var pictureExposureLocked = false
    private var pictureFocusLocked = false
    private var pictureWhiteBalanceLocked = false
    private var pictureWhiteBalanceMode = CameraController.whiteBalanceAuto
    /// The ISO and exposure duration the user chose for manual exposure,
    /// kept across device changes. It replaces the bias, the exposure lock,
    /// the low-light boost and auto flash.
    private var manualExposureSetting = ManualExposureSetting()
    private var pictureManualExposure: ManualExposure? { manualExposureSetting.chosen }
    /// The lens position (0 near to 1 far) manual focus holds, or nil for
    /// autofocus. It replaces the focus lock.
    private var pictureManualFocusPosition: Float?
    /// The color temperature (K) and tint manual white balance holds, or nil
    /// for auto white balance and its presets.
    private var pictureManualWhiteBalance: (temperature: Float, tint: Float)?
    /// The user's low-light boost choice. It follows every device change and
    /// survives a flip; a device that cannot boost ignores it.
    private var lowLightBoostRequested = false
    #if os(iOS)
    /// Logs when the boost engages, so a report of choppy clips can say
    /// whether the camera was boosting.
    private var lowLightBoostObservation: NSKeyValueObservation?
    private weak var lowLightBoostObservedDevice: AVCaptureDevice?
    /// Logs lens changes of a multi-lens camera (see `observeActiveLens`).
    private var activeLensObservation: NSKeyValueObservation?
    private weak var activeLensObservedDevice: AVCaptureDevice?
    #endif
    /// Whether the configured device has metered its scene. Until then the
    /// held locks stay off, and are set once it settles.
    private let meteringGate = MeteringSettleGate(
        minFrames: CameraController.meteringSettleMinFrames,
        maxFrames: CameraController.meteringSettleMaxFrames
    )
    
    private var recordingStartTime: Date?
    private var currentRecordingURL: URL?
    private var recordingCompletion: (([String: Any]?, String?) -> Void)?
    private var maxDurationTimer: Timer?
    private var maxDurationMs: Int?
    private var isWriterSessionStarted: Bool = false

    /// End PTS (`presentationTime + frameDuration`) of the last video frame
    /// appended to the asset writer. Used at finalize to bound the writer
    /// session to the video's actual end, so audio never outlasts the picture
    /// and the clip cannot end on a frozen frame. The frame's *end* — not its
    /// start — so the last frame keeps its full display duration and short
    /// recordings don't collapse toward zero.
    private var lastVideoFrameEndPTS: CMTime?

    /// The span of the video session's clock a recording covers: `start` is
    /// read when the recording begins, `stop` when it is asked to end.
    ///
    /// The picture and the sound reach the writer with different delays. The
    /// mic delivers within milliseconds; a look-ahead stabilization mode
    /// (cinematic, cinematic extended, and auto where it picks one) delivers
    /// each frame ~1–1.5s after it was captured, stamped with its capture
    /// time. Anchoring the writer on the first frame *delivered* after the
    /// tap therefore opened the file on picture filmed before the tap, under
    /// audio that did not exist yet — a silent head as long as the latency —
    /// and stopping on delivery cut the last second the user actually filmed.
    /// Both tracks are bounded by this window instead, on capture time, so
    /// the file holds exactly what was filmed between tap and stop whatever
    /// the pipeline's latency.
    ///
    /// Written from main (the stop) and `videoOutputQueue` (the start and
    /// the finish), read on `videoOutputQueue`, so it sits behind a lock. It
    /// stays set after `isRecording` goes false, until the stop has drained.
    private struct RecordingWindow {
        let start: CMTime
        var stop: CMTime?
    }
    private let recordingWindowLock = NSLock()
    private var _recordingWindow: RecordingWindow?
    private var recordingWindow: RecordingWindow? {
        get {
            recordingWindowLock.lock()
            defer { recordingWindowLock.unlock() }
            return _recordingWindow
        }
        set {
            recordingWindowLock.lock()
            _recordingWindow = newValue
            recordingWindowLock.unlock()
        }
    }

    /// Audio captured inside the recording window before its first frame
    /// arrived. It is appended once the writer session opens on that frame,
    /// so a pipeline that delivers the picture late costs no sound. Also
    /// holds buffers the writer was not ready for, keeping capture order.
    /// Bounded by `maxPendingAudioSeconds`. `videoOutputQueue` only.
    private var pendingAudioBuffers: [CMSampleBuffer] = []
    private static let maxPendingAudioSeconds = 3.0

    /// The finalize a stop is holding back until the video pipeline has
    /// delivered every frame captured before the stop, with the timeout that
    /// gives up on the wait. `videoOutputQueue` only.
    private var pendingStopFinish: ((_ end: String) -> Void)?
    private var stopDrainTimeout: DispatchWorkItem?
    /// Longest a stop waits for the video pipeline. Cinematic extended
    /// delivers ~1.5s late on current iPhones; past this the clip ends on
    /// the last frame that did arrive, which is the pre-drain behaviour.
    private static let maxStopDrainSeconds = 2.5
    
    /// Completion handler for camera switch - called when first frame from new camera arrives
    private var switchCameraCompletion: (([String: Any]?, String?) -> Void)?
    
    /// Completion handler for camera initialization - called when first frame arrives
    private var initializationCompletion: (([String: Any]?, String?) -> Void)?
    
    /// Timeout timer for initialization (fallback if no frames arrive)
    private var initializationTimeoutTimer: Timer?
    
    private let sessionQueue = DispatchQueue(label: "com.divine_camera.session")
    private let videoOutputQueue = DispatchQueue(label: "com.divine_camera.videoOutput")
    
    init(
        textureRegistry: FlutterTextureRegistry,
        reclaimLogSink: (() -> Void)? = nil
    ) {
        self.textureRegistry = textureRegistry
        self.reclaimLogSink = reclaimLogSink
        super.init()
        checkCameraAvailability()
        #if os(iOS)
        registerAudioSessionInterruptionObserver()
        registerSubjectAreaChangeObserver()
        #endif
        registerCaptureSessionInterruptionObserver()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
    
    #if os(macOS)
    /// Checks which of the cameras in `MacCameras` are available.
    ///
    /// Mac cameras report no position, so "front" and "back" are assigned by
    /// order: "front" is the built-in camera (or an iPhone on a Mac without
    /// it) and "back" the next one, an iPhone.
    private func checkCameraAvailability() {
        let cameras = MacCameras.allowed()
        hasFrontCamera = !cameras.isEmpty
        hasBackCamera = cameras.count > 1
        DivineCameraLog.shared.debug(
            "[DivineCameraController] Camera availability: "
                + "front=\(hasFrontCamera), back=\(hasBackCamera)"
        )
    }
    #else
    /// Checks which cameras are available on the device.
    private func checkCameraAvailability() {
        // Check front camera
        let frontDiscoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .front
        )
        hasFrontCamera = !frontDiscoverySession.devices.isEmpty
        
        // Check front ultra-wide camera (iOS 13+, available on some iPads)
        if #available(iOS 13.0, *) {
            let frontUltraWideDiscoverySession = AVCaptureDevice.DiscoverySession(
                deviceTypes: [.builtInUltraWideCamera],
                mediaType: .video,
                position: .front
            )
            hasFrontUltraWideCamera = !frontUltraWideDiscoverySession.devices.isEmpty
        }
        
        // Check back cameras
        let backDiscoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .back
        )
        hasBackCamera = !backDiscoverySession.devices.isEmpty
        
        // Check ultra-wide camera (iOS 13+)
        if #available(iOS 13.0, *) {
            let ultraWideDiscoverySession = AVCaptureDevice.DiscoverySession(
                deviceTypes: [.builtInUltraWideCamera],
                mediaType: .video,
                position: .back
            )
            hasUltraWideCamera = !ultraWideDiscoverySession.devices.isEmpty
        }
        
        // Check telephoto camera
        let telephotoDiscoverySession = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInTelephotoCamera],
            mediaType: .video,
            position: .back
        )
        hasTelephotoCamera = !telephotoDiscoverySession.devices.isEmpty
        
        // Check for macro capability (iOS 15+ on devices with ultra-wide lens capable of macro)
        // Macro is typically available on ultra-wide lens on iPhone 13 Pro and later
        if #available(iOS 15.0, *) {
            if hasUltraWideCamera {
                // On iOS 15+, devices with ultra-wide can support macro mode
                // The ultra-wide lens on Pro models has minimum focus distance for macro
                if let ultraWideDevice = AVCaptureDevice.default(
                    .builtInUltraWideCamera,
                    for: .video,
                    position: .back
                ) {
                    // Check if the ultra-wide supports close focus (macro)
                    // Devices supporting macro typically have minimum focus distance < 0.5m
                    let format = ultraWideDevice.activeFormat
                    if format.autoFocusSystem == .phaseDetection || format.autoFocusSystem == .contrastDetection {
                        // Ultra-wide with autofocus can typically do macro
                        hasMacroCamera = true
                    }
                }
            }
        }
        
        DivineCameraLog.shared.debug("[DivineCameraController] Camera availability: front=\(hasFrontCamera), " +
              "frontUltraWide=\(hasFrontUltraWideCamera), back=\(hasBackCamera), " +
              "ultraWide=\(hasUltraWideCamera), telephoto=\(hasTelephotoCamera), macro=\(hasMacroCamera)")
        
        // Log virtual multi-camera device availability
        if #available(iOS 13.0, *) {
            let hasTriple = AVCaptureDevice.default(
                .builtInTripleCamera, for: .video, position: .back
            ) != nil
            let hasDualWide = AVCaptureDevice.default(
                .builtInDualWideCamera, for: .video, position: .back
            ) != nil
            let hasDual = AVCaptureDevice.default(
                .builtInDualCamera, for: .video, position: .back
            ) != nil
            DivineCameraLog.shared.debug("[DivineCameraController] Virtual devices: " +
                  "triple=\(hasTriple), dualWide=\(hasDualWide), dual=\(hasDual)")
        }
    }
    #endif

    #if os(iOS)
    /// Configures the audio session for video recording with proper Bluetooth headphone routing.
    ///
    /// When AVCaptureSession has an audio input, iOS defaults to routing audio output to the
    /// built-in speaker (not earpiece, not headphones) because it assumes the user wants to
    /// hear themselves during recording. This causes audio to come from the speaker even when
    /// Bluetooth headphones are connected.
    ///
    /// By explicitly setting ONLY allowBluetoothA2DP (without allowBluetooth), we tell iOS to:
    /// - Route audio playback to Bluetooth headphones in A2DP (music) mode
    /// - Use the built-in microphone for recording (NOT the Bluetooth mic)
    /// This prevents iOS from switching to HFP (phone call) mode which causes the
    /// "call started/ended" sounds on Bluetooth headsets.
    @discardableResult
    private func configureAudioSessionForRecording() -> Bool {
        let audioSession = AVAudioSession.sharedInstance()
        do {
            // Use playAndRecord category since we need both:
            // - Record: Microphone capture for video (uses built-in mic)
            // - Play: Playing selected sounds through Bluetooth headphones (uses A2DP)
            //
            // Options:
            // - defaultToSpeaker: Use speaker (not earpiece) when no headphones connected
            // - allowBluetoothA2DP: Route playback to Bluetooth in A2DP mode
            //
            // IMPORTANT: Do NOT include .allowBluetooth!
            // .allowBluetooth enables HFP (Hands-Free Profile) which:
            // - Triggers "call started/ended" sounds on headsets
            // - Switches to low-quality phone audio
            // - Routes microphone input through Bluetooth (not needed for video)
            //
            // Deactivate the current session first so any in-flight AVPlayer
            // (.playback category) fully releases its audio pipeline before we
            // switch categories. Without this, setCategory on an active session
            // can fail or the mic gets no samples because the session
            // transitions while still active.
            try? audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            // Mode picks the input processing:
            // - .videoRecording (default) applies system-level noise
            //   suppression tuned for direct capture, which keeps speech
            //   clean but treats sustained non-speech as noise and gates it
            //   away — that is what eats an instrument (#7796).
            // - .measurement is the mode Apple documents as minimising
            //   system-supplied signal processing, so music survives at its
            //   real level. It costs the camera-adjacent mic selection and
            //   level normalisation .videoRecording does for speech, which is
            //   why it is opt-in rather than the default.
            var mode = desiredAudioSessionMode
            do {
                try audioSession.setCategory(
                    .playAndRecord,
                    mode: mode,
                    options: audioSessionCategoryOptions
                )
            } catch {
                // A device that refuses .measurement must still record: the
                // outer catch returns false, and a false here means the clip
                // ships with no audio track at all — a far worse outcome than
                // the processing the user opted out of.
                guard mode != .videoRecording else { throw error }
                DivineCameraLog.shared.warning(
                    "Audio session rejected mode=\(mode.rawValue) "
                        + "(\(error.localizedDescription)) — falling back to "
                        + "videoRecording",
                    name: "DivineCamera.AudioSession"
                )
                mode = .videoRecording
                try audioSession.setCategory(
                    .playAndRecord,
                    mode: mode,
                    options: audioSessionCategoryOptions
                )
                // Stop asking for a mode this device refuses. Left set, the
                // reuse path in attachAudioToSessionIfNeeded() would read a
                // permanent mode mismatch and tear the audio capture session
                // down and back up before every recording, and its cheap
                // setActive(true) interruption recovery would never run
                // again. initialize() re-arms the preference, so the refusal
                // only latches for this capture session.
                prefersUnprocessedAudio = false
            }
            try audioSession.setActive(true)
            applyPreferredInput(to: audioSession)
            audioRouteNeedsUpdate = false
            DivineCameraLog.shared.info(
                "Audio session configured: A2DP playback, "
                    + "mic=\(preferredAudioInputId ?? "automatic"), mode=\(mode.rawValue)",
                name: "DivineCamera.AudioSession"
            )
            // Both callers have the audio capture session stopped here, which
            // a microphone change needs (see applyStereoInputLayout(to:)).
            // Interruption recovery can reconfigure under an open take; a mic
            // change there would switch the channel count mid-clip, so the
            // next attach after the take re-points it instead.
            if !isRecording, recordingWindow == nil {
                applyStereoInputLayout(to: audioSession)
            }
            return true
        } catch {
            DivineCameraLog.shared.error(
                "Failed to configure audio session: \(error.localizedDescription)",
                name: "DivineCamera.AudioSession"
            )
            return false
        }
    }

    /// Points the built-in microphones at the main camera: stereo with left
    /// and right matching its picture, or mono (see `StereoInputLayout`).
    ///
    /// Callers stop the audio capture session first. Changing the routed
    /// microphone's data source or polar pattern reconfigures the route, and
    /// a capture session left running across a route change keeps
    /// delivering buffers of digital silence (attachAudioToSessionIfNeeded()).
    /// `sessionQueue` only.
    private func applyStereoInputLayout(to session: AVAudioSession) {
        let outcome = StereoAudioInput.apply(
            desiredStereoInputLayout,
            session: session
        )
        appliedStereoInput = outcome.description
        if outcome.refused {
            isStereoRefused = true
        }
        // The next buffers may carry a different channel count; until one
        // arrives the recorder goes by the capture port's format instead.
        videoOutputQueue.async { [weak self] in
            self?.deliveredAudioChannelCount = nil
        }
        DivineCameraLog.shared.info(
            "Microphone input: \(appliedStereoInput), "
                + StereoAudioInput.routeDescription(session),
            name: "DivineCamera.AudioSession"
        )
    }

    /// Re-points the built-in microphones after the main camera changed
    /// (flip, dual camera on or off), off the record tap, where the capture
    /// restart would otherwise delay the whole recording.
    ///
    /// Leaves the microphone alone while the preview is paused or a countdown
    /// holds it closed, and while a take is open or still being written; the
    /// next attach re-points it then. `finalizing` is the main-queue
    /// `isFinalizingRecording`, read by the caller. `sessionQueue` only.
    private func refreshStereoInputAfterCameraChange(finalizing: Bool) {
        guard audioCaptureSession != nil, audioInput != nil, audioOutput != nil,
              !isPaused, !isAudioCaptureSuspended,
              !isRecording, !finalizing, recordingWindow == nil,
              StereoAudioInput.needsUpdate(
                desiredStereoInputLayout,
                session: AVAudioSession.sharedInstance()
              ) else { return }
        let attachStart = Date()
        let attached = attachAudioToSessionIfNeeded()
        // A successful attach proves the path is live, as in
        // resumeAudioCapture().
        if attached {
            audioInterrupted = false
        }
        DivineCameraLog.shared.info(
            "Re-pointed microphone after camera change: attached=\(attached), "
                + "path=\(lastAudioAttachPath), "
                + "attachMs=\(String(format: "%.0f", Date().timeIntervalSince(attachStart) * 1000))",
            name: "DivineCamera.AudioSession"
        )
    }

    /// Channels the audio capture port currently produces, for a recording
    /// that starts before the first buffer since the microphone selection
    /// last changed. `sessionQueue` only.
    private func audioCapturePortChannelCount() -> Int? {
        guard let port = audioInput?.ports.first(where: { $0.mediaType == .audio }),
              let format = port.formatDescription,
              let stream = CMAudioFormatDescriptionGetStreamBasicDescription(format) else {
            return nil
        }
        return Int(stream.pointee.mChannelsPerFrame)
    }

    /// Observe AVAudioSession interruptions (Spotify, phone calls, Siri,
    /// alarms). On `.began` we mark audio as interrupted so any in-flight
    /// recording stops trying to append audio buffers. On `.ended` with
    /// `.shouldResume` we attempt to reactivate the session and restart the
    /// audio capture session so the next recording (or the remainder of the
    /// current one) gets sound back.
    private func registerAudioSessionInterruptionObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioSessionInterruption(_:)),
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance()
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAudioRouteChange(_:)),
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance()
        )
    }

    /// A new input route can deliver a different channel count, so the
    /// count cached from the old route must not pick the next take's format.
    /// Until a buffer from the new route arrives the recorder goes by the
    /// capture port's format instead.
    @objc private func handleAudioRouteChange(_ notification: Notification) {
        videoOutputQueue.async { [weak self] in
            self?.deliveredAudioChannelCount = nil
        }
    }

    @objc private func handleAudioSessionInterruption(_ notification: Notification) {
        guard
            let info = notification.userInfo,
            let typeValue = info[AVAudioSessionInterruptionTypeKey] as? UInt,
            let type = AVAudioSession.InterruptionType(rawValue: typeValue)
        else { return }

        // Native-only event: reclaim the UI engine's diagnostics sink before
        // any logging below.
        reclaimLogSink?()

        switch type {
        case .began:
            // Access goes through the lock-backed `audioInterrupted`
            // accessor so cross-queue reads from `videoOutputQueue`
            // (captureOutput) see a consistent value.
            self.audioInterrupted = true
            DivineCameraLog.shared.warning(
                "AVAudioSession interruption began — audio capture paused "
                    + "(reason=\(Self.interruptionReasonDescription(info)))",
                name: "DivineCamera.AudioSession"
            )
        case .ended:
            let shouldResume: Bool = {
                guard let raw = info[AVAudioSessionInterruptionOptionKey] as? UInt else {
                    return false
                }
                return AVAudioSession.InterruptionOptions(rawValue: raw).contains(.shouldResume)
            }()
            DivineCameraLog.shared.info(
                "AVAudioSession interruption ended (shouldResume=\(shouldResume))",
                name: "DivineCamera.AudioSession"
            )
            // Always try to recover — even when shouldResume is false the
            // user can still press record again and we want a working session.
            // attachAudioToSessionIfNeeded() must run on sessionQueue (it
            // mutates capture-session state); the lock-backed
            // `audioInterrupted` accessor handles cross-queue safety.
            // Only clear `audioInterrupted` after a successful recovery —
            // otherwise `captureOutput` would resume appending audio from a
            // still-broken session and re-introduce the silent-AAC-track
            // failure this patch eliminates. If recovery fails, keep the
            // flag set so the next recording continues without audio.
            sessionQueue.async { [weak self] in
                guard let self = self else { return }
                // While paused (app locked / backgrounded) don't re-grab
                // the mic; resumePreview() recovers instead. While the
                // countdown holds it closed, resumeAudioCapture() or the
                // record tap recovers — the latter clears the stale flag
                // itself.
                guard !self.isPaused, !self.isAudioCaptureSuspended else { return }
                if self.attachAudioToSessionIfNeeded() {
                    self.audioInterrupted = false
                } else {
                    DivineCameraLog.shared.error(
                        "Audio recovery failed; next recording continues without audio",
                        name: "DivineCamera.AudioSession"
                    )
                }
            }
        @unknown default:
            break
        }
    }

    /// Human-readable interruption reason for the diagnostics log.
    /// `builtInMicMuted` (iPad hardware mic mute) silently kills capture
    /// and is invisible without this.
    private static func interruptionReasonDescription(
        _ info: [AnyHashable: Any]
    ) -> String {
        guard #available(iOS 14.5, *),
              let raw = info[AVAudioSessionInterruptionReasonKey] as? UInt else {
            return "unspecified"
        }
        if #available(iOS 17.0, *),
           AVAudioSession.InterruptionReason(rawValue: raw) == .routeDisconnected {
            return "routeDisconnected"
        }
        switch AVAudioSession.InterruptionReason(rawValue: raw) {
        case .default: return "default"
        case .builtInMicMuted: return "builtInMicMuted"
        default: return "raw(\(raw))"
        }
    }
    #endif

    /// Observe `AVCaptureSession` interruptions — the OS's authoritative
    /// signal that camera hardware access was revoked, most commonly
    /// `.videoDeviceNotAvailableInBackground` when the app backgrounds
    /// mid-capture (documented in `AVCaptureSession.h`). Unlike the audio
    /// interruption above, this is not scoped to a singleton — filter by
    /// object identity in the handler so the separate `audioCaptureSession`
    /// (also an `AVCaptureSession`) doesn't get misattributed.
    private func registerCaptureSessionInterruptionObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCaptureSessionWasInterrupted(_:)),
            name: AVCaptureSession.wasInterruptedNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleCaptureSessionInterruptionEnded(_:)),
            name: AVCaptureSession.interruptionEndedNotification,
            object: nil
        )
    }

    @objc private func handleCaptureSessionWasInterrupted(_ notification: Notification) {
        guard let session = notification.object as? AVCaptureSession,
              session === self.captureSession else { return }

        reclaimLogSink?()

        // Set synchronously, as the very first state change: this is what
        // closes the race against a buffer already in flight to the asset
        // writer. See the doc comment on `captureSessionInterrupted` for
        // why this has to be faster than pausePreview().
        captureSessionInterrupted = true

        let reason = Self.captureInterruptionReasonDescription(notification.userInfo)
        DivineCameraLog.shared.warning(
            "AVCaptureSession interrupted (reason=\(reason))",
            name: "DivineCamera.Lifecycle"
        )

        DispatchQueue.main.async { [weak self] in
            self?.salvageInterruptedRecording(reason: "capture session interrupted")
        }
    }

    /// Finalizes an in-progress recording that cannot continue because the
    /// app lost the camera, and pushes whatever was captured before the cut
    /// through the native auto-stop channel so it reaches Flutter as a
    /// normal saved clip — or, when nothing was captured, tells Flutter the
    /// recording is over. Reached from the capture-session interruption
    /// observer and from a genuine background transition in
    /// `pausePreview(releaseAudio: true)`; whichever lands first wins and the
    /// other is a no-op via `isRecording`.
    ///
    /// Must run on main. Every existing caller of stopRecording() does
    /// (Flutter's method channel dispatch, or autoStopRecording()'s own
    /// DispatchQueue.main.async timer), and serializing there is what keeps
    /// this finalize from racing a Dart-initiated stop landing at nearly the
    /// same moment — e.g. background, then immediately foreground and tap
    /// Stop.
    private func salvageInterruptedRecording(reason: String) {
        // A stop already waiting on the pipeline will not see another frame
        // either; finalize it now rather than on the drain timeout.
        finishStopDrainEarly(reason: "camera lost")
        guard isRecording else { return }
        DivineCameraLog.shared.info(
            "Recording interrupted (\(reason)) — finalizing whatever was "
                + "captured so far",
            name: "DivineCamera.Recording"
        )
        stopRecordingForEvent(drainPipeline: false) { [weak self] result, error in
            if result == nil {
                DivineCameraLog.shared.error(
                    "Recording interrupted with nothing to salvage: "
                        + "\(error ?? "unknown error")",
                    name: "DivineCamera.Recording"
                )
            }
            self?.sendAutoStopEvent(result: result)
        }
    }

    /// Finalizes a stop that is still waiting for the video pipeline, for
    /// when no further frame can arrive — the preview paused or the camera
    /// was lost. Without this the stop would sit out its drain timeout, and
    /// on a genuine background the encoder may not survive that long (#9210).
    private func finishStopDrainEarly(reason: String) {
        videoOutputQueue.async { [weak self] in
            self?.finishPendingStop(end: reason)
        }
    }

    @objc private func handleCaptureSessionInterruptionEnded(_ notification: Notification) {
        guard let session = notification.object as? AVCaptureSession,
              session === self.captureSession else { return }

        reclaimLogSink?()
        captureSessionInterrupted = false
        DivineCameraLog.shared.info(
            "AVCaptureSession interruption ended",
            name: "DivineCamera.Lifecycle"
        )
    }

    /// Human-readable `AVCaptureSession.InterruptionReason` for the
    /// diagnostics log. Mirrors `interruptionReasonDescription` above.
    private static func captureInterruptionReasonDescription(
        _ userInfo: [AnyHashable: Any]?
    ) -> String {
        #if os(macOS)
        // macOS posts interruptions without a reason key.
        return "unspecified"
        #else
        guard
            let raw = userInfo?[AVCaptureSessionInterruptionReasonKey] as? Int,
            let reason = AVCaptureSession.InterruptionReason(rawValue: raw)
        else { return "unspecified" }
        switch reason {
        case .videoDeviceNotAvailableInBackground:
            return "videoDeviceNotAvailableInBackground"
        case .audioDeviceInUseByAnotherClient:
            return "audioDeviceInUseByAnotherClient"
        case .videoDeviceInUseByAnotherClient:
            return "videoDeviceInUseByAnotherClient"
        case .videoDeviceNotAvailableWithMultipleForegroundApps:
            return "videoDeviceNotAvailableWithMultipleForegroundApps"
        case .videoDeviceNotAvailableDueToSystemPressure:
            return "videoDeviceNotAvailableDueToSystemPressure"
        default:
            return "raw(\(raw))"
        }
        #endif
    }

    /// Gets metadata for the currently active camera lens.
    private func getCurrentLensMetadata() -> [String: Any]? {
        guard let device = videoDevice else {
            return nil
        }
        return extractCameraMetadata(device: device, lensType: currentLensType)
    }
    
    /// Extracts metadata from an AVCaptureDevice.
    /// For C2PA compliance, only values that iOS actually provides are included.
    /// Estimated values (focalLength, sensorSize, minFocusDistance) are left as nil.
    private func extractCameraMetadata(device: AVCaptureDevice, lensType: String) -> [String: Any] {
        let format = device.activeFormat
        let formatDescription = format.formatDescription
        let dimensions = CMVideoFormatDescriptionGetDimensions(formatDescription)
        
        // iOS doesn't expose physical focal length directly
        // This would need to come from EXIF data of captured images
        let focalLength: Double? = nil

        #if os(iOS)
        // Aperture IS available on iOS via lensAperture property
        let aperture: Double = Double(device.lensAperture)

        var fieldOfView: Double? = nil

        // Field of view is available on the format
        let fov = format.videoFieldOfView
        if fov > 0 {
            fieldOfView = Double(fov)
        }

        // Try to get more accurate field of view from device formats
        if #available(iOS 13.0, *) {
            // Get geometric distortion corrected field of view if available
            if let videoFormat = device.formats.first(where: { $0 === format }) {
                fieldOfView = Double(videoFormat.videoFieldOfView)
            }
        }
        #else
        // macOS exposes no aperture, field of view or stabilization on the
        // capture device; report them as unknown rather than estimating.
        let aperture: Double = 0.0
        let fieldOfView: Double? = nil
        #endif

        // Min focus distance
        // Note: iOS doesn't expose actual minimum focus distance values.
        // For C2PA compliance, we leave this as nil rather than providing estimates.
        let minFocusDistance: Double? = nil

        // Optical stabilization
        #if os(iOS)
        let hasOpticalStabilization = device.activeFormat.isVideoStabilizationModeSupported(.cinematic) ||
                                      device.activeFormat.isVideoStabilizationModeSupported(.standard)
        #else
        let hasOpticalStabilization = false
        #endif

        // Sensor size - iOS doesn't expose actual sensor dimensions
        let sensorWidth: Double? = nil
        let sensorHeight: Double? = nil
        
        // Calculate 35mm equivalent focal length from field of view
        // This IS accurate as it's mathematically derived from FOV which iOS provides.
        // Formula: FOV = 2 * arctan(sensor_diagonal / (2 * focal_length))
        // For 35mm film: diagonal = 43.27mm
        // Therefore: focal_length_35mm = 43.27 / (2 * tan(FOV/2))
        var focalLengthEquivalent35mm: Double? = nil
        if let fov = fieldOfView, fov > 0 {
            let fovRadians = fov * .pi / 180.0
            let equivalent = 43.27 / (2.0 * tan(fovRadians / 2.0))
            focalLengthEquivalent35mm = equivalent
        }
        
        // Check if this is a multi-camera logical device
        #if os(iOS)
        var isLogicalCamera = false
        var physicalCameraIds: [String] = []
        if #available(iOS 13.0, *) {
            let physicalDevices = device.constituentDevices
            isLogicalCamera = physicalDevices.count > 1
            physicalCameraIds = physicalDevices.map { $0.uniqueID }
        }
        #else
        // macOS has no multi-camera logical devices.
        let isLogicalCamera = false
        let physicalCameraIds: [String] = []
        #endif
        
        // Camera unique identifier
        let cameraId = device.uniqueID
        
        #if os(iOS)
        // Exposure duration in seconds (live value)
        let exposureDuration = CMTimeGetSeconds(device.exposureDuration)

        // ISO sensitivity (live value)
        let iso = Double(device.iso)
        #else
        // macOS does not expose live exposure readings.
        let exposureDuration: Double = 0.0
        let iso: Double = 0.0
        #endif

        return [
            "lensType": lensType,
            "cameraId": cameraId,
            "focalLength": focalLength as Any,
            "focalLengthEquivalent35mm": focalLengthEquivalent35mm as Any,
            "aperture": aperture,
            "sensorWidth": sensorWidth as Any,
            "sensorHeight": sensorHeight as Any,
            "pixelArrayWidth": Int(dimensions.width),
            "pixelArrayHeight": Int(dimensions.height),
            "minFocusDistance": minFocusDistance as Any,
            "fieldOfView": fieldOfView as Any,
            "hasOpticalStabilization": hasOpticalStabilization,
            "isLogicalCamera": isLogicalCamera,
            "physicalCameraIds": physicalCameraIds,
            "exposureDuration": exposureDuration,
            "iso": iso
        ]
    }
    
    /// Returns a list of available lens types on this device.
    private func getAvailableLenses() -> [String] {
        // Dual capture runs the two wide cameras; other lenses would need
        // the session rebuilt without the second camera.
        if isDualCameraEnabled { return ["front", "back"] }
        var lenses: [String] = []
        if hasFrontCamera { lenses.append("front") }
        if hasFrontUltraWideCamera { lenses.append("frontUltraWide") }
        if hasBackCamera { lenses.append("back") }
        if hasUltraWideCamera { lenses.append("ultraWide") }
        if hasTelephotoCamera { lenses.append("telephoto") }
        if hasMacroCamera { lenses.append("macro") }
        return lenses
    }
    
    #if os(macOS)
    /// Gets the AVCaptureDevice for the specified lens type. Only "front"
    /// and "back" exist on a Mac; see `checkCameraAvailability()` for which is
    /// which.
    private func getDeviceForLensType(_ lensType: String) -> AVCaptureDevice? {
        let cameras = MacCameras.allowed()
        switch lensType {
        case "front":
            return cameras.first
        case "back":
            return cameras.count > 1 ? cameras[1] : nil
        default:
            return nil
        }
    }
    #else
    /// Gets the AVCaptureDevice for the specified lens type.
    private func getDeviceForLensType(_ lensType: String) -> AVCaptureDevice? {
        switch lensType {
        case "front":
            return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front)
        case "frontUltraWide":
            if #available(iOS 13.0, *) {
                return AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .front)
            }
            return nil
        case "back":
            // When auto lens switch is enabled, use virtual multi-camera
            // devices for smooth cross-fade transitions between lenses.
            if autoLensSwitchRequested {
                if #available(iOS 13.0, *) {
                    if let device = AVCaptureDevice.default(
                        .builtInTripleCamera, for: .video, position: .back
                    ) {
                        return device
                    }
                    if let device = AVCaptureDevice.default(
                        .builtInDualWideCamera, for: .video, position: .back
                    ) {
                        return device
                    }
                }
                if let device = AVCaptureDevice.default(
                    .builtInDualCamera, for: .video, position: .back
                ) {
                    return device
                }
            }
            return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        case "ultraWide":
            if #available(iOS 13.0, *) {
                return AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back)
            }
            return nil
        case "telephoto":
            return AVCaptureDevice.default(.builtInTelephotoCamera, for: .video, position: .back)
        case "macro":
            // Macro uses ultra-wide lens on iOS
            if #available(iOS 13.0, *) {
                return AVCaptureDevice.default(.builtInUltraWideCamera, for: .video, position: .back)
            }
            return nil
        default:
            return AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back)
        }
    }
    #endif

    /// Gets the position for the specified lens type.
    private func getPositionForLensType(_ lensType: String) -> AVCaptureDevice.Position {
        switch lensType {
        case "front", "frontUltraWide":
            return .front
        default:
            return .back
        }
    }

    /// Rotates a capture connection's frames to portrait on iOS, where the
    /// sensor is landscape while the phone is held upright. A Mac camera is
    /// mounted landscape, so rotating there would turn the picture sideways;
    /// macOS keeps the sensor orientation.
    private static func applyCaptureOrientation(to connection: AVCaptureConnection) {
        #if os(iOS)
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        #endif
    }
    
    /// Initializes the camera with the specified lens.
    private var videoQualityPreset: AVCaptureSession.Preset = .high

    /// Target H.264 bitrate in bits per second for the recording
    /// AVAssetWriter. Mirrors `DivineVideoQuality.bitrate` in
    /// `lib/src/models/video_quality.dart`.
    private var videoEncodingBitRate = 8_000_000

    /// Initializes the camera with the specified lens and video quality.
    func initialize(lens: String, videoQuality: String, enableScreenFlash: Bool = true, mirrorFrontCameraOutput: Bool = true, enableAutoLensSwitch: Bool = true, preferUnprocessedAudio: Bool = false, videoStabilizationMode: String = "off", completion: @escaping ([String: Any]?, String?) -> Void) {
        self.autoLensSwitchRequested = enableAutoLensSwitch
        self.prefersUnprocessedAudio = preferUnprocessedAudio
        #if os(iOS)
        // Applied when setupCamera configures the video connection, instead
        // of a separate reconfigure after the session is already running.
        // Unknown strings open with stabilization off.
        requestedStabilizationMode =
            Self.stabilizationMode(from: videoStabilizationMode) ?? .off
        #endif
        currentLensType = lens
        currentLens = getPositionForLensType(lens)
        resetPictureSettings()
        screenFlashFeatureEnabled = enableScreenFlash
        self.mirrorFrontCameraOutput = mirrorFrontCameraOutput
        
        // Fallback to available camera if requested lens is not available
        if getDeviceForLensType(currentLensType) == nil {
            // Try back camera first, then front
            if hasBackCamera {
                DivineCameraLog.shared.warning(
                    "Requested lens \(lens) not available, falling back to back camera",
                    name: "DivineCamera.Lifecycle"
                )
                currentLensType = "back"
                currentLens = .back
            } else if hasFrontCamera {
                DivineCameraLog.shared.warning(
                    "Requested lens \(lens) not available, falling back to front camera",
                    name: "DivineCamera.Lifecycle"
                )
                currentLensType = "front"
                currentLens = .front
            }
        }
        
        // Map video quality string to AVCaptureSession.Preset and target bitrate
        switch videoQuality {
        case "sd":
            videoQualityPreset = .medium
            videoEncodingBitRate = 2_000_000
        case "hd":
            videoQualityPreset = .hd1280x720
            videoEncodingBitRate = 4_000_000
        case "fhd":
            videoQualityPreset = .hd1920x1080
            videoEncodingBitRate = 8_000_000
        case "uhd":
            if #available(iOS 9.0, *) {
                videoQualityPreset = .hd4K3840x2160
            } else {
                videoQualityPreset = .hd1920x1080
            }
            videoEncodingBitRate = 20_000_000
        case "highest":
            videoQualityPreset = .high
            videoEncodingBitRate = 20_000_000
        case "lowest":
            videoQualityPreset = .low
            videoEncodingBitRate = 2_000_000
        default:
            videoQualityPreset = .hd1920x1080
            videoEncodingBitRate = 8_000_000
        }
        
        sessionQueue.async { [weak self] in
            self?.setupCamera(completion: completion)
        }
    }
    
    /// Sets up the camera session.
    private func setupCamera(completion: @escaping ([String: Any]?, String?) -> Void) {
        // NOTE: We do NOT explicitly configure AVAudioSession here.
        // AVCaptureSession automatically manages the audio session when an
        // audio input device is added below. Explicitly setting .playAndRecord
        // with .allowBluetooth/.allowBluetoothA2DP causes iOS to establish a
        // Bluetooth audio connection, which triggers spurious play/pause events
        // on connected devices (AirPods, Apple Watch) via MPRemoteCommandCenter.
        
        // Create capture session
        let session = AVCaptureSession()

        #if os(iOS)
        // CRITICAL: Disable automatic audio session configuration!
        // By default, AVCaptureSession automatically configures the audio session when
        // an audio input is added, which overrides our manual configuration and routes
        // audio output to the speaker instead of connected Bluetooth headphones.
        // Setting this to false lets us control the audio session ourselves.
        session.automaticallyConfiguresApplicationAudioSession = false
        #endif

        session.beginConfiguration()
        
        // Setup video input FIRST (before setting preset)
        guard let videoDevice = getDeviceForLensType(currentLensType) else {
            completion(nil, "No camera available for lens type: \(currentLensType)")
            return
        }
        
        if let error = configureSingleCameraSession(session, device: videoDevice) {
            completion(nil, error)
            return
        }

        // NOTE: AVCaptureAudioDataOutput is also added lazily in startRecording().
        
        // NOTE: MovieOutput is intentionally NOT added here during initialization.
        // AVCaptureMovieFileOutput conflicts with AVCaptureVideoDataOutput on some devices,
        // causing the video data output delegate to not receive frames.
        // MovieOutput will be added dynamically when recording starts and removed when it stops.
        
        session.commitConfiguration()
        
        // Get camera properties
        updateCameraProperties(device: videoDevice)

        #if os(iOS)
        // Apply the stabilization mode initialize asked for on the freshly
        // built video connection (a no-op while the mode is .off). A lens the
        // mode does not suit records with off, but the request is kept, so
        // switching to a lens that takes it turns it on.
        applyVideoStabilization()
        applyInitialWideZoom(device: videoDevice)
        #endif

        // Start session first so frames start flowing
        session.startRunning()
        self.captureSession = session

        #if os(macOS)
        // A Mac camera takes the session's format only once the session runs.
        // Read before that, its shape is whatever the camera had last, and
        // the preview was squeezed to it.
        updateCameraProperties(device: videoDevice)
        #endif
        
        // Debug: Check session and connection status
        DivineCameraLog.shared.debug("DivineCamera: Session running: \(session.isRunning)")
        if let connection = self.videoOutput?.connection(with: .video) {
            DivineCameraLog.shared.debug("DivineCamera: Video connection active: \(connection.isActive), enabled: \(connection.isEnabled)")
        } else {
            DivineCameraLog.shared.error("DivineCamera: No video connection available", name: "DivineCamera.Setup")
        }
        
        // Watchdog: Check if frames are flowing after 1 second
        // On some iOS devices/versions, AVCaptureSession can be "stuck" and not deliver frames
        // until it's restarted. This watchdog detects this condition and restarts the session.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            guard let self = self else { return }

            // Native-only event (watchdog timer, no method call): reclaim the
            // UI engine's diagnostics sink before the watchdog breadcrumbs.
            self.reclaimLogSink?()

            self.pixelBufferLock.lock()
            let hasReceivedFrames = self.pixelBufferRef != nil
            self.pixelBufferLock.unlock()
            
            if !hasReceivedFrames {
                DivineCameraLog.shared.warning("DivineCamera: WATCHDOG - no frames received after 1s, restarting session", name: "DivineCamera.Setup")
                self.sessionQueue.async { [weak self] in
                    guard let self = self, let session = self.captureSession else { return }
                    
                    // Stop and restart the session to "kick" it
                    session.stopRunning()

                    // Brief pause before restarting
                    self.sessionQueue.asyncAfter(deadline: .now() + 0.1) { [weak self] in
                        guard let self = self, let session = self.captureSession else { return }
                        session.startRunning()
                        DivineCameraLog.shared.debug("DivineCamera: ✅ Session restarted by watchdog")
                    }
                }
            } else {
                DivineCameraLog.shared.debug("DivineCamera: ✅ Watchdog: Frames are flowing normally")
            }
        }
        
        // Register texture after session is running
        textureId = textureRegistry.register(self)
        DivineCameraLog.shared.debug("DivineCamera: Registered texture with ID: \(textureId)")
        
        // NOTE: AVAssetWriter (VideoToolbox) and audio stack (AudioToolbox)
        // pre-warming used to live here, but doing dlopen() on a background
        // queue while Main is still wiring up the camera page causes dyld to
        // post process-wide image-load notifications that block Main on its
        // next lazy symbol bind — that was the original 1s freeze on open.
        //
        // Both pre-warms now run from AppDelegate at app launch instead, so
        // by the time the user reaches the camera page everything is warm
        // and Main is not blocked.
        
        // Store completion handler to call when first frame arrives
        // This ensures the camera is truly delivering frames before we report success
        self.initializationCompletion = completion
        
        // Set a timeout in case frames don't arrive (fallback to complete anyway)
        DispatchQueue.main.async { [weak self] in
            self?.initializationTimeoutTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
                // Native-only entry (init-timeout timer, no method call): the
                // first-frame caller reclaims at captureOutput, but the
                // once-only guard means that never runs on the timeout path.
                self?.reclaimLogSink?()
                self?.completeInitializationIfNeeded(timedOut: true)
            }
        }
    }
    
    /// Adds the main camera's input, preset, video data output, photo output
    /// and optional preview-optimized output to a single-camera `session`
    /// inside its configuration block. Returns an error message when the
    /// camera cannot be added; the caller still owns the commit.
    private func configureSingleCameraSession(
        _ session: AVCaptureSession,
        device videoDevice: AVCaptureDevice
    ) -> String? {
        self.videoDevice = videoDevice

        do {
            let videoInput = try AVCaptureDeviceInput(device: videoDevice)
            
            // Add input before setting preset
            if session.canAddInput(videoInput) {
                session.addInput(videoInput)
                self.videoInput = videoInput
            } else {
                return "Cannot add video input"
            }
            
            // Now set preset AFTER adding input - try requested quality with fallback
            let presetsToTry: [AVCaptureSession.Preset] = [
                videoQualityPreset,
                .hd4K3840x2160,
                .hd1920x1080,
                .hd1280x720,
                .high,
                .medium,
                .low
            ]
            
            var presetSet = false
            for preset in presetsToTry {
                if session.canSetSessionPreset(preset) {
                    session.sessionPreset = preset
                    if preset != videoQualityPreset {
                        DivineCameraLog.shared.warning(
                            "Requested capture preset not supported, falling back to: \(preset.rawValue)",
                            name: "DivineCamera.Lifecycle"
                        )
                    }
                    presetSet = true
                    break
                }
            }
            
            if !presetSet {
                DivineCameraLog.shared.warning(
                    "Could not set any preferred capture preset",
                    name: "DivineCamera.Lifecycle"
                )
            }
        } catch {
            return "Failed to create video input: \(error.localizedDescription)"
        }
        
        // NOTE: Audio input/output are intentionally NOT added here.
        // AudioToolbox + AVAudioSession.setCategory trigger dyld image-load
        // notifications + an XPC roundtrip to mediaserverd, which freezes the
        // main thread on the first camera open. We add them lazily in
        // startRecording() instead, mirroring flutter's camera_avfoundation
        // plugin (setUpCaptureSessionForAudioIfNeeded). The session preset
        // remains video-only, audio gets attached when the user actually records.
        
        // Setup video output for preview
        let videoOutput = AVCaptureVideoDataOutput()
        videoOutput.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        // Don't discard late frames - we need them for the texture
        videoOutput.alwaysDiscardsLateVideoFrames = false
        
        // Use a dedicated queue for video output to avoid blocking the session queue
        videoOutput.setSampleBufferDelegate(self, queue: videoOutputQueue)
        
        if session.canAddOutput(videoOutput) {
            session.addOutput(videoOutput)
            self.videoOutput = videoOutput
            DivineCameraLog.shared.debug("DivineCamera: Video output added successfully")
            
            // Set video orientation to portrait
            if let connection = videoOutput.connection(with: .video) {
                DivineCameraLog.shared.debug("DivineCamera: Video connection established")
                Self.applyCaptureOrientation(to: connection)
                // Mirror pixels only for front camera when mirrorFrontCameraOutput is enabled
                // When mirrored here, Flutter doesn't need to apply preview transform
                // When NOT mirrored here, Flutter applies visual transform for selfie preview
                if connection.isVideoMirroringSupported {
                    let isFront = currentLens == .front
                    connection.isVideoMirrored = isFront && mirrorFrontCameraOutput
                }
            }
        } else {
            DivineCameraLog.shared.error("DivineCamera: Cannot add video output to session", name: "DivineCamera.Setup")
        }

        // Still-photo output for single-frame (stop-motion) capture. Safe to add
        // here: AVCapturePhotoOutput does not conflict with the video data output.
        let photoOutput = AVCapturePhotoOutput()
        if session.canAddOutput(photoOutput) {
            session.addOutput(photoOutput)
            self.photoOutput = photoOutput
            if let connection = photoOutput.connection(with: .video) {
                Self.applyCaptureOrientation(to: connection)
                if connection.isVideoMirroringSupported {
                    let isFront = currentLens == .front
                    connection.isVideoMirrored = isFront && mirrorFrontCameraOutput
                }
            }
            DivineCameraLog.shared.debug("DivineCamera: Photo output added successfully")
        } else {
            DivineCameraLog.shared.error("DivineCamera: Cannot add photo output to session", name: "DivineCamera.Setup")
        }

        // Optional preview-optimized output (iOS 17+). A second, preview-sized
        // data output carries `.previewOptimized`, so the live preview stays
        // smooth and does not jump when recording starts. `videoOutput` keeps
        // the user-selected overscan mode for the recorded file. Added AFTER the
        // photo output so that, on any device with an output-count limit, the
        // existing photo capture wins and this optional output falls back to the
        // single-output preview path.
        setupPreviewOptimizedOutputIfPossible(session: session)
        return nil
    }

    #if os(iOS)
    /// Starts a virtual multi-camera device at 1.0x (the wide lens). Native
    /// zoom 1.0 is the ultra-wide (0.5x) on those devices.
    private func applyInitialWideZoom(device: AVCaptureDevice) {
        guard nativeToUserZoomScale < 1.0 else { return }
        let nativeWideZoom = 1.0 / nativeToUserZoomScale  // 2.0 for triple/dualWide
        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = nativeWideZoom
            device.unlockForConfiguration()
            currentZoom = 1.0
        } catch {
            DivineCameraLog.shared.warning("DivineCamera: Failed to set initial zoom to 1.0x: \(error.localizedDescription)", name: "DivineCamera.Setup")
        }
    }

    /// Lets a multi-lens camera change lenses only when the zoom changes.
    ///
    /// By default iOS also changes lenses on its own: when the subject comes
    /// closer than the main lens can focus, it moves to the ultra-wide and
    /// crops it to the same framing, and back when the subject moves away.
    /// The picture jumps each time, also in the middle of a take. A zoom
    /// change can still pick the ultra-wide for a close subject; otherwise a
    /// close-up needs 0.5x.
    private func restrictLensSwitchingToZoom(device: AVCaptureDevice) {
        // A single-lens camera reports `.unsupported`, and setting a
        // behavior on it raises an Objective-C exception.
        guard device.primaryConstituentDeviceSwitchingBehavior != .unsupported else { return }
        // Also when locking fails: the log then shows the switches it let through.
        observeActiveLens(of: device)
        do {
            try device.lockForConfiguration()
        } catch {
            DivineCameraLog.shared.warning(
                "Failed to restrict lens switching to zoom changes: \(error.localizedDescription)",
                name: "DivineCamera.Lens"
            )
            return
        }
        defer { device.unlockForConfiguration() }
        // Some cameras raise an exception here although the guard above
        // passed (iPhone19,4, #11860). They keep switching lenses on their own.
        do {
            try DivineCameraLensSwitching.setSwitchingBehavior(
                .restricted,
                conditions: .videoZoomChanged,
                on: device
            )
        } catch {
            DivineCameraLog.shared.warning(
                "Camera rejected restricting lens switching to zoom changes "
                    + "(\(Self.lensSwitchingDescription(of: device))): \(error.localizedDescription)",
                name: "DivineCamera.Lens"
            )
            return
        }
        DivineCameraLog.shared.debug("Lens switching restricted to zoom changes", name: "DivineCamera.Lens")
    }

    /// The device's lenses and switching state, for a report of a camera
    /// that rejected a switching behavior.
    private static func lensSwitchingDescription(of device: AVCaptureDevice) -> String {
        "type=\(device.deviceType.rawValue), "
            + "constituents=\(device.constituentDevices.map(\.deviceType.rawValue)), "
            + "fallbacks=\(device.supportedFallbackPrimaryConstituentDevices.map(\.deviceType.rawValue)), "
            + "behavior=\(device.primaryConstituentDeviceSwitchingBehavior.rawValue), "
            + "activeBehavior=\(device.activePrimaryConstituentDeviceSwitchingBehavior.rawValue)"
    }

    /// Logs every lens change of a multi-lens camera, so a report of the
    /// picture jumping can say whether the camera changed lenses.
    private func observeActiveLens(of device: AVCaptureDevice) {
        guard activeLensObservedDevice !== device else { return }
        activeLensObservedDevice = device
        activeLensObservation = device.observe(\.activePrimaryConstituent, options: [.new]) { device, _ in
            let lens = device.activePrimaryConstituent?.deviceType.rawValue ?? "none"
            DivineCameraLog.shared.info(
                "Active lens: \(lens), native zoom \(device.videoZoomFactor)",
                name: "DivineCamera.Lens"
            )
        }
    }
    #endif

    /// Lazily sets up a SEPARATE AVCaptureSession for audio capture and starts
    /// it. This is the two-session pattern used by flutter's camera_avfoundation
    /// plugin. Why two sessions:
    ///
    /// - Adding an audio input to the running video session causes a pipeline
    ///   reconfiguration → black-frame stall on the preview + Main-thread
    ///   freeze (~200-500ms) the first time it happens.
    /// - A dedicated audio session runs in parallel and only does audio work,
    ///   so attaching/starting it never disturbs the video preview.
    /// - The audio sample buffer delegate routes samples to the AVAssetWriter
    ///   exactly like before — so the recording output is unchanged.
    ///
    /// Both sessions have automaticallyConfiguresApplicationAudioSession = false
    /// and we manage AVAudioSession ourselves via configureAudioSessionForRecording().
    ///
    /// Returns true if audio is available, false if the user denied permission
    /// or no audio device exists. Returning false is non-fatal — recording
    /// continues without audio (matches the previous behaviour).
    private func attachAudioToSessionIfNeeded() -> Bool {
        // Already set up with input/output wired to a capture session?
        //
        // Two recovery cases on this path:
        //   1. Category drift — the feed's AVPlayer can reset the shared
        //      session to .playback between recordings. We must do a full
        //      reconfigure (deactivate + setCategory + activate).
        //   2. Audio interruption (e.g. Spotify briefly took over) — the
        //      category stays .playAndRecord but iOS deactivates our
        //      session and stops the audio AVCaptureSession. We must
        //      reactivate (setActive(true) only) before restarting capture.
        //
        // IMPORTANT: do NOT call configureAudioSessionForRecording() when
        // the category is already correct. Its setActive(false) step
        // silently breaks the audio route while the audio AVCaptureSession
        // is running — buffers keep flowing but contain digital silence,
        // producing a recording with a valid AAC track that has no sound.
        if let existing = self.audioCaptureSession,
           self.audioInput != nil,
           self.audioOutput != nil {
            #if os(macOS)
            // macOS has no shared AVAudioSession to drift or be interrupted;
            // the capture session only needs to be running.
            self.lastAudioEntryRoute = "running=\(existing.isRunning)"
            self.lastAudioAttachPath = existing.isRunning ? "warm" : "restart"
            if !existing.isRunning {
                existing.startRunning()
            }
            return true
            #else
            let session = AVAudioSession.sharedInstance()
            // Mode is part of the contract, not just category: a session left
            // on .videoRecording would keep gating instruments away even
            // though the user asked for unprocessed capture (#7796).
            let needsReconfigure = session.category != .playAndRecord
                || session.mode != desiredAudioSessionMode
                || audioRouteNeedsUpdate
            self.lastAudioEntryRoute = "category=\(session.category.rawValue)"
                + ",mode=\(session.mode.rawValue)"
                + ",running=\(existing.isRunning)"
            self.lastAudioAttachPath = needsReconfigure
                ? "reconfigure" : (existing.isRunning ? "warm" : "restart")
            if needsReconfigure {
                // CRITICAL: stop the audio AVCaptureSession before the
                // setActive(false)/setActive(true) cycle inside
                // configureAudioSessionForRecording(). If we don't, the
                // capture session keeps the now-stale audio route attached
                // and continues delivering buffers that contain only
                // digital silence — producing a recording with a valid
                // AAC track that has no sound.
                let wasRunning = existing.isRunning
                if wasRunning {
                    existing.stopRunning()
                }
                let configured = configureAudioSessionForRecording()
                if !configured {
                    return false
                }
                // After a successful reconfigure, restart the dedicated
                // audio capture session whenever it is not running — not
                // just when it happened to be running before stopRunning().
                // An interruption / category drift can leave the session
                // already stopped on entry, in which case `wasRunning`
                // is false but we still need to bring it back up so the
                // next recording actually captures audio.
                if !existing.isRunning {
                    existing.startRunning()
                }
            } else {
                // Recover from interruption: setActive(true) is a no-op when
                // the session is already active, but reactivates it after
                // an interruption (Spotify, phone call, Siri, etc.).
                do {
                    try session.setActive(true)
                } catch {
                    DivineCameraLog.shared.error(
                        "setActive(true) on existing audio session failed: "
                            + "\(error.localizedDescription)",
                        name: "DivineCamera.AudioSession"
                    )
                    return false
                }
                // A camera flip or a dual-camera toggle since the last
                // attach leaves the built-in microphones facing the old
                // camera. Re-point them with the capture session stopped,
                // the same order the reconfigure above keeps, and never
                // under an open take, which would lose its sound mid-clip.
                if !self.isRecording, self.recordingWindow == nil,
                   StereoAudioInput.needsUpdate(
                    desiredStereoInputLayout,
                    session: session
                   ) {
                    self.lastAudioAttachPath = "repoint"
                    if existing.isRunning {
                        existing.stopRunning()
                    }
                    applyStereoInputLayout(to: session)
                }
                if !existing.isRunning {
                    existing.startRunning()
                }
            }
            return true
            #endif
        }

        #if os(macOS)
        self.lastAudioEntryRoute = "running=\(self.audioCaptureSession?.isRunning ?? false)"
        self.lastAudioAttachPath = "build"
        #else
        // Make sure the AVAudioSession category is set.
        // DivineCameraPlugin.preWarmFrameworks() runs at plugin registration
        // and should already have done this; calling it again is cheap when warm.
        //
        // Propagate failure: if setCategory / setActive fails on the cold
        // path, the dedicated audio capture session would still be built
        // and started below, but with no working AVAudioSession the
        // captured buffers would be silent. Returning false here keeps
        // the new `audioReady` contract honest — the recording proceeds
        // without an audio track instead of producing a silent AAC track.
        let entrySession = AVAudioSession.sharedInstance()
        let entryRunning = self.audioCaptureSession?.isRunning ?? false
        self.lastAudioEntryRoute = "category=\(entrySession.category.rawValue)"
            + ",mode=\(entrySession.mode.rawValue),running=\(entryRunning)"
        self.lastAudioAttachPath = "build"
        if !configureAudioSessionForRecording() {
            return false
        }
        #endif

        let session = self.audioCaptureSession ?? AVCaptureSession()
        #if os(iOS)
        session.automaticallyConfiguresApplicationAudioSession = false
        #endif
        session.beginConfiguration()
        
        // Audio input
        if self.audioInput == nil {
            let device = self.audioDevice ?? AVCaptureDevice.default(for: .audio)
            guard let audioDevice = device else {
                DivineCameraLog.shared.warning(
                    "No audio device available — recording without audio",
                    name: "DivineCamera.Audio"
                )
                session.commitConfiguration()
                return false
            }
            self.audioDevice = audioDevice
            do {
                let input = try AVCaptureDeviceInput(device: audioDevice)
                if session.canAddInput(input) {
                    session.addInput(input)
                    self.audioInput = input
                } else {
                    DivineCameraLog.shared.error(
                        "Cannot add audio input to audio session",
                        name: "DivineCamera.Audio"
                    )
                    session.commitConfiguration()
                    return false
                }
            } catch {
                DivineCameraLog.shared.error(
                    "Failed to create audio input: \(error.localizedDescription)",
                    name: "DivineCamera.Audio"
                )
                session.commitConfiguration()
                return false
            }
        }
        
        // Audio output
        if self.audioOutput == nil {
            let output = AVCaptureAudioDataOutput()
            output.setSampleBufferDelegate(self, queue: videoOutputQueue)
            if session.canAddOutput(output) {
                session.addOutput(output)
                self.audioOutput = output
            } else {
                DivineCameraLog.shared.error(
                    "Cannot add audio output to audio session",
                    name: "DivineCamera.Audio"
                )
                session.commitConfiguration()
                return false
            }
        }
        
        session.commitConfiguration()
        self.audioCaptureSession = session
        
        // Start the audio session. This does NOT touch the video session and
        // therefore does NOT cause a preview reconfiguration / black frame.
        if !session.isRunning {
            session.startRunning()
        }
        
        return true
    }
    
    /// Completes initialization when first frame is received or timeout occurs.
    /// This ensures Flutter is notified only when the camera is truly delivering frames.
    private func completeInitializationIfNeeded(timedOut: Bool = false) {
        // Cancel timeout timer
        initializationTimeoutTimer?.invalidate()
        initializationTimeoutTimer = nil
        
        // Only complete once
        guard let completion = initializationCompletion else { return }
        initializationCompletion = nil
        
        if timedOut {
            DivineCameraLog.shared.debug("DivineCamera: ⚠️ Initialization completed via timeout (frames may not be flowing)")
        } else {
            DivineCameraLog.shared.debug("DivineCamera: ✅ Initialization completed - first frame received")
        }
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            var state = self.getCameraState()
            state["textureId"] = self.textureId
            DivineCameraLog.shared.debug("DivineCamera: Returning state with textureId: \(self.textureId)")
            completion(state, nil)
        }
        
        // Pre-build the dedicated audio capture session 1s after the first
        // frame. attachAudioToSessionIfNeeded() takes ~1.4s on older A9/A10
        // iPads (AVAudioSession.setCategory + AudioToolbox dlopen + the
        // synchronous startRunning() call); doing it lazily on the first
        // record tap is what was causing the recording-start lag.
        //
        // Why DEFERRED 1s after first frame and not in setupCamera() or
        // immediately on first frame: AudioToolbox dlopen + lazy symbol
        // binds on a background queue while Main is wiring up the camera
        // page reproduces the freeze fixed in PR #3219. By 1s after the
        // first frame, Main has finished page setup, the page-transition
        // animation is done, and the dyld notifications can no longer
        // block visible UI.
        //
        // Side effect: iOS shows the orange microphone indicator dot in
        // the status bar shortly after the camera page opens (TikTok,
        // Instagram, and Snapchat all behave the same way).
        sessionQueue.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            // Skip when the preview was paused before the pre-build fired
            // (locked / backgrounded within 1s of the first frame) —
            // attaching would grab the mic while the app isn't visible.
            // resumePreview() / startRecording() attach on demand instead.
            // Likewise when a countdown already closed the mic: reopening
            // it here would put the beeps back on the input path.
            guard let self = self, !self.isPaused, !self.isAudioCaptureSuspended else {
                return
            }
            _ = self.attachAudioToSessionIfNeeded()
        }
    }
    
    /// Updates camera properties from the device.
    private func updateCameraProperties(device: AVCaptureDevice) {
        #if os(macOS)
        // Mac cameras have no programmatic zoom and no flash; the front
        // camera's screen flash is an iPhone feature.
        nativeToUserZoomScale = 1.0
        minZoom = 1.0
        maxZoom = 1.0
        currentZoom = 1.0
        hasFlash = device.hasFlash
        isFocusPointSupported = device.isFocusPointOfInterestSupported
        isExposurePointSupported = device.isExposurePointOfInterestSupported

        // The timer of a tap no longer acts on a camera that was left, so one
        // used again starts from the middle here.
        if (try? device.lockForConfiguration()) != nil {
            centerMeteringPoints(on: device)
            resumeContinuousMetering(on: device)
            device.unlockForConfiguration()
        }

        // Mac cameras are mounted landscape and frames are not rotated.
        let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        aspectRatio = CGFloat(dimensions.width) / CGFloat(dimensions.height)
        DivineCameraLog.shared.debug("Camera aspect ratio (landscape): \(aspectRatio) from dimensions: \(dimensions.width)x\(dimensions.height)")
        #else
        if autoLensSwitchRequested {
            // Only `.locked` would narrow the zoom range read below;
            // `.restricted` keeps it.
            restrictLensSwitchingToZoom(device: device)
            // Determine scale factor for virtual multi-camera devices.
            // builtInTripleCamera and builtInDualWideCamera include ultra-wide
            // where native videoZoomFactor 1.0 = ultra-wide (0.5x in iOS Camera app)
            // and native 2.0 = wide angle (1.0x).
            if #available(iOS 13.0, *) {
                if device.deviceType == .builtInTripleCamera ||
                   device.deviceType == .builtInDualWideCamera {
                    nativeToUserZoomScale = 0.5
                } else {
                    nativeToUserZoomScale = 1.0
                }
            } else {
                nativeToUserZoomScale = 1.0
            }
            // Use full zoom range including ultra-wide on virtual
            // multi-camera devices (e.g. builtInTripleCamera).
            // Convert native zoom values to user-facing values.
            minZoom = device.minAvailableVideoZoomFactor * nativeToUserZoomScale
            // Use the full hardware zoom range (mirrors the stock camera).
            // Beyond the optical max this is digital zoom and gets soft.
            maxZoom = device.maxAvailableVideoZoomFactor * nativeToUserZoomScale
        } else {
            // No auto lens switch - clamp to 1.0 to prevent native
            // lens switching on virtual multi-camera devices.
            nativeToUserZoomScale = 1.0
            minZoom = 1.0
            // Use the live available max (mirrors the auto-lens branch and
            // setZoomLevel) rather than the static format max, so a runtime
            // restriction that lowers the ceiling isn't briefly over-advertised.
            maxZoom = device.maxAvailableVideoZoomFactor
        }
        currentZoom = device.videoZoomFactor * nativeToUserZoomScale
        // Front camera has "flash" via screen brightness when feature is enabled
        hasFlash = device.hasFlash || (screenFlashFeatureEnabled && currentLens == .front)
        isFocusPointSupported = device.isFocusPointOfInterestSupported
        isExposurePointSupported = device.isExposurePointOfInterestSupported
        
        // Calculate aspect ratio from the active format dimensions
        // This is the actual camera sensor output size
        let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        // dimensions.width is the longer side (landscape), height is shorter
        // For portrait mode, we swap to get 9:16 ratio
        aspectRatio = CGFloat(dimensions.height) / CGFloat(dimensions.width)
        DivineCameraLog.shared.debug("Camera aspect ratio (portrait): \(aspectRatio) from dimensions: \(dimensions.height)x\(dimensions.width)")
        // Every device change lands here, so the user's picture settings
        // follow the new camera. It meters first: held locks wait until it
        // has settled.
        meteringGate.bind(deviceID: device.uniqueID)
        // A camera keeps the point tapped when it was last in use.
        releaseTappedPoint(on: device)
        applyPictureSettings(to: device)
        #endif
    }
    
    /// Switches to a different camera lens.
    func switchCamera(lens: String, completion: @escaping ([String: Any]?, String?) -> Void) {
        // Disable screen flash and auto-flash when switching cameras
        disableScreenFlash()
        disableAutoFlashTorch()
        isAutoFlashMode = false

        // The other camera meters its own scene, so a flip starts from auto.
        // Here on main, like every other write of these settings: on the
        // session queue it would race with `setPictureSettings`.
        if getPositionForLensType(lens) != currentLens {
            resetPictureSettings()
        }

        #if os(iOS)
        // Both cameras already run: a flip swaps their roles instead.
        if isDualCameraEnabled {
            sessionQueue.async { [weak self] in
                self?.swapDualCameras(completion: completion)
            }
            return
        }
        #endif
        
        #if os(iOS)
        // Read here on main, where a stop sets it.
        let finalizing = isFinalizingRecording
        #endif
        sessionQueue.async { [weak self] in
            guard let self = self, let session = self.captureSession else {
                completion(nil, "Session not available")
                return
            }
            
            // Checked first, so a camera that left keeps the lens in use.
            guard let newDevice = self.getDeviceForLensType(lens) else {
                completion(nil, "Lens \(lens) is not available on this device")
                return
            }

            session.beginConfiguration()

            #if os(iOS)
            // Slow motion chose the old camera's format by hand: the new one
            // starts at normal speed, and Dart asks again where it can.
            self.leaveSlowMotion(session, restoringCamera: false)
            #endif

            // Remove old input
            if let oldInput = self.videoInput {
                session.removeInput(oldInput)
            }
            
            // Add new input
            do {
                let newInput = try AVCaptureDeviceInput(device: newDevice)
                
                // First try to add input with current preset
                if session.canAddInput(newInput) {
                    session.addInput(newInput)
                } else {
                    // Current preset may not be supported by new camera (e.g., UHD on front camera)
                    // Try fallback presets
                    let fallbackPresets: [AVCaptureSession.Preset] = [
                        .hd4K3840x2160,
                        .hd1920x1080,
                        .hd1280x720,
                        .high,
                        .medium,
                        .low
                    ]
                    
                    var success = false
                    for preset in fallbackPresets {
                        if session.canSetSessionPreset(preset) {
                            session.sessionPreset = preset
                            if session.canAddInput(newInput) {
                                session.addInput(newInput)
                                DivineCameraLog.shared.debug("[DivineCameraController] Camera switch: preset fallback to \(preset.rawValue)")
                                success = true
                                break
                            }
                        }
                    }
                    
                    if !success {
                        // Re-add old input if all fallbacks failed
                        if let oldInput = self.videoInput {
                            session.addInput(oldInput)
                        }
                        session.commitConfiguration()
                        completion(nil, "Cannot add video input for new camera")
                        return
                    }
                }

                // Only now, so a failed input change keeps the old lens.
                self.currentLensType = lens
                self.currentLens = self.getPositionForLensType(lens)
                self.videoInput = newInput
                self.videoDevice = newDevice
                #if os(iOS)
                self.updateCameraProperties(device: newDevice)
                #endif

                // Orient the new connections, and mirror the front camera
                // when mirrorFrontCameraOutput is enabled.
                self.applyVideoConnectionSettings()
            } catch {
                // Re-add old input if failed
                if let oldInput = self.videoInput {
                    session.addInput(oldInput)
                }
                session.commitConfiguration()
                completion(nil, "Failed to switch camera: \(error.localizedDescription)")
                return
            }
            
            session.commitConfiguration()

            #if os(macOS)
            // The new camera has the session's format only from here on.
            self.updateCameraProperties(device: newDevice)
            #endif

            #if os(iOS)
            // The new device/format may support a different set of
            // stabilization modes, so re-apply the requested mode.
            self.applyVideoStabilization()

            // Set zoom to 1.0x (wide angle) for virtual multi-camera devices
            // after switching cameras, so it matches the Dart side expectation.
            if self.nativeToUserZoomScale < 1.0 {
                let nativeWideZoom = 1.0 / self.nativeToUserZoomScale
                do {
                    try newDevice.lockForConfiguration()
                    newDevice.videoZoomFactor = nativeWideZoom
                    newDevice.unlockForConfiguration()
                    self.currentZoom = 1.0
                } catch {
                    DivineCameraLog.shared.warning("DivineCamera: Failed to set zoom after camera switch: \(error.localizedDescription)", name: "DivineCamera.Setup")
                }
            }

            // The other camera faces the other way, and so must the stereo
            // image. A no-op when the lens kept its position.
            self.refreshStereoInputAfterCameraChange(finalizing: finalizing)
            #endif

            // Store completion to be called when first frame arrives from new camera.
            // This ensures Flutter gets the new lens state only after the texture
            // already shows a frame from the new camera, preventing mirror glitches.
            self.switchCameraCompletion = { [weak self] state, error in
                DispatchQueue.main.async {
                    guard let self = self else { return }
                    completion(self.getCameraState(), nil)
                }
            }
        }
    }
    
    // MARK: - Dual camera

    /// Whether the device can run its front and back wide camera at once.
    ///
    /// Needs an `AVCaptureMultiCamSession` (iPhone XS / XR and later) and a
    /// supported multi-camera device set holding both wide cameras. Never on
    /// macOS.
    private lazy var isDualCameraSupported: Bool = {
        #if os(iOS)
        guard AVCaptureMultiCamSession.isMultiCamSupported else { return false }
        let discovery = AVCaptureDevice.DiscoverySession(
            deviceTypes: [.builtInWideAngleCamera],
            mediaType: .video,
            position: .unspecified
        )
        return discovery.supportedMultiCamDeviceSets.contains { set in
            set.contains { $0.position == .back } && set.contains { $0.position == .front }
        }
        #else
        return false
        #endif
    }()

    /// The second camera's state for Dart, nil while dual capture is off.
    private func secondaryCameraState() -> [String: Any]? {
        guard isDualCameraEnabled, let stream = secondaryStream else { return nil }
        return [
            "lens": stream.lensType,
            "textureId": stream.textureId,
            "aspectRatio": stream.aspectRatio,
            "previewRotationDegrees": 0,
            "previewHandlesTransform": false,
        ]
    }

    /// Turns dual-camera capture on or off by rebuilding the capture session.
    ///
    /// Completes with the new state on the main camera's first frame from
    /// the rebuilt session, like a lens switch. A rebuild that cannot run
    /// both cameras falls back to the single camera and reports dual capture
    /// off, so Dart sees what is actually running.
    func setDualCameraEnabled(
        _ enabled: Bool,
        completion: @escaping ([String: Any]?, String?) -> Void
    ) {
        #if os(iOS)
        guard enabled != isDualCameraEnabled else {
            completion(getCameraState(), nil)
            return
        }
        guard !enabled || isDualCameraSupported else {
            completion(nil, "Dual camera is not supported on this device")
            return
        }
        guard !isRecording, !isFinalizingRecording else {
            completion(nil, "Cannot change dual camera while recording")
            return
        }
        guard !enabled || slowMotionFrameRate == nil else {
            completion(nil, "Cannot record dual camera in slow motion")
            return
        }
        disableScreenFlash()
        disableAutoFlashTorch()
        isAutoFlashMode = false

        sessionQueue.async { [weak self] in
            guard let self else { return }
            guard self.captureSession != nil else {
                DispatchQueue.main.async { completion(nil, "Session not available") }
                return
            }
            if let error = self.rebuildCaptureSession(dual: enabled) {
                DivineCameraLog.shared.warning(
                    "Dual camera \(enabled ? "on" : "off") failed: \(error)",
                    name: "DivineCamera.DualCamera"
                )
                if self.captureSession == nil {
                    DispatchQueue.main.async { completion(nil, error) }
                    return
                }
            }
            // Dual capture records mono; back to one camera, stereo again.
            // The guard above already ruled out an open or finishing take.
            self.refreshStereoInputAfterCameraChange(finalizing: false)
            self.switchCameraCompletion = { [weak self] _, _ in
                DispatchQueue.main.async {
                    guard let self else { return }
                    completion(self.getCameraState(), nil)
                }
            }
        }
        #else
        completion(nil, "Dual camera is not supported on this platform")
        #endif
    }

    #if os(iOS)
    /// Replaces the running capture session with a single- or dual-camera
    /// one. Returns an error when the dual session could not be built; the
    /// single camera is running again then. `sessionQueue` only.
    private func rebuildCaptureSession(dual: Bool) -> String? {
        if let old = captureSession {
            old.stopRunning()
            old.beginConfiguration()
            old.inputs.forEach { old.removeInput($0) }
            old.outputs.forEach { old.removeOutput($0) }
            old.commitConfiguration()
        }
        videoOutputQueue.sync {
            self.videoOutput = nil
            self.secondaryOutput = nil
            self.previewOutput = nil
            self.previewOptimizedActive = false
            self.previewDrivesTexture = false
        }
        videoInput = nil
        secondaryInput = nil
        secondaryDevice = nil
        photoOutput = nil
        tearDownSecondaryStream()

        var dualError: String?
        if dual {
            let session = AVCaptureMultiCamSession()
            session.automaticallyConfiguresApplicationAudioSession = false
            session.beginConfiguration()
            dualError = configureDualCameraSession(session)
            session.commitConfiguration()
            if dualError == nil, !finishDualCameraSetup(session) {
                dualError = "The cameras cannot run together at any supported format"
            }
            if dualError == nil {
                isDualCameraEnabled = true
                // The main camera's properties were written while the flag
                // still said one camera, and the second camera keeps whatever
                // an earlier single-camera session left on it.
                for device in [videoDevice, secondaryDevice].compactMap({ $0 })
                where device.isLowLightBoostSupported {
                    do {
                        try device.lockForConfiguration()
                        device.automaticallyEnablesLowLightBoostWhenAvailable = false
                        device.unlockForConfiguration()
                    } catch {
                        DivineCameraLog.shared.warning(
                            "Failed to turn the low-light boost off for dual camera: "
                                + error.localizedDescription,
                            name: "DivineCamera.LowLight"
                        )
                    }
                }
                startRebuiltSession(session)
                return nil
            }
            session.beginConfiguration()
            session.inputs.forEach { session.removeInput($0) }
            session.outputs.forEach { session.removeOutput($0) }
            session.commitConfiguration()
            videoOutputQueue.sync {
                self.videoOutput = nil
                self.secondaryOutput = nil
            }
            videoInput = nil
            secondaryInput = nil
            secondaryDevice = nil
            tearDownSecondaryStream()
        }

        isDualCameraEnabled = false
        guard let device = getDeviceForLensType(currentLensType) else {
            captureSession = nil
            return "No camera available for lens type: \(currentLensType)"
        }
        let session = AVCaptureSession()
        session.automaticallyConfiguresApplicationAudioSession = false
        session.beginConfiguration()
        let singleError = configureSingleCameraSession(session, device: device)
        session.commitConfiguration()
        if let singleError {
            captureSession = nil
            return singleError
        }
        updateCameraProperties(device: device)
        applyVideoStabilization()
        applyInitialWideZoom(device: device)
        startRebuiltSession(session)
        return dualError
    }

    private func startRebuiltSession(_ session: AVCaptureSession) {
        captureSessionInterrupted = false
        if !isPaused {
            session.startRunning()
        }
        captureSession = session
    }

    /// The wide camera dual capture uses at `position`. Virtual multi-lens
    /// devices are left out: every multi-camera device set holds the two
    /// wide cameras, not every one holds a virtual device.
    private static func dualCameraDevice(
        position: AVCaptureDevice.Position
    ) -> AVCaptureDevice? {
        AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: position)
    }

    /// Adds both cameras, their video data outputs and explicit connections
    /// to `session` inside its configuration block. The formats the hardware
    /// can run together are picked after the commit, by
    /// `finishDualCameraSetup`. `sessionQueue` only.
    private func configureDualCameraSession(_ session: AVCaptureMultiCamSession) -> String? {
        let mainPosition: AVCaptureDevice.Position = currentLens == .front ? .front : .back
        let otherPosition: AVCaptureDevice.Position = mainPosition == .front ? .back : .front
        guard let mainDevice = Self.dualCameraDevice(position: mainPosition),
              let otherDevice = Self.dualCameraDevice(position: otherPosition) else {
            return "Front and back camera are not both available"
        }
        do {
            let mainInput = try AVCaptureDeviceInput(device: mainDevice)
            let otherInput = try AVCaptureDeviceInput(device: otherDevice)
            guard session.canAddInput(mainInput), session.canAddInput(otherInput) else {
                return "Cannot add both camera inputs"
            }
            session.addInputWithNoConnections(mainInput)
            session.addInputWithNoConnections(otherInput)

            let mainOutput = makeDualCameraOutput()
            let otherOutput = makeDualCameraOutput()
            guard session.canAddOutput(mainOutput), session.canAddOutput(otherOutput) else {
                return "Cannot add both camera outputs"
            }
            session.addOutputWithNoConnections(mainOutput)
            session.addOutputWithNoConnections(otherOutput)

            guard connect(mainInput, to: mainOutput, in: session),
                  connect(otherInput, to: otherOutput, in: session) else {
                return "Cannot connect both cameras"
            }

            videoDevice = mainDevice
            videoInput = mainInput
            secondaryDevice = otherDevice
            secondaryInput = otherInput
            currentLensType = mainPosition == .front ? "front" : "back"
            let stream = SecondaryCameraStream(
                textureRegistry: textureRegistry,
                lensType: otherPosition == .front ? "front" : "back"
            )
            stream.register()
            secondaryStream = stream
            videoOutputQueue.sync {
                self.videoOutput = mainOutput
                self.secondaryOutput = otherOutput
            }
        } catch {
            return "Failed to create camera inputs: \(error.localizedDescription)"
        }
        return nil
    }

    /// Picks formats for both cameras of a configured dual session and
    /// reads the main camera's properties from them. Runs after the
    /// session's configuration is committed: the hardware cost follows the
    /// devices' active formats. Returns false when no format pair fits.
    private func finishDualCameraSetup(_ session: AVCaptureMultiCamSession) -> Bool {
        guard let mainDevice = videoDevice, let otherDevice = secondaryDevice else {
            return false
        }
        guard applyDualCameraFormats(session: session, main: mainDevice, other: otherDevice) else {
            return false
        }
        secondaryStream?.aspectRatio = Self.portraitAspectRatio(of: otherDevice)
        updateCameraProperties(device: mainDevice)
        restoreAutomaticPicture(on: otherDevice)
        applyDualCameraStabilization()
        DivineCameraLog.shared.info(
            "Dual camera on: main=\(currentLensType), "
                + "hardwareCost=\(String(format: "%.2f", session.hardwareCost)), "
                + "main=\(Self.formatDescription(mainDevice)), "
                + "second=\(Self.formatDescription(otherDevice))",
            name: "DivineCamera.DualCamera"
        )
        return true
    }

    private func makeDualCameraOutput() -> AVCaptureVideoDataOutput {
        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        output.alwaysDiscardsLateVideoFrames = false
        output.setSampleBufferDelegate(self, queue: videoOutputQueue)
        return output
    }

    /// Connects a camera input's video port to `output`, upright and
    /// mirrored for the front camera like the single-camera path.
    private func connect(
        _ input: AVCaptureDeviceInput,
        to output: AVCaptureVideoDataOutput,
        in session: AVCaptureMultiCamSession
    ) -> Bool {
        let device = input.device
        guard let port = input.ports(
            for: .video,
            sourceDeviceType: device.deviceType,
            sourceDevicePosition: device.position
        ).first else { return false }
        let connection = AVCaptureConnection(inputPorts: [port], output: output)
        guard session.canAddConnection(connection) else { return false }
        session.addConnection(connection)
        Self.applyCaptureOrientation(to: connection)
        if connection.isVideoMirroringSupported {
            connection.isVideoMirrored = device.position == .front && mirrorFrontCameraOutput
        }
        return true
    }

    /// Landscape widths dual capture tries, largest first. The main camera
    /// starts at the requested quality, the second one at 720p; whichever
    /// the hardware cannot afford steps down, the second camera first.
    private static let dualCameraWidths: [Int32] = [1920, 1280, 960, 640]
    private static let dualCameraSecondaryMaxWidth: Int32 = 1280

    private var dualCameraMainMaxWidth: Int32 {
        switch videoQualityPreset {
        case .hd1280x720: return 1280
        case .medium, .low: return 960
        default: return 1920
        }
    }

    /// Sets formats both cameras can run at together (session hardware cost
    /// at most 1). Returns false when no pair fits.
    private func applyDualCameraFormats(
        session: AVCaptureMultiCamSession,
        main: AVCaptureDevice,
        other: AVCaptureDevice
    ) -> Bool {
        let mainWidths = Self.dualCameraWidths.filter { $0 <= dualCameraMainMaxWidth }
        let otherWidths = Self.dualCameraWidths.filter {
            $0 <= Self.dualCameraSecondaryMaxWidth
        }
        var mainIndex = 0
        var otherIndex = 0
        guard Self.applyMultiCamFormat(to: main, maxWidth: mainWidths[mainIndex]),
              Self.applyMultiCamFormat(to: other, maxWidth: otherWidths[otherIndex]) else {
            return false
        }
        while session.hardwareCost > 1.0 {
            if otherIndex + 1 < otherWidths.count {
                otherIndex += 1
                _ = Self.applyMultiCamFormat(to: other, maxWidth: otherWidths[otherIndex])
            } else if mainIndex + 1 < mainWidths.count {
                mainIndex += 1
                _ = Self.applyMultiCamFormat(to: main, maxWidth: mainWidths[mainIndex])
            } else {
                return false
            }
        }
        return true
    }

    /// Sets the largest 16:9, 30 fps, multi-camera format no wider than
    /// `maxWidth` on `device`. Returns false when the device has none.
    @discardableResult
    private static func applyMultiCamFormat(
        to device: AVCaptureDevice,
        maxWidth: Int32
    ) -> Bool {
        let candidates = device.formats.filter { format in
            guard format.isMultiCamSupported else { return false }
            let subtype = CMFormatDescriptionGetMediaSubType(format.formatDescription)
            guard subtype == kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
                || subtype == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange else {
                return false
            }
            let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
            guard size.width <= maxWidth, size.width * 9 == size.height * 16 else {
                return false
            }
            return format.videoSupportedFrameRateRanges.contains {
                $0.minFrameRate <= 30 && $0.maxFrameRate >= 30
            }
        }
        guard let format = candidates.max(by: {
            CMVideoFormatDescriptionGetDimensions($0.formatDescription).width
                < CMVideoFormatDescriptionGetDimensions($1.formatDescription).width
        }) else { return false }
        do {
            try device.lockForConfiguration()
            device.activeFormat = format
            device.activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30)
            device.activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30)
            device.unlockForConfiguration()
            return true
        } catch {
            DivineCameraLog.shared.warning(
                "Could not set a dual-camera format: \(error.localizedDescription)",
                name: "DivineCamera.DualCamera"
            )
            return false
        }
    }

    private static func portraitAspectRatio(of device: AVCaptureDevice) -> Double {
        let size = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        guard size.width > 0 else { return 9.0 / 16.0 }
        return Double(size.height) / Double(size.width)
    }

    private static func formatDescription(_ device: AVCaptureDevice) -> String {
        let size = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
        return "\(size.width)x\(size.height)"
    }

    /// Swaps which camera fills the preview and records with sound.
    /// Completes on the new main camera's first frame. `sessionQueue` only.
    private func swapDualCameras(completion: @escaping ([String: Any]?, String?) -> Void) {
        guard let session = captureSession as? AVCaptureMultiCamSession,
              let mainDevice = videoDevice,
              let otherDevice = secondaryDevice,
              let stream = secondaryStream else {
            DispatchQueue.main.async { completion(nil, "Dual camera is not running") }
            return
        }
        guard !isRecording, !isFinalizingRecording else {
            DispatchQueue.main.async { completion(nil, "Cannot swap cameras while recording") }
            return
        }
        session.beginConfiguration()
        swap(&videoInput, &secondaryInput)
        videoDevice = otherDevice
        secondaryDevice = mainDevice
        videoOutputQueue.sync {
            swap(&self.videoOutput, &self.secondaryOutput)
        }
        currentLens = otherDevice.position
        currentLensType = otherDevice.position == .front ? "front" : "back"
        stream.lensType = mainDevice.position == .front ? "front" : "back"
        session.commitConfiguration()
        // The new main camera gets the larger format.
        if !applyDualCameraFormats(session: session, main: otherDevice, other: mainDevice) {
            DivineCameraLog.shared.warning(
                "No dual-camera format pair after the swap; keeping the previous formats",
                name: "DivineCamera.DualCamera"
            )
        }
        stream.aspectRatio = Self.portraitAspectRatio(of: mainDevice)
        updateCameraProperties(device: otherDevice)
        restoreAutomaticPicture(on: mainDevice)
        applyDualCameraStabilization()
        DivineCameraLog.shared.info(
            "Dual camera swapped: main=\(currentLensType), "
                + "hardwareCost=\(String(format: "%.2f", session.hardwareCost))",
            name: "DivineCamera.DualCamera"
        )
        switchCameraCompletion = { [weak self] _, _ in
            DispatchQueue.main.async {
                guard let self else { return }
                completion(self.getCameraState(), nil)
            }
        }
    }
    #endif

    /// Releases the second camera's texture and drops an open take of it.
    private func tearDownSecondaryStream() {
        guard let stream = secondaryStream else { return }
        secondaryStream = nil
        videoOutputQueue.sync { stream.cancelRecording() }
        DispatchQueue.main.async { stream.unregister() }
    }

    /// Sets the flash mode.
    /// For front camera with torch mode, maximizes screen brightness instead.
    /// For "auto" mode, brightness will be checked once when recording starts.
    func setFlashMode(mode: String) -> Bool {
        guard let device = videoDevice else { return false }
        
        DivineCameraLog.shared.debug("DivineCamera: Setting flash mode: \(mode) (currentLens: \(currentLens == .front ? "front" : "back"))")
        
        // Handle screen brightness for front camera "torch" mode
        if currentLens == .front {
            if mode == "torch" {
                enableScreenFlash()
                currentTorchMode = .on
                isAutoFlashMode = false
                currentFlashMode = .off
                return true
            } else if mode == "auto" {
                // Auto mode for front camera - will check brightness when recording starts
                disableScreenFlash()
                currentTorchMode = .off
                isAutoFlashMode = true
                currentFlashMode = .auto
                DivineCameraLog.shared.debug("DivineCamera: Auto flash mode enabled for front camera")
                return true
            } else {
                disableScreenFlash()
                isAutoFlashMode = false
            }
        }
        
        do {
            try device.lockForConfiguration()
            
            switch mode {
            case "off":
                if device.isTorchModeSupported(.off) {
                    device.torchMode = .off
                }
                currentFlashMode = .off
                currentTorchMode = .off
                isAutoFlashMode = false
                autoFlashTorchEnabled = false
                
            case "auto":
                // Auto mode - will check brightness when recording starts
                if device.isTorchModeSupported(.off) {
                    device.torchMode = .off
                }
                currentTorchMode = .off
                isAutoFlashMode = true
                autoFlashTorchEnabled = false
                currentFlashMode = .auto
                DivineCameraLog.shared.debug("DivineCamera: Auto flash mode enabled - will check brightness when recording starts")
                
            case "on":
                if device.isTorchModeSupported(.off) {
                    device.torchMode = .off
                }
                currentFlashMode = .on
                currentTorchMode = .off
                isAutoFlashMode = false
                
            case "torch":
                if device.isTorchModeSupported(.on) {
                    device.torchMode = .on
                }
                currentTorchMode = .on
                currentFlashMode = .off
                isAutoFlashMode = false
                
            default:
                break
            }
            
            device.unlockForConfiguration()
            return true
        } catch {
            DivineCameraLog.shared.warning("DivineCamera: Failed to set flash mode: \(error.localizedDescription)", name: "DivineCamera.Flash")
            return false
        }
    }
    
    /// Enables screen flash by setting brightness to maximum (for front camera).
    /// iOS only: macOS reports no flash, so nothing reaches this there.
    private func enableScreenFlash() {
        #if os(iOS)
        guard screenFlashFeatureEnabled else { return }

        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            let wasActive = self.originalBrightness != nil
            // Save original brightness if not already saved
            if !wasActive {
                self.originalBrightness = UIScreen.main.brightness
            }
            // Set brightness to maximum (1.0 = 100%)
            UIScreen.main.brightness = 1.0
            if !wasActive {
                self.onScreenFlashChanged?(true)
            }
        }
        #endif
    }

    /// Disables screen flash by restoring original brightness.
    private func disableScreenFlash() {
        #if os(iOS)
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            if let brightness = self.originalBrightness {
                UIScreen.main.brightness = brightness
                self.originalBrightness = nil
                DivineCameraLog.shared.debug("DivineCamera: Screen flash disabled (brightness restored)")
                self.onScreenFlashChanged?(false)
            }
        }
        #endif
    }

    /// Checks if the current environment is dark based on camera exposure values.
    /// Uses ISO and exposure duration as indicators (same logic as Android).
    /// Front camera has lower thresholds since screen flash is less intrusive.
    /// macOS exposes neither value, so auto flash never fires there.
    private func isEnvironmentDark() -> Bool {
        #if os(macOS)
        return false
        #else
        guard let device = videoDevice else { return false }

        let isoThreshold = currentLens == .front ? frontCameraIsoThreshold : backCameraIsoThreshold
        let exposureThreshold = currentLens == .front ? frontCameraExposureThreshold : backCameraExposureThreshold
        
        let currentISO = device.iso
        let currentExposure = Float(CMTimeGetSeconds(device.exposureDuration))
        
        // If ISO is high OR exposure time is long, it's dark (same as Android)
        let isDark = currentISO >= isoThreshold || currentExposure >= exposureThreshold
        
        DivineCameraLog.shared.debug("DivineCamera: Auto flash: ISO=\(currentISO) (threshold=\(isoThreshold)), " +
              "ExposureTime=\(currentExposure * 1000)ms (threshold=\(exposureThreshold * 1000)ms) -> isDark=\(isDark)")
        return isDark
        #endif
    }
    
    /// Checks the current exposure values and enables auto-flash if needed.
    /// Called when recording starts.
    private func checkAndEnableAutoFlash() {
        guard isAutoFlashMode else { return }
        // Manual exposure fixes ISO and shutter, which the dark check reads.
        guard appliedManualExposure == nil else {
            DivineCameraLog.shared.debug("DivineCamera: Auto flash: off while exposure is manual")
            return
        }
        
        if isEnvironmentDark() {
            DivineCameraLog.shared.debug("DivineCamera: Auto flash: Dark environment detected - enabling flash")
            enableAutoFlashTorch()
        } else {
            DivineCameraLog.shared.debug("DivineCamera: Auto flash: Bright environment - flash not needed")
        }
    }
    
    /// Enables torch/screen flash for auto flash mode.
    private func enableAutoFlashTorch() {
        if currentLens == .front {
            autoFlashTorchEnabled = true
            enableScreenFlash()
            DivineCameraLog.shared.debug("DivineCamera: Auto flash: Screen flash enabled for front camera")
        } else {
            guard let device = videoDevice else {
                DivineCameraLog.shared.debug("DivineCamera: Auto flash: No video device")
                return
            }
            guard device.hasTorch else {
                DivineCameraLog.shared.debug("DivineCamera: Auto flash: Device has no torch")
                return
            }
            do {
                try device.lockForConfiguration()
                if device.isTorchModeSupported(.on) {
                    device.torchMode = .on
                    autoFlashTorchEnabled = true
                    DivineCameraLog.shared.debug("DivineCamera: Auto flash: Torch enabled for back camera")
                } else {
                    DivineCameraLog.shared.debug("DivineCamera: Auto flash: Torch mode .on not supported")
                }
                device.unlockForConfiguration()
            } catch {
                DivineCameraLog.shared.warning("DivineCamera: Auto flash failed to enable torch: \(error.localizedDescription)", name: "DivineCamera.Flash")
            }
        }
    }
    
    /// Disables torch/screen flash if it was enabled by auto flash mode.
    /// Called when recording stops.
    private func disableAutoFlashTorch() {
        // Always try to turn off torch for back camera, regardless of autoFlashTorchEnabled state
        // This ensures torch doesn't stay on if state got out of sync
        if currentLens == .back {
            if let device = videoDevice, device.hasTorch {
                do {
                    try device.lockForConfiguration()
                    if device.torchMode != .off && device.isTorchModeSupported(.off) {
                        device.torchMode = .off
                        DivineCameraLog.shared.debug("DivineCamera: Auto flash: Torch disabled for back camera")
                    }
                    device.unlockForConfiguration()
                } catch {
                    DivineCameraLog.shared.warning("DivineCamera: Auto flash failed to disable torch: \(error.localizedDescription)", name: "DivineCamera.Flash")
                }
            }
        } else if autoFlashTorchEnabled {
            disableScreenFlash()
        }
        
        autoFlashTorchEnabled = false
    }
    
    /// Transforms a normalized display point (0.0-1.0) to the sensor's
    /// point-of-interest coordinates.
    ///
    /// The iOS sensor is always landscape-oriented, so a portrait point is
    /// rotated onto it. A Mac preview keeps the sensor orientation. On both, a
    /// front camera whose pixels are mirrored natively needs its x flipped
    /// back.
    private func sensorPoint(displayX x: CGFloat, displayY y: CGFloat) -> CGPoint {
        let isMirrored = currentLens == .front && mirrorFrontCameraOutput
        #if os(iOS)
        return MeteringPoint.inPortrait(x: x, y: y, isMirrored: isMirrored)
        #else
        return CGPoint(x: isMirrored ? 1 - x : x, y: y)
        #endif
    }

    /// Work item for auto-cancel focus timer
    private var focusAutoCancelWorkItem: DispatchWorkItem?
    
    /// Duration in seconds before focus returns to continuous auto-focus (like TikTok)
    private let focusLockDuration: TimeInterval = 3.0

    #if os(iOS)
    /// How many taps have set a metering point. Read off main, where iOS
    /// reports a changed scene.
    private var _tapCount = 0
    private let tapCountLock = NSLock()
    private var tapCount: Int {
        tapCountLock.lock()
        defer { tapCountLock.unlock() }
        return _tapCount
    }

    private func countTap() {
        tapCountLock.lock()
        _tapCount += 1
        tapCountLock.unlock()
    }
    #endif
    
    /// Sets the focus point in normalized coordinates (0.0-1.0).
    /// Uses combined focus + exposure + white balance for best results.
    /// Focus is locked for 3 seconds, then keeps following the tapped point
    /// until the scene changes (see `handleSubjectAreaChange`).
    ///
    /// A camera without autofocus, as many front cameras are, only meters its
    /// exposure there. Returns false for a camera that can do neither.
    ///
    /// Note: Input coordinates are in display space (portrait mode);
    /// `sensorPoint` maps them onto the sensor.
    func setFocusPoint(x: CGFloat, y: CGFloat) -> Bool {
        guard let device = videoDevice else { return false }
        let metersFocus = device.isFocusPointOfInterestSupported
        let metersExposure = device.isExposurePointOfInterestSupported
        guard metersFocus || metersExposure else { return false }
        
        let sensorPoint = self.sensorPoint(displayX: x, displayY: y)

        do {
            try device.lockForConfiguration()

            // Only now: a tap the camera refuses leaves the last one and the
            // held values as they are. Cancel the timer of the previous tap.
            focusAutoCancelWorkItem?.cancel()

            // A tap overrides a held focus and exposure, manual ones included,
            // where the camera can meter them at the tapped point.
            if metersFocus {
                pictureFocusLocked = false
                pictureManualFocusPosition = nil
            }
            if metersExposure {
                pictureExposureLocked = false
                manualExposureSetting.clear()
            }

            // Set focus point and trigger one-shot auto-focus
            if metersFocus {
                device.focusPointOfInterest = sensorPoint
                if device.isFocusModeSupported(.autoFocus) {
                    device.focusMode = .autoFocus
                }
            }
            
            // Also set exposure at the same point for consistent results
            if metersExposure {
                device.exposurePointOfInterest = sensorPoint
                if device.isExposureModeSupported(.autoExpose) {
                    device.exposureMode = .autoExpose
                }
            }
            
            // Auto white balance recalculates from the scene (iOS has no
            // white balance point of interest); a preset or a lock stays.
            applyWhiteBalance(to: device)
            #if os(iOS)
            // Auto exposure is back, so the bias and the boost apply again.
            device.setExposureTargetBias(exposureBias(for: device), completionHandler: nil)
            applyLowLightBoost(to: device)
            device.isSubjectAreaChangeMonitoringEnabled = true
            countTap()
            #endif
            
            device.unlockForConfiguration()
            
            // Schedule return to continuous auto-focus after focusLockDuration
            let workItem = DispatchWorkItem { [weak self] in
                self?.returnToContinuousAutoFocus(on: device)
            }
            focusAutoCancelWorkItem = workItem
            DispatchQueue.main.asyncAfter(deadline: .now() + focusLockDuration, execute: workItem)
            
            return true
        } catch {
            return false
        }
    }
    
    /// Puts the focus and exposure points back in the middle of the picture
    /// and stops watching the tapped scene. Takes effect with the next focus
    /// or exposure mode that is set. The caller holds the configuration lock.
    private func centerMeteringPoints(on device: AVCaptureDevice) {
        if device.isFocusPointOfInterestSupported {
            device.focusPointOfInterest = MeteringPoint.center
        }
        if device.isExposurePointOfInterestSupported {
            device.exposurePointOfInterest = MeteringPoint.center
        }
        #if os(iOS)
        device.isSubjectAreaChangeMonitoringEnabled = false
        #endif
    }

    #if os(iOS)
    private func registerSubjectAreaChangeObserver() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleSubjectAreaChange(_:)),
            name: AVCaptureDevice.subjectAreaDidChangeNotification,
            object: nil
        )
    }

    /// The camera moved to another scene, or its light changed a lot: what
    /// was tapped is gone, so metering goes back to the middle. A tap made
    /// before main gets here belongs to the new scene and stays.
    @objc private func handleSubjectAreaChange(_ notification: Notification) {
        guard let device = notification.object as? AVCaptureDevice else { return }
        let tap = tapCount
        DispatchQueue.main.async { [weak self] in
            guard let self,
                  self.videoDevice === device,
                  self.tapCount == tap else { return }
            self.endTap()
        }
    }

    /// Releases the point tapped on the camera in use, together with the
    /// timer of that tap. On main, like the tap itself.
    private func endTap() {
        guard let device = videoDevice, releaseTappedPoint(on: device) else { return }
        // Going back to continuous again would only refocus once more.
        focusAutoCancelWorkItem?.cancel()
        focusAutoCancelWorkItem = nil
    }

    /// Moves metering from a tapped point back to the middle of the picture.
    /// Returns false without touching a camera that nobody tapped. A tap in
    /// the very middle moves no point, but its scene is still watched.
    @discardableResult
    private func releaseTappedPoint(on device: AVCaptureDevice) -> Bool {
        let movesFocus = device.isFocusPointOfInterestSupported &&
            device.focusPointOfInterest != MeteringPoint.center
        let movesExposure = device.isExposurePointOfInterestSupported &&
            device.exposurePointOfInterest != MeteringPoint.center
        guard device.isSubjectAreaChangeMonitoringEnabled || movesFocus || movesExposure
        else { return false }

        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            centerMeteringPoints(on: device)
            resumeContinuousMetering(on: device)
            DivineCameraLog.shared.debug(
                "Tapped point released: metering in the middle again",
                name: "DivineCamera.Focus"
            )
            return true
        } catch {
            DivineCameraLog.shared.warning(
                "Failed to release the tapped point: \(error.localizedDescription)",
                name: "DivineCamera.Focus"
            )
            return false
        }
    }
    #endif

    /// Puts focus and exposure back on continuous auto, except one the user
    /// holds or set by hand. The caller holds the configuration lock.
    private func resumeContinuousMetering(on device: AVCaptureDevice) {
        #if os(iOS)
        let holdsLocks = meteringGate.isSettled
        let holdsFocus = (holdsLocks && pictureFocusLocked) ||
            appliedManualFocusPosition(on: device) != nil
        let holdsExposure = (holdsLocks && pictureExposureLocked) ||
            manualExposureSetting.applied(on: manualExposureRanges(of: device)) != nil
        #else
        // A Mac camera has none of these controls.
        let holdsFocus = false
        let holdsExposure = false
        #endif
        if !holdsFocus, device.isFocusModeSupported(.continuousAutoFocus) {
            device.focusMode = .continuousAutoFocus
        }
        if !holdsExposure, device.isExposureModeSupported(.continuousAutoExposure) {
            device.exposureMode = .continuousAutoExposure
        }
    }

    /// Returns focus, exposure, and white balance of the tapped [device] to
    /// continuous auto mode. Does nothing once another camera is in use.
    /// iOS keeps metering at the tapped point until the scene changes; a Mac
    /// cannot tell when it does, so it goes back to the middle here.
    private func returnToContinuousAutoFocus(on device: AVCaptureDevice) {
        guard device === videoDevice else { return }
        
        do {
            try device.lockForConfiguration()
            
            #if os(macOS)
            centerMeteringPoints(on: device)
            #endif
            resumeContinuousMetering(on: device)
            applyWhiteBalance(to: device)
            
            device.unlockForConfiguration()
        } catch {
            // Silently fail
        }
    }
    
    /// Sets the exposure point in normalized coordinates (0.0-1.0).
    /// For exposure-only adjustment without changing focus.
    ///
    /// Note: Input coordinates are in display space (portrait mode);
    /// `sensorPoint` maps them onto the sensor.
    func setExposurePoint(x: CGFloat, y: CGFloat) -> Bool {
        guard let device = videoDevice, device.isExposurePointOfInterestSupported else {
            return false
        }
        
        let sensorPoint = self.sensorPoint(displayX: x, displayY: y)

        do {
            try device.lockForConfiguration()
            pictureExposureLocked = false
            manualExposureSetting.clear()
            device.exposurePointOfInterest = sensorPoint
            if device.isExposureModeSupported(.autoExpose) {
                device.exposureMode = .autoExpose
            }
            #if os(iOS)
            device.setExposureTargetBias(exposureBias(for: device), completionHandler: nil)
            applyLowLightBoost(to: device)
            device.isSubjectAreaChangeMonitoringEnabled = true
            countTap()
            #endif
            device.unlockForConfiguration()
            return true
        } catch {
            return false
        }
    }
    
    /// Cancels any active focus/metering lock and returns to continuous auto-focus.
    /// Call this when you want to reset focus behavior after a tap-to-focus.
    func cancelFocusAndMetering() -> Bool {
        // Cancel any pending auto-cancel timer
        focusAutoCancelWorkItem?.cancel()
        focusAutoCancelWorkItem = nil
        pictureFocusLocked = false
        pictureExposureLocked = false
        pictureManualFocusPosition = nil
        manualExposureSetting.clear()
        
        guard let device = videoDevice else { return false }
        
        do {
            try device.lockForConfiguration()
            
            centerMeteringPoints(on: device)

            // Return to continuous auto-focus
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            
            // Return to continuous auto-exposure
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            #if os(iOS)
            device.setExposureTargetBias(exposureBias(for: device), completionHandler: nil)
            applyLowLightBoost(to: device)
            #endif
            
            device.unlockForConfiguration()
            return true
        } catch {
            return false
        }
    }
    
    // MARK: - Picture settings

    static let whiteBalanceAuto = "auto"

    /// Frames a freshly configured device delivers before its metering
    /// counts, and the most it gets before held locks are set anyway (about
    /// two seconds): a flickering scene may never stop adjusting.
    private static let meteringSettleMinFrames = 3
    private static let meteringSettleMaxFrames = 60

    /// The longest exposure manual mode allows: one frame at 30 fps, the rate
    /// the recorder runs at. Longer would drop frames.
    private static let maxManualExposureDuration = CMTime(value: 1, timescale: 30)

    /// The color temperatures (K) and tints manual white balance accepts. The
    /// same ranges as `CameraManualWhiteBalance` in Dart.
    private static let manualTemperatureRange: ClosedRange<Float> = 2500...8000
    private static let manualTintRange: ClosedRange<Float> = -150...150

    /// White balance presets and the color temperature (K) each one locks to.
    private static let whiteBalancePresets: [(mode: String, temperature: Float)] = [
        ("daylight", 5500),
        ("cloudy", 6500),
        ("incandescent", 3200),
        ("fluorescent", 4000),
    ]

    /// Applies the picture settings from the recorder's settings page and
    /// returns the camera state with the values the camera accepted.
    ///
    /// Values the active camera cannot do are dropped: the exposure offset is
    /// clamped to the device's target-bias range, unsupported locks and manual
    /// controls stay off, an unsupported white balance mode falls back to
    /// auto, and manual values are clamped to the device's ranges. A manual
    /// value that is missing takes what the device metered right now. A
    /// manual value replaces the automatic controls of its kind. The set is
    /// kept and applied again after every device change. Returns nil when no
    /// camera is configured, and always on macOS, which has none of these
    /// controls.
    func setPictureSettings(
        exposureOffset: Double,
        exposureLocked: Bool,
        focusLocked: Bool,
        whiteBalanceLocked: Bool,
        whiteBalanceMode: String,
        manualExposure: [String: Any]? = nil,
        manualFocus: [String: Any]? = nil,
        manualWhiteBalance: [String: Any]? = nil
    ) -> [String: Any]? {
        #if os(iOS)
        guard let device = videoDevice else { return nil }
        manualExposureSetting.write(
            manualExposure,
            ranges: manualExposureRanges(of: device),
            metered: ManualExposure(iso: device.iso, duration: device.exposureDuration)
        )
        pictureManualFocusPosition = manualFocus.flatMap {
            ManualFocusPosition.repeated(in: $0, chosen: pictureManualFocusPosition)
                ?? requestedManualFocusPosition($0, device: device)
        }
        pictureManualWhiteBalance = manualWhiteBalance.flatMap {
            requestedManualWhiteBalance($0, device: device)
        }
        pictureExposureOffset = min(
            max(Float(exposureOffset), device.minExposureTargetBias),
            device.maxExposureTargetBias
        )
        // A choice this device cannot apply stays dormant, and the device runs
        // the automatic controls the page shows for it.
        let runsManualExposure =
            manualExposureSetting.applied(on: manualExposureRanges(of: device)) != nil
        let runsManualFocus = appliedManualFocusPosition(on: device) != nil
        pictureExposureLocked = exposureLocked &&
            !runsManualExposure &&
            device.isExposureModeSupported(.locked)
        pictureFocusLocked = focusLocked &&
            !runsManualFocus &&
            isFocusLockSupported(device)
        pictureWhiteBalanceMode =
            availableWhiteBalanceModes(for: device).contains(whiteBalanceMode)
            ? whiteBalanceMode
            : Self.whiteBalanceAuto
        // A preset already fixes the white balance; the lock only holds auto.
        pictureWhiteBalanceLocked = whiteBalanceLocked &&
            pictureWhiteBalanceMode == Self.whiteBalanceAuto &&
            pictureManualWhiteBalance == nil &&
            device.isWhiteBalanceModeSupported(.locked)
        // A pending tap timer would put held values back on auto.
        if pictureFocusLocked || pictureExposureLocked || runsManualFocus || runsManualExposure {
            focusAutoCancelWorkItem?.cancel()
            focusAutoCancelWorkItem = nil
        }
        applyPictureSettings(to: device)
        DivineCameraLog.shared.debug(
            "Picture settings: ev=\(pictureExposureOffset) aeLock=\(pictureExposureLocked) " +
                "afLock=\(pictureFocusLocked) awbLock=\(pictureWhiteBalanceLocked) " +
                "wb=\(pictureWhiteBalanceMode) " +
                "manualExposure=\(Self.describe(pictureManualExposure)) " +
                "manualFocus=\(pictureManualFocusPosition.map { "\($0)" } ?? "auto") " +
                "manualWb=\(pictureManualWhiteBalance.map { "\($0.temperature)K/\($0.tint)" } ?? "auto")"
        )
        return getCameraState()
        #else
        return nil
        #endif
    }

    /// Turns the low-light boost on or off and returns the camera state, or
    /// nil when no camera is configured.
    ///
    /// The choice is kept for every later device. A device that cannot
    /// boost ignores it, and so does a dual-camera pair.
    func setLowLightBoostEnabled(_ enabled: Bool) -> [String: Any]? {
        lowLightBoostRequested = enabled
        #if os(iOS)
        guard let device = videoDevice else { return nil }
        do {
            try device.lockForConfiguration()
            applyLowLightBoost(to: device)
            device.unlockForConfiguration()
        } catch {
            DivineCameraLog.shared.warning(
                "Failed to set low-light boost: \(error.localizedDescription)",
                name: "DivineCamera.LowLight"
            )
        }
        DivineCameraLog.shared.debug("Low-light boost requested: \(enabled)", name: "DivineCamera.LowLight")
        return getCameraState()
        #else
        return nil
        #endif
    }

    #if os(iOS)
    /// Writes the low-light boost to [device]. The caller holds the
    /// configuration lock.
    private func applyLowLightBoost(to device: AVCaptureDevice) {
        guard device.isLowLightBoostSupported else { return }
        // The boost lengthens auto exposure; manual exposure has none.
        device.automaticallyEnablesLowLightBoostWhenAvailable =
            lowLightBoostRequested && !isDualCameraEnabled &&
            manualExposureSetting.applied(on: manualExposureRanges(of: device)) == nil
        guard lowLightBoostObservedDevice !== device else { return }
        lowLightBoostObservedDevice = device
        lowLightBoostObservation = device.observe(\.isLowLightBoostEnabled, options: [.new]) { device, _ in
            // The boost lowers the frame rate in the dark.
            DivineCameraLog.shared.info(
                "Low-light boost \(device.isLowLightBoostEnabled ? "active" : "inactive")",
                name: "DivineCamera.LowLight"
            )
        }
    }
    #endif

    /// Puts every picture setting back to the camera's automatic behavior.
    private func resetPictureSettings() {
        pictureExposureOffset = 0
        pictureExposureLocked = false
        pictureFocusLocked = false
        pictureWhiteBalanceLocked = false
        pictureWhiteBalanceMode = Self.whiteBalanceAuto
        manualExposureSetting.clear()
        pictureManualFocusPosition = nil
        pictureManualWhiteBalance = nil
    }

    /// Picture settings and what the active camera supports, for Dart.
    private func pictureSettingsState() -> [String: Any] {
        var settings: [String: Any] = [
            "exposureOffset": Double(pictureExposureOffset),
            "isExposureLocked": pictureExposureLocked,
            "isFocusLocked": pictureFocusLocked,
            "isWhiteBalanceLocked": pictureWhiteBalanceLocked,
            "whiteBalanceMode": pictureWhiteBalanceMode,
        ]
        if let manual = shownManualExposure() {
            settings["manualExposure"] = ManualExposureSetting.map(of: manual)
        }
        if let position = pictureManualFocusPosition {
            settings["manualFocus"] = ["position": Double(position)]
        }
        if let manual = pictureManualWhiteBalance {
            settings["manualWhiteBalance"] = [
                "temperature": Double(manual.temperature),
                "tint": Double(manual.tint),
            ]
        }
        var state: [String: Any] = ["pictureSettings": settings]
        #if os(iOS)
        if let device = videoDevice {
            state["minExposureOffset"] = Double(device.minExposureTargetBias)
            state["maxExposureOffset"] = Double(device.maxExposureTargetBias)
            // The target bias is continuous; a tenth of a stop is finer than
            // anyone can see.
            state["exposureOffsetStep"] = 0.1
            state["isExposureLockSupported"] = device.isExposureModeSupported(.locked)
            state["isFocusLockSupported"] = isFocusLockSupported(device)
            state["isWhiteBalanceLockSupported"] = device.isWhiteBalanceModeSupported(.locked)
            state["availableWhiteBalanceModes"] = availableWhiteBalanceModes(for: device)
            // A dual-camera pair runs without the boost.
            state["isLowLightBoostSupported"] =
                device.isLowLightBoostSupported && !isDualCameraEnabled
            let isManualExposureSupported = device.isExposureModeSupported(.custom)
            state["isManualExposureSupported"] = isManualExposureSupported
            if isManualExposureSupported {
                let format = device.activeFormat
                state["minIso"] = Double(format.minISO)
                state["maxIso"] = Double(format.maxISO)
                state["minExposureDurationUs"] =
                    ManualExposureSetting.microseconds(format.minExposureDuration, roundingUp: true)
                state["maxExposureDurationUs"] =
                    ManualExposureSetting.microseconds(Self.manualExposureCeiling(of: format))
            }
            state["isManualFocusSupported"] =
                device.isLockingFocusWithCustomLensPositionSupported
            state["isManualWhiteBalanceSupported"] =
                device.isLockingWhiteBalanceWithCustomDeviceGainsSupported
        }
        #endif
        return state
    }

    /// The manual exposure Dart is shown: what the bound device runs, the
    /// choice staying for a device that reaches it.
    private func shownManualExposure() -> ManualExposure? {
        #if os(iOS)
        return manualExposureSetting.shown(on: videoDevice.flatMap(manualExposureRanges(of:)))
        #else
        return manualExposureSetting.chosen
        #endif
    }

    /// The manual exposure the bound device runs, or nil under auto
    /// exposure: a device without custom exposure leaves the choice dormant.
    private var appliedManualExposure: ManualExposure? {
        #if os(iOS)
        return videoDevice.flatMap { manualExposureSetting.applied(on: manualExposureRanges(of: $0)) }
        #else
        return nil
        #endif
    }

    private static func describe(_ exposure: ManualExposure?) -> String {
        guard let exposure else { return "auto" }
        return "ISO \(exposure.iso) \(ManualExposureSetting.microseconds(exposure.duration))us"
    }

    #if os(iOS)
    /// Fixed-focus cameras report `.locked` as their only focus mode, which
    /// holds nothing.
    private func isFocusLockSupported(_ device: AVCaptureDevice) -> Bool {
        device.isFocusModeSupported(.locked) &&
            device.isFocusModeSupported(.continuousAutoFocus)
    }

    /// The target bias for the exposure offset, clamped to [device]'s range.
    /// Manual exposure keeps it neutral: the bias does not move a custom
    /// exposure, only the exposure offset the device reports.
    private func exposureBias(for device: AVCaptureDevice) -> Float {
        guard manualExposureSetting.applied(on: manualExposureRanges(of: device)) == nil else {
            return 0
        }
        return min(
            max(pictureExposureOffset, device.minExposureTargetBias),
            device.maxExposureTargetBias
        )
    }

    /// The lens position [device] holds, or nil under autofocus: a device
    /// that cannot hold one leaves the choice dormant.
    private func appliedManualFocusPosition(on device: AVCaptureDevice) -> Float? {
        guard device.isLockingFocusWithCustomLensPositionSupported else { return nil }
        return pictureManualFocusPosition
    }

    /// The longest exposure [format] allows in manual mode: its own longest,
    /// capped at one frame at 30 fps.
    private static func manualExposureCeiling(of format: AVCaptureDevice.Format) -> CMTime {
        CMTimeMinimum(format.maxExposureDuration, maxManualExposureDuration)
    }

    /// [device]'s manual exposure ranges in its active format, or nil when it
    /// has no custom exposure.
    private func manualExposureRanges(of device: AVCaptureDevice) -> ManualExposureRanges? {
        guard device.isExposureModeSupported(.custom) else { return nil }
        let format = device.activeFormat
        return ManualExposureRanges(
            minISO: format.minISO,
            maxISO: format.maxISO,
            minDuration: format.minExposureDuration,
            maxDuration: Self.manualExposureCeiling(of: format)
        )
    }

    /// The lens position [request] asks for, or where autofocus has the lens
    /// when it sets none; nil when [device] cannot hold a lens position.
    private func requestedManualFocusPosition(
        _ request: [String: Any],
        device: AVCaptureDevice
    ) -> Float? {
        guard device.isLockingFocusWithCustomLensPositionSupported else { return nil }
        let position = (request["position"] as? Double).map(Float.init) ?? device.lensPosition
        return min(max(position, 0), 1)
    }

    /// The color temperature and tint [request] asks for, its missing values
    /// taken from what auto white balance measured; nil when [device] cannot
    /// lock custom gains.
    private func requestedManualWhiteBalance(
        _ request: [String: Any],
        device: AVCaptureDevice
    ) -> (temperature: Float, tint: Float)? {
        guard device.isLockingWhiteBalanceWithCustomDeviceGainsSupported else { return nil }
        let measured = device.temperatureAndTintValues(for: device.deviceWhiteBalanceGains)
        let temperature = (request["temperature"] as? Double).map(Float.init) ?? measured.temperature
        let tint = (request["tint"] as? Double).map(Float.init) ?? measured.tint
        return (
            min(max(temperature, Self.manualTemperatureRange.lowerBound), Self.manualTemperatureRange.upperBound),
            min(max(tint, Self.manualTintRange.lowerBound), Self.manualTintRange.upperBound)
        )
    }

    private func availableWhiteBalanceModes(for device: AVCaptureDevice) -> [String] {
        guard device.isLockingWhiteBalanceWithCustomDeviceGainsSupported else {
            return [Self.whiteBalanceAuto]
        }
        return [Self.whiteBalanceAuto] + Self.whiteBalancePresets.map { $0.mode }
    }

    /// Writes the picture settings to [device]. The locks wait until the
    /// device has metered its scene (see `meteringGate`).
    private func applyPictureSettings(to device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            let manualExposure = manualExposureSetting.applied(on: manualExposureRanges(of: device))
            device.setExposureTargetBias(exposureBias(for: device), completionHandler: nil)
            let holdsLocks = meteringGate.isSettled
            if let manualExposure {
                device.setExposureModeCustom(
                    duration: manualExposure.duration,
                    iso: manualExposure.iso,
                    completionHandler: nil
                )
            } else if holdsLocks, pictureExposureLocked, device.isExposureModeSupported(.locked) {
                device.exposureMode = .locked
            } else if device.exposureMode == .locked || device.exposureMode == .custom,
                      device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if let position = appliedManualFocusPosition(on: device) {
                device.setFocusModeLocked(lensPosition: position, completionHandler: nil)
            } else if holdsLocks, pictureFocusLocked, isFocusLockSupported(device) {
                device.focusMode = .locked
            } else if device.focusMode == .locked,
                      device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            applyWhiteBalance(to: device)
            applyLowLightBoost(to: device)
        } catch {
            DivineCameraLog.shared.warning(
                "Failed to apply picture settings: \(error.localizedDescription)",
                name: "DivineCamera.PictureSettings"
            )
        }
    }

    /// Sets the white balance for the current mode and lock. The caller holds
    /// the configuration lock.
    private func applyWhiteBalance(to device: AVCaptureDevice) {
        if let manual = pictureManualWhiteBalance,
           device.isLockingWhiteBalanceWithCustomDeviceGainsSupported {
            lockWhiteBalance(of: device, temperature: manual.temperature, tint: manual.tint)
        } else if let preset = Self.whiteBalancePresets.first(where: { $0.mode == pictureWhiteBalanceMode }),
           device.isLockingWhiteBalanceWithCustomDeviceGainsSupported {
            lockWhiteBalance(of: device, temperature: preset.temperature, tint: 0)
        } else if pictureWhiteBalanceLocked, meteringGate.isSettled,
                  device.isWhiteBalanceModeSupported(.locked) {
            device.whiteBalanceMode = .locked
        } else if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
            device.whiteBalanceMode = .continuousAutoWhiteBalance
        }
    }

    /// Locks [device]'s white balance at the gains for [temperature] (K) and
    /// [tint]. The caller holds the configuration lock.
    private func lockWhiteBalance(of device: AVCaptureDevice, temperature: Float, tint: Float) {
        var gains = device.deviceWhiteBalanceGains(
            for: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues(
                temperature: temperature,
                tint: tint
            )
        )
        // Gains outside 1...maxWhiteBalanceGain raise an exception.
        let maxGain = device.maxWhiteBalanceGain
        gains.redGain = min(max(gains.redGain, 1), maxGain)
        gains.greenGain = min(max(gains.greenGain, 1), maxGain)
        gains.blueGain = min(max(gains.blueGain, 1), maxGain)
        device.setWhiteBalanceModeLocked(with: gains, completionHandler: nil)
    }

    /// Hands a frame of a freshly configured device to `meteringGate` and,
    /// once it reports the device metered, sets the held locks on
    /// `sessionQueue`, where device changes also run. `videoOutputQueue` only.
    private func checkMeteringSettled(from connection: AVCaptureConnection) {
        guard let device = (connection.inputPorts.first?.input as? AVCaptureDeviceInput)?.device
        else { return }
        let isAdjusting = device.isAdjustingExposure ||
            device.isAdjustingFocus ||
            device.isAdjustingWhiteBalance
        guard let ticket = meteringGate.onFrame(
            deviceID: device.uniqueID,
            isAdjusting: isAdjusting
        ) else { return }
        sessionQueue.async { [weak self] in
            guard let self, self.meteringGate.settle(ticket),
                  self.pictureExposureLocked || self.pictureFocusLocked ||
                    self.pictureWhiteBalanceLocked,
                  let device = self.videoDevice else { return }
            self.applyPictureSettings(to: device)
        }
    }

    /// Puts the second camera of a dual pair back on auto. A device leaving
    /// the main role keeps its locked modes, tapped point, bias and gains, and
    /// the picture settings belong to the main camera alone.
    private func restoreAutomaticPicture(on device: AVCaptureDevice) {
        do {
            try device.lockForConfiguration()
            defer { device.unlockForConfiguration() }
            device.setExposureTargetBias(0, completionHandler: nil)
            centerMeteringPoints(on: device)
            if device.isExposureModeSupported(.continuousAutoExposure) {
                device.exposureMode = .continuousAutoExposure
            }
            if device.isFocusModeSupported(.continuousAutoFocus) {
                device.focusMode = .continuousAutoFocus
            }
            if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
                device.whiteBalanceMode = .continuousAutoWhiteBalance
            }
        } catch {
            DivineCameraLog.shared.warning(
                "Failed to put the second camera on auto: \(error.localizedDescription)",
                name: "DivineCamera.PictureSettings"
            )
        }
    }
    #else
    private func applyWhiteBalance(to device: AVCaptureDevice) {
        if device.isWhiteBalanceModeSupported(.continuousAutoWhiteBalance) {
            device.whiteBalanceMode = .continuousAutoWhiteBalance
        }
    }
    #endif

    /// Sets the zoom level (user-facing value, e.g. 0.5x, 1.0x, 2.0x).
    /// Internally converts to native videoZoomFactor using nativeToUserZoomScale.
    ///
    /// Clamps against the device's *current* min/maxAvailableVideoZoomFactor
    /// instead of the configure-time snapshot: on virtual devices iOS
    /// restricts these at runtime (e.g. while recording or with video
    /// stabilization active) and silently clamps out-of-range assignments
    /// rather than throwing. The factor is read back after the assignment so
    /// the returned zoom is what the camera actually applied, never the
    /// requested value.
    ///
    /// Returns the applied zoom plus the live available range as a map for
    /// the platform channel, or nil when the device rejected the change.
    func setZoomLevel(level: CGFloat) -> [String: Double]? {
        #if os(macOS)
        // Mac cameras expose no programmatic zoom.
        return nil
        #else
        guard let device = videoDevice else { return nil }

        // Without auto lens switch the lower bound stays at 1.0 so the
        // native HAL never switches a virtual device to the ultra-wide,
        // mirroring updateCameraProperties.
        var liveMin = device.minAvailableVideoZoomFactor * nativeToUserZoomScale
        if !autoLensSwitchRequested {
            liveMin = max(liveMin, 1.0)
        }
        let liveMax = device.maxAvailableVideoZoomFactor * nativeToUserZoomScale

        let clampedLevel = max(liveMin, min(level, liveMax))
        // Convert user-facing zoom to native videoZoomFactor
        let nativeZoom = clampedLevel / nativeToUserZoomScale

        do {
            try device.lockForConfiguration()
            device.videoZoomFactor = nativeZoom
            device.unlockForConfiguration()
        } catch {
            return nil
        }

        currentZoom = device.videoZoomFactor * nativeToUserZoomScale
        // Keep the stored bounds in sync so getCameraState reports the same
        // range; refreshed on every set, so it heals when a restriction lifts.
        minZoom = liveMin
        maxZoom = liveMax
        return [
            "zoomLevel": Double(currentZoom),
            "minZoomLevel": Double(liveMin),
            "maxZoomLevel": Double(liveMax),
        ]
        #endif
    }

    // MARK: - Video Stabilization

    #if os(iOS)

    /// Maps a cross-platform stabilization mode string to its
    /// `AVCaptureVideoStabilizationMode`. Returns nil for unknown strings.
    static func stabilizationMode(
        from string: String
    ) -> AVCaptureVideoStabilizationMode? {
        switch string {
        case "off":
            return .off
        case "standard":
            return .standard
        case "cinematic":
            return .cinematic
        case "cinematicExtended":
            if #available(iOS 13.0, *) {
                return .cinematicExtended
            }
            return .cinematic
        case "previewOptimized":
            if #available(iOS 17.0, *) {
                return .previewOptimized
            }
            return nil
        case "lowLatency":
            if #available(iOS 26.0, *) {
                return .lowLatency
            }
            return nil
        case "auto":
            return .auto
        default:
            return nil
        }
    }

    /// Maps an `AVCaptureVideoStabilizationMode` back to its cross-platform
    /// string. Used for reporting the active mode in the camera state.
    static func stabilizationString(
        from mode: AVCaptureVideoStabilizationMode
    ) -> String {
        switch mode {
        case .off:
            return "off"
        case .standard:
            return "standard"
        case .cinematic:
            return "cinematic"
        case .auto:
            return "auto"
        default:
            if #available(iOS 26.0, *), mode == .lowLatency {
                return "lowLatency"
            }
            if #available(iOS 17.0, *), mode == .previewOptimized {
                return "previewOptimized"
            }
            if #available(iOS 13.0, *), mode == .cinematicExtended {
                return "cinematicExtended"
            }
            return "off"
        }
    }

    private static func isPreviewOptimized(
        _ mode: AVCaptureVideoStabilizationMode
    ) -> Bool {
        if #available(iOS 17.0, *) {
            return mode == .previewOptimized
        }
        return false
    }

    /// Sets the requested video stabilization mode and applies it to the
    /// active video connection. Returns true if the mode was applied.
    func setVideoStabilizationMode(_ mode: String) -> Bool {
        guard let parsed = Self.stabilizationMode(from: mode) else {
            DivineCameraLog.shared.warning(
                "Unknown video stabilization mode: \(mode)",
                name: "DivineCamera.Stabilization"
            )
            return false
        }
        // Dual capture runs without stabilization and takes no other mode,
        // as on Android.
        if isDualCameraEnabled {
            return parsed == requestedStabilizationMode
        }
        let previous = requestedStabilizationMode
        requestedStabilizationMode = parsed
        let applied = applyVideoStabilization()
        if !applied {
            requestedStabilizationMode = previous
            // Re-apply the restored mode to both connections so the preview
            // handoff matches the recording connection's actual state.
            applyVideoStabilization()
        }
        return applied
    }

    /// Builds the optional preview-optimized output and adds it to `session`.
    /// On success `previewOutput` is set and `previewOptimizedActive` becomes
    /// true; on any failure the controller silently keeps the single-output
    /// preview path (texture from `videoOutput`). Must run inside the session's
    /// begin/commit configuration block.
    private func setupPreviewOptimizedOutputIfPossible(
        session: AVCaptureSession
    ) {
        guard #available(iOS 17.0, *) else { return }

        let output = AVCaptureVideoDataOutput()
        output.videoSettings = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
        ]
        // Preview can drop late frames — they never reach the asset writer.
        output.alwaysDiscardsLateVideoFrames = true
        // Shares videoOutputQueue on purpose: one serial queue serializes both
        // outputs so the texture handoff (previewDrivesTexture) and the
        // switch-completion / pixel-buffer state stay race-free. A separate
        // queue would reintroduce those races for marginal throughput.
        output.setSampleBufferDelegate(self, queue: videoOutputQueue)

        guard session.canAddOutput(output) else {
            DivineCameraLog.shared.debug(
                "DivineCamera: Session rejected a second video data output; "
                    + "using single-output preview",
                name: "DivineCamera.Stabilization"
            )
            return
        }
        session.addOutput(output)

        // Preview-sized buffers are the eligibility requirement for
        // `.previewOptimized` on a data output, and are lighter for the
        // texture. These can only be set once the output joins the session.
        output.automaticallyConfiguresOutputBufferDimensions = false
        output.deliversPreviewSizedOutputBuffers = true

        guard let connection = output.connection(with: .video),
            connection.isVideoStabilizationSupported
        else {
            session.removeOutput(output)
            DivineCameraLog.shared.debug(
                "DivineCamera: Preview output has no stabilizable connection; "
                    + "using single-output preview",
                name: "DivineCamera.Stabilization"
            )
            return
        }
        if connection.isVideoOrientationSupported {
            connection.videoOrientation = .portrait
        }
        if connection.isVideoMirroringSupported {
            connection.isVideoMirrored =
                (currentLens == .front) && mirrorFrontCameraOutput
        }
        // Idle until the user turns stabilization on (see applyPreviewStabilization).
        connection.isEnabled = false

        self.previewOutput = output
        self.previewOptimizedActive = true
        DivineCameraLog.shared.debug(
            "DivineCamera: Preview-optimized output added",
            name: "DivineCamera.Stabilization"
        )
    }

    /// Applies the requested mode to the recording connection and keeps the
    /// preview-optimized output in sync. Returns true when the requested
    /// (recording) mode could be applied.
    @discardableResult
    /// Turns stabilization off on the main dual camera, as Android does.
    ///
    /// Concurrent streams do not guarantee it, and a look-ahead mode delays
    /// the main camera's first frame, which holds the second camera's window
    /// on one frame at the start of every take. The requested mode is kept for
    /// when one camera runs again.
    private func applyDualCameraStabilization() {
        if let connection = videoOutput?.connection(with: .video),
            connection.isVideoStabilizationSupported
        {
            connection.preferredVideoStabilizationMode = .off
        }
        requestedStabilizationApplied = requestedStabilizationMode == .off
        applyPreviewStabilization(recordingStabilized: false)
    }

    private func applyVideoStabilization() -> Bool {
        let applied = applyRecordingStabilization()
        requestedStabilizationApplied = applied
        // Only hand the preview to the preview-optimized output when the
        // recording connection actually carries a non-off mode. A requested
        // mode that could not be applied (e.g. unsupported after a lens/format
        // switch) leaves the recording unstabilized, so the preview must stay
        // on the full-resolution output to keep preview and file in sync.
        applyPreviewStabilization(
            recordingStabilized: applied && requestedStabilizationMode != .off
        )
        return applied
    }

    /// Keeps `previewOutput`'s connection in sync with the recording
    /// connection: `.previewOptimized` while the recording is actually
    /// stabilized (a smooth live preview that doesn't zoom/jerk at record
    /// start), `.off` otherwise so the preview matches the unstabilized
    /// recording. `recordingStabilized` is true only when the requested mode
    /// was successfully applied to the recording connection — a rejected mode
    /// (e.g. unsupported after a lens/format switch) keeps the preview on the
    /// full-resolution output. Flips `previewDrivesTexture` so `captureOutput`
    /// routes the texture from the right output, and disables the connection
    /// while unused so no frames are spent on it.
    private func applyPreviewStabilization(recordingStabilized: Bool) {
        let previewConnection = previewOutput?.connection(with: .video)
        guard previewOptimizedActive,
            let connection = previewConnection,
            connection.isVideoStabilizationSupported
        else {
            // A camera that lost stabilization support (e.g. after a lens
            // switch) would otherwise keep this output delivering frames the
            // texture path immediately discards — disable it so no frames are
            // spent on it.
            previewConnection?.isEnabled = false
            previewDrivesTexture = false
            return
        }
        connection.isEnabled = recordingStabilized
        if #available(iOS 17.0, *) {
            connection.preferredVideoStabilizationMode =
                recordingStabilized ? .previewOptimized : .off
        }
        previewDrivesTexture = recordingStabilized
    }

    /// Applies `requestedStabilizationMode` to `videoOutput`'s connection — the
    /// frames written to the asset writer. Returns true when the requested mode
    /// could be applied (off is always considered applied).
    @discardableResult
    private func applyRecordingStabilization() -> Bool {
        guard let connection = videoOutput?.connection(with: .video) else {
            return requestedStabilizationMode == .off
        }
        if slowMotionFrameRate != nil {
            if connection.isVideoStabilizationSupported {
                connection.preferredVideoStabilizationMode = .off
            }
            return false
        }
        guard connection.isVideoStabilizationSupported else {
            if requestedStabilizationMode != .off {
                DivineCameraLog.shared.warning(
                    "Video stabilization not supported on this connection",
                    name: "DivineCamera.Stabilization"
                )
            }
            return requestedStabilizationMode == .off
        }
        if Self.isPreviewOptimized(requestedStabilizationMode) {
            DivineCameraLog.shared.warning(
                "Preview optimized stabilization requires a preview layer or "
                    + "preview-sized AVCaptureVideoDataOutput; the recorder "
                    + "uses a full-resolution data output",
                name: "DivineCamera.Stabilization"
            )
            return false
        }
        // .auto lets AVFoundation pick a supported mode; for explicit modes
        // verify the active format actually supports the request.
        if requestedStabilizationMode != .off,
            requestedStabilizationMode != .auto,
            let device = videoDevice,
            !device.activeFormat.isVideoStabilizationModeSupported(
                requestedStabilizationMode
            )
        {
            DivineCameraLog.shared.warning(
                "Stabilization mode "
                    + "\(Self.stabilizationString(from: requestedStabilizationMode)) "
                    + "not supported by the active format",
                name: "DivineCamera.Stabilization"
            )
            return false
        }
        connection.preferredVideoStabilizationMode = requestedStabilizationMode
        DivineCameraLog.shared.debug(
            "Applied video stabilization mode: "
                + Self.stabilizationString(from: requestedStabilizationMode)
        )
        return true
    }

    /// Returns the stabilization modes the active device/format supports.
    private func getAvailableStabilizationModes() -> [String] {
        var modes: [String] = ["off"]
        // Dual capture runs without stabilization; see
        // applyDualCameraStabilization. Slow motion too: a look-ahead mode
        // would hold back a second of frames at four times the rate.
        guard !isDualCameraEnabled, slowMotionFrameRate == nil,
            let connection = videoOutput?.connection(with: .video),
            connection.isVideoStabilizationSupported,
            let device = videoDevice
        else {
            return modes
        }
        let format = device.activeFormat
        var candidates: [(AVCaptureVideoStabilizationMode, String)] = [
            (.standard, "standard"),
            (.cinematic, "cinematic"),
        ]
        if #available(iOS 13.0, *) {
            candidates.append((.cinematicExtended, "cinematicExtended"))
        }
        // previewOptimized is intentionally omitted for this recorder's
        // selectable modes: it stabilizes the live preview, not the recorded
        // file. It is applied internally to a dedicated preview-sized output
        // (see setupPreviewOptimizedOutputIfPossible) so the preview stays
        // smooth, while the recorded file uses the user-selected overscan mode
        // on the full-resolution output.
        if #available(iOS 26.0, *) {
            candidates.append((.lowLatency, "lowLatency"))
        }
        var probed: [String] = []
        for (mode, name) in candidates {
            let supported = format.isVideoStabilizationModeSupported(mode)
            probed.append("\(name)=\(supported)")
            if supported { modes.append(name) }
        }
        if modes.count > 1 {
            modes.append("auto")
        }
        DivineCameraLog.shared.debug(
            "Available stabilization modes: [\(modes.joined(separator: ", "))] "
                + "(probed \(probed.joined(separator: ", ")))",
            name: "DivineCamera.Stabilization"
        )
        return modes
    }

    /// The stabilization mode to surface in the camera state.
    ///
    /// For explicit modes we report the connection's actual
    /// `activeVideoStabilizationMode`, not the requested one, so a silent
    /// system fallback is reflected honestly — e.g. `previewOptimized`
    /// requested on the recorder's full-resolution data output resolves to a
    /// nearby mode. `auto` is reported verbatim because it expresses intent
    /// ("let the system pick") rather than a concrete target, and an idle
    /// session falls back to the requested value to avoid surfacing a
    /// transient `.off` before the connection has configured. A request the
    /// current lens could not take reports off, which is what it records with.
    private func reportedStabilizationString() -> String {
        if isDualCameraEnabled {
            return "off"
        }
        if requestedStabilizationMode != .off && !requestedStabilizationApplied {
            return "off"
        }
        guard requestedStabilizationMode != .auto,
            captureSession?.isRunning == true,
            let connection = videoOutput?.connection(with: .video),
            connection.isVideoStabilizationSupported
        else {
            return Self.stabilizationString(from: requestedStabilizationMode)
        }
        return Self.stabilizationString(
            from: connection.activeVideoStabilizationMode
        )
    }
    #else
    /// macOS has no video stabilization API. "off" is the only mode, so it
    /// is the only one a set can succeed with.
    func setVideoStabilizationMode(_ mode: String) -> Bool {
        return mode == "off"
    }

    private func setupPreviewOptimizedOutputIfPossible(
        session: AVCaptureSession
    ) {
        // Intentional no-op: the preview-optimized output only exists to
        // carry `.previewOptimized` stabilization, which macOS lacks.
    }

    private func getAvailableStabilizationModes() -> [String] {
        return ["off"]
    }

    private func reportedStabilizationString() -> String {
        return "off"
    }
    #endif

    /// Starts video recording using AVAssetWriter.
    /// - Parameters:
    ///   - maxDurationMs: Optional maximum duration in milliseconds. Recording stops automatically when reached.
    ///   - useCache: If true, saves video to temporary directory. If false, saves to documents directory (permanent).
    ///   - outputDirectory: If provided, saves video to this directory (overrides useCache when false).
    ///   - completion: Callback with error message if failed, nil if successful.
    func startRecording(maxDurationMs: Int?, useCache: Bool = true, outputDirectory: String? = nil, completion: @escaping (String?) -> Void) {
        if isRecording {
            completion("Already recording")
            return
        }
        
        let slowdown = slowMotionFrameRate.map(SlowMotion.slowdown) ?? 1
        // A slowed take's limit counts in slowed time: the wall clock runs
        // `slowdown` times faster.
        self.maxDurationMs = maxDurationMs.map { $0 / slowdown }
        let recordRequestedAt = Date()

        if slowdown > 1 {
            // A slowed take records no sound, so it needs no microphone.
            DivineCameraLog.shared.info(
                "Slow-motion take at \(slowMotionFrameRate ?? 0) fps, without sound",
                name: "DivineCamera.Recording"
            )
            videoOutputQueue.async { [weak self] in
                guard let self else { return }
                self.recordRequestTime = recordRequestedAt
                self.startRecordingAfterAudioReady(
                    audioReady: false,
                    audioChannels: 1,
                    slowdown: slowdown,
                    useCache: useCache,
                    outputDirectory: outputDirectory,
                    completion: completion
                )
            }
            return
        }

        // Build and start the dedicated audio capture session on first record.
        // The audio session was pre-built in the background ~1s after the
        // first preview frame (see completeInitializationIfNeeded), so this
        // is normally a no-op. If the user taps record before the pre-build
        // completes, the work happens here on sessionQueue and the call
        // blocks for ~1.4s on older A9/A10 iPads — accepted as edge case.
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            // Note: there is a brief window between this recovery and the
            // first audioInput.append() call on videoOutputQueue. An
            // interruption arriving in that window produces a silent track
            // rather than no audio track. The captureOutput guard
            // (!audioInterrupted) limits the damage; full protection would
            // require a writer-level lock that is not worth the added
            // complexity here.
            self.recordRequestTime = recordRequestedAt
            // A countdown that closed the mic and never reopened it (cancelled,
            // or its resume raced this tap) is restored here, on the attach
            // below.
            self.isAudioCaptureSuspended = false
            let attachStart = Date()
            let audioAttached = self.attachAudioToSessionIfNeeded()
            self.lastAudioAttachMs = Date().timeIntervalSince(attachStart) * 1000
            self.recordingAudioAttachPath = self.lastAudioAttachPath
            self.recordingAudioEntryRoute = self.lastAudioEntryRoute
            if audioAttached && self.audioInterrupted {
                self.audioInterrupted = false
                DivineCameraLog.shared.info(
                    "Recovered audio session before recording; cleared stale interruption",
                    name: "DivineCamera.AudioSession"
                )
            }
            let audioReady = audioAttached && !self.audioInterrupted
            if !audioReady {
                DivineCameraLog.shared.warning(
                    "Audio not ready (attach failed or interrupted) — recording "
                        + "WITHOUT audio track",
                    name: "DivineCamera.Recording"
                )
            }

            // One state line per recording so a silent clip can be traced
            // to its cause: no input in the route, a system-level input
            // mute, or a category another player stole.
            #if os(macOS)
            DivineCameraLog.shared.info(
                "Recording audio state: ready=\(audioReady), "
                    + "input=\(self.audioDevice?.localizedName ?? "none")",
                name: "DivineCamera.Recording"
            )
            #else
            let session = AVAudioSession.sharedInstance()
            let inputs = session.currentRoute.inputs
                .map(\.portType.rawValue).joined(separator: "+")
            let outputs = session.currentRoute.outputs
                .map(\.portType.rawValue).joined(separator: "+")
            var inputMuted = "n/a"
            if #available(iOS 17.0, *) {
                inputMuted = AVAudioApplication.shared.isInputMuted
                    ? "true" : "false"
            }
            let audioChannelHint = self.audioCapturePortChannelCount()
            DivineCameraLog.shared.info(
                "Recording audio state: ready=\(audioReady), "
                    + "category=\(session.category.rawValue), "
                    + "mode=\(session.mode.rawValue), "
                    + "inputs=[\(inputs)], outputs=[\(outputs)], "
                    + "inputMuted=\(inputMuted), "
                    + "microphone=\(self.appliedStereoInput), "
                    + StereoAudioInput.routeDescription(session) + ", "
                    + "portChannels=\(audioChannelHint.map(String.init) ?? "n/a")",
                name: "DivineCamera.Recording"
            )
            #endif

            self.videoOutputQueue.async { [weak self] in
                guard let self = self else { return }
                #if os(macOS)
                // The Mac records mono as it always did.
                let audioChannels = 1
                #else
                let audioChannels = RecordingAudioFormat.channelCount(
                    delivered: self.deliveredAudioChannelCount,
                    hint: audioChannelHint
                )
                #endif
                self.startRecordingAfterAudioReady(
                    audioReady: audioReady,
                    audioChannels: audioChannels,
                    slowdown: 1,
                    useCache: useCache,
                    outputDirectory: outputDirectory,
                    completion: completion
                )
            }
        }
    }
    
    /// Continues startRecording on the videoOutputQueue after audio has been
    /// attached to the session. Split out for readability.
    ///
    /// `audioReady` is the result of `attachAudioToSessionIfNeeded()`. When
    /// false (mic permission denied, AVAudioSession activation failed, or an
    /// active interruption is in progress) we skip adding the audio writer
    /// input entirely so the resulting MP4 has no audio track at all rather
    /// than a valid AAC track containing only digital silence.
    ///
    /// `audioChannels` is the track's channel count: 2 only when the capture
    /// delivers stereo (see `RecordingAudioFormat.channelCount`).
    private func startRecordingAfterAudioReady(
        audioReady: Bool,
        audioChannels: Int,
        slowdown: Int,
        useCache: Bool,
        outputDirectory: String?,
        completion: @escaping (String?) -> Void
    ) {
        // The previous clip's stop may still be waiting on the pipeline.
        // Dart does not start a recording while a stop is in flight, but if
        // one ever did, the old clip must be finalized before its writer
        // state is replaced below.
        finishPendingStop(end: "new recording")

        // Create output file - use cache, provided directory, or default to documents directory
        let outputDir: URL
        if let customDir = outputDirectory {
            outputDir = URL(fileURLWithPath: customDir)
        } else if useCache {
            outputDir = FileManager.default.temporaryDirectory
        } else {
            let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
            outputDir = paths[0]
        }
        // Use milliseconds timestamp for shorter, sortable, and unique filenames
        let timestamp = Int64(Date().timeIntervalSince1970 * 1000)
        let outputURL = outputDir.appendingPathComponent("VID_\(timestamp).mp4")
        self.currentRecordingURL = outputURL

        // Remove existing file if any
        try? FileManager.default.removeItem(at: outputURL)

        // Setup AVAssetWriter
        do {
            let writer = try AVAssetWriter(outputURL: outputURL, fileType: .mp4)

            // Get video dimensions from the current format
            guard let device = self.videoDevice else {
                DispatchQueue.main.async { completion("Video device not available") }
                return
            }

            let dimensions = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
            #if os(macOS)
            // Mac frames keep the camera's landscape orientation.
            let videoWidth = Int(dimensions.width)
            let videoHeight = Int(dimensions.height)
            #else
            // The video connection is set to .portrait orientation, so frames come in portrait
            // dimensions.width is the longer side (1920), dimensions.height is shorter (1080)
            // After portrait orientation, the frame is 1080 wide x 1920 tall
            let videoWidth = Int(dimensions.height)  // 1080 (portrait width)
            let videoHeight = Int(dimensions.width)  // 1920 (portrait height)
            #endif

            // Video input settings
            var compression: [String: Any] = [
                // A slowed take plays `slowdown` times longer than it was
                // recorded: per second of the clip, the normal rate.
                AVVideoAverageBitRateKey: self.videoEncodingBitRate * slowdown,
                AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
            ]
            if slowdown > 1 {
                compression[AVVideoExpectedSourceFrameRateKey] =
                    slowdown * SlowMotion.outputFrameRate
                // A key frame per second of the slowed clip, as in a normal one.
                compression[AVVideoMaxKeyFrameIntervalKey] = SlowMotion.outputFrameRate
                // Frames held back for reordering keep camera buffers from
                // the camera, which at 240 frames a second runs short.
                compression[AVVideoAllowFrameReorderingKey] = false
            }
            let videoSettings: [String: Any] = [
                AVVideoCodecKey: AVVideoCodecType.h264,
                AVVideoWidthKey: videoWidth,
                AVVideoHeightKey: videoHeight,
                AVVideoCompressionPropertiesKey: compression,
            ]

            let videoInput = AVAssetWriterInput(mediaType: .video, outputSettings: videoSettings)
            videoInput.expectsMediaDataInRealTime = true
            if slowdown > 1 {
                videoInput.mediaTimeScale = SlowMotion.mediaTimeScale
            }

            // Create pixel buffer adaptor with the frame dimensions the connection delivers
            let sourcePixelBufferAttributes: [String: Any] = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
                kCVPixelBufferWidthKey as String: videoWidth,
                kCVPixelBufferHeightKey as String: videoHeight,
            ]
            let adaptor = AVAssetWriterInputPixelBufferAdaptor(
                assetWriterInput: videoInput,
                sourcePixelBufferAttributes: sourcePixelBufferAttributes
            )

            if writer.canAdd(videoInput) {
                writer.add(videoInput)
            }

            // Only add an audio writer input when we know the audio capture
            // path is alive. Otherwise the writer would emit a valid AAC
            // track containing only digital silence — the exact bug we're
            // trying to prevent.
            var addedAudioInput: AVAssetWriterInput?
            if audioReady {
                let audioSettings = RecordingAudioFormat.settings(channels: audioChannels)
                let audioInput = AVAssetWriterInput(mediaType: .audio, outputSettings: audioSettings)
                audioInput.expectsMediaDataInRealTime = true
                if writer.canAdd(audioInput) {
                    writer.add(audioInput)
                    addedAudioInput = audioInput
                } else {
                    DivineCameraLog.shared.warning(
                        "writer.canAdd(audioInput)=false — recording without audio",
                        name: "DivineCamera.Recording"
                    )
                }
            }

            self.assetWriter = writer
            self.videoWriterInput = videoInput
            self.audioWriterInput = addedAudioInput
            self.pixelBufferAdaptor = adaptor
            self.recordingLensType = self.currentLensType

            // Dual capture: the second camera records a silent file of the
            // same take next to this one.
            if self.isDualCameraEnabled,
               let stream = self.secondaryStream,
               let otherDevice = self.secondaryDevice {
                let size = CMVideoFormatDescriptionGetDimensions(
                    otherDevice.activeFormat.formatDescription
                )
                let pixels = Double(size.width) * Double(size.height)
                let bitRate = max(
                    2_000_000,
                    Int(Double(self.videoEncodingBitRate) * pixels / (1920.0 * 1080.0))
                )
                stream.prepareRecording(
                    url: outputDir.appendingPathComponent("VID_\(timestamp)_second.mp4"),
                    width: Int(size.height),
                    height: Int(size.width),
                    bitRate: bitRate
                )
            }

            // Start writing
            writer.startWriting()

            self.pendingAudioBuffers.removeAll()
            self.preRollFrameCount = 0
            self.videoDeliveryLatency = nil
            self.stopDrainMs = nil
            self.stopDrainEnd = "n/a"
            // Opened before isRecording so the first buffer that sees the
            // recording also sees where it begins.
            self.recordingWindow = RecordingWindow(start: self.videoClockNow(), stop: nil)
            self.recordingSlowdown = slowdown
            self.slowMotionTakeFrames = SlowMotion.TakeFrames()
            self.isRecording = true
            self.isWriterSessionStarted = false  // Set by the first frame captured inside the window
            self.lastVideoFrameEndPTS = nil
            self.writerAnchorPTS = nil
            self.writerSessionStartedAt = nil
            self.firstAppendedAudioPTS = nil
            self.firstSeenAudioPTS = nil
            self.audioClockOffset = nil
            self.audioRetimeFailureCount = 0
            self.recordingStartTime = Date()
            self.appendedAudioBufferCount = 0
            self.maxAudioPeakDb = -160
            self.maxAudioPeakDbByChannel = []
            self.recordingAudioChannelCount = audioChannels
            self.firstRecordedAudioChannelCount = nil

            // Check and enable auto-flash if needed
            self.checkAndEnableAutoFlash()

            DivineCameraLog.shared.info(
                "Recording started (audioTrack=\(addedAudioInput != nil), "
                    + "audioChannels=\(audioChannels), "
                    + "deliveredChannels=\(self.deliveredAudioChannelCount.map(String.init) ?? "n/a"))",
                name: "DivineCamera.Recording"
            )

            // Schedule max duration timer if specified
            if let maxMs = self.maxDurationMs, maxMs > 0 {
                DispatchQueue.main.async { [weak self] in
                    self?.maxDurationTimer = Timer.scheduledTimer(withTimeInterval: Double(maxMs) / 1000.0, repeats: false) { [weak self] _ in
                        self?.autoStopRecording()
                    }
                }
            }

            DispatchQueue.main.async {
                completion(nil)
            }

        } catch {
            DispatchQueue.main.async {
                completion("Failed to create asset writer: \(error.localizedDescription)")
            }
        }
    }
    
    /// Automatically stops recording when max duration is reached.
    private func autoStopRecording() {
        guard isRecording else { return }

        // Native-only entry (max-duration timer, no method call): reclaim the
        // UI engine's diagnostics sink so the downstream recording-finalization
        // breadcrumbs — including the #4779 "WITHOUT audio track" warning — are
        // forwarded to the UI isolate. The sink is a process-wide singleton, so
        // reclaiming here holds through the async finishWriting completion.
        reclaimLogSink?()

        maxDurationTimer?.invalidate()
        maxDurationTimer = nil
        
        stopRecordingForEvent { [weak self] result, error in
            if result == nil {
                DivineCameraLog.shared.error(
                    "Auto-stop finished with nothing to save: "
                        + "\(error ?? "unknown error")",
                    name: "DivineCamera.Recording"
                )
            }
            self?.sendAutoStopEvent(result: result)
        }
    }

    /// Tells Flutter the recording ended without a stop from Dart. A nil
    /// result goes out as an empty payload (no `filePath`) so Dart still
    /// leaves its recording state (#9261); the plugin drops a nil `userInfo`.
    private func sendAutoStopEvent(result: [String: Any]?) {
        NotificationCenter.default.post(
            name: NSNotification.Name("DivineCameraAutoStop"),
            object: nil,
            userInfo: result ?? [:]
        )
    }
    
    private func stopRecordingForEvent(
        drainPipeline: Bool = true,
        completion: @escaping RecordingStopCompletion
    ) {
        automaticStopCompletion = completion
        canClaimAutomaticStop = true
        finishRecordingRequest(drainPipeline: drainPipeline) { [weak self] result, error in
            guard let self else { return }
            let delivery = self.automaticStopCompletion
            self.automaticStopCompletion = nil
            self.canClaimAutomaticStop = false
            delivery?(result, error)
        }
    }

    func stopRecording(completion: @escaping ([String: Any]?, String?) -> Void) {
        if canClaimAutomaticStop {
            automaticStopCompletion = completion
            canClaimAutomaticStop = false
            return
        }
        finishRecordingRequest(completion: completion)
    }

    /// Stops video recording and returns the result.
    ///
    /// The clip ends at the moment of the call, on capture time. Frames
    /// captured before it that the video pipeline has not delivered yet — up
    /// to ~1.5s of them under a look-ahead stabilization mode — are still
    /// waited for, so the last second the user filmed is not cut. Pass
    /// `drainPipeline: false` when no further frame can arrive (the app lost
    /// the camera), so the file is finalized immediately.
    private func finishRecordingRequest(
        drainPipeline: Bool = true,
        completion: @escaping RecordingStopCompletion
    ) {
        guard isRecording, let writer = assetWriter else {
            completion(nil, "Not recording")
            return
        }

        // Cancel max duration timer if running
        maxDurationTimer?.invalidate()
        maxDurationTimer = nil

        // Disable auto-flash torch if it was enabled
        disableAutoFlashTorch()

        // Closed before isRecording goes false, so a buffer that no longer
        // sees the recording still sees where it ends.
        let stopPTS = videoClockNow()
        recordingWindowLock.lock()
        _recordingWindow?.stop = stopPTS
        recordingWindowLock.unlock()
        isRecording = false
        isFinalizingRecording = true

        videoOutputQueue.async { [weak self] in
            guard let self = self else { return }

            let requestedAt = Date()
            // Captures self strongly on purpose: a stop that is waiting on the
            // pipeline must still deliver its completion, or the Dart caller
            // awaiting it hangs.
            let finish: (String) -> Void = { end in
                self.stopDrainMs = Date().timeIntervalSince(requestedAt) * 1000
                self.stopDrainEnd = end
                self.finalizeRecording(writer: writer, completion: completion)
            }

            guard drainPipeline else {
                finish("skipped")
                return
            }
            let delivered = self.lastVideoFrameEndPTS.map { $0 >= stopPTS } ?? false
            guard writer.status == .writing, !delivered else {
                finish("none")
                return
            }
            // The first frame captured at or after stopPTS ends the wait
            // (see captureOutput); the timeout covers a pipeline that stops
            // delivering.
            self.pendingStopFinish = finish
            let timeout = DispatchWorkItem {
                self.finishPendingStop(end: "timeout")
            }
            self.stopDrainTimeout = timeout
            self.videoOutputQueue.asyncAfter(
                deadline: .now() + Self.maxStopDrainSeconds,
                execute: timeout
            )
        }
    }

    /// Runs the finalize a stop held back while the video pipeline drained,
    /// recording what ended the wait. A no-op when no stop is waiting.
    /// `videoOutputQueue` only.
    private func finishPendingStop(end: String) {
        guard let finish = pendingStopFinish else { return }
        pendingStopFinish = nil
        stopDrainTimeout?.cancel()
        stopDrainTimeout = nil
        if end != "delivered" {
            DivineCameraLog.shared.warning(
                "Stopped waiting for the video pipeline (\(end)) — the clip "
                    + "ends on the last frame that arrived",
                name: "DivineCamera.Recording"
            )
        }
        finish(end)
    }

    /// Finalizes the asset writer once the recording window is complete and
    /// reports the finished clip. `videoOutputQueue` only.
    private func finalizeRecording(
        writer: AVAssetWriter,
        completion: @escaping ([String: Any]?, String?) -> Void
    ) {
        // Closing the window first stops captureOutput feeding a writer that
        // is about to finish.
        recordingWindow = nil

        // A writer session is only open once the first frame captured inside
        // the window has been appended (see captureOutput's
        // startSession(atSourceTime:)). Interrupted-before-any-frame and
        // stopped-before-any-frame (a very fast record-then-stop tap) both
        // land here.
        let hasSession = writer.status == .writing && self.isWriterSessionStarted

        if hasSession, let audioInput = self.audioWriterInput {
            appendPendingAudio(to: audioInput)
        }
        pendingAudioBuffers.removeAll()

        // Bound the session to the last video frame, so audio never outlasts
        // the picture and the clip cannot end on a held (frozen) frame.
        if hasSession, let endPTS = self.lastVideoFrameEndPTS {
            writer.endSession(atSourceTime: endPTS)
        }
        let slowedBy = recordingSlowdown
        let takeFrames = slowMotionTakeFrames

        // The second camera's file of a dual-camera take ends on the same
        // frame. Its result joins the main one once both are written.
        let secondaryWritten = DispatchGroup()
        var secondaryResult: [String: Any]?
        if let stream = secondaryStream, stream.isRecording {
            secondaryWritten.enter()
            stream.finishRecording(endPTS: hasSession ? lastVideoFrameEndPTS : nil) { result in
                secondaryResult = result
                secondaryWritten.leave()
            }
        }
        let recordedLens = recordingLensType ?? currentLensType
        recordingLensType = nil

        self.videoWriterInput?.markAsFinished()
        self.audioWriterInput?.markAsFinished()

        // Why a slowed take could not be slowed; set before finishHandler runs.
        var retimeFailure: String?
        let finishHandler: () -> Void = { [weak self] in
            guard let self = self else { return }

            DispatchQueue.main.async {
                switch writer.status {
                case .completed where retimeFailure == nil:
                    // Get video dimensions
                    guard let outputURL = self.currentRecordingURL else {
                        completion(nil, "Output URL not available")
                        return
                    }

                    var width: Int = 1920
                    var height: Int = 1080

                    let asset = AVAsset(url: outputURL)
                    if let track = asset.tracks(withMediaType: .video).first {
                        let size = track.naturalSize.applying(track.preferredTransform)
                        width = Int(abs(size.width))
                        height = Int(abs(size.height))
                    }

                    // Report the finished file's real duration. The
                    // wall-clock span over-reports whenever the stop gave
                    // up on the video pipeline (the trailing video never
                    // reached the writer), which would make a player hold
                    // the last frame. Fall back to wall clock only if the
                    // asset duration is unavailable.
                    let assetSeconds = CMTimeGetSeconds(asset.duration)
                    let duration: Int
                    if assetSeconds.isFinite, assetSeconds > 0 {
                        duration = Int(assetSeconds * 1000)
                    } else if let startTime = self.recordingStartTime {
                        duration = Int(Date().timeIntervalSince(startTime) * 1000)
                    } else {
                        duration = 0
                    }

                    // Definitive signal for the "clip saved without sound"
                    // reports (#4779): inspect the finished file rather than
                    // trusting the in-flight audioReady flag.
                    let hasAudioTrack = !asset.tracks(withMediaType: .audio).isEmpty
                    // A two-channel track whose capture delivered one channel
                    // holds two copies of it; the encoded and the captured
                    // count, and a peak per channel, tell the cases apart.
                    let peaksByChannel = self.maxAudioPeakDbByChannel
                        .map { String(format: "%.1f", $0) }
                        .joined(separator: "/")
                    let audioStats = "audioBuffers=\(self.appendedAudioBufferCount), "
                        + "maxPeakDb=\(String(format: "%.1f", self.maxAudioPeakDb)), "
                        + "peakDbByChannel=[\(peaksByChannel)], "
                        + "audioChannels=encoded:\(self.recordingAudioChannelCount)"
                        + "/captured:\(self.firstRecordedAudioChannelCount.map(String.init) ?? "n/a")"

                    self.logAudioAlignmentDiagnostics(asset: asset)
                    if hasAudioTrack {
                        DivineCameraLog.shared.info(
                            "Recording completed with audio track (durationMs=\(duration), \(audioStats))",
                            name: "DivineCamera.Recording"
                        )
                    } else if slowedBy > 1 {
                        DivineCameraLog.shared.info(
                            "Slow-motion take completed (durationMs=\(duration), "
                                + "slowed \(slowedBy)x, \(takeFrames.summary))",
                            name: "DivineCamera.SlowMotion"
                        )
                    } else {
                        DivineCameraLog.shared.warning(
                            "Recording completed WITHOUT audio track (durationMs=\(duration), \(audioStats))",
                            name: "DivineCamera.Recording"
                        )
                    }

                    let result: [String: Any] = [
                        "filePath": outputURL.path,
                        "durationMs": duration,
                        "width": width,
                        "height": height,
                        "lens": recordedLens,
                    ]

                    secondaryWritten.notify(queue: .main) {
                        var merged = result
                        if let secondaryResult {
                            merged["secondary"] = secondaryResult
                        }
                        completion(merged, nil)
                    }
                case .cancelled:
                    // No frame was ever appended, so no writer session
                    // was ever opened — cancelWriting() below is the
                    // deliberate result, not a failure.
                    DivineCameraLog.shared.warning(
                        "Recording stopped with no content captured "
                            + "(interrupted, or stopped before the "
                            + "first frame arrived)",
                        name: "DivineCamera.Recording"
                    )
                    Self.discardSecondaryFile(after: secondaryWritten) { secondaryResult }
                    completion(nil, "No content captured")
                default:
                    let reason = retimeFailure
                        ?? writer.error?.localizedDescription
                        ?? "Unknown error"
                    DivineCameraLog.shared.error(
                        "Recording failed: \(reason)",
                        name: "DivineCamera.Recording"
                    )
                    Self.discardSecondaryFile(after: secondaryWritten) { secondaryResult }
                    completion(nil, "Recording failed: \(reason)")
                }

                // Cleanup
                self.assetWriter = nil
                self.videoWriterInput = nil
                self.audioWriterInput = nil
                self.pixelBufferAdaptor = nil
                self.currentRecordingURL = nil
                self.recordingStartTime = nil
                self.isWriterSessionStarted = false
                self.lastVideoFrameEndPTS = nil
                self.isFinalizingRecording = false

                // pausePreview() keeps the mic attached until the file
                // is written. If the preview is still paused now (app
                // locked mid-recording), release the mic so the lock
                // screen stops showing the recording indicator.
                if self.isPaused {
                    self.sessionQueue.async { [weak self] in
                        guard let self = self,
                              self.isPaused,
                              !self.isRecording else { return }
                        self.releaseAudioForPause()
                    }
                }
            }
        }

        if hasSession {
            writer.finishWriting {
                guard slowedBy > 1, writer.status == .completed else {
                    finishHandler()
                    return
                }
                // A slowed take was written at its capture rate; slowing it
                // copies the file, so off the writer's queue and the main one.
                DispatchQueue.global(qos: .userInitiated).async {
                    retimeFailure = Self.slowTake(at: writer.outputURL, by: slowedBy)
                    finishHandler()
                }
            }
        } else {
            // finishWriting()'s behavior when startSession(atSourceTime:)
            // was never called is undocumented; cancel outright instead
            // of risking it, then run the same completion/cleanup path.
            writer.cancelWriting()
            finishHandler()
        }
    }

    /// Deletes the second camera's file of a take whose main file failed:
    /// a second camera file alone is no clip.
    private static func discardSecondaryFile(
        after written: DispatchGroup,
        result: @escaping () -> [String: Any]?
    ) {
        written.notify(queue: .global(qos: .utility)) {
            guard let path = result()?["filePath"] as? String else { return }
            try? FileManager.default.removeItem(atPath: path)
        }
    }

    /// Releases the microphone while the preview is paused.
    ///
    /// The dedicated audio capture session normally keeps running between
    /// recordings so record-start stays instant, but holding it across an
    /// app pause leaves the app owning the mic — iOS surfaces that as a
    /// recording indicator on the lock screen. Stop the capture session
    /// BEFORE deactivating the shared AVAudioSession; the reverse order
    /// leaves a stale route delivering digital-silence buffers (see
    /// attachAudioToSessionIfNeeded()).
    ///
    /// Must run on `sessionQueue`.
    private func releaseAudioForPause() {
        audioCaptureSession?.stopRunning()
        #if os(macOS)
        DivineCameraLog.shared.info(
            "Released mic for pause (audio capture stopped)",
            name: "DivineCamera.AudioSession"
        )
        #else
        do {
            try AVAudioSession.sharedInstance().setActive(
                false,
                options: .notifyOthersOnDeactivation
            )
        } catch {
            // A failing deactivation (session busy / insufficient priority) is
            // exactly the "mic not released" symptom this path guards against,
            // so surface it instead of swallowing. stopRunning() above is the
            // primary indicator-clearer, so this stays a warning.
            DivineCameraLog.shared.warning(
                "Failed to deactivate audio session on pause — mic may stay "
                    + "held (error=\(error.localizedDescription))",
                name: "DivineCamera.AudioSession"
            )
        }
        DivineCameraLog.shared.info(
            "Released mic for pause (audio capture stopped, session inactive)",
            name: "DivineCamera.AudioSession"
        )
        #endif
    }

    /// Pauses the camera preview.
    ///
    /// Pass `releaseAudio: false` for transient foreground interruptions
    /// (iOS `.inactive` from a Control Center / app-switcher pull) to stop
    /// only the video session and leave the shared audio session running —
    /// releasing it there would signal other apps to resume and then re-cut
    /// their playback on every pull. `releaseAudio: true` (genuine
    /// background) additionally finalizes an in-progress recording and frees
    /// the mic so the lock screen stops showing the recording indicator.
    func pausePreview(releaseAudio: Bool = true) {
        disableScreenFlash()
        isPaused = true
        // captureOutput drops every buffer while paused, so a stop waiting
        // on the pipeline would only run into its timeout.
        finishStopDrainEarly(reason: "preview paused")
        // Genuine background. The hardware encoder does not survive the app
        // being suspended, so a recording left open here fails with
        // "Operation Interrupted" on the next stop (#9210). The
        // capture-session interruption observer normally salvages it first,
        // but AVFoundation only interrupts a *running* session, and the
        // `.inactive` pausePreview() that precedes this call has usually
        // already stopped it — so this is the path that runs when no
        // interruption notification ever arrives.
        if releaseAudio && isRecording {
            salvageInterruptedRecording(reason: "app backgrounded")
        }
        // Read here on main, where a stop sets it. Backgrounding pauses
        // twice (`.hidden`, then `.paused`), and the second pause lands
        // while the first one's salvage is still being written (#10195).
        let finalizing = isFinalizingRecording
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            self.captureSession?.stopRunning()
            // Keep the mic while a recording is open or its file is still
            // being written — including the one just salvaged above;
            // finalizeRecording() releases it if the preview is still
            // paused once the file is written.
            if releaseAudio, !finalizing, !self.isRecording {
                self.releaseAudioForPause()
            }
        }
    }
    
    /// Resumes the camera preview.
    func resumePreview(completion: @escaping ([String: Any]?, String?) -> Void) {
        isPaused = false
        
        // Re-enable screen flash if front camera torch mode was active
        if currentLens == .front && currentTorchMode == .on {
            enableScreenFlash()
        }

        #if os(iOS)
        // Nothing watched the tapped scene while the session was stopped.
        endTap()
        #endif
        
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            // Stopping an interrupted session during backgrounding can consume
            // the interruption without a matching `.ended` notification. Clear
            // the stale gate before restarting so captureOutput can deliver the
            // resumed preview and recording frames.
            self.captureSessionInterrupted = false
            self.captureSession?.startRunning()

            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                completion(self.getCameraState(), nil)
            }

            // Restore the audio path released by releaseAudioForPause(),
            // and any countdown suspension the pause interrupted. A
            // successful attach proves the path is live again, so also
            // clear a stale interruption flag — iOS delivers no `.ended`
            // for lock-screen interruptions, and a stuck flag would drop
            // the audio track from every later recording in this session.
            // Skip the never-built case (paused before the pre-build
            // fired); startRecording() builds on demand.
            self.isAudioCaptureSuspended = false
            if self.audioCaptureSession != nil, self.attachAudioToSessionIfNeeded() {
                self.audioInterrupted = false
            }
        }
    }

    /// Closes the microphone until `resumeAudioCapture()` or the next
    /// recording, leaving the preview running.
    ///
    /// The dedicated audio capture session normally runs from ~1s after the
    /// first preview frame so the record tap is instant — which leaves the
    /// mic open while the countdown beeps play out of the speaker,
    /// centimetres from the bottom mic. A countdown clip from an affected
    /// device (iPhone 15 Pro, iOS 26) measured speech RMS climbing from
    /// -50.8 dB to -24.7 dB across its first five seconds, and the same
    /// scene without the countdown was flat (#4539): whatever input level
    /// iOS settles on during the beeps takes seconds to recover, and the
    /// recording rides that recovery. Stopping the capture session while
    /// the beeps play keeps them off the input path entirely; reopening it
    /// after the last beep starts the recording on a fresh one. Android is
    /// unaffected because CameraX opens the mic per recording, which is the
    /// shape this reproduces.
    ///
    /// Only the AVCaptureSession stops. The shared AVAudioSession stays
    /// active and configured, so the beeps keep playing and the reopen takes
    /// the cheap "restart" path in `attachAudioToSessionIfNeeded()` instead
    /// of the deactivate/reconfigure/activate cycle. No-op while recording:
    /// the writer needs the buffers.
    ///
    /// `completion` fires on the main queue once the mic is actually closed,
    /// so the caller can start the beeps knowing nothing is listening.
    func suspendAudioCapture(completion: @escaping () -> Void) {
        #if os(macOS)
        // The input-gain recovery this works around is an iPhone behaviour,
        // and stopping the mic session makes macOS show a "Call Ended"
        // notice, so the Mac keeps the mic open through the countdown.
        DispatchQueue.main.async(execute: completion)
        #else
        sessionQueue.async { [weak self] in
            defer { DispatchQueue.main.async(execute: completion) }
            guard let self = self, !self.isRecording else { return }
            self.isAudioCaptureSuspended = true
            guard let session = self.audioCaptureSession, session.isRunning else {
                return
            }
            session.stopRunning()
            DivineCameraLog.shared.info(
                "Suspended audio capture — mic closed until resume or record",
                name: "DivineCamera.AudioSession"
            )
        }
        #endif
    }

    /// Reopens the microphone closed by `suspendAudioCapture()`.
    ///
    /// Goes through the same attach as the record tap, so a resume that
    /// never arrives (countdown cancelled) costs nothing but a slower next
    /// tap: `startRecording()` restores the mic itself. Calling this right
    /// after the last countdown beep moves the capture-session restart off
    /// the record tap, where it would delay the whole recording, video
    /// included. Skipped while the preview is paused — the app is not
    /// visible, and `resumePreview()` reattaches on return. A successful
    /// attach proves the path is live, so a stale interruption flag is
    /// cleared here the same way `resumePreview()` clears it.
    ///
    /// `completion` always fires, on the main queue, so the Dart caller
    /// never hangs on a controller that was released mid-countdown.
    func resumeAudioCapture(completion: @escaping () -> Void) {
        sessionQueue.async { [weak self] in
            defer { DispatchQueue.main.async(execute: completion) }
            guard let self = self else { return }
            self.isAudioCaptureSuspended = false
            guard !self.isPaused, !self.isRecording else { return }
            let attachStart = Date()
            let attached = self.attachAudioToSessionIfNeeded()
            let attachMs = Date().timeIntervalSince(attachStart) * 1000
            if attached {
                self.audioInterrupted = false
            }
            DivineCameraLog.shared.info(
                "Resumed audio capture after countdown: attached=\(attached), "
                    + "path=\(self.lastAudioAttachPath), "
                    + "attachMs=\(String(format: "%.0f", attachMs))",
                name: "DivineCamera.AudioSession"
            )
        }
    }
    
    /// Gets the current camera state as a dictionary.
    func getCameraState() -> [String: Any] {
        let availableStabilizationModes = getAvailableStabilizationModes()
        let state: [String: Any] = [
            "isInitialized": captureSession != nil,
            "isRecording": isRecording,
            "flashMode": getFlashModeString(),
            "lens": currentLensType,
            "zoomLevel": Double(currentZoom),
            "minZoomLevel": Double(minZoom),
            "maxZoomLevel": Double(maxZoom),
            "aspectRatio": Double(aspectRatio),
            "hasFlash": hasFlash,
            "hasFrontCamera": hasFrontCamera,
            "hasBackCamera": hasBackCamera,
            "isFocusPointSupported": isFocusPointSupported,
            "isExposurePointSupported": isExposurePointSupported,
            "textureId": textureId,
            "availableLenses": getAvailableLenses(),
            "currentLensMetadata": getCurrentLensMetadata() as Any,
            "videoStabilizationMode": reportedStabilizationString(),
            "availableVideoStabilizationModes": availableStabilizationModes,
            // Mirror Android: "supported" means the active format offers at
            // least one mode beyond "off", so the UI affordance matches the
            // modes the menu can actually present (a connection can report
            // support while the active format exposes no concrete mode).
            "isVideoStabilizationSupported": availableStabilizationModes.count > 1,
            "isDualCameraSupported": isDualCameraSupported,
            "secondaryCamera": secondaryCameraState() as Any,
            "slowMotionFrameRates": currentSlowMotionFrameRates(),
            "slowMotionFrameRate": slowMotionFrameRate.map { $0 as Any } ?? NSNull(),
        ]
        return state.merging(pictureSettingsState()) { _, picture in picture }
    }

    /// Gets the current flash mode as a string.
    private func getFlashModeString() -> String {
        if currentTorchMode == .on {
            return "torch"
        }
        switch currentFlashMode {
        case .off:
            return "off"
        case .auto:
            return "auto"
        case .on:
            return "on"
        @unknown default:
            return "off"
        }
    }

    /// Emits the #7888 audio-alignment breadcrumb for a finished recording:
    /// how far the first encoded audio sample sits behind the writer anchor,
    /// how much of that gap predates any mic buffer at all, how far the audio
    /// session's clock sat from the video session's, which audio attach path
    /// this recording took, how late the video pipeline delivered its
    /// picture, and how the stop's wait for that pipeline ended.
    private func logAudioAlignmentDiagnostics(asset: AVAsset) {
        func ms(_ later: CMTime?, _ earlier: CMTime?) -> String {
            guard let later, let earlier,
                  later.isNumeric, earlier.isNumeric else { return "n/a" }
            return String(format: "%.0f", (later - earlier).seconds * 1000)
        }
        let clockOffsetMs = ms(self.audioClockOffset, .zero)

        var startDelayMs = "n/a"
        if let requested = self.recordRequestTime, let anchored = self.writerSessionStartedAt {
            startDelayMs = String(format: "%.0f", anchored.timeIntervalSince(requested) * 1000)
        }

        var trackStartMs = "n/a"
        if let audioTrack = asset.tracks(withMediaType: .audio).first {
            let start = audioTrack.timeRange.start
            if start.isNumeric {
                trackStartMs = String(format: "%.0f", start.seconds * 1000)
            }
        }

        DivineCameraLog.shared.info(
            "Audio alignment: appendLeadInMs=\(ms(self.firstAppendedAudioPTS, self.writerAnchorPTS)), "
                + "micLeadInMs=\(ms(self.firstSeenAudioPTS, self.writerAnchorPTS)), "
                + "clockOffsetMs=\(clockOffsetMs), "
                + "retimeFailures=\(self.audioRetimeFailureCount), "
                + "audioTrackStartMs=\(trackStartMs), "
                + "tapToCaptureMs=\(startDelayMs), "
                + "attachMs=\(String(format: "%.0f", self.lastAudioAttachMs)), "
                + "attachPath=\(self.recordingAudioAttachPath), "
                + "entry=[\(self.recordingAudioEntryRoute)], "
                + "stabilization=\(self.reportedStabilizationString()), "
                + "videoLatencyMs=\(ms(self.videoDeliveryLatency, .zero)), "
                + "preRollFrames=\(self.preRollFrameCount), "
                + "stopDrainMs=\(self.stopDrainMs.map { String(format: "%.0f", $0) } ?? "n/a"), "
                + "stopDrainEnd=\(self.stopDrainEnd)",
            name: "DivineCamera.Recording"
        )
    }

    private func photoFlashMode(for output: AVCapturePhotoOutput) -> AVCaptureDevice.FlashMode {
        // Manual exposure turns auto flash off, for stills as for video.
        let requestedMode: AVCaptureDevice.FlashMode =
            currentFlashMode == .auto && appliedManualExposure != nil
            ? .off
            : currentFlashMode
        let supportedModes = output.supportedFlashModes
        if supportedModes.contains(requestedMode) {
            return requestedMode
        }
        return .off
    }

    /// Releases all camera resources.
    ///
    /// `completion` fires on the main queue once the teardown has actually
    /// run on `sessionQueue`. The recorder -> editor handoff needs that
    /// signal: it switches the shared AVAudioSession to `.playback` right
    /// after disposing the camera, and iOS rejects that `setCategory` with
    /// `InsufficientPriority` (OSStatus 561017449) while an audio capture
    /// session is still running. The editor then plays the clip back through
    /// the recorder's `.playAndRecord` capture configuration.
    func release(completion: (() -> Void)? = nil) {
        // Restore screen brightness if screen flash was enabled
        disableScreenFlash()
        // Disable auto-flash if it was enabled
        disableAutoFlashTorch()
        
        // Cancel any pending initialization
        initializationTimeoutTimer?.invalidate()
        initializationTimeoutTimer = nil
        initializationCompletion = nil
        
        // Strong capture on purpose: a `guard let self else { return }` here
        // would drop `completion` and hang the caller awaiting the teardown.
        sessionQueue.async {
            // Stop recording if in progress
            if self.isRecording {
                self.recordingWindow = nil
                self.isRecording = false
                self.videoWriterInput?.markAsFinished()
                self.audioWriterInput?.markAsFinished()
                self.assetWriter?.cancelWriting()
            }
            // A stop still waiting on the pipeline finalizes what it has
            // rather than waiting out its timeout on a torn-down camera.
            self.finishStopDrainEarly(reason: "released")
            
            self.captureSession?.stopRunning()
            self.captureSession = nil
            self.audioCaptureSession?.stopRunning()
            self.audioCaptureSession = nil
            #if os(iOS)
            // The microphone selection lives on the app-wide audio session,
            // and the editor's voice-over recorder (mono, speaking into the
            // phone) would otherwise inherit a stereo pattern aimed out of
            // the back.
            let audioSession = AVAudioSession.sharedInstance()
            let handback = StereoAudioInput.apply(
                .mono(reason: "released"),
                session: audioSession
            )
            DivineCameraLog.shared.info(
                "Microphone input on release: \(handback.description), "
                    + StereoAudioInput.routeDescription(audioSession),
                name: "DivineCamera.AudioSession"
            )
            #endif
            self.videoDevice = nil
            self.audioDevice = nil
            self.videoInput = nil
            self.audioInput = nil
            self.videoOutput = nil
            self.audioOutput = nil
            self.previewOutput = nil
            self.previewOptimizedActive = false
            self.previewDrivesTexture = false
            self.isDualCameraEnabled = false
            self.secondaryDevice = nil
            self.secondaryInput = nil
            self.secondaryOutput = nil
            self.recordingLensType = nil
            self.tearDownSecondaryStream()

            // Cleanup asset writer if recording
            self.assetWriter = nil
            self.videoWriterInput = nil
            self.audioWriterInput = nil
            self.pixelBufferAdaptor = nil
            self.lastVideoFrameEndPTS = nil

            if self.textureId >= 0 {
                self.textureRegistry.unregisterTexture(self.textureId)
                self.textureId = -1
            }
            
            // Thread-safe release of the sample buffer (which also releases the pixel buffer)
            self.pixelBufferLock.lock()
            self.latestSampleBuffer = nil
            self.pixelBufferRef = nil
            self.pixelBufferLock.unlock()

            if let completion {
                DispatchQueue.main.async(execute: completion)
            }
        }
    }
}

// MARK: - FlutterTexture

extension CameraController: FlutterTexture {
    /// Captures a single still photo and writes it to disk as JPEG.
    ///
    /// Completion is invoked with a result map (`filePath`, `width`, `height`)
    /// on success, or nil plus an error message on failure. Rejected while a
    /// video recording is in progress.
    func capturePhoto(
        outputDirectory: String?,
        useCache: Bool,
        completion: @escaping ([String: Any]?, String?) -> Void
    ) {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            guard let photoOutput = self.photoOutput else {
                completion(nil, "Photo output not available")
                return
            }
            guard !self.isRecording else {
                completion(nil, "Cannot capture photo while recording")
                return
            }

            let settings = AVCapturePhotoSettings(
                format: [AVVideoCodecKey: AVVideoCodecType.jpeg]
            )
            settings.flashMode = self.photoFlashMode(for: photoOutput)
            #if os(iOS)
            // At .balanced and above, a dark scene's photo may override the
            // ISO and exposure duration of a locked or manual exposure; only
            // .speed holds them (AVCaptureDevice.h, exposureMode).
            if let mode = self.videoDevice?.exposureMode, mode == .locked || mode == .custom {
                settings.photoQualityPrioritization = .speed
            }
            #endif

            let delegate = PhotoCaptureDelegate(
                outputDirectory: outputDirectory,
                useCache: useCache
            )
            delegate.onFinished = { [weak self, weak delegate] map, error in
                completion(map, error)
                guard let self = self, let delegate = delegate else { return }
                self.sessionQueue.async {
                    self.activePhotoDelegates.removeAll { $0 === delegate }
                }
            }
            self.activePhotoDelegates.append(delegate)
            photoOutput.capturePhoto(with: settings, delegate: delegate)
        }
    }

    func copyPixelBuffer() -> Unmanaged<CVPixelBuffer>? {
        pixelBufferLock.lock()
        defer { pixelBufferLock.unlock() }
        
        guard let pixelBuffer = pixelBufferRef else {
            // Per-frame on cold start; console only to avoid flooding the log buffer.
            print("DivineCamera: copyPixelBuffer called but pixelBufferRef is nil")
            return nil
        }
        return Unmanaged.passRetained(pixelBuffer)
    }
}

// MARK: - AVCaptureVideoDataOutputSampleBufferDelegate

extension CameraController: AVCaptureVideoDataOutputSampleBufferDelegate {
    func captureOutput(
        _ output: AVCaptureOutput,
        didDrop sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        // Counted for a slow-motion take's log: at up to 240 frames a
        // second the camera can run out of buffers or time.
        guard output == videoOutput, recordingWindow != nil, isWriterSessionStarted else { return }
        let reason = CMGetAttachment(
            sampleBuffer,
            key: kCMSampleBufferAttachmentKey_DroppedFrameReason,
            attachmentModeOut: nil
        ) as? String ?? "unknown"
        slowMotionTakeFrames.droppedByCamera[reason, default: 0] += 1
    }

    func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {
        guard !isPaused, !captureSessionInterrupted else { return }

        // Handle video output
        if output == videoOutput {
            // Get pixel buffer from sample buffer
            guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else {
                // Per-frame on failure; console only to avoid flooding the log buffer.
                print("DivineCamera: Could not get pixel buffer from sample buffer")
                return
            }

            #if os(iOS)
            if !meteringGate.isSettled { checkMeteringSettled(from: connection) }
            #endif

            // The preview texture is driven by previewOutput while the
            // preview-optimized path is engaged; otherwise videoOutput drives it.
            if !previewDrivesTexture {
                updatePreviewTexture(pixelBuffer: pixelBuffer, sampleBuffer: sampleBuffer)
            }

            // Write every frame captured inside the recording window — which
            // outlives isRecording while a stop waits for the pipeline.
            if let window = recordingWindow, let writer = assetWriter, let videoInput = videoWriterInput, let adaptor = pixelBufferAdaptor {
                let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)

                // Captured at or after the stop: every frame the clip covers
                // has now been delivered.
                if let stop = window.stop, timestamp >= stop {
                    finishPendingStop(end: "delivered")
                    return
                }

                // Open the session on the first frame captured inside the
                // window, never on the first one delivered: a look-ahead
                // stabilization mode delivers frames captured ~1s before the
                // tap, and anchoring on one puts pre-tap picture over audio
                // that does not exist yet.
                if !isWriterSessionStarted && writer.status == .writing {
                    guard timestamp >= window.start else {
                        preRollFrameCount += 1
                        return
                    }
                    writer.startSession(atSourceTime: timestamp)
                    isWriterSessionStarted = true
                    writerAnchorPTS = timestamp
                    let latency = videoClockNow() - timestamp
                    videoDeliveryLatency = latency
                    let latencySeconds = latency.isNumeric ? max(latency.seconds, 0) : 0
                    writerSessionStartedAt = Date().addingTimeInterval(-latencySeconds)
                    // Native-only event (sample-buffer delegate, no method
                    // call): reclaim the UI engine's diagnostics sink first.
                    reclaimLogSink?()
                    DivineCameraLog.shared.debug("DivineCamera: Writer session started at \(timestamp.seconds)")
                    // Sound captured while this frame was still in the
                    // pipeline goes in ahead of everything that follows.
                    if let audioInput = audioWriterInput {
                        appendPendingAudio(to: audioInput)
                    }
                }

                if isWriterSessionStarted { slowMotionTakeFrames.delivered += 1 }
                if writer.status == .writing && videoInput.isReadyForMoreMediaData {
                    // A slow-motion take too is written at its capture
                    // rate: SlowMotion.retime slows the finished file.
                    let written = adaptor.append(pixelBuffer, withPresentationTime: timestamp)
                    if written { slowMotionTakeFrames.written += 1 }
                    // Track the frame's END, not its start, so endSession keeps
                    // the last frame's full duration. Capture buffers usually
                    // carry a valid duration; fall back to ~30fps if not.
                    let frameDuration = CMSampleBufferGetDuration(sampleBuffer)
                    let endDuration =
                        frameDuration.isNumeric && frameDuration.seconds > 0
                            ? frameDuration
                            : CMTime(value: 1, timescale: 30)
                    lastVideoFrameEndPTS = timestamp + endDuration
                } else if isWriterSessionStarted {
                    slowMotionTakeFrames.encoderBusy += 1
                }
            }
        }
        // The second camera of a dual-camera session: its own texture, and
        // its silent file, opened on the main file's anchor.
        else if let secondaryOutput, output == secondaryOutput {
            guard let stream = secondaryStream,
                  let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
            stream.updatePreview(pixelBuffer)
            if let window = recordingWindow, stream.isRecording {
                stream.append(
                    pixelBuffer,
                    at: CMSampleBufferGetPresentationTimeStamp(sampleBuffer),
                    anchor: isWriterSessionStarted ? writerAnchorPTS : nil,
                    stop: window.stop
                )
            }
        }
        // Preview-optimized output drives the texture only while engaged.
        else if output == previewOutput {
            guard previewDrivesTexture,
                let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer)
            else { return }
            updatePreviewTexture(pixelBuffer: pixelBuffer, sampleBuffer: sampleBuffer)
        }
        // Handle audio output
        else if output == audioOutput {
            // The audio session stamps its buffers on its own clock, not on
            // the one the writer was anchored with. Move them over first so
            // every comparison and append below shares the video timeline.
            let sampleBuffer = retimedToVideoClock(sampleBuffer)
            // The next recording is encoded with this count; between
            // recordings it is all these buffers are used for.
            let channels = Self.channelCount(of: sampleBuffer)
            deliveredAudioChannelCount = channels
            // Note the mic's first buffer ahead of every gate below. Inside
            // them a recording that never got an audio writer input, one
            // dropped by an interruption, and one whose mic delivered nothing
            // all log micLeadInMs=n/a — and telling those apart is the whole
            // point of the field.
            if isRecording, firstSeenAudioPTS == nil {
                firstSeenAudioPTS = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
                firstRecordedAudioChannelCount = channels
            }
            // Skip appending while interrupted — iOS keeps delivering
            // (silent) buffers after the session is deactivated, which
            // would produce a valid AAC track with no sound.
            if let window = recordingWindow, !audioInterrupted, let writer = assetWriter, let audioInput = audioWriterInput {
                let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
                let beforeStop = window.stop.map { timestamp < $0 } ?? true
                if beforeStop && writer.status == .writing {
                    for (index, channel) in connection.audioChannels.enumerated() {
                        maxAudioPeakDb = max(maxAudioPeakDb, channel.peakHoldLevel)
                        if index < maxAudioPeakDbByChannel.count {
                            maxAudioPeakDbByChannel[index] = max(
                                maxAudioPeakDbByChannel[index],
                                channel.peakHoldLevel
                            )
                        } else {
                            maxAudioPeakDbByChannel.append(channel.peakHoldLevel)
                        }
                    }
                    if !isWriterSessionStarted {
                        // The mic runs ahead of the picture; hold its sound
                        // until the first frame inside the window arrives.
                        holdPendingAudio(sampleBuffer, notBefore: window.start)
                    } else {
                        appendPendingAudio(to: audioInput)
                        if pendingAudioBuffers.isEmpty && audioInput.isReadyForMoreMediaData {
                            appendAudio(sampleBuffer, to: audioInput)
                        } else {
                            // Queue behind the backlog to keep capture order.
                            holdPendingAudio(sampleBuffer, notBefore: window.start)
                        }
                    }
                }
            }
        }
    }

    /// Current time on the clock the video capture session stamps its
    /// buffers with — the timeline the recording window and the writer
    /// share. Audio is moved onto it by `retimedToVideoClock(_:)`.
    private func videoClockNow() -> CMTime {
        CMClockGetTime(
            synchronizationClock(of: captureSession) ?? CMClockGetHostTimeClock()
        )
    }

    /// Channels per frame of an audio buffer; nil when it carries no
    /// readable audio format.
    private static func channelCount(of sampleBuffer: CMSampleBuffer) -> Int? {
        guard let format = CMSampleBufferGetFormatDescription(sampleBuffer),
              let stream = CMAudioFormatDescriptionGetStreamBasicDescription(format) else {
            return nil
        }
        return Int(stream.pointee.mChannelsPerFrame)
    }

    private static func endTime(of sampleBuffer: CMSampleBuffer) -> CMTime {
        let start = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        let duration = CMSampleBufferGetDuration(sampleBuffer)
        return duration.isNumeric ? start + duration : start
    }

    /// Holds an audio buffer until the writer can take it. Sound that ended
    /// before `start` was captured before the recording began and is
    /// dropped; past `maxPendingAudioSeconds` of backlog the oldest goes, so
    /// a writer session that never opens cannot grow this without bound.
    /// `videoOutputQueue` only.
    private func holdPendingAudio(_ sampleBuffer: CMSampleBuffer, notBefore start: CMTime) {
        guard Self.endTime(of: sampleBuffer) > start else { return }
        pendingAudioBuffers.append(sampleBuffer)
        let newest = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        while let oldest = pendingAudioBuffers.first,
              (newest - CMSampleBufferGetPresentationTimeStamp(oldest)).seconds
                > Self.maxPendingAudioSeconds {
            pendingAudioBuffers.removeFirst()
        }
    }

    /// Appends held audio in capture order for as long as the writer accepts
    /// it. Buffers that end before the writer anchor are dropped — the
    /// session starts after them; the one that straddles it is appended and
    /// trimmed by the writer. `videoOutputQueue` only.
    private func appendPendingAudio(to audioInput: AVAssetWriterInput) {
        while let next = pendingAudioBuffers.first {
            if let anchor = writerAnchorPTS, Self.endTime(of: next) <= anchor {
                pendingAudioBuffers.removeFirst()
                continue
            }
            guard audioInput.isReadyForMoreMediaData else { return }
            pendingAudioBuffers.removeFirst()
            appendAudio(next, to: audioInput)
        }
    }

    private func appendAudio(_ sampleBuffer: CMSampleBuffer, to audioInput: AVAssetWriterInput) {
        audioInput.append(sampleBuffer)
        if firstAppendedAudioPTS == nil {
            firstAppendedAudioPTS = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        }
        appendedAudioBufferCount += 1
    }

    /// The clock a capture session stamps its output buffers on.
    ///
    /// `synchronizationClock` requires iOS 15.4, which the app's 16.0
    /// deployment target always satisfies.
    private func synchronizationClock(of session: AVCaptureSession?) -> CMClock? {
        guard let session else { return nil }
        return session.synchronizationClock
    }

    /// Re-stamps an audio buffer from the audio capture session's clock onto
    /// the video capture session's clock.
    ///
    /// "All capture output sample buffer timestamps are on the
    /// synchronizationClock timebase" (AVCaptureSession.h) — per session. A
    /// video-only session runs on the host clock; an audio-only session runs
    /// on an audio clock, which "may drift from CMClockGetHostTimeClock()"
    /// (CMAudioClock.h). The writer session is opened with a video PTS, so an
    /// audio PTS handed over unconverted lands wherever the audio clock
    /// happens to sit: on an M4 iPad within ~60ms, on a field iPhone 0.9–1.8s
    /// early, which the writer edits out at the head and repays as silence at
    /// the tail (#7888). `CMSyncConvertTime` is the conversion AVFoundation
    /// itself documents for exactly this.
    ///
    /// Returns the buffer unchanged outside a recording window (nothing
    /// downstream reads it then, and the audio session runs between
    /// recordings; the window outlives `isRecording` while a stop drains), when
    /// both sessions already share a clock, or when any later step of the
    /// retime fails -- an unavailable clock, unreadable timing info, a
    /// non-numeric converted timestamp, or a failed buffer copy. Every
    /// retime failure while recording counts against
    /// `audioRetimeFailureCount`. The data buffer is shared in every case;
    /// only the timing is ever replaced. Runs on `videoOutputQueue`.
    private func retimedToVideoClock(_ sampleBuffer: CMSampleBuffer) -> CMSampleBuffer {
        guard recordingWindow != nil else { return sampleBuffer }
        guard let audioClock = synchronizationClock(of: audioCaptureSession),
              let videoClock = synchronizationClock(of: captureSession) else {
            audioRetimeFailureCount += 1
            return sampleBuffer
        }
        if audioClock == videoClock {
            if audioClockOffset == nil {
                audioClockOffset = .zero
            }
            return sampleBuffer
        }

        var timing = CMSampleTimingInfo()
        guard CMSampleBufferGetSampleTimingInfo(
            sampleBuffer, at: 0, timingInfoOut: &timing) == noErr,
            timing.presentationTimeStamp.isNumeric else {
            audioRetimeFailureCount += 1
            return sampleBuffer
        }

        let rawPTS = timing.presentationTimeStamp
        let convertedPTS = CMSyncConvertTime(rawPTS, from: audioClock, to: videoClock)
        guard convertedPTS.isNumeric else {
            audioRetimeFailureCount += 1
            return sampleBuffer
        }
        timing.presentationTimeStamp = convertedPTS
        if timing.decodeTimeStamp.isNumeric {
            timing.decodeTimeStamp = CMSyncConvertTime(
                timing.decodeTimeStamp, from: audioClock, to: videoClock)
        }

        // One timing entry covers the whole buffer: `duration` is the
        // per-sample duration and the PTS names the first sample.
        var retimed: CMSampleBuffer?
        let status = CMSampleBufferCreateCopyWithNewTiming(
            allocator: kCFAllocatorDefault,
            sampleBuffer: sampleBuffer,
            sampleTimingEntryCount: 1,
            sampleTimingArray: &timing,
            sampleBufferOut: &retimed
        )
        guard status == noErr, let retimed else {
            audioRetimeFailureCount += 1
            return sampleBuffer
        }
        if audioClockOffset == nil {
            audioClockOffset = convertedPTS - rawPTS
        }
        return retimed
    }

    /// Publishes a freshly captured frame to the Flutter texture and handles
    /// first-frame initialization and pending camera-switch completion. Called
    /// from whichever output currently drives the preview — `previewOutput`
    /// while the preview-optimized path is engaged, otherwise `videoOutput`.
    private func updatePreviewTexture(
        pixelBuffer: CVPixelBuffer,
        sampleBuffer: CMSampleBuffer
    ) {
        // Thread-safe update of the pixel buffer for preview
        pixelBufferLock.lock()
        let isFirstFrame = latestSampleBuffer == nil
        latestSampleBuffer = sampleBuffer
        pixelBufferRef = pixelBuffer
        pixelBufferLock.unlock()

        if isFirstFrame {
            // Native-only event (sample-buffer delegate, no method call):
            // reclaim the UI engine's diagnostics sink first.
            reclaimLogSink?()
            DivineCameraLog.shared.debug("DivineCamera: First frame received! Pixel buffer dimensions: \(CVPixelBufferGetWidth(pixelBuffer))x\(CVPixelBufferGetHeight(pixelBuffer))")

            // Complete initialization now that we know frames are flowing
            DispatchQueue.main.async { [weak self] in
                self?.completeInitializationIfNeeded(timedOut: false)
            }
        }

        // A slow-motion camera delivers up to 240 frames a second; the screen
        // shows 60, so the others only replace the buffer.
        if slowMotionFrameRate != nil, !isFirstFrame, switchCameraCompletion == nil {
            let time = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
            if let last = lastPreviewNotifyPTS,
               (time - last).seconds < 1.0 / 60.0,
               (time - last).seconds >= 0 {
                return
            }
            lastPreviewNotifyPTS = time
        }

        // Notify Flutter on main thread that a new frame is available
        DispatchQueue.main.async { [weak self] in
            guard let self = self, self.textureId >= 0 else { return }
            self.textureRegistry.textureFrameAvailable(self.textureId)
        }

        // Complete camera switch if waiting for first frame from new camera.
        // This is done AFTER textureFrameAvailable so Flutter shows the new frame
        // before receiving the state update with the new lens.
        if let switchCompletion = switchCameraCompletion {
            switchCameraCompletion = nil
            let state = getCameraState()
            switchCompletion(state, nil)
        }
    }
}

// MARK: - AVCaptureAudioDataOutputSampleBufferDelegate

extension CameraController: AVCaptureAudioDataOutputSampleBufferDelegate {
    // Audio samples are handled in the captureOutput method above
}

// MARK: - Slow motion

extension CameraController {
    /// The slow-motion rates the main camera can capture, lowest first.
    /// Empty on the Mac and while dual capture runs.
    private func currentSlowMotionFrameRates() -> [Int] {
        #if os(iOS)
        guard !isDualCameraEnabled, let device = slowMotionHomeDevice ?? videoDevice else {
            return []
        }
        return slowMotionOptions(of: device).keys.sorted()
        #else
        return []
        #endif
    }

    /// Captures at `frameRate` for slow motion, or at normal speed when it
    /// is nil, by switching the camera's format. Completes with the camera
    /// state once the camera runs at the new rate.
    ///
    /// A multi-lens camera captures fast rates only on its wide lens: slow
    /// motion then records with that lens alone, and goes back to the
    /// multi-lens camera when it ends.
    func setSlowMotionFrameRate(
        _ frameRate: Int?,
        completion: @escaping ([String: Any]?, String?) -> Void
    ) {
        #if os(iOS)
        guard !isRecording, !isFinalizingRecording else {
            completion(nil, "Cannot change slow motion while recording")
            return
        }
        guard frameRate == nil || !isDualCameraEnabled else {
            completion(nil, "Cannot record slow motion with dual camera")
            return
        }
        sessionQueue.async { [weak self] in
            guard let self else { return }
            let finish: (String?) -> Void = { error in
                DispatchQueue.main.async {
                    if let error {
                        completion(nil, error)
                    } else {
                        completion(self.getCameraState(), nil)
                    }
                }
            }
            guard let session = self.captureSession, let current = self.videoDevice else {
                finish("Camera not initialized")
                return
            }
            if frameRate == self.slowMotionFrameRate {
                finish(nil)
                return
            }
            let home = self.slowMotionHomeDevice ?? current
            // The zoom on screen. A format change resets it, and the lens
            // counts it from another point.
            let userZoom = current.videoZoomFactor * self.nativeToUserZoomScale
            session.beginConfiguration()
            if let rate = frameRate {
                guard let option = self.slowMotionOptions(of: home)[rate] else {
                    session.commitConfiguration()
                    finish("This camera cannot record slow motion at \(rate) fps")
                    return
                }
                let wasSlowMotion = self.slowMotionFrameRate != nil
                if !wasSlowMotion {
                    self.presetBeforeSlowMotion = session.sessionPreset
                }
                // The format goes on after the input: adding an input
                // applies the session preset to its camera.
                var failure = self.useCamera(option.device, in: session)
                if failure == nil {
                    do {
                        try option.device.lockForConfiguration()
                        option.device.activeFormat = option.format
                        let duration = CMTime(value: 1, timescale: CMTimeScale(rate))
                        option.device.activeVideoMinFrameDuration = duration
                        option.device.activeVideoMaxFrameDuration = duration
                        option.device.unlockForConfiguration()
                    } catch {
                        failure = "Cannot configure the camera: \(error.localizedDescription)"
                    }
                }
                if let failure {
                    if !wasSlowMotion {
                        _ = self.useCamera(home, in: session)
                        self.restorePreset(in: session)
                        self.presetBeforeSlowMotion = nil
                    }
                    session.commitConfiguration()
                    if let device = self.videoDevice { self.updateCameraProperties(device: device) }
                    finish(failure)
                    return
                }
                self.slowMotionFrameRate = rate
                self.slowMotionHomeDevice = home
                self.lastPreviewNotifyPTS = nil
            } else {
                self.leaveSlowMotion(session, restoringCamera: true)
            }
            _ = self.applyVideoStabilization()
            session.commitConfiguration()
            guard let device = self.videoDevice else {
                finish("Camera not initialized")
                return
            }
            self.updateCameraProperties(device: device)
            self.setUserZoom(userZoom, on: device)
            let size = CMVideoFormatDescriptionGetDimensions(device.activeFormat.formatDescription)
            DivineCameraLog.shared.info(
                "Slow motion \(frameRate.map { "at \($0) fps" } ?? "off") "
                    + "(\(size.width)x\(size.height), \(device.localizedName))",
                name: "DivineCamera.SlowMotion"
            )
            finish(nil)
        }
        #else
        completion(nil, "Slow motion is not supported on this platform")
        #endif
    }

    #if os(iOS)
    /// The camera and format to capture each slow-motion rate with when
    /// `home` is the main camera, by rate: the size of the normal
    /// recording, at the rate. `home` itself where it can, else the wide
    /// lens of a multi-lens `home`.
    private func slowMotionOptions(
        of home: AVCaptureDevice
    ) -> [Int: (device: AVCaptureDevice, format: AVCaptureDevice.Format)] {
        slowMotionLock.lock()
        if slowMotionFrameRate == nil || normalFormatByDevice[home.uniqueID] == nil {
            // At normal speed the preset's format is active: it is what a
            // normal take records.
            let description = home.activeFormat.formatDescription
            let size = CMVideoFormatDescriptionGetDimensions(description)
            normalFormatByDevice[home.uniqueID] = (
                width: size.width,
                height: size.height,
                pixelFormat: CMFormatDescriptionGetMediaSubType(description)
            )
        }
        let normal = normalFormatByDevice[home.uniqueID]
        slowMotionLock.unlock()
        guard let normal else { return [:] }

        var devices = [home]
        if home.constituentDevices.count > 1 {
            devices += home.constituentDevices.filter { $0.deviceType == .builtInWideAngleCamera }
        }
        var options: [Int: (device: AVCaptureDevice, format: AVCaptureDevice.Format)] = [:]
        for device in devices {
            let formats = device.formats
            let candidates = formats.map { format -> SlowMotion.Candidate in
                let size = CMVideoFormatDescriptionGetDimensions(format.formatDescription)
                return SlowMotion.Candidate(
                    width: size.width,
                    height: size.height,
                    pixelFormat: CMFormatDescriptionGetMediaSubType(format.formatDescription),
                    maxFrameRate: format.videoSupportedFrameRateRanges
                        .map(\.maxFrameRate).max() ?? 0,
                    isBinned: format.isVideoBinned
                )
            }
            let chosen = SlowMotion.formatIndices(
                candidates,
                width: normal.width,
                height: normal.height,
                pixelFormat: normal.pixelFormat
            )
            for (rate, index) in chosen where options[rate] == nil {
                options[rate] = (device, formats[index])
            }
        }

        slowMotionLock.lock()
        let isFirstLookup = slowMotionLoggedDevices.insert(home.uniqueID).inserted
        slowMotionLock.unlock()
        if isFirstLookup {
            let offered = options.keys.sorted()
                .map { "\($0) fps on \(options[$0]!.device.localizedName)" }
            DivineCameraLog.shared.info(
                "Slow-motion rates of \(home.localizedName) at \(normal.width)x\(normal.height): "
                    + (offered.isEmpty ? "none" : offered.joined(separator: ", ")),
                name: "DivineCamera.SlowMotion"
            )
        }
        return options
    }

    /// Makes `device` the main camera. Call inside a session configuration.
    /// Returns why it could not, keeping the old camera then.
    private func useCamera(_ device: AVCaptureDevice, in session: AVCaptureSession) -> String? {
        guard device !== videoDevice else { return nil }
        let newInput: AVCaptureDeviceInput
        do {
            newInput = try AVCaptureDeviceInput(device: device)
        } catch {
            return "Cannot open \(device.localizedName): \(error.localizedDescription)"
        }
        let oldInput = videoInput
        if let oldInput { session.removeInput(oldInput) }
        guard session.canAddInput(newInput) else {
            if let oldInput, session.canAddInput(oldInput) { session.addInput(oldInput) }
            return "Cannot record with \(device.localizedName)"
        }
        session.addInput(newInput)
        videoInput = newInput
        videoDevice = device
        // A new input makes new connections, at their defaults.
        applyVideoConnectionSettings()
        return nil
    }

    /// Puts the camera back on normal speed after slow motion. Call inside
    /// a session configuration. `restoringCamera` false keeps the camera
    /// slow motion used, for a lens switch that replaces it anyway.
    private func leaveSlowMotion(_ session: AVCaptureSession, restoringCamera: Bool) {
        guard slowMotionFrameRate != nil else { return }
        resetFrameDuration(of: videoDevice)
        if restoringCamera, let home = slowMotionHomeDevice {
            if let failure = useCamera(home, in: session) {
                DivineCameraLog.shared.warning(
                    "Slow motion could not go back to \(home.localizedName): \(failure)",
                    name: "DivineCamera.SlowMotion"
                )
            }
        }
        restorePreset(in: session)
        resetFrameDuration(of: videoDevice)
        presetBeforeSlowMotion = nil
        slowMotionHomeDevice = nil
        slowMotionFrameRate = nil
        lastPreviewNotifyPTS = nil
    }

    private func restorePreset(in session: AVCaptureSession) {
        let preset = presetBeforeSlowMotion.flatMap { $0 == .inputPriority ? nil : $0 }
            ?? videoQualityPreset
        if session.canSetSessionPreset(preset) {
            session.sessionPreset = preset
        }
    }

    private func resetFrameDuration(of device: AVCaptureDevice?) {
        guard let device, (try? device.lockForConfiguration()) != nil else { return }
        device.activeVideoMinFrameDuration = .invalid
        device.activeVideoMaxFrameDuration = .invalid
        device.unlockForConfiguration()
    }

    /// Zooms `device` to `userZoom` as the zoom control counts it, within
    /// what the device can.
    private func setUserZoom(_ userZoom: CGFloat, on device: AVCaptureDevice) {
        guard (try? device.lockForConfiguration()) != nil else { return }
        device.videoZoomFactor = min(
            max(userZoom / nativeToUserZoomScale, device.minAvailableVideoZoomFactor),
            device.maxAvailableVideoZoomFactor
        )
        device.unlockForConfiguration()
        currentZoom = device.videoZoomFactor * nativeToUserZoomScale
    }
    #endif

    /// Slows the take written to `url` `slowdown` times and logs how it
    /// went. Deletes the file when it could not: at its capture rate the
    /// take would play at the wrong speed. Returns why it could not.
    fileprivate static func slowTake(at url: URL, by slowdown: Int) -> String? {
        let started = Date()
        let failure = SlowMotion.retime(fileAt: url, slowdown: slowdown)
        if let failure {
            DivineCameraLog.shared.error(
                "Could not slow the take \(slowdown)x: \(failure)",
                name: "DivineCamera.SlowMotion"
            )
            try? FileManager.default.removeItem(at: url)
        } else {
            DivineCameraLog.shared.info(
                "Slowed the take \(slowdown)x in "
                    + "\(Int(Date().timeIntervalSince(started) * 1000))ms",
                name: "DivineCamera.SlowMotion"
            )
        }
        return failure
    }

    /// Mirrors what the front camera records, or stops mirroring it, on the
    /// running session. `completion` runs on the main queue.
    func setMirrorFrontCameraOutput(
        _ enabled: Bool,
        completion: @escaping ([String: Any]?, String?) -> Void
    ) {
        sessionQueue.async { [weak self] in
            guard let self else {
                DispatchQueue.main.async { completion(nil, "The camera was released") }
                return
            }
            guard !self.isRecording, !self.isFinalizingRecording else {
                DispatchQueue.main.async { completion(nil, "Cannot change mirroring while recording") }
                return
            }
            if enabled != self.mirrorFrontCameraOutput {
                self.mirrorFrontCameraOutput = enabled
                self.captureSession?.beginConfiguration()
                self.applyVideoConnectionSettings()
                if let connection = self.secondaryOutput?.connection(with: .video),
                   connection.isVideoMirroringSupported {
                    connection.isVideoMirrored =
                        self.secondaryDevice?.position == .front && enabled
                }
                self.captureSession?.commitConfiguration()
                #if os(iOS)
                // Left and right of the stereo image follow the picture.
                self.refreshStereoInputAfterCameraChange(finalizing: false)
                #endif
                DivineCameraLog.shared.info(
                    "Front camera mirroring \(enabled ? "on" : "off")",
                    name: "DivineCamera.Recording"
                )
            }
            DispatchQueue.main.async { completion(self.getCameraState(), nil) }
        }
    }

    /// Orients and mirrors the video, photo and preview connections for the
    /// main camera.
    private func applyVideoConnectionSettings() {
        let mirrored = currentLens == .front && mirrorFrontCameraOutput
        if let videoConnection = videoOutput?.connection(with: .video) {
            Self.applyCaptureOrientation(to: videoConnection)
            if videoConnection.isVideoMirroringSupported {
                videoConnection.isVideoMirrored = mirrored
            }
        }
        if let photoConnection = photoOutput?.connection(with: .video) {
            Self.applyCaptureOrientation(to: photoConnection)
            if photoConnection.isVideoMirroringSupported {
                photoConnection.isVideoMirrored = mirrored
            }
        }
        if previewOptimizedActive,
           let previewConnection = previewOutput?.connection(with: .video) {
            Self.applyCaptureOrientation(to: previewConnection)
            if previewConnection.isVideoMirroringSupported {
                previewConnection.isVideoMirrored = mirrored
            }
        }
    }
}
