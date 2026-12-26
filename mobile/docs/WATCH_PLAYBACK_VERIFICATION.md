# Watch playback verification

The Watch feed accepts square videos. A square `dim` in the API describes the
original upload; legacy 480p and 720p renditions can instead contain stretched
854×480 or 1280×720 frames. `LoopingPlayer` checks each candidate's decoded
presentation dimensions, including pixel aspect ratio, before starting playback.
A wide rendition falls back to the checked original. An exhausted candidate list
uses the existing failure path. No feed or moderation contract changes.

## Automated native coverage

`RunnerTests/DivineWatchPlayerTests.swift` plays black H.264 clips that are
committed as base64 in the same file (see [Committed test clips](#committed-test-clips)).
Each test writes its clips to the simulator's temporary directory, deletes them
afterwards, and uses synthetic identifiers. No network, accounts, or app bundle
resources are required. The tests cover both legacy sizes, a non-square raster
whose pixel aspect ratio restores square presentation, missing files, exhaustion,
looping, pause/resume, pause while loading, stop, and replacing an in-flight load.

Run the normal `RunnerTests` suite with the repository's supported Xcode version.
For isolated verification when unrelated Flutter package resolution prevents
building Runner, XcodeGen can create an application-free iOS unit test target
containing these unchanged files:

```yaml
name: WatchPlaybackValidation
settings:
  base:
    CODE_SIGNING_ALLOWED: NO
    SWIFT_VERSION: 5.0
targets:
  WatchTests:
    type: bundle.unit-test
    platform: iOS
    deploymentTarget: "15.0"
    sources:
      - path: /absolute/repo/mobile/ios/DivineWatch/Feed
        excludes: [WatchFeedView.swift]
      - path: /absolute/repo/mobile/ios/RunnerTests/DivineWatchFeedTests.swift
      - path: /absolute/repo/mobile/ios/RunnerTests/DivineWatchPlayerTests.swift
    settings:
      base:
        GENERATE_INFOPLIST_FILE: YES
```

Save that spec outside the checkout, replace `/absolute/repo`, and run:

```sh
xcodegen generate --spec /path/to/project.yml
xcodebuild -project /path/to/WatchPlaybackValidation.xcodeproj \
  -scheme WatchTests -destination 'platform=iOS Simulator,id=<device-uuid>' test
```

On 8 December 2026, Xcode 26.2 / iOS 26.2 ran all 65 tests successfully, including
58 existing feed/policy tests. The legacy-size test was also run against the
original player with only the candidate-injection constructor added: it failed
four assertions because it chose the wide file instead of the square original.
The fixed player passes the same test.

## Watch simulator reproduction

A watchOS 26.2 Series 11 (46 mm) simulator ran a temporary SwiftUI fixture host
using the actual `WatchFeedView`, `WatchFeedModel`, and `LoopingPlayer` sources.
The fixture feed supplies only local files; it does not relax the production
feed's safety checks. Generate a two-second square clip and a legacy-shaped
rendition with FFmpeg:

```sh
ffmpeg -f lavfi -i 'color=green:s=480x480:d=2:r=30' \
  -f lavfi -i 'sine=frequency=440:duration=2' \
  -vf 'drawbox=x=0:y=0:w=120:h=480:color=red:t=fill,drawbox=x=360:y=0:w=120:h=480:color=blue:t=fill' \
  -c:v libx264 -pix_fmt yuv420p -c:a aac -movflags +faststart square.mp4
ffmpeg -i square.mp4 -vf 'scale=854:480,setsar=1' \
  -c:v libx264 -pix_fmt yuv420p -c:a copy stretched.mp4
```

`setsar=1` is essential: FFmpeg otherwise preserves the square display geometry
through a compensating pixel aspect ratio, which does not reproduce the bug.
Bundle both files in the fixture app. Inject `[stretchedURL, squareURL]` through
`LoopingPlayer(playbackCandidates:)` for one video, and supply additional square
videos to exercise navigation. Display `WatchFeedView` and connect scene phase
to `model.setActive(phase == .active)` as the production app does. The fixture
host must exclude `DivineWatchApp.swift` to avoid two entry points.

Observed on the simulator:

- Before the fix, the stretched clip plays and repeatedly loops with an
  854×480 presentation size and visible black bars in the square surface.
- After the fix, the same candidate list plays the square original at 480×480.
  A wide-only video goes through the model's existing failure handling.
- Tapping pauses (player rate zero); tapping again resumes. Swipes navigate
  between the synthetic videos.
- Pressing Home releases the player item and stops playback. Returning to the
  fixture resumes the selected video.
- The synthesized audio reaches the simulator's Core Audio playback queue.

## Validation limits

The complete production Watch source set also builds and installs as a temporary
native watchOS app. This verifies watchOS API availability, beyond the isolated
iOS tests. The repository's actual `DivineWatch` scheme could not resolve its
unrelated Flutter dependency graph under local Xcode 26.2: `c2pa-swift` 0.1.0
requires Swift tools 6.3. The existing CI run at the PR's original head used a
newer Xcode; it does not validate subsequent changes. Package constraints and
project build settings were left intact.

Digital Crown rotation has not been exercised: `simctl io` exposes no Crown
operation, the installed idb interface exposes no Crown rotation, and macOS
Simulator UI automation was denied assistive access. The production
WatchConnectivity camera-to-feed transition has not been verified end to end
with the actual iPhone app. Physical Watch speaker/headphone routing, Silent
Mode, mixing with other audio, and wrist-down behavior still require an iPhone
and Watch with a build from the supported Xcode toolchain. A maintainer with that
pair should verify these before treating hardware behavior as validated.

## Committed test clips

The tests used to encode their clips with `AVAssetWriter` while they ran. In the
simulator that encoder runs inside the test process. On the freshly booted CI
simulator, the first clip of a run took from about a second to over two minutes,
and twice the writer stopped making progress until its 120-second watchdog
failed the test: once after nine of 15 frames, and once while finishing the
file. On a local simulator that xcodebuild had just booted, the first test took
19 seconds; once the simulator had settled, 1.5 seconds.

The clips are now committed. There are five black H.264 clips in MP4, each 15
frames at 30 fps and under 2 KB: 128×128, 160×160, 854×480, 1280×720, and an
854×480 clip whose 480:854 pixel aspect ratio presents it square. They are what
the old writer produced, so the playback assertions and their eight-second
deadline are unchanged.

To regenerate a clip, encode it on macOS with the removed `WatchPlayerClipWriter`
settings, which are in
`git show b289e4b759:mobile/ios/RunnerTests/DivineWatchPlayerTests.swift`: an
MP4 `AVAssetWriter` with `AVVideoCodecType.h264`, the clip's width and height,
and for the anamorphic clip an `AVVideoPixelAspectRatioKey` whose horizontal
spacing is the height and vertical spacing the width. Append 15 zero-filled
32BGRA pixel buffers at `CMTime(value: frame, timescale: 30)`. Then replace the
matching constant in `WatchPlayerClips` with the output of
`base64 -b 76 clip.mp4`, indented to match.
