# Watch playback verification

The Watch feed accepts square videos. A square `dim` in the API describes the
original upload; legacy 480p and 720p renditions can instead contain stretched
854×480 or 1280×720 frames. `LoopingPlayer` checks each candidate's decoded
presentation dimensions, including pixel aspect ratio, before starting playback.
A wide rendition falls back to the checked original. An exhausted candidate list
uses the existing failure path. No feed or moderation contract changes.

## Automated native coverage

`RunnerTests/DivineWatchPlayerTests.swift` copies pre-encoded anonymous black
H.264 clips from its test bundle to fresh temporary files and deletes those
copies after each test. The fixtures retain the original writer's dimensions,
pixel aspect ratio, 15 frames at 30 fps and half-second duration, without
requiring an encoder to finish before a player assertion can run. No network or
account is used. [Fixture properties and offline regeneration](../ios/RunnerTests/Fixtures/WatchPlayer/README.md)
are documented beside the files.

The seven player cases and their eight-second playback wait are unchanged:
both legacy sizes, a non-square raster whose pixel aspect ratio restores square
presentation, missing files, exhaustion, looping, pause/resume, pause while
loading, stop, and replacing an in-flight load. An additional native guard checks
all five fixtures' raster/presentation dimensions, frame count and timestamps.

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
      - path: /absolute/repo/mobile/ios/RunnerTests/Fixtures/WatchPlayer
        excludes: [README.md, generate.swift]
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

On 10 December 2026, Xcode 26.2 / iOS 26.2 ran the isolated target with all
68 tests passing: the seven unchanged player cases, the new fixture-property
guard and 60 feed/policy tests. The same local baseline passed before replacing
the runtime encoder, so the exact hosted encoder stall was not reproduced.
This isolated target does not validate the full Runner integration, which still
needs the supported hosted toolchain. No physical-device behavior is claimed.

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

## Generated-asset readiness

The native CI run at `e99a5fde01a0a8733ee9392130d146e19bb4e213` failed while
creating a fixture at the per-frame `isReadyForMoreMediaData` wait rather than
at a playback assertion. The log reported an eight-second poll timeout without
the writer's state, frame, or underlying error; it cannot establish why the
writer was not ready. Twenty local diagnostic iterations did not reproduce the timeout, but did
observe valid backpressure with writer status `writing` and no error.

The fixture now follows AVFoundation's pull-source contract:
`requestMediaDataWhenReady(on:using:)` drains frames on a dedicated serial queue,
yields when the input is not ready, and finishes after all 15 frames. Encoder
speed is no longer graded by a per-frame wall-clock deadline on the main actor.
Startup, allocation, append, terminal writer status, and completion failures
throw diagnostics containing the stage, frame, and writer status, plus the
underlying AVFoundation error when the writer reports one. The two setup
checks before writing name the fixture dimensions; an error from creating the
writer is passed through as AVFoundation reports it. A write still unfinished
120 seconds after it started fails with the same diagnostic, rather than
holding the run until the CI job limit, as long as the writer queue is free to
run that check. Existing fallback and playback assertions remain intact;
there is no timeout increase, skipped test, or retry.

With that producer, the isolated native suite passes all 67 tests. A separate
20-iteration diagnostic run of all seven player cases passes 140 executions
without changing the test or timeout configuration used by CI. Both runs use
local Xcode 26.2; a fresh hosted RunnerTests run on the CI toolchain remains
required. The complete Watch source build also passes.

This producer supersedes the global 60-second deadline introduced in
`702f345de6a783bf7f0dc33e5051d132447b9bb6`. The playback assertion helper keeps
its prior eight-second deadline. Fixture backpressure is coordinated by the
writer's readiness callbacks rather than by relaxing playback assertions.
