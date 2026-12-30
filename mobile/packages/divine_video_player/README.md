# divine_video_player

Seamless multi-clip video player using native platform APIs.

## Features

- Seamless playback across multiple video clips with no delay
- Continuous timeline with global position tracking
- Native implementations: Media3/ExoPlayer (Android), AVFoundation (iOS/macOS) and Media Foundation (Windows); Dart backends on media_kit/mpv (Linux) and an `HTMLVideoElement` (web). Windows, Linux and web have fewer features (see the backend notes below)
- Buffering handled natively, plus a best-effort `preload` of upcoming clips (see below)
- Looping, clip jumping, and playback speed control
- Multi-track audio overlays synced to the video timeline, each with fades, a volume curve and its own playback speed at unchanged pitch (Android, iOS, macOS and Windows)
- An equalizer per clip and per overlay track (`AudioEqualizer`): shelf and peak bands, the same filters `pro_video_editor` exports with
- Optional texture rendering for Flutter widget compositing (e.g. `ColorFiltered`)
- Placeholder widget support to hide black frames before first frame renders
- Reuse of an initialized player for the next video (see [Reusing a player](#reusing-a-player))
- Native video caching (Android)
- App lifecycle handling: pauses in the background and resumes in the foreground (Android, iOS and Windows); on a Mac, paused videos wait for an explicit Play (see [App lifecycle](#app-lifecycle))

## Usage

```dart
import 'package:divine_video_player/divine_video_player.dart';

// Create controller
final controller = DivineVideoPlayerController();
await controller.initialize();

// Single video
await controller.setSource(
  VideoClip(uri: '/path/to/video.mp4'),
);

// Network URL
await controller.setSource(
  VideoClip(uri: 'https://example.com/video.mp4'),
);

// Flutter asset (copies to temp file)
await controller.setSource(
  await VideoClip.asset('assets/intro.mp4'),
);

// In-memory bytes (writes to temp file)
await controller.setSource(
  await VideoClip.memory(bytes, fileName: 'clip.mp4'),
);

// Or multiple clips as a continuous timeline
await controller.setClips([
  VideoClip(
    uri: '/path/to/video1.mp4',
    start: Duration.zero,
    end: const Duration(seconds: 5),
  ),
  VideoClip(
    uri: '/path/to/video2.mp4',
    start: const Duration(seconds: 2),
    end: const Duration(seconds: 8),
  ),
]);

// Playback
await controller.play();
await controller.pause();
await controller.stop();         // clears surface, resets position
await controller.seekTo(const Duration(seconds: 10));
await controller.jumpToClip(1);  // jump to clip at index
await controller.setPlaybackSpeed(1.5);
await controller.setLooping(looping: true);

// Audio overlays (e.g. background music, synced to video timeline)
await controller.setAudioTracks([
  AudioTrack(
    uri: 'https://cdn.com/music.mp3',
    videoStartTime: const Duration(seconds: 5),
    videoEndTime: const Duration(seconds: 35),
    trackStart: const Duration(seconds: 10),
    trackEnd: const Duration(seconds: 40),
    volume: 0.8,
  ),
]);

// Independent volume control
await controller.setVolume(0.5);              // video audio
await controller.setAudioTrackVolume(0, 0.8); // overlay track at index

// Equalizer bands, applied in order and changeable while playing (Android,
// iOS, macOS and Windows; on Windows a clip's equalizer needs a player
// created with VideoBufferProfile.full and the manifest entry in the Windows
// backend notes). On Android a clip's equalizer needs a player created with
// VideoBufferProfile.full, except for a single looping clip whose audio plays
// from a decoded loop, which applies it on any profile; an overlay track's
// needs no particular profile. On iOS and macOS an
// overlay track plays an equalized copy of the stretch of its file it plays
// (at most 300 s when neither its video end nor its track end bounds it),
// rendered once a change has rested for 500 ms; a remote track is downloaded
// for it first. responseDb gives what the bands add up to.
const warmer = AudioEqualizer(
  bands: [
    AudioEqualizerBand(
      type: AudioEqualizerBandType.lowShelf,
      frequency: 200,
      gain: 4,
    ),
    AudioEqualizerBand(
      type: AudioEqualizerBandType.peak,
      frequency: 2500,
      gain: -3,
      q: 1.4,
    ),
    AudioEqualizerBand(
      type: AudioEqualizerBandType.highShelf,
      frequency: 8000,
      gain: -2,
    ),
  ],
);
await controller.setClipEqualizers([
  warmer, // first clip
  null, // second clip unchanged
]);
await controller.setAudioTrackEqualizer(0, warmer);

// Remove all overlay audio
await controller.removeAllAudioTracks();

// Render with a placeholder while the first frame loads
DivineVideoPlayer(
  controller: controller,
  placeholder: const Center(child: CircularProgressIndicator()),
);

// Listen to state changes
controller.stateStream.listen((state) {
  print('Position: ${state.position}');
  print('Status: ${state.status}');
  print('Clip: ${state.currentClipIndex}/${state.clipCount}');
});

// Wait for first frame
await controller.firstFrameRendered;

// Dispose when done
await controller.dispose();
```

For a clip that should loop from the start, call `setLooping` before
`setSource` or `setClips`. On iOS and macOS, turning looping on after the load
rebuilds the player's queue and seeks a second time.

### Reusing a player

`prepareForReuse()` empties an initialized controller so that it can play
another video without creating a new native player and texture:

```dart
await controller.prepareForReuse();
await controller.setSource(VideoClip(uri: nextUrl));
```

- State updates that still arrive from the old video are dropped, on Linux only
  once the reset has finished, and a pending `firstFrameRendered` completes with
  `false`. A `setSource` made before the reset has finished waits for it.
- On Android, iOS and macOS volume, playback speed and looping stay as they
  were. Overlay tracks and frame effects are not removed, so remove them
  first.
- Until `state.isFirstFrameRendered` is true again, cover the texture or leave
  it out: Flutter can keep drawing the old video's last picture. Do not rely
  on the `placeholder` of a `DivineVideoPlayer` that stays mounted: it does not
  always come back for the next video.
- If the reset fails, dispose the controller and create a new one.
- On Windows, Linux and web the player itself is only stopped, as by `stop()`.
  On Windows that also removes the overlay tracks, and on Linux the next load
  still creates a new player.

On Android, iOS and macOS the feed uses this while the viewer swipes. It keeps
at most one emptied player for the next video.

### Preloading & caching

Configure the Android disk cache and warm upcoming videos before they play:

```dart
// Configure the Android player's disk cache (call once at app startup)
await DivineVideoPlayerController.configureCache(
  maxSizeBytes: 500 * 1024 * 1024, // 500 MB
);

// Preload without a controller (Android, iOS, macOS and Windows)
await DivineVideoPlayerController.preload([
  VideoClip(uri: 'https://example.com/next-video.mp4'),
]);
```

`preload` needs a native backend: on Android it prepares the clips in a
temporary ExoPlayer and releases it once that player is ready, ends or fails,
or after 10 seconds, and on iOS and macOS it only makes a best-effort metadata
request. It does not send a clip's `httpHeaders`, so it cannot warm an
authenticated source. On Windows it fetches the first MiB of each HTTP(S) MP4
that has no app headers into memory, where a player opening the same URL
starts from it, and answers once those requests end. Linux and web register no
platform channel, and `preload` does not check for them, so a call there throws
a `MissingPluginException`.

The disk cache exists on Android only. ExoPlayer streams HTTP(S) sources
through a write-through `SimpleCache` at `<cacheDir>/divine_video_cache`
(`kNativeVideoCacheDirectoryName`), so a URL it has already streamed is
served from disk the next time. Three kinds of source deliberately bypass it:

- Local sources — `VideoClip.file`, or any URI that is not `http`/`https`.
  The bytes are already on the device; caching them would only store a
  second copy. An app that hands the player files from its own download
  cache therefore pays for one copy, not two.
- Any source with `httpHeaders` other than `X-Playback-Load-Id`, which only
  correlates requests (see [Diagnostics](#diagnostics)). Headers are what
  viewer-authenticated sources carry, and their bytes must not be persisted,
  so the player decides this on the client rather than relying on how the
  origin marks the response.
- The B2 and Bunny playback hosts (`media-b2.divine.video`,
  `media-b2-cdn.divine.video` and `media-bunny.divine.video`), so every new
  open checks the endpoint's policy instead of replaying an earlier approved
  copy. Windows keeps these hosts out of its in-memory cache too.

On iOS and macOS there is no disk cache to configure: AVFoundation loads
media through its own stack and does not consult `URLCache`, so
`configureCache` is a no-op there. Two things do keep bytes on disk for a
while. A single remote clip that starts at its beginning, at full volume and
normal speed, with `trimToCommonTrackEnd` set and no `.m3u8` extension, loads
through the plugin's own `CachingAssetLoader`, which sends the clip's
`httpHeaders` itself. When the file is at most 16 MB it downloads it once
into a temporary `divine-loop-*.mp4`, so the looping audio can be decoded
without fetching the clip a second time; a larger file, or one with no
length, is fetched range by range instead, and so is every clip from
`media-bunny.divine.video` or with a `Cache-Control: no-store` header. When
AVFoundation asks for bytes more than 128 KB past what has arrived, such as the
index at the end of an MP4, the loader does not wait for the download to get
there. It fetches them with a separate Range request, at most 32 KB at first
and the rest if AVFoundation still wants it. If the server does not honour the
range, or the request fails with a network or 5xx error, the loader waits for
the download after all. A player with the `feed` profile downloads only what
AVFoundation asks for until it starts to play, then the rest of the file. The
loader sends the headers itself, so a
viewer-authenticated clip is written there too. The file is deleted when the
player moves to other clips, stops or is disposed; one left behind by an app
that was killed is deleted when the plugin registers in the next run. And an
equalized overlay track plays from `divine_eq_*` files in the temporary
directory: a download of a remote track (up to 50 MB) and the rendered copy.
Those left by an earlier run are deleted when the next run creates its first
player.

Divine sizes the Android cache to the free disk space at launch, and the feed
keeps whole files in a second cache of its own. `mobile/docs/VIDEO_CACHE.md`
explains how the two work together.

### Controller options

```dart
DivineVideoPlayerController(
  useTexture: false,        // see Texture rendering below
  useLegacySurface: false,  // Android only; see the dartdoc before opting in
  bufferProfile: VideoBufferProfile.full, // .feed caps the buffer per player
  exclusivePlayback: true,  // only one such video plays at a time
  allowAutomaticPlayback: false, // Mac only; see App lifecycle below
  debugLabel: 'feed',       // names the player in diagnostic logs
);
```

- `bufferProfile`: `VideoBufferProfile.feed` bounds how much each player
  buffers, for surfaces with many players such as the feed; `full` keeps the
  platform defaults. On Android `feed` caps the buffer at 10 seconds and
  8 MiB and starts to play once half a second is buffered, and only `full`
  applies a clip's equalizer (with the exception above) and retries after a
  decoder error. On iOS and macOS `feed` asks AVFoundation to read 2 seconds
  ahead. On Windows the profile only decides whether a clip's equalizer
  applies, which needs `full`. Linux and web ignore it.
- `exclusivePlayback`: starting one exclusive player pauses the others.
  Pass `false` only for a companion player that is part of another
  player's picture, such as a chroma-key backdrop.
- `setClips(clips, startPosition: ...)` starts at a point on the combined
  timeline without a separate seek. `setClipVolumes` changes each clip's
  volume cheaply enough to follow a slider (Android, iOS, macOS and Windows),
  and `setFrameEffects` draws effects the app registered natively over a
  window of the timeline (Android, iOS and macOS). The app registers each
  effect with `VideoFrameEffects.register` in its native code. An effect's
  `shapeMasks` limit it to a shape once the app also registered masks with
  `VideoFrameEffects.registerMasks`; without that a masked effect covers the
  whole frame. On Android the first non-empty list prepares the player again
  once. On iOS and macOS a texture player can draw the final Metal effect at
  the size `DivineVideoPlayer` shows it at, zoom included, when every effect
  supports it and that size is smaller than the video. Intermediate effects
  keep the video's size so later spatial effects can sample their detail; the
  export keeps the video's size throughout.
- On Android, iOS, macOS and Windows, errors arrive in
  `DivineVideoPlayerState.errorCode` as a `NativePlayerErrorCode`, with
  `shouldFailover` and `isTransient` to decide whether to try another
  source or retry. The Linux and web backends leave `errorCode` unset. On iOS
  and macOS a player in the `error` status ignores `play()` until it gets new
  media.

### Reading the state

`controller.state` and `stateStream` report the status, position, duration and
size on every platform. Some fields need the platform's help:

| Field | Reported by | Elsewhere |
|---|---|---|
| `clipPosition`, `clipDuration`: where playback is inside the current clip, known even while earlier clips are still loading | Android, iOS and macOS | The overall position and duration with one clip, `null` with more |
| `shownPosition`: the frame on screen, which can differ from `position` | Android; iOS and macOS for a paused texture player | `position` |
| `shownAt`: when that frame went on screen | Android, while playing | `null` |
| `isPictureAdvancing`: whether frames move, which starts up to ~100 ms after `isPlaying` when a video has sound | Android; iOS and macOS for a texture player | Follows `isPlaying` |
| `didCompleteLoop`: set on the one stream update that ends a lap | Android, and only for a looping HLS source from outside `divine.video`, which it loops by seeking back | `false` |

`status` is `buffering` whenever the platform player reports that it waits for
data. For a streamed clip AVPlayer can miss that: its clock runs on while the
picture holds. A texture player on iOS and macOS then reports `buffering` too,
once the picture has been at least 0.5 s behind for 0.25 s. A player without a
texture keeps reporting `playing`.

`firstFrameRendered` starts over with a `setClips` or `setSource` that follows
a completed wait. A wait that is still pending carries over to the new media
and completes with its first frame, so check that the load you waited for is
still the current one; on Linux it completes with `false` instead. On
Windows and Linux it completes with `false` when the media fails or is stopped
before it shows a frame; on Android, iOS, macOS and web it then stays pending
until the next load. `prepareForReuse` completes a pending wait with `false` on
every platform.

### App lifecycle

- **Android, iPhone and iPad:** players pause when the app leaves the
  foreground, and those that were playing resume when it returns. On iPhone
  and iPad a `play()` made while the app is inactive waits until it is active
  again, unless the clip has ended; `pause()`, `stop()` or new media cancel it.
- **Mac:** a player pauses when the app loses focus and, in the macOS build,
  also when the last visible window is hidden or the Mac sleeps. It stays
  paused until something calls `play()` again. An iOS build running on a Mac
  follows the same rule.
- **Windows:** players pause while the window is minimized and resume when it
  is restored.
- **Linux and web:** the backends do nothing.

`setSurfaceActive(active: false)` marks a player that is off screen, such as a
neighbouring page of a feed. It neither resumes nor repaints when the app
returns (Android, iOS and macOS).

On a Mac, these help a screen follow the rule:

- `playAutomatically(isForeground: ...)` is `play()` for a screen that starts
  its video on its own. On a Mac it does nothing while `isForeground` is
  false; elsewhere it always plays.
- `requiresExplicitPlayback` says whether this player follows the rule, and
  `DivineVideoPlayerController.requiresExplicitPlaybackOnHost()` says it for
  the host before there is a player. In an iOS build running on a Mac the
  former is only known once `initialize` has completed.
- `hostForegroundChanges` emits `false` when the app loses focus, is hidden or
  the Mac sleeps, and `true` once it is active again. `hostPlaybackEpoch`
  changes each time that happens: read it before awaiting a player's setup,
  and drop the pending start when it has changed.
- `allowAutomaticPlayback: true` exempts a player, which then resumes after
  the app regains focus or the Mac wakes. Use it only for an editor preview
  the user is working in, never for a video someone watches. A `play()` made
  while the app is inactive is still dropped.

Call `DivineVideoPlayerController.disposeAll()` at app startup. Native players
survive a hot restart, and this releases the ones the previous run left behind.
It only touches players of the Flutter engine that calls it.

### Diagnostics

- Native log lines worth having in a bug report reach the app's
  `UnifiedLogger` as `DivineVideoPlayer.*`, with the player's id and
  `debugLabel`.
- `NativePlaybackDiagnostics.read()` returns memory and player counts for the
  whole process (iOS and macOS; `null` elsewhere). See
  `mobile/docs/MEMORY_PLAYBACK_DIAGNOSTICS.md`.
- `playbackNetworkEvents` reports the requests of a clip whose `httpHeaders`
  carry an `X-Playback-Load-Id`, on players where `supportsPlaybackTelemetry`
  is true (Android, iOS, macOS and Windows). The id has to be a lowercase UUID
  v4; with any other value nothing is reported. On iOS and macOS only a clip
  that loads through `CachingAssetLoader` reports them.
  `clearPlaybackTelemetryContext()` removes the id from later requests of
  every live player.

### Texture rendering

By default the player renders via a native platform view. When you need
Flutter widgets like `ColorFiltered` to affect the video pixels — for
example in a video editor — enable texture mode:

```dart
final controller = DivineVideoPlayerController(useTexture: true);
await controller.initialize();
```

The widget automatically uses a `Texture` widget when `useTexture` is
enabled and falls back to the platform view otherwise. Windows has no
platform views, so its players always render into a texture.

On Android 11 and later, while a texture player plays and nobody touches the
screen, the plugin asks for a 60 Hz display so that a 120 Hz panel can save
power. A touch brings the full rate back until a second after the last finger
lifts.

### Widget options

- `placeholder` covers the surface until the first frame has rendered. Set
  `crossFadePlaceholder` when the placeholder was already on screen before the
  widget mounted, so that it fades out even if the first frame is already
  there.
- `stretchToBox` scales the picture to the exact size of the widget's box. A
  texture always fills its box, so only web, which otherwise crops the picture
  to cover the box, and Linux, which otherwise letterboxes it, read this.

## Platform Requirements

- Android: API 28+
- iOS: 16.0+
- macOS: 13.0+
- Windows: 10 version 1903 or later. Plays through Windows' own Media
  Foundation, so nothing is bundled.
- Linux: plays through `media_kit` against the system `libmpv`;
  `media_kit_libs_linux` enables that backend but does not bundle `libmpv`.
  Install `libmpv-dev` and `libepoxy-dev` before building (see
  `mobile/docs/LINUX_SUPPORT.md`).
- Web: an `HTMLVideoElement` shown through `HtmlElementView`; see the web
  notes below.

## Windows Backend Notes

Windows plays through the plugin's native code in `windows/`, which speaks the
same platform channels as Android and Apple platforms. It drives Windows'
`MediaPlayer` (Media Foundation) in frame-server mode and copies each frame
into shared D3D11 textures that Flutter samples directly, so decoding and
rendering stay on the GPU.

The Windows backend supports:

- HLS and MP4, from local files and http(s) URLs. A video whose header asks
  for a rotation plays upright: Media Foundation rotates the frames it hands
  over, so `rotationDegrees` stays 0 and the reported size is the upright one
- A clip's `httpHeaders` on every request, HLS playlists and segments
  included: HLS goes through `AdaptiveMediaSource`, and an MP4 through Range
  requests of 1 MiB, each chunk fetched once and the next one ahead of the
  decoder. Chunks of files without app headers are shared by every player in
  a 64 MiB in-memory cache, which `preload` fills with a file's first MiB. The
  B2 and Bunny playback hosts are left out of it
- Multi-clip timelines using a `MediaPlaybackList` with per-clip `start` and
  `end`, each clip at its own speed times the player's speed, and
  `trimToCommonTrackEnd` read from the file's `moov` before the first frame
- Play, pause, stop, seek, jump to clip, loop, volume, speed, per-clip volume,
  and disposal; playing players pause while the window is minimized and resume
  when it is restored, as Android does in the background
- Equalizers and volumes above 1.0, for clips and overlay tracks, through the
  plugin's own audio effect with the same filters and -1 dBFS limiter as
  Android (see below)
- Overlay audio tracks with their timeline window, fades, volume curve and
  speed, kept in step with the video as on Android (moved back when they drift
  more than 250 ms)
- Playback telemetry: a clip's `X-Playback-Load-Id` correlates its requests,
  each reported as `playback_network` events like Android's, until
  `clearPlaybackTelemetryContext` revokes it
- `errorCode` mapped from the HTTP status or Windows error as on Android, and
  native diagnostics forwarded to the app's logger

It does not support frame effects (`setFrameEffects` does nothing), and
`bufferedPositionMs` of an MP4 read through Range requests reports the whole
clip as buffered. There is no disk cache; `configureCache` is Android's.

### The audio effect needs a manifest entry

Windows creates the equalizer and volume-boost effect by name inside each
player's audio pipeline, which an unpackaged app allows only for classes its
manifest registers. Add this to the app's `windows/runner/runner.exe.manifest`,
inside `<assembly>`:

```xml
<file name="divine_video_player_plugin.dll">
  <activatableClass
      name="DivineVideoPlayer.AudioShapingEffect"
      threadingModel="both"
      xmlns="urn:schemas-microsoft-com:winrt.v1"/>
</file>
```

Without it, playback is unchanged except that equalizers are not applied and
volumes above 1.0 play at 1.0; the plugin logs this once.

## Linux Backend Notes

Linux uses a Dart backend built on `media_kit` rather than the package's
platform-channel plugin path, against the system or application package's
libmpv.

Linux uses mpv's `auto-safe` decoder selection with software texture output.
This retains allowlisted hardware decoding while avoiding unrestricted codec
probing, which can report a failed decoder attempt after a successful software
fallback and leave paused preview readiness in error.

The Linux backend supports:

- HLS and MP4 playback
- Multi-clip timelines using `media_kit` playlists with per-clip `start` and `end`
- Play, pause, seek, loop, buffer, volume, speed, and disposal

The Linux backend does not yet support overlay audio tracks via
`setAudioTracks`. Callers that need mixed timeline audio should continue to
use the native backends.

It also ignores a clip's `httpHeaders`, `volume`, `equalizer` and
`trimToCommonTrackEnd`: the playlist carries only each clip's URI, `start`
and `end`, so a source that needs request headers cannot play on this backend.
`setClipVolumes`, `setClipEqualizers`, `setAudioTrackEqualizer` and
`setFrameEffects` do nothing there, and the backend does not pause when the
app goes to the background.

### Native desktop playback verification

With Flutter 3.50.3 and the platform's native build dependencies installed,
run on Linux:

```sh
python3 tool/native_playback_harness_test.py
python3 tool/native_playback_harness.py --platform linux
```

and on Windows:

```sh
python tool/native_playback_harness.py --platform windows
```

The harness builds a separate Release consumer with the application's locked
dependencies and launches it (under Xvfb on Linux). It checks actual Flutter
pixels for a
green local clip, a paused red HTTP replacement at position zero, and blue after
explicit playback advances. A 1280×720 clip in a square box with
`stretchToBox` must reach all four corners of the box: it is green with a red
band on its left edge and a blue band on its right, so a letterboxed picture
fails on the black bars above and below it, and a covering one on the cropped
bands. A synthetic invalid source must still report an
error and must never report a rendered frame. The HTTP server is loopback-only;
the probe uses no account or remote media. Desktop CI runs the Linux checks; for
Windows it only compiles the native player.

The four-second changing fixture is synthetic H.264, generated with:

```sh
ffmpeg -f lavfi -i color=c=red:s=128x240:r=12:d=2 \
  -f lavfi -i color=c=blue:s=128x240:r=12:d=2 \
  -filter_complex '[0:v][1:v]concat=n=2:v=1:a=0[v]' -map '[v]' \
  -c:v libx264 -pix_fmt yuv420p -movflags +faststart -map_metadata -1 \
  test/fixtures/desktop_changing_portrait.mp4
```

The landscape fixture for the `stretchToBox` check, with the frame size of a
legacy classic rendition, is generated with:

```sh
ffmpeg -f lavfi -i 'color=c=green:s=1280x720:r=12:d=1' \
  -vf 'drawbox=x=0:y=0:w=192:h=720:color=red:t=fill,drawbox=x=1088:y=0:w=192:h=720:color=blue:t=fill' \
  -an -c:v libx264 -threads 1 -preset veryslow -crf 30 -pix_fmt yuv420p \
  -map_metadata -1 -movflags +faststart \
  test/fixtures/desktop_legacy_landscape.mp4
```

## Web Backend Notes

Web uses a Dart backend on an `HTMLVideoElement`. It plays one clip: when
the controller passes more than one, only the first is played, and overlay
audio calls do nothing. Like Linux, it ignores a clip's `httpHeaders`,
`equalizer` and `trimToCommonTrackEnd`, so a source that needs request
headers cannot play on web. It also skips `setClipVolumes`,
`setClipEqualizers`, `setAudioTrackEqualizer` and `setFrameEffects`, and has
no disk cache, no `preload` and no lifecycle pause.

## Related Docs

- `mobile/docs/VIDEO_CACHE.md`: which cache serves a feed video, and what
  bypasses it
- `mobile/docs/VIDEO_TRACK_END_MISMATCH.md`: when to set
  `trimToCommonTrackEnd`
- `mobile/docs/MEMORY_PLAYBACK_DIAGNOSTICS.md`: investigating memory and native
  players
- `docs/GATED_HLS_QA.md`: manual device checks for age-restricted video
