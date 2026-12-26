# divine_camera

Status: Current
Validated against: `pubspec.yaml` and the native sources on 2026-12-26.

Purpose: Flutter camera plugin used by Divine for recording video on Android, iOS and macOS.

Used by: the video recorder, through the app's `CameraMobileService`. How the recorder sits on top of this plugin is in [`CAMERA_ARCHITECTURE.md`](../../docs/CAMERA_ARCHITECTURE.md).

Test locally:

```bash
cd mobile/packages/divine_camera
flutter test
```

iOS and macOS share one Swift implementation under `darwin/`
(`sharedDarwinSource: true`), laid out as a Swift package so the app links it
with Swift Package Manager. Platform differences sit behind `#if os(iOS)` /
`#if os(macOS)`: the Mac has no `AVAudioSession`, no lens array, zoom or
stabilization, no flash, and keeps its camera's landscape orientation instead
of rotating frames to portrait.

## Optional capabilities

Not every camera can do these, so ask the camera state before offering one.
None of them exist on macOS.

| Capability | Dart API | Native side |
|---|---|---|
| Two cameras at once | `setDualCameraEnabled`, `VideoRecordingResult.secondary` | `AVCaptureMultiCamSession` on iOS, CameraX concurrent cameras on Android |
| Slow motion at 60, 120 or 240 fps, saved at 30 fps without sound | `setSlowMotionFrameRate` | `SlowMotion.swift`; `SlowMotion.kt` and `HighSpeedCamera.kt` |
| Exposure, focus and white balance, held or by hand | `setPictureSettings`, `CameraPictureCapabilities` | Manual temperature and tint on iOS only |
| Low-light boost | `setLowLightBoostEnabled` | iOS devices that report it, and Android 15 phones with the low-light boost exposure mode; never with two cameras |
| Choosing the microphone | `getAudioInputs`, `setAudioInput` | Without a choice, Android prefers an attached USB microphone (`AudioInputSource.kt`), and an iPhone records its built-in microphones in stereo with one camera (`StereoAudioInput.swift`) |
| Level | `gravityUpdates` | `GravityStreamHandler` |
| Watch remotes | `updateRemoteRecorderState`, `RemoteRecordTrigger.watchStart` / `watchStop` | `WatchRemoteLink.swift` and `WearRemoteLink.kt`; the protocol is in the [Wear OS README](../../android/wear/README.md) |

## Android native tests

Run Android native unit tests with JDK 17, as in `.github/workflows/divine_camera.yaml`.
The current Mockito dependency cannot create mocks on JDK 21. Follow the
[Android setup](../../docs/ANDROID_LOCAL_SETUP.md#running-gradle-directly) to
set `FLUTTER_ROOT` and prepare `local.properties` first.

```bash
cd mobile/android
./gradlew :divine_camera:testDebugUnitTest
```

## Native diagnostics sink ownership

Curated native diagnostics are forwarded to Dart's `UnifiedLogger` through a
process-wide sink (`DivineCameraLog.sink`). Because the app also runs a
background Flutter engine (Firebase Messaging) that can register this plugin,
that singleton must always be owned by the **UI engine**, or native-only events
(e.g. a volume-key callback, an audio-session interruption) could be routed to
the wrong isolate or dropped.

Ownership is bound to the UI lifecycle as closely as each platform allows:

- **Android** — ownership is tied to the `ActivityAware` lifecycle. The sink is
  claimed in `onAttachedToActivity` / `onReattachedToActivityForConfigChanges`
  and released (ownership-guarded) in `onDetachedFromActivity`. A background
  engine attaches to the engine but never to an Activity, so it can never own
  the sink — not even transiently. `onMethodCall` re-claims as defense-in-depth.
- **iOS and macOS** — `FlutterPlugin` has no Activity-attachment lifecycle, so the sink is
  re-asserted at every UI-bound entry point: each method call, plus the
  native-only callbacks that fire without one — the volume/Bluetooth and
  suppression-timer callbacks (`VolumeKeyHandler`) and, in `CameraController`,
  the audio-session interruption observer, the sample-buffer delegate's
  first-frame / writer-start breadcrumbs, the frame watchdog and init-timeout
  timers, and the max-duration auto-stop's recording-finalization breadcrumbs
  (including the #4779 "WITHOUT audio track" warning). Those native sources only
  ever exist on the UI engine. macOS shares this code; desktop has no
  background `FlutterEngine` that could steal the sink, so there the reclaims
  are harmless rather than required.

Teardown is always ownership-guarded: a plugin instance only clears the sink
when it still points at that instance, so one engine cannot silence another's
diagnostics.

## Microphone lifecycle on iOS

iOS runs a dedicated audio `AVCaptureSession` next to the video one and keeps
it open between recordings so the record tap is instant; Android opens the mic
per recording through CameraX. Three rules govern when the iOS mic is open:

- **Pre-warm** — built and started about 1s after the first preview frame
  (`completeInitializationIfNeeded`), so the attach cost (`setCategory`,
  AudioToolbox load, `startRunning`) is paid off the record tap.
- **Released on pause** — `pausePreview(releaseAudio: true)` stops it and
  deactivates the shared `AVAudioSession`, so a locked phone shows no recording
  indicator (#5869). `resumePreview()` reattaches. A take whose file is still
  being written keeps the mic until the writer finishes, which then releases
  it if the preview is still paused (#10195).
- **Closed for the countdown** — `suspendAudioCapture()` stops it before the
  countdown beeps play out of the speaker and `resumeAudioCapture()` reopens
  it after the last beep (#4539). With the mic open through the beeps, the
  input level iOS settles on takes seconds to recover and a countdown clip
  starts quiet and grows louder. Only the capture session stops; the audio
  session stays active so the beeps keep playing and the reopen takes the
  cheap restart path. A record tap reopens the mic on its own, so a cancelled
  countdown never records without audio.

`attachAudioToSessionIfNeeded()` is the single reopen path for all three, and
`ios_countdown_mic_release_contract_test.dart` pins the countdown rules and
`ios_pause_mic_release_contract_test.dart` the hold while a take is written.

macOS runs the same dedicated audio session without an `AVAudioSession` to
configure, and keeps the mic open through the countdown: the input-level
recovery is an iPhone behaviour, and stopping the mic session makes macOS show
a "Call Ended" notice.
