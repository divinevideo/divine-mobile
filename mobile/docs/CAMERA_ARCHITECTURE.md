# Camera Architecture

Status: Current
Validated against: recorder code on `main` at `7350302a84` on 2026-12-31.

How the video recorder is put together, from the route to the native camera. What each recorder mode offers the creator is in [`VIDEO_EDITOR_FEATURES.md`](VIDEO_EDITOR_FEATURES.md#getting-into-the-editor); the native microphone lifecycle and diagnostics are in the [`divine_camera` README](../packages/divine_camera/README.md).

## Layers

One code path serves every platform that can record. Platform differences live in the native code of the `divine_camera` plugin, not in the app.

| Layer | Code | Role |
|---|---|---|
| Route | [`VideoRecorderRoute`](../lib/screens/video_recorder_screen.dart), registered in [`video_routes.dart`](../lib/router/routes/video_routes.dart) | `VideoRecorderRouteData` reads the query parameters and keeps the screen in portrait; `VideoRecorderRoute` wraps the recorder in `CameraPermissionGate` |
| UI | `VideoRecorderView` and the per-mode stacks under [`lib/widgets/video_recorder/modes/`](../lib/widgets/video_recorder/modes) | Renders state, dispatches events, owns navigation |
| State | [`VideoRecorderBloc`](../lib/blocs/video_recorder/video_recorder_bloc.dart) | Recorder state, recording start/stop, modes, zoom, focus, countdown, stop motion, color mask, second camera, slow motion, camera settings, look |
| Camera API | [`CameraService`](../lib/services/video_recorder/camera/camera_base_service.dart) | The app's camera interface; `CameraService.create()` picks the implementation. What only some cameras can do sits in separate interfaces the bloc asks for with `is`: `DualCameraCapture`, `SlowMotionCapture`, `CameraLevelSensor`, `LowLightBoostControl`, `AudioInputSelection` |
| Plugin | [`divine_camera`](../packages/divine_camera) (`DivineCamera.instance`) | Method channel to the native camera, preview texture |
| Native | CameraX on Android; `AVCaptureSession` with `AVAssetWriter` on iOS and macOS | Capture, encoding, audio session |

Recorded clips leave the bloc for `ClipManagerNotifier` in [`clip_manager_provider.dart`](../lib/providers/clip_manager_provider.dart), a Riverpod notifier. The bloc reaches it, the video editor notifier and `SharedPreferences` through injected accessors, so it imports no Riverpod itself. `_VideoRecorderBlocScope` builds the bloc and keys its `BlocProvider` on those dependencies, so a dependency rebuilt at runtime gives a fresh bloc (see `state_management.md`).

## Platforms

| Platform | `CameraService` | Native side |
|---|---|---|
| Android | `CameraMobileService` | `divine_camera`, CameraX `VideoCapture<Recorder>` |
| iOS | `CameraMobileService` | `divine_camera`, Swift under `darwin/` |
| macOS | `CameraMobileService` | The same Swift as iOS. The Mac has no lens array, zoom, stabilization or flash, and none of the exposure, focus, white balance, level or microphone settings |
| Linux | `CameraLinuxService` | None. A stub that reports `CameraInitializationError.unsupportedPlatform`; see [`LINUX_SUPPORT.md`](LINUX_SUPPORT.md) |
| Web | `CameraMobileService`, never initialized | No web plugin backend, so recording is not supported. `VideoRecorderRoute` builds only `CameraPermissionGate`, which shows the "not supported on web" screen, and the editor routes open the library's web screen instead. That keeps the recorder view and the editor out of the web bundle |

## Opening the recorder

The recorder lives at `/video-recorder` (`RoutePaths.videoRecorder`). A preselected sound (`RecorderSoundSelection`) rides in `extra`. The route reads these query parameters:

| Parameter | Meaning |
|---|---|
| `entry_point` | Where the creator came from, for analytics. One of the `CreationEntryPoint` names; anything else counts as `direct` |
| `auto_record=true` | The bottom-nav hold shortcut: capture mode, and recording starts once the camera is ready |
| `challenge_recording` | The challenge the take is recorded for |
| `collab_room` | The Together room whose part is filmed. The part itself comes from `collabRoomPartProvider`; without it the recorder opens as usual |

The same recorder opens in five situations:

- **Standalone.** In-app camera buttons (camera FAB, bottom nav, desktop rail, empty library) call `pushToCameraWithPermission` from [`camera_permission_check.dart`](../lib/utils/camera_permission_check.dart), which asks for permission on the current page and only navigates once the answer is final. Direct navigation (quick actions, deep links, video replies, challenges) reaches the route unasked, and `CameraPermissionGate` fires the dialog itself.
- **From the video editor.** The editor pushes `VideoRecorderScreen(fromEditor: true)` to add a clip. There is no permission gate, no bottom bar and no sound chip, and the persisted mode is not restored: over a stop-motion composition the recorder opens in Stop Motion, over a 60s session in 60s. `cropGuideAspectRatio` and `cropGuideShape` draw a split-screen cell over the viewfinder.
- **For a part in a Together room.** The room opens the route with `collab_room`; see [Modes](#modes).
- **For a reaction from the clip library.** [`library_reaction.dart`](../lib/widgets/library/library_reaction.dart) pushes `VideoRecorderRoute(fromEditor: true)` with the reaction's cell as crop guide. The second camera and slow motion are off, Back during a take stops the take before it leaves, and `ReactionRecordingOwner` keeps the take with the account that opened the camera.
- **From a direct message.** [`dm_clip_recorder.dart`](../lib/screens/inbox/conversation/dm_clip_recorder.dart) also uses `fromEditor: true`. An unfinished camera session is kept as a draft first, and the takes stay in the clip library.

On its first frame the view (`_openRecorder`) marks a page as open through `OverlayVisibility` (pausing the feed's players) and dispatches `VideoRecorderInitializeRequested`. It then shows the one-time "why six seconds?" sheet and, in 60s mode, that mode's one-time explainer, and offers an autosaved session back, except for a reaction or a Together part. `auto_record` starts a take only when neither the "why six seconds?" sheet nor an autosaved session is waiting; otherwise the recorder opens in Capture without recording. Remote triggers are paused during all of this.

## Permissions

`CameraPermissionBloc` is created once in [`app_composition_root.dart`](../lib/startup/app_composition_root.dart) and asks [`PermissionsService`](../packages/permissions_service) for camera and microphone access. Once both are granted it also asks for the gallery, so takes can be copied there; a refusal changes nothing else.

| Platform | Backed by |
|---|---|
| iOS, Android | `permission_handler` |
| macOS | The `openvine/native_camera` channel to [`macos/NativeCameraPlugin.swift`](../macos/NativeCameraPlugin.swift), which calls `AVCaptureDevice.authorizationStatus` / `requestAccess` and opens System Settings. The plugin does nothing else; recording runs through `divine_camera` |
| Linux | No check. The bloc reports `authorized` |

There is no in-app priming screen: the OS dialog always follows the user's camera tap. A permission the OS will no longer ask for (`requiresSettings`) shows the gate's settings prompt. `CameraPermissionRequest` uses `restartable()` because the Android dialog dismissed with the back button can leave `permission_handler`'s request hanging forever; the next tap supersedes it.

The usage descriptions are `NSCameraUsageDescription` and `NSMicrophoneUsageDescription` in `ios/Runner/Info.plist` and `macos/Runner/Info.plist`, and `CAMERA` plus `RECORD_AUDIO` in `android/app/src/main/AndroidManifest.xml`.

## Camera startup

`VideoRecorderInitializeRequested` restores the last-used mode, lens (default: back, or front on a Mac) and stabilization (default: `standard`, since `auto` resolves on iOS to a look-ahead mode that delays every stop by about 1.6 s). A challenge or a video reply cannot be a series, so it opens in Capture when the last mode was 60s, and an autosaved 60s recording is first kept as a draft of its own. On macOS, `camera_macos_last_used_lens` stores the lens choice under the built-in and Continuity Camera policy. After an upgrade, the recorder starts with the built-in camera when available so a saved USB webcam choice cannot select an iPhone.

What the recorder remembers falls into two groups:

| Kept | What |
|---|---|
| In `SharedPreferences`, for the next time | Mode (`camera_last_used_recorder_mode`), lens (`camera_last_used_lens`), stabilization (`camera_last_used_stabilization`), grid (`camera_grid_lines_enabled`), level (`camera_level_enabled`), filters on or off (`camera_filters_enabled`), low-light boost (`camera_low_light_boost_enabled`), hold to record (`hold_to_record_enabled`), music mode (`music_mode_enabled`), front camera mirroring (`mirror_front_camera`) |
| Until the recorder closes | Second camera, slow motion, exposure, focus, white balance, look, microphone, ghost frame, color mask. They are applied again after a visit to the editor or the library |

`CameraService.initialize` receives what the first capture session is set up with:

- quality `VideoEditorConstants.quality` (1080p) and automatic lens switching on zoom
- `preferUnprocessedAudio` from music mode, which records the microphone without speech noise suppression
- `mirrorFrontCameraOutput` from the front camera mirroring
- the stabilization mode, applied with the first bind so Android does not rebind the camera twice

Changed on the camera settings page, music mode and the mirroring reach the open camera through `RecordingOutputControl`. iOS reconfigures its session in place; Android rebinds the camera, keeping the zoom, because CameraX fixes the mirroring and the audio source when it builds the recorder. A choice the camera refuses is taken back. Once the camera is open, `_applyCameraForRecorderMode` sets what depends on the mode: slow motion, then stabilization, then the second camera.

A Mac records only with its built-in camera or an iPhone through Continuity Camera. [`MacCameras.swift`](../packages/divine_camera/darwin/divine_camera/Sources/divine_camera/MacCameras.swift) orders the built-in camera before the iPhones. The first available camera occupies the `front` slot, and a second camera occupies `back`. The filter refuses USB webcams, capture cards and virtual cameras, because they can feed any picture to the app as if it were filmed there. Opening the recorder with no eligible camera shows `CameraInitializationError.noAllowedCamera`. Reopen the recorder to refresh the camera list after the available devices change.

Both platforms report a started camera only once its first frames are on the preview texture, which is black until then, or after a timeout. [`VideoRecorderCameraCurtain`](../lib/widgets/video_recorder/preview/video_recorder_camera_curtain.dart) covers the preview and its guides until that moment. Back from the editor, Classic's metadata screen or the library the cover is what the preview showed last, blurred and darkened, and the camera's picture opens in a circle around the record button, or from the middle in Classic, where the picture is the shutter. It is taken when recording is locked for the navigation, stays in memory only and is dropped once the camera's picture is open. Without one, as on the first start, the cover is plain and fades. With reduced motion it goes at once.

Startup is measured by the `camera_startup` performance trace, tagged with lens, quality and outcome. A failed start sets `initializationError` to a `CameraInitializationError` code rather than a message; `VideoRecorderCameraPreview` localizes it and shows it in `VideoRecorderCameraPlaceholder` until the next start begins. A start given up because the recorder was left while the camera was still starting is not a failed one.

### Remote control

Once the camera runs, the bloc enables remote record control. Volume buttons, Bluetooth clickers, headphone buttons and the watch apps then reach it as a `RemoteRecordTrigger`.

- Sheets and dialogs over the viewfinder pause it with `showWithRemoteRecordPaused` ([`remote_record_pause.dart`](../lib/widgets/video_recorder/remote_record_pause.dart)). Pauses are counted, so nested sheets work.
- With a sound selected, the volume buttons set the volume again and every remote trigger is ignored.
- The Apple Watch app ([`ios/DivineWatch`](../ios/DivineWatch)) and the Wear OS app ([`android/wear`](../android/wear/README.md)) show the state the bloc publishes as `RemoteRecorderState` and send an explicit `watchStart` or `watchStop`, so a late press cannot do the opposite of what the watch showed. Headphone buttons do not work the shutter while the Apple Watch app is installed or a reachable Wear OS watch has the remote; volume buttons still do.

## Recording a take

### Shutter gestures

Shutter surfaces that combine tap-to-toggle and long-press-to-record must route through [`ShutterGestureDetector`](../lib/widgets/video_recorder/shutter_gesture_detector.dart) instead of wiring `GestureDetector` callbacks by hand. It keeps the guard added for issue #4409:

- A tap-started recording is never stopped by an incidental long-press release on the same target.
- In press-down mode, a press on a recording started by anything else (volume key, Bluetooth remote, a dropped release) still stops it, so the button is never a dead control.
- A screen reader's activation always toggles, also in press-down mode, because it has no release.

`RecordButton` (`video_recorder_record_button.dart`) and the Classic preview (`VideoRecorderClassicStack`) use it today.

### Start

A shutter tap dispatches `VideoRecorderRecordingToggleRequested`, which becomes `VideoRecorderRecordingStartRequested` or `VideoRecorderRecordingStopRequested`. Both run with `sequential()`, so each is a FIFO queue. In stop motion the toggle captures a still instead, or starts and stops the interval loop when a timer is set (see [Modes](#modes)).

A toggle is ignored while the camera is switching. A start is ignored while navigation has locked recording, while another take is starting or stopping, and in a mode with a recording limit once less than 30 ms of it is left. While a take runs, the recorder refuses everything that would rebuild the camera session: flipping, changing the lens, stabilization, the second camera and slow motion.

When the mode supports it and a timer is set, a countdown runs first. The microphone is closed for the beeps (`suspendAudioCapture`) and the volume buttons are released, because on iOS a mic left open while the speaker plays takes seconds to recover its input level, and the clip would start quiet and grow louder (#4539).

Then the bloc starts the selected sound, calls `CameraService.startRecording` and keeps the screen awake with `WakelockPlus`. A take with a recording limit (`VideoRecorderBlocState.hasRecordingLimit`) passes what is left of it across all clips as `maxDuration`:

| Take | Limit |
|---|---|
| Classic | `VideoEditorConstants.maxDuration`, 6.3 s |
| 60s | `VideoEditorConstants.seriesMaxDuration`, 60 s |
| A part in a Together room | 6.3 s, or the part length the host set |

The native side stops at that limit on its own and reports it through `onAutoStopped`. Capture has no limit; the editor trims. A stop that arrives while the native start is still running is held in `pendingStopAfterStart` and sent once the recording has begun, so a short hold still produces a clip.

Each start is measured by the `recording_start` performance trace (`RecordingTraces` in `lib/observability/recording_traces.dart`), from the tap until the take runs. A countdown is kept out of its duration and reported as `countdown_ms`. A start ignored by the checks above reports nothing.

### Stop

The clip timer freezes at the tap, not when the native stop returns. `stopRecording()` hands back the file, and `ClipManagerNotifier.addClip` turns it into a `DivineVideoClip`. With a recording limit, a take longer than the remaining time is trimmed in the background. The clip is saved to the clip library right away. Then, detached from the stop handler so a slow pass never delays the next stop:

1. The real duration (`commonTrackEnd`, see [`VIDEO_TRACK_END_MISMATCH.md`](VIDEO_TRACK_END_MISMATCH.md)), the thumbnail and the ghost frame are read from a copy of the file, and the clip is saved again.
2. A chroma-key take is keyed into the composite the viewfinder showed. A new take holds waiting bakes back until it is over.

A take filmed with both cameras has a second file. `takeSecondaryRecording()` hands it over and it stays on the clip as a `SecondaryCameraTake`, without a library row of its own.

This work is measured by the `clip_postprocess` trace.

In parallel the clip manager signs the take with ProofMode / C2PA (`NativeProofModeService.proofFile`). Once signing settles, `RecordingGalleryBackupService` copies it to the device gallery when the user has turned that on in Settings (off by default).

A second stop result for a file that was already stopped is dropped, so one take never becomes two clips (#10194).

Each stop is measured by the `recording_stop` performance trace, from the stop until the camera has handed over the file. It records what ended the take (`trigger`: the user, the camera's auto-stop, or a reaction teardown) and whether the take was lost (`outcome=no_file`), which the bloc also reports as `RecordingProducedNoVideoException`.

## Modes

[`VideoRecorderMode`](../lib/models/video_recorder/video_recorder_mode.dart) lists the modes in mode-wheel order, and its getters decide what the recorder offers in each. The per-mode UI is in `lib/widgets/video_recorder/modes/`; Capture, Stop Motion and 60s share `VideoRecorderCaptureStack`.

| | Capture | Stop Motion | Together | 60s Series | Classic | Upload |
|---|---|---|---|---|---|---|
| Films (`recordsVideo`) | Yes | Stills | No | Yes | Yes | No |
| Opens the editor | Yes | Yes | No | Yes | No | No |
| Recording limit | No | No | No | 60 s | 6.3 s | No |
| Timer | 3, 10 s | 3, 5, 10 s | No | 3, 10 s | No | No |
| Grid, ghost frame | Yes | Yes | No | Yes | Yes | No |
| Sound, color mask | Yes | No | No | Yes | No | No |
| Stabilization, second camera | Yes | No | No | Yes | No | No |
| Slow motion | Yes | No | No | No | No | No |
| Look and filters | Yes | Yes | No | Yes | No | No |

The wheel (`VideoRecorderBottomBar`) leaves out Together for accounts whose direct messages are restricted, since its rooms run on them. It shows 60s only while `FF_SIXTY_SECOND_SERIES` (off by default) and posting into series (`canPostIntoSeriesProvider`) are both on, and never for a challenge or a video reply. A 60s recording begun before either was turned off keeps its mode until it is posted or discarded.

- **Capture** offers a sound and a color mask, which were the Lip Sync and Chroma Key modes until they moved in. The sound chip in the top bar picks a sound that plays during every take; it can only be picked or changed while the session has no clips, because the takes are synced to it, and the clips are muted before the editor opens, with the sound seeded as its own track. Remote record control is paused while the picker is open. The color mask button on the control rail is offered only where `ChromaKeyShader.isBackendSupported`, because at capture there is no unkeyed preview to fall back to. Turning it on opens its settings; while it is on the viewfinder is keyed live, every take carries the key as `captureChromaKey`, and stabilization, the ghost frame and the second camera are off. The mask is per take, so one session can mix masked and plain clips.
- **Stop Motion** captures stills with `CameraService.capturePhoto`. [`StopMotionSessionStore`](../lib/services/video_recorder/stop_motion_session_store.dart) mirrors each still into the clip library as it is shot and hands the session to the clip manager on assemble. Its timer (off, 3 s, 5 s, 10 s) repeats instead of delaying a start (#6626): a shutter tap starts a loop that counts down, takes a still, beeps once it has landed and counts down again, with the screen kept awake. The next countdown starts only after the still lands, so a hand back in the scene is not in the frame. The loop ends on the next shutter tap, when the shot budget is full, when the app leaves the foreground, and on a mode switch, an assemble or navigation away. Every still taken stays in the session.
- **Together** records nothing itself: like Upload it pauses the camera and shows its own screen, `VideoRecorderTogetherStack`. Three sample videos show what the mode makes, a button invites up to three friends into a new collaborative room, and `CollabRoomsCubit` lists the open rooms you are in, invites first. A tap on a room opens it; Join on an invite accepts it and then opens the room. Each person's part is filmed in a recorder opened by the room (`VideoRecorderInitializeRequested.collabPart`): capture mode without the mode wheel, capped at the post length, with the person's layout cell as crop guide. When the host picked parts in series, every part fills the frame and the recorder stops at the part length the host set: `ClipManagerState.durationLimit` follows the part's `CollabRoomPartContext.partLength` while the part is filmed. The editor shows the same guide, keeps the room's call (`collabRoomCallProvider`, which the room screen and the editor share) with a mute button, and hands the finished part back to the room instead of opening the post screen. The call steps aside while the recorder or the voice-over recorder holds the microphone and joins again on its own in the editor and the room; while it runs it holds the audio session (`AudioSessionService.isHeldByCall`), so the playback setups made around it leave the session alone. A part's and a post's flow end when their routes are gone (`CollabRoomPartFlowScope`, `CollabRoomPostFlowScope`), also after a `go()` that never pops back to the room. A part session never autosaves and never deletes the autosave when its recorder closes, so the one autosave slot keeps the user's own work, and when the part is sent its context is marked finished rather than cleared, so the recorder animating out keeps its cell instead of rebuilding as a plain camera. A part starts from an empty camera: a session the recorder below held is saved as a draft first (`keepUnfinishedCameraSession`), and a save that fails stops the part rather than lose it. The host's post works the same way: `collabRoomPostProvider` names the room, which keeps autosave off, rules out scheduling, and after posting keeps the published copy until the room has been told, retrying at startup (`PublishedRoomNotification`). The room itself is described under Collaborative Recording Rooms in [`NOSTR_EVENT_TYPES.md`](../../docs/NOSTR_EVENT_TYPES.md).
- **60s Series** films like Capture against a budget of 60 s across all clips. The video is posted as a series whose episodes are parts of at most 6.3 s, cut every 6 s (`VideoEditorConstants.seriesPartDuration`) unless the creator moves the cuts in the editor. `ClipManagerState.postsAsSeries` marks such a session, and restoring its autosave brings the mode back (`VideoRecorderSessionModeRestored`). The design is in [`2026-08-22-video-series-design.md`](../../docs/superpowers/specs/2026-08-22-video-series-design.md).
- **Classic** has the recording limit and no editor (see [Leaving the recorder](#leaving-the-recorder)).
- **Upload** records nothing: the view pauses the camera while it shows and resumes it on leaving.

Switching between two recording modes discards the session's clips, which stay in the clip library; a visit to Upload or Together and back keeps them, unless a Together part was filmed or posted meanwhile, which saves them as a draft. Leaving Stop Motion ends an unfinished stop-motion session the same way: its stills were saved to the clip library as they were shot, so the session stays there.

## Camera controls

[`VideoRecorderCaptureActions`](../lib/widgets/video_recorder/modes/capture/video_recorder_capture_actions.dart) is the rail on the right of the viewfinder in Capture, Stop Motion and 60s. Folded it shows flash, flip and aspect ratio (on the front camera the flash is the screen: full brightness, with a white area around the viewfinder); unfolded it adds the timer, ghost frame, second camera, stabilization, color mask and camera settings, each only where the mode and the camera offer it. The aspect ratio is locked once the session has clips.

### Second camera

The front and the back camera film at once: with `AVCaptureMultiCamSession` on iPhones that support it, and with CameraX concurrent cameras on Android phones that list a front and back pair. The main camera fills the viewfinder and records the sound. The second one records silently and becomes a picture-in-picture layer in the editor, placed where its window was in the viewfinder; the window can be dragged, resized and turned, and a long press switches it between portrait and square. Flipping the camera swaps the two.

There is no stabilization or low-light boost with two cameras. Slow motion and the second camera exclude each other, and the last choice wins. A newly opened recorder always starts with one camera.

### Slow motion

Takes are recorded at 60, 120 or 240 fps, as far as the lens offers them, and saved slowed down to 30 fps, so the editor gets an ordinary clip that plays at ½, ¼ or ⅛ speed. The recording time counts the slowed length. These takes have no sound, so slow motion is not offered with a sound selected, and it runs without stabilization. Parts in a Together room and reactions do not offer it. The native side is `SlowMotion.kt` with `HighSpeedCamera.kt` on Android and `SlowMotion.swift` on iOS.

### Camera settings

[`VideoRecorderCameraSettingsLayer`](../lib/widgets/video_recorder/video_recorder_camera_settings.dart) lies over the live camera, and while a slider is dragged everything else fades out. Every row depends on what the bound camera reports in `CameraPictureCapabilities`, so the page changes with the lens. In order:

| Section | Offers | Where |
|---|---|---|
| Slow motion | Normal speed and the frame rates above | Capture |
| Viewfinder | Grid; level (iOS, Android) | Modes with an editor |
| Exposure | Brightness (up to ±2 EV), lock, low-light boost, or manual ISO and shutter speed | Per camera |
| Focus | Lock, or manual focus with the sharp edges highlighted in the viewfinder | Per camera |
| White balance | Presets and lock; manual temperature and tint on iOS only | Per camera |
| Filter | Filters on or off | Modes with an editor |
| Look | Contrast, saturation, sharpness | Modes with an editor |
| Microphone | Automatic, or one of the connected microphones; music mode (iOS, Android, not in Stop Motion) | iOS, Android |
| Recording | Hold to record (not in Stop Motion); front camera mirroring and the gallery backup (iOS, Android) | All recording modes |

Classic opens the page from the row under its viewfinder. Reset puts everything back to its default except the gallery backup, whose loss would only show once a recording is missing.

Exposure, focus and white balance go back to automatic when the camera flips between front and back and when the recorder closes. A tap to focus also releases held or manual focus and exposure. Starting a take closes the page.

### Look and filters

A [`CaptureLook`](../lib/models/video_recorder/capture_look.dart) is one of the editor's filters plus contrast, saturation and sharpness. The recording stays the raw camera picture: the viewfinder only previews the look, and each take carries it as `captureLook` into the editor, where it becomes a filter and an Adjust set that can still be changed. Sharpness shows only in the editor. While filters are on, a strip behind the shutter and a sideways swipe across the viewfinder switch them.

## Leaving the recorder

`openVideoEditorFromRecorder` in [`video_recorder_navigation.dart`](../lib/widgets/video_recorder/video_recorder_navigation.dart):

1. Ignores a second tap while the first is still on its way (`editorNavigationInProgress`), and finishes a clip deletion that could still be undone. Without a signed-in account it saves a draft and opens the welcome screen instead.
2. Mutes the clips when they were recorded against a sound picked in the recorder.
3. Locks recording (`VideoRecorderRecordingLockedForNavigation`) so a volume or Bluetooth trigger racing the transition cannot leave a recording nobody can stop.
4. Pushes the video editor, or in Classic the metadata screen while the video renders in the background. The editor opens out of the clip button at the bottom left: the first frame of the video, extracted as soon as there is a clip, grows from it to where the editor shows the video ([`recorder_editor_flight`](../lib/widgets/recorder_editor_flight/)). With reduced motion it only fades in.
5. Disposes the camera once the push transition has covered the preview (`VideoRecorderCameraPausedForNavigation`).
6. Re-initializes the camera when the pushed route pops. Meanwhile the editor's video, as it shows now, shrinks back to the clip button. A discarded video flies too. With reduced motion, or when the recorder is not the page that comes back, the editor only fades out.

`openRecorderLibrary` follows the same pattern. It shows only clips the current mode can use (stop motion or video), and offers the autosaved session back on return if a draft opened there replaced it. Closing the recorder (`closeVideoRecorder`, or a pop) calls `discardRecorderSession`: the clips stay in the clip library, and only the session and its autosave draft go. A recorder opened with `fromEditor` leaves the session to its caller.

## App lifecycle

`VideoRecorderView` forwards `didChangeAppLifecycleState` to the bloc, which passes it to `DivineCamera.handleAppLifecycleState`:

| State | Camera |
|---|---|
| `inactive` (Control Center, notification shade, app switcher) | Preview paused, microphone kept |
| `paused`, `hidden`, `detached` | Preview paused, microphone released (on iOS, so a locked phone shows no recording indicator) |
| `resumed` | Preview resumed |

Upload, Together and the "6-second tips" sheet pause the camera through the same event, `VideoRecorderAppLifecycleChanged`, with `paused`. A resume while Upload or Together is showing, or while the tips sheet is open, is ignored. A camera that fails to resume shows the initialization error instead of a black preview. Remote triggers count again only once the preview is ready. When the camera is lost during a take, the native side ends the take and hands over what it has through `onAutoStopped`.

## Testing

- Unit and widget tests: `test/blocs/video_recorder/`, `test/services/video_recorder/camera/`, `test/blocs/camera_permission/`, `test/widgets/camera_permission_gate_test.dart`, `test/widgets/video_recorder/`, `test/collab_room/`, and `mobile/packages/divine_camera/test/`.
- End to end: the Maestro recorder flows in [`e2e/maestro/README.md`](../e2e/maestro/README.md). They need a real camera: the iOS Simulator has none, an Android emulator's virtual camera is enough.
- Permissions by hand: install fresh, grant both permissions, relaunch (no second prompt), revoke in system settings (the gate's settings prompt appears), grant again.
- macOS debug builds sign ad hoc so the permission prompts appear; see [`MACOS_DEBUG_SIGNING.md`](MACOS_DEBUG_SIGNING.md). To ask again from scratch: `tccutil reset Camera co.openvine.app`.
