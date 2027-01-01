import XCTest
import AVFoundation
import WebKit
import background_uploader
import class C2PA.Reader
import class C2PA.Stream
import divine_camera
import divine_camera_objc
@testable import divine_device_attestation
@testable import divine_video_player
import CryptoKit
import DeviceCheck
import Flutter
@testable import LibProofMode
import ImageIO
import Metal
import Network
import ObjectivePGP
import UIKit
@testable import pro_video_editor
@testable import Runner

/// Native coverage for the Nostr bridge frame-attestation plugin. The plugin's
/// security guarantees rest on two pieces of native logic that the Dart-side
/// mocks cannot cover:
///
///   1. The single-instance attach/detach state machine that decides whether
///      a second sandbox WebView is allowed to overwrite an existing
///      attestation handler. If this lets a second attach silently win, the
///      previous sandbox stops receiving attested events and degrades to
///      nonce-only enforcement without any signal — exactly the failure mode
///      the structural fix in this PR is meant to prevent.
///
///   2. The WKScriptMessage → Dart event translation that determines what
///      isMainFrame value reaches Dart. If the dictionary shape regresses or
///      starts including unintended fields, downstream callers may grow
///      reliance on data the contract no longer guarantees.
///
/// Both are pure logic, extracted so they can be exercised here without a
/// real WKWebView, FlutterEngine, or Dart channel. The
/// WKUserContentController integration test below additionally proves the
/// WebKit APIs the plugin depends on (script handler add/remove + document-
/// start user script with main-frame-only) actually behave as expected on
/// the iOS version this app targets.

final class NostrBridgeAttestationPolicyTests: XCTestCase {
  func testInitialStateNoAttachment() {
    let policy = NostrBridgeAttestationPolicy()
    XCTAssertNil(policy.attachedWebViewId)
  }

  func testAttachReturnsOkWhenNothingAttached() {
    let policy = NostrBridgeAttestationPolicy()
    XCTAssertEqual(policy.attach(webViewId: 1), .ok)
    XCTAssertEqual(policy.attachedWebViewId, 1)
  }

  func testAttachIsIdempotentForSameWebViewId() {
    let policy = NostrBridgeAttestationPolicy()
    _ = policy.attach(webViewId: 7)
    XCTAssertEqual(policy.attach(webViewId: 7), .noOp)
    XCTAssertEqual(policy.attachedWebViewId, 7)
  }

  func testAttachRefusesDifferentWebViewIdWhileOneIsAttached() {
    let policy = NostrBridgeAttestationPolicy()
    _ = policy.attach(webViewId: 1)
    XCTAssertEqual(policy.attach(webViewId: 2), .alreadyAttached(existing: 1))
    XCTAssertEqual(
      policy.attachedWebViewId, 1,
      "second attach must not overwrite the existing attachment"
    )
  }

  func testDetachClearsMatchingAttachment() {
    let policy = NostrBridgeAttestationPolicy()
    _ = policy.attach(webViewId: 9)
    XCTAssertTrue(policy.detach(webViewId: 9))
    XCTAssertNil(policy.attachedWebViewId)
  }

  func testDetachIsNoOpForUnattachedWebViewId() {
    let policy = NostrBridgeAttestationPolicy()
    _ = policy.attach(webViewId: 1)
    XCTAssertFalse(policy.detach(webViewId: 2))
    XCTAssertEqual(
      policy.attachedWebViewId, 1,
      "stale detach call must not clear the live attachment"
    )
  }

  func testDetachIsNoOpWhenNothingAttached() {
    let policy = NostrBridgeAttestationPolicy()
    XCTAssertFalse(policy.detach(webViewId: 1))
    XCTAssertNil(policy.attachedWebViewId)
  }

  func testReAttachAfterDetachSucceeds() {
    let policy = NostrBridgeAttestationPolicy()
    _ = policy.attach(webViewId: 1)
    _ = policy.detach(webViewId: 1)
    XCTAssertEqual(policy.attach(webViewId: 2), .ok)
    XCTAssertEqual(policy.attachedWebViewId, 2)
  }
}

final class FrameAttestingScriptMessageHandlerTests: XCTestCase {
  func testEventPayloadIncludesMessageBody() {
    let payload = FrameAttestingScriptMessageHandler.eventPayload(
      messageBody: "hello",
      isMainFrame: true
    )
    XCTAssertEqual(payload["message"] as? String, "hello")
  }

  func testEventPayloadIncludesIsMainFrameTrue() {
    let payload = FrameAttestingScriptMessageHandler.eventPayload(
      messageBody: "x",
      isMainFrame: true
    )
    XCTAssertEqual(payload["isMainFrame"] as? Bool, true)
  }

  func testEventPayloadIncludesIsMainFrameFalse() {
    let payload = FrameAttestingScriptMessageHandler.eventPayload(
      messageBody: "x",
      isMainFrame: false
    )
    XCTAssertEqual(payload["isMainFrame"] as? Bool, false)
  }

  func testEventPayloadHasOnlyMessageAndIsMainFrame() {
    let payload = FrameAttestingScriptMessageHandler.eventPayload(
      messageBody: "x",
      isMainFrame: true
    )
    XCTAssertEqual(
      Set(payload.keys), ["message", "isMainFrame"],
      "payload must not leak host/port/scheme or any other origin fields — Dart only consumes message + isMainFrame"
    )
  }
}

/// Smoke test for the WebKit APIs the plugin depends on. If a future iOS SDK
/// change deprecates or alters the behaviour of `removeScriptMessageHandler`
/// or `addUserScript(_:atDocumentStart:forMainFrameOnly:)` this fails loudly.
final class WebKitContentControllerIntegrationTests: XCTestCase {
  func testHandlerSwapAndDocumentStartUserScriptInstallation() {
    let webView = WKWebView()
    let contentController = webView.configuration.userContentController
    let bridgeName = NostrBridgeAttestationPlugin.bridgeChannelName

    // Simulate the pigeon-managed handler that addJavaScriptChannel installs.
    let pigeonStub = FrameAttestingScriptMessageHandler { _ in }
    contentController.add(pigeonStub, name: bridgeName)

    // The plugin's attach path swaps it for the attesting handler.
    contentController.removeScriptMessageHandler(forName: bridgeName)
    let attesting = FrameAttestingScriptMessageHandler { _ in }
    contentController.add(attesting, name: bridgeName)

    // And installs the bootstrap script at document start, main-frame only.
    XCTAssertEqual(contentController.userScripts.count, 0)
    let userScript = WKUserScript(
      source: "void(0);",
      injectionTime: .atDocumentStart,
      forMainFrameOnly: true
    )
    contentController.addUserScript(userScript)

    XCTAssertEqual(contentController.userScripts.count, 1)
    let installed = contentController.userScripts.first
    XCTAssertEqual(installed?.injectionTime, .atDocumentStart)
    XCTAssertTrue(installed?.isForMainFrameOnly ?? false)
  }
}

/// A tap has to meter the spot under the finger. The sensor picture is
/// landscape and never mirrored, while the preview is portrait and can be.
final class MeteringPointTests: XCTestCase {
  private func assertPoint(
    _ point: CGPoint, _ x: CGFloat, _ y: CGFloat, line: UInt = #line
  ) {
    XCTAssertEqual(point.x, x, accuracy: 0.0001, line: line)
    XCTAssertEqual(point.y, y, accuracy: 0.0001, line: line)
  }

  func testRotatesAPortraitTapOntoTheSensor() {
    assertPoint(MeteringPoint.inPortrait(x: 0.2, y: 0.3, isMirrored: false), 0.3, 0.8)
  }

  func testAMirroredPictureMetersTheSideThatWasTapped() {
    // The left of a mirrored picture is the right of the same picture
    // unmirrored, so both taps mean the same spot on the sensor.
    let mirrored = MeteringPoint.inPortrait(x: 0.2, y: 0.3, isMirrored: true)
    let unmirrored = MeteringPoint.inPortrait(x: 0.8, y: 0.3, isMirrored: false)

    assertPoint(mirrored, 0.3, 0.2)
    assertPoint(mirrored, unmirrored.x, unmirrored.y)
  }
}

/// The held exposure, focus and white balance locks wait until a newly
/// configured camera has metered. A frame of the previous camera arriving
/// during a rapid change must never settle the new one, or its locks would
/// hold the values it started with (#11722).
final class MeteringSettleGateTests: XCTestCase {
  private var gate = MeteringSettleGate(minFrames: 3, maxFrames: 60)

  override func setUp() {
    super.setUp()
    gate = MeteringSettleGate(minFrames: 3, maxFrames: 60)
  }

  /// Feeds `count` frames and returns the last ticket issued.
  private func frames(_ count: Int, device: String = "wide", adjusting: Bool = false) -> Int? {
    var ticket: Int?
    for _ in 0..<count {
      ticket = gate.onFrame(deviceID: device, isAdjusting: adjusting) ?? ticket
    }
    return ticket
  }

  func testIsSettledBeforeAnyBind() {
    XCTAssertTrue(gate.isSettled)
  }

  func testSettledFramesSettleTheBindOnceTheFirstFramesPassed() throws {
    gate.bind(deviceID: "wide")

    XCTAssertNil(frames(2))
    let ticket = try XCTUnwrap(frames(1))

    XCTAssertTrue(gate.settle(ticket))
    XCTAssertTrue(gate.isSettled)
  }

  func testAdjustingFramesSettleOnlyAfterTheMaximum() {
    gate.bind(deviceID: "wide")

    XCTAssertNil(frames(59, adjusting: true))

    XCTAssertNotNil(frames(1, adjusting: true))
  }

  func testATicketForAnEarlierBindDoesNotSettleARapidRebind() throws {
    gate.bind(deviceID: "wide")
    let oldTicket = try XCTUnwrap(frames(3))

    gate.bind(deviceID: "front")

    XCTAssertFalse(gate.settle(oldTicket))
    XCTAssertFalse(gate.isSettled)
  }

  func testALateFrameOfThePreviousDeviceDoesNotAdvanceTheNewBind() throws {
    gate.bind(deviceID: "wide")
    _ = frames(2)
    gate.bind(deviceID: "front")

    XCTAssertNil(frames(5, device: "wide"), "the old device's frames keep arriving")

    XCTAssertNil(frames(2, device: "front"))
    let ticket = try XCTUnwrap(frames(1, device: "front"))
    XCTAssertTrue(gate.settle(ticket))
  }

  func testATicketIsIssuedOncePerBind() {
    gate.bind(deviceID: "wide")
    XCTAssertNotNil(frames(3))

    XCTAssertNil(frames(5))
  }
}

/// Native coverage for the divine_camera foreground-scoping state machine that
/// fixes #6090 (a "Recording" media control lingering on the Lock Screen after
/// the app was backgrounded with the camera open).
///
/// `VolumeKeyHandler`'s claim/release of the iOS "Now Playing" session is
/// entangled with `UIApplication` and `MediaPlayer` singletons and cannot be
/// exercised from a unit test. The decision logic is extracted into
/// `MediaSessionScopePolicy` (pure, no UIKit/MediaPlayer) so the transitions can
/// be verified here — each case pins one edge of the table and fails loudly if
/// the foreground scoping regresses.
final class MediaSessionScopePolicyTests: XCTestCase {
  func testStartsDisabledAndInactive() {
    let policy = MediaSessionScopePolicy()
    XCTAssertFalse(policy.isEnabled)
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testEnableWhileForegroundClaimsSession() {
    var policy = MediaSessionScopePolicy()
    XCTAssertTrue(policy.onEnable(appActive: true))
    XCTAssertTrue(policy.isEnabled)
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testEnableWhileBackgroundedDefersClaim() {
    var policy = MediaSessionScopePolicy()
    XCTAssertFalse(
      policy.onEnable(appActive: false),
      "must not claim the session while backgrounded (#6090)"
    )
    XCTAssertTrue(policy.isEnabled)
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testDeferredClaimHappensOnBecomeActive() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: false)
    XCTAssertTrue(policy.onBecomeActive())
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testEnableIsIdempotent() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    XCTAssertFalse(
      policy.onEnable(appActive: true),
      "second enable while already enabled is a no-op"
    )
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testBackgroundReleasesSessionButStaysEnabled() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    XCTAssertTrue(policy.onEnterBackground())
    XCTAssertFalse(
      policy.isMediaSessionActive,
      "released on background so no control lingers on the Lock Screen (#6090)"
    )
    XCTAssertTrue(policy.isEnabled, "still enabled — will re-claim on foreground")
  }

  func testBackgroundForegroundCycleReclaims() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    _ = policy.onEnterBackground()
    XCTAssertTrue(policy.onBecomeActive(), "re-claim on unlock")
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testEnableDoesNotClaimSessionWhileWatchRemoteIsThere() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onWatchRemoteChanged(hasWatchRemote: true, appActive: true)
    XCTAssertFalse(
      policy.onEnable(appActive: true),
      "a Now Playing card on the Watch would cover the Watch remote"
    )
    XCTAssertTrue(policy.isEnabled)
    XCTAssertFalse(policy.isMediaSessionActive)
    XCTAssertFalse(policy.onBecomeActive())
  }

  func testWatchRemoteAppearingReleasesSession() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    XCTAssertEqual(
      policy.onWatchRemoteChanged(hasWatchRemote: true, appActive: true),
      .release
    )
    XCTAssertFalse(policy.isMediaSessionActive)
    XCTAssertTrue(policy.isEnabled, "volume buttons keep working")
  }

  func testWatchRemoteGoingClaimsSessionWhileEnabledAndActive() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onWatchRemoteChanged(hasWatchRemote: true, appActive: true)
    _ = policy.onEnable(appActive: true)
    XCTAssertEqual(
      policy.onWatchRemoteChanged(hasWatchRemote: false, appActive: true),
      .claim
    )
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testWatchRemoteGoingWhileBackgroundedDefersClaim() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onWatchRemoteChanged(hasWatchRemote: true, appActive: true)
    _ = policy.onEnable(appActive: true)
    XCTAssertEqual(
      policy.onWatchRemoteChanged(hasWatchRemote: false, appActive: false),
      .none
    )
    XCTAssertTrue(policy.onBecomeActive())
  }

  func testWatchRemoteGoingWhileDisabledClaimsNothing() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onWatchRemoteChanged(hasWatchRemote: true, appActive: true)
    XCTAssertEqual(
      policy.onWatchRemoteChanged(hasWatchRemote: false, appActive: true),
      .none
    )
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testBecomeActiveIsIdempotentWhenAlreadyActive() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    XCTAssertFalse(
      policy.onBecomeActive(),
      "already active — no duplicate claim / re-suppression"
    )
    XCTAssertTrue(policy.isMediaSessionActive)
  }

  func testBecomeActiveDoesNotClaimWhenDisabled() {
    var policy = MediaSessionScopePolicy()
    XCTAssertFalse(policy.onBecomeActive())
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testEnterBackgroundWhenInactiveIsNoOp() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: false)
    XCTAssertFalse(policy.onEnterBackground())
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testDisableReleasesActiveSession() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: true)
    XCTAssertTrue(policy.onDisable(), "should release the claimed session")
    XCTAssertFalse(policy.isEnabled)
    XCTAssertFalse(policy.isMediaSessionActive)
  }

  func testDisableWhenInactiveDoesNotRequestRelease() {
    var policy = MediaSessionScopePolicy()
    _ = policy.onEnable(appActive: false)
    XCTAssertFalse(policy.onDisable(), "nothing to release")
    XCTAssertFalse(policy.isEnabled)
  }

  func testDisableWhenAlreadyDisabledIsNoOp() {
    var policy = MediaSessionScopePolicy()
    XCTAssertFalse(policy.onDisable())
    XCTAssertFalse(policy.isEnabled)
  }
}

/// A device change keeps the manual exposure the user chose, and each device
/// runs it within its own ranges. The settings page shows what the bound
/// device runs and writes those values back with any other change, so the
/// choice has to survive that echo to come back on a device that reaches it.
final class ManualExposureSettingTests: XCTestCase {
  private let wide = ManualExposureRanges(
    minISO: 34,
    maxISO: 3264,
    minDuration: CMTime(value: 14, timescale: 1_000_000),
    maxDuration: CMTime(value: 1, timescale: 30)
  )
  private let narrow = ManualExposureRanges(
    minISO: 34,
    maxISO: 800,
    minDuration: CMTime(value: 14, timescale: 1_000_000),
    maxDuration: CMTime(value: 20_000, timescale: 1_000_000)
  )
  private let metered = ManualExposure(
    iso: 200,
    duration: CMTime(value: 8_000, timescale: 1_000_000)
  )

  private func microseconds(_ us: Int64) -> CMTime {
    CMTime(value: us, timescale: 1_000_000)
  }

  func testShowsWhatANarrowerDeviceRunsAndRestoresTheChoiceOnTheWiderOne() {
    var setting = ManualExposureSetting()
    setting.write(["iso": 1600.0, "exposureDurationUs": 16_667], ranges: wide, metered: metered)

    let shown = setting.shown(on: narrow)
    XCTAssertEqual(shown, ManualExposure(iso: 800, duration: microseconds(16_667)))
    XCTAssertEqual(setting.applied(on: narrow), shown)

    // A brightness change on the narrower device writes the shown values back.
    setting.write(ManualExposureSetting.map(of: shown!), ranges: narrow, metered: metered)

    XCTAssertEqual(
      setting.applied(on: wide),
      ManualExposure(iso: 1600, duration: microseconds(16_667))
    )
  }

  func testCapsTheShutterAtTheNarrowerDevicesLongest() {
    var setting = ManualExposureSetting()
    setting.write(["iso": 400.0, "exposureDurationUs": 33_333], ranges: wide, metered: metered)

    XCTAssertEqual(setting.applied(on: narrow)?.duration, microseconds(20_000))
    XCTAssertEqual(setting.applied(on: wide)?.duration, microseconds(33_333))
  }

  func testTakesANewValueSetOnTheNarrowerDevice() {
    var setting = ManualExposureSetting()
    setting.write(["iso": 1600.0, "exposureDurationUs": 16_667], ranges: wide, metered: metered)

    setting.write(["iso": 400.0, "exposureDurationUs": 16_667], ranges: narrow, metered: metered)

    XCTAssertEqual(setting.applied(on: wide)?.iso, 400)
  }

  func testKeepsTheChoiceThroughADeviceWithoutCustomExposure() {
    var setting = ManualExposureSetting()
    setting.write(["iso": 1600.0, "exposureDurationUs": 16_667], ranges: wide, metered: metered)
    XCTAssertNil(setting.applied(on: nil))

    setting.write(ManualExposureSetting.map(of: setting.shown(on: nil)!), ranges: nil, metered: metered)

    XCTAssertEqual(setting.applied(on: wide)?.iso, 1600)
  }

  func testStartsFromWhatTheDeviceMetered() {
    var setting = ManualExposureSetting()

    setting.write([:], ranges: wide, metered: metered)

    XCTAssertEqual(setting.chosen, metered)
  }

  func testReturnsToAutoExposureWithoutARequest() {
    var setting = ManualExposureSetting()
    setting.write(["iso": 1600.0, "exposureDurationUs": 16_667], ranges: wide, metered: metered)

    setting.write(nil, ranges: wide, metered: metered)

    XCTAssertNil(setting.chosen)
  }

  func testKeepsAFocusPositionDartSendsBackUnchanged() {
    XCTAssertEqual(ManualFocusPosition.repeated(in: ["position": 0.25], chosen: 0.25), 0.25)
    XCTAssertNil(ManualFocusPosition.repeated(in: ["position": 0.5], chosen: 0.25))
    XCTAssertNil(ManualFocusPosition.repeated(in: ["position": 0.25], chosen: nil))
  }
}

/// A camera can raise `NSInvalidArgumentException` for a lens switching
/// behavior it does not support, which killed the app when the camera opened
/// (#11860). `DivineCameraLensSwitching` returns that exception as an error.
/// Slow motion (#11682) captures in a format that runs at the rate and
/// writes each frame stretched from the take's first one. Picking the wrong
/// format records a take at another size than the rest of the draft; the
/// wrong stretch plays it at the wrong speed.
final class DivineCameraSlowMotionTests: XCTestCase {
  private let fhd420f = kCVPixelFormatType_420YpCbCr8BiPlanarFullRange
  private let fhd420v = kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange
  private let tenBit = kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange

  private func candidate(
    _ width: Int32,
    _ height: Int32,
    _ pixelFormat: FourCharCode,
    max maxFrameRate: Double,
    binned: Bool = false
  ) -> SlowMotion.Candidate {
    SlowMotion.Candidate(
      width: width,
      height: height,
      pixelFormat: pixelFormat,
      maxFrameRate: maxFrameRate,
      isBinned: binned
    )
  }

  func testKeepsTheNormalSizeAndPrefersItsPixelFormat() {
    let candidates = [
      candidate(1920, 1080, tenBit, max: 240),
      candidate(3840, 2160, fhd420f, max: 240),
      candidate(1920, 1080, fhd420v, max: 240),
      candidate(1920, 1080, fhd420f, max: 120),
    ]

    let chosen = SlowMotion.formatIndices(
      candidates, width: 1920, height: 1080, pixelFormat: fhd420f)

    XCTAssertEqual(chosen, [60: 3, 120: 3, 240: 2])
  }

  func testTakesTheLowestRateThatReachesEachSpeed() {
    let candidates = [
      candidate(1920, 1080, fhd420f, max: 240),
      candidate(1920, 1080, fhd420f, max: 60),
      candidate(1920, 1080, fhd420f, max: 120),
    ]

    let chosen = SlowMotion.formatIndices(
      candidates, width: 1920, height: 1080, pixelFormat: fhd420f)

    XCTAssertEqual(chosen, [60: 1, 120: 2, 240: 0])
  }

  func testPrefersAnUnbinnedFormatAtTheSameRate() {
    let candidates = [
      candidate(1920, 1080, fhd420f, max: 120, binned: true),
      candidate(1920, 1080, fhd420f, max: 120),
    ]

    let chosen = SlowMotion.formatIndices(
      candidates, width: 1920, height: 1080, pixelFormat: fhd420f)

    XCTAssertEqual(chosen[120], 1)
  }

  func testWritesEachFrameStretchedFromTheFirst() {
    let anchor = CMTime(value: 1000, timescale: 1)
    let frame = anchor + CMTime(value: 1, timescale: 240)

    let written = SlowMotion.writerTime(
      frame, anchor: anchor, slowdown: SlowMotion.slowdown(240))

    XCTAssertEqual(written, anchor + CMTime(value: 8, timescale: 240))
  }

  func testLeavesANormalSpeedTakeAlone() {
    let anchor = CMTime(value: 1000, timescale: 1)
    let frame = anchor + CMTime(value: 1, timescale: 30)

    XCTAssertEqual(SlowMotion.writerTime(frame, anchor: anchor, slowdown: 1), frame)
  }

  func testWritesTakesInATimeScaleEveryRateDivides() {
    // The committed take is already in this time scale, so the retime test
    // cannot catch it changing: at the writer's default, 600, a 240 fps
    // take's frames land 2 and 3 ticks apart.
    for rate in SlowMotion.frameRates {
      XCTAssertEqual(SlowMotion.mediaTimeScale % CMTimeScale(rate), 0, "\(rate) fps")
    }
  }

  func testRetimeSlowsAFileWithoutDroppingFrames() throws {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("slowmo-\(UUID().uuidString).mp4")
    defer { try? FileManager.default.removeItem(at: url) }
    try XCTUnwrap(
      Data(base64Encoded: Self.takeBase64, options: .ignoreUnknownCharacters)
    ).write(to: url)

    XCTAssertNil(SlowMotion.retime(fileAt: url, slowdown: 8))

    let asset = AVURLAsset(url: url)
    XCTAssertEqual(asset.duration.seconds, 24.0 / 30, accuracy: 0.01)
    let times = try presentationTimes(in: asset)
    XCTAssertEqual(times.count, 24)
    for (earlier, later) in zip(times, times.dropFirst()) {
      XCTAssertEqual(later - earlier, 1.0 / 30, accuracy: 0.001)
    }
  }

  func testRetimeLeavesAFileWithoutVideoAlone() throws {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("slowmo-\(UUID().uuidString).mp4")
    defer { try? FileManager.default.removeItem(at: url) }
    try Data("not a movie".utf8).write(to: url)

    XCTAssertNotNil(SlowMotion.retime(fileAt: url, slowdown: 8))
    XCTAssertEqual(try Data(contentsOf: url), Data("not a movie".utf8))
  }

  /// A 240 fps take as the camera writes one: 24 grey 64×64 H.264 frames,
  /// 1/240 s apart in the 9600 media timescale, without frame reordering.
  /// Committed rather than encoded per run: `AVAssetWriter` runs an offline
  /// encode at utility priority, and on a busy CI simulator that encode made
  /// no progress for minutes.
  private static let takeBase64 = """
    AAAAHGZ0eXBtcDQyAAAAAWlzb21tcDQxbXA0MgAAAAFtZGF0AAAAAAAABs8AAAALBgAHgu8EgAAA
    QIAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAAGCW4ICC/8IQ1dX+B5Zh+4p1ygPLEigc6cAAA
    ABklEuCAgv/whDV1f4HlmH7inXKA8sSKBzpwAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAACkh
    4QUT/7Zt/2c9YtFACmqyB+J/IVazjWJJYkZpaz7o9IRCqJbf412PgAAAACkhE4QUT7Zt/2c9YtFA
    CmqyB+J/IVazjWJJYkZpaz7o9IRCqJbf412PgAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAt
    IeIJEf9QOf/48/VXKpNKE6mR+8Q735ojbmP1F6OGSj73AjWweinjgZNe3UdHAAAALiETiCRH/1A5
    //jz9Vcqk0oTqZH7xDvfmiNuY/UXo4ZKPvcCNbB6KeOBk17dR0cAAAAVBgURA4f0Ts0KS9yhlDrD
    1JsXHwCAAAAAKSHjDRP/tm3/Zz1i0UAKarIH4n8hVrONYkliRmlrPuj0hEKolt/jXY+AAAAAKSET
    jDRPtm3/Zz1i0UAKarIH4n8hVrONYkliRmlrPuj0hEKolt/jXY+AAAAAFQYFEQOH9E7NCkvcoZQ6
    w9SbFx8AgAAAACEh5BEVu2fx1pOe1LGGzBPtGAsECRqJZsgZODCKkFD1/iwAAAAiIROQRFe7Z/HW
    k57UsYbME+0YCwQJGolmyBk4MIqQUPX+LAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAdIeUV
    EV/Ld8n9NO5bZzy1CRMAAAMAAAMAAAMAWMAAAAAeIROUVEV/y3fJ/TTuW2c8tQkTAAADAAADAAAD
    AFjAAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAABgh5hkQl900frzmwzbq3FQAAAMAAAMAc8AA
    AAAZIROYZEJf3TR+vObDNurcVAAAAwAAAwBzwAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAY
    IecdENfpAlW3MpO7IE024AAAAwAAAwJWAAAAGSETnHRDX+kCVbcyk7sgTTbgAAADAAADAlYAAAAV
    BgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAACiHoIRBF62iASkAAAAALIROghEEX62iASkAAAAAVBgUR
    A4f0Ts0KS9yhlDrD1JsXHwCAAAAACiHpJRBV8aLZRdAAAAALIROklEFX8aLZRdAAAAAVBgURA4f0
    Ts0KS9yhlDrD1JsXHwCAAAAAGCHqKRBd9RcB9voAKiPDZdBVqAbwXYrENAAAABkhE6ikQXf1FwH2
    +gAqI8Nl0FWoBvBdisQ0AAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAch6y0QXaaAAAAACCET
    rLRBd6aAAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAoh7DEQXfOQrbZIAAAACyETsMRBd/OQ
    rbZIAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAoh7TUQXfOQrbZIAAAACyETtNRBd/OQrbZI
    AAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAoh7jkQXfOQrbZIAAAACyETuORBd/OQrbZIAAAA
    FQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAABAh7z0QXf6jaG2MOt+rGe/AAAAAESETvPRBd/6jaG2M
    Ot+rGe/AAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAch8EEQXaaAAAAACCETwQRBd6aAAAAA
    FQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAoh8UUQXfOQrbZIAAAACyETxRRBd/OQrbZIAAAAFQYF
    EQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAoh8kkQXfOQrbZIAAAACyETySRBd/OQrbZIAAAAFQYFEQOH
    9E7NCkvcoZQ6w9SbFx8AgAAAABgh800QXfUXAfb6ACojw2XQVagG8F2KxDQAAAAZIRPNNEF39RcB
    9voAKiPDZdBVqAbwXYrENAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAKIfRREF3zkK22SAAA
    AAshE9FEQXfzkK22SAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAKIfVVEF3zkK22SAAAAAsh
    E9VUQXfzkK22SAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAKIfZZEF3zkK22SAAAAAshE9lk
    QXfzkK22SAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAKIfddEF3zkK22SAAAAAshE910QXfz
    kK22SAAAAzFtb292AAAAbG12aGQAAAAA50LUXedC1F0AAAJYAAAAPAABAAABAAAAAAAAAAAAAAAA
    AQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
    AAAAAAACAAACvXRyYWsAAABcdGtoZAAAAAHnQtRd50LUXQAAAAEAAAAAAAAAPAAAAAAAAAAAAAAA
    AAAAAAAAAQAAAAAAAAAAAAAAAAAAAAEAAAAAAAAAAAAAAAAAAEAAAAAAQAAAAEAAAAAAACRlZHRz
    AAAAHGVsc3QAAAAAAAAAAQAAADwAAAAAAAEAAAAAAjVtZGlhAAAAIG1kaGQAAAAA50LUXedC1F0A
    ACWAAAADwFXEAAAAAAAxaGRscgAAAAAAAAAAdmlkZQAAAAAAAAAAAAAAAENvcmUgTWVkaWEgVmlk
    ZW8AAAAB3G1pbmYAAAAUdm1oZAAAAAEAAAAAAAAAAAAAACRkaW5mAAAAHGRyZWYAAAAAAAAAAQAA
    AAx1cmwgAAAAAQAAAZxzdGJsAAAAoHN0c2QAAAAAAAAAAQAAAJBhdmMxAAAAAAAAAAEAAAAAAAAA
    AAAAAAAAAAAAAEAAQABIAAAASAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
    AAAAGP//AAAAKmF2Y0MBZAAK/+EAEydkAAqsUjEJsBagQEBGFa974CABAAQo/gmLAAAAEHBhc3AA
    AAABAAAAAQAAABhzdHRzAAAAAAAAAAEAAAAYAAAAKAAAABRzdHNzAAAAAAAAAAEAAAABAAAAJHNk
    dHAAAAAAIBAQEBAQEBAQEBAQEBAQEBAQEBAQEBAQAAAAHHN0c2MAAAAAAAAAAQAAAAEAAAAYAAAA
    AQAAAHRzdHN6AAAAAAAAAAAAAAAYAAAAYQAAAHMAAAB8AAAAcwAAAGQAAABcAAAAUgAAAFIAAAA2
    AAAANgAAAFIAAAAwAAAANgAAADYAAAA2AAAAQgAAADAAAAA2AAAANgAAAFIAAAA2AAAANgAAADYA
    AAA2AAAAFHN0Y28AAAAAAAAAAQAAACw=
    """

  /// The presentation times of `asset`'s video samples, in seconds, sorted.
  private func presentationTimes(in asset: AVAsset) throws -> [Double] {
    let track = try XCTUnwrap(asset.tracks(withMediaType: .video).first)
    let reader = try AVAssetReader(asset: asset)
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil)
    reader.add(output)
    XCTAssertTrue(reader.startReading())
    var times: [Double] = []
    while let sample = output.copyNextSampleBuffer() {
      if CMSampleBufferGetNumSamples(sample) > 0 {
        times.append(CMSampleBufferGetPresentationTimeStamp(sample).seconds)
      }
    }
    return times.sorted()
  }
}

final class DivineCameraLensSwitchingTests: XCTestCase {
  /// Stands in for an `AVCaptureDevice`, which cannot be created in a test:
  /// the helper only sends it the switching behavior setter.
  private final class FakeCamera: NSObject {
    var rejectsBehavior = false
    var received: (behavior: Int, conditions: UInt)?

    @objc(setPrimaryConstituentDeviceSwitchingBehavior:restrictedSwitchingBehaviorConditions:)
    func setSwitchingBehavior(_ behavior: Int, conditions: UInt) {
      if rejectsBehavior {
        NSException(
          name: .invalidArgumentException,
          reason: "The selected switchingBehavior is not supported on this receiver"
        ).raise()
      }
      received = (behavior, conditions)
    }

    var asDevice: AVCaptureDevice { unsafeBitCast(self, to: AVCaptureDevice.self) }
  }

  func testReturnsTheRejectionAsAnError() {
    let camera = FakeCamera()
    camera.rejectsBehavior = true

    XCTAssertThrowsError(
      try DivineCameraLensSwitching.setSwitchingBehavior(
        .restricted, conditions: .videoZoomChanged, on: camera.asDevice)
    ) { error in
      XCTAssertEqual((error as? DivineCameraLensSwitchingError)?.code, .rejected)
      XCTAssertEqual(
        error.localizedDescription,
        "The selected switchingBehavior is not supported on this receiver")
    }
    XCTAssertNil(camera.received)
  }

  func testPassesTheBehaviorToTheCamera() throws {
    let camera = FakeCamera()

    try DivineCameraLensSwitching.setSwitchingBehavior(
      .restricted, conditions: .videoZoomChanged, on: camera.asDevice)

    XCTAssertEqual(
      camera.received?.behavior,
      AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior.restricted.rawValue)
    XCTAssertEqual(
      camera.received?.conditions,
      AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions
        .videoZoomChanged.rawValue)
  }
}

/// An Apple Watch press names the revision of the recorder state the Watch
/// showed, and `WatchShutterGate` drops a press made on any other state.
/// Without it, a Stop the Watch still showed for a finished take would stop
/// the next one.
final class WatchShutterGateTests: XCTestCase {
  private let takeRunning: [String: Any] = ["recordedMs": 0, "shutterActive": true]

  func testAdmitsAPressOnTheLatestState() {
    var gate = WatchShutterGate(nowMs: 1_000)
    let revision = gate.publish(takeRunning, nowMs: 2_000)["revision"]!

    XCTAssertEqual(gate.action(for: ["command": "watchStop", "revision": revision]), .stop)
    XCTAssertEqual(gate.action(for: ["command": "watchStart", "revision": revision]), .start)
  }

  func testDropsAStopShownForTheTakeBefore() {
    var gate = WatchShutterGate(nowMs: 1_000)
    let firstTakeRunning = gate.publish(takeRunning, nowMs: 2_000)["revision"]!
    _ = gate.publish(["recordedMs": 2000, "shutterActive": false], nowMs: 3_000)
    _ = gate.publish(["recordedMs": 2000, "shutterActive": true], nowMs: 4_000)

    XCTAssertNil(gate.action(for: ["command": "watchStop", "revision": firstTakeRunning]))
  }

  func testDropsAPressThatNamesNoState() {
    let gate = WatchShutterGate(nowMs: 1_000)

    XCTAssertNil(gate.action(for: ["command": "watchStop"]))
  }

  func testDropsAnythingButAWatchAction() {
    let gate = WatchShutterGate(nowMs: 1_000)

    XCTAssertNil(gate.action(for: ["command": "volumeUp", "revision": gate.revision]))
    XCTAssertNil(gate.action(for: ["revision": gate.revision]))
    XCTAssertNil(gate.action(for: ["command": "watchStop", "revision": "1000"]))
  }

  // A restarted app must not number its states the way the run before did, or
  // a press on a state the Watch still shows from that run would pass.
  func testStartsFromTheClock() {
    XCTAssertEqual(WatchShutterGate(nowMs: 1_800_000_000_000).revision, 1_800_000_000_000)
  }

  func testRevisionsKeepRisingWhenTheClockDoesNot() {
    var gate = WatchShutterGate(nowMs: 5_000)

    _ = gate.publish(nil, nowMs: 4_000)
    XCTAssertEqual(gate.revision, 5_001)
    _ = gate.publish(nil, nowMs: 9_000)
    XCTAssertEqual(gate.revision, 9_000)
  }

  func testTheWatchGetsTheStateWithoutDartsNumber() {
    var gate = WatchShutterGate(nowMs: 1_000)

    let payload = gate.publish(
      ["recordedMs": 900, "activeTakeStartedAtMs": NSNull(), "stateId": 7],
      nowMs: 2_000
    )

    XCTAssertEqual(payload["available"] as? Bool, true)
    XCTAssertEqual(payload["recordedMs"] as? Int, 900)
    XCTAssertEqual((payload["revision"] as? NSNumber)?.int64Value, 2_000)
    XCTAssertNil(payload["stateId"])
    XCTAssertNil(payload["activeTakeStartedAtMs"])
  }

  func testAClosedRecorderTellsTheWatchOnlyThatItIsClosed() {
    var gate = WatchShutterGate(nowMs: 1_000)

    let payload = gate.publish(nil, nowMs: 2_000)

    XCTAssertEqual(Set(payload.keys), ["available", "revision"])
    XCTAssertEqual(payload["available"] as? Bool, false)
  }

  // Dart can move to the next take before this side hears of it, so a press
  // that passes here goes on with Dart's number for its state, and Dart
  // checks that number again.
  func testAPressGoesToDartWithDartsNumberForItsState() {
    var gate = WatchShutterGate(nowMs: 1_000)
    _ = gate.publish(["shutterActive": true, "stateId": 7], nowMs: 2_000)

    let arguments = gate.triggerArguments(for: .stop)

    XCTAssertEqual(arguments["trigger"] as? String, "watchStop")
    XCTAssertEqual((arguments["stateId"] as? NSNumber)?.int64Value, 7)
  }

  func testAPressOnAClosedRecorderGoesToDartWithoutAState() {
    var gate = WatchShutterGate(nowMs: 1_000)
    _ = gate.publish(nil, nowMs: 2_000)

    let arguments = gate.triggerArguments(for: .start)

    XCTAssertTrue(arguments["stateId"] is NSNull)
  }
}

/// Divine passes every ProofMode option as false (see `AppDelegate`), and the
/// network fields must then stay out of the signed proof (#9073). Upstream
/// LibProofMode records them whatever the options say, so this fails if a
/// vendor refresh drops Divine's `showMobileNetwork` gate.
final class LibProofModeNetworkFieldsTests: XCTestCase {
  private var folder: URL!
  private var originalDocumentFolder: URL?
  private var originalPgpKey: Key?

  override func setUpWithError() throws {
    folder = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(
      at: folder, withIntermediateDirectories: true
    )
    // Generate the throwaway signing key here, not in the host app's
    // Documents folder.
    originalDocumentFolder = Proof.shared.defaultDocumentFolder
    originalPgpKey = Proof.shared.pgpKey
    Proof.shared.defaultDocumentFolder = folder
    Proof.shared.pgpKey = nil
  }

  override func tearDownWithError() throws {
    Proof.shared.pgpKey = originalPgpKey
    Proof.shared.defaultDocumentFolder = originalDocumentFolder
    try? FileManager.default.removeItem(at: folder)
  }

  func testDivineOptionsKeepNetworkFieldsOutOfTheSignedProof() throws {
    let item = MediaItem(mediaData: Data("clip".utf8))
    item.proofFolder = folder
    let options = ProofGenerationOptions(
      showDeviceIds: false,
      showLocation: false,
      showMobileNetwork: false,
      notarizationProviders: []
    )

    let hash = try XCTUnwrap(
      Proof.shared.getProof(for: item, force: true, options: options)
    )
    let csv = try String(
      contentsOf: folder.appendingPathComponent("\(hash).proof.csv"),
      encoding: .utf8
    )
    let header = try XCTUnwrap(csv.split(separator: "\n").first)
    let columns = Set(header.split(separator: ",").map(String.init))

    XCTAssertTrue(
      columns.contains("File Hash SHA256"),
      "the proof CSV was not written"
    )
    for field in ["IPv4", "IPv6", "Network", "NetworkType", "DataType"] {
      XCTAssertFalse(
        columns.contains(field),
        "\(field) must not enter the signed proof"
      )
    }
  }
}

/// LibProofMode used to read the whole recording into memory to hash and sign
/// it, and ObjectivePGP copied it three more times, so stopping a long take
/// got the app killed (#10197). The media is now streamed; these pin that the
/// signature it writes is still the one ObjectivePGP would have written.
final class LibProofModeStreamingSignatureTests: XCTestCase {
  // Generating an RSA-3072 key takes seconds, so the tests share one.
  private static let key = KeyGenerator().generate(
    for: "noone@proofmode.witness.org", passphrase: "password"
  )

  private var folder: URL!
  private var originalDocumentFolder: URL?
  private var originalPgpKey: Key?

  override func setUpWithError() throws {
    folder = FileManager.default.temporaryDirectory
      .appendingPathComponent(UUID().uuidString, isDirectory: true)
    try FileManager.default.createDirectory(
      at: folder, withIntermediateDirectories: true
    )
    originalDocumentFolder = Proof.shared.defaultDocumentFolder
    originalPgpKey = Proof.shared.pgpKey
    Proof.shared.defaultDocumentFolder = folder
    Proof.shared.pgpKey = Self.key
  }

  override func tearDownWithError() throws {
    Proof.shared.pgpKey = originalPgpKey
    Proof.shared.defaultDocumentFolder = originalDocumentFolder
    try? FileManager.default.removeItem(at: folder)
  }

  func testStreamedSignatureIsTheOneObjectivePGPWrites() throws {
    let media = try writeMedia()
    let reference = try ObjectivePGP.sign(
      media.data, detached: true, using: [Self.key],
      passphraseForKey: { _ in "password" }
    )

    let digest = try MediaDigest(
      reading: XCTUnwrap(InputStream(url: media.url))
    )
    let streamed = try DetachedSignature.sign(
      digest, with: Self.key, passphrase: "password",
      createdAt: creationTime(of: reference)
    )

    XCTAssertEqual(
      digest.sha256, SHA256.hash(data: media.data).hexStr.lowercased()
    )
    XCTAssertEqual(streamed, reference)
  }

  func testFileProofSignsTheFileWithoutLoadingIt() throws {
    let media = try writeMedia()
    let item = MediaItem(mediaUrl: media.url)
    let options = ProofGenerationOptions(
      showDeviceIds: false,
      showLocation: false,
      showMobileNetwork: false,
      notarizationProviders: []
    )

    let done = expectation(description: "proof generated")
    Proof.shared.process(mediaItem: item, options: options) { _ in
      done.fulfill()
    }
    wait(for: [done], timeout: 60)

    let hash = try XCTUnwrap(item.mediaItemHash)
    XCTAssertEqual(hash, SHA256.hash(data: media.data).hexStr.lowercased())
    XCTAssertNil(item.data, "the recording must not be read into memory")

    let armored = try String(
      contentsOf: folder.appendingPathComponent(hash, isDirectory: true)
        .appendingPathComponent("\(hash).asc"),
      encoding: .utf8
    )
    XCTAssertNoThrow(
      try ObjectivePGP.verify(
        media.data, withSignature: Armor.readArmored(armored),
        using: [Self.key], passphraseForKey: nil
      )
    )
  }

  /// A little over 2.5 MiB, so the digest reads it in several chunks and the
  /// last one is partial.
  private func writeMedia() throws -> (url: URL, data: Data) {
    let data = Data((0..<(5 << 19) + 7).map { UInt8(truncatingIfNeeded: $0 &* 31) })
    let url = folder.appendingPathComponent("clip.mp4")
    try data.write(to: url)
    return (url, data)
  }

  /// The creation time ObjectivePGP hashed into [signature], so the streamed
  /// one can be made at the same second and compared byte for byte.
  private func creationTime(of signature: Data) throws -> Date {
    let bytes = [UInt8](signature)
    // A new-format header with a two-octet length, then version, signature
    // type, key and hash algorithms and the hashed subpacket count.
    let subpacket = 3 + 6
    XCTAssertEqual(bytes[0], 0xC2, "a new-format signature packet")
    XCTAssertEqual(bytes[subpacket + 1], 2, "a creation-time subpacket")
    let seconds = bytes[(subpacket + 2)..<(subpacket + 6)]
      .reduce(UInt32(0)) { $0 << 8 | UInt32($1) }
    return Date(timeIntervalSince1970: TimeInterval(seconds))
  }
}

/// Records what the plugin asks of its engine's texture registry, so a test
/// can assert what reaches the engine — and, on the teardown path, what must
/// not: `-[FlutterEngine unregisterTexture:]` dereferences the shell exactly
/// like `textureFrameAvailable:` does.
private final class FakeTextureRegistry: NSObject, FlutterTextureRegistry {
  private var nextId: Int64 = 1
  private(set) var registered: [Int64] = []
  private(set) var unregistered: [Int64] = []
  /// Frames pushed at the engine. This is the exact call the teardown
  /// work exists to prevent after the shell is gone, so it is recorded
  /// rather than dropped.
  private(set) var frames: [Int64] = []

  func register(_ texture: FlutterTexture) -> Int64 {
    let id = nextId
    nextId += 1
    registered.append(id)
    return id
  }

  func textureFrameAvailable(_ textureId: Int64) {
    frames.append(textureId)
  }

  func unregisterTexture(_ textureId: Int64) {
    unregistered.append(textureId)
  }
}

/// Records every send, so a test can prove a teardown path never talks to
/// the engine, and keeps the handlers the plugin installs, so a test can talk
/// to a player the way its Dart controller does.
private final class FakeBinaryMessenger: NSObject, FlutterBinaryMessenger {
  private var nextConnection: FlutterBinaryMessengerConnection = 1
  private(set) var sentChannels: [String] = []
  private(set) var sentMessages: [(channel: String, message: Data?)] = []
  private(set) var handlers: [String: FlutterBinaryMessageHandler] = [:]

  func send(onChannel channel: String, message: Data?) {
    sentChannels.append(channel)
    sentMessages.append((channel, message))
  }

  func send(
    onChannel channel: String,
    message: Data?,
    binaryReply callback: FlutterBinaryReply?
  ) {
    sentChannels.append(channel)
    sentMessages.append((channel, message))
  }

  func setMessageHandlerOnChannel(
    _ channel: String,
    binaryMessageHandler handler: FlutterBinaryMessageHandler?
  ) -> FlutterBinaryMessengerConnection {
    handlers[channel] = handler
    defer { nextConnection += 1 }
    return nextConnection
  }

  func cleanUpConnection(_ connection: FlutterBinaryMessengerConnection) {}
}

/// One fake engine: its own messenger, a record of what registration hooked,
/// and a count of how often the plugin came back for the messenger.
private final class FakePluginRegistrar: NSObject, FlutterPluginRegistrar {
  // Each fake registrar represents one engine for the lifetime of the test.
  var engineIdentifier: Int64 { Int64(Int(bitPattern: ObjectIdentifier(self))) }

  /// The one key this registrar publishes under, mirroring
  /// `-[FlutterEngine registrarForPlugin:]`.
  static let pluginKey = "BackgroundUploaderPlugin"

  let fakeMessenger = FakeBinaryMessenger()
  let fakeTextures = FakeTextureRegistry()
  private(set) var published: NSObject?
  private(set) var methodCallDelegates: [AnyObject] = []
  private(set) var sceneDelegates: [AnyObject] = []
  private(set) var applicationDelegates: [AnyObject] = []
  private(set) var messengerResolutions = 0

  /// The controller this engine renders into. Nil is a headless engine —
  /// the notification isolate's shape — whose shell no controller destroys.
  var viewController: UIViewController?

  func messenger() -> FlutterBinaryMessenger {
    messengerResolutions += 1
    return fakeMessenger
  }

  func textures() -> FlutterTextureRegistry { fakeTextures }

  func register(_ factory: FlutterPlatformViewFactory, withId factoryId: String) {}

  func register(
    _ factory: FlutterPlatformViewFactory,
    withId factoryId: String,
    gestureRecognizersBlockingPolicy: FlutterPlatformViewGestureRecognizersBlockingPolicy
  ) {}

  func publish(_ value: NSObject) { published = value }

  func addMethodCallDelegate(_ delegate: FlutterPlugin, channel: FlutterMethodChannel) {
    methodCallDelegates.append(delegate)
  }

  func addApplicationDelegate(_ delegate: FlutterPlugin) {
    applicationDelegates.append(delegate)
  }

  func addSceneDelegate(_ delegate: FlutterSceneLifeCycleDelegate) {
    sceneDelegates.append(delegate)
  }

  func lookupKey(forAsset asset: String) -> String { asset }

  func lookupKey(forAsset asset: String, fromPackage package: String) -> String { asset }

  /// `-[FlutterEngineBaseRegistrar valuePublishedByPlugin:]` is a lookup in the
  /// engine-wide publication dictionary, so it answers nil for a key nothing
  /// published. Returning `published` for every key would let a test assert a
  /// publication that Flutter would not have made.
  func valuePublished(byPlugin pluginKey: String) -> NSObject? {
    pluginKey == Self.pluginKey ? published : nil
  }
}

/// `BackgroundUploadCoordinator` is process-wide and outlives every
/// `FlutterEngine`; each engine's `register` hands it a method channel that
/// only `detachFromEngine(for:)` takes back. Flutter delivers that hook solely
/// to a plugin that published itself (FlutterPlugin.h), and it runs inside
/// `-[FlutterEngine dealloc]`, where every weak reference to the engine —
/// the registrar's and the messenger relay's — already reads nil (#9342).
///
/// The host app has registered the real plugin too, so the coordinator's
/// counters include its channel: tests compare deltas, never absolutes.
final class BackgroundUploaderEngineTeardownTests: XCTestCase {
  private var registrar: FakePluginRegistrar!
  private var plugin: BackgroundUploaderPlugin!

  override func setUpWithError() throws {
    try super.setUpWithError()
    registrar = FakePluginRegistrar()
    BackgroundUploaderPlugin.register(with: registrar)
    // Resolved through the method-call delegate rather than the publication,
    // so teardown still finds the instance when publishing regresses.
    plugin = try XCTUnwrap(
      registrar.methodCallDelegates.first as? BackgroundUploaderPlugin,
      "register must install the plugin as the channel's method-call delegate"
    )
  }

  override func tearDownWithError() throws {
    // Takes the fake engine's channel back out of the process-wide
    // coordinator; idempotent, so a failing test leaves nothing behind.
    try XCTUnwrap(plugin).detachFromEngine(for: registrar)
    plugin = nil
    registrar = nil
    try super.tearDownWithError()
  }

  private func diagnostic(_ key: String) throws -> Int {
    var value: Int?
    plugin.handle(FlutterMethodCall(methodName: "diagnostics", arguments: nil)) { result in
      value = (result as? [String: Any])?[key] as? Int
    }
    return try XCTUnwrap(value, "diagnostics must answer synchronously with \(key)")
  }

  private func beginForegroundSession(_ sessionId: String) {
    plugin.handle(
      FlutterMethodCall(
        methodName: "beginForegroundSession",
        arguments: ["sessionId": sessionId]
      )
    ) { _ in }
  }

  func testRegisterPublishesTheInstanceServingTheChannel() throws {
    let published = try XCTUnwrap(
      registrar.published as? BackgroundUploaderPlugin,
      "register must publish the plugin: Flutter delivers detachFromEngine to published plugins only"
    )
    XCTAssertTrue(
      published === plugin,
      "the published object must be the instance holding this engine's channel"
    )
    XCTAssertTrue(
      registrar.applicationDelegates.contains { $0 === plugin },
      "handleEventsForBackgroundURLSession reaches the plugin only as an application delegate"
    )
    XCTAssertNil(
      registrar.valuePublished(byPlugin: "APluginThatPublishedNothing"),
      "valuePublishedByPlugin: is a keyed lookup, not a single-slot accessor"
    )
    XCTAssertTrue(
      plugin.responds(to: NSSelectorFromString("detachFromEngineForRegistrar:")),
      "dealloc dispatches the hook through respondsToSelector, not Swift"
    )
  }

  func testDetachFromEngineReleasesThisEnginesChannel() throws {
    let attached = try diagnostic("attachedChannels")

    plugin.detachFromEngine(for: registrar)

    XCTAssertEqual(try diagnostic("attachedChannels"), attached - 1)
  }

  func testDetachFromEngineClosesTheSessionsItsDartCanNoLongerEnd() throws {
    let open = try diagnostic("activeForegroundSessions")
    beginForegroundSession("runner-tests-\(UUID().uuidString)")
    XCTAssertEqual(try diagnostic("activeForegroundSessions"), open + 1)

    plugin.detachFromEngine(for: registrar)

    XCTAssertEqual(
      try diagnostic("activeForegroundSessions"), open,
      "an open session holds every later background wake until the watchdog fires"
    )
  }

  func testDetachFromEngineOffTheMainThreadStillReleasesTheChannel() throws {
    let attached = try diagnostic("attachedChannels")
    // Captured before dispatch: tearDown clears the fields, and a block that
    // runs after the test ends must not crash the next one (#12086).
    let plugin = try XCTUnwrap(self.plugin)
    let registrar = try XCTUnwrap(self.registrar)
    // Why the global-queue block started late on CI is not known (#12086).
    // setUp's .userInitiated warm-up is an unlikely cause: the background
    // session is created once per process, and every later warm-up only reads
    // it. The wait below absorbs a slow start; .userInteractive only raises
    // the call's priority.
    let offMain = DispatchQueue(
      label: "RunnerTests.detachOffMain",
      qos: .userInteractive
    )
    let ranOffMain = expectation(description: "detach ran off the main thread")

    offMain.async {
      plugin.detachFromEngine(for: registrar)
      ranOffMain.fulfill()
    }

    // How soon the queue is scheduled is not what this test checks.
    wait(for: [ranOffMain], timeout: 30)

    // Queued behind the hop detach enqueued, so the fulfil observes it.
    let hopped = expectation(description: "detach hopped to the main queue")
    DispatchQueue.main.async { hopped.fulfill() }
    wait(for: [hopped], timeout: 5)
    XCTAssertEqual(try diagnostic("attachedChannels"), attached - 1)
  }

  func testDetachFromEngineNeverGoesThroughTheRegistrar() throws {
    XCTAssertEqual(registrar.messengerResolutions, 1, "register resolves the messenger once")
    XCTAssertEqual(registrar.fakeMessenger.sentChannels, [])

    plugin.detachFromEngine(for: registrar)

    XCTAssertEqual(
      registrar.messengerResolutions, 1,
      "inside dealloc the registrar's weak engine reads nil; detach must not resolve the messenger"
    )
    XCTAssertEqual(
      registrar.fakeMessenger.sentChannels, [],
      "detach has nothing to tell the engine; a send would only log a dead channel"
    )
  }
}

/// `FlutterViewController` answers scene disconnect and app termination with
/// `-[FlutterEngine destroyContext]`, which frees the engine's shell while
/// the engine object, the plugin and every player stay alive; the next
/// display-link tick or AVFoundation callback then dereferenced the null
/// shell inside `textureFrameAvailable:` (#9342). The plugin's only teardown
/// hook, `detachFromEngine`, had never run: Flutter delivers it solely to a
/// plugin that published itself.
///
/// These tests pin the contract on a fake engine: registration hooks the
/// callbacks that precede each teardown and publishes the plugin, and every
/// hook releases the engine's own players — nobody else's — without calling
/// back into the engine.
final class DivineVideoPlayerEngineTeardownTests: XCTestCase {
  /// Far above any id the host app's Dart side hands out, so a test player
  /// never displaces one of the host's in the process-wide registry.
  private static let playerIdBase = Int.max - 100

  private var registrar: FakePluginRegistrar!
  private var plugin: DivineVideoPlayerPlugin!
  /// Held for the test's lifetime so the plugin sees the same controller
  /// on every call; released (and its dealloc simulated) explicitly.
  private var viewController: UIViewController!

  override func setUpWithError() throws {
    try super.setUpWithError()
    viewController = UIViewController()
    registrar = FakePluginRegistrar()
    registrar.viewController = viewController
    DivineVideoPlayerPlugin.register(with: registrar)
    plugin = try XCTUnwrap(
      registrar.published as? DivineVideoPlayerPlugin,
      "register must publish the plugin: Flutter delivers detachFromEngine to published plugins only"
    )
  }

  override func tearDown() {
    // Idempotent; releases whatever a failing test left behind.
    plugin?.detachFromEngine(for: registrar)
    plugin = nil
    registrar = nil
    viewController = nil
    super.tearDown()
  }

  /// A second engine that renders into its own controller.
  private func makeRenderingPlugin() throws -> (FakePluginRegistrar, DivineVideoPlayerPlugin) {
    let otherRegistrar = FakePluginRegistrar()
    otherRegistrar.viewController = UIViewController()
    DivineVideoPlayerPlugin.register(with: otherRegistrar)
    let otherPlugin = try XCTUnwrap(otherRegistrar.published as? DivineVideoPlayerPlugin)
    return (otherRegistrar, otherPlugin)
  }

  private func createTexturePlayer(
    _ plugin: DivineVideoPlayerPlugin,
    id: Int
  ) throws -> Int64 {
    var textureId: Int64?
    plugin.handle(
      FlutterMethodCall(
        methodName: "create",
        arguments: ["id": id, "useTexture": true]
      )
    ) { result in
      textureId = (result as? [String: Any])?["textureId"] as? Int64
    }
    return try XCTUnwrap(textureId, "create must answer synchronously with a texture id")
  }

  /// Process-wide count; the host app's own players are in it too, so
  /// tests compare deltas rather than absolute values.
  private func registeredPlayers(_ plugin: DivineVideoPlayerPlugin) throws -> Int {
    var count: Int?
    plugin.handle(FlutterMethodCall(methodName: "getDiagnostics", arguments: nil)) { result in
      count = (result as? [String: Any])?["registeredPlayers"] as? Int
    }
    return try XCTUnwrap(count)
  }

  func testRegisterHooksEveryCallbackThatPrecedesShellTeardown() {
    XCTAssertTrue(
      registrar.sceneDelegates.contains { $0 === plugin },
      "scene disconnect destroys the shell; the plugin must hear it first"
    )
    XCTAssertTrue(
      registrar.applicationDelegates.contains { $0 === plugin },
      "app termination destroys the shell; the plugin must hear it first"
    )
  }

  /// Flutter delivers both teardown hooks through `respondsToSelector:`
  /// — `FlutterPluginAppLifeCycleDelegate` for the app hook and
  /// `FlutterSceneLifeCycle` for the scene one — because each is an
  /// `@optional` protocol requirement. The tests below call them as
  /// direct Swift methods, which passes whether or not the Objective-C
  /// selector exists. Moving either into an extension that does not
  /// restate the conformance would drop the selector, both hooks would
  /// silently never fire, and #9342 would return with every other test
  /// still green. Looked up by name so a lost selector fails here
  /// instead of failing to compile.
  func testTeardownHooksAreReachableThroughObjectiveCDispatch() {
    XCTAssertTrue(
      plugin.responds(to: NSSelectorFromString("applicationWillTerminate:")),
      "the engine dispatches applicationWillTerminate: via respondsToSelector:"
    )
    XCTAssertTrue(
      plugin.responds(to: NSSelectorFromString("sceneDidDisconnect:")),
      "the engine dispatches sceneDidDisconnect: via respondsToSelector:"
    )
  }

  func testWillTerminateReleasesPlayersWithoutTouchingTheEngine() throws {
    let before = try registeredPlayers(plugin)
    let textureId = try createTexturePlayer(plugin, id: Self.playerIdBase)
    XCTAssertEqual(registrar.fakeTextures.registered, [textureId])
    XCTAssertEqual(try registeredPlayers(plugin), before + 1)

    plugin.applicationWillTerminate(UIApplication.shared)

    XCTAssertEqual(try registeredPlayers(plugin), before)
    XCTAssertEqual(
      registrar.fakeTextures.unregistered, [],
      "unregisterTexture dereferences the shell like textureFrameAvailable; teardown must not call it"
    )
  }

  func testSceneDisconnectReleasesPlayersWithoutTouchingTheEngine() throws {
    let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first)
    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 1)

    plugin.sceneDidDisconnect(scene)

    XCTAssertEqual(try registeredPlayers(plugin), before)
    XCTAssertEqual(registrar.fakeTextures.unregistered, [])
  }

  func testDetachFromEngineReleasesPlayersWithoutTouchingTheEngine() throws {
    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 2)

    plugin.detachFromEngine(for: registrar)

    XCTAssertEqual(try registeredPlayers(plugin), before)
    XCTAssertEqual(registrar.fakeTextures.unregistered, [])
  }

  /// `FlutterViewController` posts this at the top of its `dealloc`, and
  /// the engine's own observer answers it with `destroyContext`. It is the
  /// one shell teardown with no delegate callback ahead of it, and the
  /// engine dealloc that would otherwise back it up can be held off
  /// indefinitely by anything in the app that strongly holds the engine.
  /// Every weak reference to the controller already reads nil
  /// inside its dealloc, so the plugin must match the notification's object
  /// against an identity it captured earlier.
  func testViewControllerDeallocReleasesPlayersWithoutTouchingTheEngine() throws {
    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 8)

    NotificationCenter.default.post(
      name: Notification.Name("FlutterViewControllerWillDealloc"),
      object: viewController
    )

    XCTAssertEqual(try registeredPlayers(plugin), before)
    XCTAssertEqual(registrar.fakeTextures.unregistered, [])
  }

  func testAnotherControllersDeallocLeavesPlayersAlone() throws {
    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 9)

    NotificationCenter.default.post(
      name: Notification.Name("FlutterViewControllerWillDealloc"),
      object: UIViewController()
    )

    XCTAssertEqual(
      try registeredPlayers(plugin), before + 1,
      "a controller this engine does not render into takes no shell with it"
    )
  }

  /// The engine registers every plugin instance with the single scene and
  /// the shared app delegate, so a headless engine — the notification
  /// isolate's — receives both callbacks although no controller destroys
  /// its shell. Tearing it down would strand players it creates later and
  /// skip `unregisterTexture` against a registry that is still alive.
  func testHeadlessEngineIsNotTornDownBySceneOrApplicationEvents() throws {
    let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.first)
    let headlessRegistrar = FakePluginRegistrar()
    DivineVideoPlayerPlugin.register(with: headlessRegistrar)
    let headlessPlugin = try XCTUnwrap(headlessRegistrar.published as? DivineVideoPlayerPlugin)
    defer { headlessPlugin.detachFromEngine(for: headlessRegistrar) }
    let before = try registeredPlayers(plugin)
    let id = Self.playerIdBase + 10
    let textureId = try createTexturePlayer(headlessPlugin, id: id)

    headlessPlugin.sceneDidDisconnect(scene)
    headlessPlugin.applicationWillTerminate(UIApplication.shared)

    XCTAssertEqual(try registeredPlayers(plugin), before + 1, "its shell is alive; nothing to tear down")

    headlessPlugin.handle(FlutterMethodCall(methodName: "dispose", arguments: ["id": id])) { _ in }
    XCTAssertEqual(
      headlessRegistrar.fakeTextures.unregistered, [textureId],
      "a live engine still gets its texture back"
    )
  }

  /// The teardown is one-way — its observers are gone and it never runs
  /// again — so a player created afterwards would be exactly the zombie it
  /// exists to prevent.
  func testCreateIsRefusedAfterTeardown() throws {
    plugin.applicationWillTerminate(UIApplication.shared)

    var error: FlutterError?
    plugin.handle(
      FlutterMethodCall(
        methodName: "create",
        arguments: ["id": Self.playerIdBase + 12, "useTexture": true]
      )
    ) { result in
      error = result as? FlutterError
    }

    XCTAssertEqual(error?.code, "ENGINE_TORN_DOWN")
    XCTAssertEqual(registrar.fakeTextures.registered, [], "no texture may be registered on a shell that is going")
  }

  func testDartDisposeStillUnregistersTheTexture() throws {
    let id = Self.playerIdBase + 3
    let textureId = try createTexturePlayer(plugin, id: id)

    plugin.handle(FlutterMethodCall(methodName: "dispose", arguments: ["id": id])) { _ in }

    XCTAssertEqual(
      registrar.fakeTextures.unregistered, [textureId],
      "a live engine still gets its texture back"
    )
  }

  func testTeardownLeavesAnotherEnginesPlayersAlone() throws {
    let (otherRegistrar, otherPlugin) = try makeRenderingPlugin()
    defer { otherPlugin.detachFromEngine(for: otherRegistrar) }

    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 4)
    _ = try createTexturePlayer(otherPlugin, id: Self.playerIdBase + 5)
    XCTAssertEqual(try registeredPlayers(plugin), before + 2)

    otherPlugin.applicationWillTerminate(UIApplication.shared)

    XCTAssertEqual(
      try registeredPlayers(plugin), before + 1,
      "the registry is process-wide; a torn-down engine releases only its own players"
    )
    XCTAssertEqual(registrar.fakeTextures.unregistered, [])
  }

  func testDartDisposeAllReleasesOnlyTheCallingEnginesPlayers() throws {
    let (otherRegistrar, otherPlugin) = try makeRenderingPlugin()
    defer { otherPlugin.detachFromEngine(for: otherRegistrar) }

    let before = try registeredPlayers(plugin)
    _ = try createTexturePlayer(plugin, id: Self.playerIdBase + 6)
    let otherTextureId = try createTexturePlayer(otherPlugin, id: Self.playerIdBase + 7)

    otherPlugin.handle(FlutterMethodCall(methodName: "disposeAll", arguments: nil)) { _ in }

    XCTAssertEqual(try registeredPlayers(plugin), before + 1)
    XCTAssertEqual(otherRegistrar.fakeTextures.unregistered, [otherTextureId])
    XCTAssertEqual(registrar.fakeTextures.unregistered, [])
  }
}

/// An HLS stream served from this device whose playlist loads and whose media
/// is missing. Requests for the media wait until [failMedia], so a test can
/// get ready for the failure. With [holdsPlaylist] the playlist waits too, so
/// the stream stays in preparation.
private final class StreamWithoutMedia {
  private static let playlist = """
    #EXTM3U
    #EXT-X-TARGETDURATION:2
    #EXT-X-PLAYLIST-TYPE:VOD
    #EXTINF:2,
    media.ts
    #EXT-X-ENDLIST

    """

  private(set) var url = ""
  private let listener: NWListener
  private let queue = DispatchQueue(label: "StreamWithoutMedia")
  private let holdsPlaylist: Bool
  private var mediaFails = false
  private var waiting: [NWConnection] = []

  init(holdsPlaylist: Bool = false) throws {
    self.holdsPlaylist = holdsPlaylist
    let parameters = NWParameters.tcp
    parameters.requiredLocalEndpoint = .hostPort(host: "127.0.0.1", port: .any)
    listener = try NWListener(using: parameters)
    let ready = DispatchSemaphore(value: 0)
    listener.stateUpdateHandler = { if case .ready = $0 { ready.signal() } }
    listener.newConnectionHandler = { [weak self] in self?.serve($0) }
    listener.start(queue: queue)
    XCTAssertEqual(ready.wait(timeout: .now() + 60), .success, "the stream must be served")
    url = "http://127.0.0.1:\(try XCTUnwrap(listener.port).rawValue)/clip.m3u8"
  }

  func failMedia() {
    queue.async { [self] in
      mediaFails = true
      waiting.forEach { answer($0, "404 Not Found") }
      waiting = []
    }
  }

  /// Keeps requests for the media waiting again.
  func holdMedia() {
    queue.async { [self] in mediaFails = false }
  }

  func stop() {
    listener.cancel()
    queue.async { [self] in waiting.forEach { $0.cancel() } }
  }

  private func serve(_ connection: NWConnection) {
    connection.start(queue: queue)
    connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) {
      [weak self] data, _, _, _ in
      guard let self else { return }
      let request = String(decoding: data ?? Data(), as: UTF8.self)
      if request.hasPrefix("GET /clip.m3u8 "), !holdsPlaylist {
        answer(connection, "200 OK", Self.playlist)
      } else if mediaFails {
        answer(connection, "404 Not Found")
      } else {
        waiting.append(connection)
      }
    }
  }

  private func answer(_ connection: NWConnection, _ status: String, _ body: String = "") {
    let response = "HTTP/1.1 \(status)\r\nContent-Type: application/vnd.apple.mpegurl\r\n"
      + "Content-Length: \(body.utf8.count)\r\nConnection: close\r\n\r\n\(body)"
    connection.send(content: Data(response.utf8), completion: .contentProcessed { _ in
      connection.cancel()
    })
  }
}

/// A non-looping player that has played to its end has to come back from a
/// seek the way the Android one does. The editor's detached clips are exactly
/// such players, driven by seeks: on iOS they froze once they had run out,
/// because the queue player dropped the finished item and every later seek
/// failed.
final class DivineVideoPlayerPlaybackEndTests: XCTestCase {
  private static let playerId = Int.max - 50
  private static let channel = "divine_video_player/player_\(playerId)"
  private static let codec = FlutterStandardMethodCodec.sharedInstance()
  /// How long a wait may watch for what it waits for. `pollUntil` counts only
  /// the time the main thread was free to look; the seek answers, which
  /// XCTest waits for, count wall-clock time.
  private static let mediaTimeout: TimeInterval = 60
  /// How long one wait puts up with the main thread being held elsewhere,
  /// about three times the longest hold seen on CI (see `setUpWithError`).
  private static let heldMainThreadAllowance: TimeInterval = 300
  /// How long each poll runs the main run loop.
  private static let pollInterval: TimeInterval = 0.05
  /// A poll that returns later than this past its slice spent the extra time
  /// with the main thread held elsewhere.
  private static let heldPollThreshold: TimeInterval = 1

  private var registrar: FakePluginRegistrar!
  private var plugin: DivineVideoPlayerPlugin!
  private var clipURL: URL!

  /// Loads the 1 s clip, paused, as every test starts.
  ///
  /// On a starved CI simulator AVFoundation has stalled for up to 99 s while
  /// preparing this load, in building the clip's decoder, a step that takes
  /// about 1 ms otherwise. Until it finishes the item is not ready and the
  /// player reports `buffering`. The main thread is held for the whole stall,
  /// so the test can neither look nor give up meanwhile: a deadline that
  /// passes during it is only noticed when it ends, and every such failure so
  /// far threw within half a second of that, with the item turning ready.
  ///
  /// Re-sending `setClips` would not help. It could only go out once the
  /// stall is over, when the first load is about to finish, and its new item
  /// needs a decoder of its own. Preparing the asset beforehand would not
  /// either: loading it is not the step that stalls.
  ///
  /// So a wait counts only the time it could watch, and charges the time the
  /// main thread was held to a separate allowance (`pollUntil`). Neither
  /// hides a broken load: one the player reports as failed throws at once
  /// (`waitForLoad`), and one that never turns ready still runs out of
  /// watched time.
  override func setUpWithError() throws {
    try super.setUpWithError()
    registrar = FakePluginRegistrar()
    registrar.viewController = UIViewController()
    DivineVideoPlayerPlugin.register(with: registrar)
    plugin = try XCTUnwrap(registrar.published as? DivineVideoPlayerPlugin)
    plugin.handle(
      FlutterMethodCall(
        methodName: "create",
        arguments: ["id": Self.playerId, "useTexture": true]
      )
    ) { _ in }
    _ = try invoke("listen", on: "\(Self.channel)/events")

    clipURL = FileManager.default.temporaryDirectory
      .appendingPathComponent("playback_end_\(UUID().uuidString).mp4")
    let clip = try XCTUnwrap(
      Data(base64Encoded: Self.clipBase64, options: .ignoreUnknownCharacters)
    )
    try clip.write(to: clipURL)
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    try waitForLoad("the clip loads")
  }

  override func tearDown() {
    plugin?.handle(
      FlutterMethodCall(methodName: "dispose", arguments: ["id": Self.playerId])
    ) { _ in }
    plugin?.detachFromEngine(for: registrar)
    if let clipURL { try? FileManager.default.removeItem(at: clipURL) }
    plugin = nil
    registrar = nil
    super.tearDown()
  }

  func testPausedLoadStillDeliversFirstVideoFrame() throws {
    try waitForState("the paused clip has a renderable frame") {
      $0["status"] as? String == "paused" && $0["isFirstFrameRendered"] as? Bool == true
    }
    XCTAssertFalse(registrar.fakeTextures.frames.isEmpty)
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    XCTAssertEqual(try XCTUnwrap(instance.getPlayer()).rate, 0)
  }

  func testPausedReloadOnlyReportsWhereItSettles() throws {
    let reportsBeforeReload = registrar.fakeMessenger.sentMessages.count
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    // Until its seek lands the new item reads zero, and priming its paused
    // frame then steps it a frame on and back. The time observer reports
    // each step as it lands.
    try waitForState("the reloaded clip has a renderable frame") {
      $0["isFirstFrameRendered"] as? Bool == true
    }
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let settled = try XCTUnwrap(latestState())
    XCTAssertEqual(settled["status"] as? String, "paused")
    let settledPosition = try XCTUnwrap(settled["positionMs"] as? Int)
    // The pin is the start the load seeks to: the leading-black-frame skip
    // (1/30 s) for this untrimmed clip. Without this the test only proves the
    // reports are steady, and a pin of any value would pass.
    XCTAssertEqual(settledPosition, 33, "a no-start load reports the start it seeks to")
    let positions = states(since: reportsBeforeReload).compactMap { $0["positionMs"] as? Int }
    XCTAssertEqual(
      positions.filter { $0 != settledPosition }, [],
      "a paused reload must not report the positions it passes through"
    )
  }

  func testPrerollCompletingAfterPlayDoesNotPausePlayback() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let item = try XCTUnwrap(player.currentItem)
    _ = try invoke("play")
    XCTAssertGreaterThan(player.rate, 0)

    // Complete a paused-frame request after a newer play command, without
    // relying on decoder scheduling to happen to produce the race.
    instance.finishPausedPreroll(player, item: item, at: .zero)

    XCTAssertGreaterThan(player.rate, 0, "a stale paused-frame completion must not pause playback")
    try waitForState("the clip still plays to its end") { $0["status"] as? String == "completed" }
  }

  func testSeekFromTheEndPlaysOnWhilePlaybackIsRequested() throws {
    _ = try invoke("play")
    try waitForState("the clip plays to its end") { $0["status"] as? String == "completed" }
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    let reportsBeforeSeek = registrar.fakeMessenger.sentMessages.count
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "seek answered")
    var rateWhenAnswered: Float = 0
    let seekSent = Date()
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in
      // Answered from the seek's completion, right after it resumes.
      rateWhenAnswered = player.rate
      sought.fulfill()
    }
    wait(for: [sought], timeout: Self.mediaTimeout)
    XCTAssertGreaterThan(rateWhenAnswered, 0, "the seek must resume playback")

    // A fresh end proves the clock ran; sampling a 1 s clip mid-play misses
    // on a starved runner.
    try waitForState("the clip plays to its end again", since: reportsBeforeSeek) {
      $0["status"] as? String == "completed"
    }
    // Playing the whole second again takes at least that long however
    // starved the runner is; an end reached from near the end would not.
    XCTAssertGreaterThan(
      Date().timeIntervalSince(seekSent), 0.8, "the seek must start the clip over"
    )
  }

  func testSeekFromTheEndStaysPausedOnceItWasPaused() throws {
    _ = try invoke("play")
    try waitForState("the clip plays to its end") { $0["status"] as? String == "completed" }
    _ = try invoke("pause")

    _ = try invoke("seekTo", ["positionMs": 0])

    try waitForState("the seek leaves the end, paused") { $0["status"] as? String == "paused" }
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "paused")
    XCTAssertEqual(state["positionMs"] as? Int, 0, "a paused seek must not start playback")
  }

  func testPauseDuringSeekFromTheEndPreventsResume() throws {
    _ = try invoke("play")
    try waitForState("the clip plays to its end") { $0["status"] as? String == "completed" }

    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "seek answered")
    var seekAnswered = false
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in
      seekAnswered = true
      sought.fulfill()
    }
    XCTAssertFalse(seekAnswered, "pause must precede seek completion")
    // Deliver pause before allowing the asynchronous seek completion to run.
    _ = try invoke("pause")
    wait(for: [sought], timeout: Self.mediaTimeout)

    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "paused")
    XCTAssertEqual(state["positionMs"] as? Int, 0, "a late seek must not override pause")
  }

  func testConsecutiveSeeksFromTheEndPreservePlaybackIntent() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    let reportsBeforeSeeks = registrar.fakeMessenger.sentMessages.count
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let first = expectation(description: "first seek answered")
    let second = expectation(description: "second seek answered")
    var firstAnswered = false
    var rateWhenSecondAnswered: Float = 0
    let seeksSent = Date()
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in firstAnswered = true; first.fulfill() }
    XCTAssertFalse(firstAnswered, "the seeks must overlap")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 400]
    ))) { _ in
      rateWhenSecondAnswered = player.rate
      second.fulfill()
    }
    wait(for: [first, second], timeout: Self.mediaTimeout)
    // Playback only moves on from where the winning seek put it, so a starved
    // runner can push this later but never back below 400 ms.
    XCTAssertGreaterThanOrEqual(player.currentTime().seconds, 0.39, "the latest seek must win")
    XCTAssertGreaterThan(rateWhenSecondAnswered, 0, "the latest seek must resume playback")

    try waitForState("the clip plays to its end again", since: reportsBeforeSeeks) {
      $0["status"] as? String == "completed"
    }
    // The last 600 ms take at least that long to play however starved the
    // runner is; a seek landing past its target would end sooner.
    XCTAssertGreaterThan(
      Date().timeIntervalSince(seeksSent), 0.45, "playback must resume from 400 ms"
    )
  }

  func testStopDuringSeekFromTheEndKeepsMediaStopped() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "cancelled seek answered")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in sought.fulfill() }
    _ = try invoke("stop")
    wait(for: [sought], timeout: Self.mediaTimeout)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "idle")
    XCTAssertEqual(state["clipCount"] as? Int, 0)
    // A stopped player reports nothing more, so a resume the cancelled seek
    // left behind only shows once media is loaded again: it plays at once.
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    try waitForLoad("the next media loads paused")
  }

  func testReplacementDuringSeekFromTheEndStaysPaused() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "superseded seek answered")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in sought.fulfill() }
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    wait(for: [sought], timeout: Self.mediaTimeout)
    try waitForLoad("replacement loads paused")
    let loadedPosition = try XCTUnwrap(latestState()?["positionMs"] as? Int)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "paused")
    XCTAssertEqual(state["positionMs"] as? Int, loadedPosition)
  }

  func testSeekCompletingWhileInactiveDefersPlaybackUntilForeground() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "background seek answered")
    var seekAnswered = false
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in
      seekAnswered = true
      sought.fulfill()
    }
    XCTAssertFalse(seekAnswered, "the seek must complete after the app resigns active")
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    wait(for: [sought], timeout: Self.mediaTimeout)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    // Dart hears nothing while inactive, so ask the player itself.
    XCTAssertEqual(player.rate, 0, "the seek must not play while inactive")
    XCTAssertLessThan(player.currentTime().seconds, 0.1, "the seek must land and stay at the start")

    // Becoming active resumes inside the post and reports at once. That
    // report's position is read after play() and may already be a few ms in.
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    XCTAssertEqual(
      latestState()?["status"] as? String, "playing", "the deferred seek must resume in foreground"
    )
    // A fresh end proves the clock ran; sampling a 1 s clip mid-play misses
    // on a starved runner.
    try waitForState("the resumed clip plays to its end") {
      $0["status"] as? String == "completed"
    }
  }

  func testPauseWhileInactiveCancelsDeferredSeekResume() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    _ = try invoke("seekTo", ["positionMs": 0])
    _ = try invoke("pause")
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "paused")
    XCTAssertEqual(state["positionMs"] as? Int, 0)
  }

  func testStopWhileInactiveCancelsDeferredSeekResume() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    _ = try invoke("seekTo", ["positionMs": 0])
    _ = try invoke("stop")
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(state["status"] as? String, "idle", "a stopped player must stay stopped")
    // A resume that outlived stop only shows once media is loaded again: it plays at once.
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    try waitForLoad("the next media loads paused")
  }

  func testReplacementWhileInactiveCancelsDeferredSeekResume() throws {
    _ = try invoke("play")
    try waitForState("the clip ends") { $0["status"] as? String == "completed" }
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    _ = try invoke("seekTo", ["positionMs": 0])
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    let state = try XCTUnwrap(latestState())
    XCTAssertEqual(
      state["status"] as? String, "paused", "the replacement must not inherit the deferred resume"
    )
  }

  func testOrdinaryBackgroundPausePreservesExistingForegroundResume() throws {
    _ = try invoke("play")
    try waitForState("the clip is playing") { $0["status"] as? String == "playing" }
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    // Dart's lifecycle pause must not cancel the existing native resume policy.
    _ = try invoke("pause")
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    try waitForState("ordinary playback resumes in foreground") {
      $0["status"] as? String == "playing"
    }
  }

  func testLoopingChangeKeepsAPlayingClipPlaying() throws {
    try playLooping()
    let reportsBeforeChange = registrar.fakeMessenger.sentMessages.count

    _ = try invoke("setLooping", ["looping": false])

    // No longer looping, the clip plays on to its end.
    try waitForState("the clip plays on to its end", since: reportsBeforeChange) {
      $0["status"] as? String == "completed"
    }
  }

  func testLoopingRebuildWaitsForSeekBeforePlayingReplacement() throws {
    let player = try playLooping()
    var replacementRates: [Float] = []
    let observation = player.observe(\.currentItem, options: [.prior, .new]) { player, _ in
      replacementRates.append(player.rate)
    }

    _ = try invoke("setLooping", ["looping": false])
    observation.invalidate()

    // A replacement inherits the player's rate. It must not run from its
    // own start and finish while the seek back to the old position waits.
    XCTAssertFalse(replacementRates.isEmpty, "the rebuild must replace the queue")
    XCTAssertEqual(
      replacementRates.filter { $0 != 0 }, [],
      "the replacement must stay paused until its restoration seek lands"
    )
    try waitForState("the restored clip plays on to its end") {
      $0["status"] as? String == "completed"
    }
  }

  func testConsecutiveLoopingRebuildsPreservePlaybackIntent() throws {
    try playLooping()
    let reportsBeforeRebuilds = registrar.fakeMessenger.sentMessages.count

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("setLooping", ["looping": false])

    try waitForState("the latest rebuild plays on to its end", since: reportsBeforeRebuilds) {
      $0["status"] as? String == "completed"
    }
  }

  func testLoopingRebuildFollowedBySeekKeepsPlaying() throws {
    try playLooping()
    let reportsBeforeSeek = registrar.fakeMessenger.sentMessages.count

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("seekTo", ["positionMs": 400])

    try waitForState("the resynchronized clip plays on to its end", since: reportsBeforeSeek) {
      $0["status"] as? String == "completed"
    }
  }

  func testLoopingRebuildWhileInactivePreservesForegroundResume() throws {
    let player = try playLooping()
    _ = try invoke("setLooping", ["looping": false])
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    // Complete a resynchronization seek while inactive, as detached clips
    // send, before returning to the foreground.
    _ = try invoke("seekTo", ["positionMs": 400])
    XCTAssertEqual(player.rate, 0, "the rebuilding player must stay paused while inactive")

    let reportsBeforeForeground = registrar.fakeMessenger.sentMessages.count
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

    try waitForState("the rebuild resumes and plays to its end", since: reportsBeforeForeground) {
      $0["status"] as? String == "completed"
    }
  }

  func testPlayDuringLoopingRebuildWaitsForRestoration() throws {
    let player = try playLooping()
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("play")

    XCTAssertEqual(player.rate, 0, "play must wait for the pending restoration seek")
    try waitForState("explicit play resumes after restoration") {
      $0["status"] as? String == "completed"
    }
  }

  func testPlaybackSpeedDuringLoopingRebuildWaitsForRestoration() throws {
    let player = try playLooping()
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("setPlaybackSpeed", ["speed": 2.0])

    XCTAssertEqual(player.rate, 0, "a speed change must not start the replacement before seeking")
    try waitForState("the restored clip plays at the new speed") {
      $0["status"] as? String == "completed"
    }
  }

  func testImmediateForegroundDuringLoopingRebuildWaitsForRestoration() throws {
    let player = try playLooping()
    _ = try invoke("setLooping", ["looping": false])
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

    XCTAssertEqual(player.rate, 0, "foreground must wait for the pending restoration seek")
    try waitForState("foreground resumes after restoration") {
      $0["status"] as? String == "completed"
    }
  }

  func testConsecutiveLoopingRebuildsRestoreTheOriginalPlayhead() throws {
    let player = try playLooping()
    try pollUntil("the original clip moves away from its start") {
      let position = player.currentTime().seconds
      return position > 0.35 && position < 0.65
    }
    let originalPosition = player.currentTime().seconds
    let resumed = expectation(description: "latest rebuild resumes")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("setLooping", ["looping": false])
    wait(for: [resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(
      try XCTUnwrap(resumedPosition), originalPosition - 0.01,
      "the second rebuild must retain the original playhead, not the replacement's start"
    )
  }

  func testNewerSeekOwnsLoopingRebuildResume() throws {
    let player = try playLooping()
    let resumed = expectation(description: "latest seek resumes")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("seekTo", ["positionMs": 700])
    wait(for: [resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(
      try XCTUnwrap(resumedPosition), 0.69,
      "a superseded rebuild completion must not resume before the winning seek"
    )
  }

  func testPlayCanResumeAPausedLoopingRebuild() throws {
    let player = try playLooping()
    _ = try invoke("pause")
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("play")

    XCTAssertEqual(player.rate, 0, "play still waits for the paused rebuild's seek")
    try waitForState("a new play request resumes the paused rebuild") {
      $0["status"] as? String == "completed"
    }
  }

  func testPositiveSpeedCanResumeAPausedLoopingRebuild() throws {
    let player = try playLooping()
    _ = try invoke("pause")
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("setPlaybackSpeed", ["speed": 2.0])

    XCTAssertEqual(player.rate, 0, "speed still waits for the paused rebuild's seek")
    try waitForState("a positive speed request resumes the paused rebuild") {
      $0["status"] as? String == "completed"
    }
  }

  func testJumpSupersedingALoopingRebuildRetainsPlaybackIntent() throws {
    let player = try playLooping()
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let jumped = expectation(description: "the winning jump is answered")
    var rateWhenAnswered: Float = 0

    _ = try invoke("setLooping", ["looping": false])
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "jumpToClip", arguments: ["index": 0]
    ))) { _ in
      rateWhenAnswered = player.rate
      jumped.fulfill()
    }
    wait(for: [jumped], timeout: Self.mediaTimeout)

    XCTAssertGreaterThan(rateWhenAnswered, 0, "the winning jump must consume the pending resume")
    try waitForState("playback continues after the winning jump") {
      $0["status"] as? String == "completed"
    }
  }

  func testRebuildAfterANewerSeekRetainsTheNewTarget() throws {
    let player = try playLooping()
    let resumed = expectation(description: "last rebuild resumes at the newer target")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "superseded user seek is answered")

    _ = try invoke("setLooping", ["looping": false])
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 700]
    ))) { _ in sought.fulfill() }
    _ = try invoke("setLooping", ["looping": false])
    wait(for: [sought, resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(
      try XCTUnwrap(resumedPosition), 0.69,
      "a later rebuild must carry the newer seek target, not the abandoned original target"
    )
  }

  func testFrameRecoveryDuringLoopingRebuildRetainsPlaybackIntent() throws {
    let player = try playLooping()
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)
    _ = try invoke("setLooping", ["looping": false])
    // A recovery callback for another position must not cancel the pending
    // looping restoration or drop its playback intent.
    recover(CMTime(seconds: 0.4, preferredTimescale: 600))

    try waitForState("frame recovery retains the rebuilding player's resume") {
      $0["status"] as? String == "completed"
    }
    XCTAssertEqual(player.rate, 0, "the non-looping clip ends normally")
  }

  func testCancelledLoopingRebuildSeekDoesNotStrandPlayback() throws {
    let player = try playLooping()
    _ = try invoke("setLooping", ["looping": false])
    let item = try XCTUnwrap(player.currentItem)
    item.cancelPendingSeeks()
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    try waitForPendingSeekToFinish(instance)

    _ = try invoke("play")
    XCTAssertGreaterThan(
      player.rate, 0,
      "an interrupted restoration seek must release the playback gate"
    )
    try waitForState("explicit play after a cancelled rebuild plays to its end") {
      $0["status"] as? String == "completed"
    }
  }

  func testCancelledSeekFromTheEndDoesNotAutoPlayLaterSeek() throws {
    _ = try invoke("play")
    try waitForState("the clip plays to its end") { $0["status"] as? String == "completed" }
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let item = try XCTUnwrap(player.currentItem)
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let cancelled = expectation(description: "abandoned seek from the end is answered")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 0]
    ))) { _ in cancelled.fulfill() }
    item.cancelPendingSeeks()
    wait(for: [cancelled], timeout: Self.mediaTimeout)
    try waitForPendingSeekToFinish(instance)
    XCTAssertEqual(player.rate, 0)

    _ = try invoke("seekTo", ["positionMs": 300])
    let output = try XCTUnwrap(instance.textureOutput)
    try pollUntil("the later paused seek delivers its frame") {
      output.shownFrameTime.isNumeric && abs(output.shownFrameTime.seconds - 0.3) < 0.04
    }
    XCTAssertEqual(
      player.rate, 0,
      "an abandoned seek from the end must not auto-play a later paused seek"
    )
  }

  func testEnablingLoopingRestoresAPlayingClip() throws {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    _ = try invoke("play")
    try pollUntil("the non-looping clip moves away from its start") {
      let position = player.currentTime().seconds
      return position > 0.2 && position < 0.7
    }
    let originalPosition = player.currentTime().seconds
    let resumed = expectation(description: "the looping queue resumes")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }

    _ = try invoke("setLooping", ["looping": true])
    wait(for: [resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(try XCTUnwrap(resumedPosition), originalPosition - 0.01)
  }

  func testNewLoadRetiresAnOldMediaLoopingRestoration() throws {
    let player = try playLooping()
    try pollUntil("the outgoing clip moves away from its start") {
      let position = player.currentTime().seconds
      return position > 0.35 && position < 0.65
    }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let loaded = expectation(description: "the new media is installed")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips",
      arguments: ["clips": [["uri": clipURL.path, "startMs": 0]], "startPositionMs": 700]
    ))) { _ in loaded.fulfill() }
    _ = try invoke("setLooping", ["looping": false])
    let outgoingItem = try XCTUnwrap(player.currentItem)
    // Cancelling the outgoing seek keeps the old item from resuming before
    // `setClips` finishes preparing, while install-time invalidation also
    // retires any still-live outgoing gate when replacement arrives first.
    outgoingItem.cancelPendingSeeks()
    wait(for: [loaded], timeout: Self.mediaTimeout)
    XCTAssertFalse(player.currentItem === outgoingItem)

    _ = try invoke("play")

    XCTAssertGreaterThan(player.rate, 0, "an old media gate must not hold the incoming media")
    XCTAssertGreaterThanOrEqual(player.currentTime().seconds, 0.69)
  }

  func testStaleFrameRecoveryCannotConsumeANewerOrdinarySeek() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)
    _ = try invoke("play")
    try waitForState("the clip reaches its end") { $0["status"] as? String == "completed" }
    let resumed = expectation(description: "the current seek resumes")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "the current seek is answered")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 700]
    ))) { _ in sought.fulfill() }
    recover(.zero)
    wait(for: [sought, resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(
      try XCTUnwrap(resumedPosition), 0.69,
      "an obsolete recovery must not redirect and resume the current ordinary seek"
    )
  }

  func testMatchingFrameRecoveryKeepsOrdinarySeekPlaybackIntent() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)
    _ = try invoke("play")
    try waitForState("the clip reaches its end") { $0["status"] as? String == "completed" }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "the retried seek is answered")
    let reportsBeforeSeek = registrar.fakeMessenger.sentMessages.count
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 700]
    ))) { _ in sought.fulfill() }
    recover(CMTime(value: 700, timescale: 1000))
    wait(for: [sought], timeout: Self.mediaTimeout)
    try waitForState("a current-position recovery still plays to the end", since: reportsBeforeSeek) {
      $0["status"] as? String == "completed"
    }
    XCTAssertEqual(player.rate, 0)
  }

  func testMatchingFrameRecoveryKeepsLoopingRestorationIntent() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)
    _ = try invoke("seekTo", ["positionMs": 400])
    let target = player.currentTime()
    _ = try invoke("setLooping", ["looping": false])
    recover(target)
    _ = try invoke("play")

    XCTAssertEqual(player.rate, 0, "a matching retry still owns the deferred play")
    try waitForState("the matching restoration retry plays to the end") {
      $0["status"] as? String == "completed"
    }
  }

  func testLoopingRestorationPausesOverlayTransportAndSpeed() throws {
    let audioURL = try makeSilentOverlay()
    defer {
      _ = try? invoke("removeAllAudioTracks")
      try? FileManager.default.removeItem(at: audioURL)
    }
    _ = try invoke("setAudioTracks", ["tracks": [["uri": audioURL.path]]])
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let manager = try XCTUnwrap(
      Mirror(reflecting: instance).descendant("audioOverlayManager") as? AudioOverlayManager
    )
    let tracks = try XCTUnwrap(
      Mirror(reflecting: manager).descendant("tracks") as? [AudioOverlayTrack]
    )
    let track = try XCTUnwrap(tracks.first)
    // Its two players take turns, as it sounds on through the loop.
    func overlayRate() -> Float { track.entries.map(\.player.rate).max() ?? 0 }
    let video = try playLooping()
    try pollUntil("the real audio overlay clock is playing") {
      track.entries.contains { $0.player.rate > 0 && $0.player.currentTime().seconds > 0.02 }
    }

    _ = try invoke("setLooping", ["looping": false])
    XCTAssertEqual(overlayRate(), 0, "the overlay must pause with the rebuilding picture")
    _ = try invoke("setPlaybackSpeed", ["speed": 2.0])
    XCTAssertEqual(overlayRate(), 0, "a pending speed change must not restart the overlay")
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "the winning seek answers after restoring transport")
    var videoRateWhenAnswered: Float = 0
    var overlayRateWhenAnswered: Float = 0
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 400]
    ))) { _ in
      videoRateWhenAnswered = video.rate
      overlayRateWhenAnswered = overlayRate()
      sought.fulfill()
    }
    wait(for: [sought], timeout: Self.mediaTimeout)
    XCTAssertGreaterThan(videoRateWhenAnswered, 0)
    XCTAssertGreaterThan(
      overlayRateWhenAnswered, 0, "the winning seek must resync/reactivate the audio transport"
    )
  }

  func testLoopingRebuildRetainsAnOrdinarySeeksEndResumeIntent() throws {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    _ = try invoke("play")
    try waitForState("the clip reaches its end") { $0["status"] as? String == "completed" }
    let resumed = expectation(description: "the rebuild retains the ordinary seek's resume")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "the superseded ordinary seek is answered")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 700]
    ))) { _ in sought.fulfill() }
    _ = try invoke("setLooping", ["looping": false])
    wait(for: [sought, resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(try XCTUnwrap(resumedPosition), 0.69)
  }

  func testOlderPausedFrameCompletionCannotStrandANewerRestoration() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    _ = try invoke("seekTo", ["positionMs": 400])
    let item = try XCTUnwrap(player.currentItem)
    let oldFrameTime = player.currentTime()
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let sought = expectation(description: "the newer seek is answered")
    let resumed = expectation(description: "the newer restoration resumes")
    var resumedPosition: Double?
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      guard player.rate > 0, resumedPosition == nil else { return }
      resumedPosition = player.currentTime().seconds
      resumed.fulfill()
    }
    defer { observation.invalidate() }

    _ = try invoke("setLooping", ["looping": false])
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "seekTo", arguments: ["positionMs": 700]
    ))) { _ in sought.fulfill() }
    _ = try invoke("play")
    // The existing paused-frame callback must not step a newer seek out
    // from under its owner just because restoration intentionally pauses it.
    instance.finishPausedPreroll(player, item: item, at: oldFrameTime)
    wait(for: [sought, resumed], timeout: Self.mediaTimeout)

    XCTAssertGreaterThanOrEqual(try XCTUnwrap(resumedPosition), 0.59)
  }

  func testNewLoadDropsTheOutgoingLoopResume() throws {
    let player = try playLooping()
    try pollUntil("the outgoing clip moves away from its start") {
      let position = player.currentTime().seconds
      return position > 0.35 && position < 0.65
    }
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let loaded = expectation(description: "the new media is installed")
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips",
      arguments: ["clips": [["uri": clipURL.path, "startMs": 0]], "startPositionMs": 700]
    ))) { _ in loaded.fulfill() }
    _ = try invoke("setLooping", ["looping": false])
    let outgoingItem = try XCTUnwrap(player.currentItem)
    outgoingItem.cancelPendingSeeks()
    wait(for: [loaded], timeout: Self.mediaTimeout)
    XCTAssertFalse(player.currentItem === outgoingItem)
    XCTAssertEqual(player.rate, 0, "the incoming media starts paused")
    var unexpectedPlay = false
    let observation = player.observe(\.rate, options: [.new]) { player, _ in
      if player.rate > 0 { unexpectedPlay = true }
    }
    defer { observation.invalidate() }
    // The ordinary seek's reply follows consumption of any deferred intent;
    // observe the real transport rather than waiting an arbitrary interval.
    _ = try invoke("seekTo", ["positionMs": 300])
    if !unexpectedPlay, player.rate == 0 {
      let output = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.textureOutput)
      try pollUntil("the paused ordinary seek delivers its new frame") {
        output.shownFrameTime.isNumeric && abs(output.shownFrameTime.seconds - 0.3) < 0.04
      }
    }

    XCTAssertEqual(player.rate, 0, "outgoing restoration must not start the new media")
    XCTAssertFalse(unexpectedPlay, "no play was requested on the incoming media")
  }

  func testLoopingChangeKeepsAnEarnedForegroundSeekResume() throws {
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    let player = try prepareEarnedForegroundSeekResume()
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))

    _ = try invoke("setLooping", ["looping": false])
    try waitForPendingSeekToFinish(instance)
    XCTAssertEqual(player.rate, 0, "the rebuilt clip must remain paused while inactive")
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

    XCTAssertGreaterThan(player.rate, 0, "the completed background seek earned a foreground resume")
    XCTAssertGreaterThanOrEqual(player.currentTime().seconds, 0.39)
  }

  func testPauseAfterLoopingChangeCancelsAnEarnedForegroundResume() throws {
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    let player = try prepareEarnedForegroundSeekResume()
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("pause")
    try waitForPendingSeekToFinish(instance)
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

    XCTAssertEqual(player.rate, 0, "explicit pause still cancels the earned foreground resume")
  }

  func testStopAfterLoopingChangeCancelsAnEarnedForegroundResume() throws {
    defer {
      NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)
    }
    let player = try prepareEarnedForegroundSeekResume()

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("stop")
    NotificationCenter.default.post(name: UIApplication.didBecomeActiveNotification, object: nil)

    XCTAssertEqual(player.rate, 0)
    XCTAssertNil(player.currentItem)
    XCTAssertEqual(latestState()?["status"] as? String, "idle")
  }

  func testSupersededLoadStartDoesNotRefreshItsOldFrameTarget() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let output = try XCTUnwrap(instance.textureOutput)
    let outgoingItem = try XCTUnwrap(player.currentItem)
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let loaded = expectation(description: "the superseded load start is answered")
    let sought = expectation(description: "the newer user seek is answered")
    var newerSeekSent = false
    var targetAtLoadReply = CMTime.invalid
    let observation = player.observe(\.currentItem, options: [.new]) { player, _ in
      guard let item = player.currentItem, item !== outgoingItem, !newerSeekSent else { return }
      // Issue the ordinary next command after installation has reached its
      // awaited start seek, without delaying or replacing AVFoundation callbacks.
      DispatchQueue.main.async {
        guard !newerSeekSent else { return }
        newerSeekSent = true
        handler(Self.codec.encode(FlutterMethodCall(
          methodName: "seekTo", arguments: ["positionMs": 700]
        ))) { _ in sought.fulfill() }
      }
    }
    defer { observation.invalidate() }

    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips",
      arguments: ["clips": [["uri": clipURL.path, "startMs": 0]], "startPositionMs": 100]
    ))) { _ in
      XCTAssertTrue(newerSeekSent, "the start seek must actually have been superseded")
      targetAtLoadReply = Mirror(reflecting: output).descendant("pendingSeekTime") as? CMTime ?? .invalid
      loaded.fulfill()
    }
    wait(for: [loaded, sought], timeout: Self.mediaTimeout)

    XCTAssertFalse(
      targetAtLoadReply.isNumeric && abs(targetAtLoadReply.seconds - 0.1) < 0.001,
      "the superseded load must not prime its obsolete 100 ms frame"
    )
    XCTAssertGreaterThanOrEqual(player.currentTime().seconds, 0.69)
    try pollUntil("the newer seek produces its requested frame") {
      output.shownFrameTime.isNumeric && output.shownFrameTime.seconds >= 0.69
    }
  }

  func testFreshLoadStartStillWarmsItsRequestedFrame() throws {
    let id = Self.playerId - 1
    let channel = "divine_video_player/player_\(id)"
    plugin.handle(
      FlutterMethodCall(methodName: "create", arguments: ["id": id, "useTexture": true])
    ) { _ in }
    defer {
      plugin.handle(FlutterMethodCall(methodName: "dispose", arguments: ["id": id])) { _ in }
    }
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(id))
    XCTAssertNil(instance.getPlayer(), "this control must exercise initial player creation")

    _ = try invoke(
      "setClips",
      ["clips": [["uri": clipURL.path, "startMs": 0]], "startPositionMs": 400],
      on: channel
    )
    let player = try XCTUnwrap(instance.getPlayer())
    let output = try XCTUnwrap(instance.textureOutput)
    try pollUntil("the current load start produces its requested paused frame") {
      output.shownFrameTime.isNumeric && abs(output.shownFrameTime.seconds - 0.4) < 0.04
    }

    XCTAssertEqual(player.rate, 0)
    XCTAssertGreaterThanOrEqual(player.currentTime().seconds, 0.39)
  }

  func testStopRetiresPendingClipLoadWithoutCancellingPreload() throws {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let loaded = expectation(description: "the stopped load caller is settled")
    let preloaded = expectation(description: "instance-free preload still completes")
    var loadReply: Any?
    var preloadReply: Any?
    plugin.handle(FlutterMethodCall(
      methodName: "preload", arguments: ["clips": [["uri": clipURL.path, "startMs": 0]]]
    )) { reply in
      preloadReply = reply
      preloaded.fulfill()
    }
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips",
      arguments: ["clips": [["uri": clipURL.path, "startMs": 0]], "startPositionMs": 700]
    ))) { reply in
      loadReply = reply.flatMap { Self.codec.decodeEnvelope($0) }
      loaded.fulfill()
    }

    _ = try invoke("stop")
    wait(for: [loaded, preloaded], timeout: Self.mediaTimeout)

    XCTAssertEqual((loadReply as? FlutterError)?.code, "CANCELLED")
    XCTAssertNil(preloadReply, "stopping an instance must not cancel global metadata preload")
    XCTAssertNil(player.currentItem, "the accepted old load must not reinstall media after stop")
    XCTAssertEqual(latestState()?["status"] as? String, "idle")

    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    try waitForLoad("a new load after stop still succeeds paused")
    XCTAssertNotNil(player.currentItem)
    XCTAssertEqual(player.rate, 0)
  }

  func testSetClipsAfterCompletedAndErrorLoadsReadyAndPlays() throws {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    try playToEnd(player, "the outgoing clip plays to its end")

    try reloadStaysPaused(player, "reloading directly after completion")
    try playToEnd(player, "the reloaded clip plays to its end")

    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    let errored = expectation(description: "an empty setClips fails with COMPOSITION_ERROR")
    var errorReply: Any?
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips", arguments: ["clips": []]
    ))) { reply in
      errorReply = reply.flatMap { Self.codec.decodeEnvelope($0) }
      errored.fulfill()
    }
    wait(for: [errored], timeout: Self.mediaTimeout)
    XCTAssertEqual((errorReply as? FlutterError)?.code, "COMPOSITION_ERROR")
    XCTAssertEqual(latestState()?["status"] as? String, "error")
    XCTAssertNotNil(latestState()?["errorCode"])

    try reloadStaysPaused(player, "reloading directly after an error")
    try playToEnd(player, "the clip reloaded after error plays to its end")
  }

  /// Plays the loaded, paused clip to its end.
  ///
  /// Only an end reported after this play counts. While a load prepares, the
  /// player still reports the outgoing clip's `completed`.
  private func playToEnd(_ player: AVPlayer, _ description: String) throws {
    let reportsBeforePlay = registrar.fakeMessenger.sentMessages.count
    _ = try invoke("play")
    XCTAssertGreaterThan(player.rate, 0)
    try waitForState(description, since: reportsBeforePlay) {
      $0["status"] as? String == "completed"
    }
  }

  /// Loads the clip again and checks that it comes up paused, with nothing
  /// left of the outgoing clip's status.
  ///
  /// The load is answered once its start seek is, which AVPlayer does before
  /// it has prepared the item. Until then the player correctly reports
  /// `buffering`, for most of a second on a starved CI simulator, so that is
  /// waited out. Any other status reported from the answer on fails at once.
  private func reloadStaysPaused(_ player: AVPlayer, _ description: String) throws {
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    var answerReport: Int?
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips", arguments: ["clips": [["uri": clipURL.path, "startMs": 0]]]
    ))) { _ in
      // The load reports its state right before it answers.
      answerReport = self.registrar.fakeMessenger.sentMessages.count - 1
    }
    try pollUntil("\(description) is answered") { answerReport != nil }
    XCTAssertEqual(player.rate, 0, "\(description) must not start the clip")

    try waitForState("\(description) leaves the clip paused", since: answerReport) { state in
      let status = state["status"] as? String
      guard status == "paused" || status == "buffering",
        state["errorCode"] == nil, state["errorMessage"] == nil
      else { throw WaitFailure(description: "\(description) reported \(state)") }
      return status == "paused"
    }
    XCTAssertEqual(player.rate, 0, "\(description) must leave the clip paused")
  }

  private func prepareEarnedForegroundSeekResume() throws -> AVPlayer {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    _ = try invoke("play")
    try waitForState("the clip reaches its end") { $0["status"] as? String == "completed" }
    NotificationCenter.default.post(name: UIApplication.willResignActiveNotification, object: nil)
    _ = try invoke("seekTo", ["positionMs": 400])
    XCTAssertEqual(player.rate, 0)
    return player
  }

  private func waitForPendingSeekToFinish(_ instance: DivineVideoPlayerInstance) throws {
    try pollUntil("the real restoration seek finishes while inactive") {
      let owner = try XCTUnwrap(
        Mirror(reflecting: instance).children.first { $0.label == "pendingSeek" }
      )
      return Mirror(reflecting: owner.value).children.isEmpty
    }
  }

  func testPauseDuringLoopingRebuildStaysPaused() throws {
    let player = try playLooping()
    // Far enough in that the rebuild's seek back to here is told apart from
    // the fresh queue's own start (1/30 s), and far enough from the end that
    // the clip cannot loop before the rebuild reads where it is.
    var playingAt = 0.0
    try pollUntil("the looping clip plays past 0.2 s") {
      playingAt = player.currentTime().seconds
      return playingAt > 0.2 && playingAt < 0.7
    }

    // Back to back, as the editor's detached clips send them: the rebuild's
    // seek is still on its way when the pause arrives (#9861).
    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("pause")
    let reportsAfterPause = registrar.fakeMessenger.sentMessages.count
    // Until that seek lands the fresh queue reads its own start. The pause
    // stops the resume, not the seek back to where the clip was, so the
    // paused position is only known once it lands. The 10 ms margin only
    // absorbs rounding of the landing time, far less than the gap to the start.
    try pollUntil("the rebuild's seek lands where the clip was playing") {
      player.currentTime().seconds >= playingAt - 0.01
    }
    let pausedAt = player.currentTime().seconds
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))

    XCTAssertEqual(player.rate, 0, "the rebuild's seek must not override the pause")
    XCTAssertEqual(player.currentTime().seconds, pausedAt, accuracy: 0.05)
    XCTAssertEqual(
      states(since: reportsAfterPause).compactMap { $0["status"] as? String }
        .filter { $0 != "paused" },
      [],
      "the paused clip must not play on"
    )
  }

  func testStopDuringLoopingRebuildKeepsTheNextLoadPaused() throws {
    let player = try playLooping()

    _ = try invoke("setLooping", ["looping": false])
    _ = try invoke("stop")
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    XCTAssertEqual(player.rate, 0, "the rebuild's seek must not restart a stopped player")

    // A rate left above zero on the empty queue plays the next load at once.
    _ = try invoke("setClips", ["clips": [["uri": clipURL.path, "startMs": 0]]])
    try waitForLoad("the next media loads paused")
    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    XCTAssertEqual(player.rate, 0)
    XCTAssertEqual(latestState()?["status"] as? String, "paused")
  }

  /// A real, silent PCM audio track; transport can be measured without
  /// requiring an audible output device or reusing the video-only fixture.
  private func makeSilentOverlay() throws -> URL {
    func littleEndian(_ value: UInt32) -> Data {
      Data((0..<4).map { UInt8(truncatingIfNeeded: value >> ($0 * 8)) })
    }
    let samples = Data(repeating: 0, count: 22_050 * 2 * 2)
    var wave = Data("RIFF".utf8)
    wave.append(littleEndian(UInt32(36 + samples.count)))
    wave.append(Data("WAVEfmt ".utf8))
    wave.append(littleEndian(16))
    wave.append(contentsOf: [1, 0, 1, 0])
    wave.append(littleEndian(22_050))
    wave.append(littleEndian(44_100))
    wave.append(contentsOf: [2, 0, 16, 0])
    wave.append(Data("data".utf8))
    wave.append(littleEndian(UInt32(samples.count)))
    wave.append(samples)
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("playback_overlay_\(UUID().uuidString).wav")
    try wave.write(to: url)
    return url
  }

  /// Plays the clip with looping on, so that a `setLooping(false)` after it
  /// is a change and rebuilds the queue.
  @discardableResult
  private func playLooping() throws -> AVPlayer {
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    _ = try invoke("setLooping", ["looping": true])
    _ = try invoke("play")
    try waitForState("the looping clip plays") { $0["status"] as? String == "playing" }
    XCTAssertGreaterThan(player.rate, 0)
    return player
  }

  /// Once a lap fails, the loop ends and its queue empties in a main-thread
  /// step of its own. That step often comes before the player looks at the
  /// failure (#12666); holding the main thread for a moment lets it.
  func testLoopingStreamWithMissingMediaReportsAnError() throws {
    let stream = try StreamWithoutMedia()
    defer { stream.stop() }
    let lap = try load(stream, looping: true)
    let holdOnFailure = lap.observe(\.status) { lap, _ in
      if lap.status == .failed { Thread.sleep(forTimeInterval: 0.05) }
    }
    defer { holdOnFailure.invalidate() }

    _ = try invoke("play")
    stream.failMedia()

    try waitForState("the missing media is reported") { $0["status"] as? String == "error" }
    XCTAssertEqual(latestState()?["errorCode"] as? String, "not_found")
  }

  /// Most screens turn looping on right after a load. A failure in between is
  /// one of the item the loop is built from, not of a lap.
  func testStreamThatFailsAsLoopingIsTurnedOnReportsAnError() throws {
    let stream = try StreamWithoutMedia()
    defer { stream.stop() }
    let item = try load(stream, looping: false)
    let turnedOn = try send("setLooping", ["looping": true], onFailureOf: item, from: stream)

    stream.failMedia()
    try pollUntil("looping is turned on", turnedOn)

    try waitForState("the missing media is reported") { $0["status"] as? String == "error" }
    XCTAssertEqual(latestState()?["errorCode"] as? String, "not_found")
  }

  func testLoopingStreamThatFailsAsItIsStoppedReportsNoError() throws {
    let stream = try StreamWithoutMedia()
    defer { stream.stop() }
    let lap = try load(stream, looping: true)
    let stopped = try send("stop", onFailureOf: lap, from: stream)

    _ = try invoke("play")
    stream.failMedia()
    try pollUntil("the player is stopped", stopped)

    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    XCTAssertEqual(latestState()?["status"] as? String, "idle")
  }

  /// A series loads its changed episodes over the loop that is playing. If that
  /// loop fails meanwhile, an error would end playing the series as one video.
  func testLoopingStreamThatFailsWhileItsReplacementLoadsReportsNoError() throws {
    let stream = try StreamWithoutMedia()
    defer { stream.stop() }
    let replacement = try StreamWithoutMedia(holdsPlaylist: true)
    defer { replacement.stop() }
    _ = try load(stream, looping: true)

    try startLoading(replacement)
    // Starts the old loop over, so the player watches this lap only from here.
    _ = try invoke("setLooping", ["looping": true])
    let lap = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer()?.currentItem)
    let sent = registrar.fakeMessenger.sentMessages.count
    stream.failMedia()
    try pollUntil("the old loop fails") { lap.status == .failed }

    RunLoop.main.run(until: Date().addingTimeInterval(0.5))
    // A replacement that takes too long to load gives up with another error.
    let errors = states(since: sent).filter { $0["status"] as? String == "error" }
    XCTAssertFalse(errors.contains { $0["errorCode"] as? String == "not_found" })
  }

  /// Moves the player on to [stream], the way the feed moves on to a video's
  /// next source, and returns the item that plays first.
  private func load(_ stream: StreamWithoutMedia, looping: Bool) throws -> AVPlayerItem {
    _ = try invoke("stop")
    _ = try invoke("setLooping", ["looping": looping])
    try startLoading(stream)
    let player = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId)?.getPlayer())
    try pollUntil("the stream has an item to play") { player.currentItem != nil }
    return try XCTUnwrap(player.currentItem)
  }

  /// Loads [stream] without waiting for the answer: a player that already had
  /// a clip gives it only once the media arrives or fails.
  private func startLoading(_ stream: StreamWithoutMedia) throws {
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    handler(Self.codec.encode(FlutterMethodCall(
      methodName: "setClips", arguments: ["clips": [["uri": stream.url]]]
    ))) { _ in }
  }

  /// Calls [method] once [item] has failed, but one main-thread step before the
  /// player looks at the failure: the observer added last is called first.
  /// [stream] then holds its media again, so nothing else fails. The result
  /// tells whether the call has been answered.
  private func send(
    _ method: String,
    _ arguments: Any? = nil,
    onFailureOf item: AVPlayerItem,
    from stream: StreamWithoutMedia
  ) throws -> () -> Bool {
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[Self.channel])
    var answered = false
    let observation = item.observe(\.status) { [weak self] item, _ in
      guard item.status == .failed else { return }
      stream.holdMedia()
      DispatchQueue.main.async { [weak self] in
        XCTAssertNotEqual(self?.latestState()?["status"] as? String, "error", "\(method) is late")
        handler(Self.codec.encode(FlutterMethodCall(
          methodName: method, arguments: arguments
        ))) { _ in answered = true }
      }
    }
    addTeardownBlock { observation.invalidate() }
    return { answered }
  }

  func testSeekBeforeAnyMediaIsLoadedIsAnswered() throws {
    let bareId = Self.playerId - 1
    plugin.handle(
      FlutterMethodCall(methodName: "create", arguments: ["id": bareId, "useTexture": true])
    ) { _ in }
    addTeardownBlock { [plugin] in
      plugin?.handle(FlutterMethodCall(methodName: "dispose", arguments: ["id": bareId])) { _ in }
    }

    // Nothing is loaded, so there is no queue to seek; the call must still answer.
    _ = try invoke("seekTo", ["positionMs": 0], on: "divine_video_player/player_\(bareId)")
  }

  func testStuckSeekRecoveryIgnoresAnInvalidTime() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let item = try XCTUnwrap(player.currentItem)
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)

    // What an empty queue's clock reads. `AVPlayerItem` raises
    // `NSInvalidArgumentException` on a seek to it, which ends the app.
    recover(.invalid)
    RunLoop.main.run(until: Date().addingTimeInterval(0.2))

    XCTAssertTrue(player.currentItem === item, "the loaded clip must stay loaded")
    XCTAssertEqual(latestState()?["status"] as? String, "paused")
  }

  /// A load starts one frame past zero, past the black frame many feed videos
  /// open on (#3242). When its paused first frame takes longer than the
  /// output's 600 ms window, as on a streamed load, the window reports that
  /// start as stuck, and a retry with tolerance before it snaps back to the
  /// clip's only sync sample, at zero.
  func testStuckSeekRecoveryNeverLandsBeforeTheLoadsStart() throws {
    let instance = try XCTUnwrap(PlayerRegistry.shared.get(Self.playerId))
    let player = try XCTUnwrap(instance.getPlayer())
    let recover = try XCTUnwrap(instance.textureOutput?.onSeekStuck)
    let loadStart = CMTime(value: 1, timescale: 30)
    // Away from the start first, so the retry has to move the player and its
    // landing is seen.
    _ = try invoke("seekTo", ["positionMs": 500])

    recover(loadStart)
    try pollUntil("the retry lands") { player.currentTime().seconds < 0.4 }

    let landedMs = player.currentTime().seconds * 1000
    XCTAssertGreaterThanOrEqual(
      landedMs, loadStart.seconds * 1000 - 1,
      "the retry landed at \(landedMs) ms, on the frame the load starts past"
    )
  }

  /// Calls [method] the way the Dart controller does and waits for its answer.
  @discardableResult
  private func invoke(
    _ method: String,
    _ arguments: Any? = nil,
    on channel: String = DivineVideoPlayerPlaybackEndTests.channel
  ) throws -> Any? {
    let handler = try XCTUnwrap(registrar.fakeMessenger.handlers[channel], "no handler on \(channel)")
    var answered = false
    var answer: Any?
    handler(Self.codec.encode(FlutterMethodCall(methodName: method, arguments: arguments))) { reply in
      XCTAssertFalse(answered, "\(method) answered twice")
      answer = reply.flatMap { Self.codec.decodeEnvelope($0) }
      answered = true
    }
    try pollUntil("\(method) is answered") { answered }
    if let error = answer as? FlutterError {
      XCTFail("\(method) failed: \(error.code) \(error.message ?? "")")
    }
    return answer
  }

  /// The last state the player sent to Dart.
  private func latestState() -> [String: Any]? {
    let events = "\(Self.channel)/events"
    return registrar.fakeMessenger.sentMessages.reversed().lazy
      .filter { $0.channel == events }
      .compactMap { $0.message.flatMap { Self.codec.decodeEnvelope($0) } as? [String: Any] }
      .first
  }

  /// The states the player sent to Dart from message [index] on, oldest first.
  private func states(since index: Int) -> [[String: Any]] {
    let events = "\(Self.channel)/events"
    return registrar.fakeMessenger.sentMessages[index...]
      .filter { $0.channel == events }
      .compactMap { $0.message.flatMap { Self.codec.decodeEnvelope($0) } as? [String: Any] }
  }

  /// Polls until the latest state matches. With [since], any state sent from
  /// that message index on counts instead, so a state from before an action
  /// cannot pass for its effect.
  private func waitForState(
    _ description: String,
    since firstMessage: Int? = nil,
    timeout: TimeInterval = DivineVideoPlayerPlaybackEndTests.mediaTimeout,
    _ matches: ([String: Any]) throws -> Bool
  ) throws {
    try pollUntil(
      description, timeout: timeout, context: "; last state: \(latestState() ?? [:])"
    ) {
      if let firstMessage { return try states(since: firstMessage).contains(where: matches) }
      return try latestState().map(matches) ?? false
    }
  }

  /// Waits until a load leaves the player paused. A load the player reports
  /// as failed throws at once with its error, rather than once the wait runs
  /// out.
  private func waitForLoad(_ description: String) throws {
    try waitForState(description) { state in
      if state["status"] as? String == "error" {
        throw WaitFailure(description: "\(description) failed: \(state)")
      }
      return state["status"] as? String == "paused"
    }
  }

  /// Runs the main run loop until [condition] holds, for up to [timeout] of
  /// time it could watch.
  ///
  /// A poll that returns seconds late spent them with the main thread held
  /// elsewhere, typically by AVFoundation (see `setUpWithError`), when
  /// nothing could be watched. That time is charged to
  /// `heldMainThreadAllowance` instead, so a hold that ends with the very
  /// step being waited for does not fail the wait, while a main thread held
  /// over and over still ends it.
  private func pollUntil(
    _ description: String,
    timeout: TimeInterval = DivineVideoPlayerPlaybackEndTests.mediaTimeout,
    context: @autoclosure () -> String = "",
    _ condition: () throws -> Bool
  ) throws {
    let start = Date()
    var held: TimeInterval = 0
    while try !condition() {
      let watched = Date().timeIntervalSince(start) - held
      if watched >= timeout || held >= Self.heldMainThreadAllowance {
        throw WaitFailure(
          description: "timed out waiting until \(description) after watching for "
            + "\(Int(watched)) s, with the main thread held for another \(Int(held)) s"
            + context()
        )
      }
      let pollStart = Date()
      RunLoop.main.run(until: pollStart.addingTimeInterval(Self.pollInterval))
      let overrun = Date().timeIntervalSince(pollStart) - Self.pollInterval
      if overrun > Self.heldPollThreshold { held += overrun }
    }
  }

  private struct WaitFailure: Error, CustomStringConvertible {
    let description: String
  }

  /// A 30 fps H.264 clip of 30 grey 64×64 frames, 1 s long, as `AVAssetWriter`
  /// encodes it. Committed rather than encoded per test: encoding started a
  /// video encoder in every `setUp`, which took seconds on a busy simulator and
  /// longest on the first test of a freshly booted one.
  private static let clipBase64 = """
    AAAAHGZ0eXBtcDQyAAAAAWlzb21tcDQxbXA0MgAAAAFtZGF0AAAAAAAABfAAAAALBgAHgu8EgAAA
    QIAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAAEyW4ICC/hFXaZvinXKA8sSKBzpwAAAAUJRLg
    gIL/hFXaZvinXKA8sSKBzpwAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAAByHhCRP/CUgAAAAH
    IROEJE8JSAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHAaiBYn9qQAAAAAgBEqIFif9qQAAA
    ABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHIeIREf+JNgAAAAghE4hER/+JNgAAABUGBREDh/RO
    zQpL3KGUOsPUmxcfAIAAAAAHAajDYn9qQAAAAAgBEqMNif9qQAAAABUGBREDh/ROzQpL3KGUOsPU
    mxcfAIAAAAAIIeMZEO/+HGAAAAAJIROMZEO//hxgAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAA
    AAcBqQViEVBAAAAACAESpBWIR1BAAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAgh5CEQQ/6U
    OAAAAAkhE5CEQQ/+lDgAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAABwGpR2IbLyAAAAAIARKl
    HYhvLyAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAACCHlKRBD/pQ4AAAACSETlKRBD/6UOAAA
    ABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHAamJYh0tYAAAAAgBEqYliHctYAAAABUGBREDh/RO
    zQpL3KGUOsPUmxcfAIAAAAAIIeYxEEP+lDgAAAAJIROYxEEP/pQ4AAAAFQYFEQOH9E7NCkvcoZQ6
    w9SbFx8AgAAAAAcBqctiHS1gAAAACAESpy2Idy1gAAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAA
    AAgh5zkQQ/6UOAAAAAkhE5zkQQ/+lDgAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAABwGqDWId
    LWAAAAAIARKoNYh3LWAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAACCHoQRBD/pQ4AAAACSET
    oQRBD/6UOAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHAapPYh0tYAAAAAgBEqk9iHctYAAA
    ABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAIIelJEEP+lDgAAAAJIROlJEEP/pQ4AAAAFQYFEQOH
    9E7NCkvcoZQ6w9SbFx8AgAAAAAcBqpFiHS1gAAAACAESqkWIdy1gAAAAFQYFEQOH9E7NCkvcoZQ6
    w9SbFx8AgAAAAAgh6lEQQ/6UOAAAAAkhE6lEQQ/+lDgAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCA
    AAAABwGq02IdLWAAAAAIARKrTYh3LWAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCAAAAACCHrWRBD
    /pQ4AAAACSETrWRBD/6UOAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHAasVYh0tYAAAAAgB
    EqxViHctYAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAIIexhEEP+lDgAAAAJIROxhEEP/pQ4
    AAAAFQYFEQOH9E7NCkvcoZQ6w9SbFx8AgAAAAAcBq1diHS1gAAAACAESrV2Idy1gAAAAFQYFEQOH
    9E7NCkvcoZQ6w9SbFx8AgAAAAAgh7WkQQ/6UOAAAAAkhE7WkQQ/+lDgAAAAVBgURA4f0Ts0KS9yh
    lDrD1JsXHwCAAAAABwGrmWIdLWAAAAAIARKuZYh3LWAAAAAVBgURA4f0Ts0KS9yhlDrD1JsXHwCA
    AAAACCHucRBD/pQ4AAAACSETucRBD/6UOAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAHAavb
    Yh0tYAAAAAgBEq9tiHctYAAAABUGBREDh/ROzQpL3KGUOsPUmxcfAIAAAAAIAe91Id/+HGAAAAAJ
    ARO91Id//hxgAAAET21vb3YAAABsbXZoZAAAAADnCl9/5wpfgAAAAlgAAAJYAAEAAAEAAAAAAAAA
    AAAAAAABAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAAAAAA
    AAAAAAAAAAAAAAIAAAPbdHJhawAAAFx0a2hkAAAAAecKX3/nCl+AAAAAAQAAAAAAAAJYAAAAAAAA
    AAAAAAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAQAAAAABAAAAAQAAAAAAA
    JGVkdHMAAAAcZWxzdAAAAAAAAAABAAACWAAAABQAAQAAAAADU21kaWEAAAAgbWRoZAAAAADnCl9/
    5wpfgAAAAlgAAAJYVcQAAAAAADFoZGxyAAAAAAAAAAB2aWRlAAAAAAAAAAAAAAAAQ29yZSBNZWRp
    YSBWaWRlbwAAAAL6bWluZgAAABR2bWhkAAAAAQAAAAAAAAAAAAAAJGRpbmYAAAAcZHJlZgAAAAAA
    AAABAAAADHVybCAAAAABAAACunN0YmwAAACgc3RzZAAAAAAAAAABAAAAkGF2YzEAAAAAAAAAAQAA
    AAAAAAAAAAAAAAAAAAAAQABAAEgAAABIAAAAAAAAAAEAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA
    AAAAAAAAAAAY//8AAAAqYXZjQwFkAAr/4QATJ2QACqxSMQmwFqBAQEYVr3vgIAEABCj+CYsAAAAQ
    cGFzcAAAAAEAAAABAAAAGHN0dHMAAAAAAAAAAQAAAB4AAAAUAAABAGN0dHMAAAAAAAAAHgAAAAEA
    AAAUAAAAAQAAACgAAAABAAAAAAAAAAEAAAAoAAAAAQAAAAAAAAABAAAAKAAAAAEAAAAAAAAAAQAA
    ACgAAAABAAAAAAAAAAEAAAAoAAAAAQAAAAAAAAABAAAAKAAAAAEAAAAAAAAAAQAAACgAAAABAAAA
    AAAAAAEAAAAoAAAAAQAAAAAAAAABAAAAKAAAAAEAAAAAAAAAAQAAACgAAAABAAAAAAAAAAEAAAAo
    AAAAAQAAAAAAAAABAAAAKAAAAAEAAAAAAAAAAQAAACgAAAABAAAAAAAAAAEAAAAoAAAAAQAAAAAA
    AAABAAAAFAAAABRzdHNzAAAAAAAAAAEAAAABAAAAKnNkdHAAAAAAIBAYEBgQGBAYEBgQGBAYEBgQ
    GBAYEBgQGBAYEBgYAAAAHHN0c2MAAAAAAAAAAQAAAAEAAAAeAAAAAQAAAIxzdHN6AAAAAAAAAAAA
    AAAeAAAAVwAAAC8AAAAwAAAAMAAAADAAAAAyAAAAMAAAADIAAAAwAAAAMgAAADAAAAAyAAAAMAAA
    ADIAAAAwAAAAMgAAADAAAAAyAAAAMAAAADIAAAAwAAAAMgAAADAAAAAyAAAAMAAAADIAAAAwAAAA
    MgAAADAAAAAyAAAAFHN0Y28AAAAAAAAAAQAAACw=
    """
}

/// After a seek, `VideoTextureOutput` gives the frame 600 ms to arrive and
/// otherwise reports the seek as stuck, so the player retries it with
/// tolerance at the time the queue reads. `stop` empties the queue while that
/// window can still be open, and an empty queue reads an invalid time: once a
/// reload had put an item back before the report ran, `AVPlayerItem` raised
/// `NSInvalidArgumentException` on the retry and the app ended.
final class VideoTextureOutputStuckSeekTests: XCTestCase {
  private var audioURL: URL!

  override func setUpWithError() throws {
    try super.setUpWithError()
    audioURL = FileManager.default.temporaryDirectory
      .appendingPathComponent("stuck_seek_\(UUID().uuidString).wav")
    try Self.silentWav(seconds: 1).write(to: audioURL)
  }

  override func tearDown() {
    if let audioURL { try? FileManager.default.removeItem(at: audioURL) }
    super.tearDown()
  }

  func testWindowWhoseQueueEmptiesReportsNoStuckSeek() throws {
    // Sound alone never hands the video output a frame, so a window on it
    // runs out without one.
    let item = AVPlayerItem(url: audioURL)
    let player = AVQueuePlayer(items: [item])
    let output = VideoTextureOutput(registry: FakeTextureRegistry())
    defer { output.dispose() }
    var reports: [CMTime] = []
    output.onSeekStuck = { reports.append($0) }
    output.attach(to: item)
    output.attachPlayer(player)

    // A window reports only after a display-link tick inside it, and a
    // freshly launched simulator can leave more than its 600 ms between two.
    var windows = 0
    let deadline = Date().addingTimeInterval(60)
    while reports.isEmpty {
      guard Date() < deadline else {
        return XCTFail("no window on the queued item was reported stuck")
      }
      windows += 1
      openWindowAndLetItRunOut(output)
    }
    let queuedReports = reports
    XCTAssertTrue(queuedReports.allSatisfy(\.isNumeric), "a queued item reports where it stands")

    // What `stop` does to a window it interrupts, then windows opened on the
    // empty queue: as many as the queued item needed, and more.
    output.forceRefresh(for: .zero)
    player.removeAllItems()
    RunLoop.main.run(until: Date().addingTimeInterval(Self.windowRunOut))
    for _ in 0..<max(windows * 2, 3) { openWindowAndLetItRunOut(output) }

    XCTAssertEqual(reports, queuedReports, "an empty queue has no seek to retry")
  }

  /// Longer than the output's 600 ms window, so a tick after it can report.
  private static let windowRunOut: TimeInterval = 0.8

  private func openWindowAndLetItRunOut(_ output: VideoTextureOutput) {
    output.forceRefresh(for: .zero)
    RunLoop.main.run(until: Date().addingTimeInterval(Self.windowRunOut))
  }

  /// [seconds] of mono 16-bit silence at 8 kHz, as a WAV file.
  private static func silentWav(seconds: Double) -> Data {
    let sampleRate: UInt32 = 8000
    let dataSize = UInt32(Double(sampleRate) * seconds) * 2
    var wav = Data()
    func append(_ text: String) { wav.append(contentsOf: Array(text.utf8)) }
    func append<T: FixedWidthInteger>(_ value: T) {
      withUnsafeBytes(of: value.littleEndian) { wav.append(contentsOf: $0) }
    }
    append("RIFF"); append(UInt32(36) + dataSize); append("WAVE")
    append("fmt "); append(UInt32(16)); append(UInt16(1)); append(UInt16(1))
    append(sampleRate); append(sampleRate * 2); append(UInt16(2)); append(UInt16(16))
    append("data"); append(dataSize)
    wav.append(Data(count: Int(dataSize)))
    return wav
  }
}

/// The registry iOS hands this plugin *is* the `FlutterEngine`, and the plugin
/// lives in a process-lifetime static — so a strong reference there stops
/// `-[FlutterEngine dealloc]` from ever running, and that is the only non-test
/// place Flutter dispatches `detachFromEngineForRegistrar:` (#9393). It
/// therefore disabled the hook #9381 had just published to make reachable.
/// `NostrBridgeAttestationPlugin.pluginRegistry` carries the full rationale.
final class NostrBridgeAttestationEnginePinTests: XCTestCase {
  func testSetupDoesNotRetainThePluginRegistry() {
    weak var weakRegistry: FakePluginRegistry?

    autoreleasepool {
      let registry = FakePluginRegistry()
      weakRegistry = registry
      NostrBridgeAttestationPlugin.setup(
        messenger: FakeBinaryMessenger(),
        pluginRegistry: registry
      )
      XCTAssertNotNil(
        weakRegistry,
        "positive control: the registry is observably alive while this scope holds it"
      )
    }

    XCTAssertNil(
      weakRegistry,
      """
      setup must not strongly retain the plugin registry. On iOS that registry \
      is the FlutterEngine, and the plugin's process-lifetime `shared` static \
      turns any strong reference here into a permanent one — which stops \
      -[FlutterEngine dealloc] from ever running and disables \
      detachFromEngine(for:) for every plugin in the app (#9393).
      """
    )
  }
}

/// The three-method registry protocol `FlutterEngine` itself implements.
/// Deliberately inert: the pin test needs only an object whose lifetime it can
/// observe, never a working registry.
private final class FakePluginRegistry: NSObject, FlutterPluginRegistry {
  func registrar(forPlugin pluginKey: String) -> (any FlutterPluginRegistrar)? { nil }

  func hasPlugin(_ pluginKey: String) -> Bool { false }

  func valuePublished(byPlugin pluginKey: String) -> NSObject? { nil }
}

/// The drops are drawn with a Metal kernel on iOS and macOS, and with the
/// same shader in GLSL on Android (`DropsVideoEffect`) and in the effects
/// picker (`shaders/drops.frag`). These tests pin where the drops are, and
/// check every pixel of the kernel against the shader's formulas computed
/// here on the CPU, so a change to one copy that is not made to the others
/// fails, and so does a kernel that reads its textures upside down.
final class DropsVideoEffectTests: XCTestCase {
  private let width = 90
  private let height = 160

  func testPlacesTheDropsWhereAndroidAndDartDo() {
    // The same numbers are pinned in the Dart `dropsLayout` test.
    let cases: [(DropsSettings, Double, [DropsLayout.Drop])] = [
      (
        DropsSettings(), 7,
        [
          .init(x: 0.370810, y: 0.336231, radius: 0.17),
          .init(x: 0.240065, y: 0.584015, radius: 0.13),
          .init(x: 0.629452, y: 0.605205, radius: 0.15),
        ]
      ),
      (
        settings(count: 5, size: 1, speed: 0, seed: 2), 5,
        [
          .init(x: 0.260919, y: 0.330758, radius: 0.255),
          .init(x: 0.301859, y: 0.663046, radius: 0.195),
          .init(x: 0.680109, y: 0.581244, radius: 0.225),
          .init(x: 0.352791, y: 0.674857, radius: 0.165),
          .init(x: 0.379547, y: 0.649744, radius: 0.21),
        ]
      ),
      (
        settings(count: 1, size: 0, speed: 1), 3,
        [.init(x: 0.490785, y: 0.367983, radius: 0.085)]
      ),
    ]
    for (settings, seconds, expected) in cases {
      let drops = DropsLayout.drops(settings, seconds: seconds)
      XCTAssertEqual(drops.count, DropsLayout.maxDrops)
      for (i, drop) in drops.enumerated() {
        let want = i < expected.count ? expected[i] : DropsLayout.Drop(x: -100, y: -100, radius: 0)
        XCTAssertEqual(drop.x, want.x, accuracy: 1e-5, "drop \(i) at \(seconds) s")
        XCTAssertEqual(drop.y, want.y, accuracy: 1e-5, "drop \(i) at \(seconds) s")
        XCTAssertEqual(drop.radius, want.radius, accuracy: 1e-9, "drop \(i) at \(seconds) s")
      }
    }
  }

  func testDrawsWhatTheAndroidShaderDraws() {
    // Red and green hold each pixel's position, so a wrong bend shows; blue
    // is a checkerboard, so the frost, the light and the shadow show.
    var rgb = [Double](repeating: 0, count: width * height * 3)
    for y in 0..<height {
      for x in 0..<width {
        let i = (y * width + x) * 3
        rgb[i] = (Double(x) + 0.5) / Double(width)
        rgb[i + 1] = (Double(y) + 0.5) / Double(height)
        rgb[i + 2] = (x / 6 + y / 6) % 2 == 0 ? 0.2 : 0.7
      }
    }
    // A bitmap's first row is the top of the image, Core Image's y = 0 the bottom.
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let s = (y * width + x) * 3, d = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[d + k] = Float(rgb[s + k]) }
      }
    }
    let frame = CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
    let context = CIContext(options: [.workingColorSpace: NSNull()])

    let cases: [(Double, [String: Any], Double)] = [
      (0.7, [:], 0),
      (1, ["count": 5, "size": 1.0, "frost": 1.0, "fringes": 1.0, "seed": 3], 7),
      (0.35, ["count": 1, "size": 0.0, "speed": 1.0, "frost": 0.0, "fringes": 0.0], 12.3),
      (0, [:], 3),
    ]
    for (intensity, params, seconds) in cases {
      var all = params
      all["intensity"] = intensity
      let output = DropsVideoEffect(params: all)
        .render(frame, history: [], timeUs: 0, effectTimeUs: Int64(seconds * 1_000_000))
      XCTAssertEqual(output.extent, frame.extent)
      var drawn = [Float](repeating: 0, count: pixels.count)
      drawn.withUnsafeMutableBytes {
        context.render(
          output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
          bounds: frame.extent, format: .RGBAf, colorSpace: nil)
      }

      let expected = draw(
        rgb, intensity: intensity, settings: DropsSettings(params: all), seconds: seconds)
      var worst = 0.0
      for y in 0..<height {
        for x in 0..<width {
          for k in 0..<3 {
            let got = Double(drawn[((height - 1 - y) * width + x) * 4 + k])
            worst = max(worst, abs(got - expected[(y * width + x) * 3 + k]))
          }
        }
      }
      // Half-float textures round to about 0.0005.
      XCTAssertLessThan(worst, 0.003, "intensity \(intensity), \(params), \(seconds) s")
    }
  }

  private func settings(count: Int, size: Double, speed: Double, seed: Int = 0)
    -> DropsSettings
  {
    var settings = DropsSettings()
    settings.count = count
    settings.size = size
    settings.speed = speed
    settings.seed = seed
    return settings
  }

  /// The shader on the CPU, for an RGB frame stored bottom row first.
  private func draw(
    _ rgb: [Double], intensity: Double, settings: DropsSettings, seconds: Double
  ) -> [Double] {
    let w = Double(width), h = Double(height), s = min(w, h)
    let z = DropsLayout.scale(settings)
    let drops = DropsLayout.drops(settings, seconds: seconds).map {
      (x: $0.x * w, y: $0.y * h, r: $0.radius * s)
    }
    func tap(_ qx: Double, _ qy: Double) -> [Double] {
      let x = min(max(qx, 0.5), w - 0.5) - 0.5, y = min(max(qy, 0.5), h - 0.5) - 0.5
      let x0 = Int(x), y0 = Int(y), x1 = min(x0 + 1, width - 1), y1 = min(y0 + 1, height - 1)
      let fx = x - Double(x0), fy = y - Double(y0)
      return (0..<3).map { k in
        let row0 = rgb[(y0 * width + x0) * 3 + k] * (1 - fx) + rgb[(y0 * width + x1) * 3 + k] * fx
        let row1 = rgb[(y1 * width + x0) * 3 + k] * (1 - fx) + rgb[(y1 * width + x1) * 3 + k] * fx
        return row0 * (1 - fy) + row1 * fy
      }
    }
    func frosted(_ qx: Double, _ qy: Double, _ r: Double) -> [Double] {
      var sum = tap(qx, qy)
      for i in 0..<8 {
        let n = Double(i), angle = n * 2.399963, reach = r * ((n + 0.5) / 8).squareRoot()
        let more = tap(qx + reach * cos(angle), qy + reach * sin(angle))
        for k in 0..<3 { sum[k] += more[k] }
      }
      return sum.map { $0 / 9 }
    }
    func smoothstep(_ edge: Double, _ x: Double) -> Double {
      let v = min(max(x / edge, 0), 1)
      return v * v * (3 - 2 * v)
    }
    func smin(_ a: Double, _ b: Double, _ k: Double) -> Double {
      let blend = max(k - abs(a - b), 0) / k
      return min(a, b) - blend * blend * k * 0.25
    }
    func distance(_ x: Double, _ y: Double) -> Double {
      drops.reduce(1e5) { d, drop in smin(d, hypot(x - drop.x, y - drop.y) - drop.r, 0.13 * s * z) }
    }

    var out = [Double](repeating: 0, count: rgb.count)
    for yi in 0..<height {
      for xi in 0..<width {
        let px = Double(xi) + 0.5, py = Double(yi) + 0.5
        let d = distance(px, py)
        let shadow = 1 - smoothstep(0.07 * s * z, distance(px, py + 0.018 * s * z))
        let background = tap(px, py).map { $0 * (1 - shadow * 0.3 * intensity) }
        var result = background
        if d <= 1 {
          let gx = distance(px + 1, py) - distance(px - 1, py)
          let gy = distance(px, py + 1) - distance(px, py - 1)
          let length = max(hypot(gx, gy), 1e-4)
          let nx = gx / length, ny = gy / length
          let e = 1 - min(max(-d / (0.11 * s * z), 0), 1)
          let slope = e * e * e * pow(max(1 - e * e * e * e, 1e-4), -0.75)
          let bend = slope / (1 + slope * slope).squareRoot() * 0.95 * intensity * 0.11 * s * z
          let r = 0.028 * s * settings.frost * intensity
          let spread = 0.28 * settings.fringes
          let shifted = { (f: Double) -> [Double] in
            frosted(px - nx * bend * f, py - ny * bend * f, r)
          }
          let rim: Double = 1 - smoothstep(0.014 * s * z, -d)
          let light: Double = nx * -0.5524 + ny * 0.8336
          let lit: Double = max(light, 0)
          let back: Double = max(-light, 0)
          let highlight: Double = lit * lit * lit + 0.45 * back * back * back
          let glow: Double = intensity * rim * (0.85 * highlight + 0.08)
          let lift: Double = (0.05 + 0.12 * settings.frost) * intensity
          let bent: [Double] = [shifted(1 - spread)[0], shifted(1)[1], shifted(1 + spread)[2]]
          let color: [Double] = bent.map { (channel: Double) -> Double in
            min(max(channel + (1 - channel) * lift + glow, 0), 1)
          }
          let cover: Double = min(max(0.5 - d, 0), 1)
          result = (0..<3).map { (k: Int) -> Double in
            background[k] + (color[k] - background[k]) * cover
          }
        }
        for k in 0..<3 { out[(yi * width + xi) * 3 + k] = result[k] }
      }
    }
    return out
  }
}

/// Light leak, light rays, anamorphic, prism, window light, spotlight, disco,
/// laser, lightning, particles, the intros and outros, tilt-shift, swirl,
/// ripple, fluted glass, frosted glass, the tiny planet, the tunnels, zoom blur, spin blur,
/// comic, 8-bit, 3D glasses, riso print, colour splash, watercolour, oil
/// paint, pencil sketch, neon edges, stained glass, ASCII, thermal camera,
/// night vision, X-ray, pop art, bricks, cross-stitch, paper cut and pixel
/// sort are drawn with Metal
/// kernels on iOS
/// and macOS (`ShaderVideoEffect`), and with the same shaders in GLSL on
/// Android and in the effects picker (`shaders/*.frag`). These tests check
/// every pixel each kernel draws against its shader's formulas computed here on
/// the CPU, so a change to one copy that is not made to the others fails, and
/// so does a kernel that reads its textures upside down.
///
/// The CPU copies spell out every type and keep each statement short: Swift
/// type-checks a long arithmetic expression over overloaded functions such as
/// `max`, `exp` and `sin` by trying their overloads together, and older Xcode
/// releases give up on the longer ones.
final class ShaderVideoEffectTests: XCTestCase {
  private let width = 144
  private let height = 256

  /// Red and green hold each pixel's position, so a wrong offset shows; blue
  /// is a checkerboard, so blurs, edges, the ink and the dots show. Every value
  /// is a multiple of 1/256, which the kernels' half-float textures hold
  /// exactly.
  private lazy var rgb: [Double] = {
    var rgb = [Double](repeating: 0, count: width * height * 3)
    for y in 0..<height {
      for x in 0..<width {
        let i: Int = (y * width + x) * 3
        let red: Int = x * 256 / width
        let green: Int = y * 256 / height
        let blue: Int = (x / 12 + y / 12) % 2 == 0 ? 0 : 255
        rgb[i] = Double(red) / 256
        rgb[i + 1] = Double(green) / 256
        rgb[i + 2] = Double(blue) / 256
      }
    }
    return rgb
  }()

  /// The frame as Core Image sees it: a bitmap's first row is the top of the
  /// image, Core Image's y = 0 the bottom.
  private lazy var frame: CIImage = {
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let s: Int = (y * width + x) * 3
        let d: Int = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[d + k] = Float(rgb[s + k]) }
      }
    }
    return CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
  }()

  private let context = CIContext(options: [.workingColorSpace: NSNull()])

  func testLightLeakDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, hue: Double, spread: Double, speed: Double)] =
      [(0.7, 0.0, 0, 1, 1), (1.0, 9.0, 0, 1, 1), (0.35, 23.5, 0, 1, 1), (0.9, 6.3, 140, 1.6, 0.4)]
    for (intensity, seconds, hue, spread, speed) in cases {
      let effect = LightLeakVideoEffect(params: [
        "intensity": intensity, "hue": hue, "size": spread, "speed": speed,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.lightLeak(
          px, py, intensity: intensity, seconds: seconds, hue: hue, spread: spread, speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // Half-float textures round to about 0.0005.
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testLightRaysDrawWhatTheAndroidShaderDraws() {
    let warm: Int64 = 0xFFFF_DB9E
    let cases: [(intensity: Double, seconds: Double, params: [String: Any])] = [
      (1.0, 0.0, [:]), (0.6, 4.2, [:]),
      (0.8, 3.1, ["centerX": 0.7, "color": 0xFF80_FFA0, "length": 1.6, "speed": 2.5]),
    ]
    for (intensity, seconds, params) in cases {
      let effect = LightRaysVideoEffect(params: params.merging(["intensity": intensity]) { $1 })
      let sunX = (params["centerX"] as? Double) ?? 0.47933902
      let color = rgb((params["color"] as? NSNumber)?.int64Value ?? warm)
      let length = (params["length"] as? Double) ?? 1
      let speed = (params["speed"] as? Double) ?? 1
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.lightRays(
          px, py, intensity: intensity, seconds: seconds, sunX: sunX, color: color,
          length: length, speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // 32 filtered taps, each weighed by how far it is above a threshold,
      // add up the GPU's filtering and half-float rounding, as the zoom
      // blur's do; a change to the sun, the reach or the weights moves far
      // more.
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), \(seconds) s")
    }
  }

  func testAnamorphicDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, color: Int64, length: Double, sensitivity: Double)] = [
      (1.0, 0xFF4D_9EFF, 1, 0.5), (0.45, 0xFF4D_9EFF, 1, 0.5), (0.8, 0xFFFF_6020, 1.7, 0.9),
    ]
    for (intensity, color, length, sensitivity) in cases {
      let effect = AnamorphicVideoEffect(params: [
        "intensity": intensity, "color": color, "length": length, "sensitivity": sensitivity,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.anamorphic(
          px, py, intensity: intensity, color: self.rgb(color), length: length,
          sensitivity: sensitivity)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity)")
    }
  }

  func testPrismDrawsWhatTheAndroidShaderDraws() {
    let cases:
      [(intensity: Double, seconds: Double, position: Double, band: Double, speed: Double)] = [
        (1.0, 6.0, 0.72, 1, 1), (0.55, 13.1, 0.72, 1, 1), (0.9, 4.4, 0.35, 1.8, 2),
      ]
    for (intensity, seconds, position, band, speed) in cases {
      let effect = PrismVideoEffect(params: [
        "intensity": intensity, "position": position, "width": band, "speed": speed,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.prism(
          px, py, intensity: intensity, seconds: seconds, position: position, band: band,
          speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testWindowLightDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, params: [String: Any])] = [
      (1.0, 0.0, [:]), (0.7, 3.7, [:]),
      (0.9, 2.2, ["angle": -35.0, "width": 1.5, "color": 0xFF90_C0FF, "speed": 0.5]),
    ]
    for (intensity, seconds, params) in cases {
      let effect = WindowLightVideoEffect(params: params.merging(["intensity": intensity]) { $1 })
      let angle = ((params["angle"] as? Double) ?? 24.227745) * .pi / 180
      let slant: [Double] = [1.0965856 * sin(angle), 1.0965856 * cos(angle)]
      let slat = (params["width"] as? Double) ?? 1
      let color = rgb((params["color"] as? NSNumber)?.int64Value ?? 0xFFFF_B650)
      let speed = (params["speed"] as? Double) ?? 1
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.windowLight(
          px, py, intensity: intensity, seconds: seconds, slant: slant, slat: slat, color: color,
          speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testSpotlightDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, spread: Double, speed: Double)] = [
      (1.0, 0.0, 1, 1), (0.65, 9.4, 1, 1), (0.8, 5.2, 0.6, 2.4),
    ]
    for (intensity, seconds, spread, speed) in cases {
      let effect = SpotlightVideoEffect(params: [
        "intensity": intensity, "size": spread, "speed": speed,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.spotlight(
          px, py, intensity: intensity, seconds: seconds, spread: spread, speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testDiscoDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, size: Double, speed: Double)] = [
      (1.0, 0.0, 1, 1), (0.6, 4.6, 1, 1), (0.9, 3.3, 1.7, 2),
    ]
    for (intensity, seconds, size, speed) in cases {
      let effect = DiscoVideoEffect(params: ["intensity": intensity, "size": size, "speed": speed])
      let lights = PartyLights.at(beatsUs: nil, effectTimeUs: Int64(seconds * 1_000_000))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.disco(
          px, py, intensity: intensity, phase: lights.phase * speed, stage: lights.step,
          blend: lights.mix, spotSize: size)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // A pixel right on the edge between two spots' cells can take either
      // spot, on the GPU and here; a change to the spots, their colours or the
      // dimming moves far more.
      XCTAssertLessThan(difference.share, 0.004, "intensity \(intensity), \(seconds) s")
    }
  }

  func testLaserDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, beams: Double, speed: Double)] = [
      (1.0, 0.0, 7, 1), (0.7, 2.2, 7, 1), (0.9, 1.4, 4, 0.5), (0.8, 3.0, 9, 2),
    ]
    for (intensity, seconds, beams, speed) in cases {
      let effect = LaserVideoEffect(params: [
        "intensity": intensity, "count": beams, "speed": speed,
      ])
      let lights = PartyLights.at(beatsUs: nil, effectTimeUs: Int64(seconds * 1_000_000))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.laser(
          px, py, intensity: intensity, phase: lights.phase * speed, stage: lights.step,
          blend: lights.mix, beams: beams)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), \(seconds) s")
    }
  }

  func testLightningDrawsWhatTheAndroidShaderDraws() {
    let shape: [Double] = [
      0.4, 0.3, 0.46, 0.37, 0.52, 0.43, 0.57, 0.63, 0.55, 0.6, 0.31, 0.24, 0.2, 1,
    ]
    let cool: Int64 = 0xFFC7_DBFF
    let cases: [(intensity: Double, seconds: Double, color: Int64)] = [
      (1.0, 0.03, cool), (0.5, 0.12, cool), (0.9, 0.05, 0xFFFF_5030),
    ]
    for (intensity, seconds, color) in cases {
      let effect = LightningVideoEffect(params: [
        "intensity": intensity, "strikesUs": [0], "bolts": shape, "color": color,
      ])
      let since = Int64(seconds * 1_000_000)
      let flash = LightningStrikes.flash(intensity: intensity, sinceUs: since)
      let bolt = LightningStrikes.bolt(intensity: intensity, sinceUs: since)
      // The glow keeps its default's offset from the flash's colour.
      let tint = rgb(color)
      let defaultTint = rgb(cool)
      let defaultGlow: [Double] = [0.55, 0.65, 1]
      let glow: [Double] = (0..<3).map { min(1, defaultGlow[$0] * tint[$0] / defaultTint[$0]) }
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.lightning(px, py, flash: flash, bolt: bolt, shape: shape, tint: tint, glow: glow)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), \(seconds) s")
    }
  }

  func testLightningLeavesTheFrameAloneBetweenStrikes() {
    let shape = [Double](repeating: 0.5, count: LightningStrikes.boltValues)
    let effect = LightningVideoEffect(params: [
      "intensity": 1.0, "strikesUs": [500_000], "bolts": shape,
    ])
    for us: Int64 in [0, 499_999, 1_200_000] {
      let output = effect.render(frame, history: [], timeUs: 0, effectTimeUs: us)
      XCTAssertTrue(output === frame, "\(us) us")
    }
    let struck = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 520_000)
    XCTAssertFalse(struck === frame)
  }

  func testPartyLightsChangeColourAndTurnOnTheBeat() {
    func at(_ us: Int64, _ beats: [Int64]?) -> [Double] {
      let lights = PartyLights.at(beatsUs: beats, effectTimeUs: us)
      return [lights.step, lights.mix, lights.phase]
    }
    let beats: [Int64] = [1_000_000, 1_500_000, 1_600_000]
    let cases: [(Int64, [Int64]?, [Double])] = [
      // All through: a new colour every 1.5 s, blended over 200 ms.
      (0, nil, [0, 1, 0]),
      (1_600_000, nil, [1, 0.5, 1.6]),
      // Before the first beat the first colours move on.
      (500_000, beats, [0, 1, 0.5]),
      // Each beat brings new colours and turns the movement round.
      (1_100_000, beats, [1, 0.5, 0.9]),
      // A beat 100 ms later cuts the blend to 100 ms.
      (1_550_000, beats, [2, 0.5, 0.55]),
      (2_000_000, beats, [3, 1, 0.2]),
    ]
    for (us, beats, expected) in cases {
      let got = at(us, beats)
      for k in 0..<3 {
        XCTAssertEqual(got[k], expected[k], accuracy: 1e-9, "\(us) us, value \(k)")
      }
    }
  }

  func testLightningFlashesOncePerStrikeAndFadesBack() {
    let strikes: [Int64] = [500_000, 2_000_000]
    XCTAssertNil(LightningStrikes.index(strikesUs: strikes, effectTimeUs: 400_000))
    XCTAssertEqual(LightningStrikes.index(strikesUs: strikes, effectTimeUs: 600_000), 0)
    XCTAssertEqual(LightningStrikes.index(strikesUs: strikes, effectTimeUs: 2_000_000), 1)
    XCTAssertEqual(LightningStrikes.flash(intensity: 0.8, sinceUs: 0), 0.8, accuracy: 1e-9)
    XCTAssertEqual(
      LightningStrikes.flash(intensity: 0.8, sinceUs: 160_000), 0.8 * exp(-1.0) * (1 - 160.0 / 700),
      accuracy: 1e-9)
    XCTAssertEqual(LightningStrikes.flash(intensity: 0.8, sinceUs: 700_000), 0)
    XCTAssertEqual(LightningStrikes.bolt(intensity: 0.8, sinceUs: 30_000), 0.87, accuracy: 1e-9)
    XCTAssertEqual(LightningStrikes.bolt(intensity: 0.8, sinceUs: 135_000), 0.435, accuracy: 1e-9)
    XCTAssertEqual(LightningStrikes.bolt(intensity: 0.8, sinceUs: 210_000), 0)
    XCTAssertEqual(LightningStrikes.bolt(intensity: 0, sinceUs: 0), 0)
  }

  func testLensFlareDrawsWhatTheAndroidShaderDraws() {
    let warm = LensFlareVideoEffect.defaultColor
    let cases: [(intensity: Double, color: Int64, size: Double, sensitivity: Double)] = [
      (1.0, warm, 1, 0.5), (0.6, 0xFF80_C0FF, 1.6, 0.9), (0.9, warm, 0.6, 0.2),
    ]
    let light = lensFlareLight()
    // The test frame is brightest in its top right corner, where its red and
    // green both rise towards 1.
    XCTAssertGreaterThan(light.x, 0.6 * Double(width))
    XCTAssertGreaterThan(light.y, 0.6 * Double(height))
    for (intensity, color, size, sensitivity) in cases {
      let effect = LensFlareVideoEffect(params: [
        "intensity": intensity, "color": color, "size": size, "sensitivity": sensitivity,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.lensFlare(
          px, py, intensity: intensity, color: self.rgb(color), size: size,
          sensitivity: sensitivity, light: light)
      }
      let difference = compare(effect, seconds: 0, expected)
      // Half-float filtering and fast-math exponentials move the light by a
      // fraction of a pixel, which only the one-pixel streak and the star's
      // spokes show. Moving the light by a pixel, or a change to the flare's
      // parts, moves far more.
      XCTAssertLessThan(difference.share, 0.004, "intensity \(intensity)")
      XCTAssertLessThan(difference.worst, 0.05, "intensity \(intensity)")
    }
  }

  func testLensFlareFindsALightOfAFewPixels() {
    // A dark frame with one light of 3 by 3 pixels, its centre that of the
    // pixel (102, 38) counted from the bottom left: far from any regular
    // grid of sample points the frame could be searched at instead.
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let lit = (101...103).contains(x) && (37...39).contains(y)
        let i: Int = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[i + k] = lit ? 1 : 0.05 }
      }
    }
    let dark = CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4), bytesPerRow: width * 16,
      size: CGSize(width: width, height: height), format: .RGBAf, colorSpace: nil)
    let effect = LensFlareVideoEffect(params: ["intensity": 1.0])

    let output = effect.render(dark, history: [], timeUs: 0, effectTimeUs: 0)

    var drawn = [Float](repeating: 0, count: width * height * 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: dark.extent, format: .RGBAf, colorSpace: nil)
    }
    func lit(_ x: Int, _ y: Int) -> Double {
      let i: Int = ((height - 1 - y) * width + x) * 4
      return luma([Double(drawn[i]), Double(drawn[i + 1]), Double(drawn[i + 2])])
    }
    // The flare's glow and streak spread evenly around the light, eight
    // pixels out to each side.
    XCTAssertGreaterThan(lit(94, 38), 0.3)
    XCTAssertGreaterThan(lit(102, 46), 0.3)
    XCTAssertEqual(lit(94, 38), lit(110, 38), accuracy: 0.01)
    XCTAssertEqual(lit(102, 30), lit(102, 46), accuracy: 0.01)
  }

  func testLensFlareSkipsAFrameItHasFadedOutOf() {
    let effect = LensFlareVideoEffect(params: [
      "intensity": 1.0, "fadeInUs": 1_000_000, "durationUs": 3_000_000,
    ])

    XCTAssertTrue(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 0) === frame)
    XCTAssertFalse(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 500_000) === frame)
  }

  func testPoliceLightsDrawWhatTheAndroidShaderDraws() {
    let red = PoliceLightsVideoEffect.defaultLeft
    let blue = PoliceLightsVideoEffect.defaultRight
    let strikes: [Int64] = [0, 500_000, 1_000_000]
    let cases: [(intensity: Double, seconds: Double, left: Int64, right: Int64, spread: Double)] = [
      (1.0, 0.1, red, blue, 1), (0.7, 0.62, red, blue, 1), (0.9, 0.47, red, blue, 1),
      (0.8, 1.2, 0xFFFF_A000, 0xFFFF_A000, 1.7),
    ]
    for (intensity, seconds, left, right, spread) in cases {
      let effect = PoliceLightsVideoEffect(params: [
        "intensity": intensity, "strikesUs": strikes, "color": left, "color2": right,
        "size": spread,
      ])
      let pulse = PoliceLightsPulses.at(
        strikesUs: strikes, effectTimeUs: Int64(seconds * 1_000_000))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.policeLights(
          px, py, intensity: intensity, pulse: pulse, left: self.rgb(left),
          right: self.rgb(right), spread: spread)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testPoliceLightsTakeTurnsAndFlashOncePerStrike() {
    XCTAssertEqual(PoliceLightsPulses.lit(sinceUs: -1), 0)
    XCTAssertEqual(PoliceLightsPulses.lit(sinceUs: 25_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(PoliceLightsPulses.lit(sinceUs: 100_000), 1)
    XCTAssertEqual(PoliceLightsPulses.lit(sinceUs: 275_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(PoliceLightsPulses.lit(sinceUs: 400_000), 0)
    let strikes: [Int64] = [0, 500_000, 1_000_000]
    let cases: [(Int64, [Double])] = [
      (100_000, [1, 0]), (600_000, [0, 1]), (1_100_000, [1, 0]), (1_500_000, [0, 0]),
    ]
    for (us, expected) in cases {
      XCTAssertEqual(PoliceLightsPulses.at(strikesUs: strikes, effectTimeUs: us), expected, "\(us) us")
    }
    XCTAssertEqual(PoliceLightsPulses.at(strikesUs: [400_000], effectTimeUs: 300_000), [0, 0])
    // A light keeps going dark while the other side comes on.
    let overlap = PoliceLightsPulses.at(strikesUs: [0, 333_334], effectTimeUs: 358_334)
    XCTAssertGreaterThan(overlap[0], 0)
    XCTAssertEqual(overlap[1], 0.5, accuracy: 1e-9)
  }

  func testAuroraDrawsWhatTheAndroidShaderDraws() {
    let cases:
      [(intensity: Double, seconds: Double, hue: Double, reach: Double, speed: Double)] = [
        (0.7, 0.0, 0, 0.45, 1), (1.0, 4.2, 0, 0.45, 1), (0.85, 3.1, 140, 0.7, 2.5),
        (1.0, 6.3, 300, 0.2, 0.5),
      ]
    for (intensity, seconds, hue, reach, speed) in cases {
      let effect = AuroraVideoEffect(params: [
        "intensity": intensity, "hue": hue, "reach": reach, "speed": speed,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.aurora(
          px, py, intensity: intensity, seconds: seconds, hue: hue, reach: reach, speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // Half-float textures round to about 0.0005; a change to a curtain's
      // edge, colours or rays moves far more.
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testFirelightDrawsWhatTheAndroidShaderDraws() {
    // Include the loop blend, saturated red and a case with no flicker.
    let cases:
      [(
        intensity: Double, seconds: Double, loop: Double, center: Double, color: Int64,
        reach: Double, flicker: Double, speed: Double
      )] = [
        (0.7, 0.0, 0, 0.35, 0xFFFF_8A2E, 0.55, 1, 1),
        (1.0, 2.6, 6.3, 0.35, 0xFFFF_8A2E, 0.55, 2, 3),
        (0.85, 5.9, 6.3, 0.1, 0xFF33_66FF, 0.9, 1.5, 0.5),
        (1.0, 6.3, 6.3, 0.6, 0xFFFF_D27A, 0.3, 2, 2),
        (1.0, 2.6, 6.3, 1, 0xFFFF_0000, 1, 2, 3),
        (1.0, 4.2, 0, 0.9, 0xFFFF_8A2E, 0.25, 0, 1),
      ]
    for (intensity, seconds, loop, center, color, reach, flicker, speed) in cases {
      let effect = FirelightVideoEffect(params: [
        "intensity": intensity, "durationUs": Int64(loop * 1_000_000), "centerX": center,
        "color": color, "reach": reach, "flicker": flicker, "speed": speed,
      ])
      let rgb: [Double] = [16, 8, 0].map { Double((color >> $0) & 0xFF) / 255 }
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.firelight(
          px, py, intensity: intensity, seconds: seconds, loop: loop, center: center,
          color: rgb, reach: reach, flicker: flicker, speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // Half-float textures round to about 0.0005; a change to the glow, the
      // grade or the flicker moves far more.
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testBlackLightDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, glow: Double)] = [
      (1.0, 1), (0.45, 1), (0.8, 2), (1.0, 0),
    ]
    for (intensity, glow) in cases {
      let effect = BlackLightVideoEffect(params: ["intensity": intensity, "glow": glow])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.blackLight(px, py, intensity: intensity, glow: glow)
      }
      let difference = compare(effect, seconds: 0, expected)
      // Half-float textures round to about 0.0005; a change to the grade, the
      // colours or the glow moves far more.
      XCTAssertLessThan(difference.worst, 0.004, "intensity \(intensity), glow \(glow)")
    }
  }

  func testBlackLightKeepsTheDarkVioletAndMakesTheBlueSquaresGlow() {
    // At the bottom left the frame is near black, apart from the
    // checkerboard's blue squares, which are bright and vivid.
    let plain = drawn(BlackLightVideoEffect(params: ["intensity": 1.0, "glow": 0]))
    func at(_ x: Int, _ y: Int) -> [Double] {
      let i: Int = (y * width + x) * 3
      return Array(plain[i..<(i + 3)])
    }
    let dark: [Double] = at(6, 6)
    XCTAssertGreaterThan(dark[2], 0.1, "dark parts stay visible")
    XCTAssertGreaterThan(dark[2], dark[0], "dark parts turn violet")
    XCTAssertGreaterThan(dark[0], dark[1], "dark parts turn violet")
    let blue: [Double] = at(18, 6)
    XCTAssertGreaterThan(blue[2], 0.9, "a vivid blue fluoresces")
    XCTAssertGreaterThan(blue[2], dark[2] + 0.5, "a vivid blue fluoresces")
    // The glow spills from the blue square onto the dark one beside it.
    let glowing = drawn(BlackLightVideoEffect(params: ["intensity": 1.0, "glow": 2]))
    let i: Int = (6 * width + 10) * 3
    XCTAssertGreaterThan(glowing[i + 2], plain[i + 2] + 0.05)
  }

  func testIntroOutroDrawsWhatTheAndroidShaderDraws() {
    let cases: [(Bool, Double, Double)] = [
      (false, 0.0, 0.3), (true, 0.45, 0.6), (true, 1.0, 1.15), (false, 0.8, 0.05),
    ]
    // The countdown is an intro only, and counts 3, 2, 1 over its window.
    let countdownCases: [(Bool, Double, Double)] = [
      (false, 0.0, 0.2), (false, 0.5, 0.75), (false, 1.0, 1.4),
    ]
    // At the moments above the TV is only its bright line, so two more catch
    // it while it squashes and stretches the picture.
    let tvCases: [(Bool, Double, Double)] = cases + [(true, 0.3, 0.4), (false, 0.3, 0.9)]
    // The later looks have no CPU copy: `effect_shader_copies_test.dart` holds
    // their kernel to the Android shader's source instead.
    for style in IntroOutroVideoEffect.Style.allCases
    where ![
      .eyes, .ink, .zipper, .burn, .fog, .wiper, .scratchCard, .balloons, .clouds, .petals,
    ].contains(style) {
      let shapes: [Double] = style == .circle ? [0, 1, 2, 3, 4, 5] : [0]
      let moments = style == .countdown ? countdownCases : style == .tv ? tvCases : cases
      for iris in shapes {
        for (ending, shape, seconds) in moments {
          let difference = introOutroDifference(
            style: style, ending: ending, shape: shape, seconds: seconds, iris: iris)
          // The bars' and the curtains' edges are a pixel wide, as are the
          // circle's at the bottom of the slider, the TV's line, the
          // countdown's strokes and scratch, the glitch's block edges, the
          // shutter's blade edges and their highlights, and the blinds' slat
          // edges; the curtain's folds turn on sines, and the focus and the
          // pixels add filtered taps; the GPU's float and filtering move a few
          // of them by more than 0.01, while a change to any look's shape,
          // colour or timing moves far more.
          XCTAssertLessThan(
            difference, 0.002,
            "\(style), ending \(ending), shape \(shape), \(seconds) s, iris \(iris)")
        }
      }
    }
  }

  /// The share of channels the kernel draws more than 0.01 away from the CPU
  /// copy, for an intro or outro of `style` `seconds` into a window of 1.2
  /// seconds, or of 1.5 for the countdown.
  private func introOutroDifference(
    style: IntroOutroVideoEffect.Style, ending: Bool, shape: Double, seconds: Double,
    iris: Double
  ) -> Double {
    let window: Double = style == .countdown ? 1.5 : 1.2
    let effect = IntroOutroVideoEffect(
      style: style, ending: ending,
      params: ["intensity": shape, "durationUs": Int64(window * 1_000_000), "iris": iris])
    let p: Double = min(1, seconds / window)
    let eased: Double = p * p * p * (p * (6 * p - 15) + 10)
    let amount: Double = ending ? eased : 1 - eased
    let speed: Double = 30 * p * p * (1 - p) * (1 - p) / 1.875
    let pull: Double = 60 * p * (1 - p) * (1 - 2 * p) / 5.7735027
    let trail: Double = 0.6 * speed + 0.4 * pull
    let swing: Double = ending ? trail : -trail
    let look = IntroOutroLook(
      amount: amount, shape: shape, swing: swing, progress: p, time: min(seconds, window),
      iris: iris)
    let expected = eachPixel { (px: Double, py: Double) -> [Double] in
      self.introOutro(px, py, style: style.rawValue, look)
    }
    return compare(effect, seconds: seconds, expected).share
  }

  func testIntroOutroOpensAndClosesAllTheWayOverItsWindow() {
    let intro = { (us: Int64) -> Double in
      IntroOutroProgress.amount(ending: false, durationUs: 2_000_000, effectTimeUs: us)
    }
    let outro = { (us: Int64) -> Double in
      IntroOutroProgress.amount(ending: true, durationUs: 2_000_000, effectTimeUs: us)
    }
    XCTAssertEqual(intro(0), 1, accuracy: 1e-12)
    XCTAssertEqual(intro(1_000_000), 0.5, accuracy: 1e-12)
    XCTAssertEqual(intro(2_000_000), 0, accuracy: 1e-12)
    XCTAssertEqual(outro(0), 0, accuracy: 1e-12)
    XCTAssertEqual(outro(1_000_000), 0.5, accuracy: 1e-12)
    XCTAssertEqual(outro(3_000_000), 1, accuracy: 1e-12)
    // A curtain's bottom rests at both ends, trails behind while it moves, and
    // swings a little past as it stops.
    let swing = { (ending: Bool, us: Int64) -> Double in
      IntroOutroProgress.swing(ending: ending, durationUs: 2_000_000, effectTimeUs: us)
    }
    XCTAssertEqual(swing(true, 0), 0, accuracy: 1e-12)
    XCTAssertEqual(swing(true, 2_000_000), 0, accuracy: 1e-12)
    XCTAssertGreaterThan(swing(true, 800_000), 0.5)
    XCTAssertEqual(swing(false, 800_000), -swing(true, 800_000), accuracy: 1e-12)
    XCTAssertLessThan(swing(true, 1_700_000), 0)
    // At no intensity, the look's first structure, it still covers the frame.
    let blackFade = IntroOutroVideoEffect(style: .fade, ending: false, params: ["intensity": 0])
    XCTAssertEqual(blackFade.values(effectTimeUs: 0), [1, 0, 0, 0, 0, 0, 0])
    // An open intro leaves the frame as it is; without a duration, the window
    // lasts what a new one does.
    let output = blackFade.render(
      frame, history: [], timeUs: 0, effectTimeUs: IntroOutroProgress.defaultDurationUs)
    XCTAssertTrue(output === frame)
    // It is fully open only at the end of its window: 10 ms before, it
    // still covers a little.
    XCTAssertNotNil(blackFade.values(effectTimeUs: 990_000))
  }

  func testIntroOutroCountdownIsAnIntroThatCountsOverASecondAndAHalf() {
    XCTAssertNil(IntroOutroVideoEffect.Style.countdown.outroId)
    for style in IntroOutroVideoEffect.Style.allCases where style != .countdown {
      XCTAssertEqual(
        style.outroId, style.introId.replacingOccurrences(of: "intro", with: "outro"), "\(style)")
    }
    // Without a duration, the countdown lasts half a second per number: half
    // way through, it is a quarter of a second into its 2, and it covers the
    // picture until its window ends.
    let countdown = IntroOutroVideoEffect(style: .countdown, ending: false, params: ["intensity": 0.5])
    XCTAssertEqual(countdown.values(effectTimeUs: 750_000), [0.5, 0.5, 6, -0.6, 0.5, 0.75, 0])
    XCTAssertNotNil(countdown.values(effectTimeUs: 1_490_000))
    XCTAssertNil(countdown.values(effectTimeUs: 1_500_000))
  }

  func testIntroOutroReadsTheShapeOfTheCircleAsAWholeShapeAndACircleWhenItIsMissing() {
    let cases: [([String: Any], Double)] = [
      ([:], 0), (["iris": 1], 1), (["iris": 2.4], 2), (["iris": 9], 5), (["iris": -1], 0),
      (["iris": Double.nan], 0), (["iris": "heart"], 0),
    ]
    for (params, iris) in cases {
      XCTAssertEqual(IntroOutroVideoEffect.readIris(params), iris, "\(params)")
    }
    let heart = IntroOutroVideoEffect(style: .circle, ending: true, params: ["iris": 1])
    XCTAssertEqual(heart.values(effectTimeUs: 500_000)?.last, 1)
  }

  func testParticlesDrawWhatTheAndroidShaderDraws() {
    let cases:
      [(intensity: Double, seconds: Double, scale: Double, speed: Double, wind: Double)] = [
        (1.0, 3.0, 1, 1, 0), (0.6, 17.25, 1, 1, 0), (0.8, 4.5, 1.8, 0.4, -0.7),
      ]
    // The later styles have no CPU copy: `effect_shader_copies_test.dart` holds
    // their kernel to the Android shader's source instead.
    let compared = ParticlesVideoEffect.Style.allCases.filter {
      ![.streamers, .dandelions, .bats, .starFlight, .colorPowder].contains($0)
    }
    for style in compared {
      for (intensity, seconds, scale, speed, wind) in cases {
        let effect = ParticlesVideoEffect(
          style: style,
          params: ["intensity": intensity, "size": scale, "speed": speed, "wind": wind])
        let look = ParticleLook(style: style.rawValue)
        let expected = eachPixel { (px: Double, py: Double) -> [Double] in
          self.particles(
            px, py, look: look, intensity: intensity, seconds: seconds, scale: scale, speed: speed,
            wind: wind)
        }
        let difference = compare(effect, seconds: seconds, expected)
        // The GPU's sine drifts from the CPU's at large angles, which moves a
        // few of the hard edges of the confetti and the butterflies by a
        // fraction of a pixel, by less than a tenth in colour; a change to any
        // particle's shape, place or colour moves far more.
        XCTAssertLessThan(
          difference.share, 0.004, "\(style), \(intensity), \(seconds) s, size \(scale)")
      }
    }
  }

  func testFireworksBurstNoMoreThanThreeTimesASecondAndOnTheBeat() {
    for speed in [0.25, 0.5, 1.0, 1.6, 2.0, 3.0, 4.0] {
      for k in 0..<200 {
        let spacing =
          FireworksShow.burstTime(k + 1, speed: speed) - FireworksShow.burstTime(k, speed: speed)
        XCTAssertGreaterThanOrEqual(spacing, 0.38 - 1e-9, "speed \(speed), burst \(k)")
      }
    }
    // So little intensity that every launch sends up a single rocket.
    let one = 1e-6
    // The first burst lands 0.448 s in, so its rocket is already rising.
    let first = FireworksShow.at(seconds: 0, speed: 1, intensity: one, beatsUs: nil)
    XCTAssertEqual(first[0], -0.448, accuracy: 1e-9)
    XCTAssertEqual(first[1], 0)
    XCTAssertEqual(first[2], FireworksShow.unused)
    // On the beat, the youngest first, at least as fast as real time.
    let beats: [Int64] = [0, 500_000, 1_000_000]
    let slow = FireworksShow.at(seconds: 1.2, speed: 0.5, intensity: one, beatsUs: beats)
    for (got, want) in zip(slow.prefix(6), [0.2, 2, 0.7, 1, 1.2, 0]) {
      XCTAssertEqual(got, want, accuracy: 1e-9)
    }
    XCTAssertEqual(slow[6], FireworksShow.unused)
    let fast = FireworksShow.at(seconds: 1.2, speed: 2, intensity: one, beatsUs: beats)
    for (got, want) in zip(fast.prefix(4), [0.4, 2, 1.4, 1]) {
      XCTAssertEqual(got, want, accuracy: 1e-9)
    }
    XCTAssertEqual(fast[4], FireworksShow.unused)
    // No more show than the shader has slots for: the youngest twelve.
    let crowded = FireworksShow.at(
      seconds: 1.55, speed: 1, intensity: one, beatsUs: (0..<30).map { Int64($0) * 100_000 })
    for slot in 0..<FireworksShow.slots {
      XCTAssertEqual(crowded[2 * slot + 1], Double(22 - slot))
    }
    // None at no intensity.
    let none = FireworksShow.at(seconds: 3.2, speed: 1, intensity: 0, beatsUs: nil)
    for slot in 0..<FireworksShow.slots {
      XCTAssertEqual(none[2 * slot], FireworksShow.unused)
    }
  }

  func testFireworksSendUpSalvosThatBurstTogetherAndNeverVanishMidAir() {
    for intensity in [0, 0.25, 0.5, 0.75, 1] {
      let rockets = (0..<1000).map { FireworksShow.rockets($0, intensity: intensity) }
      XCTAssertTrue(rockets.allSatisfy { (1...3).contains($0) })
      let average = Double(rockets.reduce(0, +)) / Double(rockets.count)
      XCTAssertEqual(average, 1 + 2 * intensity, accuracy: 0.01, "intensity \(intensity)")
    }
    // At full intensity a launch sends three rockets up together, each with
    // its own seed.
    let salvo = FireworksShow.at(
      seconds: FireworksShow.burstTime(3, speed: 1) + 0.25, speed: 1, intensity: 1, beatsUs: nil)
    let seeds = (0..<FireworksShow.slots)
      .filter { abs(salvo[2 * $0] - 0.25) < 1e-9 }
      .map { salvo[2 * $0 + 1] }
    XCTAssertEqual(seeds.sorted(), [3, 3.25, 3.5])
    // A rocket once drawn stays drawn until it has faded, even where the
    // launches crowd.
    let beats = (0..<40).map { Int64($0) * 333_334 }
    let shows: [(speed: Double, beatsUs: [Int64]?)] = [
      (0.25, nil), (1, nil), (4, nil), (1, beats), (2.5, beats),
    ]
    for show in shows {
      let pace = show.beatsUs == nil ? show.speed : max(show.speed, 1)
      var seen: [Double: (seconds: Double, age: Double)] = [:]
      for step in 0...600 {
        let seconds = Double(step) * 0.02
        let slots = FireworksShow.at(
          seconds: seconds, speed: show.speed, intensity: 1, beatsUs: show.beatsUs)
        var drawn: [Double: Double] = [:]
        for slot in 0..<FireworksShow.slots where slots[2 * slot] != FireworksShow.unused {
          drawn[slots[2 * slot + 1]] = slots[2 * slot]
        }
        for (seed, age) in drawn where seen[seed] == nil { seen[seed] = (seconds, age) }
        for (seed, first) in seen
        where first.age + (seconds - first.seconds) * pace < FireworksShow.burstLife - 1e-6 {
          XCTAssertNotNil(drawn[seed], "speed \(show.speed), rocket \(seed) at \(seconds) s")
        }
      }
    }
  }

  func testEmojiRainDrawsWhatTheAndroidShaderDraws() {
    let picture = emojiPicture()
    let cases:
      [(intensity: Double, seconds: Double, scale: Double, speed: Double, wind: Double,
        direction: Double)] = [
        (1.0, 3.0, 1, 1, 0, 1), (0.8, 7.5, 1.6, 0.6, -0.5, -1), (1.0, 12.25, 0.7, 2.2, 0.8, 1),
      ]
    for (intensity, seconds, scale, speed, wind, direction) in cases {
      let effect = EmojiRainVideoEffect(params: [
        "intensity": intensity, "size": scale, "speed": speed, "wind": wind,
        "direction": direction, "emoji": ["text": "🍕", "image": picture.png],
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.emojiRain(
          px, py, picture: picture.rgba, intensity: intensity, seconds: seconds, scale: scale,
          speed: speed, wind: wind, direction: direction)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.share, 0.002, "\(intensity), \(seconds) s, \(direction)")
    }
    // Without a picture it draws nothing at all.
    let blank = EmojiRainVideoEffect(params: ["intensity": 1, "emoji": ["text": "🍕"]])
    XCTAssertTrue(blank.render(frame, history: [], timeUs: 0, effectTimeUs: 0) === frame)
  }

  func testTiltShiftDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, focus: Double, band: Double, vertical: Bool)] = [
      (1.0, 0.5, 1, false), (0.45, 0.5, 1, false), (0.9, 0.3, 0.6, true),
    ]
    for (intensity, focus, band, vertical) in cases {
      let effect = TiltShiftVideoEffect(params: [
        "intensity": intensity, "focus": focus, "width": band, "orientation": vertical ? 1 : 0,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.tiltShift(
          px, py, intensity: intensity, focus: focus, band: band, vertical: vertical)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.003, "intensity \(intensity), focus \(focus), vertical \(vertical)")
    }
  }

  func testZoomBlurDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, center: [Double])] = [
      (1.0, [0.5, 0.5]), (0.45, [0.5, 0.5]), (0.8, [0.25, 0.7]),
    ]
    for (intensity, center) in cases {
      let effect = ZoomBlurVideoEffect(params: [
        "intensity": intensity, "centerX": center[0], "centerY": center[1],
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.zoomBlur(px, py, strength: intensity, center: center)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), centre \(center)")
    }
  }

  func testSpinBlurDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, center: [Double])] = [
      (1.0, [0.5, 0.5]), (0.45, [0.5, 0.5]), (0.8, [0.7, 0.3]),
    ]
    for (intensity, center) in cases {
      let effect = SpinBlurVideoEffect(params: [
        "intensity": intensity, "centerX": center[0], "centerY": center[1],
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.spinBlur(px, py, strength: intensity, center: center)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), centre \(center)")
    }
  }

  func testBassHitsDrawWhatTheAndroidShaderDraws() {
    let moved: [String: Any] = [
      "centerX": 0.3, "centerY": 0.7, "reach": 0.6, "shake": 2.0, "punch": 0.0, "fringe": 2.0,
    ]
    let cases: [(BassHitVideoEffect.Style, Double, Double, [String: Any])] = [
      (.shockwave, 1.0, 0.0, [:]), (.shockwave, 1.0, 0.12, [:]), (.shockwave, 0.6, 0.31, [:]),
      (.shockwave, 1.0, 0.15, moved), (.subwoofer, 1.0, 0.0, [:]), (.subwoofer, 1.0, 0.1, [:]),
      (.subwoofer, 0.6, 0.27, [:]), (.subwoofer, 1.0, 0.05, moved),
    ]
    for (style, intensity, seconds, look) in cases {
      var params: [String: Any] = ["intensity": intensity, "strikesUs": [0]]
      params.merge(look) { _, new in new }
      let effect = BassHitVideoEffect(style: style, params: params)
      let settings = HitLook(params, defaultColor: 0)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.bassHit(
          px, py, intensity: intensity, age: seconds, style: style.rawValue, look: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The ring magnifies the picture up to tenfold, which scales the GPU's
      // filtering and half-float rounding with it; a change to the ring, the
      // cone, the rattle or the fringes moves far more.
      XCTAssertLessThan(
        difference.share, 0.003, "\(style) at \(intensity), \(seconds) s, \(look)")
    }
  }

  func testHitsPlayOutOverTheirLengthAndThenLeaveThePictureAlone() {
    let hits: [Int64] = [200_000, 400_000, 1_500_000]
    let cases: [(Int64, Double?)] = [
      (0, nil), (199_999, nil), (200_000, 0), (300_000, 0.1), (400_000, 0),
      (799_999, 0.399999), (800_000, nil), (1_620_000, 0.12),
    ]
    for (time, expected) in cases {
      // Hits of 400 ms play a 500 ms animation, a quarter faster.
      let age = BassHits.age(
        hitsUs: hits, hitUs: 400_000, animationUs: 500_000, effectTimeUs: time)
      if let expected {
        XCTAssertEqual(age ?? -1, expected * 1.25, accuracy: 1e-6, "\(time) us")
      } else {
        XCTAssertNil(age, "\(time) us")
      }
    }
    XCTAssertEqual(BassHits.hit(["hitUs": 1_200_000], fallbackUs: 500_000), 1_200_000)
    XCTAssertEqual(BassHits.hit([:], fallbackUs: 500_000), 500_000)
    let effect = BassHitVideoEffect(
      style: .shockwave, params: ["intensity": 0.8, "strikesUs": [200_000]])
    let before = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 100_000)
    XCTAssertTrue(before === frame)
    let after = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 750_000)
    XCTAssertTrue(after === frame)
    let longer = BassHitVideoEffect(
      style: .shockwave, params: ["intensity": 0.8, "strikesUs": [200_000], "hitUs": 1_000_000])
    let still = longer.render(frame, history: [], timeUs: 0, effectTimeUs: 750_000)
    XCTAssertFalse(still === frame)
  }

  func testHeartbeatDrawsWhatTheAndroidShaderDraws() {
    let cases: [(Double, Double, [String: Any])] = [
      (1.0, 0.05, [:]), (1.0, 0.0, [:]), (0.6, 0.3, ["punch": 2.0]),
      (1.0, 0.13, ["punch": 0.0]),
    ]
    for (intensity, seconds, look) in cases {
      var params: [String: Any] = ["intensity": intensity, "strikesUs": [0]]
      params.merge(look) { _, new in new }
      let effect = HeartbeatVideoEffect(params: params)
      let punch = HitLook(params, defaultColor: 0).punch
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.heartbeat(
          px, py, intensity: intensity, pump: punch * HeartbeatPulse.pump(at: seconds),
          swell: HeartbeatPulse.swell(at: seconds))
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.worst, 0.01, "\(intensity), \(seconds) s, \(look)")
    }
  }

  func testHeartbeatPulsesAsTheAndroidAndDartPulsesDo() {
    // Worked out independently of all three; the Android and Dart tests pin
    // the same numbers, so the tile beats as the renderers do.
    let cases: [(Double, Double, Double)] = [
      (0.05, 0.9942659075715219, 0.9505087124623928),
      (0.13, 0.4369148613280988, 0.7881209991143356),
      (0.3, 0.6440563180737157, 0.9513610737876592),
      (0.62, 0.0011433453410998199, 0.019446034716361006),
    ]
    for (seconds, pump, swell) in cases {
      XCTAssertEqual(HeartbeatPulse.pump(at: seconds), pump, accuracy: 1e-12, "\(seconds) s")
      XCTAssertEqual(HeartbeatPulse.swell(at: seconds), swell, accuracy: 1e-12, "\(seconds) s")
    }
    for seconds in [-0.1, 0, 0.7, 0.8] {
      XCTAssertEqual(HeartbeatPulse.pump(at: seconds), 0, accuracy: 1e-12, "\(seconds) s")
      XCTAssertEqual(HeartbeatPulse.swell(at: seconds), 0, accuracy: 1e-12, "\(seconds) s")
    }
  }

  func testHeartbeatFinishesBeforeTheNextBeatStarts() throws {
    let effect = HeartbeatVideoEffect(params: ["intensity": 1.0, "strikesUs": [0, 400_000]])
    let dub = try XCTUnwrap(effect.values(effectTimeUs: 170_000))
    XCTAssertGreaterThan(dub[1], 0.6)

    let boundary = try XCTUnwrap(effect.values(effectTimeUs: 399_999))
    XCTAssertEqual(boundary[1], 0, accuracy: 1e-6)
    XCTAssertEqual(boundary[2], 0, accuracy: 1e-6)
    XCTAssertEqual(effect.values(effectTimeUs: 400_000), [1, 0, 0])

    // No next beat: the last beat still gets its full configured length.
    let lastDub = try XCTUnwrap(effect.values(effectTimeUs: 700_000))
    XCTAssertEqual(lastDub[1], HeartbeatPulse.pump(at: 0.3), accuracy: 1e-12)
    XCTAssertEqual(lastDub[2], HeartbeatPulse.swell(at: 0.3), accuracy: 1e-12)
  }

  func testHeartbeatKeepsItsVignetteBetweenBeats() {
    // Before the first beat the picture is not pumped, but the vignette is
    // there, as on a beat at rest.
    let effect = HeartbeatVideoEffect(params: ["intensity": 1.0, "strikesUs": [500_000]])
    let expected = eachPixel { (px: Double, py: Double) -> [Double] in
      self.heartbeat(px, py, intensity: 1, pump: 0, swell: 0)
    }
    let difference = compare(effect, seconds: 0.1, expected)
    XCTAssertLessThan(difference.worst, 0.01)
    let still = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 100_000)
    XCTAssertFalse(still === frame)
  }

  func testBlastsDrawWhatTheAndroidShaderDraws() {
    let moved: [String: Any] = [
      "centerX": 0.65, "centerY": 0.3, "reach": 0.5, "shake": 0.5, "punch": 2.0,
      "color": 0xFF33_CC66,
    ]
    let cases: [(BlastVideoEffect.Style, Double, Double, [String: Any])] = [
      (.plasma, 1.0, 0.05, [:]), (.plasma, 0.8, 0.3, [:]), (.plasma, 1.0, 0.25, moved),
      (.energy, 1.0, 0.17, [:]), (.energy, 0.6, 0.5, [:]), (.energy, 1.0, 0.2, moved),
      (.smoke, 1.0, 0.3, [:]), (.smoke, 0.7, 0.6, [:]), (.smoke, 1.0, 0.35, moved),
    ]
    for (style, intensity, seconds, look) in cases {
      var params: [String: Any] = ["intensity": intensity, "strikesUs": [0]]
      params.merge(look) { _, new in new }
      let effect = BlastVideoEffect(style: style, params: params)
      let settings = HitLook(params, defaultColor: style.defaultColor)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.blast(
          px, py, intensity: intensity, age: seconds, style: style.rawValue, look: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The liquid bends the picture by its slope, which the GPU's filtering
      // and float rounding shift a little, most where the picture has sharp
      // edges; a change to the ring, the liquid, the arcs, the smoke or the
      // glow moves far more.
      XCTAssertLessThan(
        difference.share, 0.005, "\(style) at \(intensity), \(seconds) s, \(look)")
    }
  }

  func testReadsTheLookWithinRangeAndEachStyleItsOwnColour() {
    let look = HitLook(
      ["centerX": 1.4, "centerY": -1, "reach": 0.05, "shake": 3, "color": 0xFF00_80FF],
      defaultColor: 0)
    XCTAssertEqual(look.centerX, 1)
    XCTAssertEqual(look.centerY, 0)
    XCTAssertEqual(look.reach, 0.2)
    XCTAssertEqual(look.shake, 2)
    XCTAssertEqual(look.punch, 1)
    XCTAssertEqual(look.color, [0, 128.0 / 255, 1])
    let plasma = HitLook([:], defaultColor: BlastVideoEffect.Style.plasma.defaultColor)
    XCTAssertEqual(plasma.color, [76.0 / 255, 191.0 / 255, 1])
  }

  func testBlastsPlayOutOverTheirLengthAfterEachStrike() {
    let blast = BlastVideoEffect(
      style: .plasma, params: ["intensity": 0.8, "strikesUs": [100_000]])
    XCTAssertFalse(blast.render(frame, history: [], timeUs: 0, effectTimeUs: 899_999) === frame)
    XCTAssertTrue(blast.render(frame, history: [], timeUs: 0, effectTimeUs: 900_000) === frame)
    let short = BlastVideoEffect(
      style: .plasma, params: ["intensity": 0.8, "strikesUs": [100_000], "hitUs": 300_000])
    XCTAssertTrue(short.render(frame, history: [], timeUs: 0, effectTimeUs: 400_000) === frame)
    let effect = BlastVideoEffect(
      style: .energy, params: ["intensity": 0.8, "strikesUs": [100_000]])
    let before = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 50_000)
    XCTAssertTrue(before === frame)
    let without = BlastVideoEffect(style: .smoke, params: ["intensity": 0.8])
    let never = without.render(frame, history: [], timeUs: 0, effectTimeUs: 50_000)
    XCTAssertTrue(never === frame)
  }

  func testComicDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["size": 1.8, "outline": 1.6, "levels": 3]),
    ]
    for (intensity, settings) in cases {
      let effect = ComicVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.comic(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A pixel whose brightness lies right on the edge of a band can land in
      // either, on the GPU and here; a change to the bands, the dots or the
      // ink moves far more.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testSwirlDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, center: [Double], radius: Double, direction: Double)] = [
      (1.0, [0.5, 0.5], 1, 1), (0.45, [0.5, 0.5], 1, 1), (0.8, [0.3, 0.6], 1.4, -1),
    ]
    for (intensity, center, radius, direction) in cases {
      let effect = SwirlVideoEffect(params: [
        "intensity": intensity, "centerX": center[0], "centerY": center[1], "size": radius,
        "direction": direction,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.swirl(
          px, py, intensity: intensity, center: center, radius: radius, direction: direction)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.003, "intensity \(intensity), direction \(direction)")
    }
  }

  func testSwirlFollowsItsCentreAlongAPath() {
    // Half way between the path's second and third places, 0.1 s apart.
    let effect = SwirlVideoEffect(params: [
      "intensity": 0.8, "centerX": 0.1, "centerY": 0.9,
      "centerPath": [0.2, 0.2, 0.3, 0.6, 0.7, 0.4],
      "centerPathStepUs": 100_000,
    ])
    let expected = eachPixel { (px: Double, py: Double) -> [Double] in
      self.swirl(px, py, intensity: 0.8, center: [0.5, 0.5], radius: 1, direction: 1)
    }
    XCTAssertLessThan(compare(effect, seconds: 0.15, expected).worst, 0.003)
  }

  func testEffectCenterMovesAlongItsPathAndKeepsItsEnds() {
    let center = EffectCenter.read([
      "centerX": 0.5, "centerY": 0.5,
      "centerPath": [0.1, 0.2, 0.5, 0.6, 0.9, 0.2],
      "centerPathStepUs": 100_000,
    ])

    XCTAssertTrue(center.moves)
    let cases: [(Int64, [Double])] = [
      (-50_000, [0.1, 0.2]), (0, [0.1, 0.2]), (50_000, [0.3, 0.4]), (100_000, [0.5, 0.6]),
      (175_000, [0.8, 0.3]), (3_000_000, [0.9, 0.2]),
    ]
    for (effectTimeUs, expected) in cases {
      let at = center.at(effectTimeUs)
      XCTAssertEqual(at[0], expected[0], accuracy: 1e-9, "\(effectTimeUs) µs")
      XCTAssertEqual(at[1], expected[1], accuracy: 1e-9, "\(effectTimeUs) µs")
    }
  }

  func testEffectCenterSitsStillWithoutAPathItCanRead() {
    let unreadable: [[String: Any]] = [
      [:],
      ["centerPath": [0.1, 0.2, 0.3], "centerPathStepUs": 100_000],
      ["centerPath": [0.1, 0.2], "centerPathStepUs": 0],
      ["centerPath": "nope", "centerPathStepUs": 100_000],
    ]
    for params in unreadable {
      let center = EffectCenter.read(params.merging(["centerX": 0.3, "centerY": 0.4]) { $1 })

      XCTAssertFalse(center.moves)
      XCTAssertEqual(center.at(50_000), [0.3, 0.4])
    }
  }

  func testRippleDrawsWhatTheAndroidShaderDraws() {
    let cases:
      [(intensity: Double, seconds: Double, center: [Double], spacing: Double, speed: Double)] = [
      (1.0, 0.0, [0.5, 0.5], 1, 1), (0.6, 1.5, [0.5, 0.5], 1, 1), (0.8, 41.9, [0.5, 0.5], 1, 1),
      (0.7, 2.3, [0.2, 0.8], 1.8, 0.5),
    ]
    for (intensity, seconds, center, spacing, speed) in cases {
      let effect = RippleVideoEffect(params: [
        "intensity": intensity, "centerX": center[0], "centerY": center[1], "spacing": spacing,
        "speed": speed,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.ripple(
          px, py, intensity: intensity, seconds: seconds, center: center, spacing: spacing,
          speed: speed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The crests light the frame by up to 12%, which scales the GPU's
      // filtering and half-float rounding with it; a change to the rings, the
      // push or the light moves far more.
      XCTAssertLessThan(difference.worst, 0.004, "intensity \(intensity), \(seconds) s")
    }
  }

  func testFlutedGlassDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, rib: Double, angle: Double)] = [
      (1.0, 1, 0), (0.45, 1, 0), (0.9, 1.6, 35),
    ]
    for (intensity, rib, angle) in cases {
      let effect = FlutedGlassVideoEffect(params: [
        "intensity": intensity, "width": rib, "angle": angle,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.flutedGlass(px, py, intensity: intensity, rib: rib, angle: angle)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), angle \(angle)")
    }
  }

  func testFrostedGlassDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, frost: Double)] = [
      (1.0, 1), (0.45, 1), (0.8, 2.6), (1.0, 3),
    ]
    for (intensity, frost) in cases {
      let effect = FrostedGlassVideoEffect(params: ["intensity": intensity, "frost": frost])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.frostedGlass(px, py, intensity: intensity, frost: frost)
      }
      let difference = compare(effect, seconds: 0, expected)
      // The GPU and this copy part only where a read lands right on a cell
      // edge, a few channels a frame. At full frost the reads reach 13 px past
      // the frame's edges, which pins the mirror there.
      XCTAssertLessThan(difference.share, 0.0005, "intensity \(intensity), frost \(frost)")
      // A change to the milk or the sparkle moves each channel by less than
      // the 0.01 the share counts, but moves the mean well past where the GPU's
      // rounding leaves it.
      XCTAssertLessThan(difference.mean, 0.0005, "intensity \(intensity), frost \(frost)")
    }
  }

  func testTunnelDrawsWhatTheAndroidShaderDraws() {
    let cases: [(spiral: Bool, intensity: Double, seconds: Double)] = [
      (false, 1.0, 0), (false, 0.45, 0.7), (true, 1.0, 0), (true, 0.6, 1.3),
    ]
    for (spiral, intensity, seconds) in cases {
      let effect = TunnelVideoEffect(
        spiral: spiral, params: ["intensity": intensity, "periodUs": 2_000_000])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.tunnel(px, py, intensity: intensity, phase: seconds / 2, spiral: spiral)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // A pixel right on a copy's edge can land in either copy, on the GPU and
      // here, and in the very middle the copies shrink below a pixel; a change
      // to the copies' size, the zoom, the twist or the shadow moves far more.
      XCTAssertLessThan(
        difference.share, 0.004, "spiral \(spiral), intensity \(intensity), \(seconds) s")
    }
  }

  func testTunnelZoomsOutAtTheSpeedSet() {
    // Without a period from Dart, a tunnel twice as fast takes half the
    // natural step, and zooming out runs the phase backwards.
    let intensity = 0.6
    let periodUs = Int64(
      (Double(TunnelSteps.naturalPeriodUs(intensity: intensity)) / 2).rounded())
    let seconds = 0.7
    let phase = TunnelSteps.phase(
      periodUs: periodUs, beatsUs: nil, effectTimeUs: Int64(seconds * 1_000_000))
    XCTAssertGreaterThan(phase, 0)
    for spiral in [false, true] {
      let effect = TunnelVideoEffect(
        spiral: spiral, params: ["intensity": intensity, "speed": 2, "direction": -1])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.tunnel(px, py, intensity: intensity, phase: -phase, spiral: spiral)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(difference.share, 0.004, "spiral \(spiral)")
    }
  }

  func testTunnelStepsOnTheBeat() {
    let beats: [Int64] = [1_000_000, 1_200_000, 3_000_000]
    func phase(_ us: Int64) -> Double {
      TunnelSteps.phase(periodUs: 2_000_000, beatsUs: beats, effectTimeUs: us)
    }
    // Still before the first beat.
    XCTAssertEqual(phase(500_000), 0)
    // Halfway into the step the next beat cuts to 200 ms, eased out.
    XCTAssertEqual(phase(1_100_000), 0.875, accuracy: 1e-9)
    // Halfway into a 350 ms step when the next beat is further off.
    XCTAssertEqual(phase(1_375_000), 0.875, accuracy: 1e-9)
    // Settled one step deeper 350 ms after the last beat.
    XCTAssertEqual(phase(3_400_000), 0)
    // Without beats it zooms on steadily, one step per period.
    XCTAssertEqual(
      TunnelSteps.phase(periodUs: 2_000_000, beatsUs: nil, effectTimeUs: 4_500_000), 0.25,
      accuracy: 1e-9)
  }

  func testFisheyeAndPinchDrawWhatTheAndroidShaderDraws() {
    let cases: [(pinch: Bool, intensity: Double, center: [Double], size: Double?)] = [
      (false, 1.0, [0.5, 0.5], nil), (false, 0.45, [0.3, 0.2], 0.6),
      (true, 1.0, [0.5, 0.5], nil), (true, 0.7, [0.3, 0.2], 1.2), (true, 1.0, [0.8, 0.9], 1.5),
    ]
    for (pinch, intensity, center, size) in cases {
      var params: [String: Any] = [
        "intensity": intensity, "centerX": center[0], "centerY": center[1],
      ]
      if let size { params["size"] = size }
      let effect = FisheyeVideoEffect(pinch: pinch, params: params)
      // The pinch starts at a quarter of the diagonal, the fisheye at half.
      let radius = size ?? (pinch ? 0.5 : 1)
      let scale = (pinch ? -0.8 : 0.8) * intensity
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.fisheye(px, py, scale: scale, center: center, radius: radius)
      }
      let difference = compare(effect, seconds: 0, expected)
      // The bulge stretches the checkerboard's edges, which the GPU's
      // filtering rounds; a change to the mapping or the mirroring moves far
      // more.
      XCTAssertLessThan(
        difference.worst, 0.006, "pinch \(pinch), intensity \(intensity), \(center)")
    }
  }

  func testHeatHazeDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, wave: Double, speed: Double)] = [
      (1.0, 0, 1, 1), (0.6, 2.7, 1, 1), (0.9, 95.3, 1.6, 0.5), (1.0, 3.1, 0.5, 2),
    ]
    for (intensity, seconds, wave, speed) in cases {
      let effect = HeatHazeVideoEffect(params: [
        "intensity": intensity, "size": wave, "speed": speed,
      ])
      let rise = HeatHaze.rise(speed: speed, effectTimeUs: Int64(seconds * 1_000_000))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.heatHaze(px, py, intensity: intensity, rise: rise, wave: wave)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The haze pushes the checkerboard's sharp edges by fractions of a
      // pixel, which the GPU's filtering rounds; a change to the noise, the
      // push or its rise moves far more.
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(seconds) s, size \(wave)")
    }
  }

  func testHeatHazeRisesWithTheTimeSinceTheEffectStartedAtTheSpeedSet() {
    XCTAssertEqual(HeatHaze.rise(speed: 1, effectTimeUs: 0), [0, 0])
    XCTAssertEqual(HeatHaze.rise(speed: 1, effectTimeUs: 2_500_000), [10, 3.75])
    XCTAssertEqual(HeatHaze.rise(speed: 2, effectTimeUs: 2_500_000), [20, 7.5])
    XCTAssertEqual(HeatHaze.rise(speed: 0, effectTimeUs: 2_500_000), [0, 0])
    // 100 s rise 400 and 150 rows; the bands are past one repeat of the noise.
    XCTAssertEqual(HeatHaze.rise(speed: 1, effectTimeUs: 100_000_000), [144, 150])
  }

  func testShatteredGlassDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, center: [Double], size: Double, beat: Int)] = [
      (1.0, [0.5, 0.5], 1, 0), (0.45, [0.5, 0.5], 1, 0), (0.8, [0.3, 0.7], 1.6, 0),
      (1.0, [0.6, 0.4], 0.5, 2), (1.0, [0.5, 0.5], 2, 3),
    ]
    for (intensity, center, size, beat) in cases {
      // On the beat, right as the beat'th beat hits.
      let beats: [Int64] = [0, 1_000_000, 2_000_000, 3_000_000]
      var params: [String: Any] = [
        "intensity": intensity, "centerX": center[0], "centerY": center[1], "size": size,
      ]
      if beat > 0 { params["beatsUs"] = beats }
      let effect = ShatteredGlassVideoEffect(params: params)
      let cells = Double(ShatteredGlass.cracks(size: size))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.shatteredGlass(
          px, py, intensity: intensity, center: center, cells: cells, seed: Double(beat))
      }
      let difference = compare(effect, seconds: Double(beat), expected)
      // A pixel right on a crack's edge can land on either side of it, and
      // one right on a missing crack's place in either shard, on the GPU and
      // here; a change to the cracks, the shards or their shift moves far
      // more.
      XCTAssertLessThan(
        difference.share, 0.005, "intensity \(intensity), \(center), size \(size)")
    }
  }

  func testShatteredGlassBreaksAnewOnEachBeatAndMendsBetweenThem() {
    XCTAssertEqual(ShatteredGlass.cracks(size: 1), 14)
    XCTAssertEqual(ShatteredGlass.cracks(size: 0.5), 28)
    XCTAssertEqual(ShatteredGlass.cracks(size: 1.5), 9)
    XCTAssertEqual(ShatteredGlass.cracks(size: 2), 7)
    let beats: [Int64] = [200_000, 900_000, 1_400_000]
    XCTAssertEqual(ShatteredGlass.breakAt(beatsUs: nil, effectTimeUs: 5_000_000), 0)
    XCTAssertEqual(ShatteredGlass.breakAt(beatsUs: beats, effectTimeUs: 100_000), 0)
    XCTAssertEqual(ShatteredGlass.breakAt(beatsUs: beats, effectTimeUs: 1_399_999), 1)
    XCTAssertEqual(ShatteredGlass.breakAt(beatsUs: beats, effectTimeUs: 1_400_000), 2)
    let effect = ShatteredGlassVideoEffect(params: ["intensity": 0.8, "beatsUs": beats])
    // Whole before the first beat, broken on it, and whole again half a
    // second later.
    XCTAssertTrue(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 100_000) === frame)
    XCTAssertFalse(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 200_000) === frame)
    XCTAssertTrue(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 700_000) === frame)
    let allThrough = ShatteredGlassVideoEffect(params: ["intensity": 0.8])
    XCTAssertFalse(
      allThrough.render(frame, history: [], timeUs: 0, effectTimeUs: 100_000) === frame)
  }

  func testTinyPlanetDrawsWhatTheAndroidShaderDraws() {
    // Rolled up all the way, then halfway and barely through a 1 s fade in,
    // turned, spun a quarter of the way through its window, and small and
    // large in the tall frame.
    let cases: [(intensity: Double, size: Double, angle: Double, spin: Int, seconds: Double)] = [
      (1.0, 1, 0, 0, 2), (0.45, 1.6, 30, 0, 2), (0.8, 0.6, -90, 1, 1), (1.0, 1, 45, 0, 0.5),
      (0.7, 1, 0, 0, 0.25),
    ]
    for (intensity, size, angle, spin, seconds) in cases {
      let params: [String: Any] = [
        "intensity": intensity, "size": size, "angle": angle, "spin": spin,
        "durationUs": 4_000_000, "fadeInUs": 1_000_000,
      ]
      let effect = TinyPlanetVideoEffect(params: params)
      let effectTimeUs = Int64(seconds * 1_000_000)
      let rolled: Double = EffectFade.read(params).at(effectTimeUs)
      let turn: Double = TinyPlanetTurn(params: params).at(effectTimeUs, rolled: rolled)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.tinyPlanet(px, py, intensity: intensity, rolled: rolled, size: size, turn: turn)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // Next to the planet's core the whole bottom row runs round a few
      // pixels, so there a hair's difference in a pixel's direction crosses a
      // square of the checkerboard, on the GPU and here; a change to the
      // mapping moves far more.
      XCTAssertLessThan(difference.share, 0.005, "intensity \(intensity), \(seconds) s")
      XCTAssertLessThan(difference.mean, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testTinyPlanetSpinsWholeTurnsOverItsWindowAndStandsStillWithoutSpin() {
    let window: [String: Any] = ["durationUs": 6_000_000]
    XCTAssertEqual(TinyPlanetTurn(params: window).at(3_000_000), 0)
    XCTAssertEqual(
      TinyPlanetTurn(params: window.merging(["angle": 90]) { $1 }).at(0), .pi / 2, accuracy: 1e-9)
    let once = TinyPlanetTurn(params: window.merging(["spin": 1]) { $1 })
    XCTAssertEqual(once.at(3_000_000), .pi, accuracy: 1e-9)
    XCTAssertEqual(once.at(6_000_000), 0, accuracy: 1e-9)
    let back = TinyPlanetTurn(params: window.merging(["spin": 1, "direction": -1]) { $1 })
    XCTAssertEqual(back.at(1_500_000), 3 * .pi / 2, accuracy: 1e-9)
    XCTAssertEqual(TinyPlanetTurn(params: ["spin": 2]).at(1_500_000), .pi, accuracy: 1e-9)
    XCTAssertEqual(
      TinyPlanetTurn(params: window.merging(["spin": 9]) { $1 }).at(1_500_000), 3 * .pi / 2,
      accuracy: 1e-9)
    // Anticlockwise fade-in near t = 0 stays gently anticlockwise (no +2*pi jump).
    let earlyBack = back.at(60_000, rolled: 0.5)
    XCTAssertEqual(earlyBack, 2 * .pi - 2 * .pi * 0.01 * 0.5, accuracy: 1e-9)
    // Crossing an integer turn while rolled < 1 advances continuously.
    let fast = TinyPlanetTurn(params: window.merging(["spin": 3]) { $1 })
    let before = fast.at(3_990_000, rolled: 0.74)
    let after = fast.at(4_010_000, rolled: 0.74)
    XCTAssertEqual(after - before, 2 * .pi * 0.01 * 0.74, accuracy: 1e-6)
  }

  func testTinyPlanetKeepsSpinningSteadilyWhileTheSoundRollsOnlyTheAngle() {
    // Following a loud, a quiet and a silent sound late in its window, the
    // planet rolls to 1, 0.2 and 0, its angle with it, while its spin keeps
    // turning; scaled by the sound too, the quiet one would stand more than
    // two turns behind the loud one, and the silent one would stop.
    let effectTimeUs: Int64 = 4_900_000
    let spin = 2 * .pi * 3 * (Double(effectTimeUs) / 6_000_000)
    func wrapped(_ radians: Double) -> Double {
      radians - 2 * .pi * (radians / (2 * .pi)).rounded(.down)
    }
    for (level, angle) in [(1.0, Double.pi / 3), (0.2, Double.pi / 3 * 0.2), (0.0, 0.0)] {
      let effect = TinyPlanetVideoEffect(params: [
        "intensity": 1, "spin": 3, "angle": 60, "durationUs": 6_000_000,
        "soundLevels": [level], "soundLevelStepUs": 100_000,
      ])
      let values = effect.values(effectTimeUs: effectTimeUs)
      XCTAssertEqual(values?[1] ?? -1, level, accuracy: 1e-9, "level \(level)")
      XCTAssertEqual(values?[3] ?? -1, wrapped(angle + spin), accuracy: 1e-9, "level \(level)")
    }
  }

  func testHandheldSwayDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, seconds: Double, speed: Double, roll: Double, loopUs: Int64)] =
      [
        (1.0, 0, 1, 1, 6_300_000), (0.6, 2.3, 1, 1, 6_300_000), (1.0, 1.7, 2, 2, 3_000_000),
        (0.8, 0.4, 0.25, 0, 1_500_000),
      ]
    for (intensity, seconds, speed, roll, loopUs) in cases {
      let effect = HandheldSwayVideoEffect(params: [
        "intensity": intensity, "speed": speed, "roll": roll, "durationUs": loopUs,
      ])
      let sway = HandheldSway(loopUs: loopUs, speed: speed, roll: roll)
      let at = sway.at(Int64(seconds * 1_000_000)).map { $0 * intensity }
      let bound = sway.bound.map { $0 * intensity }
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        let q = self.handheldSwaySource(
          px, py, size: (Double(self.width), Double(self.height)), sway: at, bound: bound)
        return self.tap(q.x, q.y)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The sway moves the checkerboard's sharp edges by fractions of a pixel,
      // which the GPU's filtering rounds; a change to the move, the roll or
      // the zoom moves far more.
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(seconds) s, speed \(speed)")
    }
  }

  func testHandheldSwayMovesAndRollsAsTheKotlinAndDartSwaysDo() {
    // Worked out independently of all three; the Kotlin and Dart tests pin the
    // same numbers, so the tile sways as the renderers do.
    let sway = HandheldSway(loopUs: 6_300_000, speed: 1, roll: 1)
    let expected: [Double] = [0.0015288649057218378, -0.01025036732397785, 0.019858391371625754]
    let bound: [Double] = [0.0303, 0.02525, 0.035255650890285456]
    for c in 0..<3 {
      XCTAssertEqual(sway.at(1_234_567)[c], expected[c], accuracy: 1e-12)
      XCTAssertEqual(sway.bound[c], bound[c], accuracy: 1e-12)
    }
    let other = HandheldSway(loopUs: 2_000_000, speed: 1.5, roll: 0.5)
    let otherExpected: [Double] = [
      -0.014400219954924565, 0.024472138325193925, 0.010043468997558883,
    ]
    for c in 0..<3 {
      XCTAssertEqual(other.at(700_000)[c], otherExpected[c], accuracy: 1e-12)
    }
    // A window of unknown length loops over the longest video.
    XCTAssertEqual(
      HandheldSway(loopUs: 0, speed: 1, roll: 1).at(1_234_567),
      HandheldSway(loopUs: HandheldSway.defaultLoopUs, speed: 1, roll: 1).at(1_234_567))
  }

  func testHandheldSwayEndsEachLoopWhereItBegan() {
    for loopUs: Int64 in [1_500_000, 3_000_000, 6_300_000] {
      let sway = HandheldSway(loopUs: loopUs, speed: 1, roll: 1)
      for c in 0..<3 {
        XCTAssertEqual(sway.at(0)[c], sway.at(loopUs)[c], accuracy: 1e-12)
        XCTAssertEqual(sway.at(250_000)[c], sway.at(loopUs + 250_000)[c], accuracy: 1e-12)
      }
      // In between it does move.
      XCTAssertGreaterThan(abs(sway.at(loopUs / 2)[0] - sway.at(0)[0]), 1e-4)
    }
    // So the frames on either side of the seam match.
    let effect = HandheldSwayVideoEffect(params: ["intensity": 1, "durationUs": 3_000_000])
    let sway = HandheldSway(loopUs: 3_000_000, speed: 1, roll: 1)
    let start = sway.at(0)
    let first = eachPixel { (px: Double, py: Double) -> [Double] in
      let q = self.handheldSwaySource(
        px, py, size: (Double(self.width), Double(self.height)), sway: start,
        bound: sway.bound)
      return self.tap(q.x, q.y)
    }
    XCTAssertLessThan(compare(effect, seconds: 3, first).worst, 0.006)
  }

  func testHandheldSwayNeverShowsAnEdgeOfTheFrame() {
    let sizes: [(Double, Double)] = [(144, 256), (256, 144), (100, 100), (1080, 1920)]
    for (speed, roll) in [(1.0, 1.0), (2.0, 2.0), (0.25, 0.0)] {
      let sway = HandheldSway(loopUs: 3_000_000, speed: speed, roll: roll)
      for size in sizes {
        for t in stride(from: Int64(0), to: 3_000_000, by: 5_000) {
          for (px, py) in [(0, 0), (size.0, 0), (0, size.1), (size.0, size.1)] {
            let q = handheldSwaySource(px, py, size: size, sway: sway.at(t), bound: sway.bound)
            XCTAssertTrue(
              q.x >= -1e-9 && q.x <= size.0 + 1e-9 && q.y >= -1e-9 && q.y <= size.1 + 1e-9,
              "\(size), \(t) us, corner \(px), \(py)")
          }
        }
        // Only just enough: 12.5% on a portrait video at the default roll.
        XCTAssertLessThan(
          handheldSwayZoom(size: size, bound: sway.bound), roll > 1 ? 1.2 : 1.13, "\(size)")
      }
    }
  }

  func testSlowZoomDrawsWhatTheAndroidShaderDraws() {
    let cases: [(params: [String: Any], seconds: Double)] = [
      (["intensity": 1.0, "durationUs": 3_000_000], 1.5),
      (["intensity": 0.7, "durationUs": 6_300_000, "centerX": 0.1, "centerY": 0.9], 4),
      (
        [
          "intensity": 1.0, "durationUs": 2_000_000, "direction": -1, "centerX": 0.8,
          "centerY": 0.25,
        ], 0.5
      ),
      // Past its window it holds where it ended.
      (["intensity": 0.5, "durationUs": 3_000_000, "centerX": 0.3], 3.5),
    ]
    for (params, seconds) in cases {
      let effect = SlowZoomVideoEffect(params: params)
      let center = ShaderVideoEffect.readCenter(params)
      let zoom = SlowZoom(
        zoomIn: ShaderVideoEffect.readDirection(params) > 0, centerX: center[0],
        centerY: center[1])
      let windowUs = (params["durationUs"] as? NSNumber)?.int64Value ?? 0
      let at = zoom.at(
        progress: SlowZoom.progress(
          effectTimeUs: Int64(seconds * 1_000_000), windowUs: windowUs),
        strength: (params["intensity"] as? NSNumber)?.doubleValue ?? 0)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        let q = self.slowZoomSource(px, py, at: at)
        return self.tap(q.x, q.y)
      }
      // The zoom moves the checkerboard's sharp edges by fractions of a
      // pixel, which the GPU's filtering rounds; a change to the zoom or to
      // where it looks moves far more.
      XCTAssertLessThan(compare(effect, seconds: seconds, expected).worst, 0.006, "\(params)")
    }
  }

  func testSlowZoomZoomsTowardsAPointAFollowedObjectMovedItTo() {
    let moved = SlowZoom(zoomIn: true, centerX: 0.5, centerY: 0.5)
      .at(progress: 0.6, strength: 1, towards: [0.1, 0.9])
    let made = SlowZoom(zoomIn: true, centerX: 0.1, centerY: 0.9).at(progress: 0.6, strength: 1)

    XCTAssertEqual(moved, made)
  }

  func testSlowZoomZoomsAsTheKotlinAndDartZoomsDo() {
    // Worked out independently of all three; the Kotlin and Dart tests pin the
    // same numbers, so the tile zooms as the renderers do.
    let cases: [(zoom: SlowZoom, progress: Double, strength: Double, expected: [Double])] = [
      (
        SlowZoom(zoomIn: true, centerX: 0.5, centerY: 0.5), 0.3, 0.7,
        [1.054768990745257, 0.5, 0.5]
      ),
      // A point by the corner is pulled in until the zoomed picture covers the
      // frame.
      (
        SlowZoom(zoomIn: true, centerX: 0.1, centerY: 0.9), 0.6, 1,
        [1.2436293619019034, 0.4074285714285714, 0.5925714285714285]
      ),
      (
        SlowZoom(zoomIn: false, centerX: 0.8, centerY: 0.2), 0.25, 0.5,
        [1.1662970479002026, 0.5703125, 0.4296875]
      ),
    ]
    for (zoom, progress, strength, expected) in cases {
      let at = zoom.at(progress: progress, strength: strength)
      for k in 0..<3 { XCTAssertEqual(at[k], expected[k], accuracy: 1e-12) }
    }
    // It zooms over the effect's own window and holds before and after it; a
    // window of unknown length lasts the longest video.
    XCTAssertEqual(SlowZoom.progress(effectTimeUs: 2_000_000, windowUs: 4_000_000), 0.5)
    XCTAssertEqual(SlowZoom.progress(effectTimeUs: -300_000, windowUs: 4_000_000), 0)
    XCTAssertEqual(SlowZoom.progress(effectTimeUs: 5_000_000, windowUs: 4_000_000), 1)
    XCTAssertEqual(SlowZoom.progress(effectTimeUs: 3_150_000, windowUs: 0), 0.5, accuracy: 1e-12)
  }

  func testSlowZoomNeverShowsAnEdgeOfTheFrame() {
    let points: [Double] = [0, 0.1, 0.35, 0.5, 0.8, 1]
    for zoomIn in [true, false] {
      for x in points {
        for y in points {
          let zoom = SlowZoom(zoomIn: zoomIn, centerX: x, centerY: y)
          for strength in [0.2, 0.7, 1.0] {
            for step in 0...100 {
              let at = zoom.at(progress: Double(step) / 100, strength: strength)
              let half: Double = 0.5 / at[0]
              for middle in [at[1], at[2]] {
                XCTAssertGreaterThanOrEqual(middle - half, -1e-12, "\(zoomIn) \(x) \(y) \(step)")
                XCTAssertLessThanOrEqual(middle + half, 1 + 1e-12, "\(zoomIn) \(x) \(y) \(step)")
              }
            }
          }
        }
      }
    }
  }

  func testSpeedLinesDrawWhatTheAndroidShaderDraws() {
    let cases: [(params: [String: Any], seconds: Double)] = [
      (["intensity": 1.0, "durationUs": 6_300_000], 0.3),
      (
        [
          "intensity": 0.7, "color": 0xFFFF_3B30, "count": 96, "width": 1.5, "reach": 0.9,
          "centerX": 0.3, "centerY": 0.7, "durationUs": 2_000_000,
        ], 1.1
      ),
      (
        [
          "intensity": 1.0, "count": 16, "width": 0.4, "reach": 0.2, "speed": 2,
          "durationUs": 3_000_000,
        ], 2.95
      ),
      (["intensity": 0.9, "count": 64, "beatsUs": [0, 1_000_000]], 1.15),
      (["intensity": 1.0, "beatsUs": [0, 1_000_000], "centerX": 0.8], 1.03),
    ]
    for (params, seconds) in cases {
      let effect = SpeedLinesVideoEffect(params: params)
      let effectTimeUs = Int64(seconds * 1_000_000)
      let beats = BlurHits.beats(params)
      let lines = setting(params, "count", 48)
      let lineWidth = setting(params, "width", 1)
      let reach = setting(params, "reach", 0.55)
      let center = [setting(params, "centerX", 0.5), setting(params, "centerY", 0.5)]
      let color = settingColor(params, "color", 0xFFFF_FFFF)
      let intensity = setting(params, "intensity", 1)
      let clock = SpeedLines.clock(
        effectTimeUs: effectTimeUs, loopUs: Int64(setting(params, "durationUs", 0)),
        speed: setting(params, "speed", 1))
      let burst = SpeedLines.burst(beatsUs: beats, effectTimeUs: effectTimeUs)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        let cover = self.speedLinesCover(
          px, py, lines: lines, lineWidth: lineWidth, reach: reach, center: center,
          clock: clock, burst: burst)
        return self.mix(self.tap(px, py), color, cover * intensity)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The lines' soft edges are a pixel wide, where the GPU's single
      // precision rounds; a change to the lines, their rush or their fade
      // moves far more.
      XCTAssertLessThan(difference.worst, 0.01, "\(params), \(seconds) s")
    }
  }

  func testSpeedLinesCoverUnderAQuarterOfThePictureSoTheyDoNotFlash() {
    // White lines on black, as many, as thick and as long as they go: the
    // picture's mean is the share of it they cover.
    let black = CIImage(color: CIColor(red: 0, green: 0, blue: 0)).cropped(to: frame.extent)
    let fullest: [String: Any] = ["intensity": 1.0, "count": 96, "width": 1.5, "reach": 0.9]
    var onTheBeat = fullest
    onTheBeat["beatsUs"] = [0]
    var most: Double = 0
    for ms in stride(from: 0, through: 560, by: 20) {
      let effect = SpeedLinesVideoEffect(params: onTheBeat)
      most = max(most, meanRed(effect, on: black, effectTimeUs: Int64(ms) * 1_000))
    }
    let allTheTime = SpeedLinesVideoEffect(params: fullest)
    for ms in stride(from: 0, to: 2_000, by: 50) {
      most = max(most, meanRed(allTheTime, on: black, effectTimeUs: Int64(ms) * 1_000))
    }
    XCTAssertLessThan(most, 0.25)
    // They do draw.
    XCTAssertGreaterThan(most, 0.05)
  }

  func testSpeedLinesRushInOnEachBeatAndAreGoneBetweenThem() {
    let beats: [Int64] = [200_000, 900_000, 1_400_000]
    XCTAssertEqual(SpeedLines.burst(beatsUs: nil, effectTimeUs: 5_000_000), [-1, 0])
    XCTAssertEqual(SpeedLines.burst(beatsUs: beats, effectTimeUs: 199_999), [-1, 0])
    XCTAssertEqual(SpeedLines.burst(beatsUs: beats, effectTimeUs: 200_000), [0, 0])
    let later = SpeedLines.burst(beatsUs: beats, effectTimeUs: 1_300_000)
    XCTAssertEqual(later[0], 0.4, accuracy: 1e-12)
    XCTAssertEqual(later[1], 1)
    let effect = SpeedLinesVideoEffect(params: ["intensity": 0.8, "beatsUs": beats])
    XCTAssertTrue(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 100_000) === frame)
    XCTAssertFalse(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 300_000) === frame)
    // Gone 0.56 s after the beat, before the next.
    XCTAssertTrue(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 800_000) === frame)
    XCTAssertFalse(effect.render(frame, history: [], timeUs: 0, effectTimeUs: 950_000) === frame)
  }

  func testSpeedLinesFitAWholeNumberOfLivesIntoTheLoop() {
    // 6.3 s at 0.5 s a life is 12.6 lives: 13 fit.
    XCTAssertEqual(SpeedLines.clock(effectTimeUs: 0, loopUs: 6_300_000, speed: 1), [0, 13])
    XCTAssertEqual(
      SpeedLines.clock(effectTimeUs: 3_150_000, loopUs: 6_300_000, speed: 1), [6.5, 13])
    XCTAssertEqual(
      SpeedLines.clock(effectTimeUs: 6_300_000, loopUs: 6_300_000, speed: 1), [0, 13])
    XCTAssertEqual(
      SpeedLines.clock(effectTimeUs: 9_450_000, loopUs: 6_300_000, speed: 1), [6.5, 13])
    // Twice as fast, twice as many; at least one, however slow.
    let fast = SpeedLines.clock(effectTimeUs: 3_276_000, loopUs: 6_300_000, speed: 2)
    XCTAssertEqual(fast[0], 13, accuracy: 1e-9)
    XCTAssertEqual(fast[1], 25)
    XCTAssertEqual(SpeedLines.clock(effectTimeUs: 300_000, loopUs: 600_000, speed: 0.25), [0.5, 1])
    // A window of unknown length loops over the longest video.
    XCTAssertEqual(
      SpeedLines.clock(effectTimeUs: 1_000_000, loopUs: 0, speed: 1),
      SpeedLines.clock(effectTimeUs: 1_000_000, loopUs: SpeedLines.defaultLoopUs, speed: 1))
  }

  func testEightBitDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["size": 2.5, "levels": 4]),
    ]
    for (intensity, settings) in cases {
      let effect = EightBitVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.eightBit(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A cell whose colour lies right on a dither threshold can take either
      // level, on the GPU and here; a change to the cells, the dither or the
      // palette moves far more.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testCamcorderDrawsWhatTheAndroidShaderDraws() throws {
    // The grain steps through 64 patterns, 24 a second, and the REC's dot is
    // lit for half a second, then off for half a second.
    XCTAssertEqual(CamcorderVideoEffect.noiseFrame(effectTimeUs: 41_666), 0)
    XCTAssertEqual(CamcorderVideoEffect.noiseFrame(effectTimeUs: 41_667), 1)
    XCTAssertTrue(CamcorderVideoEffect.isLit(effectTimeUs: 499_999))
    XCTAssertFalse(CamcorderVideoEffect.isLit(effectTimeUs: 500_000))
    XCTAssertTrue(CamcorderVideoEffect.isLit(effectTimeUs: 1_000_000))
    let (glyphs, atlasWidth) = try glyphAtlas()
    XCTAssertEqual(atlasWidth, 228)
    // 02.12.2026 and 2026-03-05, as the Dart editor writes them.
    let dots: [Int] = [0, 2, 10, 1, 2, 10, 2, 0, 2, 6]
    let dashes: [Int] = [2, 0, 2, 6, 12, 0, 3, 12, 0, 5]
    let cases: [(intensity: Double, seconds: Double, settings: [String: Any])] = [
      (1.0, 0, ["stamp": dots]),
      (0.6, 2.6, ["stamp": dots, "grain": 2.5]),
      (0.15, 0.3, ["stamp": dashes, "rec": false, "color": 0xFFFF_B020]),
    ]
    for (intensity, seconds, settings) in cases {
      let effect = CamcorderVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let effectTimeUs = Int64(seconds * 1_000_000)
      let noiseFrame = CamcorderVideoEffect.noiseFrame(effectTimeUs: effectTimeUs)
      let lit = CamcorderVideoEffect.isLit(effectTimeUs: effectTimeUs)
      let stamp = (settings["stamp"] as? [Int]) ?? []
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.camcorder(
          px, py, intensity: intensity, noiseFrame: noiseFrame, lit: lit, stamp: stamp,
          glyphs: glyphs, glyphsWidth: atlasWidth, settings: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The grain hashes each pixel, and a hash right on a whole number wraps
      // to either end, on the GPU and here; a change to the softness, the
      // colour, the grain, the REC or the stamp moves far more.
      XCTAssertLessThan(difference.share, 0.003, "intensity \(intensity), \(seconds) s")
    }
    // A stamp the atlas cannot draw whole is left out.
    XCTAssertEqual(
      CamcorderVideoEffect.readStamp(["stamp": [1, 19]]), [Double](repeating: -1, count: 12))
  }

  /// The camcorder's glyph atlas as the kernels read it: the app's asset,
  /// rendered without a colour space, its first row the glyphs' top. Each
  /// texel's red and green, and the atlas's width.
  private func glyphAtlas() throws -> (glyphs: [[Double]], width: Int) {
    let atlas = try XCTUnwrap(CamcorderVideoEffect.glyphs())
    XCTAssertEqual(atlas.extent.height, 16)
    let atlasWidth = Int(atlas.extent.width)
    let atlasHeight = Int(atlas.extent.height)
    var pixels = [Float](repeating: 0, count: atlasWidth * atlasHeight * 4)
    pixels.withUnsafeMutableBytes {
      context.render(
        atlas, toBitmap: $0.baseAddress!, rowBytes: atlasWidth * 16,
        bounds: atlas.extent, format: .RGBAf, colorSpace: nil)
    }
    let glyphs: [[Double]] = (0..<atlasWidth * atlasHeight).map {
      [Double(pixels[$0 * 4]), Double(pixels[$0 * 4 + 1])]
    }
    return (glyphs, atlasWidth)
  }

  func testHandheldDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]),
      (0.8, ["size": 2.2, "pixelGrid": 1.8, "color": 0xFFE0_E0E0, "color2": 0xFF20_2040]),
    ]
    for (intensity, settings) in cases {
      let effect = HandheldVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.handheld(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A pixel whose brightness lies right on a dither threshold can take
      // either shade, on the GPU and here; a change to the pixels, the
      // dither, the shades or the gaps moves far more.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testFilmBurnDrawsWhatTheAndroidShaderDraws() {
    // The holes grow over the effect's window, three seconds without one, and
    // the seed picks one of 256 arrangements.
    XCTAssertEqual(FilmBurnVideoEffect.readWindow([:]), 3_000_000)
    XCTAssertEqual(FilmBurnVideoEffect.readWindow(["durationUs": 0]), 3_000_000)
    XCTAssertEqual(FilmBurnVideoEffect.readWindow(["durationUs": 1_200_000]), 1_200_000)
    XCTAssertEqual(FilmBurnVideoEffect.readSeed(["seed": 300]), 44)
    XCTAssertEqual(FilmBurnVideoEffect.readSeed(["seed": -1]), 255)
    XCTAssertEqual(FilmBurnVideoEffect.progress(effectTimeUs: 750_000, windowUs: 3_000_000), 0.25)
    XCTAssertEqual(FilmBurnVideoEffect.progress(effectTimeUs: 4_000_000, windowUs: 3_000_000), 1)
    let cases: [(intensity: Double, seconds: Double, settings: [String: Any])] = [
      (1.0, 1.5, [:]),
      (0.7, 2.7, ["seed": 42, "durationUs": 3_000_000]),
      (0.4, 0.8, ["seed": 7, "durationUs": 1_000_000]),
    ]
    for (intensity, seconds, settings) in cases {
      let params: [String: Any] = settings.merging(["intensity": intensity]) { $1 }
      let effect = FilmBurnVideoEffect(params: params)
      let windowUs: Int64 = FilmBurnVideoEffect.readWindow(params)
      let progress: Double = FilmBurnVideoEffect.progress(
        effectTimeUs: Int64(seconds * 1_000_000), windowUs: windowUs)
      let seed: Double = FilmBurnVideoEffect.readSeed(params)
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.filmBurn(
          px, py, intensity: intensity, progress: progress, seconds: seconds, seed: seed)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // A pixel right on a hole's front can fall either side of it, on the
      // GPU and here; a change to the holes, the rim or the scorch moves far
      // more.
      XCTAssertLessThan(difference.share, 0.005, "intensity \(intensity), \(seconds) s")
    }
  }

  func testLedWallDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.6, ["size": 2.5]), (0.9, ["size": 1.8]),
    ]
    for (intensity, settings) in cases {
      let effect = LedWallVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.ledWall(px, py, intensity: intensity, size: self.setting(settings, "size", 1))
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testCctvDrawsWhatTheAndroidShaderDraws() throws {
    // The day, a space and the clock, which runs on by whole seconds and
    // wraps at midnight; without a time of day there is no timestamp.
    let line: [Double] = CctvVideoEffect.line(
      date: [0, 2, 10], time: 86_398, effectTimeUs: 1_500_000)
    XCTAssertEqual(
      line, [0, 2, 10, -1, 2, 3, 18, 5, 9, 18, 5, 9, -2, -2, -2, -2, -2, -2, -2, -2])
    XCTAssertEqual(
      CctvVideoEffect.line(date: [], time: 86_399, effectTimeUs: 2_000_000).prefix(9),
      [0, 0, 18, 0, 0, 18, 0, 1, -2])
    XCTAssertEqual(
      CctvVideoEffect.line(date: [1], time: nil, effectTimeUs: 0),
      [Double](repeating: -2, count: 20))
    // A day the atlas cannot draw, or too long to leave room for the clock,
    // is left out; a time of day outside one day is none.
    XCTAssertEqual(CctvVideoEffect.readDate(["stamp": [1, 19]]), [])
    XCTAssertEqual(CctvVideoEffect.readDate(["stamp": [Int](repeating: 1, count: 12)]), [])
    XCTAssertEqual(CctvVideoEffect.readDate(["stamp": [2, 0, 12]]), [2, 0, 12])
    XCTAssertNil(CctvVideoEffect.readTime(["time": 86_400]))
    XCTAssertNil(CctvVideoEffect.readTime(["time": -1]))
    XCTAssertEqual(CctvVideoEffect.readTime(["time": 51_785]), 51_785)
    let (glyphs, atlasWidth) = try glyphAtlas()
    // 2026-03-05, as the Dart editor writes it, and 14:23:05.
    let dashes: [Int] = [2, 0, 2, 6, 12, 0, 3, 12, 0, 5]
    let cases: [(intensity: Double, seconds: Double, settings: [String: Any])] = [
      (1.0, 0, ["stamp": dashes, "time": 51_785]),
      (0.5, 2.6, ["time": 86_399, "grain": 2.5, "tint": 1.0]),
      (0.15, 0.3, ["stamp": dashes, "tint": 0.0]),
    ]
    for (intensity, seconds, settings) in cases {
      let params: [String: Any] = settings.merging(["intensity": intensity]) { $1 }
      let effect = CctvVideoEffect(params: params)
      let effectTimeUs = Int64(seconds * 1_000_000)
      let noiseFrame: Double = CamcorderVideoEffect.noiseFrame(effectTimeUs: effectTimeUs)
      let stamp: [Double] = CctvVideoEffect.line(
        date: CctvVideoEffect.readDate(params), time: CctvVideoEffect.readTime(params),
        effectTimeUs: effectTimeUs
      ).filter { $0 != CctvVideoEffect.empty }
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.cctv(
          px, py, intensity: intensity, noiseFrame: noiseFrame, stamp: stamp, glyphs: glyphs,
          glyphsWidth: atlasWidth, settings: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The noise hashes each pixel, and a hash right on a whole number wraps
      // to either end, on the GPU and here; a change to the lens, the grade,
      // the noise or the text moves far more.
      XCTAssertLessThan(difference.share, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testAnaglyphDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["offset": 2.2]),
    ]
    for (intensity, settings) in cases {
      let effect = AnaglyphVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.anaglyph(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testRisoDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["color": 0xFF20_C060, "color2": 0xFFE0_4010, "offset": 2.4]),
    ]
    for (intensity, settings) in cases {
      let effect = RisoVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.riso(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // Each ink's soft edge triples a filtering difference in the colour it
      // reads; a change to the inks, the grain pattern or the sideways offset
      // moves far more. The frame's red only varies across it and its grain
      // cells are single pixels, so the vertical offset and the grain size go
      // unseen here.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testColorSplashDrawsWhatTheAndroidShaderDraws() {
    // The frame's hues run from red through yellow to green where its blue is
    // off, and from cyan through blue to magenta where it is on. A pinkish
    // red at -19° keeps the reds above 0° and the magentas near -60°, so a
    // turn measured without wrapping round 0° shows; a blue with no softness
    // has a hard edge; a grey keeps no colour at all.
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.6, [:]),
      (1.0, ["color": 0xFFFF_0055, "range": 30, "softness": 15]),
      (0.8, ["color": 0xFF20_60FF, "range": 50, "softness": 0]),
      (1.0, ["color": 0xFFFF_0000, "range": 0, "softness": 0]),
      (1.0, ["color": 0xFF80_8080]),
    ]
    for (intensity, settings) in cases {
      let effect = ColorSplashVideoEffect(
        params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.colorSplash(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A hard edge flips the few pixels right on it; anywhere else only
      // half-float rounding and the kernels' guard against a grey's angle
      // differ. At Range 0 only exact matches keep their colour, so no pixel
      // sits on the edge and the exact reds must match too.
      if (settings["softness"] as? Int) == 0, (settings["range"] as? Int) != 0 {
        XCTAssertLessThan(difference.share, 0.002, "intensity \(intensity), \(settings)")
      } else {
        XCTAssertLessThan(difference.worst, 0.006, "intensity \(intensity), \(settings)")
      }
    }
  }

  func testStylizedLooksDrawWhatTheAndroidShaderDraws() {
    // Each pixel reads 32 glow taps, so each look runs at full and at one
    // partial intensity only. The frame's green ramp is bright enough at the
    // top for both looks to glow there.
    let cases: [(StylizedLookVideoEffect.Style, Double)] = [
      (.cyberpunk, 1.0), (.cyberpunk, 0.55), (.vaporwave, 1.0), (.vaporwave, 0.4),
    ]
    for (style, intensity) in cases {
      let effect = StylizedLookVideoEffect(style: style, params: ["intensity": intensity])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.stylizedLook(px, py, style: style.rawValue, intensity: intensity)
      }
      let difference = compare(effect, seconds: 0, expected)
      // Half-float textures round to about 0.0005; a change to the grade, the
      // tint ramp or the glow moves far more.
      XCTAssertLessThan(difference.worst, 0.004, "\(style), intensity \(intensity)")
    }
  }

  func testStylizedLooksRegisterUnderTheIdsTheEditorNames() {
    XCTAssertEqual(StylizedLookVideoEffect.Style.cyberpunk.id, "divine.cyberpunk")
    XCTAssertEqual(StylizedLookVideoEffect.Style.cyberpunk.rawValue, 0)
    XCTAssertEqual(StylizedLookVideoEffect.Style.vaporwave.id, "divine.vaporwave")
    XCTAssertEqual(StylizedLookVideoEffect.Style.vaporwave.rawValue, 1)
  }

  func testRainbowCycleDrawsWhatTheAndroidShaderDraws() {
    // No turn at the start leaves the frame as it is; the others turn its
    // reds, greens and blues, and pull the colours that would leave the range
    // towards grey.
    let cases: [(intensity: Double, seconds: Double, params: [String: Any])] = [
      (1.0, 0, [:]), (1.0, 1.25, [:]), (0.6, 3.3, [:]),
      (1.0, 2.1, ["speed": 3, "durationUs": 6_300_000]),
      (0.85, 4.7, ["speed": 0.4, "durationUs": 2_000_000]),
    ]
    for (intensity, seconds, params) in cases {
      let effect = RainbowCycleVideoEffect(
        params: params.merging(["intensity": intensity]) { $1 })
      let speed: Double = (params["speed"] as? NSNumber)?.doubleValue ?? 1
      let loop: Double = ((params["durationUs"] as? NSNumber)?.doubleValue ?? 0) / 1_000_000
      let angle: Double = RainbowCycle.angle(
        effectTimeUs: Int64(seconds * 1_000_000),
        turnsPerSecond: RainbowCycle.turnsPerSecond(speed: speed, loopSeconds: loop))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.rainbowCycle(px, py, intensity: intensity, angle: angle)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // Half-float textures round to about 0.0005; a turn the wrong way, or
      // a colour pulled towards the wrong grey, moves far more.
      XCTAssertLessThan(difference.worst, 0.003, "intensity \(intensity), \(seconds) s")
    }
  }

  func testRainbowCycleTurnsAWholeNumberOfTimesOverItsWindowWithinTheFlashCap() {
    XCTAssertEqual(RainbowCycle.maxTurnsPerSecond, 0.6, accuracy: 1e-12)
    // One turn every five seconds without a window; one turn over a 6.3 s
    // window, which holds 1.26; twice as fast, three, rounded from 2.52.
    XCTAssertEqual(RainbowCycle.turnsPerSecond(speed: 1, loopSeconds: 0), 0.2, accuracy: 1e-12)
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 1, loopSeconds: 6.3), 1 / 6.3, accuracy: 1e-12)
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 2, loopSeconds: 6.3), 3 / 6.3, accuracy: 1e-12)
    // At the fastest pace 3.2 s holds 1.92 turns; two would pass the cap.
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 3, loopSeconds: 3.2), 1 / 3.2, accuracy: 1e-12)
    // Where the pace asked for fits no whole turn, it turns once.
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 0.25, loopSeconds: 6.3), 1 / 6.3, accuracy: 1e-12)
    var fastest: Double = 0
    for windowMs in stride(from: 1, through: 10_000, by: 3) {
      for step in 0...44 {
        let speed: Double = 0.25 + Double(step) * 0.0625
        let rate: Double = RainbowCycle.turnsPerSecond(
          speed: speed, loopSeconds: Double(windowMs) / 1000)
        fastest = max(fastest, rate)
        XCTAssertLessThanOrEqual(rate, RainbowCycle.maxTurnsPerSecond + 1e-12, "\(speed), \(windowMs) ms")
        XCTAssertEqual(rate > 0, windowMs >= 1667, "\(speed), \(windowMs) ms: \(rate)")
        // Whole turns only, so the window ends where it began.
        let turns: Double = rate * Double(windowMs) / 1000
        XCTAssertEqual(turns, turns.rounded(), accuracy: 1e-9, "\(speed), \(windowMs) ms")
      }
    }
    XCTAssertEqual(fastest, RainbowCycle.maxTurnsPerSecond, accuracy: 1e-12)
    // The effect reads a speed past the catalog's as its fastest.
    let effect = RainbowCycleVideoEffect(params: ["intensity": 1.0, "speed": 10])
    let values = effect.values(effectTimeUs: 1_000_000)
    XCTAssertEqual(values?[1] ?? 0, 2 * Double.pi * 0.6, accuracy: 1e-9)
    // A 0.3 s video would loop a turning red more than three times a second:
    // there the hues stand still a third of the way round.
    let short = RainbowCycleVideoEffect(
      params: ["intensity": 1.0, "speed": 3, "durationUs": 300_000])
    for effectTimeUs: Int64 in [0, 150_000, 299_000] {
      XCTAssertEqual(
        short.values(effectTimeUs: effectTimeUs)?[1] ?? 0, 2 * Double.pi / 3, accuracy: 1e-12)
    }
    // Up to a second and two thirds, one whole turn would pass the cap; from
    // there on it turns.
    XCTAssertEqual(RainbowCycle.minCycleSeconds, 1 / 0.6, accuracy: 1e-12)
    XCTAssertEqual(RainbowCycle.turnsPerSecond(speed: 3, loopSeconds: 1.666), 0)
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 1, loopSeconds: RainbowCycle.minCycleSeconds), 0.6,
      accuracy: 1e-12)
  }

  func testRainbowCycleShowsAHueHeldStillAtFullStrengthWithoutItsFadesOrTheSound() {
    // Faded in over 0.1 s, a 0.3 s red loop would start each loop on the red
    // and turn away from it, a red change at every loop. Held still, neither
    // the fades nor the sound move it.
    let params: [String: Any] = [
      "intensity": 1.0, "speed": 3, "durationUs": 300_000, "fadeInUs": 100_000,
      "fadeOutUs": 100_000, "soundLevels": [0.0, 1.0, 0.0, 1.0], "soundLevelStepUs": 100_000,
    ]
    XCTAssertEqual(EffectFade.read(params).at(0), 0)
    let short = RainbowCycleVideoEffect(params: params)
    for effectTimeUs: Int64 in [0, 50_000, 150_000, 250_000, 299_000] {
      XCTAssertEqual(short.values(effectTimeUs: effectTimeUs)?[0] ?? 0, 1, "\(effectTimeUs) µs")
    }
    // A turning hue still fades in and out.
    let turning = RainbowCycleVideoEffect(params: [
      "intensity": 1.0, "durationUs": 2_000_000, "fadeInUs": 100_000, "fadeOutUs": 100_000,
    ])
    XCTAssertNil(turning.values(effectTimeUs: 0))
    XCTAssertEqual(turning.values(effectTimeUs: 50_000)?[0] ?? 0, 0.5, accuracy: 1e-9)
    XCTAssertEqual(turning.values(effectTimeUs: 1_000_000)?[0] ?? 0, 1, accuracy: 1e-12)
  }

  func testRainbowCycleDoesNotFollowTheSoundEvenWhenItsParamsCarrySoundLevels() {
    // Silence all through would hide an effect that followed the sound; the
    // rainbow cycle shows at full strength through it, since the sound's
    // pulses on top of its turning could flash a red.
    let params: [String: Any] = [
      "intensity": 1.0, "durationUs": 2_000_000, "soundLevels": [0.0, 0.0, 0.0],
      "soundLevelStepUs": 1_000_000,
    ]
    XCTAssertEqual(EffectFade.read(params).at(1_000_000), 0)
    let effect = RainbowCycleVideoEffect(params: params)
    for effectTimeUs: Int64 in [0, 1_000_000, 1_999_000] {
      XCTAssertEqual(effect.values(effectTimeUs: effectTimeUs)?[0] ?? 0, 1, "\(effectTimeUs) µs")
    }
  }

  func testRainbowCycleFitsTheTurnsAndroidFitsOnARoundingBoundary() {
    // 1.92 times the default pace over 3.90625 s holds exactly one and a half
    // turns, which round to two; `RainbowCycleSettingsTest` holds Android to
    // the same. One turn would stand half a turn round at the window's middle.
    XCTAssertEqual(
      RainbowCycle.turnsPerSecond(speed: 1.92, loopSeconds: 3.90625), 2 / 3.90625, accuracy: 1e-12)
    let effect = RainbowCycleVideoEffect(
      params: ["intensity": 1.0, "speed": 1.92, "durationUs": 3_906_250])
    let middle = effect.values(effectTimeUs: 1_953_125)?[1] ?? .nan
    XCTAssertEqual(cos(middle), 1, accuracy: 1e-9)
  }

  func testPaintDrawsWhatTheAndroidShaderDraws() {
    // Each of the 49 taps is slow on the CPU, so each style runs once.
    let cases: [(PaintVideoEffect.Style, Double, [String: Any])] = [
      (.watercolor, 1.0, [:]), (.oil, 0.45, [:]), (.watercolor, 0.8, ["size": 2.2]),
      (.oil, 0.9, ["size": 0.6]),
    ]
    for (style, intensity, settings) in cases {
      let effect = PaintVideoEffect(
        style: style, params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.paint(px, py, intensity: intensity, style: style.rawValue, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // The paper's grain hashes each pixel, and a hash right on a whole
      // number wraps to either end, on the GPU and here; a change to the
      // quadrants, their weights, the washes or the light moves far more.
      XCTAssertLessThan(difference.share, 0.002, "\(style), intensity \(intensity)")
    }
  }

  func testPencilSketchDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["density": 1.7, "outline": 0.4]),
    ]
    for (intensity, settings) in cases {
      let effect = PencilSketchVideoEffect(
        params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.pencilSketch(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testNeonEdgesDrawWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["width": 2.2, "single": 1, "color": 0xFFFF_30A0]),
    ]
    for (intensity, settings) in cases {
      let effect = NeonEdgesVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.neonEdges(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testStainedGlassDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["size": 1.8, "outline": 2.4]),
    ]
    for (intensity, settings) in cases {
      let effect = StainedGlassVideoEffect(
        params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.stainedGlass(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testAsciiDrawsWhatTheAndroidShaderDraws() throws {
    // The atlas as the kernel reads it: the app's asset, rendered without a
    // colour space, its first row the glyphs' top.
    let atlas = try XCTUnwrap(AsciiVideoEffect.glyphs())
    XCTAssertEqual(atlas.extent, CGRect(x: 0, y: 0, width: 240, height: 24))
    let atlasWidth = Int(atlas.extent.width)
    let atlasHeight = Int(atlas.extent.height)
    var pixels = [Float](repeating: 0, count: atlasWidth * atlasHeight * 4)
    pixels.withUnsafeMutableBytes {
      context.render(
        atlas, toBitmap: $0.baseAddress!, rowBytes: atlasWidth * 16,
        bounds: atlas.extent, format: .RGBAf, colorSpace: nil)
    }
    let glyphs: [Double] = (0..<atlasWidth * atlasHeight).map { Double(pixels[$0 * 4]) }
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.9, ["size": 1.7, "single": 1, "color": 0xFFFF_B020]),
    ]
    for (intensity, settings) in cases {
      let effect = AsciiVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.ascii(
          px, py, intensity: intensity, glyphs: glyphs, glyphsWidth: atlasWidth,
          settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A cell whose brightness lies right on the edge between two glyphs can
      // take either, on the GPU and here; a change to the cells, the glyphs
      // or the way the atlas is read moves far more.
      XCTAssertLessThan(difference.share, 0.005, "intensity \(intensity)")
    }
  }

  func testThermalDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["sensitivity": 0.85]),
    ]
    for (intensity, settings) in cases {
      let effect = ThermalVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.thermal(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testNightVisionDrawsWhatTheAndroidShaderDraws() {
    // The noise steps through 64 patterns, 24 a second.
    XCTAssertEqual(NightVisionVideoEffect.noiseFrame(effectTimeUs: 41_666), 0)
    XCTAssertEqual(NightVisionVideoEffect.noiseFrame(effectTimeUs: 41_667), 1)
    XCTAssertEqual(NightVisionVideoEffect.noiseFrame(effectTimeUs: 2_666_667), 0)
    let cases: [(Double, Double, Double, [String: Any])] = [
      (1.0, 0, 0, [:]), (0.6, 2.5, 60, [:]),
      (0.8, 0, 0, ["grain": 2.5, "color": 0xFFFF_9020]),
    ]
    for (intensity, seconds, noiseFrame, settings) in cases {
      let effect = NightVisionVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.nightVision(
          px, py, intensity: intensity, noiseFrame: noiseFrame, settings: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      // The noise hashes each pixel, and a hash right on a whole number
      // wraps to either end, on the GPU and here; a change to the phosphor,
      // the noise pattern, the scanlines or the corners moves far more.
      XCTAssertLessThan(difference.share, 0.002, "intensity \(intensity), \(seconds) s")
    }
  }

  func testXRayDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["color": 0xFFFF_D080]),
    ]
    for (intensity, settings) in cases {
      let effect = XRayVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.xRay(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testHologramDrawsWhatTheAndroidShaderDraws() {
    // Plain at the start, with the band above the top; halfway through its
    // first pass, between flickers; and in its first flicker, a little
    // jumped, dimmed and striped, with every setting moved.
    let cases: [(Double, Double, [String: Any])] = [
      (1.0, 0, [:]), (0.6, 1.575, [:]),
      (
        0.8, 0.2,
        ["flicker": 2, "fringe": 2, "scanlines": 0.5, "color": 0xFFFF_60C0],
      ),
    ]
    for (intensity, seconds, settings) in cases {
      let effect = HologramVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let clock = Hologram.clock(
        effectTimeUs: Int64(seconds * 1_000_000), loopUs: 0,
        flicker: setting(settings, "flicker", 1))
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.hologram(px, py, intensity: intensity, clock: clock, settings: settings)
      }
      let difference = compare(effect, seconds: seconds, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(seconds) s, \(settings)")
    }
  }

  func testHologramRollsAndFlickersAsOnAndroid() {
    // The values the Kotlin `HologramVideoEffectTest` pins, over 6.3 s.
    let loop: Int64 = 6_300_000
    func clock(_ at: Int64, _ flicker: Double = 1) -> [Double] {
      Hologram.clock(effectTimeUs: at, loopUs: loop, flicker: flicker)
    }
    XCTAssertEqual(clock(loop / 26)[0], 0.5, accuracy: 1e-5)
    XCTAssertEqual(clock(loop / 4)[1], 0.5, accuracy: 1e-9)
    let first = clock(200_000)
    XCTAssertEqual(first[3], 1 - 0.015 * 0.9, accuracy: 1e-9)
    XCTAssertEqual(first[4], 0.003 * 0.9, accuracy: 1e-9)
    XCTAssertEqual(first[5], 0.12 * 0.9, accuracy: 1e-9)
    let other = clock(3 * 525_000 + 200_000)
    XCTAssertEqual(other[4], -0.003 * 0.6, accuracy: 1e-9)
    XCTAssertEqual(other[6], 0.854, accuracy: 1e-9)
    XCTAssertEqual(clock(725_000)[3], 1)
    XCTAssertEqual(clock(200_000, 0), [first[0], first[1], 0, 1, 0, 0, 0])
    // A whole video loops without a jump, and a window shorter than a slot
    // never flickers.
    for (a, b) in zip(clock(200_000 + loop), first) {
      XCTAssertEqual(a, b, accuracy: 1e-9)
    }
    for at in stride(from: Int64(0), to: 400_000, by: 1_000) {
      XCTAssertEqual(Hologram.clock(effectTimeUs: at, loopUs: 400_000, flicker: 2)[3], 1)
    }
  }

  func testEmbossDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["depth": 2]), (1.0, ["depth": 0]),
    ]
    for (intensity, settings) in cases {
      let effect = EmbossVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.emboss(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testEmbossLightsTheSlopesThatFaceTheTopLeft() {
    // The checkerboard square from x 12 to 24 and y 24 to 36 is brighter than
    // its neighbours, so it stands up from the plate: its left and top edges
    // face the light, its right and bottom edges are turned away from it.
    let plate = drawn(EmbossVideoEffect(params: ["intensity": 1.0]))
    func at(_ x: Int, _ y: Int) -> Double {
      let i: Int = (y * width + x) * 3
      return luma(Array(plate[i..<(i + 3)]))
    }
    let middle: Double = at(18, 30)
    XCTAssertGreaterThan(at(12, 30), middle + 0.1, "left edge")
    XCTAssertGreaterThan(at(18, 35), middle + 0.1, "top edge")
    XCTAssertLessThan(at(23, 30), middle - 0.1, "right edge")
    XCTAssertLessThan(at(18, 24), middle - 0.1, "bottom edge")
    // Without depth the plate is flat across the edges.
    let flat = drawn(EmbossVideoEffect(params: ["intensity": 1.0, "depth": 0]))
    XCTAssertEqual(flat[(30 * width + 12) * 3], flat[(30 * width + 18) * 3], accuracy: 0.02)
  }

  func testBlueprintDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["sensitivity": 0.9, "density": 2]),
      (1.0, ["sensitivity": 0, "density": 0.5]),
    ]
    for (intensity, settings) in cases {
      let effect = BlueprintVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.blueprint(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testBlueprintDrawsOutlinesInPaleLinesOverAGridOnBluePaper() {
    // The checkerboard's squares are 12 pixels wide: x 12 lies on the edge
    // between two squares, x 20 and x 44 inside one, and the grid, 6 pixels
    // apart from the middle of the 144-pixel-wide frame, draws a brighter line
    // every 30 pixels, across x 41 and 42. Row 30 crosses no grid line.
    let blueprint = drawn(BlueprintVideoEffect(params: ["intensity": 1.0]))
    func at(_ x: Int, _ y: Int, in drawn: [Double]) -> [Double] {
      let i: Int = (y * width + x) * 3
      return Array(drawn[i..<(i + 3)])
    }
    let paper: [Double] = at(20, 30, in: blueprint)
    XCTAssertLessThan(paper[0], 0.1, "paper red")
    XCTAssertGreaterThan(paper[2], paper[0] + 0.2, "paper is blue")
    XCTAssertGreaterThan(at(12, 30, in: blueprint)[0], 0.4, "outline")
    let gridLine: Double = at(42, 30, in: blueprint)[0]
    XCTAssertGreaterThan(gridLine, at(44, 30, in: blueprint)[0] + 0.05, "grid line")
    // At the lowest sensitivity the checkerboard's faint edges draw no line.
    let plain = drawn(BlueprintVideoEffect(params: ["intensity": 1.0, "sensitivity": 0]))
    XCTAssertLessThan(at(12, 30, in: plain)[0], 0.15, "no outline")
  }

  func testPopArtDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["grid": 3]),
    ]
    for (intensity, settings) in cases {
      let effect = PopArtVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.popArt(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      XCTAssertLessThan(
        difference.worst, 0.006, "intensity \(intensity), \(settings)")
    }
  }

  func testBricksDrawWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["size": 2.2]),
    ]
    for (intensity, settings) in cases {
      let effect = BricksVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.bricks(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A brick whose colour lies right between two levels can take either,
      // on the GPU and here; a change to the bricks, the studs or the light
      // moves far more.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testCrossStitchDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["size": 1.6, "color": 0xFF30_3040]),
    ]
    for (intensity, settings) in cases {
      let effect = CrossStitchVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.crossStitch(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A stitch whose colour lies right between two thread colours can take
      // either, on the GPU and here; a change to the strands or the cloth
      // moves far more. The holes fall between pixel centres at this size.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testPaperCutDrawsWhatTheAndroidShaderDraws() {
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.45, [:]), (0.8, ["layers": 6, "shadow": 1.8]),
    ]
    for (intensity, settings) in cases {
      let effect = PaperCutVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.paperCut(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A pixel whose brightness lies right on the edge between two layers
      // can land on either, on the GPU and here, and so can its shadow; a
      // change to the layers, the sheets' colours or the shadow moves far
      // more.
      XCTAssertLessThan(
        difference.share, 0.002, "intensity \(intensity), \(settings)")
    }
  }

  func testPixelSortDrawsWhatTheAndroidShaderDraws() {
    // The direction's axis, as the Android shader reads it: down, up, right
    // and left.
    let axes: [[Double]] = [[0, -1, 1], [0, 1, 0], [1, 0, 0], [-1, 0, 1]]
    let cases: [(intensity: Double, sensitivity: Double, length: Double, direction: Int)] = [
      (1.0, 0.5, 1, 0), (0.6, 0.8, 0.5, 2), (1.0, 0.3, 1.7, 1), (0.8, 0.5, 1, 3),
    ]
    for (intensity, sensitivity, length, direction) in cases {
      let effect = PixelSortVideoEffect(params: [
        "intensity": intensity, "sensitivity": sensitivity, "length": length,
        "direction": direction,
      ])
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.pixelSort(
          px, py, intensity: intensity, threshold: 0.8 - 0.6 * sensitivity, length: length,
          axis: axes[direction])
      }
      let difference = compare(effect, seconds: 0, expected)
      // A point right on the threshold, or a segment edge the GPU's float
      // rounding moves by a hair, can land on either side on the GPU and
      // here; a change to the segments, the threshold or the sort moves far
      // more.
      XCTAssertLessThan(
        difference.share, 0.01,
        "intensity \(intensity), sensitivity \(sensitivity), length \(length), "
          + "direction \(direction)")
    }
  }

  func testDeepFriedDrawsWhatTheAndroidShaderDraws() {
    // On this 144-pixel-wide frame a block pixel is never smaller than one of
    // the frame's, so every size up to 2.5 draws the default blocks; size 3
    // is what makes them larger, and off the frame's pixel grid.
    let cases: [(intensity: Double, settings: [String: Any])] = [
      (1.0, [:]), (0.7, [:]), (0.9, ["color": 0xFF20_80FF, "size": 3, "grain": 3]),
      (1.0, ["size": 0.5, "grain": 0]),
    ]
    for (intensity, settings) in cases {
      let effect = DeepFriedVideoEffect(params: settings.merging(["intensity": intensity]) { $1 })
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.deepFried(px, py, intensity: intensity, settings: settings)
      }
      let difference = compare(effect, seconds: 0, expected)
      // A coefficient right on a quantization step, or a channel right on a
      // posterized level, can round either way on the GPU and here, and one
      // coefficient moves its whole block; a change to the blocks, the
      // tables, the cast or the posterizing moves far more.
      XCTAssertLessThan(difference.share, 0.005, "intensity \(intensity), \(settings)")
    }
  }

  func testPixelStretchDrawsWhatTheAndroidShaderDraws() {
    // The direction's axis, as the Android shader reads it: down, up, right
    // and left. The cases cover each direction, a cut line that has drifted
    // and one at the end of its window, back where it began.
    let axes: [[Double]] = [[0, -1, 1], [0, 1, 0], [1, 0, 0], [-1, 0, 1]]
    let cases: [(intensity: Double, seconds: Double, settings: [String: Any])] = [
      (1.0, 0, [:]), (0.7, 2.4, ["reach": 0.3, "direction": 2, "durationUs": 4_000_000]),
      (1.0, 5.1, ["reach": 0.75, "speed": 2, "direction": 1, "durationUs": 6_300_000]),
      (0.8, 1.3, ["speed": 0.5, "direction": 3, "durationUs": 1_500_000]),
      (1.0, 4.0, ["reach": 0.6, "speed": 1.7, "durationUs": 4_000_000]),
    ]
    for (intensity, seconds, settings) in cases {
      let effect = PixelStretchVideoEffect(
        params: settings.merging(["intensity": intensity]) { $1 })
      let direction = (settings["direction"] as? Int) ?? 0
      let loop = ((settings["durationUs"] as? NSNumber)?.doubleValue ?? 6_300_000) / 1_000_000
      let expected = eachPixel { (px: Double, py: Double) -> [Double] in
        self.pixelStretch(
          px, py, intensity: intensity, seconds: seconds, loop: loop,
          reach: self.setting(settings, "reach", 0.5), speed: self.setting(settings, "speed", 1),
          axis: axes[direction])
      }
      let difference = compare(effect, seconds: seconds, expected)
      // A pixel right on the cut line can fall on either side of it on the
      // GPU and here; a change to where the cut line lies or drifts, or to
      // the streaks' colours, moves far more.
      XCTAssertLessThan(
        difference.share, 0.01, "intensity \(intensity), \(seconds) s, \(settings)")
    }
  }

  func testTilt3dTiltsAsTheKotlinSwayDoes() {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    let cases: [([String: Any], Int64, Double, [Double])] = [
      ([:], 800_000, 1, [0.27925268, 0.06071362]),
      (
        ["angle": 24, "speed": 1.7, "durationUs": 5_000_000], 1_300_000, 0.5,
        [-0.20572976, -0.02278191]
      ),
    ]
    for (params, timeUs, strength, expected) in cases {
      let tilt = Tilt3dSway(params).at(timeUs, strength: strength)
      XCTAssertEqual(tilt[0], expected[0], accuracy: 1e-6)
      XCTAssertEqual(tilt[1], expected[1], accuracy: 1e-6)
    }
    // It ends its window as it began, so a loop does not jump.
    let looped = Tilt3dSway(["speed": 2.9, "durationUs": 2_300_000])
    let start = looped.at(0, strength: 1)
    let end = looped.at(2_300_000, strength: 1)
    XCTAssertEqual(start[0], end[0], accuracy: 1e-9)
    XCTAssertEqual(start[1], end[1], accuracy: 1e-9)
    // At no speed it leans to one side and holds still.
    let still = Tilt3dSway(["angle": 10, "speed": 0])
    XCTAssertEqual(still.at(0, strength: 1)[0], 10 * .pi / 180, accuracy: 1e-9)
    XCTAssertEqual(still.at(0, strength: 1), still.at(2_500_000, strength: 1))
  }

  func testEffectRoundGoesOnceRoundItsWindowAsTheKotlinOneDoes() {
    let round = EffectRound(params: ["durationUs": 5_000_000])
    XCTAssertEqual(round.at(0), 0)
    XCTAssertEqual(round.at(1_300_000), 0.26, accuracy: 1e-9)
    XCTAssertEqual(round.at(5_000_000), 0, "It ends where it began")
    XCTAssertEqual(EffectRound(params: [:]).windowUs, 6_300_000)
    XCTAssertEqual(EffectRound(params: ["durationUs": 0]).windowUs, 6_300_000)
    // What falls in the four seasons comes down a whole number of cells.
    XCTAssertEqual(FourSeasonsVideoEffect.rows(windowUs: 6_300_000, speed: 1), 6)
    XCTAssertEqual(FourSeasonsVideoEffect.rows(windowUs: 5_000_000, speed: 1.7), 8)
    XCTAssertEqual(FourSeasonsVideoEffect.rows(windowUs: 6_300_000, speed: 0), 1)
    // The snow has grown shortly before the window ends.
    XCTAssertEqual(SnowCoverVideoEffect.grown(2_250_000, windowUs: 5_000_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(SnowCoverVideoEffect.grown(5_000_000, windowUs: 5_000_000), 1)
    XCTAssertEqual(SparklerVideoEffect.readFigure([:]), 0)
    XCTAssertEqual(SparklerVideoEffect.readFigure(["figure": 9]), 2)
  }

  func testEndlessZoomFliesAsTheKotlinOneDoes() throws {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    XCTAssertEqual(ZoomFlight(params: [:]).at(1_000_000), 0.3174603, accuracy: 1e-6)
    let fast: [String: Any] = ["speed": 1.7, "durationUs": 5_000_000]
    XCTAssertEqual(ZoomFlight(params: fast).at(4_000_000), 0.4, accuracy: 1e-9)
    let out = ZoomFlight(params: fast.merging(["direction": -1]) { $1 })
    XCTAssertEqual(out.at(4_000_000), 0.6, accuracy: 1e-9)
    XCTAssertEqual(out.at(0), 0)
    XCTAssertEqual(out.at(5_000_000), 0, "It ends where it began")
    let slow = ZoomFlight(params: ["speed": 0.1, "durationUs": 1_000_000])
    XCTAssertEqual(slow.at(250_000), 0.25, accuracy: 1e-9, "At least one step")
    XCTAssertEqual(ZoomFlight(params: ["speed": 0]).at(1_300_000), 0)
    // A print moved into a corner still lies inside the picture.
    let corner = EndlessZoomVideoEffect(params: ["intensity": 1, "centerX": 0, "centerY": 1])
    let values = try XCTUnwrap(corner.values(effectTimeUs: 0))
    for (value, expected) in zip(values, [1, 0.6, 0, 0, 0.3, 0.7]) {
      XCTAssertEqual(value, expected, accuracy: 1e-9)
    }
  }

  func testZoetropeTurnsAsTheKotlinOneDoes() {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    XCTAssertEqual(DrumTurn(params: [:]).at(1_000_000), -0.9973310, accuracy: 1e-6)
    let left = DrumTurn(params: ["speed": 1.5, "direction": -1, "durationUs": 5_000_000])
    XCTAssertEqual(left.at(4_000_000), 6.0318579, accuracy: 1e-6)
    let slow = DrumTurn(params: ["speed": 0.1, "durationUs": 1_000_000])
    XCTAssertEqual(slow.at(500_000), -.pi / 10, accuracy: 1e-9, "At least one picture")
    XCTAssertEqual(DrumTurn(params: ["speed": 0]).at(1_300_000), 0)
  }

  func testConfettiCannonFiresAsTheKotlinOneDoes() {
    func check(
      _ shown: (ages: [Double], lives: [Double], number: Int), _ ages: [Double],
      _ lives: [Double], _ number: Int
    ) {
      for k in 0..<2 {
        XCTAssertEqual(shown.ages[k], ages[k], accuracy: 1e-9)
        XCTAssertEqual(shown.lives[k], lives[k], accuracy: 1e-9)
      }
      XCTAssertEqual(shown.number, number)
    }
    let shots = ConfettiShots(params: [:])
    check(shots.at(1_000_000), [1, -1], [4, 0], 0)
    check(shots.at(4_000_000), [0.85, 4], [3.15, 4], 1)
    let short = ConfettiShots(params: ["durationUs": 1_000_000])
    check(short.at(900_000), [0.9, -1], [1, 0], 0)
    let beats = ConfettiShots(params: ["beatsUs": [3_000_000, 500_000], "durationUs": 4_000_000])
    check(beats.at(400_000), [-1, -1], [0, 0], -1)
    check(beats.at(3_200_000), [0.2, 2.7], [1, 3.5], 1)
    // The notebook is drawn anew eight times a second.
    XCTAssertEqual(DoodleNotebookVideoEffect.stroke(124_999), 0)
    XCTAssertEqual(DoodleNotebookVideoEffect.stroke(125_000), 1)
    XCTAssertEqual(DoodleNotebookVideoEffect.stroke(2_000_000), 0)
    XCTAssertEqual(DoodleNotebookVideoEffect.stroke(-1), 15)
  }

  func testCubeMovesAsTheKotlinOneDoes() {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    func check(_ at: (turn: Double, tip: Double, back: Double), _ expected: [Double]) {
      XCTAssertEqual(at.turn, expected[0], accuracy: 1e-6)
      XCTAssertEqual(at.tip, expected[1], accuracy: 1e-6)
      XCTAssertEqual(at.back, expected[2], accuracy: 1e-6)
    }
    check(CubeTurn(params: [:]).at(1_000_000), [0.7590797, 0.2592739, 1.5399810])
    let left = CubeTurn(params: ["intensity": 1, "direction": -1, "durationUs": 5_000_000])
    check(left.at(4_000_000), [-5.2904420, -0.1907964, 2.4417731])
    // It fills the frame at both ends of its window.
    let cube = CubeTurn(params: ["durationUs": 5_000_000])
    check(cube.at(0), [0, 0, 0])
    check(cube.at(2_500_000), [.pi, -0.1806856, 1.9])
    check(cube.at(5_000_000), [0, 0, 0])
    let fading = CubeTurn(params: ["durationUs": 5_000_000, "fadeInUs": 5_000_000])
    XCTAssertEqual(fading.at(2_500_000).back, 0.95, accuracy: 1e-6)
    XCTAssertEqual(CubeTurn(params: ["intensity": 0]).at(2_500_000).back, 0)
  }

  func testEmojiAtlasDrawsEveryEmojiAndNamesTheClosestAsTheKotlinOneDoes() throws {
    XCTAssertEqual(EmojiAtlas.emoji.count, 256)
    XCTAssertEqual(Set(EmojiAtlas.emoji).count, 256)
    let red: [Float] = [1, 0, 0, 0.8]
    let green: [Float] = [0, 1, 0, 0.8]
    let blue: [Float] = [0, 0, 1, 0.8]
    let grey: [Float] = [0.5, 0.5, 0.5, 0.8]
    let colours = [red, green, blue, grey]
    XCTAssertEqual(EmojiAtlas.closest(red: 0.9, green: 0.1, blue: 0.1, in: colours), [0, 3, 2])
    XCTAssertEqual(EmojiAtlas.closest(red: 0.4, green: 0.4, blue: 0.5, in: colours), [3, 2, 0])
    // One that hardly covers its cell is never named.
    XCTAssertEqual(
      EmojiAtlas.closest(red: 1, green: 0, blue: 0, in: [[1, 0, 0, 0.3], red, grey, blue]),
      [1, 2, 3])
    // The table runs red across, green down and blue in squares.
    let table = EmojiAtlas.table(colours)
    XCTAssertEqual(table.count, 4096)
    XCTAssertEqual(table[15][0], 0)
    XCTAssertEqual(table[15 * 256][0], 1)
    XCTAssertEqual(table[15 * 16][0], 2)
    XCTAssertEqual(table[8 * 256 + 8 * 16 + 8][0], 3)

    // Every cell of the atlas holds an emoji.
    let image = try XCTUnwrap(EmojiAtlas.image)
    XCTAssertEqual(image.extent, CGRect(x: 0, y: 0, width: 768, height: 784))
    var pixels = [UInt8](repeating: 0, count: 768 * 784 * 4)
    CIContext(options: [.workingColorSpace: NSNull()]).render(
      image, toBitmap: &pixels, rowBytes: 768 * 4, bounds: image.extent, format: .RGBA8,
      colorSpace: nil)
    for (index, emoji) in EmojiAtlas.emoji.enumerated() {
      var cover = 0
      for y in 0..<48 {
        for x in 0..<48 {
          let at = (index / 16 * 48 + y) * 768 + index % 16 * 48 + x
          cover += pixels[at * 4 + 3] > 127 ? 1 : 0
        }
      }
      XCTAssertGreaterThan(cover, 100, emoji)
    }
  }

  func testVinylTurnsAsTheKotlinRecordDoes() {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    XCTAssertEqual(VinylTurn(params: [:]).at(1_000_000), -1.5707963, accuracy: 1e-6)
    let fast = VinylTurn(params: ["speed": 1.7, "durationUs": 5_000_000])
    XCTAssertEqual(fast.at(1_300_000), -3.2672564, accuracy: 1e-6)
    // It winds back to level towards the end of its window.
    XCTAssertEqual(fast.at(4_000_000), 2.5132741, accuracy: 1e-6)
    XCTAssertEqual(fast.at(5_000_000), 0)
    // It turns at least once, and holds still at no speed.
    let slow = VinylTurn(params: ["speed": 0.1, "durationUs": 1_000_000])
    XCTAssertEqual(slow.at(250_000), -.pi / 2, accuracy: 1e-9)
    XCTAssertEqual(VinylTurn(params: ["speed": 0]).at(1_300_000), 0)
  }

  func testVinylDoesNotJumpWhenAFadePassesTheMidpoint() {
    let cases: [[String: Any]] = [
      ["durationUs": 4_000_000, "fadeInUs": 3_000_000],
      ["durationUs": 4_000_000, "fadeInUs": 4_000_000],
      ["durationUs": 4_000_000, "fadeOutUs": 3_000_000],
      ["durationUs": 4_000_000, "fadeOutUs": 4_000_000],
      ["durationUs": 4_000_000, "fadeInUs": 3_000_000, "fadeOutUs": 2_000_000],
    ]
    for params in cases {
      let turn = VinylTurn(params: params)
      let fade = EffectFade.read(params)
      let durationUs: Int64 = 4_000_000
      var previous: Double?
      for frame in 0...120 {
        let timeUs = durationUs * Int64(frame) / 120
        let formed = fade.at(timeUs)
        let ready = formed * formed * (3 - 2 * formed)
        let angle = turn.at(timeUs) * ready
        if let prev = previous {
          let delta = abs(atan2(sin(angle - prev), cos(angle - prev)))
          XCTAssertLessThan(delta, 0.25, "\(params) jumped at frame \(frame)")
        }
        previous = angle
      }
    }
  }

  func testLenticularTiltsAsTheKotlinCardDoes() {
    // Worked out independently of both; the Kotlin test pins the same numbers.
    let card = LenticularTilt(params: [:])
    XCTAssertEqual(card.at(0), -1, accuracy: 1e-9)
    XCTAssertEqual(card.at(600_000), 0, accuracy: 1e-9)
    XCTAssertEqual(card.at(1_200_000), 1, accuracy: 1e-9)
    let fast = LenticularTilt(params: ["speed": 1.7, "durationUs": 5_000_000])
    XCTAssertEqual(fast.at(1_300_000), -0.9685832, accuracy: 1e-6)
    // It ends its window as it began, so a loop does not jump, and holds
    // halfway at no speed.
    XCTAssertEqual(fast.at(5_000_000), -1, accuracy: 1e-9)
    XCTAssertEqual(LenticularTilt(params: ["speed": 0]).at(1_300_000), 0)
  }

  func testInstantPhotoDevelopsWithinItsWindow() {
    func developed(_ timeUs: Int64, _ params: [String: Any] = [:]) -> Double {
      InstantPhotoDevelopment(params).at(timeUs)
    }
    XCTAssertEqual(developed(0), 0)
    XCTAssertEqual(developed(500_000), 0.25, accuracy: 1e-9)
    XCTAssertEqual(developed(2_000_000, ["developUs": 4_000_000]), 0.5, accuracy: 1e-9)
    XCTAssertEqual(developed(9_000_000), 1)
    // It is finished before a short window ends, and from the start with no
    // time to develop.
    XCTAssertEqual(developed(400_000, ["durationUs": 1_000_000]), 0.5, accuracy: 1e-9)
    XCTAssertEqual(developed(800_000, ["durationUs": 1_000_000]), 1, accuracy: 1e-9)
    XCTAssertEqual(developed(500_000, ["durationUs": 6_000_000]), 0.25, accuracy: 1e-9)
    XCTAssertEqual(developed(0, ["developUs": 0]), 1)
  }

  func testLeavesTheFrameAloneAtNoIntensity() {
    let effects: [ShaderVideoEffect] = [
      LightLeakVideoEffect(params: ["intensity": 0]),
      LightRaysVideoEffect(params: ["intensity": 0]),
      AnamorphicVideoEffect(params: ["intensity": 0]),
      PrismVideoEffect(params: ["intensity": 0]),
      WindowLightVideoEffect(params: ["intensity": 0]),
      SpotlightVideoEffect(params: ["intensity": 0]),
      DiscoVideoEffect(params: ["intensity": 0]),
      LaserVideoEffect(params: ["intensity": 0]),
      AuroraVideoEffect(params: ["intensity": 0]),
      FirelightVideoEffect(params: ["intensity": 0]),
      BlackLightVideoEffect(params: ["intensity": 0]),
      LightningVideoEffect(params: [
        "intensity": 0, "strikesUs": [0],
        "bolts": [Double](repeating: 0.5, count: LightningStrikes.boltValues),
      ]),
      ParticlesVideoEffect(style: .snow, params: ["intensity": 0]),
      ParticlesVideoEffect(style: .fireworks, params: ["intensity": 0]),
      EmojiRainVideoEffect(params: ["intensity": 0]),
      TiltShiftVideoEffect(params: ["intensity": 0]),
      SwirlVideoEffect(params: ["intensity": 0]),
      RippleVideoEffect(params: ["intensity": 0]),
      FlutedGlassVideoEffect(params: ["intensity": 0]),
      FrostedGlassVideoEffect(params: ["intensity": 0]),
      TunnelVideoEffect(spiral: false, params: ["intensity": 0]),
      TunnelVideoEffect(spiral: true, params: ["intensity": 0]),
      FisheyeVideoEffect(params: ["intensity": 0]),
      FisheyeVideoEffect(pinch: true, params: ["intensity": 0]),
      HeatHazeVideoEffect(params: ["intensity": 0]),
      ShatteredGlassVideoEffect(params: ["intensity": 0]),
      TinyPlanetVideoEffect(params: ["intensity": 0]),
      HandheldSwayVideoEffect(params: ["intensity": 0]),
      ZoomBlurVideoEffect(params: ["intensity": 0]),
      SpinBlurVideoEffect(params: ["intensity": 0]),
      SpeedLinesVideoEffect(params: ["intensity": 0]),
      BassHitVideoEffect(style: .shockwave, params: ["intensity": 0]),
      BassHitVideoEffect(style: .subwoofer, params: ["intensity": 0]),
      HeartbeatVideoEffect(params: ["intensity": 0, "strikesUs": [0]]),
      SlowZoomVideoEffect(params: ["intensity": 0]),
      BlastVideoEffect(style: .plasma, params: ["intensity": 0, "strikesUs": [1_000_000]]),
      BlastVideoEffect(style: .energy, params: ["intensity": 0, "strikesUs": [1_000_000]]),
      BlastVideoEffect(style: .smoke, params: ["intensity": 0, "strikesUs": [1_000_000]]),
      ComicVideoEffect(params: ["intensity": 0]),
      EightBitVideoEffect(params: ["intensity": 0]),
      AnaglyphVideoEffect(params: ["intensity": 0]),
      CamcorderVideoEffect(params: ["intensity": 0]),
      HandheldVideoEffect(params: ["intensity": 0]),
      FilmBurnVideoEffect(params: ["intensity": 0]),
      LedWallVideoEffect(params: ["intensity": 0]),
      CctvVideoEffect(params: ["intensity": 0, "time": 3_600]),
      RisoVideoEffect(params: ["intensity": 0]),
      ColorSplashVideoEffect(params: ["intensity": 0]),
      StylizedLookVideoEffect(style: .cyberpunk, params: ["intensity": 0]),
      StylizedLookVideoEffect(style: .vaporwave, params: ["intensity": 0]),
      RainbowCycleVideoEffect(params: ["intensity": 0]),
      PaintVideoEffect(style: .watercolor, params: ["intensity": 0]),
      PaintVideoEffect(style: .oil, params: ["intensity": 0]),
      PencilSketchVideoEffect(params: ["intensity": 0]),
      NeonEdgesVideoEffect(params: ["intensity": 0]),
      StainedGlassVideoEffect(params: ["intensity": 0]),
      AsciiVideoEffect(params: ["intensity": 0]),
      ThermalVideoEffect(params: ["intensity": 0]),
      NightVisionVideoEffect(params: ["intensity": 0]),
      XRayVideoEffect(params: ["intensity": 0]),
      HologramVideoEffect(params: ["intensity": 0]),
      EmbossVideoEffect(params: ["intensity": 0]),
      BlueprintVideoEffect(params: ["intensity": 0]),
      PopArtVideoEffect(params: ["intensity": 0]),
      BricksVideoEffect(params: ["intensity": 0]),
      CrossStitchVideoEffect(params: ["intensity": 0]),
      PaperCutVideoEffect(params: ["intensity": 0]),
      PixelSortVideoEffect(params: ["intensity": 0]),
      DeepFriedVideoEffect(params: ["intensity": 0]),
      PixelStretchVideoEffect(params: ["intensity": 0]),
      InstantPhotoVideoEffect(params: ["intensity": 0]),
      WebcamVideoEffect(params: ["intensity": 0]),
      BrokenScreenVideoEffect(params: ["intensity": 0]),
      DigitalRainVideoEffect(params: ["intensity": 0]),
      ChalkboardVideoEffect(params: ["intensity": 0]),
      UnderwaterVideoEffect(params: ["intensity": 0]),
      BlackHoleVideoEffect(params: ["intensity": 0]),
      InsectEyeVideoEffect(params: ["intensity": 0]),
      StarGlintVideoEffect(params: ["intensity": 0]),
      Tilt3dVideoEffect(params: ["intensity": 0]),
      FrozenWindowVideoEffect(params: ["intensity": 0]),
      PixelDustVideoEffect(params: ["intensity": 0]),
      RobotVisionVideoEffect(params: ["intensity": 0]),
      KnittedVideoEffect(params: ["intensity": 0]),
      LineReliefVideoEffect(params: ["intensity": 0]),
      FunhouseMirrorVideoEffect(params: ["intensity": 0]),
      MirrorLakeVideoEffect(params: ["intensity": 0]),
      FrostVideoEffect(params: ["intensity": 0]),
      NeonFrameVideoEffect(params: ["intensity": 0]),
      PassingCarVideoEffect(params: ["intensity": 0]),
      PhotoRainVideoEffect(params: ["intensity": 0]),
      ScratchArtVideoEffect(params: ["intensity": 0]),
      VinylVideoEffect(params: ["intensity": 0]),
      SandstormVideoEffect(params: ["intensity": 0]),
      DayNightVideoEffect(params: ["intensity": 0]),
      FourSeasonsVideoEffect(params: ["intensity": 0]),
      VideoCubeVideoEffect(params: ["intensity": 0]),
      BurningMotionVideoEffect(params: ["intensity": 0]),
      EmojiMosaicVideoEffect(params: ["intensity": 0]),
      SandDrawingVideoEffect(params: ["intensity": 0]),
      SnowCoverVideoEffect(params: ["intensity": 0]),
      SparklerVideoEffect(params: ["intensity": 0]),
      GhostsVideoEffect(params: ["intensity": 0]),
      EndlessZoomVideoEffect(params: ["intensity": 0]),
      ZoetropeVideoEffect(params: ["intensity": 0]),
      DoodleNotebookVideoEffect(params: ["intensity": 0]),
      HeartBokehVideoEffect(params: ["intensity": 0]),
      ConfettiCannonVideoEffect(params: ["intensity": 0]),
    ]
    for effect in effects {
      let output = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 1_000_000)
      XCTAssertTrue(output === frame, "\(type(of: effect))")
    }
  }

  func testBlurOnTheBeatFadesEachHitOutOverHalfASecond() {
    let beats: [Int64]? = BlurHits.beats(["beatsUs": [1_200_000, 200_000]])
    XCTAssertEqual(beats, [200_000, 1_200_000])
    XCTAssertNil(BlurHits.beats(["intensity": 0.5]))
    let cases: [(Int64, Double)] = [
      (0, 0), (200_000, 0.8), (450_000, 0.2), (699_999, 0), (1_200_000, 0.8),
      (1_325_000, 0.45),
    ]
    for (time, expected) in cases {
      let strength: Double = BlurHits.strength(
        intensity: 0.8, beatsUs: beats, effectTimeUs: time)
      XCTAssertEqual(strength, expected, accuracy: 1e-5, "\(time) us")
    }
    let allThrough: Double = BlurHits.strength(
      intensity: 0.8, beatsUs: nil, effectTimeUs: 123)
    XCTAssertEqual(allThrough, 0.8)
  }

  /// How far `effect`'s output is from `expected`: the worst channel, the
  /// share of channels off by more than 0.01, and the mean difference over
  /// every channel.
  private func compare(_ effect: ShaderVideoEffect, seconds: Double, _ expected: [Double])
    -> (worst: Double, share: Double, mean: Double)
  {
    let effectTimeUs = Int64(seconds * 1_000_000)
    let output = effect.render(frame, history: [], timeUs: 0, effectTimeUs: effectTimeUs)
    XCTAssertEqual(output.extent, frame.extent)
    var drawn = [Float](repeating: 0, count: width * height * 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: frame.extent, format: .RGBAf, colorSpace: nil)
    }
    var worst: Double = 0
    var off = 0
    var total: Double = 0
    for y in 0..<height {
      for x in 0..<width {
        for k in 0..<3 {
          let got = Double(drawn[((height - 1 - y) * width + x) * 4 + k])
          let difference: Double = abs(got - expected[(y * width + x) * 3 + k])
          worst = max(worst, difference)
          total += difference
          if difference > 0.01 { off += 1 }
        }
      }
    }
    let channels = Double(width * height * 3)
    return (worst, Double(off) / channels, total / channels)
  }

  // MARK: The shaders on the CPU, for the RGB frame stored bottom row first.

  /// Runs `shade` for each pixel's centre, in pixels with y up.
  private func eachPixel(_ shade: (Double, Double) -> [Double]) -> [Double] {
    var out = [Double](repeating: 0, count: rgb.count)
    for yi in 0..<height {
      for xi in 0..<width {
        let color: [Double] = shade(Double(xi) + 0.5, Double(yi) + 0.5)
        for k in 0..<3 { out[(yi * width + xi) * 3 + k] = color[k] }
      }
    }
    return out
  }

  /// The frame at a point, bilinear, clamped to its edge pixels.
  private func tap(_ qx: Double, _ qy: Double) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let x: Double = min(max(qx, 0.5), w - 0.5) - 0.5
    let y: Double = min(max(qy, 0.5), h - 0.5) - 0.5
    let x0 = Int(x)
    let y0 = Int(y)
    let x1: Int = min(x0 + 1, width - 1)
    let y1: Int = min(y0 + 1, height - 1)
    let fx: Double = x - Double(x0)
    let fy: Double = y - Double(y0)
    var color = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let a: Double = rgb[(y0 * width + x0) * 3 + k]
      let b: Double = rgb[(y0 * width + x1) * 3 + k]
      let c: Double = rgb[(y1 * width + x0) * 3 + k]
      let d: Double = rgb[(y1 * width + x1) * 3 + k]
      let bottom: Double = a + (b - a) * fx
      let top: Double = c + (d - c) * fx
      color[k] = bottom + (top - bottom) * fy
    }
    return color
  }

  private func fract(_ x: Double) -> Double { x - x.rounded(.down) }

  private func clamp(_ x: Double) -> Double { min(max(x, 0), 1) }

  /// The pixel sort's shader. Where its segments lie is worked out in single
  /// precision, as on the GPU: its hashes keep only the fraction of numbers
  /// in the thousands, which double precision would move by a segment edge.
  private func pixelSort(
    _ px: Double, _ py: Double, intensity: Double, threshold: Double, length: Double,
    axis: [Double]
  ) -> [Double] {
    func fract(_ x: Float) -> Float { x - x.rounded(.down) }
    func hash(_ value: Float) -> Float {
      var n: Float = fract(value * 0.1031)
      n *= n + 33.33
      n *= n + n
      return fract(n)
    }
    func luma(_ c: [Double]) -> Double { c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114 }
    let w = Float(width)
    let h = Float(height)
    let ax = Float(axis[0])
    let ay = Float(axis[1])
    let x = Float(px)
    let y = Float(py)
    let extent: Float = abs(w * ax + h * ay)
    let along: Float = (x / w) * ax + (y / h) * ay + Float(axis[2])
    let t: Float = along * extent
    let across: Float = abs(x * ay + y * ax)
    let line: Float = (across * 1080 / min(w, h)).rounded(.down)
    let len: Float = Float(length) * 0.25 * extent * (0.6 + 0.8 * hash(line + 517.5))
    let offset: Float = hash(line + 0.5) * len
    let start: Float = ((t + offset) / len).rounded(.down) * len - offset
    let slot: Float = (t - start) / len * 32
    var colors: [[Double]] = []
    var lumas: [Double] = []
    var bright: [Bool] = []
    var q: Float = 0
    for m in 0..<32 {
      let at: Float = start + (Float(m) + 0.5) * len / 32
      let step = Double(at - t)
      let color = tap(px + step * Double(ax), py + step * Double(ay))
      let isBright = at >= 0 && at < extent && luma(color) >= threshold
      colors.append(color)
      lumas.append(luma(color))
      bright.append(isBright)
      if isBright { q += min(max(slot - Float(m), 0), 1) }
    }
    let own = tap(px, py)
    let count = bright.filter { $0 }.count
    var sorted = own
    if count > 0 && luma(own) >= threshold {
      let r: Double = min(max(Double(q) - 0.5, 0), Double(count - 1))
      let r0: Double = r.rounded(.down)
      let r1: Double = min(r0 + 1, Double(count - 1))
      var c0 = own
      var c1 = own
      for j in 0..<32 where bright[j] {
        var rank = 0
        for k in 0..<32 where bright[k] {
          if lumas[k] < lumas[j] || (lumas[k] == lumas[j] && k < j) { rank += 1 }
        }
        if Double(rank) == r0 { c0 = colors[j] }
        if Double(rank) == r1 { c1 = colors[j] }
      }
      sorted = mix(c0, c1, r - r0)
    }
    return mix(own, sorted, intensity)
  }

  /// 1, cos a, cos 2a and cos 3a, from `c`, cos a, as deep fried's shader
  /// works them out.
  private func deepFriedWaves(_ c: Double) -> [Double] {
    let c2: Double = 2 * c * c - 1
    let c3: Double = c * (4 * c * c - 3)
    return [1, c, c2, c3]
  }

  /// Deep fried's shader: each 8 × 8 block's 16 coarsest brightness
  /// frequencies and mean colour, quantized and drawn back at the point, then
  /// the cast, the contrast, the saturation, the grain and the posterizing.
  private func deepFried(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let j: Double = max(1, s / 360 * setting(settings, "size", 1))
    let b: Double = 8 * j
    let cellX: Double = (px / b).rounded(.down)
    let cellY: Double = (py / b).rounded(.down)
    let ox: Double = cellX * b
    let oy: Double = cellY * b
    var k: [[Double]] = []
    for i in 0..<8 {
      let a: Double = (Double(i) + 0.5) * 0.39269908
      k.append(deepFriedWaves(cos(a)))
    }
    var m = [[Double]](repeating: [0, 0, 0, 0], count: 4)
    var cb: Double = 0
    var cr: Double = 0
    for y in 0..<8 {
      var row: [Double] = [0, 0, 0, 0]
      for x in 0..<8 {
        let qx: Double = ox + (Double(x) + 0.5) * j
        let qy: Double = oy + (Double(y) + 0.5) * j
        let c: [Double] = tap(qx, qy)
        let luma: Double = c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114
        for u in 0..<4 { row[u] += luma * k[x][u] }
        cb += c[0] * -0.168736 + c[1] * -0.331264 + c[2] * 0.5
        cr += c[0] * 0.5 + c[1] * -0.418688 + c[2] * -0.081312
      }
      for v in 0..<4 {
        for u in 0..<4 { m[v][u] += row[u] * k[y][v] }
      }
    }
    let table: [[Double]] = [
      [16, 11, 10, 16], [12, 12, 14, 19], [14, 13, 16, 24], [14, 17, 22, 29],
    ]
    let ax: Double = (px - ox) / j * 0.39269908
    let ay: Double = (py - oy) / j * 0.39269908
    let across: [Double] = deepFriedWaves(cos(ax))
    let up: [Double] = deepFriedWaves(cos(ay))
    let dc: Double = hash1(cellX, cellY)
    var luma: Double = 0
    for v in 0..<4 {
      var band: Double = 0
      for u in 0..<4 {
        let alphaU: Double = u == 0 ? 0.70710678 : 1
        let alphaV: Double = v == 0 ? 0.70710678 : 1
        let scale: Double = alphaU * alphaV * 0.25
        let boost: Double = 1 + 0.8 * Double(u + v)
        let quant: Double = table[v][u] * (6.0 / 255.0)
        let dither: Double = u == 0 && v == 0 ? dc : 0.5
        let n: Double = (m[v][u] * scale * boost / quant + dither).rounded(.down)
        band += n * quant * scale * across[u]
      }
      luma += up[v] * band
    }
    let quant: Double = 17.0 * 6.0 / 255.0 / 8.0
    let cbDither: Double = hash1(cellX + 37, cellY + 11)
    let crDither: Double = hash1(cellX + 71, cellY + 53)
    let cbq: Double = (cb / 64 / quant + cbDither).rounded(.down) * quant
    let crq: Double = (cr / 64 / quant + crDither).rounded(.down) * quant
    let red: Double = luma + 1.402 * crq
    let green: Double = luma - 0.344136 * cbq - 0.714136 * crq
    let blue: Double = luma + 1.772 * cbq
    let cast: [Double] = settingColor(settings, "color", 0xFFFF_5914)
    var c: [Double] = [red, green, blue]
    for i in 0..<3 {
      let pushed: Double = c[i] * (0.7 + 0.6 * cast[i])
      c[i] = (pushed - 0.5) * 1.55 + 0.56
    }
    let l: Double = c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114
    let gx: Double = (px / j).rounded(.down) + 0.5
    let gy: Double = (py / j).rounded(.down) + 0.5
    let grain: Double = (hash1(gx, gy) - 0.5) * 0.2 * setting(settings, "grain", 1)
    var fried = [Double](repeating: 0, count: 3)
    for i in 0..<3 {
      let saturated: Double = l + (c[i] - l) * 2
      let level: Double = ((saturated + grain) * 6 + 0.5).rounded(.down)
      fried[i] = min(max(level / 6, 0), 1)
    }
    return mix(tap(px, py), fried, intensity)
  }

  /// The pixel stretch's shader: past the drifting cut line, the line's
  /// colours averaged along the streaks by a tent of 17 taps.
  private func pixelStretch(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, loop: Double,
    reach: Double, speed: Double, axis: [Double]
  ) -> [Double] {
    func drift(_ t: Double) -> Double {
      0.65 * sin(t * 0.8975979) + 0.35 * sin(t * 2.0268536)
    }
    let w = Double(width)
    let h = Double(height)
    let own = tap(px, py)
    let extent: Double = abs(w * axis[0] + h * axis[1])
    let along: Double = ((px / w) * axis[0] + (py / h) * axis[1] + axis[2]) * extent
    let t: Double = seconds * speed
    let x: Double = min(max(seconds / loop, 0), 1)
    let blend: Double = x * x * (3 - 2 * x)
    let wander: Double = drift(t) + (drift(t - loop * speed) - drift(t)) * blend
    let reachOfDrift: Double = 0.05 * min(max(loop / 3, 0), 1)
    let cut: Double = (1 - reach - reachOfDrift * wander) * extent
    guard along > cut else { return own }
    let qx: Double = px + (cut - along) * axis[0]
    let qy: Double = py + (cut - along) * axis[1]
    let span: Double = extent * 0.02
    let count = Int(min(span.rounded(.up), 39))
    let gap: Double = max(1, span / 39)
    let total = Double((count + 1) * (count + 1))
    var streak: [Double] = [0, 0, 0]
    for k in -count...count {
      let weight = Double(count + 1 - abs(k)) / total
      let c = tap(qx + Double(k) * gap * axis[0], qy + Double(k) * gap * axis[1])
      for i in 0..<3 { streak[i] += weight * c[i] }
    }
    return mix(own, streak, intensity)
  }

  private func sign(_ x: Double) -> Double { x > 0 ? 1 : (x < 0 ? -1 : 0) }

  private func mix(_ a: [Double], _ b: [Double], _ t: Double) -> [Double] {
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 { out[k] = a[k] + (b[k] - a[k]) * t }
    return out
  }

  private func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
    let v: Double = clamp((x - edge0) / (edge1 - edge0))
    return v * v * (3 - 2 * v)
  }

  /// Interleaved gradient noise, which turns or shifts each pixel's taps.
  private func noise(_ px: Double, _ py: Double) -> Double {
    let inner: Double = fract(px * 0.06711056 + py * 0.00583715)
    return fract(52.9829189 * inner)
  }

  /// `a + b · sin(f · t + phase)`, a light's path along one axis.
  private func path(_ a: Double, _ b: Double, _ f: Double, _ phase: Double, _ t: Double)
    -> Double
  {
    let angle: Double = f * t + phase
    return a + b * sin(angle)
  }

  /// What one light adds at a pixel, its centre and reach as shares of the
  /// frame's size and longer side.
  private func light(
    _ px: Double, _ py: Double, x: Double, y: Double, reachX: Double, reachY: Double,
    color: [Double]
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let dx: Double = (px - x * w) / (reachX * l)
    let dy: Double = (py - y * h) / (reachY * l)
    let falloff: Double = exp(-(dx * dx + dy * dy))
    return [color[0] * falloff, color[1] * falloff, color[2] * falloff]
  }

  /// The number `key` in an effect's `settings`, as its params hold it, or
  /// `fallback`.
  private func setting(_ settings: [String: Any], _ key: String, _ fallback: Double) -> Double {
    (settings[key] as? NSNumber)?.doubleValue ?? fallback
  }

  /// The colour `key` in an effect's `settings`, as red, green and blue from 0
  /// to 1, or `fallback`'s.
  private func settingColor(_ settings: [String: Any], _ key: String, _ fallback: Int64)
    -> [Double]
  {
    rgb((settings[key] as? NSNumber)?.int64Value ?? fallback)
  }

  /// The red, green and blue of the ARGB colour `argb`, from 0 to 1.
  private func rgb(_ argb: Int64) -> [Double] {
    [16, 8, 0].map { Double((argb >> Int64($0)) & 0xFF) / 255 }
  }

  /// `c` turned `degrees` around the grey axis of the colour cube.
  private func turnHue(_ c: [Double], degrees: Double) -> [Double] {
    let co: Double = cos(degrees * .pi / 180)
    let si: Double = sin(degrees * .pi / 180)
    let k: Double = 0.57735
    let grey: Double = k * (c[0] + c[1] + c[2]) * (1 - co)
    let cross: [Double] = [k * (c[2] - c[1]), k * (c[0] - c[2]), k * (c[1] - c[0])]
    return (0..<3).map { c[$0] * co + cross[$0] * si + k * grey }
  }

  private func lightLeak(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, hue: Double, spread: Double,
    speed: Double
  ) -> [Double] {
    let t: Double = seconds * speed
    let base: [Double] = tap(px, py)
    let orange: [Double] = light(
      px, py, x: path(-0.06, 0.16, 0.37, 0.4, t), y: path(0.62, 0.3, 0.21, 1.1, t),
      reachX: 0.32 * spread, reachY: 0.6 * spread, color: [0.95, 0.49, 0.17])
    let red: [Double] = light(
      px, py, x: path(0.45, 0.4, 0.18, 2.2, t), y: path(1.04, 0.08, 0.31, 0.3, t),
      reachX: 0.55 * spread, reachY: 0.26 * spread, color: [0.75, 0.21, 0.24])
    let gold: [Double] = light(
      px, py, x: path(0.18, 0.42, 0.27, 4.0, t), y: path(0.8, 0.18, 0.47, 2.6, t),
      reachX: 0.24 * spread, reachY: 0.24 * spread, color: [0.55, 0.45, 0.28])
    let sum: [Double] = (0..<3).map { orange[$0] + red[$0] + gold[$0] }
    let glow: [Double] = turnHue(sum, degrees: hue)
    var color = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let leak: Double = clamp(glow[k] * intensity)
      color[k] = 1 - (1 - base[k]) * (1 - leak)
    }
    return color
  }

  private func lightRays(
    _ px: Double, _ py: Double, intensity: Double, seconds t: Double, sunX: Double,
    color warm: [Double], length: Double, speed: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let drift: Double = 0.25 * (sin(0.23 * t * speed + 0.8) - 0.7173561)
    let towardsX: Double = w * (sunX + drift) - px
    let towardsY: Double = h * 1.06 - py
    let jitter: Double = noise(px, py)
    var rays = [Double](repeating: 0, count: 3)
    for i in 0..<32 {
      let share: Double = (Double(i) + jitter) / 32
      let reach: Double = 0.5 * length * share
      let c: [Double] = tap(px + towardsX * reach, py + towardsY * reach)
      let highlight: Double = smoothstep(0.7, 1, luma(c))
      let weight: Double = highlight * (1 - share)
      for k in 0..<3 { rays[k] += c[k] * weight }
    }
    let dx: Double = towardsX / l
    let dy: Double = towardsY / l
    let sunGlow: Double = exp(-5 * (dx * dx + dy * dy))
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let glow: Double = warm[k] * (rays[k] * (2.0 / 16) + 0.35 * sunGlow)
      let lit: Double = clamp(glow * intensity)
      out[k] = 1 - (1 - base[k]) * (1 - lit)
    }
    return out
  }

  private func anamorphic(
    _ px: Double, _ py: Double, intensity: Double, color blue: [Double], length: Double,
    sensitivity: Double
  ) -> [Double] {
    let reach: Double = (0.08 + 0.17 * intensity) * Double(width) * length
    let threshold: Double = min(0.85 - 0.1 * intensity - 0.3 * (sensitivity - 0.5), 0.95)
    let jitter: Double = noise(px, py)
    var streak: Double = 0
    for i in 0..<48 {
      let x: Double = 2 * (Double(i) + jitter) / 48 - 1
      let w: Double = 1 - abs(x)
      let above: Double = max(luma(tap(px + x * reach, py)) - threshold, 0)
      let h: Double = above / (1 - threshold)
      streak += h * h * w * w
    }
    streak *= 3.0 / 48
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let lit: Double = clamp(blue[k] * 5 * streak * intensity)
      out[k] = 1 - (1 - base[k]) * (1 - lit)
    }
    return out
  }

  private func prism(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, position: Double,
    band bandScale: Double, speed: Double
  ) -> [Double] {
    let t: Double = seconds * speed
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let across: Double = 0.45 * px / w + 0.55 * py / h
    let centre: Double = path(position, 0.06, 0.31, 1.3, t)
    let bandWidth: Double = path(0.14, 0.02, 0.23, 0.4, t) * bandScale
    let b: Double = (across - centre) / bandWidth
    let band: Double = 1 - smoothstep(0.55, 1, abs(b))
    let hue: Double = 0.375 * (b + 1)
    let nx: Double = 0.45 / w
    let ny: Double = 0.55 / h
    let norm: Double = hypot(nx, ny)
    let push: Double = 0.008 * l * intensity * band
    let sx: Double = nx / norm * push
    let sy: Double = ny / norm * push
    let red: Double = tap(px + sx, py + sy)[0]
    let green: Double = tap(px, py)[1]
    let blue: Double = tap(px - sx, py - sy)[2]
    let base: [Double] = [red, green, blue]
    let offsets: [Double] = [1.0, 0.6667, 0.3333]
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let rainbow: Double = clamp(abs(fract(hue + offsets[k]) * 6 - 3) - 1)
      let lit: Double = clamp(rainbow * 0.75 * band * intensity)
      out[k] = 1 - (1 - base[k]) * (1 - lit)
    }
    return out
  }

  private func windowLight(
    _ px: Double, _ py: Double, intensity: Double, seconds t: Double, slant: [Double],
    slat: Double, color: [Double], speed: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let along: Double = px * slant[0] + py * slant[1]
    let slats: Double = fract(along / (0.12 * slat * s) - 0.11 * t * speed)
    let rise: Double = smoothstep(0, 0.12, slats)
    let fall: Double = 1 - smoothstep(0.42, 0.56, slats)
    let dx: Double = (px / w - 0.58) * 1.3
    let dy: Double = py / h - 0.6
    let window: Double = 1 - smoothstep(0.25, 0.75, hypot(dx, dy))
    let lit: Double = rise * fall * window
    let warm: [Double] = color.map { 0.7 * $0 }
    let shade: Double = 1 - 0.35 * intensity
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let bright: Double = 1 + intensity * warm[k]
      out[k] = clamp(base[k] * (shade + (bright - shade) * lit))
    }
    return out
  }

  /// What an intro or outro is at a moment: how far it covers the picture,
  /// the structure of its look, how far a curtain's or the blinds' bottom
  /// trails behind, how far through its window it is, the seconds since it
  /// started, and the shape the circle opens and closes in.
  private struct IntroOutroLook {
    let amount: Double
    let shape: Double
    let swing: Double
    let progress: Double
    let time: Double
    let iris: Double
  }

  /// An intro or outro of `style` at `look`.
  private func introOutro(_ px: Double, _ py: Double, style: Double, _ look: IntroOutroLook)
    -> [Double]
  {
    let k: Double = look.amount
    let shape: Double = look.shape
    let w = Double(width)
    let h = Double(height)
    let cx: Double = 0.5 * w
    let cy: Double = 0.5 * h
    let s: Double = min(w, h)
    let base: [Double] = tap(px, py)
    var open: Double = 1
    if style < 0.5 {
      return base.map { $0 + (shape - $0) * k }
    } else if style < 1.5 {
      let soft: Double = 1 + 0.3 * s * shape
      let inner: Double = -irisShape(0, 0, look.iris)
      let reach: Double = ((cx * cx + cy * cy).squareRoot() + soft) / inner
      let r: Double = reach - (reach + soft) * k
      let size: Double = max(r, 0.001)
      let edge: Double = irisShape((px - cx) / size, (py - cy) / size, look.iris)
      let d: Double = size * edge - min(r, 0)
      open = smoothstep(-0.5 * soft, 0.5 * soft, -d)
    } else if style < 2.5 {
      let bands: Double = 1 + (7 * shape + 0.5).rounded(.down)
      let band: Double = h / bands
      let y: Double = py - band * (py / band).rounded(.down)
      let bar: Double = (0.5 * band + 1) * k
      open = clamp(min(y, band - y) - bar + 0.5)
    } else if style < 3.5 {
      return curtain(px, py, base: base, amount: k, shape: shape, swing: look.swing)
    } else if style < 4.5 {
      let radius: Double = (0.01 + 0.05 * shape) * s * k
      var sum = [Double](repeating: 0, count: 3)
      var dirX: Double = 1
      var dirY: Double = 0
      for i in 0..<48 {
        let r: Double = radius * ((Double(i) + 0.5) / 48).squareRoot()
        let color: [Double] = tap(px + r * dirX, py + r * dirY)
        for j in 0..<3 { sum[j] += color[j] }
        let nextX: Double = dirX * -0.73736888 - dirY * 0.67549029
        let nextY: Double = dirX * 0.67549029 + dirY * -0.73736888
        dirX = nextX
        dirY = nextY
      }
      return sum.map { $0 / 48 }
    } else if style < 5.5 {
      return tv(px, py, amount: k, shape: shape)
    } else if style < 6.5 {
      return countdown(px, py, look)
    } else if style < 7.5 {
      return glitch(px, py, look)
    } else if style < 8.5 {
      return pixelate(px, py, amount: k, shape: shape)
    } else if style < 9.5 {
      return shutter(px, py, amount: k, shape: shape)
    } else {
      return blinds(px, py, amount: k, shape: shape, swing: look.swing)
    }
    return base.map { $0 * open }
  }

  /// Signed distance to the shape `iris` the circle opens and closes in,
  /// around the origin, a unit or so across.
  private func irisShape(_ x: Double, _ y: Double, _ iris: Double) -> Double {
    if iris < 0.5 { return hypot(x, y) - 1 }
    if iris < 1.5 { return heart(x, y + 0.55) }
    if iris < 2.5 { return star(x, y, 1, 0.455) }
    if iris < 3.5 { return triangle(x, y) }
    if iris < 4.5 {
      return box((x + y) * 0.70710678, (y - x) * 0.70710678, 0.70710678, 0.70710678)
    }
    return hexagon(x, y)
  }

  /// Signed distance to an equilateral triangle around its middle, a corner
  /// up, with sides 2 long.
  private func triangle(_ x: Double, _ y: Double) -> Double {
    var px: Double = abs(x) - 1
    var py: Double = y + 0.57735027
    if px + 1.7320508 * py > 0 {
      let nx: Double = (px - 1.7320508 * py) / 2
      let ny: Double = (-1.7320508 * px - py) / 2
      px = nx
      py = ny
    }
    px -= min(max(px, -2), 0)
    return -hypot(px, py) * sign(py)
  }

  /// Signed distance to a regular hexagon around the origin, a corner up, its
  /// sides 1 from the middle.
  private func hexagon(_ x: Double, _ y: Double) -> Double {
    let kx: Double = -0.8660254
    let ky: Double = 0.5
    var px: Double = abs(y)
    var py: Double = abs(x)
    let fold: Double = min(kx * px + ky * py, 0)
    px -= 2 * fold * kx
    py -= 2 * fold * ky
    px -= min(max(px, -0.57735027), 0.57735027)
    py -= 1
    return hypot(px, py) * sign(py)
  }

  /// The TV switching off by `amount`: the picture squashed into a line, then
  /// a dot, glowing thinly to widely as `shape` rises.
  private func tv(_ px: Double, _ py: Double, amount k: Double, shape: Double) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let cx: Double = 0.5 * w
    let cy: Double = 0.5 * h
    let s: Double = min(w, h)
    let lineHalf: Double = max(1, 0.003 * s)
    let dotHalf: Double = max(1.5, 0.012 * s)
    let a: Double = clamp(k / 0.45)
    let b: Double = clamp((k - 0.45) / 0.35)
    let gone: Double = clamp((k - 0.8) / 0.2)
    let tall: Double = (1 - a) * (1 - a)
    let wide: Double = (1 - b) * (1 - b)
    let shrink: Double = 1 - 0.5 * gone
    let ex: Double = (dotHalf + (cx - dotHalf) * wide) * shrink
    let ey: Double = (lineHalf + (cy - lineHalf) * tall + (dotHalf - lineHalf) * b) * shrink
    let corner: Double = min(min(ex, ey), dotHalf * a)
    let d: Double = box(px - cx, py - cy, ex - corner, ey - corner) - corner
    let inside: Double = clamp(0.5 - d)
    var heat: Double = (1 - tall) * (1 - tall)
    heat *= heat
    heat *= heat
    let picture: [Double] = tap(cx + (px - cx) * cx / ex, cy + (py - cy) * cy / ey)
    let falloff: Double = (0.01 + 0.09 * shape) * s
    let glow: Double = 0.7 * heat * exp(-max(d, 0) / falloff)
    let tint: [Double] = [0.8, 0.9, 1.0]
    var out = [Double](repeating: 0, count: 3)
    for i in 0..<3 {
      let bright: Double = picture[i] * (1 + 1.5 * heat)
      let hot: Double = min(bright + (1 - bright) * heat * heat, 1)
      out[i] = (hot * inside + tint[i] * glow * (1 - inside)) * (1 - gone)
    }
    return out
  }

  /// The film leader at `look`: its count, sweep, rings and crosshairs, and
  /// the grain, dust, scratch, flicker and tint its wear brings.
  private func countdown(_ px: Double, _ py: Double, _ look: IntroOutroLook) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let cx: Double = 0.5 * w
    let cy: Double = 0.5 * h
    let s: Double = min(w, h)
    let wear: Double = look.shape
    let count: Double = min((look.progress * 3).rounded(.down), 2)
    let sweep: Double = look.progress * 3 - count
    let dx: Double = px - cx
    let dy: Double = py - cy
    let r: Double = hypot(dx, dy)
    var turned: Double = atan2(dx, dy + 0.0001)
    if turned < 0 { turned += 6.2831853 }
    let hand: Double = sweep * 6.2831853
    let swept: Double = clamp((hand - turned) * r + 0.5) * clamp(turned * r + 0.5)
    let pointerX: Double = sin(hand)
    let pointerY: Double = cos(hand)
    let ahead: Double = dx * pointerX + dy * pointerY
    let beam: Double = ahead > 0 ? abs(dx * pointerY - dy * pointerX) : r
    var tone: Double = 0.58 - 0.08 * swept
    let reach: Double = r / hypot(cx, cy)
    tone *= 1 - 0.35 * reach * reach
    tone += (0.12 - tone) * clamp(0.003 * s + 0.5 - abs(dx))
    tone += (0.12 - tone) * clamp(0.003 * s + 0.5 - abs(dy))
    tone += (0.2 - tone) * clamp(0.004 * s + 0.5 - beam)
    tone += (0.92 - tone) * clamp(0.006 * s + 0.5 - abs(r - 0.3 * s))
    tone += (0.92 - tone) * clamp(0.006 * s + 0.5 - abs(r - 0.36 * s))
    let tall: Double = 0.36 * s
    let stroke: Double = digit(dx / tall, dy / tall, 3 - count) * tall
    tone += (0.08 - tone) * clamp(0.5 - stroke)
    let film: Double = (look.time * 24).rounded(.down)
    let cell: Double = 0.04 * s
    let cellX: Double = (px / cell).rounded(.down)
    let cellY: Double = (py / cell).rounded(.down)
    let speck: [Double] = hash3(cellX + film * 7, cellY + film * 3)
    let spotX: Double = (cellX + 0.2 + 0.6 * speck[0]) * cell
    let spotY: Double = (cellY + 0.2 + 0.6 * speck[1]) * cell
    let dusty: Bool = speck[2] > 1 - 0.02 * wear
    let dust: Double = dusty ? clamp(0.004 * s + 0.5 - hypot(px - spotX, py - spotY)) : 0
    tone += (0.05 - tone) * dust
    let line: [Double] = hash3((look.time * 6).rounded(.down), 5)
    let scratched: Bool = line[0] > 1 - 0.6 * wear
    let scratch: Double = scratched ? clamp(0.0015 * s + 0.5 - abs(px - line[1] * w)) : 0
    tone += (0.85 - tone) * 0.7 * scratch
    tone += 0.12 * wear * (hash1(px + film * 37, py + film * 17) - 0.5)
    tone *= 1 + 0.04 * wear * (hash1(film, 11) - 0.5)
    let sepia: [Double] = [1.07, 0.97, 0.8]
    return sepia.map { clamp(tone * (1 + ($0 - 1) * wear)) }
  }

  /// Distance to an arc of radius `r` around (`ox`, `oy`), centred on the
  /// direction whose cosine and sine are (`mx`, `my`), reaching as far to
  /// either side as the angle whose sine and cosine are (`ex`, `ey`).
  private func arc(
    _ px: Double, _ py: Double, _ ox: Double, _ oy: Double, _ r: Double, _ mx: Double,
    _ my: Double, _ ex: Double, _ ey: Double
  ) -> Double {
    let x0: Double = px - ox
    let y0: Double = py - oy
    let qx: Double = abs(x0 * my - y0 * mx)
    let qy: Double = x0 * mx + y0 * my
    if ey * qx > ex * qy { return hypot(qx - ex * r, qy - ey * r) }
    return abs(hypot(qx, qy) - r)
  }

  /// Signed distance to the digit `n`, 1 to 3, one unit tall around the
  /// origin, drawn in strokes 0.15 wide.
  private func digit(_ px: Double, _ py: Double, _ n: Double) -> Double {
    var d: Double
    if n < 1.5 {
      let stem: Double = segment(px, py, 0.04, -0.425, 0.04, 0.425)
      let flag: Double = segment(px, py, 0.04, 0.425, -0.14, 0.27)
      let foot: Double = segment(px, py, -0.16, -0.425, 0.24, -0.425)
      d = min(min(stem, flag), foot)
    } else if n < 2.5 {
      let bow: Double = arc(px, py, 0, 0.2, 0.225, 0.4617486, 0.8870108, 0.9990482, -0.0436194)
      let slope: Double = segment(px, py, 0.19485571, 0.0875, -0.22, -0.425)
      let foot: Double = segment(px, py, -0.22, -0.425, 0.24, -0.425)
      d = min(min(bow, slope), foot)
    } else {
      let upper: Double = arc(px, py, -0.01, 0.235, 0.19, 0.8660254, 0.5, 0.8660254, -0.5)
      let lower: Double = arc(px, py, 0, -0.195, 0.23, 0.8660254, -0.5, 0.8660254, -0.5)
      let waist: Double = segment(px, py, -0.07, 0.04, 0, 0.04)
      d = min(min(upper, lower), waist)
    }
    return d - 0.075
  }

  /// The glitch at `look`: blocks, square to thin slices as its shape rises,
  /// that jump, split their colours and go black once, in a hashed order.
  private func glitch(_ px: Double, _ py: Double, _ look: IntroOutroLook) -> [Double] {
    let k: Double = look.amount
    let s = Double(min(width, height))
    let blockX: Double = s * (0.12 + 0.38 * look.shape)
    let blockY: Double = s * (0.12 - 0.085 * look.shape)
    let cellX: Double = (px / blockX).rounded(.down)
    let cellY: Double = (py / blockY).rounded(.down)
    let order: Double = hash1(cellX + 17, cellY + 31)
    let hit: Double = clamp(1 - (order - k) / 0.3) * clamp(6 * k)
    let jumps: Double = (look.time * 12).rounded(.down)
    let jump: [Double] = hash3(cellX + jumps * 13, cellY * 7 + jumps * 5)
    let jumping: Double = jump[0] >= 0.45 ? 1 : 0
    var shift: Double = jumping * (jump[1] - 0.5) * 0.8 * blockX * hit
    let band: Double = (py / (0.02 * s)).rounded(.down)
    let tear: [Double] = hash3(band, jumps + 50)
    let torn: Double = tear[0] >= 0.9 ? 1 : 0
    shift += torn * (tear[1] - 0.5) * 0.12 * s * 4 * k * (1 - k)
    let qx: Double = px + shift
    let split: Double = 0.02 * s * hit * (jump[2] + 0.25)
    let shown: Double = order >= k ? 1 : 0
    return [
      tap(qx + split, py)[0] * shown, tap(qx, py)[1] * shown, tap(qx - split, py)[2] * shown,
    ]
  }

  /// The picture in square pixels by `amount`, in tenths: from the frame's
  /// own to `s / 40` across at the bottom of the slider and `s / 4` at the
  /// top, each the average of 16 taps.
  private func pixelate(_ px: Double, _ py: Double, amount k: Double, shape: Double) -> [Double]
  {
    let cx: Double = 0.5 * Double(width)
    let cy: Double = 0.5 * Double(height)
    let s = Double(min(width, height))
    let coarse: Double = (10 * k + 0.5).rounded(.down) / 10
    let size: Double = pow(s / (40 - 36 * shape), coarse)
    if size < 1.5 { return tap(px, py) }
    let centreX: Double = cx + ((px - cx) / size + 0.5).rounded(.down) * size
    let centreY: Double = cy + ((py - cy) / size + 0.5).rounded(.down) * size
    var sum = [Double](repeating: 0, count: 3)
    for i in 0..<4 {
      for j in 0..<4 {
        let ox: Double = (Double(i) - 1.5) * 0.25 * size
        let oy: Double = (Double(j) - 1.5) * 0.25 * size
        let color: [Double] = tap(centreX + ox, centreY + oy)
        for c in 0..<3 { sum[c] += color[c] }
      }
    }
    return sum.map { $0 / 16 }
  }

  /// The shutter closed by `amount`, with five to twelve blades as `shape`
  /// rises: dark plates with straight edges, each laid on the one before it,
  /// that turn as the opening between them shrinks. Where a pixel lies under
  /// several, the top one is the last of them going round; the blades either
  /// side of it are laid over the picture in order.
  private func shutter(_ px: Double, _ py: Double, amount k: Double, shape: Double) -> [Double] {
    let cx: Double = 0.5 * Double(width)
    let cy: Double = 0.5 * Double(height)
    let s = Double(min(width, height))
    let far: Double = (cx * cx + cy * cy).squareRoot()
    let wedge: Double = 6.2831853 / (5 + (7 * shape + 0.5).rounded(.down))
    let rim: Double = 0.05 * s
    let a: Double = (far + rim + 3) * (1 - k) - 2
    let turn: Double = 0.5 - 1.6 * k
    let dx: Double = px - cx
    let dy: Double = py - cy
    let r: Double = max(hypot(dx, dy), 0.001)
    let ahead: Double = acos(min(max(a / r, -1), 1))
    let top: Double = ((atan2(dy, dx + 0.0001) + ahead - turn) / wedge).rounded(.down)
    let phi: Double = turn + (top - 1) * wedge
    let normals: [(x: Double, y: Double)] = (0..<4).map { i in
      (cos(phi + Double(i) * wedge), sin(phi + Double(i) * wedge))
    }
    let reach: [Double] = normals.map { dx * $0.x + dy * $0.y }
    let near: Double = 1 - clamp((a - max(reach[0], reach[1], reach[2])) / rim)
    let dim: Double = 1.1 - 0.45 * min(r / far, 1)
    var color: [Double] = tap(px, py).map { $0 * (1 - 0.45 * near * near) }
    for i in 0..<3 {
      let lit: Double = -0.6 * normals[i].x + 0.8 * normals[i].y
      let glint: Double = 0.5 - 0.5 * lit
      let tone: Double = (0.085 + 0.055 * lit) * dim
      let depth: Double = reach[i] - a
      let gap: Double = max(a - reach[i + 1], 0)
      let edge: Double =
        clamp(max(1, 0.004 * s) + 0.5 - depth) + 0.3 * exp(-max(depth, 0) / (0.012 * s))
      let plate: [Double] = mix(
        [tone * 0.92, tone * 0.95, tone], [0.86, 0.88, 0.92],
        min(edge * (0.15 + 0.85 * glint * glint), 1))
      let shade: Double = 1 - 0.6 * exp(-gap / (0.03 * s))
      color = mix(color, plate.map { $0 * shade }, clamp(depth + 0.5))
    }
    return color
  }

  /// The blinds closed by `amount`, with six to twenty slats as `shape`
  /// rises, the lower ones trailing behind the top one by `swing`: dark slats
  /// that turn about their middles, from facing the frame to edge on. A pixel
  /// is drawn from the slats whose middles lie either side of it, laid over
  /// the picture with the upper one on top.
  private func blinds(
    _ px: Double, _ py: Double, amount k: Double, shape: Double, swing: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let count: Double = 6 + (14 * shape + 0.5).rounded(.down)
    let band: Double = h / count
    let u: Double = (h - py) / band - 0.5
    let i: Double = u.rounded(.down)
    let below: Double = (u - i) * band
    let closed = { (slat: Double) -> Double in
      slat < 0 || slat > count - 1 ? 0 : self.clamp(k - 0.3 * swing * slat / (count - 1))
    }
    let closedA: Double = closed(i)
    let closedB: Double = closed(i + 1)
    let extentA: Double = 0.5 * (band + 2) * sin(1.5707963 * closedA)
    let extentB: Double = 0.5 * (band + 2) * sin(1.5707963 * closedB)
    let rim: Double = 0.15 * band
    let nearA: Double = 0.4 * closedA * exp(-max(below - extentA, 0) / rim)
    let nearB: Double = 0.2 * closedB * exp(-max(band - below - extentB, 0) / rim)
    let side: Double = px / (0.5 * w) - 1
    let dim: Double = 1 - 0.3 * side * side
    let line: Double = max(1, 0.003 * s)
    var color: [Double] = tap(px, py).map { $0 * (1 - min(nearA + nearB, 0.6)) }
    let slats: [(y: Double, extent: Double, closed: Double)] = [
      (band - below, extentB, closedB), (-below, extentA, closedA),
    ]
    for slat in slats {
      let y: Double = slat.y
      let extent: Double = slat.extent
      let cover: Double = clamp(min(y + 0.5, extent) - max(y - 0.5, -extent))
      let v: Double = min(max(y / max(extent, 0.001), -1), 1)
      let angle: Double = 1.5707963 * (1 - slat.closed) + 0.5 * v
      let lit: Double = max(0.6 * sin(angle) + 0.8 * cos(angle), 0)
      let top: Double = max(extent - y, 0)
      let bottom: Double = max(y + extent, 0)
      let edge: Double = clamp(line + 0.5 - top) + 0.25 * exp(-top / (0.01 * s))
      let glint: Double = edge * clamp(extent / (3 * line))
      let tone: Double = (0.06 + 0.16 * lit * lit) * dim
      let face: [Double] = mix(
        [0.92 * tone, 0.95 * tone, tone], [0.6 * dim, 0.62 * dim, 0.66 * dim],
        min(glint * (0.35 + 0.45 * (1 - slat.closed)), 1))
      let shadow: Double = 1 - 0.5 * clamp(line + 0.5 - bottom)
      color = mix(color, face.map { $0 * shadow }, cover)
    }
    return color
  }

  /// The curtains of an intro or outro, drawn in by `amount`, with three to
  /// twelve folds as `shape` rises, their bottoms trailing behind by `swing`.
  private func curtain(
    _ px: Double, _ py: Double, base: [Double], amount k: Double, shape: Double,
    swing: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let cx: Double = 0.5 * w
    let yN: Double = py / h
    let full: Double = cx + 1
    let below: Double = (1 - yN) * (1 - yN)
    let reach: Double = max(full * k - swing * 0.18 * cx * below, 0)
    let inset: Double = reach - min(px, w - px)
    let cloth: Double = clamp(inset + 0.5)
    let into: Double = min(max(inset, 0), reach)
    let along: Double = into / max(reach, 0.001)
    let excess: Double = max(full - reach, 0)
    let squeeze: Double = 1 + 3 * excess * along * along / max(reach, 0.001)
    let folds: Double = 3 + 9 * shape
    let foldWidth: Double = full / folds
    let gathered: Double = into + excess * along * along * along
    var fold: Double = gathered / foldWidth * (0.92 + 0.08 * yN)
    fold += 0.12 * sin(2.3 * fold + 0.4)
    let a: Double = 6.2831853 * fract(fold)
    let crisp: Double = clamp(foldWidth / squeeze / (0.012 * s) - 0.5)
    let relief: Double = crisp * (0.7 + 0.3 * sin(1.7 * fold + 0.6))
    let bulge: Double = sin(a) + 0.3 * sin(2 * a + 1.3)
    let ridge: Double = 0.5 + 0.5 * relief * bulge / 1.3
    let slope: Double = cos(a) + 0.6 * cos(2 * a + 1.3)
    let facing: Double = relief * slope / 1.6
    let nap: Double = 1 + 0.05 * relief * sin(43.982297 * fold + 1)
    let stack: Double = 1 - 0.35 * clamp((squeeze - 1) / 6)
    let lit: Double = 0.12 + 0.6 * ridge + 0.4 * (0.5 + 0.5 * facing)
    let diffuse: Double = lit * nap * stack
    let sheen: Double = facing * facing * (0.5 + 0.5 * facing)
    let stage: Double = 0.62 + 0.48 * yN
    let top: Double = 1 - 0.45 * exp((yN - 1) / 0.06)
    let edge: Double = 1 - 0.45 * exp(-max(inset, 0) / (0.006 * s))
    let light: Double = stage * top * edge
    let velvet: [Double] = [0.52, 0.03, 0.06]
    let shine: [Double] = [0.4, 0.09, 0.1]
    let near: Double = min(reach / (0.04 * s), 1)
    let fall: Double = exp(min(inset, 0) / (0.04 * s))
    let shade: Double = (1 - 0.55 * near * fall) * (1 - 0.2 * k)
    var out = [Double](repeating: 0, count: 3)
    for i in 0..<3 {
      let fabric: Double = (velvet[i] * diffuse + shine[i] * sheen) * light
      let picture: Double = base[i] * shade
      out[i] = picture + (fabric - picture) * cloth
    }
    return out
  }

  /// A spotlight's strength at a pixel: a flat top and a short, soft edge.
  private func spot(_ px: Double, _ py: Double, _ cx: Double, _ cy: Double, _ reach: Double)
    -> Double
  {
    let dx: Double = (px - cx) / reach
    let dy: Double = (py - cy) / reach
    let r2: Double = dx * dx + dy * dy
    return exp(-r2 * r2 * r2)
  }

  private func spotlight(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, spread: Double, speed: Double
  ) -> [Double] {
    let t: Double = seconds * speed
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let warmX: Double = w * path(0.5, 0.28, 0.41, 0.3, t)
    let warmY: Double = h * path(0.56, 0.2, 0.53, 1.7, t)
    let coolX: Double = w * path(0.5, 0.3, 0.33, 3.4, t)
    let coolY: Double = h * path(0.44, 0.22, 0.47, 0.6, t)
    let warm: Double = spot(px, py, warmX, warmY, 0.2 * l * spread)
    let cool: Double = spot(px, py, coolX, coolY, 0.17 * l * spread)
    let warmColor: [Double] = [1.12, 1.04, 0.9]
    let coolColor: [Double] = [0.92, 0.98, 1.12]
    let dark: Double = 0.8 * intensity
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let lit: Double = max(warmColor[k] * warm, coolColor[k] * cool)
      out[k] = clamp(base[k] * (1 - dark + dark * lit))
    }
    return out
  }

  /// One of the party lights' colours; see `PartyLights.color`.
  private func partyColor(_ stage: Double, _ group: Double) -> [Double] {
    let offsets: [Double] = [0, 2.0 / 3.0, 1.0 / 3.0]
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let hue: Double = fract(0.08 + stage * 0.381966 + group / 3 + offsets[k])
      let channel: Double = clamp(abs(hue * 6 - 3) - 1)
      out[k] = 1 + (channel - 1) * 0.8
    }
    return out
  }

  private func disco(
    _ px: Double, _ py: Double, intensity: Double, phase: Double, stage: Double, blend: Double,
    spotSize: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let ballX: Double = 0.5 * w
    let ballY: Double = h + 0.35 * l
    let dx: Double = px - ballX
    let dy: Double = py - ballY
    let spacing: Double = 0.085 * l
    let ring: Double = ((dx * dx + dy * dy).squareRoot() / spacing).rounded(.down)
    let odd: Double = ring - 2 * (ring / 2).rounded(.down)
    let cell: Double = 1.1 / (ring + 0.5)
    let spin: Double = 0.25 * phase
    let turn: Double = atan2(dx, -dy) + spin
    let index: Double = (turn / cell + 0.5 * odd).rounded(.down)
    let centreTurn: Double = (index + 0.5 - 0.5 * odd) * cell - spin
    let radius: Double = (ring + 0.5) * spacing
    let centreX: Double = ballX + radius * sin(centreTurn)
    let centreY: Double = ballY - radius * cos(centreTurn)
    let shape: Double = 0.75 + 0.5 * fract(index * 0.618034 + ring * 0.371)
    let size: Double = 0.018 * l * spotSize * shape
    let qx: Double = (px - centreX) / size
    let qy: Double = (py - centreY) / size
    let r2: Double = qx * qx + qy * qy
    let spot: Double = exp(-r2 * r2 * r2)
    let sum: Double = index + ring
    let group: Double = sum - 3 * (sum / 3).rounded(.down)
    let color: [Double] = mix(partyColor(stage - 1, group), partyColor(stage, group), blend)
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let light: Double = intensity * spot * color[k] * (0.25 + 0.75 * base[k])
      out[k] = clamp(base[k] * (1 - 0.4 * intensity) + light)
    }
    return out
  }

  private func laser(
    _ px: Double, _ py: Double, intensity: Double, phase: Double, stage: Double, blend: Double,
    beams: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let dx: Double = px - 0.5 * w
    let dy: Double = py - (h + 0.02 * l)
    let dist: Double = (dx * dx + dy * dy).squareRoot()
    let angle: Double = atan2(dx, -dy)
    let aim: Double = 0.5 * sin(0.8 * phase)
    let spread: Double = 0.14 + 0.05 * sin(0.45 * phase + 1.3)
    let first: [Double] = mix(partyColor(stage - 1, 0), partyColor(stage, 0), blend)
    let second: [Double] = mix(partyColor(stage - 1, 1.5), partyColor(stage, 1.5), blend)
    let core: Double = 0.0022 * l
    let glow: Double = 0.012 * l
    var light = [Double](repeating: 0, count: 3)
    for i in 0..<Int(beams) {
      let offset: Double = angle - aim - (Double(i) - 0.5 * (beams - 1)) * spread
      let across: Double = dist * abs(sin(offset))
      let beam: Double = exp(-across * across / (core * core)) + 0.35 * exp(-across / glow)
      let color: [Double] = i % 2 == 0 ? first : second
      for k in 0..<3 { light[k] += beam * color[k] }
    }
    let fade: Double = 1 / (1 + dist / (0.8 * l))
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      out[k] = clamp(base[k] * (1 - 0.35 * intensity) + intensity * fade * light[k])
    }
    return out
  }

  private func lightning(
    _ px: Double, _ py: Double, flash: Double, bolt: Double, shape: [Double], tint: [Double],
    glow glowColor: [Double]
  ) -> [Double] {
    let base: [Double] = tap(px, py)
    if flash <= 0 && bolt <= 0 { return base }
    let w = Double(width)
    let h = Double(height)
    let l: Double = max(w, h)
    let top: Double = h + 0.02 * l
    let rise: Double = (top - shape[1] * h) / 8
    var xs: [Double] = [shape[0] * w]
    var ys: [Double] = [top]
    for i in 1...8 {
      xs.append(shape[1 + i] * w)
      ys.append(top - Double(i) * rise)
    }
    var trunk: Double = .infinity
    for i in 0..<8 {
      trunk = min(trunk, segment(px, py, xs[i], ys[i], xs[i + 1], ys[i + 1]))
    }
    let branchXs: [Double] = [xs[3], shape[10] * w, shape[11] * w, shape[12] * w]
    let branchYs: [Double] = [ys[3], top - 4 * rise, top - 5 * rise, top - 6 * rise]
    var side: Double = .infinity
    for i in 0..<3 {
      side = min(
        side, segment(px, py, branchXs[i], branchYs[i], branchXs[i + 1], branchYs[i + 1]))
    }
    let lineWidth: Double = 0.003 * l
    let trunkEnd: Double = clamp((py - ys[8]) / (2 * rise))
    let sideEnd: Double = clamp((py - branchYs[3]) / (2 * rise))
    let trunkCore: Double = (0.3 + 0.7 * trunkEnd) * exp(-trunk * trunk / (lineWidth * lineWidth))
    let sideCore: Double =
      0.7 * shape[13] * sideEnd * exp(-side * side / (0.36 * lineWidth * lineWidth))
    let trunkGlow: Double = (0.3 + 0.7 * trunkEnd) * exp(-trunk / (0.035 * l))
    let sideGlow: Double = 0.5 * shape[13] * sideEnd * exp(-side / (0.025 * l))
    let core: Double = min(trunkCore + sideCore, 1)
    let glow: Double = trunkGlow + sideGlow
    let coreColor: [Double] = [0.95, 0.97, 1.0]
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let lit: Double = base[k] * (1 + 0.9 * flash * tint[k]) + 0.22 * flash * tint[k]
      let light: Double = bolt * (core * coreColor[k] + 0.6 * glow * glowColor[k])
      out[k] = clamp(lit + light)
    }
    return out
  }

  /// Where the lens flare's passes find the brightest spot of the test
  /// frame, and how bright it is, kept as their 8-bit textures keep it.
  private func lensFlareLight() -> (x: Double, y: Double, bright: Double) {
    let w = Double(width)
    let h = Double(height)
    let grid = LensFlareVideoEffect.grid(width: width, height: height)
    let cellWidth: Double = w / Double(grid.across)
    let cellHeight: Double = h / Double(grid.up)
    var peaks: [Double] = []
    var cellX: [Double] = []
    var cellY: [Double] = []
    for j in 0..<grid.up {
      for i in 0..<grid.across {
        var top: Double = -1
        var sum: Double = 0
        var atX: Double = 0
        var atY: Double = 0
        for b in 0..<32 {
          for a in 0..<32 {
            let ox: Double = (Double(a) + 0.5) / 32
            let oy: Double = (Double(b) + 0.5) / 32
            let v: Double = luma(tap((Double(i) + ox) * cellWidth, (Double(j) + oy) * cellHeight))
            let next: Double = max(top, v)
            let keep: Double = exp(400 * (top - next))
            let weight: Double = exp(400 * (v - next))
            sum = sum * keep + weight
            atX = atX * keep + ox * weight
            atY = atY * keep + oy * weight
            top = next
          }
        }
        peaks.append(kept16(top + log(sum / 1024) / 400))
        cellX.append((Double(i) + kept8(atX / sum)) * cellWidth)
        cellY.append((Double(j) + kept8(atY / sum)) * cellHeight)
      }
    }
    var best: Double = 0
    var top: Double = -1
    var picked: Double = 0
    var seedX: Double = 0
    var seedY: Double = 0
    for k in peaks.indices {
      let score: Double = peaks[k] + 0.005 * cellY[k] / h
      let next: Double = max(top, score)
      let keep: Double = exp(400 * (top - next))
      let weight: Double = exp(400 * (score - next))
      picked = picked * keep + weight
      seedX = seedX * keep + cellX[k] * weight
      seedY = seedY * keep + cellY[k] * weight
      top = next
      best = max(best, peaks[k])
    }
    let reach: Double = max(w, h) / 16
    var lightX: Double = seedX / picked
    var lightY: Double = seedY / picked
    var bright: Double = best
    for _ in 0..<4 {
      var near: Double = 0
      var shiftX: Double = 0
      var shiftY: Double = 0
      var shine: Double = 0
      for k in peaks.indices {
        let dx: Double = cellX[k] - lightX
        let dy: Double = cellY[k] - lightY
        let apart: Double = (dx * dx + dy * dy) / (reach * reach)
        let weight: Double = exp(400 * (peaks[k] - best) - 0.5 * apart)
        near += weight
        shiftX += dx * weight
        shiftY += dy * weight
        shine += peaks[k] * weight
      }
      lightX += shiftX / (near + 1e-20)
      lightY += shiftY / (near + 1e-20)
      bright = (shine + bright * 1e-20) / (near + 1e-20)
    }
    return (kept16(lightX / w) * w, kept16(lightY / h) * h, kept16(bright))
  }

  /// `x`, from 0 to 1, as two 8-bit channels keep it.
  private func kept16(_ x: Double) -> Double { (min(max(x, 0), 1) * 65535).rounded() / 65535 }

  /// `x`, from 0 to 1, as one 8-bit channel keeps it.
  private func kept8(_ x: Double) -> Double { (min(max(x, 0), 1) * 255).rounded() / 255 }

  /// Red at 0, through yellow, green and cyan, to blue at 2/3.
  private func spectrum(_ x: Double) -> [Double] {
    [0, 2.0 / 3, 1.0 / 3].map { clamp(abs(fract(x + $0) * 6 - 3) - 1) }
  }

  private func lensFlare(
    _ px: Double, _ py: Double, intensity: Double, color: [Double], size flareSize: Double,
    sensitivity: Double, light: (x: Double, y: Double, bright: Double)
  ) -> [Double] {
    let base: [Double] = tap(px, py)
    let threshold: Double = 1 - 0.4 * sensitivity
    let shown: Double = intensity * smoothstep(threshold - 0.25, threshold, light.bright)
    if shown <= 0 { return base }
    let w = Double(width)
    let h = Double(height)
    let s: Double = max(w, h) * flareSize
    let dx: Double = px - light.x
    let dy: Double = py - light.y
    let r: Double = (dx * dx + dy * dy).squareRoot()
    let glow: Double = exp(-r * r / (0.0009 * s * s)) + 0.35 * exp(-r / (0.07 * s))
    let c: Double = abs(cos(3 * atan2(dy, abs(dx) + 0.001)))
    let c4: Double = c * c * c * c
    let star: Double = 0.45 * c4 * c4 * c4 * exp(-r / (0.06 * s))
    let streak: Double = 0.8 * exp(-abs(dy) / (0.004 * s)) * exp(-abs(dx) / (0.28 * s))
    let edge: Double = (r - 0.16 * s) / (0.018 * s)
    let ring: Double = 0.22 * exp(-edge * edge)
    let rainbow: [Double] = spectrum(0.33 - 0.33 * min(max(edge, -1), 1))
    let axisX: Double = 0.5 * w - light.x
    let axisY: Double = 0.5 * h - light.y
    func ghost(_ along: Double, _ radius: Double) -> Double {
      let gx: Double = px - (light.x + along * axisX)
      let gy: Double = py - (light.y + along * axisY)
      let x: Double = (gx * gx + gy * gy).squareRoot() / (radius * s)
      return (0.55 + 0.45 * smoothstep(0.3, 0.95, x)) * (1 - smoothstep(0.85, 1, x))
    }
    let ghosts: [(tint: [Double], strength: Double, along: Double, radius: Double)] = [
      ([0.35, 1, 0.55], 0.12, 0.45, 0.035), ([1, 0.75, 0.4], 0.22, 0.8, 0.012),
      ([0.7, 0.45, 1], 0.08, 1.3, 0.08), ([0.4, 0.65, 1], 0.06, 1.7, 0.13),
      ([1, 0.5, 0.3], 0.12, 2.0, 0.045),
    ]
    let shine: Double = glow + star + streak
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      var flare: Double = color[k] * shine + ring * rainbow[k]
      for g in ghosts { flare += g.tint[k] * g.strength * ghost(g.along, g.radius) }
      let lit: Double = clamp(flare * shown)
      out[k] = 1 - (1 - base[k]) * (1 - lit)
    }
    return out
  }

  private func policeLights(
    _ px: Double, _ py: Double, intensity: Double, pulse: [Double], left: [Double],
    right: [Double], spread: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let base: [Double] = tap(px, py)
    let reachX: Double = 0.5 * w * spread
    let reachY: Double = 0.55 * h * spread
    let y: Double = (py - 0.62 * h) / reachY
    let leftX: Double = (px + 0.1 * w) / reachX
    let rightX: Double = (1.1 * w - px) / reachX
    let fromLeft: Double = leftX * leftX + y * y
    let fromRight: Double = rightX * rightX + y * y
    let leftLight: Double = pulse[0] * (0.8 * exp(-fromLeft) + 0.7 * exp(-5 * fromLeft))
    let rightLight: Double = pulse[1] * (0.8 * exp(-fromRight) + 0.7 * exp(-5 * fromRight))
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let light: Double = leftLight * left[k] + rightLight * right[k]
      out[k] = clamp(base[k] * (1 - 0.3 * intensity) + intensity * light * (0.4 + 0.8 * base[k]))
    }
    return out
  }

  /// One aurora curtain at `x` across, in shorter sides, and `d` down, as a
  /// share of the height.
  private func auroraCurtain(
    x: Double, d: Double, t: Double, edge: Double, rise: Double, phase: Double
  ) -> [Double] {
    let wave1: Double = 0.5 * sin(1.3 * x + 0.21 * t + phase)
    let wave2: Double = 0.32 * sin(3.1 * x - 0.33 * t + 2 * phase)
    let wave3: Double = 0.18 * sin(7.7 * x + 0.57 * t + 3 * phase)
    let wave: Double = wave1 + wave2 + wave3
    let h: Double = edge * (1 + 0.3 * wave) - d
    let below: Double = max(-h, 0) / (0.05 * edge)
    let above: Double = max(h, 0) / rise
    let warp: Double = 2.5 * sin(5.3 * x + 0.5 * t + phase)
    let comb: Double = 0.5 + 0.5 * sin(37 * x + warp + 0.9 * t)
    let fine: Double = 0.5 + 0.5 * sin(83 * x - 1.3 * t + 2 * phase)
    let rays: Double = 0.35 + 0.45 * comb * comb + 0.2 * fine
    let along: Double = 0.55 + 0.45 * sin(2.3 * x - 0.29 * t + 4 * phase)
    let rim: Double = 0.7 + 0.6 * exp(-6 * above)
    let greenGlow: Double = exp(-above) * rim
    let violetRise: Double = smoothstep(0.3, 1.6, above)
    let violetGlow: Double = 0.6 * violetRise * exp(-0.4 * above)
    let cut: Double = exp(-below * below) * rays * along
    let green: [Double] = [0.2, 1.0, 0.55]
    let violet: [Double] = [0.7, 0.3, 1.0]
    var color = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let glow: Double = green[k] * greenGlow + violet[k] * violetGlow
      color[k] = glow * cut
    }
    return color
  }

  private func aurora(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, hue: Double, reach: Double,
    speed: Double
  ) -> [Double] {
    let x: Double = px / Double(min(width, height))
    let d: Double = 1 - py / Double(height)
    let t: Double = seconds * speed
    let front: [Double] = auroraCurtain(
      x: x, d: d, t: t, edge: reach, rise: 0.3 * reach, phase: 0)
    let middle: [Double] = auroraCurtain(
      x: 0.83 * x + 0.37, d: d, t: t, edge: 0.72 * reach, rise: 0.26 * reach, phase: 1.7)
    let back: [Double] = auroraCurtain(
      x: 1.21 * x - 0.61, d: d, t: t, edge: 0.5 * reach, rise: 0.22 * reach, phase: 3.9)
    let haze: Double = 0.3 * exp(-2 * d / reach)
    let sky: [Double] = [0.28, 0.16, 0.55]
    var light = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let curtains: Double = front[k] + 0.75 * middle[k] + 0.55 * back[k]
      light[k] = curtains + sky[k] * haze
    }
    let turned: [Double] = turnHue(light, degrees: hue)
    let base: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let lit: Double = clamp(turned[k] * intensity)
      out[k] = 1 - (1 - base[k]) * (1 - lit)
    }
    return out
  }

  private func fireWobble(_ t: Double, _ seed: Double) -> Double {
    let a: Double = 0.5 * sin(3.1 * t + 1.7 * sin(0.83 * t + seed) + seed)
    let b: Double = 0.3 * sin(7.3 * t + 1.1 * sin(1.9 * t + 2 * seed) + 3 * seed)
    let c: Double = 0.2 * sin(13.1 * t + 0.6 * sin(3.7 * t + 3 * seed) + 5 * seed)
    return a + b + c
  }

  /// The firelight's wobble `seed`, ahead by `lead`, blended into its start
  /// over the end of a `loop` long window.
  private func fireFlicker(
    _ lead: Double, _ seed: Double, time: Double, loop: Double, speed: Double
  ) -> Double {
    let t: Double = time * speed + lead
    let fadeStart: Double = loop - min(1, 0.3 * loop)
    let blend: Double = loop > 0 ? smoothstep(fadeStart, loop, time) : 0
    let now: Double = fireWobble(t, seed)
    let start: Double = fireWobble(t - loop * speed, seed)
    return now + (start - now) * blend
  }

  /// `base` lit by the firelight's glow at `qx`, `qy` of its radii from the
  /// fire, `lick` times as bright, on top of `ambient`.
  private func firelit(
    _ base: [Double], _ ambient: [Double], _ qx: Double, _ qy: Double, lick: Double,
    color: [Double]
  ) -> [Double] {
    let glow: Double = exp(-(qx * qx + qy * qy))
    let heat: [Double] = mix(color, [1.0, 0.85, 0.6], 0.4 * glow)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let light: Double = ambient[k] + heat[k] * (0.9 * glow * lick)
      let lit: Double = clamp(base[k] * light)
      let haze: Double = clamp(heat[k] * (0.3 * glow * glow * lick))
      out[k] = 1 - (1 - lit) * (1 - haze)
    }
    return out
  }

  private func limitFireFlicker(_ steady: [Double], _ flickering: [Double]) -> [Double] {
    func linear(_ c: Double) -> Double {
      c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }
    let start = steady.map(linear)
    let end = flickering.map(linear)
    let delta = zip(end, start).map { $0.0 - $0.1 }
    let lumaSwing = abs(0.2126 * delta[0] + 0.7152 * delta[1] + 0.0722 * delta[2])
    let redStart = start[0] - start[1] - start[2]
    let redEnd = end[0] - end[1] - end[2]
    let redSwing = max(redStart, redEnd) > 0 ? abs(redEnd - redStart) : 0
    let limit = 1 + max(lumaSwing / 0.035, redSwing / 0.016)
    return zip(start, delta).map { start, delta in
      let c = start + delta / limit
      return c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055
    }
  }

  private func firelight(
    _ px: Double, _ py: Double, intensity: Double, seconds: Double, loop: Double,
    center: Double, color: [Double], reach: Double, flicker: Double, speed: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let rx: Double = 1.5 * reach * h
    let ry: Double = reach * h
    let fx: Double = center * w
    let fy: Double = -0.15 * ry
    let stillX: Double = (px - fx) / rx
    let stillY: Double = (py - fy) / ry
    let base: [Double] = tap(px, py)
    let brightest: Double = max(max(color[0], color[1]), max(color[2], 0.001))
    let cx: Double = px / w * 2 - 1
    let cy: Double = py / h * 2 - 1
    let corner: Double = smoothstep(0.5, 1.4, (cx * cx + cy * cy).squareRoot())
    let still: Double = (stillX * stillX + stillY * stillY).squareRoot()
    let far: Double = smoothstep(0.6, 1.8, still)
    let shade: Double = clamp(0.6 * far + 0.4 * corner)
    let cool: [Double] = [0.4, 0.46, 0.6]
    var ambient = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let tint: Double = 1 + (color[k] / brightest - 1) * 0.35
      let dim: Double = 0.8 + (cool[k] - 0.8) * shade
      ambient[k] = dim * tint
    }
    let steady: [Double] = firelit(base, ambient, stillX, stillY, lick: 1, color: color)
    let swayWobble: Double = fireFlicker(0, 4.1, time: seconds, loop: loop, speed: speed)
    let reachWobble: Double = fireFlicker(0, 0, time: seconds, loop: loop, speed: speed)
    let lickWobble: Double = fireFlicker(
      0.4 * px / s, 2.3, time: seconds, loop: loop, speed: speed)
    let sway: Double = 0.03 * s * flicker * swayWobble
    let reachNow: Double = 1 + 0.12 * flicker * reachWobble
    let lick: Double = 1 + 0.1 * flicker * lickWobble
    let qx: Double = (px - fx - sway) / (rx * reachNow)
    let qy: Double = (py - fy) / (ry * reachNow)
    let flickering: [Double] = firelit(base, ambient, qx, qy, lick: lick, color: color)
    return limitFireFlicker(mix(base, steady, intensity), mix(base, flickering, intensity))
  }

  /// How the black light makes `c` fluoresce: the colour it glows in, and
  /// how strongly, 0 to 1.
  private func fluoresce(_ c: [Double]) -> (neon: [Double], amount: Double) {
    let hi: Double = max(max(c[0], c[1]), c[2])
    let lo: Double = min(min(c[0], c[1]), c[2])
    let chroma: Double = hi - lo
    let level: Double = c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114
    let white: Double = smoothstep(0.55, 0.95, level)
    let vivid: Double = smoothstep(0.4, 0.9, hi) * smoothstep(0.25, 0.65, chroma)
    let hue: [Double] = c.map { (channel: Double) -> Double in
      (channel - lo) / max(chroma, 0.001)
    }
    let lean: Double = smoothstep(0.1, 0.4, chroma)
    let pink: Double = hue[0] * (1 - hue[1])
    let green: Double = hue[1] * hue[1] * (1 - hue[2])
    let blue: Double = hue[2] * (1 - hue[0])
    let violet: [Double] = [0.55, 0.3, 1.0]
    let pinkColor: [Double] = [1.0, 0.2, 0.7]
    let greenColor: [Double] = [0.3, 1.0, 0.25]
    let blueColor: [Double] = [0.25, 0.45, 1.0]
    let weight: Double = 0.15 + pink + green + blue
    var neon = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let sum: Double =
        0.15 * violet[k] + pink * pinkColor[k] + green * greenColor[k] + blue * blueColor[k]
      neon[k] = sum / weight
    }
    neon = mix(violet, neon, lean)
    neon = mix(neon, [0.75, 0.75, 1.0], 0.5 * white * (1 - lean))
    return (neon, max(white, vivid))
  }

  /// The black light's shader.
  private func blackLight(_ px: Double, _ py: Double, intensity: Double, glow: Double)
    -> [Double]
  {
    let s = Double(min(width, height))
    let color: [Double] = tap(px, py)
    let level: Double = color[0] * 0.299 + color[1] * 0.587 + color[2] * 0.114
    let own = fluoresce(color)
    let shadow: [Double] = [0.06, 0.02, 0.13]
    let tone: [Double] = [0.22, 0.08, 0.4]
    let reach: Double = s * (0.035 + 0.025 * glow)
    let spin: Double = 6.2832 * noise(px, py)
    var halo = [Double](repeating: 0, count: 3)
    for k in 0..<3 { halo[k] = own.amount * own.amount * own.neon[k] }
    var total: Double = 1
    for i in 0..<32 {
      let n = Double(i)
      let r: Double = ((n + 0.5) / 32).squareRoot()
      let angle: Double = n * 2.399963 + spin
      let g = fluoresce(tap(px + reach * r * cos(angle), py + reach * r * sin(angle)))
      let w: Double = exp(-3 * r * r)
      for k in 0..<3 { halo[k] += w * g.amount * g.amount * g.neon[k] }
      total += w
    }
    var black = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let dark: Double = shadow[k] + level * (0.3 + 0.7 * level) * tone[k]
      let lit: Double = 1 - (1 - dark) * (1 - own.amount * own.neon[k])
      let bloom: Double = clamp(0.7 * glow * halo[k] / total)
      black[k] = 1 - (1 - lit) * (1 - bloom)
    }
    return mix(color, black, intensity)
  }

  private func hash3(_ px: Double, _ py: Double) -> [Double] {
    let qx: Double = fract(px * 0.1031)
    let qy: Double = fract(py * 0.1030)
    let qz: Double = fract(px * 0.0973)
    let dx: Double = qx * (qy + 3.33)
    let dy: Double = qy * (qx + 3.33)
    let dz: Double = qz * (qz + 3.33)
    let d: Double = dx + dy + dz
    let x: Double = qx + d
    let y: Double = qy + d
    let z: Double = qz + d
    return [fract((x + y) * z), fract((x + z) * y), fract((y + z) * x)]
  }

  /// Signed distance to a heart with its tip at the origin, one unit tall.
  private func heart(_ px: Double, _ y: Double) -> Double {
    let x: Double = abs(px)
    if y + x > 1 { return hypot(x - 0.25, y - 0.75) - 0.353553 }
    let m: Double = 0.5 * max(x + y, 0)
    let a: Double = x * x + (y - 1) * (y - 1)
    let b: Double = (x - m) * (x - m) + (y - m) * (y - m)
    return min(a, b).squareRoot() * sign(x - y)
  }

  private func turn(_ dx: Double, _ dy: Double, _ angle: Double) -> (x: Double, y: Double) {
    let c: Double = cos(angle)
    let n: Double = sin(angle)
    return (c * dx + n * dy, c * dy - n * dx)
  }

  /// Per style: the cell size, how fast and which way the cells move, how far
  /// a particle sways and how many cells hold one.
  private struct ParticleLook {
    let style: Int
    var cell = 0.14
    var speed = -0.22
    var drift = 0.0
    var sway = 0.1
    var density = 0.75

    init(style: Double) {
      self.style = Int(style + 0.5)
      switch self.style {
      case 1: (cell, speed, sway, density) = (0.13, -0.32, 0.08, 0.6)
      case 2: (cell, speed, sway, density) = (0.17, 0.12, 0.1, 0.35)
      case 3: (cell, speed, sway, density) = (0.15, 0.03, 0.0, 0.45)
      case 4: (cell, speed, sway, density) = (0.2, -1.5, 0.0, 0.7)
      case 5: (cell, speed, sway, density) = (0.2, -0.14, 0.1, 0.4)
      case 6: (cell, speed, sway, density) = (0.15, -0.12, 0.1, 0.45)
      case 7: (cell, speed, sway, density) = (0.18, 0.09, 0.08, 0.35)
      case 8: (cell, speed, sway, density) = (0.32, 0.025, 0.05, 0.45)
      case 9: (cell, speed, sway, density) = (0.2, 0.1, 0.06, 0.35)
      case 10: (cell, speed, sway, density) = (0.15, -0.1, 0.08, 0.45)
      case 11: (cell, speed, sway, density) = (0.18, 0.015, 0.06, 0.4)
      case 12: (cell, speed, sway, density) = (0.13, 0.35, 0.09, 0.55)
      case 13: (cell, speed, sway, density) = (0.2, -0.2, 0.1, 0.45)
      case 14: (cell, speed, sway, density) = (0.3, 0.1, 0.06, 0.35)
      case 17: (cell, speed, sway, density) = (0.22, 0.04, 0.07, 0.8)
      case 18: (cell, speed, sway, density) = (0.14, 0.45, 0.08, 0.25)
      default: break
      }
      // How fast the cells move sideways, for the rain and petals the wind
      // slants, the fog's drift and the butterflies' flight.
      switch self.style {
      case 4: drift = 0.22
      case 6: drift = 0.08
      case 16: drift = 0.05
      case 17: drift = 0.12
      default: drift = 0
      }
    }
  }

  private func particles(
    _ px: Double, _ py: Double, look: ParticleLook, intensity: Double, seconds t: Double,
    scale: Double, speed: Double, wind: Double
  ) -> [Double] {
    let s = Double(min(width, height))
    var color: [Double] = tap(px, py)
    let drift: Double = look.drift * speed + 0.3 * wind
    if look.style == 15 {
      // The fireworks have no cells: they burst when the effect schedules.
      let bursts: [Double] = FireworksShow.at(
        seconds: t, speed: speed, intensity: intensity, beatsUs: nil)
      for slot in 0..<FireworksShow.slots {
        color = firework(
          color, px, py, s: s, scale: scale, wind: wind, seconds: t, age: bursts[2 * slot],
          seed: bursts[2 * slot + 1], alpha: 1.4)
      }
      return color
    }
    if look.style == 16 {
      return fog(color, px, py, s: s, scale: scale, seconds: t, drift: drift, thickness: intensity)
    }
    if look.style == 19 {
      return meteors(
        color, px, py, s: s, scale: scale, speed: speed, wind: wind, seconds: t,
        chance: 0.9 * intensity)
    }
    if look.style == 20 {
      return paperPlanes(
        color, px, py, s: s, scale: scale, speed: speed, wind: wind, seconds: t,
        intensity: intensity)
    }
    // The flames' sparks die out a little above them.
    let reach: Double = 0.08 + 0.22 * intensity
    var sparks: Double = 1
    if look.style == 18 {
      color = flames(
        color, px, py, s: s, scale: scale, speed: speed, wind: wind, seconds: t, reach: reach)
      sparks = 1 - smoothstep(0.5, 2.4, py / (Double(height) * reach))
    }
    let rise: Double = look.speed * speed
    let fallLength: Double = hypot(drift, rise)
    let fallX: Double = drift / fallLength
    let fallY: Double = rise / fallLength
    for k in 0..<3 {
      let layer = Double(k)
      let depth: Double = 0.55 + 0.225 * layer
      let size: Double = s * look.cell * scale * depth
      let qx: Double = (px - drift * depth * t * s) / size + 0.37 * layer
      let qy: Double = (py - rise * depth * t * s) / size
      let idx: Double = qx.rounded(.down) + 131 * layer
      let idy: Double = qy.rounded(.down) + 71 * layer
      let h: [Double] = hash3(idx, idy)
      if h[2] >= look.density * intensity { continue }
      let g: [Double] = hash3(idx + 17, idy + 17)
      let swayAngle: Double = t * (0.6 + 0.6 * g[0]) + 6.2832 * g[1]
      let dx: Double = fract(qx) - (0.25 + 0.5 * h[0]) - look.sway * sin(swayAngle)
      let dy: Double = fract(qy) - (0.25 + 0.5 * h[1])
      let alpha: Double = 0.55 + 0.45 * depth
      switch look.style {
      case 1: color = confetti(color, dx, dy, h, g, alpha: alpha, seconds: t)
      case 2: color = heartParticle(color, dx, dy, g, alpha: alpha, seconds: t)
      case 3: color = sparkle(color, dx, dy, g, alpha: alpha, seconds: t)
      case 4: color = raindrop(color, dx, dy, g, alpha: alpha, fallX: fallX, fallY: fallY)
      case 5: color = leaf(color, dx, dy, h, g, alpha: alpha, seconds: t)
      case 6: color = petal(color, dx, dy, h, g, alpha: alpha, seconds: t)
      case 7: color = bubble(color, dx, dy, g, alpha: alpha, seconds: t)
      case 8: color = bokeh(color, dx, dy, g, alpha: alpha, seconds: t)
      case 9: color = note(color, dx, dy, g, alpha: alpha, seconds: t)
      case 10: color = starParticle(color, dx, dy, h, g, alpha: alpha, seconds: t)
      case 11: color = firefly(color, dx, dy, g, alpha: alpha, seconds: t)
      case 12, 18:
        let height: Double = py / Double(self.height)
        color = ember(color, dx, dy, g, alpha: alpha * sparks, seconds: t, height: height)
      case 13: color = banknote(color, dx, dy, h, g, alpha: alpha, seconds: t)
      case 14: color = balloon(color, dx, dy, g, alpha: alpha, seconds: t)
      case 17:
        color = butterfly(
          color, dx, dy, h, g, alpha: alpha, seconds: t, heading: drift < 0 ? -1 : 1)
      default: color = snowflake(color, dx, dy, g, alpha: alpha)
      }
    }
    return color
  }

  /// The side of the test's emoji picture, in pixels.
  private let emojiSide = 16

  /// A square picture standing in for an emoji: a transparent edge two pixels
  /// wide around red, green, blue and white quarters, red at the top left. Its
  /// PNG base64-encoded, and its RGBA values, premultiplied, top row first.
  private func emojiPicture() -> (png: String, rgba: [Double]) {
    var bytes = [UInt8](repeating: 0, count: emojiSide * emojiSide * 4)
    for y in 2..<(emojiSide - 2) {
      for x in 2..<(emojiSide - 2) {
        let top = y < emojiSide / 2
        let left = x < emojiSide / 2
        let color: [UInt8] =
          top ? (left ? [255, 0, 0] : [0, 255, 0]) : (left ? [0, 0, 255] : [255, 255, 255])
        let i = (y * emojiSide + x) * 4
        bytes[i] = color[0]
        bytes[i + 1] = color[1]
        bytes[i + 2] = color[2]
        bytes[i + 3] = 255
      }
    }
    let space = CGColorSpace(name: CGColorSpace.sRGB)!
    let context = CGContext(
      data: &bytes, width: emojiSide, height: emojiSide, bitsPerComponent: 8,
      bytesPerRow: emojiSide * 4, space: space,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let image = context.makeImage()!
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, image, nil)
    XCTAssertTrue(CGImageDestinationFinalize(destination))
    return ((data as Data).base64EncodedString(), bytes.map { Double($0) / 255 })
  }

  /// The picture at `u`, from 0 to 1 across it with y up, sampled bilinearly
  /// and clamped to its edge as the GPU does; transparent outside it.
  private func emojiAt(_ rgba: [Double], _ ux: Double, _ uy: Double) -> [Double] {
    if ux < 0 || ux > 1 || uy < 0 || uy > 1 { return [0, 0, 0, 0] }
    let side = Double(emojiSide)
    let x: Double = ux * side - 0.5
    let y: Double = (1 - uy) * side - 0.5
    let x0 = Int(x.rounded(.down))
    let y0 = Int(y.rounded(.down))
    let fx: Double = x - Double(x0)
    let fy: Double = y - Double(y0)
    func texel(_ tx: Int, _ ty: Int, _ k: Int) -> Double {
      let cx = min(max(tx, 0), emojiSide - 1)
      let cy = min(max(ty, 0), emojiSide - 1)
      return rgba[(cy * emojiSide + cx) * 4 + k]
    }
    return (0..<4).map { k in
      let upper: Double = texel(x0, y0, k) + (texel(x0 + 1, y0, k) - texel(x0, y0, k)) * fx
      let lower: Double =
        texel(x0, y0 + 1, k) + (texel(x0 + 1, y0 + 1, k) - texel(x0, y0 + 1, k)) * fx
      return upper + (lower - upper) * fy
    }
  }

  private func emojiRain(
    _ px: Double, _ py: Double, picture: [Double], intensity: Double, seconds t: Double,
    scale: Double, speed: Double, wind: Double, direction: Double
  ) -> [Double] {
    let s = Double(min(width, height))
    var color: [Double] = tap(px, py)
    let drift: Double = 0.3 * wind
    let rise: Double = (direction < 0 ? 0.09 : -0.16) * speed
    for k in 0..<3 {
      let layer = Double(k)
      let depth: Double = 0.55 + 0.225 * layer
      let cell: Double = s * 0.26 * scale * depth
      let qx: Double = (px - drift * depth * t * s) / cell + 0.37 * layer
      let qy: Double = (py - rise * depth * t * s) / cell
      let idx: Double = qx.rounded(.down) + 131 * layer
      let idy: Double = qy.rounded(.down) + 71 * layer
      let h: [Double] = hash3(idx, idy)
      if h[2] >= 0.9 * intensity { continue }
      let g: [Double] = hash3(idx + 17, idy + 17)
      let sway: Double = 0.08 * sin(t * (0.6 + 0.6 * g[0]) + 6.2832 * g[1])
      let dx: Double = fract(qx) - (0.3 + 0.4 * h[0]) - sway
      let dy: Double = fract(qy) - (0.3 + 0.4 * h[1])
      let radius: Double = 0.11 + 0.03 * g[2]
      let r = turn(dx, dy, 0.35 * sin(t * (0.8 + 0.8 * g[0]) + 6.2832 * h[1]))
      let ux: Double = r.x / (2 * radius) + 0.5
      let uy: Double = r.y / (2 * radius) + 0.5
      let pixel: Double = 0.25 / (2 * radius * cell)
      var e: [Double] = [0, 0, 0, 0]
      for (ox, oy) in [(-pixel, -pixel), (pixel, -pixel), (-pixel, pixel), (pixel, pixel)] {
        let tapped = emojiAt(picture, ux + ox, uy + oy)
        for c in 0..<4 { e[c] += 0.25 * tapped[c] }
      }
      let alpha: Double = 0.7 + 0.3 * depth
      for c in 0..<3 { color[c] = color[c] * (1 - e[3] * alpha) + e[c] * alpha }
    }
    return color
  }

  /// The pure hue `h` of the way round the colour wheel from red.
  private func hue(_ h: Double) -> [Double] {
    [0.0, 0.6667, 0.3333].map { clamp(abs(fract(h + $0) * 6 - 3) - 1) }
  }

  /// One firework `age` seconds after its burst: its rocket rising before,
  /// its sparks flying out, falling and fading after.
  private func firework(
    _ color: [Double], _ px: Double, _ py: Double, s: Double, scale: Double, wind: Double,
    seconds t: Double, age: Double, seed: Double, alpha: Double
  ) -> [Double] {
    if age < -FireworksShow.rocketRise || age >= FireworksShow.burstLife { return color }
    let h: [Double] = hash3(seed, 7)
    let k: [Double] = hash3(seed, 13)
    let cx: Double = (0.15 + 0.7 * h[0]) * Double(width)
    let cy: Double = (0.55 + 0.3 * h[1]) * Double(height)
    let tint: [Double] = mix(hue(k[0]), [1, 1, 1], 0.25)
    let second: [Double] = fract(k[2] * 7.31) > 0.5 ? mix(hue(k[1]), [1, 1, 1], 0.25) : tint
    let w: Double = 0.004 * s * scale
    if age < 0 {
      let u: Double = 1 + age / FireworksShow.rocketRise
      let lx: Double = cx + (k[2] - 0.5) * 0.25 * s
      let ly: Double = -0.05 * s
      let eased: Double = 1 - (1 - u) * (1 - u)
      let hx: Double = lx + (cx - lx) * eased
      let hy: Double = ly + (cy - ly) * eased
      let way: Double = hypot(cx - lx, cy - ly)
      let wx: Double = (cx - lx) / way
      let wy: Double = (cy - ly) / way
      let trail: Double = s * (0.02 + 0.1 * (1 - u))
      let d: Double = segment(px, py, hx - wx * trail, hy - wy * trail, hx, hy)
      let back: Double = clamp(((hx - px) * wx + (hy - py) * wy) / trail)
      let flicker: Double = 0.75 + 0.25 * sin(t * 40 + seed * 3)
      let ex: Double = px - hx
      let ey: Double = py - hy
      let head: Double = exp(-(ex * ex + ey * ey) / (9 * w * w))
      let light: Double = exp(-d * d / (w * w)) * (1 - back) + head
      return glow(color, scaled([1, 0.85, 0.6], light * flicker * alpha))
    }
    let spread: Double = 1 - exp(-3.2 * age)
    let reach: Double = s * (0.15 + 0.08 * h[2]) * scale
    let life: Double = 1 - age / FireworksShow.burstLife
    let fade: Double = life * life
    let qx: Double = px - cx - 0.1 * wind * age * s
    let qy: Double = py - cy + 0.09 * scale * age * age * s
    let streak: Double = 0.07 * s * scale
    let bound: Double = reach + 4 * w
    var light: [Double] = [0, 0, 0]
    if qx * qx + qy * qy < bound * bound {
      for j in 0..<24 {
        let n = Double(j)
        let r: [Double] = hash3(seed * 0.37 + 0.5, n)
        let angle: Double = (n + 0.5 + 0.7 * (r[0] - 0.5)) * 6.2832 / 24
        let wx: Double = cos(angle)
        let wy: Double = sin(angle)
        let far: Double = reach * spread * (0.65 + 0.35 * r[1])
        let trail: Double = max(min(streak, far), 0.001)
        let along: Double = qx * wx + qy * wy
        let across: Double = abs(qx * wy - qy * wx)
        let back: Double = clamp((far - along) / trail)
        let d: Double = hypot(across, max(along - far, 0) + max(far - trail - along, 0))
        let twinkle: Double = age > 1.1 ? 0.5 + 0.5 * sin(t * 30 + n * 2.1 + seed) : 1
        let spark: Double = exp(-d * d / (w * w)) * (1 - 0.8 * back) * twinkle
        let tone: [Double] = mix(r[2] > 0.5 ? second : tint, [1, 1, 1], 0.6 * (1 - back))
        for c in 0..<3 { light[c] += tone[c] * spark }
      }
    }
    let bloom: Double = min(reach, 0.2 * s)
    let halo: Double = 0.3 * exp(-6 * age) * exp(-(qx * qx + qy * qy) / (bloom * bloom * 0.4))
    var added: [Double] = [0, 0, 0]
    for c in 0..<3 { added[c] = (light[c] * fade + tint[c] * halo) * alpha }
    return glow(color, added)
  }

  /// The fog's value noise: `hash3`'s first value at each corner of the unit
  /// grid, smoothly blended.
  private func fogNoise(_ x: Double, _ y: Double) -> Double {
    let ix: Double = x.rounded(.down)
    let iy: Double = y.rounded(.down)
    let fx: Double = x - ix
    let fy: Double = y - iy
    let ux: Double = fx * fx * (3 - 2 * fx)
    let uy: Double = fy * fy * (3 - 2 * fy)
    let a: Double = hash3(ix, iy)[0]
    let b: Double = hash3(ix + 1, iy)[0]
    let c: Double = hash3(ix, iy + 1)[0]
    let e: Double = hash3(ix + 1, iy + 1)[0]
    let bottom: Double = a + (b - a) * ux
    let top: Double = c + (e - c) * ux
    return bottom + (top - bottom) * uy
  }

  private func clouds(_ x: Double, _ y: Double) -> Double {
    let first: Double = 0.5 * fogNoise(x, y)
    let second: Double = 0.3 * fogNoise(2.03 * x + 5.2, 2.03 * y + 1.3)
    let third: Double = 0.2 * fogNoise(4.01 * x + 1.7, 4.01 * y + 9.2)
    return first + second + third
  }

  /// Two banks of fog drifting by, the far one slower, thicker low down.
  private func fog(
    _ color: [Double], _ px: Double, _ py: Double, s: Double, scale: Double, seconds t: Double,
    drift: Double, thickness: Double
  ) -> [Double] {
    let unit: Double = s * 0.5 * scale
    let qx: Double = px / unit
    let qy: Double = py / unit
    let shiftX: Double = drift * t * s / unit
    let shiftY: Double = 0.01 * t * s / unit
    let far: Double = clouds(qx - 0.6 * shiftX, qy - 0.6 * shiftY)
    let near: Double = clouds(0.6 * (qx - shiftX) + 17, 0.6 * (qy - shiftY) + 3)
    let low: Double = 1 - 0.45 * py / Double(height)
    let density: Double = smoothstep(0.35, 0.8, 0.55 * far + 0.45 * near) * low
    return mix(color, [0.85, 0.87, 0.9], 0.9 * thickness * (0.2 + 0.8 * density))
  }

  /// Flames rising from the bottom edge, on average about four fifths as high
  /// as `reach` of the picture, over a warm glow that fades higher up.
  private func flames(
    _ color: [Double], _ px: Double, _ py: Double, s: Double, scale: Double, speed: Double,
    wind: Double, seconds t: Double, reach: Double
  ) -> [Double] {
    let top: Double = Double(height) * reach
    let y: Double = py / top
    let rise: Double = speed * t
    let flicker: Double = 0.9 + 0.1 * fogNoise(1.7 * rise, 5.3)
    let warm: Double = 0.42 * exp(-1.6 * max(y - 0.4, 0)) * flicker
    let lit: [Double] = glow(color, scaled([1.0, 0.45, 0.12], warm))
    if y >= 2.6 { return lit }
    let unit: Double = s * 0.09 * scale
    let x: Double = (px - wind * 0.4 * y * y * top) / unit
    let qy: Double = 0.4 * py / unit - 1.3 * rise
    let qx: Double = x + 0.5 * (fogNoise(0.6 * x + 3.1, 0.6 * qy) - 0.5)
    let n: Double = min(max(clouds(qx, qy), 0.2), 0.85)
    let column: Double = 0.7 + 0.5 * fogNoise(0.3 * x, 0.35 * rise + 9.1)
    let bend: Double = (n - 0.2) * (n - 0.2) / 0.65
    let tongue: Double = column * (0.45 + 2.4 * bend)
    let base: Double = 0.7 + 0.45 * fogNoise(0.8 * x + 4.7, 1.1 * rise)
    let heat: Double = (1 - y / tongue) * base
    var fire: [Double] = mix([0.75, 0.1, 0.02], [1.0, 0.42, 0.05], smoothstep(0, 0.3, heat))
    fire = mix(fire, [1.0, 0.75, 0.22], smoothstep(0.3, 0.7, heat))
    fire = mix(fire, [1.0, 0.93, 0.65], smoothstep(0.75, 1.1, heat))
    let body: Double = smoothstep(0, 0.3, heat) * (0.7 + 0.25 * min(heat, 1))
    return mix(lit, fire, body)
  }

  /// Shooting stars: each of three lanes sends a meteor down across the
  /// picture now and then, at a moment, place and slant a hash picks.
  private func meteors(
    _ color: [Double], _ px: Double, _ py: Double, s: Double, scale: Double, speed: Double,
    wind: Double, seconds t: Double, chance: Double
  ) -> [Double] {
    let life: Double = 0.7
    let w: Double = 0.005 * s * scale
    var out: [Double] = color
    for i in 0..<3 {
      let lane = Double(i)
      let period: Double = 2.3 + 0.7 * lane
      let own: Double = t * speed + 0.9 * lane
      let cycle: Double = (own / period).rounded(.down)
      let r: [Double] = hash3(cycle, 5 + 7 * lane)
      if r[2] >= chance { continue }
      let age: Double = own - cycle * period - r[0] * (period - life)
      if age < 0 || age >= life { continue }
      let k: [Double] = hash3(cycle, 11 + 7 * lane)
      let side: Double = r[1] < 0.5 + 0.5 * wind ? 1 : -1
      let slope: Double = -0.45 - 0.5 * k[0]
      let wayLength: Double = hypot(side, slope)
      let wx: Double = side / wayLength
      let wy: Double = slope / wayLength
      let sx: Double = (0.5 - side * (0.5 - 0.5 * k[1])) * Double(width)
      let sy: Double = (0.6 + 0.35 * k[2]) * Double(height)
      let u: Double = age / life
      let travelled: Double = 1.1 * s * u
      let ex: Double = px - sx - wx * travelled
      let ey: Double = py - sy - wy * travelled
      let behind: Double = -(ex * wx + ey * wy)
      let across: Double = abs(ex * wy - ey * wx)
      let tail: Double = max(min(0.4 * s * scale, travelled), 0.001)
      let back: Double = clamp(behind / tail)
      let thick: Double = w * (1 - 0.6 * back)
      let d: Double = hypot(across, max(-behind, 0))
      let streak: Double = exp(-d * d / (thick * thick)) * (1 - back) * (1 - back)
      let r2: Double = (ex * ex + ey * ey) / (w * w)
      let head: Double = 1.4 * exp(-r2 / 6)
      let halo: Double = exp(-r2 / 60)
      let flare: Double = smoothstep(0, 0.12, u) * (1 - smoothstep(0.55, 1, u))
      let tint: [Double] = [0.7, 0.82, 1.0]
      let haze: [Double] = [0.14, 0.16, 0.18]
      var light: [Double] = [0, 0, 0]
      for c in 0..<3 { light[c] = (tint[c] * streak + head + haze[c] * halo) * flare }
      out = glow(out, light)
    }
    return out
  }

  /// Signed distance to the triangle (ax, ay), (bx, by), (cx, cy).
  private func planeTriangle(
    _ px: Double, _ py: Double, _ ax: Double, _ ay: Double, _ bx: Double, _ by: Double,
    _ cx: Double, _ cy: Double
  ) -> Double {
    let e0x: Double = bx - ax
    let e0y: Double = by - ay
    let e1x: Double = cx - bx
    let e1y: Double = cy - by
    let e2x: Double = ax - cx
    let e2y: Double = ay - cy
    let v0x: Double = px - ax
    let v0y: Double = py - ay
    let v1x: Double = px - bx
    let v1y: Double = py - by
    let v2x: Double = px - cx
    let v2y: Double = py - cy
    let h0: Double = clamp((v0x * e0x + v0y * e0y) / (e0x * e0x + e0y * e0y))
    let h1: Double = clamp((v1x * e1x + v1y * e1y) / (e1x * e1x + e1y * e1y))
    let h2: Double = clamp((v2x * e2x + v2y * e2y) / (e2x * e2x + e2y * e2y))
    let q0x: Double = v0x - e0x * h0
    let q0y: Double = v0y - e0y * h0
    let q1x: Double = v1x - e1x * h1
    let q1y: Double = v1y - e1y * h1
    let q2x: Double = v2x - e2x * h2
    let q2y: Double = v2y - e2y * h2
    let o: Double = sign(e0x * e2y - e0y * e2x)
    let s0: Double = o * (v0x * e0y - v0y * e0x)
    let s1: Double = o * (v1x * e1y - v1y * e1x)
    let s2: Double = o * (v2x * e2y - v2y * e2x)
    let d0: Double = q0x * q0x + q0y * q0y
    let d1: Double = q1x * q1x + q1y * q1y
    let d2: Double = q2x * q2x + q2y * q2y
    let d: Double = min(min(d0, d1), d2)
    let inside: Double = min(min(s0, s1), s2)
    return -d.squareRoot() * sign(inside)
  }

  /// Signed distance to a paper plane one unit long, its nose ahead at x =
  /// 0.55 and its wings `left` and `right` as wide as when level, notched at
  /// the back.
  private func paperPlane(_ qx: Double, _ qy: Double, _ left: Double, _ right: Double)
    -> Double
  {
    let tipLeft: Double = 0.28 * left
    let tipRight: Double = -0.28 * right
    let body: Double = planeTriangle(qx, qy, 0.55, 0, -0.45, tipLeft, -0.45, tipRight)
    let notch: Double = planeTriangle(qx, qy, -0.45, tipLeft, -0.38, 0, -0.45, tipRight)
    return max(body, -notch)
  }

  /// Paper planes: each of six lanes sends one plane after another across
  /// the picture on a winding way a hash picks, the plane banking into its
  /// turns over a soft shadow.
  private func paperPlanes(
    _ color: [Double], _ px: Double, _ py: Double, s: Double, scale: Double, speed: Double,
    wind: Double, seconds t: Double, intensity: Double
  ) -> [Double] {
    let lightX: Double = -0.4056
    let lightY: Double = 0.5070
    let lightZ: Double = 0.7605
    let w = Double(width)
    let h = Double(height)
    var out: [Double] = color
    for i in 0..<6 {
      let lane = Double(i)
      let rank: Double = lane < 2 ? lane + 4 : lane - 2
      if rank > 0.5 && rank >= 6 * intensity * intensity { continue }
      let altitude: Double = (lane + 0.5) / 6
      let len: Double = 0.17 * s * scale * (0.8 + 0.4 * altitude)
      let lift: Double = len * (0.25 + 0.5 * altitude)
      let blur: Double = 0.04 + 0.1 * altitude
      let reach: Double = (0.5 * w + 0.62 * len + lift + 0.03 * s) / 0.9394
      let way: Double = 2 * reach
      let pace: Double = 0.38 * s * (0.85 + 0.3 * fract(0.3 + 0.754877 * lane))
      let travelled: Double = pace * speed * t + fract(0.5 + 0.381966 * rank) * way
      let flight: Double = (travelled / way).rounded(.down)
      let along: Double = travelled - flight * way - reach
      let k: [Double] = hash3(flight, 3 + 7 * lane)
      let r: [Double] = hash3(flight, 5 + 7 * lane)
      let side: Double = k[0] < 0.5 + 0.5 * wind ? 1 : -1
      let tilt: Double = 0.7 * (k[1] - 0.5)
      let dirX: Double = side * cos(tilt)
      let dirY: Double = sin(tilt)
      let swing: Double = s * (0.03 + 0.05 * r[0])
      let wave: Double = 6.2832 / (s * (0.8 + 0.7 * r[1]))
      let phase: Double = wave * along + 6.2832 * r[2]
      let slope: Double = swing * wave * cos(phase)
      let offset: Double = swing * sin(phase)
      let ex: Double = px - 0.5 * w - dirX * along + dirY * offset
      let ey: Double = py - (0.12 + 0.76 * k[2]) * h - dirY * along - dirX * offset
      let bound: Double = (0.55 + blur) * len + 0.86 * lift
      if ex * ex + ey * ey > bound * bound { continue }
      let headX: Double = dirX - dirY * slope
      let headY: Double = dirY + dirX * slope
      let headLength: Double = hypot(headX, headY)
      let aheadX: Double = headX / headLength
      let aheadY: Double = headY / headLength
      let leftX: Double = -aheadY
      let leftY: Double = aheadX
      let bend: Double = pow(1 + slope * slope, 1.5)
      let turning: Double = -0.3 * s * swing * wave * wave * sin(phase) / bend
      let bank: Double = 0.5 * turning / (1 + turning * turning).squareRoot()
      let raiseLeft: Double = 0.3 - bank
      let raiseRight: Double = 0.3 + bank
      let wideLeft: Double = cos(raiseLeft)
      let wideRight: Double = cos(raiseRight)
      let gx: Double = ex - 0.533 * lift
      let gy: Double = ey + 0.667 * lift
      let sx: Double = (gx * aheadX + gy * aheadY) / len
      let sy: Double = (gx * leftX + gy * leftY) / len
      let shadow: Double = paperPlane(sx, sy, wideLeft, wideRight)
      let shade: Double = (0.3 - 0.1 * altitude) * (1 - smoothstep(-blur, blur, shadow))
      out = scaled(out, 1 - shade)
      let qx: Double = (ex * aheadX + ey * aheadY) / len
      let qy: Double = (ex * leftX + ey * leftY) / len
      let d: Double = paperPlane(qx, qy, wideLeft, wideRight)
      let pixel: Double = 0.8 / len
      if d >= pixel { continue }
      let towards: Double = lightX * leftX + lightY * leftY
      let litLeft: Double = max(cos(raiseLeft) * lightZ - sin(raiseLeft) * towards, 0)
      let litRight: Double = max(cos(raiseRight) * lightZ + sin(raiseRight) * towards, 0)
      let onLeft: Double = smoothstep(-pixel, pixel, qy)
      let lit: Double = litRight + (litLeft - litRight) * onLeft
      let crease: Double = 1 - 0.22 * exp(-abs(qy) / 0.02)
      let layerLeft: Double = segment(qx, qy, 0.55, 0, -0.4, 0.1 * wideLeft)
      let layerRight: Double = segment(qx, qy, 0.55, 0, -0.4, -0.1 * wideRight)
      let layerEdge: Double = smoothstep(0, 0.012, min(layerLeft, layerRight))
      let layer: Double = 1 - 0.12 * (1 - layerEdge)
      let rim: Double = 1 - 0.25 * (1 - smoothstep(0, 0.035, -d))
      let tone: Double = (0.62 + 0.4 * lit) * crease * layer * rim
      let paper: [Double] = [min(0.98 * tone, 1), min(0.98 * tone, 1), min(0.96 * tone, 1)]
      out = mix(out, paper, 1 - smoothstep(-pixel, pixel, d))
    }
    return out
  }

  /// A butterfly with its wings beating, turned towards `heading`.
  private func butterfly(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double], alpha: Double,
    seconds t: Double, heading: Double
  ) -> [Double] {
    let bob: Double = 0.05 * sin(t * (2 + 2 * g[0]) + 6.2832 * h[1])
    let tilt: Double = 0.7 + 0.2 * sin(t * (1.1 + g[2]) + 6.2832 * g[0])
    let u = turn(dx, dy - bob, -heading * tilt)
    let beat: Double = abs(cos(t * (9 + 5 * g[1]) + 6.2832 * h[0]))
    let open: Double = 0.2 + 0.8 * beat
    let wx: Double = abs(u.x) / open
    let wy: Double = u.y
    let f = turn(wx - 0.07, wy - 0.035, 0.5)
    let fore: Double = (hypot(f.x / 0.075, f.y / 0.048) - 1) * 0.048
    let b = turn(wx - 0.05, wy + 0.04, -0.45)
    let hind: Double = (hypot(b.x / 0.05, b.y / 0.038) - 1) * 0.038
    let wing: Double = min(fore, hind) * open
    let body: Double = segment(u.x, u.y, 0, -0.06, 0, 0.065) - 0.011
    let pick: Double = fract(g[2] * 7.31)
    var tone: [Double] = [1, 0.55, 0.1]
    if pick >= 0.3 { tone = [0.2, 0.55, 1] }
    if pick >= 0.5 { tone = [1, 0.86, 0.25] }
    if pick >= 0.7 { tone = [0.97, 0.97, 0.95] }
    if pick >= 0.85 { tone = [1, 0.5, 0.75] }
    let rim: Double = pick >= 0.7 && pick < 0.85 ? 0.45 : 0.08
    tone = mix(tone, [rim, rim, rim], smoothstep(-0.018, -0.008, wing))
    let spot: Double = hypot(wx - 0.105, wy - 0.05) - 0.012
    tone = mix(tone, [0.98, 0.98, 0.98], 1 - smoothstep(-0.004, 0.004, spot))
    tone = scaled(tone, 0.65 + 0.35 * beat)
    let painted: [Double] = mix(color, tone, alpha * (1 - smoothstep(-0.012, 0.012, wing)))
    return mix(painted, [0.12, 0.1, 0.08], alpha * (1 - smoothstep(-0.006, 0.006, body)))
  }

  private func sparkle(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let twinkleAngle: Double = t * (1.6 + 1.6 * g[0]) + 6.2832 * g[1]
    let twinkle: Double = 0.5 + 0.5 * sin(twinkleAngle)
    let reach: Double = (0.1 + 0.1 * g[2]) * (0.3 + 0.7 * twinkle)
    let mx: Double = abs(dx)
    let my: Double = abs(dy)
    let across: Double = exp(-mx / 0.016) * max(1 - my / reach, 0)
    let up: Double = exp(-my / 0.016) * max(1 - mx / reach, 0)
    let core: Double = exp(-(dx * dx + dy * dy) / (reach * reach * 0.05))
    let glint: Double = min(across + up + core, 1)
    return mix(color, [1.0, 0.93, 0.75], alpha * twinkle * glint)
  }

  private func heartParticle(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let size: Double = 0.13 + 0.04 * g[2]
    let wobbleAngle: Double = t * (1 + g[0]) + 6.2832 * g[1]
    let turned = turn(dx, dy, 0.3 * sin(wobbleAngle))
    let edge: Double = heart(turned.x / size, turned.y / size + 0.5) * size
    let pink: [Double] = mix([0.93, 0.13, 0.3], [1.0, 0.45, 0.65], fract(g[2] * 7.31))
    let cover: Double = 1 - smoothstep(-0.012, 0.012, edge)
    return mix(color, pink, alpha * 0.92 * cover)
  }

  private func confetti(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double],
    alpha: Double, seconds t: Double
  ) -> [Double] {
    let tumbleAngle: Double = t * (3 + 3 * g[1]) + 6.2832 * h[1]
    let tumble: Double = cos(tumbleAngle)
    let spin: Double = t * (1.5 + 2.5 * g[0]) * sign(h[0] - 0.5)
    let turned = turn(dx, dy, 6.2832 * g[2] + spin)
    let bx: Double = abs(turned.x) - (0.11 * abs(tumble) + 0.01)
    let by: Double = abs(turned.y) - 0.05
    let outside: Double = hypot(max(bx, 0), max(by, 0))
    let inside: Double = min(max(bx, by), 0)
    let edge: Double = outside + inside
    let hue: Double = fract(g[2] * 7.31)
    let shade: Double = 0.65 + 0.35 * abs(tumble)
    var paper = [Double](repeating: 0, count: 3)
    let offsets: [Double] = [0.0, 0.33, 0.67]
    for k in 0..<3 {
      let wave: Double = cos(6.2832 * (hue + offsets[k]))
      paper[k] = (0.55 + 0.45 * wave) * shade
    }
    let cover: Double = 1 - smoothstep(-0.012, 0.012, edge)
    return mix(color, paper, alpha * cover)
  }

  private func snowflake(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double
  ) -> [Double] {
    let r: Double = 0.07 + 0.05 * g[2]
    let cover: Double = 1 - smoothstep(r * 0.3, r, hypot(dx, dy))
    return mix(color, [0.97, 0.98, 1.0], alpha * cover)
  }

  /// Signed distance to a box of half-size `bx` by `by` around the origin.
  private func box(_ px: Double, _ py: Double, _ bx: Double, _ by: Double) -> Double {
    let qx: Double = abs(px) - bx
    let qy: Double = abs(py) - by
    let outside: Double = hypot(max(qx, 0), max(qy, 0))
    return outside + min(max(qx, qy), 0)
  }

  /// Distance to the segment from (ax, ay) to (bx, by).
  private func segment(
    _ px: Double, _ py: Double, _ ax: Double, _ ay: Double, _ bx: Double, _ by: Double
  ) -> Double {
    let pax: Double = px - ax
    let pay: Double = py - ay
    let bax: Double = bx - ax
    let bay: Double = by - ay
    let along: Double = (pax * bax + pay * bay) / (bax * bax + bay * bay)
    let h: Double = clamp(along)
    return hypot(pax - bax * h, pay - bay * h)
  }

  /// Signed distance to a lens around the origin, pointed at y = ±b and w
  /// wide on either side of its middle.
  private func lens(_ px: Double, _ py: Double, _ b: Double, _ w: Double) -> Double {
    let d: Double = 0.5 * (b * b / w - w)
    let x: Double = abs(px)
    let y: Double = abs(py)
    if (y - b) * d > x * b { return hypot(x, y - b) }
    return hypot(x + d, y) - d - w
  }

  /// Signed distance to a five-pointed star around the origin with its
  /// points r out and its inner corners rf of the way there.
  private func star(_ px: Double, _ py: Double, _ r: Double, _ rf: Double) -> Double {
    let kx: Double = 0.809017
    let ky: Double = -0.587785
    var x: Double = abs(px)
    var y: Double = py
    let first: Double = max(kx * x + ky * y, 0)
    x -= 2 * first * kx
    y -= 2 * first * ky
    let second: Double = max(-kx * x + ky * y, 0)
    x += 2 * second * kx
    y -= 2 * second * ky
    x = abs(x)
    y -= r
    let bax: Double = -rf * ky
    let bay: Double = rf * kx - 1
    let along: Double = (x * bax + y * bay) / (bax * bax + bay * bay)
    let h: Double = min(max(along, 0), r)
    let side: Double = sign(y * bax - x * bay)
    return hypot(x - bax * h, y - bay * h) * side
  }

  /// `light` added to `color` the way a screen blend does.
  private func glow(_ color: [Double], _ light: [Double]) -> [Double] {
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let added: Double = clamp(light[k])
      out[k] = 1 - (1 - color[k]) * (1 - added)
    }
    return out
  }

  /// `color` times `factor`, channel by channel.
  private func scaled(_ color: [Double], _ factor: Double) -> [Double] {
    [color[0] * factor, color[1] * factor, color[2] * factor]
  }

  /// `a + b · cos(2π (hue + offset))` for each channel's offset.
  private func palette(
    _ hue: Double, _ a: Double, _ b: Double, _ offsets: [Double]
  ) -> [Double] {
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let wave: Double = cos(6.2832 * (hue + offsets[k]))
      out[k] = a + b * wave
    }
    return out
  }

  private func raindrop(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    fallX: Double, fallY: Double
  ) -> [Double] {
    let along: Double = dx * fallX + dy * fallY
    let across: Double = abs(fallX * dy - fallY * dx)
    let reach: Double = 0.14 + 0.08 * g[2]
    let past: Double = max(abs(along) - reach, 0)
    let line: Double = 1 - smoothstep(0.004, 0.011, hypot(across, past))
    let head: Double = 0.25 + 0.75 * smoothstep(-reach, reach, along)
    return mix(color, [0.82, 0.88, 0.96], alpha * 0.7 * line * head)
  }

  private func leaf(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double],
    alpha: Double, seconds t: Double
  ) -> [Double] {
    let tumbleAngle: Double = t * (1.2 + 1.2 * g[2]) + 6.2832 * h[1]
    let tumble: Double = abs(cos(tumbleAngle))
    let rockAngle: Double = t * (0.6 + 0.6 * g[0]) + 6.2832 * g[1]
    let tilt: Double = 2 * g[2] - 1 + 0.6 * cos(rockAngle)
    let u = turn(dx, dy, tilt)
    let blade: Double = lens(u.x, u.y, 0.11, 0.05 * tumble + 0.006)
    let stalk: Double = segment(u.x, u.y, 0, -0.11, 0, -0.128) - 0.006
    let hue: Double = fract(g[2] * 7.31)
    var tone: [Double] = mix([0.78, 0.2, 0.08], [0.95, 0.5, 0.1], smoothstep(0, 0.5, hue))
    tone = mix(tone, [0.92, 0.72, 0.18], smoothstep(0.5, 1, hue))
    let brown: Double = fract(g[2] * 13.7) >= 0.8 ? 1 : 0
    tone = mix(tone, [0.5, 0.28, 0.12], brown)
    let vein: Double = 1 - smoothstep(0.003, 0.007, abs(u.x))
    let shade: Double = (0.6 + 0.4 * tumble) * (1 - 0.35 * vein)
    tone = scaled(tone, shade)
    let onStalk: Double = blade >= stalk ? 1 : 0
    tone = mix(tone, scaled(tone, 0.6), onStalk)
    let cover: Double = 1 - smoothstep(-0.012, 0.012, min(blade, stalk))
    return mix(color, tone, alpha * cover)
  }

  private func petal(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double],
    alpha: Double, seconds t: Double
  ) -> [Double] {
    let flutterAngle: Double = t * (2 + 2 * g[1]) + 6.2832 * h[1]
    let flutter: Double = abs(cos(flutterAngle))
    let spin: Double = t * (0.8 + 1.2 * g[0]) * sign(h[0] - 0.5)
    let u = turn(dx, dy, 6.2832 * g[2] + spin)
    let w: Double = 0.075 * (0.25 + 0.75 * flutter)
    let taper: Double = 0.8 + 0.25 * min(max(u.y / 0.1, -1), 1)
    let ex: Double = u.x / (w * taper)
    let ey: Double = u.y / 0.1
    let body: Double = (hypot(ex, ey) - 1) * w
    let bounds: Double = max(abs(u.y) - 0.1, abs(u.x) - 0.08)
    let notch: Double = 0.03 - hypot(u.x, u.y - 0.11)
    let edge: Double = max(max(body, bounds), notch)
    let tint: [Double] = mix([0.96, 0.55, 0.7], [1.0, 0.87, 0.91], smoothstep(-1, 1, ey))
    let cover: Double = 1 - smoothstep(-0.012, 0.012, edge)
    return mix(color, scaled(tint, 0.75 + 0.25 * flutter), alpha * 0.95 * cover)
  }

  private func bubble(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let r: Double = 0.08 + 0.07 * g[2]
    let wobbleAngle: Double = t * (2 + 2 * g[0]) + 6.2832 * g[1]
    let wobble: Double = 0.04 * sin(wobbleAngle)
    let ux: Double = dx * (1 + wobble)
    let uy: Double = dy * (1 - wobble)
    let l: Double = hypot(ux, uy)
    let film: Double = 1 - smoothstep(-0.006, 0.006, l - r)
    let rim: Double = pow(clamp(l / r), 6) * film
    let swirl: Double = g[0] + 0.12 * t + 0.5 * (ux - 0.6 * uy) / r
    let iris: [Double] = palette(swirl, 0.6, 0.4, [0.0, 0.33, 0.67])
    let sx: Double = ux + 0.4 * r
    let sy: Double = uy - 0.45 * r
    let shine: Double = exp(-(sx * sx + sy * sy) / (0.04 * r * r))
    let tinted: [Double] = mix(color, iris, alpha * (0.08 * film + 0.6 * rim))
    let light: Double = alpha * film * 0.8 * shine
    return glow(tinted, [light, light, light])
  }

  private func bokeh(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let r: Double = 0.11 + 0.08 * g[2]
    let l: Double = hypot(dx, dy)
    let inside: Double = 1 - smoothstep(r - 0.025, r, l)
    let ring: Double = 0.6 + 0.4 * smoothstep(0.5 * r, r, l)
    let pulseAngle: Double = t * (0.5 + 0.5 * g[0]) + 6.2832 * g[1]
    let pulse: Double = 0.5 + 0.5 * sin(pulseAngle)
    let strength: Double = alpha * inside * ring * (0.2 + 0.35 * pulse)
    let tint: [Double] = palette(fract(g[2] * 7.31), 0.75, 0.25, [0.0, 0.2, 0.45])
    return glow(color, scaled(tint, strength))
  }

  /// Signed distance to a note's head around the origin, in the note's units.
  private func noteHead(_ x: Double, _ y: Double) -> Double {
    let turned = turn(x, y, 0.4)
    return (hypot(turned.x / 0.3, turned.y / 0.21) - 1) * 0.21
  }

  private func note(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let size: Double = 0.155
    let pair: Bool = fract(g[2] * 13.7) > 0.5
    let rockAngle: Double = t * (1 + g[0]) + 6.2832 * g[1]
    let turned = turn(dx, dy, 0.35 * sin(rockAngle))
    let ux: Double = turned.x / size + (pair ? 0.36 : 0.14)
    let uy: Double = turned.y / size + (pair ? 0.48 : 0.4)
    var edge: Double = noteHead(ux, uy)
    edge = min(edge, segment(ux, uy, 0.27, 0.06, 0.27, 1.0) - 0.045)
    if pair {
      let vx: Double = ux - 0.72
      let vy: Double = uy - 0.16
      edge = min(edge, noteHead(vx, vy))
      edge = min(edge, segment(vx, vy, 0.27, 0.06, 0.27, 1.0) - 0.045)
      edge = min(edge, segment(ux, uy, 0.27, 0.93, 0.99, 1.09) - 0.075)
    } else {
      edge = min(edge, segment(ux, uy, 0.27, 1.0, 0.55, 0.62) - 0.05)
      edge = min(edge, segment(ux, uy, 0.55, 0.62, 0.5, 0.42) - 0.045)
    }
    edge *= size
    let fill: Double = 1 - smoothstep(-0.012, 0.012, edge)
    let ink: Double = 1 - smoothstep(0, 0.03, edge)
    let tint: [Double] = palette(fract(g[2] * 7.31), 0.82, 0.18, [0.0, 0.33, 0.67])
    let outline: Double = alpha * 0.6 * max(ink - fill, 0)
    let inked: [Double] = mix(color, scaled(color, 0.35), outline)
    return mix(inked, tint, alpha * fill)
  }

  private func starParticle(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double],
    alpha: Double, seconds t: Double
  ) -> [Double] {
    let r: Double = 0.1 + 0.04 * g[2]
    let spin: Double = t * (0.6 + 0.8 * g[0]) * sign(h[0] - 0.5)
    let u = turn(dx, dy, 6.2832 * g[2] + spin)
    let edge: Double = star(u.x, u.y, r, 0.45)
    let inner: Double = clamp(-edge / (0.35 * r))
    let glintAngle: Double = t * (2 + 2 * g[1]) + 6.2832 * h[1]
    let glint: Double = 0.5 + 0.5 * sin(glintAngle)
    let gold: [Double] = mix([0.93, 0.6, 0.1], [1.0, 0.95, 0.6], inner)
    let silver: [Double] = [0.72 + 0.24 * inner, 0.76 + 0.24 * inner, 0.84 + 0.24 * inner]
    let isSilver: Double = fract(g[2] * 7.31) >= 0.75 ? 1 : 0
    let tone: [Double] = scaled(mix(gold, silver, isSilver), 0.85 + 0.25 * glint)
    let lit: [Double] = [min(tone[0], 1), min(tone[1], 1), min(tone[2], 1)]
    let cover: Double = 1 - smoothstep(-0.012, 0.012, edge)
    return mix(color, lit, alpha * 0.95 * cover)
  }

  private func firefly(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let wanderAngle: Double = t * (0.5 + 0.5 * g[2]) + 6.2832 * g[0]
    let y: Double = dy - 0.06 * sin(wanderAngle)
    let blinkAngle: Double = t * (0.9 + 0.9 * g[0]) + 6.2832 * g[1]
    let blink: Double = smoothstep(0.25, 0.9, 0.5 + 0.5 * sin(blinkAngle))
    let r2: Double = dx * dx + y * y
    let core: Double = exp(-r2 / 0.0008)
    let halo: Double = exp(-r2 / 0.006)
    let tint: [Double] = mix([0.75, 1.0, 0.3], [1.0, 1.0, 0.85], core)
    return glow(color, scaled(tint, blink * alpha * (core + 0.55 * halo)))
  }

  private func ember(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double, height: Double
  ) -> [Double] {
    let jitterAngle: Double = t * (3 + 2 * g[2]) + 6.2832 * g[0]
    let x: Double = dx - 0.03 * sin(jitterAngle)
    let flickerAngle: Double = t * (6 + 6 * g[0]) + 6.2832 * g[1]
    let flicker: Double = 0.6 + 0.4 * sin(flickerAngle)
    let ey: Double = dy * 0.45
    let core: Double = exp(-(x * x + ey * ey) / 0.0006)
    let halo: Double = exp(-(x * x + dy * dy) / 0.0036)
    let hot: [Double] = mix([1.0, 0.32, 0.06], [1.0, 0.72, 0.25], fract(g[2] * 7.31))
    let tint: [Double] = mix(hot, [1.0, 0.92, 0.7], 0.6 * core)
    let fade: Double = 1 - 0.7 * height
    return glow(color, scaled(tint, alpha * flicker * fade * (1.3 * core + 0.5 * halo)))
  }

  private func banknote(
    _ color: [Double], _ dx: Double, _ dy: Double, _ h: [Double], _ g: [Double],
    alpha: Double, seconds t: Double
  ) -> [Double] {
    let tumbleAngle: Double = t * (2 + 2 * g[1]) + 6.2832 * h[1]
    let tumble: Double = abs(cos(tumbleAngle))
    let spin: Double = t * (0.6 + 1.0 * g[0]) * sign(h[0] - 0.5)
    let u = turn(dx, dy, 6.2832 * g[2] + spin)
    let breadth: Double = 0.062 * tumble + 0.004
    let edge: Double = box(u.x, u.y, 0.12, breadth)
    let frame: Double = box(u.x, u.y, 0.106, breadth - 0.014 * tumble)
    let oval: Double = hypot(u.x / 0.12 / 0.3, u.y / breadth / 0.62)
    let dark: [Double] = [0.18, 0.42, 0.24]
    var tone: [Double] = mix([0.6, 0.8, 0.55], dark, smoothstep(-0.003, 0.003, frame))
    tone = mix(tone, [0.78, 0.9, 0.72], 0.6 * (1 - smoothstep(0.8, 0.9, oval)))
    tone = mix(tone, dark, 0.85 * (1 - smoothstep(0.08, 0.16, abs(oval - 1))))
    let cover: Double = 1 - smoothstep(-0.012, 0.012, edge)
    return mix(color, scaled(tone, 0.6 + 0.4 * tumble), alpha * cover)
  }

  private func balloon(
    _ color: [Double], _ dx: Double, _ dy: Double, _ g: [Double], alpha: Double,
    seconds t: Double
  ) -> [Double] {
    let size: Double = 0.16
    let swingAngle: Double = t * (0.6 + 0.6 * g[0]) + 6.2832 * g[1]
    let turned = turn(dx, dy, 0.12 * sin(swingAngle))
    let ux: Double = turned.x / size
    let uy: Double = turned.y / size
    let qy: Double = uy - 0.38
    let taper: Double = 1 - 0.15 * min(max(qy / 0.72, -1), 1)
    let n: Double = hypot(ux * taper / 0.6, qy / 0.72)
    let body: Double = (n - 1) * 0.6
    let knot: Double = hypot(ux, uy + 0.41) - 0.08
    let waveAngle: Double = 6 * uy + 2 * t + 6.2832 * g[1]
    let wave: Double = 0.06 * sin(waveAngle)
    let ends: Double = max(-1.12 - uy, uy + 0.45)
    let line: Double = max(abs(ux - wave) - 0.02, ends)
    let hue: Double = fract(g[2] * 7.31)
    let offsets: [Double] = [0.0, 0.6667, 0.3333]
    var tone = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let ramp: Double = abs(fract(hue + offsets[k]) * 6 - 3) - 1
      tone[k] = (0.2 + 0.8 * clamp(ramp)) * 0.92
    }
    let sx: Double = ux + 0.25
    let sy: Double = qy - 0.3
    let shine: Double = 0.7 * exp(-(sx * sx + sy * sy) / 0.02)
    let skin: [Double] = mix(scaled(tone, 1 - 0.35 * smoothstep(0.3, 1, n)), [1, 1, 1], shine)
    let string: Double = 1 - smoothstep(0, 0.06, line)
    var out: [Double] = mix(color, [0.9, 0.9, 0.9], alpha * 0.7 * string)
    out = mix(out, scaled(tone, 0.7), alpha * (1 - smoothstep(-0.075, 0.075, knot)))
    return mix(out, skin, alpha * 0.95 * (1 - smoothstep(-0.075, 0.075, body)))
  }

  private func tiltShift(
    _ px: Double, _ py: Double, intensity: Double, focus: Double, band: Double, vertical: Bool
  ) -> [Double] {
    let s = Double(min(width, height))
    let along: Double = vertical ? px / Double(width) : 1 - py / Double(height)
    let away: Double = abs(along - focus)
    let r: Double = 0.03 * s * intensity * smoothstep(0.1 * band, 0.1 * band + 0.32, away)
    var color: [Double] = tap(px, py)
    if r > 0.5 {
      let spin: Double = 6.2832 * noise(px, py)
      for i in 0..<32 {
        let n = Double(i)
        let angle: Double = n * 2.399963 + spin
        let reach: Double = r * ((n + 0.5) / 32).squareRoot()
        let more: [Double] = tap(px + reach * cos(angle), py + reach * sin(angle))
        for k in 0..<3 { color[k] += more[k] }
      }
      for k in 0..<3 { color[k] /= 33 }
    }
    let luma: Double = color[0] * 0.2126 + color[1] * 0.7152 + color[2] * 0.0722
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let vivid: Double = luma + (color[k] - luma) * (1 + 0.4 * intensity)
      out[k] = clamp((vivid - 0.5) * (1 + 0.12 * intensity) + 0.5)
    }
    return out
  }

  /// The centre in pixels with y up, from its shares of the width from the
  /// left and of the height from the top.
  private func centerOf(_ center: [Double]) -> (x: Double, y: Double) {
    (center[0] * Double(width), (1 - center[1]) * Double(height))
  }

  private func swirl(
    _ px: Double, _ py: Double, intensity: Double, center: [Double], radius: Double,
    direction: Double
  ) -> [Double] {
    let (cx, cy) = centerOf(center)
    let dx: Double = px - cx
    let dy: Double = py - cy
    let reach: Double = 0.5 * radius * Double(min(width, height))
    let w: Double = max(1 - hypot(dx, dy) / reach, 0)
    let angle: Double = 3 * intensity * direction * w * w
    let co: Double = cos(angle)
    let si: Double = sin(angle)
    return tap(cx + co * dx - si * dy, cy + si * dx + co * dy)
  }

  private func ripple(
    _ px: Double, _ py: Double, intensity: Double, seconds t: Double, center: [Double],
    spacing: Double, speed: Double
  ) -> [Double] {
    let (cx, cy) = centerOf(center)
    let dx: Double = px - cx
    let dy: Double = py - cy
    let r: Double = hypot(dx, dy)
    let s = Double(min(width, height))
    let phase: Double = 6.2832 * fract(r / (0.1 * spacing * s) - fract(t * 0.75 * speed))
    let fade: Double = smoothstep(0, 0.2 * s, r)
    let push: Double = 0.012 * s * intensity * fade * sin(phase)
    let zoom: Double = 1 - 0.025 * intensity
    let reach: Double = push / max(r, 0.001)
    let color: [Double] = tap(cx + dx * zoom + dx * reach, cy + dy * zoom + dy * reach)
    let light: Double = 1 + 0.12 * intensity * fade * cos(phase)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 { out[k] = clamp(color[k] * light) }
    return out
  }

  private func flutedGlass(
    _ px: Double, _ py: Double, intensity: Double, rib ribScale: Double, angle: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let ax: Double = cos(angle * .pi / 180)
    let ay: Double = sin(angle * .pi / 180)
    let rib: Double = 0.08 * ribScale * Double(min(width, height))
    let along: Double = (px - 0.5 * w) * ax + (py - 0.5 * h) * ay
    let across: Double = fract(along / rib + 0.5) - 0.5
    let push: Double = 1.5 * intensity * across * rib
    let qx: Double = abs(px + push * ax)
    let qy: Double = abs(py + push * ay)
    let color: [Double] = tap(w - abs(w - qx), h - abs(h - qy))
    let shade: Double = 1 - 0.6 * intensity * across * across
    let glint: Double = 1 - smoothstep(0, 0.15, abs(across + 0.22))
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 { out[k] = clamp(color[k] * shade + 0.1 * intensity * glint) }
    return out
  }

  /// The frosted glass's shader. Its grid and hash are worked out in single
  /// precision, as on the GPU: the hash keeps only the fraction of numbers
  /// in the hundreds, which double precision would move to another value.
  private func frostedGlass(
    _ px: Double, _ py: Double, intensity: Double, frost: Double
  ) -> [Double] {
    func fract(_ x: Float) -> Float { x - x.rounded(.down) }
    func hash(_ x: Float, _ y: Float) -> [Float] {
      let qx: Float = fract(x * 0.1031)
      let qy: Float = fract(y * 0.1030)
      let qz: Float = fract(x * 0.0973)
      let dx: Float = qx * (qy + 3.33)
      let dy: Float = qy * (qx + 3.33)
      let dz: Float = qz * (qz + 3.33)
      let d: Float = dx + dy + dz
      let a: Float = qx + d
      let b: Float = qy + d
      let c: Float = qz + d
      return [fract((a + b) * c), fract((a + c) * b), fract((b + c) * a)]
    }
    let w = Double(width)
    let h = Double(height)
    let s = Float(min(width, height))
    let gx: Float = Float(px) * (540 / s)
    let gy: Float = Float(py) * (540 / s)
    let reach: Double = 0.03 * frost * intensity * Double(s)
    var sum: [Double] = [0, 0, 0]
    var sparkle: Double = 0
    for i in 0..<8 {
      let k = Float(i)
      let cx: Float = (gx + fract(k * 0.7548777)).rounded(.down)
      let cy: Float = (gy + fract(k * 0.5698403)).rounded(.down)
      let r: [Float] = hash(cx + k * 61.37, cy + k * 37.61)
      let a: Double = 6.2831853 * Double(r[0])
      let far: Double = reach * Double(r[1])
      let qx: Double = abs(px + far * cos(a))
      let qy: Double = abs(py + far * sin(a))
      let color: [Double] = tap(w - abs(w - qx), h - abs(h - qy))
      for c in 0..<3 { sum[c] += color[c] }
      sparkle += Double(r[2])
    }
    let haze: [Double] = sum.map { $0 / 8 }
    let luma: Double = haze[0] * 0.299 + haze[1] * 0.587 + haze[2] * 0.114
    let glint: Double = 0.1 * intensity * (sparkle / 8 - 0.5)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let washed: Double = haze[k] + (luma - haze[k]) * 0.3 * intensity
      let milky: Double = washed + (1 - washed) * 0.14 * intensity
      out[k] = clamp(milky + glint)
    }
    return out
  }

  /// Core Image's `CIBumpDistortion` mapping, which the fisheye and, with
  /// its scale below 0, the pinch draw, with a point past an edge mirrored
  /// back in.
  private func fisheye(
    _ px: Double, _ py: Double, scale: Double, center: [Double], radius: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let (cx, cy) = centerOf(center)
    let ox: Double = px - cx
    let oy: Double = py - cy
    let t: Double = hypot(ox, oy) / (radius * hypot(w, h) / 2)
    let pull: Double = 1 - scale * (1 - smoothstep(0, 1, t))
    let qx: Double = cx + ox * pull
    let qy: Double = cy + oy * pull
    return tap(w - abs(w - abs(qx)), h - abs(h - abs(qy)))
  }

  private func heatHaze(
    _ px: Double, _ py: Double, intensity: Double, rise: [Double], wave: Double
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let cell: Double = 0.03 * s * wave
    let low: Double = 1 - py / h
    let reach: Double = 0.016 * s * intensity * (0.15 + 0.85 * low * low)
    let bands: Double = risingNoise(px / (4 * cell), py / cell - rise[0]) - 0.5
    let waves: Double =
      risingNoise(px / (1.6 * cell) + 23, py / (1.6 * cell) - rise[1]) - 0.5
    let qx: Double = px + reach * (1.4 * bands + 0.6 * waves)
    let qy: Double = py + reach * 0.8 * waves
    return tap(w - abs(w - abs(qx)), h - abs(h - abs(qy)))
  }

  /// `valueNoise` with its rows repeating every 256 cells, as the heat haze's.
  private func risingNoise(_ qx: Double, _ qy: Double) -> Double {
    func row(_ y: Double) -> Double { y - 256 * (y / 256).rounded(.down) }
    let ix: Double = qx.rounded(.down)
    let iy: Double = qy.rounded(.down)
    let ux: Double = qx - ix
    let uy: Double = qy - iy
    let fx: Double = ux * ux * (3 - 2 * ux)
    let fy: Double = uy * uy * (3 - 2 * uy)
    let y0: Double = row(iy)
    let y1: Double = row(iy + 1)
    let bottom: Double = hash1(ix, y0) + (hash1(ix + 1, y0) - hash1(ix, y0)) * fx
    let top: Double = hash1(ix, y1) + (hash1(ix + 1, y1) - hash1(ix, y1)) * fx
    return bottom + (top - bottom) * fy
  }

  /// The zoom the handheld sway's kernel picks for a frame of `size` swaying
  /// as far as `bound`.
  private func handheldSwayZoom(size: (Double, Double), bound: [Double]) -> Double {
    let (w, h) = size
    let s: Double = min(w, h)
    let mx: Double = bound[0] * s
    let my: Double = bound[1] * s
    let lean: Double = sin(bound[2])
    return max(1 + (2 * mx + (h + 2 * my) * lean) / w, 1 + (2 * my + (w + 2 * mx) * lean) / h)
  }

  /// Where the handheld sway's kernel reads the frame for the point `px`,
  /// `py` of a frame of `size`.
  private func handheldSwaySource(
    _ px: Double, _ py: Double, size: (Double, Double), sway: [Double], bound: [Double]
  ) -> (x: Double, y: Double) {
    let (w, h) = size
    let s: Double = min(w, h)
    let zoom: Double = handheldSwayZoom(size: size, bound: bound)
    let dx: Double = (px - w / 2 - sway[0] * s) / zoom
    let dy: Double = (py - h / 2 - sway[1] * s) / zoom
    let co: Double = cos(sway[2])
    let si: Double = sin(sway[2])
    return (w / 2 + co * dx + si * dy, h / 2 + co * dy - si * dx)
  }

  /// Where the slow zoom's kernel reads the frame for the point `px`, `py`,
  /// zoomed as `at`, from ``SlowZoom/at(progress:strength:)``, says.
  private func slowZoomSource(_ px: Double, _ py: Double, at: [Double]) -> (x: Double, y: Double)
  {
    let w = Double(width)
    let h = Double(height)
    let cx: Double = at[1] * w
    let cy: Double = (1 - at[2]) * h
    return (cx + (px - w / 2) / at[0], cy + (py - h / 2) / at[0])
  }

  /// How much of the point `px`, `py` the speed lines cover, from 0 to 1.
  private func speedLinesCover(
    _ px: Double, _ py: Double, lines: Double, lineWidth: Double, reach: Double,
    center: [Double], clock: [Double], burst: [Double]
  ) -> Double {
    let w = Double(width)
    let h = Double(height)
    let (cx, cy) = centerOf(center)
    let vx: Double = px - cx
    let vy: Double = py - cy
    let r: Double = hypot(vx, vy)
    if r < 1 { return 0 }
    let ux: Double = vx / r
    let uy: Double = vy / r
    let ex: Double = ux > 0 ? (w - cx) / ux : (ux < 0 ? -cx / ux : 1e6)
    let ey: Double = uy > 0 ? (h - cy) / uy : (uy < 0 ? -cy / uy : 1e6)
    let rho: Double = r / max(min(ex, ey), 1)
    let slot: Double = 2 * Double.pi / lines
    let a: Double = atan2(vy, vx) + Double.pi
    let k0: Double = (a / slot).rounded(.down)
    var cover: Double = 0
    for j in -1...1 {
      var k: Double = k0 + Double(j)
      k -= lines * (k / lines).rounded(.down)
      let age: Double
      let seed: Double
      if burst[0] >= 0 {
        age = (burst[0] - 0.06 * hash1(k, -1)) / 0.5
        seed = burst[1]
      } else {
        let tau: Double = clock[0] + hash1(k, -2)
        let life: Double = tau.rounded(.down)
        age = tau - life
        seed = life - clock[1] * (life / clock[1]).rounded(.down)
      }
      guard age >= 0, age < 1 else { continue }
      let tip: Double = 1 - reach * (0.55 + 0.45 * hash1(k + 157, seed))
      var rush: Double = min(age / 0.25, 1)
      rush = 1 - (1 - rush) * (1 - rush)
      let front: Double = 1 + (tip - 1) * rush
      let fade: Double = 1 - smoothstep(0.25, 1, age)
      let spread: Double = 0.35 + 0.65 * hash1(k + 313, seed)
      let hw: Double = 0.15 * lineWidth * slot * spread * max(rho - front, 0) / (1 - tip)
      var d: Double = a - (k + 0.5 + 0.7 * (hash1(k, seed) - 0.5)) * slot
      d -= 2 * Double.pi * (d / (2 * Double.pi) + 0.5).rounded(.down)
      cover = max(cover, clamp(r * (hw - abs(d)) + 0.5) * fade)
    }
    return cover
  }

  /// The mean red of what `effect` draws on `image` `effectTimeUs` after it
  /// started.
  private func meanRed(_ effect: ShaderVideoEffect, on image: CIImage, effectTimeUs: Int64)
    -> Double
  {
    let output = effect.render(image, history: [], timeUs: 0, effectTimeUs: effectTimeUs)
    var drawn = [Float](repeating: 0, count: width * height * 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: image.extent, format: .RGBAf, colorSpace: nil)
    }
    var sum: Double = 0
    for i in stride(from: 0, to: drawn.count, by: 4) { sum += Double(drawn[i]) }
    return sum / Double(width * height)
  }

  private func shatteredGlass(
    _ px: Double, _ py: Double, intensity: Double, center: [Double], cells: Double,
    seed beat: Double
  ) -> [Double] {
    typealias Point = (x: Double, y: Double)
    let w = Double(width)
    let h = Double(height)
    let s: Double = min(w, h)
    let (cx, cy) = centerOf(center)
    var dx: Double = px - cx
    var dy: Double = py - cy
    let r: Double = hypot(dx, dy)
    if r < 0.001 {
      dx = 0.001
      dy = 0
    }
    let seed: Double = 7 * beat
    let first: Double = 0.56 * s / cells
    let growth: Double = 9.8 / cells
    let turn = 6.2831853
    func wrap(_ j: Double) -> Double { j - cells * (j / cells).rounded(.down) }
    func corner(_ i: Double, _ j: Double) -> Point {
      if i < 0.5 { return (cx, cy) }
      let (hx, hy) = hash2(wrap(j) + seed, i + seed)
      let radius: Double = first * exp(growth * (i - 1 + 0.7 * (hx - 0.5)))
      let a: Double = turn * (j + 0.7 * (hy - 0.5)) / cells
      return (cx + radius * cos(a), cy + radius * sin(a))
    }
    func side(_ a: Point, _ b: Point, _ q: Point) -> Double {
      (b.x - a.x) * (q.y - a.y) - (b.y - a.y) * (q.x - a.x)
    }
    let p: Point = (px, py)
    func inside(_ a: Point, _ b: Point, _ c: Point) -> Bool {
      let area: Double = side(a, b, c)
      if abs(area) < 0.0001 { return false }
      let sign: Double = area > 0 ? 1 : -1
      return side(a, b, p) * sign >= 0 && side(b, c, p) * sign >= 0
        && side(c, a, p) * sign >= 0
    }
    func gapTo(_ a: Point, _ b: Point) -> Double {
      let ex: Double = b.x - a.x
      let ey: Double = b.y - a.y
      let t: Double = min(
        max(((px - a.x) * ex + (py - a.y) * ey) / max(ex * ex + ey * ey, 0.0001), 0), 1)
      return hypot(px - a.x - ex * t, py - a.y - ey * t)
    }
    let x: Double = atan2(dy, dx) / turn * cells
    let y: Double = max(log(max(r, 0.001) / first) / growth + 1, 0)
    let ci: Double = (y + 0.5).rounded(.down)
    let cj: Double = (x + 0.5).rounded(.down)
    var found = false
    var k: [Point] = [p, p, p, p]
    var shard: Point = (cj, ci)
    for a in -1...0 {
      for b in -1...0 {
        let i: Double = ci + Double(a)
        let j: Double = cj + Double(b)
        if found || i < 0 { continue }
        let qa = corner(i, j)
        let qb = corner(i, j + 1)
        let qc = corner(i + 1, j + 1)
        let qd = corner(i + 1, j)
        let cut: Double = hash2(wrap(j) + seed, i + 31 + seed).0
        let id: Point = (wrap(j) + seed, i + seed)
        let half: Point = (id.x + 0.5, id.y + 0.5)
        let acOk = i < 0.5 || side(qa, qb, qc) * side(qa, qc, qd) > 0
        let bdOk = i < 0.5 || side(qa, qb, qd) * side(qb, qc, qd) > 0
        if cut < 0.8 {
          if (cut < 0.4 && acOk) || (cut >= 0.4 && !bdOk) {
            if inside(qa, qb, qc) {
              (found, k, shard) = (true, [qa, qb, qc, qc], id)
            } else if inside(qa, qc, qd) {
              (found, k, shard) = (true, [qa, qc, qd, qd], half)
            }
          } else {
            if inside(qa, qb, qd) {
              (found, k, shard) = (true, [qa, qb, qd, qd], id)
            } else if inside(qb, qc, qd) {
              (found, k, shard) = (true, [qb, qc, qd, qd], half)
            }
          }
        } else if acOk ? (inside(qa, qb, qc) || inside(qa, qc, qd))
          : (inside(qa, qb, qd) || inside(qb, qc, qd))
        {
          (found, k, shard) = (true, [qa, qb, qc, qd], id)
        }
      }
    }
    let mx: Double = 0.25 * (k[0].x + k[1].x + k[2].x + k[3].x)
    let my: Double = 0.25 * (k[0].y + k[1].y + k[2].y + k[3].y)
    let gaps: [Double] = [gapTo(k[0], k[1]), gapTo(k[1], k[2]), gapTo(k[2], k[3]), gapTo(k[3], k[0])]
    var gap: Double = gaps.min()!
    let edge: Int = gaps[0] <= gap ? 0 : gaps[1] <= gap ? 1 : gaps[2] <= gap ? 2 : 3
    let from = k[edge]
    let to = k[(edge + 1) % 4]
    if !found { gap = 0 }
    let ax: Double = to.x - from.x
    let ay: Double = to.y - from.y
    let length: Double = max(hypot(ax, ay), 0.0001)
    var nx: Double = ay / length
    var ny: Double = -ax / length
    if nx * (mx - from.x) + ny * (my - from.y) > 0 {
      nx = -nx
      ny = -ny
    }
    let facing: Double = nx * -0.6 + ny * 0.8
    let (hx, hy) = hash2(shard.x + 41, shard.y + 41)
    let (lx, ly) = hash2(shard.x + 83, shard.y + 83)
    let (zx, zy) = hash2(shard.x + 127, shard.y + 127)
    let tilt: Double = 0.07 * intensity * (2 * lx - 1)
    let zoom: Double = 1 + 0.04 * intensity * (zx - 0.5)
    let ex: Double = (px - mx) / zoom
    let ey: Double = (py - my) / zoom
    let qx: Double = mx + cos(tilt) * ex - sin(tilt) * ey + 0.025 * s * intensity * (2 * hx - 1)
    let qy: Double = my + sin(tilt) * ex + cos(tilt) * ey + 0.025 * s * intensity * (2 * hy - 1)
    let angle: Double = turn * zy
    let sheen: Double = min(
      max(((px - mx) * cos(angle) + (py - my) * sin(angle)) / (0.15 * s), -1), 1)
    let shade: Double = 1 + intensity * (0.14 * (ly - 0.5) + 0.07 * sheen)
    let picture: [Double] = tap(w - abs(w - abs(qx)), h - abs(h - abs(qy)))
    let show: Double = min(1, 2 * intensity)
    let line: Double = max(0.6, s / 1100)
    let core: Double = show * (1 - smoothstep(line - 0.5, line + 0.5, gap))
    let lit: Double = smoothstep(-0.3, 0.7, facing)
    let bevel: Double = show * (1 - smoothstep(0, 0.012 * s, gap))
    let crush: Double = show * 0.75 * (1 - smoothstep(0, 0.03 * s, r))
    let glass: [Double] = [0.94, 0.97, 1.0]
    var out = [Double](repeating: 0, count: 3)
    for c in 0..<3 {
      var color: Double = picture[c] * shade
      color *= 1 + 0.15 * bevel * facing
      color *= 1 - 0.55 * core * (1 - lit)
      color += (glass[c] - color) * 0.9 * core * lit
      color += (glass[c] - color) * crush
      out[c] = clamp(color)
    }
    return out
  }

  /// The tiny planet's shader, with `rolled` how far it has rolled up and
  /// `turn` how far it is turned clockwise, in radians.
  private func tinyPlanet(
    _ px: Double, _ py: Double, intensity: Double, rolled: Double, size: Double, turn: Double
  ) -> [Double] {
    func mirrored(_ x: Double) -> Double { 1 - abs(1 - (x - 2 * (0.5 * x).rounded(.down))) }
    let w = Double(width)
    let h = Double(height)
    let f: Double = max(rolled, 0.001)
    let radius: Double = 0.5 * size * min(w, h)
    let a: Double = turn
    let mx: Double = px - 0.5 * w
    let my: Double = py - 0.5 * h
    let rx: Double = 0.5 * w + cos(a) * mx - sin(a) * my
    let ry: Double = 0.5 * h + sin(a) * mx + cos(a) * my
    let span: Double = .pi * f
    let top: Double = w * pow(.pi * radius / w, f) / span
    let band: Double = top * (1 - pow(max(1 - f, 0.000001), .pi * h / w))
    let ex: Double = rx - 0.5 * w
    let ey: Double = ry - (h + (0.5 * h + radius - h) * f)
    let dy: Double = ey + top
    let r: Double = hypot(ex, dy)
    let x: Double = 1 + (ex * ex + ey * ey + 2 * ey * top) / ((r + top) * band)
    let phi: Double = abs(ex) + abs(dy) < 0.0001 ? 0 : atan2(ex, dy)
    let side: Double = abs(phi)
    let halfSpan: Double = 0.5 * span
    let g: Double =
      side <= halfSpan ? side / span : 0.5 + 0.5 * (side - halfSpan) / (.pi - halfSpan)
    let sign: Double = phi > 0 ? 1 : (phi < 0 ? -1 : 0)
    let u: Double = 0.5 + sign * g
    let k: Double = max(2 * intensity * f, 0.001)
    var v: Double = atan(k * x) / atan(k)
    if x > 1 {
      let slope: Double = k / ((1 + k * k) * atan(k))
      v = 1 + 0.4 * 0.63662 * atan(1.5708 * slope * (x - 1) / 0.4)
    }
    return tap(mirrored(u) * w, mirrored(v) * h)
  }

  private func tunnel(
    _ px: Double, _ py: Double, intensity: Double, phase: Double, spiral: Bool
  ) -> [Double] {
    let cx: Double = Double(width) / 2
    let cy: Double = Double(height) / 2
    let dx: Double = px - cx
    let dy: Double = py - cy
    let s = Double(min(width, height))
    let level: Double = -log(0.15 + 0.4 * intensity)
    var qx: Double
    var qy: Double
    var edge: Double
    if spiral {
      let big: Double = 0.5 * s
      let lr: Double = log(max(hypot(dx, dy), 0.001) / big)
      let a: Double = atan2(dy, dx)
      let twist: Double = level / 6.2832
      let f: Double = fract(-(lr + a * twist) / level + phase)
      let r: Double = big * exp(-level * f)
      let b: Double = a - lr * twist
      qx = cx + r * cos(b)
      qy = cy + r * sin(b)
      edge = big - r
    } else {
      let m: Double = max(max(abs(dx) / cx, abs(dy) / cy), 0.0001)
      let f: Double = fract(-log(m) / level + phase)
      let grow: Double = exp(-level * f) / m
      qx = cx + dx * grow
      qy = cy + dy * grow
      edge = min(cx - abs(qx - cx), cy - abs(qy - cy))
    }
    let shade: Double = 1 - 0.35 * (1 - smoothstep(0, 0.012 * s, edge))
    let color: [Double] = tap(qx, qy)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 { out[k] = color[k] * shade }
    return out
  }

  private func zoomBlur(_ px: Double, _ py: Double, strength: Double, center: [Double])
    -> [Double]
  {
    let (cx, cy) = centerOf(center)
    let jitter: Double = noise(px, py)
    var color = [Double](repeating: 0, count: 3)
    for i in 0..<32 {
      let share: Double = (Double(i) + jitter) / 32
      let reach: Double = 1 - 0.22 * strength * share
      let more: [Double] = tap(cx + (px - cx) * reach, cy + (py - cy) * reach)
      for k in 0..<3 { color[k] += more[k] }
    }
    for k in 0..<3 { color[k] /= 32 }
    return color
  }

  private func bassHit(
    _ px: Double, _ py: Double, intensity: Double, age: Double, style: Double, look: HitLook
  ) -> [Double] {
    let w = Double(width)
    let hgt = Double(height)
    let cx: Double = look.centerX * w
    let cy: Double = (1 - look.centerY) * hgt
    let mx: Double = w / 2
    let my: Double = hgt / 2
    let s = Double(min(width, height))
    let dx: Double = px - cx
    let dy: Double = py - cy
    let r: Double = hypot(dx, dy)
    let ux: Double = dx / max(r, 0.001)
    let uy: Double = dy / max(r, 0.001)
    let wave: Double = style < 0.5 ? 1 : 0
    let edge: Double = min(min(px, w - px), min(py, hgt - py))
    let keep: Double = smoothstep(0, 0.08 * s, edge)

    let t: Double = min(age / 0.5, 1)
    let spread: Double = 1 - (1 - t) * (1 - t)
    let ringWidth: Double = s * (0.07 + 0.1 * spread)
    let farthest: Double = hypot(max(cx, w - cx), max(cy, hgt - cy))
    let x: Double = (r - 1.6 * look.reach * farthest * spread) / ringWidth
    var band: Double = max(1 - x * x, 0)
    band *= band
    let ring: Double = intensity * (1 - t) * wave * keep
    let push: Double = 0.9 * ringWidth * ring * x * band
    var qx: Double = px - ux * push
    var qy: Double = py - uy * push

    let v: Double = min(age / 0.4, 1)
    let spring: Double = (1 - v) * (1 - v) * cos(12.566 * v)
    let nr: Double = r / (0.5 * s * look.reach)
    let cone: Double = max(1 - nr * nr, 0)
    let bulge: Double = 1 - 0.45 * intensity * (1 - wave) * spring * cone * cone * keep
    qx = cx + (qx - cx) * bulge
    qy = cy + (qy - cy) * bulge

    var rattle: Double = max(1 - age / 0.4, 0)
    rattle = rattle * rattle * rattle
    var punch: Double = max(1 - age / 0.3, 0)
    punch *= punch
    let jolt: Double = (0.007 + (0.015 - 0.007) * wave) * intensity * look.shake * rattle
    let zoom: Double = 1 + 2.2 * jolt + 0.08 * intensity * look.punch * wave * punch
    qx = mx + (qx - mx) / zoom + jolt * s * sin(81.681 * age + 0.6)
    qy = my + (qy - my) / zoom + jolt * s * sin(106.814 * age + 2.1)
    let fringe: Double = 0.02 * s * look.fringe * ring * band / zoom

    let red: Double = tap(qx + ux * fringe, qy + uy * fringe)[0]
    let green: Double = tap(qx, qy)[1]
    let blue: Double = tap(qx - ux * fringe, qy - uy * fringe)[2]
    let light: Double = 1 + 0.06 * ring * band
    return [clamp(red * light), clamp(green * light), clamp(blue * light)]
  }


  private func heartbeat(
    _ px: Double, _ py: Double, intensity: Double, pump: Double, swell: Double
  ) -> [Double] {
    let w = Double(width)
    let hgt = Double(height)
    let zoom: Double = 1 + 0.04 * intensity * pump
    let color: [Double] = tap(w / 2 + (px - w / 2) / zoom, hgt / 2 + (py - hgt / 2) / zoom)
    let d: Double = hypot(px / w * 2 - 1, py / hgt * 2 - 1)
    let mask: Double = smoothstep(0.9 - 0.1 * swell, 1.42, d)
    let k: Double = intensity * (0.45 + 0.35 * swell) * mask * mask
    let luma: Double = 0.2126 * color[0] + 0.7152 * color[1] + 0.0722 * color[2]
    let tint: [Double] = [0.75, 0.08, 0.1]
    let glow: [Double] = [0.3, 0, 0.018]
    return (0..<3).map { c in
      clamp(color[c] * (1 + (tint[c] - 1) * k) + glow[c] * k * (1 - luma))
    }
  }

  /// The blasts' three-octave value noise.
  private func blastFbm(_ x: Double, _ y: Double) -> Double {
    let first: Double = 0.5 * valueNoise(x, y)
    let second: Double = 0.25 * valueNoise(x * 2.03 + 17.1, y * 2.03 + 17.1)
    let third: Double = 0.125 * valueNoise(x * 4.01 + 41.7, y * 4.01 + 41.7)
    return (first + second + third) / 0.875
  }

  /// The height of the blasts' liquid at (ax, ay), in shorter sides from the
  /// centre.
  private func blastLiquid(
    _ ax: Double, _ ay: Double, lobe: Double, ring: Double, wide: Double, warp: (Double, Double),
    age: Double, calm: Double, grain: Double
  ) -> Double {
    let length: Double = hypot(ax, ay)
    let x: Double = (length + lobe - ring) / wide
    let behind: Double = ring - length - lobe
    let wake: Double = smoothstep(-0.03, 0.06, behind) * (1 - smoothstep(0.08, 0.45, behind))
    let ripples: Double = blastFbm(
      ax * grain + 2.2 * warp.0 + 0.7 * age, ay * grain + 2.2 * warp.1 - 0.9 * age)
    return exp(-x * x) * (0.6 + 0.8 * ripples) + calm * wake * ripples
  }

  /// `style` is 0 for the plasma, 1 for the energy wave, 2 for the smoke burst.
  private func blast(
    _ px: Double, _ py: Double, intensity: Double, age: Double, style: Double, look: HitLook
  ) -> [Double] {
    let w = Double(width)
    let hgt = Double(height)
    let cx: Double = look.centerX * w
    let cy: Double = (1 - look.centerY) * hgt
    let mx: Double = w / 2
    let my: Double = hgt / 2
    let s: Double = min(w, hgt)
    let dx: Double = px - cx
    let dy: Double = py - cy
    let r: Double = hypot(dx, dy)
    let dirx: Double = dx / max(r, 0.001)
    let diry: Double = dy / max(r, 0.001)
    let ax: Double = dx / s
    let ay: Double = dy / s
    let edge: Double = min(min(px, w - px), min(py, hgt - py))
    let keep: Double = smoothstep(0, 0.16 * s, edge)
    let smoke: Double = style >= 1.5 ? 1 : 0
    let energy: Double = (style >= 0.5 ? 1 : 0) - smoke
    let plasma: Double = 1 - energy - smoke

    let t: Double = min(age / 0.8, 1)
    var pop: Double = min(age / 0.06, 1)
    pop = 1 - (1 - pop) * (1 - pop)
    let far: Double = 1.6 * look.reach * hypot(max(cx, w - cx), max(cy, hgt - cy)) / s
    let ring: Double = 0.28 * pop + max(far - 0.28, 0) * pow(t, 1.1)
    let wide: Double = 0.07 + 0.08 * t
    let calm: Double = 1 - t * t
    let lobes: Double = blastFbm(dirx * 2.5 + 3 * age, diry * 2.5 - 2 * age)
    let lobe: Double = 0.07 * (lobes - 0.5) * (0.3 + ring) * smoothstep(0, 0.08, r / s)
    let warp: (Double, Double) = (
      valueNoise(ax * 2.5, ay * 2.5 + age), valueNoise(ax * 2.5 + 5.2, ay * 2.5 + 1.3 - age)
    )
    let grain: Double = 4 + 5 * energy
    func liquid(_ x: Double, _ y: Double) -> Double {
      blastLiquid(
        x, y, lobe: lobe, ring: ring, wide: wide, warp: warp, age: age, calm: calm, grain: grain)
    }
    let h: Double = liquid(ax, ay)
    let sx: Double = (liquid(ax + 0.004, ay) - h) / 0.004
    let sy: Double = (liquid(ax, ay + 0.004) - h) / 0.004
    let amount: Double = intensity * calm
    let bend: Double = 0.012 * plasma + 0.006 * energy + 0.004 * smoke
    var qx: Double = px - s * bend * amount * keep * sx
    var qy: Double = py - s * bend * amount * keep * sy

    var rattle: Double = max(1 - age / 0.4, 0)
    rattle = rattle * rattle * rattle
    var punch: Double = max(1 - age / 0.3, 0)
    punch *= punch
    let jolt: Double = 0.012 * intensity * look.shake * rattle
    let zoom: Double = 1 + 2.2 * jolt + 0.06 * intensity * look.punch * punch
    qx = mx + (qx - mx) / zoom + jolt * s * sin(81.681 * age + 0.6)
    qy = my + (qy - my) / zoom + jolt * s * sin(106.814 * age + 2.1)

    var color: [Double] = tap(qx, qy)
    let depth: Double = clamp(h * 1.2) * amount
    let hue: [Double] = look.color
    let tinted: Double = (0.9 * plasma + 0.6 * energy) * depth
    for k in 0..<3 { color[k] *= 1 + (hue[k] * hue[k] - 1) * tinted }
    let nx: Double = -0.08 * sx
    let ny: Double = -0.08 * sy
    let norm: Double = sqrt(nx * nx + ny * ny + 1)
    let facing: Double = max((nx * -0.2159 + ny * 0.3022 + 0.9282) / norm, 0)
    let shine: Double = (1.3 * pow(facing, 48) + 0.3 * pow(facing, 8)) * clamp(h * 3)
    let gloss: [Double] = mix(hue, [1, 1, 1], 0.5)
    for k in 0..<3 { color[k] += plasma * amount * shine * gloss[k] }

    let rr: Double = r / s + lobe
    let x: Double = (rr - ring) / wide
    let crackle: Double = valueNoise(
      ax * 9 + 3 * warp.0 + 4 * age, ay * 9 + 3 * warp.1 - 5 * age)
    var arc: Double = 1 - abs(2 * crackle - 1)
    arc = pow(arc, 14) * exp(-x * x) * (1 + 2 * clamp(h - 0.5))
    let spark: [Double] = mix(hue, [1, 1, 1], 0.35)
    for k in 0..<3 { color[k] += energy * amount * arc * spark[k] }

    let bx: Double = ax * 2.5 / (0.5 + ring) + 1.5 * warp.0 + 0.4 * age
    let by: Double = ay * 2.5 / (0.5 + ring) + 1.5 * warp.1 + 0.3 * age
    let radial: Double = blastFbm(dirx * 7 + 1.3 * rr - 2 * age, diry * 7)
    let streaks: Double = 0.5 + (radial - 0.5) * smoothstep(0.05, 0.25, r / s)
    let puffs: Double = 0.7 * blastFbm(bx, by) + 0.3 * streaks
    let lit: Double = 0.7 * blastFbm(bx - 0.25, by + 0.35) + 0.3 * streaks
    let ahead: Double = rr - ring + 0.06
    let front: Double = exp(-ahead * ahead / 0.02)
    let thick: Double = (1 - smoothstep(ring - 0.04, ring + 0.08, rr)) * (0.35 + 0.65 * front)
    let cloud: Double = smoothstep(0.2, 0.6, puffs * (0.7 + 0.6 * thick)) * thick
    let shade: Double = min(max(0.7 + 3 * (lit - puffs), 0.35), 1.1)
    let puff: [Double] = hue.map { $0 * shade }
    color = mix(color, puff, smoke * intensity * 0.9 * cloud * (1 - t * t * t))

    let hair: Double = blastFbm(dirx * 24 - 9 * age, diry * 24 + 7 * age)
    let inside: Double = 1 - smoothstep(ring - 0.03, ring + 0.005, rr)
    let hollow: Double = ring * smoothstep(0.08, 0.35, t)
    let core: Double =
      inside * smoothstep(hollow - 0.12, hollow, rr) * (1 - smoothstep(0, 0.4, t))
    let halo: Double = exp(-max(rr - ring, 0) / (0.012 + 0.05 * hair * hair)) * (1 - inside)
    let rim: Double = exp(-(rr - ring) * (rr - ring) / 0.0004)
    let glow: Double = (1 - smoke) * intensity * min(1.4 * core + (0.7 * rim + 0.6 * halo) * calm, 1)
    let hot: [Double] = mix(hue, [1, 1, 1], 0.8)
    let light: [Double] = mix(hue, hot, clamp(1.6 * core))
    let out: [Double] = mix(color, light, glow)
    return out.map { clamp($0) }
  }

  private func spinBlur(_ px: Double, _ py: Double, strength: Double, center: [Double])
    -> [Double]
  {
    let (cx, cy) = centerOf(center)
    let dx: Double = px - cx
    let dy: Double = py - cy
    let jitter: Double = noise(px, py)
    var color = [Double](repeating: 0, count: 3)
    for i in 0..<32 {
      let share: Double = (Double(i) + jitter) / 32
      let angle: Double = 0.22 * strength * (share - 0.5)
      let s: Double = sin(angle)
      let k: Double = cos(angle)
      let more: [Double] = tap(cx + dx * k - dy * s, cy + dx * s + dy * k)
      for c in 0..<3 { color[c] += more[c] }
    }
    for c in 0..<3 { color[c] /= 32 }
    return color
  }

  private func luma(_ c: [Double]) -> Double { c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114 }

  private func comic(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let levels: Double = setting(settings, "levels", 4)
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let color: [Double] = tap(px, py)
    let tl: Double = luma(tap(px - e, py + e))
    let tc: Double = luma(tap(px, py + e))
    let tr: Double = luma(tap(px + e, py + e))
    let ml: Double = luma(tap(px - e, py))
    let mr: Double = luma(tap(px + e, py))
    let bl: Double = luma(tap(px - e, py - e))
    let bc: Double = luma(tap(px, py - e))
    let br: Double = luma(tap(px + e, py - e))
    let gx: Double = tr + 2 * mr + br - tl - 2 * ml - bl
    let gy: Double = tl + 2 * tc + tr - bl - 2 * bc - br
    let ink: Double = smoothstep(0.3, 0.8, hypot(gx, gy))
    let l: Double = luma(color)
    let band: Double = 0.2 + 0.81 * min((l * levels).rounded(.down), levels - 1) / (levels - 1)
    let cell: Double = 0.018 * setting(settings, "size", 1) * s
    let gridX: Double = (px + py) * 0.70710678 / cell
    let gridY: Double = (py - px) * 0.70710678 / cell
    let dx: Double = (fract(gridX) - 0.5) * cell
    let dy: Double = (fract(gridY) - 0.5) * cell
    let radius: Double = 0.6 * cell * max(0.7 - l, 0).squareRoot()
    let spot: Double = clamp(radius - hypot(dx, dy))
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let vivid: Double = l + (color[k] - l) * 1.4
      let poster: Double = clamp(vivid * band / max(l, 0.04))
      let inked: Double = min(0.85 * ink * setting(settings, "outline", 1), 1)
      let comic: Double = poster * (1 - 0.35 * spot) * (1 - inked)
      out[k] = color[k] + (comic - color[k]) * intensity
    }
    return out
  }

  /// One step of the 8-bit's ordered dither.
  private func bayer(_ ax: Double, _ ay: Double) -> Double {
    let x: Double = ax.rounded(.down)
    let y: Double = ay.rounded(.down)
    return fract(x * 0.5 + y * y * 0.75)
  }

  private func eightBit(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let cell: Double = max(1, s / 100 * setting(settings, "size", 1))
    let ix: Double = (px / cell).rounded(.down)
    let iy: Double = (py / cell).rounded(.down)
    let cx: Double = (ix + 0.5) * cell
    let cy: Double = (iy + 0.5) * cell
    let q: Double = 0.25 * cell
    let color: [Double] = tap(px, py)
    let corners: [(Double, Double)] = [(-q, -q), (q, -q), (-q, q), (q, q)]
    var block = [Double](repeating: 0, count: 3)
    for (dx, dy) in corners {
      let more: [Double] = tap(cx + dx, cy + dy)
      for k in 0..<3 { block[k] += 0.25 * more[k] }
    }
    let threshold: Double = 0.25 * bayer(0.5 * ix, 0.5 * iy) + bayer(ix, iy)
    let shades: Double = setting(settings, "levels", 7)
    let levels: [Double] = [shades, shades, max(1, (shades * 3 / 7 + 0.5).rounded(.down))]
    var shade = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let level: Double = (block[k] * levels[k] + threshold).rounded(.down)
      shade[k] = min(max(level, 0), levels[k]) / levels[k]
    }
    return mix(color, shade, intensity)
  }

  /// The camcorder's atlas, red and green, read bilinearly at a point in
  /// texels from its top left, clamped to its edge texels.
  private func atlasTap(_ glyphs: [[Double]], width: Int, _ tx: Double, _ ty: Double) -> [Double] {
    let height: Int = glyphs.count / width
    let x: Double = min(max(tx, 0.5), Double(width) - 0.5) - 0.5
    let y: Double = min(max(ty, 0.5), Double(height) - 0.5) - 0.5
    let x0 = Int(x)
    let y0 = Int(y)
    let x1: Int = min(x0 + 1, width - 1)
    let y1: Int = min(y0 + 1, height - 1)
    let fx: Double = x - Double(x0)
    let fy: Double = y - Double(y0)
    return (0..<2).map { k -> Double in
      let top: Double = glyphs[y0 * width + x0][k] * (1 - fx) + glyphs[y0 * width + x1][k] * fx
      let bottom: Double = glyphs[y1 * width + x0][k] * (1 - fx) + glyphs[y1 * width + x1][k] * fx
      return top + (bottom - top) * fy
    }
  }

  /// One line of the camcorder's glyphs: the character and its outline at a
  /// pixel, the REC's glyphs when `rec`, the stamp's otherwise.
  private func camcorderLine(
    _ px: Double, _ py: Double, ox: Double, oy: Double, u: Double, count: Double, rec: Bool,
    stamp: [Int], glyphs: [[Double]], glyphsWidth: Int
  ) -> [Double] {
    let tx: Double = (px - ox) / u
    let ty: Double = (py - oy) / u
    let slot: Double = min(max((tx / 12).rounded(.down), 0), max(count - 1, 0))
    let glyph: Double =
      rec ? 13 + slot : (Int(slot) < stamp.count ? Double(stamp[Int(slot)]) : -1)
    let cellX: Double = tx - slot * 12
    let cellY: Double = 16 - ty
    let texelX: Double = min(
      max(cellX.rounded(.down) + 0.5 + min(max((fract(cellX) - 0.5) * u, -0.5), 0.5), 0.5), 11.5)
    let texelY: Double = min(
      max(cellY.rounded(.down) + 0.5 + min(max((fract(cellY) - 0.5) * u, -0.5), 0.5), 0.5), 15.5)
    let inside: Bool =
      tx >= 0 && tx <= count * 12 && ty >= 0 && ty <= 16 && glyph >= 0
    guard inside else { return [0, 0] }
    return atlasTap(glyphs, width: glyphsWidth, glyph * 12 + texelX, texelY)
  }

  private func camcorder(
    _ px: Double, _ py: Double, intensity: Double, noiseFrame: Double, lit: Bool, stamp: [Int],
    glyphs: [[Double]], glyphsWidth: Int, settings: [String: Any]
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let color: [Double] = tap(px, py)
    let sides: [[Double]] = [
      tap(px + 1.5 * e, py), tap(px - 1.5 * e, py), tap(px, py + 1.5 * e), tap(px, py - 1.5 * e),
    ]
    let far: [[Double]] = [tap(px + 5 * e, py), tap(px - 5 * e, py)]
    var soft = [Double](repeating: 0, count: 3)
    var bleed = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      soft[k] = 0.4 * color[k] + 0.15 * (sides[0][k] + sides[1][k] + sides[2][k] + sides[3][k])
      bleed[k] = 0.5 * (soft[k] + 0.5 * (far[0][k] + far[1][k]))
    }
    let shift: Double = luma(soft) - luma(bleed)
    var video: [Double] = bleed.map { $0 + shift }
    let grey: Double = luma(video)
    let warm: [Double] = [1.05, 1, 0.92]
    let grainX: Double = (px / e).rounded(.down) + noiseFrame * 37
    let grainY: Double = (py / e).rounded(.down) + noiseFrame * 17
    let grain: Double = noise(grainX, grainY) - 0.5
    let corner: Double = hypot(px / w - 0.5, py / h - 0.5)
    let darker: Double = 1 - 0.3 * smoothstep(0.45, 0.85, corner)
    let amount: Double = setting(settings, "grain", 1)
    for k in 0..<3 {
      let rich: Double = (grey + (video[k] - grey) * 1.25) * warm[k]
      video[k] = clamp((0.03 + 0.94 * rich + 0.08 * amount * grain) * darker)
    }
    let look: [Double] = mix(color, video, intensity)
    let u: Double = s / 400
    let m: Double = 24 * u
    let a: Double = min(1, 4 * intensity)
    let showRec: Double = (settings["rec"] as? Bool) == false ? 0 : 1
    let count = Double(stamp.count)
    let rec: [Double] = camcorderLine(
      px, py, ox: m + 16 * u, oy: h - m - 16 * u, u: u, count: 3, rec: true, stamp: stamp,
      glyphs: glyphs, glyphsWidth: glyphsWidth
    ).map { $0 * showRec }
    let date: [Double] = camcorderLine(
      px, py, ox: w - m - count * 12 * u, oy: m, u: u, count: count, rec: false, stamp: stamp,
      glyphs: glyphs, glyphsWidth: glyphsWidth)
    let d: Double = hypot(px - (m + 7 * u), py - (h - m - 8 * u))
    let on: Double = showRec * (lit ? 1 : 0)
    let spot: Double = on * clamp(6 * u - d + 0.5)
    let ring: Double = on * clamp(7 * u - d + 0.5)
    var drawn: [Double] = mix(look, [0, 0, 0], 0.75 * a * max(ring, max(rec[1], date[1])))
    drawn = mix(drawn, [0.9, 0.1, 0.08], a * spot)
    return mix(drawn, settingColor(settings, "color", 0xFFF2_F2F2), a * max(rec[0], date[0]))
  }

  private func handheld(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let cell: Double = max(2, s / 144 * setting(settings, "size", 1))
    let ix: Double = (px / cell).rounded(.down)
    let iy: Double = (py / cell).rounded(.down)
    let cx: Double = (ix + 0.5) * cell
    let cy: Double = (iy + 0.5) * cell
    let q: Double = 0.25 * cell
    let color: [Double] = tap(px, py)
    var block = [Double](repeating: 0, count: 3)
    for (dx, dy) in [(-q, -q), (q, -q), (-q, q), (q, q)] {
      let more: [Double] = tap(cx + dx, cy + dy)
      for k in 0..<3 { block[k] += 0.25 * more[k] }
    }
    let level: Double = clamp(1.2 * (luma(block) - 0.5) + 0.5)
    let threshold: Double = 0.25 * bayer(0.5 * ix, 0.5 * iy) + bayer(ix, iy)
    let shade: Double = min(max((3 * level + threshold).rounded(.down), 0), 3)
    let t: Double = [0, 0.3, 0.85, 1][Int(shade)]
    let light: [Double] = settingColor(settings, "color", 0xFF9B_BC0F)
    let dark: [Double] = settingColor(settings, "color2", 0xFF0F_380F)
    var lcd: [Double] = mix(dark, light, t)
    let inX: Double = px - ix * cell
    let inY: Double = py - iy * cell
    let w: Double = max(1, 0.12 * cell)
    let gap: Double = inX >= cell - w || inY <= w ? 1 : 0
    lcd = mix(lcd, light, min(1, 0.35 * setting(settings, "pixelGrid", 1)) * gap)
    return mix(color, lcd, intensity)
  }

  /// The film burn's shader, in single precision as on the GPU: its hashes
  /// keep only the fraction of their products.
  private func filmBurn(
    _ px: Double, _ py: Double, intensity: Double, progress: Double, seconds: Double,
    seed: Double
  ) -> [Double] {
    func fract(_ x: Float) -> Float { x - x.rounded(.down) }
    func mix(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
    func smoothstep(_ edge0: Float, _ edge1: Float, _ x: Float) -> Float {
      let v: Float = min(max((x - edge0) / (edge1 - edge0), 0), 1)
      return v * v * (3 - 2 * v)
    }
    func hash(_ x: Float, _ y: Float) -> Float {
      var r0: Float = fract(x * 0.1031)
      var r1: Float = fract(y * 0.1031)
      var r2: Float = r0
      let d: Float = r0 * (r1 + 3.33) + r1 * (r2 + 3.33) + r2 * (r0 + 3.33)
      r0 += d
      r1 += d
      r2 += d
      return fract((r0 + r1) * r2)
    }
    func rowOf(_ y: Float) -> Float { y - 256 * (y / 256).rounded(.down) }
    func noise(_ x: Float, _ y: Float) -> Float {
      let ix: Float = x.rounded(.down)
      let iy: Float = y.rounded(.down)
      var fx: Float = x - ix
      var fy: Float = y - iy
      fx = fx * fx * (3 - 2 * fx)
      fy = fy * fy * (3 - 2 * fy)
      let y0: Float = rowOf(iy)
      let y1: Float = rowOf(iy + 1)
      let bottom: Float = mix(hash(ix, y0), hash(ix + 1, y0), fx)
      let top: Float = mix(hash(ix, y1), hash(ix + 1, y1), fx)
      return mix(bottom, top, fy)
    }
    func fbm(_ x: Float, _ y: Float) -> Float {
      let a: Float = 0.5 * noise(x, y)
      let b: Float = 0.3 * noise(2.03 * x + 17, 2.03 * y + 17)
      let c: Float = 0.2 * noise(4.01 * x + 41, 4.01 * y + 41)
      return a + b + c
    }
    let color: [Double] = tap(px, py)
    let s = Float(min(width, height))
    let sizeX: Float = Float(width) / s
    let sizeY: Float = Float(height) / s
    let qx: Float = Float(px) / s
    let qy: Float = Float(py) / s
    let ox: Float = Float(seed) * 0.37
    let oy: Float = Float(seed) * 0.61
    let drift: Float = 0.2 * Float(seconds)
    let wx: Float = fbm(3 * qx + ox, 3 * qy + oy + drift) - 0.5
    let wy: Float = fbm(3 * qx + ox + 5.2, 3 * qy + oy + 1.3 - drift) - 0.5
    let rx: Float = qx + 0.12 * wx
    let ry: Float = qy + 0.12 * wy
    let rough: Float = noise(14 * qx + ox + drift, 14 * qy + oy) - 0.5
    let reach: Float = 0.45 * Float(intensity)
    var d0: Float = 1000
    var glow: Float = 0
    var scorch: Float = 0
    for k in 0..<3 {
      let n = Float(k)
      let cx: Float = 0.15 + (sizeX - 0.3) * hash(n + 1, Float(seed) + 3)
      let cy: Float = 0.15 + (sizeY - 0.3) * hash(n + 7, Float(seed) + 11)
      let start: Float = n / 3
      let grow: Float = min(max((Float(progress) - start) / (1 - start), 0), 1)
      let radius: Float = reach * (1 - 0.25 * n) * grow * (3 - 2 * grow) * grow
      let alive: Float = smoothstep(0, 0.03, radius)
      let d: Float = hypot(rx - cx, ry - cy) - radius + 0.035 * rough * alive
      d0 = min(d0, d)
      glow = max(glow, alive * (1 - smoothstep(0, 0.06, d)))
      scorch = max(scorch, alive * (1 - smoothstep(0, 0.16, d)))
    }
    let edgeGrow: Float = min(max((Float(progress) - 0.3) / 0.7, 0), 1)
    let tongue: Float = smoothstep(0.52, 0.64, fbm(1.3 * rx + ox + 9, 1.3 * ry + oy + 9))
    let edgeReach: Float = 0.6 * reach * edgeGrow * tongue
    let edgeAlive: Float = smoothstep(0, 0.02, edgeReach)
    let inside: Float = min(min(rx, sizeX - rx), min(ry, sizeY - ry))
    let e: Float = inside - edgeReach + 0.03 * rough * edgeAlive + 0.1 * (1 - edgeAlive)
    d0 = min(d0, e)
    glow = max(glow, edgeAlive * (1 - smoothstep(0, 0.06, e)))
    scorch = max(scorch, edgeAlive * (1 - smoothstep(0, 0.16, e)))
    let scorched: [Double] = [0.45, 0.28, 0.16]
    let hot: [Double] = [1.2, 0.5, 0.1]
    let rim: [Double] = [1.0, 0.72, 0.3]
    let white: [Double] = [1.0, 0.97, 0.9]
    let warm = Double(smoothstep(0, 0.08, -d0))
    let hole = Double(1 - smoothstep(-0.01, 0, d0))
    let heat = Double(glow * glow)
    return (0..<3).map { k -> Double in
      let tinted: Double = 1 + (scorched[k] - 1) * 0.85 * Double(scorch)
      let burnt: Double = color[k] * tinted + heat * hot[k]
      let lamp: Double = rim[k] + (white[k] - rim[k]) * warm
      return self.clamp(burnt + (lamp - burnt) * hole)
    }
  }

  private func ledWall(_ px: Double, _ py: Double, intensity: Double, size: Double)
    -> [Double]
  {
    let s = Double(min(width, height))
    let cell: Double = max(3, s / 64 * size)
    let cx: Double = ((px / cell).rounded(.down) + 0.5) * cell
    let cy: Double = ((py / cell).rounded(.down) + 0.5) * cell
    let q: Double = 0.25 * cell
    let color: [Double] = tap(px, py)
    let taps: [[Double]] = [
      tap(cx - q, cy - q), tap(cx + q, cy - q), tap(cx - q, cy + q), tap(cx + q, cy + q),
    ]
    let d: Double = hypot(px - cx, py - cy) / cell
    let lens: Double = clamp((0.38 - d) * cell + 0.5)
    let hot: Double = 1 + 0.3 * (1 - smoothstep(0, 0.38, d))
    let halo: Double = 0.35 * (1 - smoothstep(0.3, 0.7, d))
    let dark: [Double] = [0.012, 0.012, 0.016]
    let wall: [Double] = (0..<3).map { k -> Double in
      let block: Double = 0.25 * (taps[0][k] + taps[1][k] + taps[2][k] + taps[3][k])
      let led: Double = self.clamp(1.2 * block - 0.02)
      let lit: Double = lens * (0.05 + led * hot)
      return self.clamp(dark[k] + lit + (1 - lens) * halo * led)
    }
    return mix(color, wall, intensity)
  }

  /// One line of text from the camcorder's atlas, its glyphs `line`, at a
  /// pixel: the character and its outline. A glyph below 0 is a space.
  private func glyphLine(
    _ px: Double, _ py: Double, ox: Double, oy: Double, unit: Double, line: [Double],
    glyphs: [[Double]], glyphsWidth: Int
  ) -> [Double] {
    let count = Double(line.count)
    let tx: Double = (px - ox) / unit
    let ty: Double = (py - oy) / unit
    let slot: Double = min(max((tx / 12).rounded(.down), 0), max(count - 1, 0))
    let glyph: Double = line.isEmpty ? -1 : line[Int(slot)]
    let cellX: Double = tx - slot * 12
    let cellY: Double = 16 - ty
    let texelX: Double = min(
      max(cellX.rounded(.down) + 0.5 + min(max((fract(cellX) - 0.5) * unit, -0.5), 0.5), 0.5),
      11.5)
    let texelY: Double = min(
      max(cellY.rounded(.down) + 0.5 + min(max((fract(cellY) - 0.5) * unit, -0.5), 0.5), 0.5),
      15.5)
    let inside: Bool = tx >= 0 && tx <= count * 12 && ty >= 0 && ty <= 16 && glyph >= 0
    guard inside else { return [0, 0] }
    return atlasTap(glyphs, width: glyphsWidth, glyph * 12 + texelX, texelY)
  }

  private func cctv(
    _ px: Double, _ py: Double, intensity: Double, noiseFrame: Double, stamp: [Double],
    glyphs: [[Double]], glyphsWidth: Int, settings: [String: Any]
  ) -> [Double] {
    let w = Double(width)
    let h = Double(height)
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let cx: Double = 0.5 * w
    let cy: Double = 0.5 * h
    let half: Double = 0.5 * hypot(w, h)
    let rx: Double = (px - cx) / half
    let ry: Double = (py - cy) / half
    let k: Double = 0.12 * intensity
    let bulge: Double = (1 + k * (rx * rx + ry * ry)) / (1 + k)
    let qx: Double = cx + (px - cx) * bulge
    let qy: Double = cy + (py - cy) * bulge
    let color: [Double] = tap(qx, qy)
    let around: [[Double]] = [tap(qx + e, qy), tap(qx - e, qy), tap(qx, qy + e), tap(qx, qy - e)]
    let soft: [Double] = (0..<3).map { c -> Double in
      let sides: Double = around[0][c] + around[1][c] + around[2][c] + around[3][c]
      return 0.5 * color[c] + 0.125 * sides
    }
    let contrast: Double = clamp(1.15 * (luma(soft) - 0.5) + 0.5)
    let grainX: Double = (px / e).rounded(.down) + noiseFrame * 37
    let grainY: Double = (py / e).rounded(.down) + noiseFrame * 17
    let grain: Double = noise(grainX, grainY) - 0.5
    let corner: Double = hypot(px / w - 0.5, py / h - 0.5)
    let darker: Double = 1 - 0.35 * smoothstep(0.4, 0.85, corner)
    let amount: Double = setting(settings, "grain", 1)
    let grey: Double = (0.05 + 0.88 * contrast + 0.1 * amount * grain) * darker
    let tint: Double = setting(settings, "tint", 0.35)
    let green: [Double] = [0.8, 1.04, 0.82]
    let footage: [Double] = (0..<3).map { c -> Double in
      self.clamp(grey * (1 + (green[c] - 1) * tint))
    }
    let look: [Double] = mix(color, footage, intensity)
    let unit: Double = s / 480
    let m: Double = 20 * unit
    let a: Double = min(1, 4 * intensity)
    let time: [Double] = glyphLine(
      px, py, ox: m, oy: h - m - 16 * unit, unit: unit, line: stamp, glyphs: glyphs,
      glyphsWidth: glyphsWidth)
    let cam: [Double] = glyphLine(
      px, py, ox: m, oy: m, unit: unit, line: [15, 16, 17, -1, 0, 1], glyphs: glyphs,
      glyphsWidth: glyphsWidth)
    let drawn: [Double] = mix(look, [0, 0, 0], 0.75 * a * max(time[1], cam[1]))
    return mix(drawn, [0.94, 0.94, 0.94], a * max(time[0], cam[0]))
  }

  private func anaglyph(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let shift: Double = 0.014 * s * intensity * setting(settings, "offset", 1)
    let color: [Double] = tap(px, py)
    let left: [Double] = tap(px - shift, py)
    let right: [Double] = tap(px + shift, py)
    let leftLuma: Double = luma(left)
    let rightLuma: Double = luma(right)
    let stereo: [Double] = [
      leftLuma + (left[0] - leftLuma) * 0.3,
      rightLuma + (right[1] - rightLuma) * 0.3,
      rightLuma + (right[2] - rightLuma) * 0.3,
    ]
    return mix(color, stereo, intensity)
  }

  /// How much of a grain cell an ink of `density` covers, against its noise.
  private func cover(_ density: Double, _ threshold: Double) -> Double {
    clamp((density - 0.15 - 0.7 * threshold) / 0.3 + 0.5)
  }

  private func riso(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let slip: Double = setting(settings, "offset", 1)
    let s = Double(min(width, height))
    let size: Double = max(1, s / 360)
    let gx: Double = (px / size).rounded(.down)
    let gy: Double = (py / size).rounded(.down)
    let color: [Double] = tap(px, py)
    let slipped: [Double] = tap(px + 0.006 * s * slip, py - 0.004 * s * slip)
    let pink: Double = cover(1 - color[1], noise(gx, gy))
    let blue: Double = cover(1 - slipped[0], noise(gx + 19, gy + 7))
    let paper: [Double] = [0.96, 0.94, 0.9]
    let pinkInk: [Double] = settingColor(settings, "color", 0xFFFF_47B0)
    let blueInk: [Double] = settingColor(settings, "color2", 0xFF00_78BF)
    var riso = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let throughPink: Double = 1 + (pinkInk[k] - 1) * pink
      let throughBlue: Double = 1 + (blueInk[k] - 1) * blue
      riso[k] = paper[k] * throughPink * throughBlue
    }
    return mix(color, riso, intensity)
  }

  /// The colour splash, its turn measured as the difference of the two hue
  /// angles wrapped to the short way round, rather than as the kernels
  /// measure it, so a mistake in their wrap-around shows.
  private func colorSplash(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let range: Double = setting(settings, "range", 15)
    let softness: Double = setting(settings, "softness", 10)
    let color: [Double] = tap(px, py)
    let key: [Double] = settingColor(settings, "color", 0xFFE0_242C)
    let pixel = splashHue(color)
    let picked = splashHue(key)
    var turn: Double = abs(pixel.degrees - picked.degrees)
    if turn > 180 { turn = 360 - turn }
    let fadeWidth: Double = max(softness, 0.01)
    let edge: Double = clamp((range + fadeWidth - turn) / fadeWidth)
    let soft: Double = edge * edge * (3 - 2 * edge)
    let keep: Double = soft * splashColorful(pixel.chroma) * splashColorful(picked.chroma)
    let grey: Double = luma(color)
    let splash: [Double] = mix([grey, grey, grey], color, keep)
    return mix(color, splash, intensity)
  }

  /// The cyberpunk look at style 0 and the vaporwave look at style 1: the
  /// grade, the tint ramp and the glow, with the glow's turning taps.
  private func stylizedLook(
    _ px: Double, _ py: Double, style: Double, intensity: Double
  ) -> [Double] {
    func pick(_ a: Double, _ b: Double) -> Double { a + (b - a) * style }
    func pick3(_ a: [Double], _ b: [Double]) -> [Double] { mix(a, b, style) }
    func lookLuma(_ c: [Double]) -> Double { 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2] }
    let base: [Double] = tap(px, py)
    let black: Double = pick(0.07, 0)
    let white: Double = pick(0.95, 1)
    let contrast: Double = pick(0.6, -0.4)
    let x: [Double] = base.map { (c: Double) -> Double in
      let v: Double = clamp((c - black) / (white - black))
      return clamp(v + (v * v * (3 - 2 * v) - v) * contrast)
    }
    let y: Double = lookLuma(x)
    let low: [Double] = mix(
      pick3([0, 0.65, 0.9], [0.55, 0.35, 0.95]), pick3([0.4, 0.3, 1], [1, 0.5, 0.8]),
      smoothstep(pick(0.2, 0.1), pick(0.5, 0.4), y))
    let tint: [Double] = mix(
      low, pick3([1, 0.2, 0.7], [0.35, 0.95, 0.95]), smoothstep(0.5, 0.85, y))
    let tinted: Double = smoothstep(0, 0.08, y) * (1 - 0.5 * smoothstep(0.85, 1, y))
    let tintLuma: Double = lookLuma(tint)
    let keep: Double = pick(0.8, 0.55)
    let amount: Double = pick(0.5, 0.65) * tinted
    let saturation: Double = pick(1.35, 0.85)
    let floor: [Double] = pick3([0, 0, 0.015], [0.17, 0.11, 0.25])
    let ceiling: [Double] = pick3([1, 1, 1], [0.94, 0.96, 0.98])
    var graded = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let toned: Double = y + (x[k] - y) * keep + (tint[k] - tintLuma) * amount
      let vivid: Double = clamp(y + (toned - y) * saturation)
      graded[k] = floor[k] + (ceiling[k] - floor[k]) * vivid
    }
    let s = Double(min(width, height))
    let radius: Double = pick(0.035, 0.06) * s
    let threshold: Double = pick(0.75, 0.55)
    let angle: Double = 6.2831853 * noise(px, py)
    var dx: Double = cos(angle)
    var dy: Double = sin(angle)
    var sum = [Double](repeating: 0, count: 3)
    for i in 0..<32 {
      let t: Double = (Double(i) + 0.5) / 32
      let reach: Double = radius * t.squareRoot()
      let c: [Double] = tap(px + dx * reach, py + dy * reach)
      let weight: Double = smoothstep(threshold, 1, lookLuma(c)) * (1 - t)
      for k in 0..<3 { sum[k] += c[k] * weight }
      (dx, dy) = (dx * -0.7373688 - dy * 0.6754903, dx * 0.6754903 + dy * -0.7373688)
    }
    let light: [Double] = sum.map { $0 / 16 }
    let glowTint: [Double] = pick3([1, 0.3, 0.85], [0.92, 0.88, 1])
    let scale: Double = lookLuma(light) / lookLuma(glowTint)
    let strength: Double = pick(0.75, 0.45)
    var look = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let glow: Double = clamp((light[k] + (glowTint[k] * scale - light[k]) * 0.5) * strength)
      look[k] = 1 - (1 - graded[k]) * (1 - glow)
    }
    return mix(base, look, intensity)
  }

  /// The rainbow cycle: each colour's colour part, in linear light, turned
  /// round the axis of the luminance weights by `angle`, pulled towards the
  /// grey of its luminance until it fits.
  private func rainbowCycle(
    _ px: Double, _ py: Double, intensity: Double, angle: Double
  ) -> [Double] {
    func linear(_ c: Double) -> Double {
      c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
    }
    func srgb(_ c: Double) -> Double {
      c <= 0.0031308 ? 12.92 * c : 1.055 * pow(c, 1.0 / 2.4) - 0.055
    }
    func room(_ y: Double, _ d: Double) -> Double {
      d > 0 ? (1 - y) / d : (d < 0 ? y / -d : 1)
    }
    let weights: [Double] = [0.2126, 0.7152, 0.0722]
    let c: [Double] = tap(px, py).map(linear)
    let y: Double = weights[0] * c[0] + weights[1] * c[1] + weights[2] * c[2]
    let d: [Double] = c.map { $0 - y }
    let length: Double = (weights[0] * weights[0] + weights[1] * weights[1]
      + weights[2] * weights[2]).squareRoot()
    let a: [Double] = weights.map { $0 / length }
    let across: [Double] = [
      a[1] * d[2] - a[2] * d[1], a[2] * d[0] - a[0] * d[2], a[0] * d[1] - a[1] * d[0],
    ]
    var turned = [Double](repeating: 0, count: 3)
    for k in 0..<3 { turned[k] = d[k] * cos(angle) + across[k] * sin(angle) }
    let fit: Double = min(1, min(room(y, turned[0]), min(room(y, turned[1]), room(y, turned[2]))))
    let cycled: [Double] = turned.map { clamp(y + $0 * fit) }
    return mix(c, cycled, intensity).map(srgb)
  }

  /// A colour's hue, in degrees from red, and how far it is from grey.
  private func splashHue(_ c: [Double]) -> (degrees: Double, chroma: Double) {
    let a: Double = c[0] - 0.5 * (c[1] + c[2])
    let b: Double = 0.8660254 * (c[1] - c[2])
    let chroma: Double = (a * a + b * b).squareRoot()
    return (atan2(b, a) * 180 / Double.pi, chroma)
  }

  private func splashColorful(_ chroma: Double) -> Double {
    smoothstep(0.04, 0.12, chroma)
  }

  /// Dave Hoskins' "hash without sine", one value from a 2D point, with 3.33
  /// in place of its 33.33.
  private func hash1(_ qx: Double, _ qy: Double) -> Double {
    let rx: Double = fract(qx * 0.1031)
    let ry: Double = fract(qy * 0.1031)
    let rz: Double = fract(qx * 0.1031)
    let dx: Double = rx * (ry + 3.33)
    let dy: Double = ry * (rz + 3.33)
    let dz: Double = rz * (rx + 3.33)
    let d: Double = dx + dy + dz
    let x: Double = rx + d
    let y: Double = ry + d
    let z: Double = rz + d
    return fract((x + y) * z)
  }

  /// The same hash, two values from a 2D point.
  private func hash2(_ qx: Double, _ qy: Double) -> (Double, Double) {
    let rx: Double = fract(qx * 0.1031)
    let ry: Double = fract(qy * 0.1030)
    let rz: Double = fract(qx * 0.0973)
    let dx: Double = rx * (ry + 3.33)
    let dy: Double = ry * (rz + 3.33)
    let dz: Double = rz * (rx + 3.33)
    let d: Double = dx + dy + dz
    let x: Double = rx + d
    let y: Double = ry + d
    let z: Double = rz + d
    return (fract((x + y) * z), fract((x + z) * y))
  }

  /// Value noise: `hash1` on the grid, blended smoothly between its points.
  private func valueNoise(_ qx: Double, _ qy: Double) -> Double {
    let ix: Double = qx.rounded(.down)
    let iy: Double = qy.rounded(.down)
    let ux: Double = qx - ix
    let uy: Double = qy - iy
    let fx: Double = ux * ux * (3 - 2 * ux)
    let fy: Double = uy * uy * (3 - 2 * uy)
    let a: Double = hash1(ix, iy)
    let b: Double = hash1(ix + 1, iy)
    let c: Double = hash1(ix, iy + 1)
    let d: Double = hash1(ix + 1, iy + 1)
    let bottom: Double = a + (b - a) * fx
    let top: Double = c + (d - c) * fx
    return bottom + (top - bottom) * fy
  }

  /// `style` is 0 for watercolour, 1 for oil paint.
  private func paint(
    _ px: Double, _ py: Double, intensity: Double, style: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 360 * setting(settings, "size", 1))
    var sums = [[Double]](repeating: [0, 0, 0], count: 4)
    var lumas = [Double](repeating: 0, count: 4)
    var squares = [Double](repeating: 0, count: 4)
    for j in -3...3 {
      for i in -3...3 {
        let c: [Double] = tap(px + Double(i) * e, py + Double(j) * e)
        let l: Double = luma(c)
        let quadrants: [Bool] = [
          i <= 0 && j <= 0, i >= 0 && j <= 0, i <= 0 && j >= 0, i >= 0 && j >= 0,
        ]
        for q in 0..<4 where quadrants[q] {
          for k in 0..<3 { sums[q][k] += c[k] }
          lumas[q] += l
          squares[q] += l * l
        }
      }
    }
    let exponent: Double = 3 + 5 * style
    var mean = [Double](repeating: 0, count: 4)
    var weights = [Double](repeating: 0, count: 4)
    for q in 0..<4 {
      mean[q] = lumas[q] / 16
      let variance: Double = max(squares[q] / 16 - mean[q] * mean[q], 0)
      weights[q] = 1 / (1 + pow(variance.squareRoot() * 40, exponent))
    }
    let total: Double = weights[0] + weights[1] + weights[2] + weights[3]
    var painted = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      var weighted: Double = 0
      for q in 0..<4 { weighted += sums[q][k] * weights[q] }
      painted[k] = weighted / (16 * total)
    }
    let lo: Double = mean.min()!
    let hi: Double = mean.max()!
    let pool: Double = smoothstep(0.06, 0.25, hi - lo)
    let blot: Double = valueNoise(px / (0.12 * s), py / (0.12 * s))
    let paper: Double = 0.93 + 0.07 * valueNoise(px / e, py / e)
    let slopeX: Double = mean[1] + mean[3] - mean[0] - mean[2]
    let slopeY: Double = mean[2] + mean[3] - mean[0] - mean[1]
    let relief: Double = 1 + 0.8 * (slopeY - slopeX) * 0.70710678
    let bristleX: Double = (0.8 * px + 0.6 * py) / e
    let bristleY: Double = (0.8 * py - 0.6 * px) / (6 * e)
    let bristle: Double = valueNoise(bristleX, bristleY)
    let light: Double = min(max(relief * (0.96 + 0.08 * bristle), 0.85), 1.15)
    let l: Double = luma(painted)
    let color: [Double] = tap(px, py)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let pigment: Double = clamp(l + (painted[k] - l) * 1.15)
      let thinned: Double = 1 - (1 - pigment) * (0.8 + 0.15 * blot)
      let wash: Double = thinned * (1 - 0.12 * pool) * paper
      let oil: Double = clamp((l + (painted[k] - l) * 1.3) * light)
      let art: Double = wash + (oil - wash) * style
      out[k] = color[k] + (art - color[k]) * intensity
    }
    return out
  }

  /// How much of a pixel the pencil sketch's lines across `n` cover, `g`
  /// apart and `w` wide.
  private func hatch(
    _ px: Double, _ py: Double, nx: Double, ny: Double, g: Double, w: Double
  ) -> Double {
    let along: Double = (py * nx - px * ny) / g
    let wave: Double = 0.12 * sin(6.2831853 * fract(along * 0.07))
    let across: Double = (px * nx + py * ny) / g + wave
    let d: Double = abs(fract(across) - 0.5) * g
    return clamp(0.5 * w - d + 0.5)
  }

  private func pencilSketch(_ px: Double, _ py: Double, intensity: Double, settings: [String: Any])
    -> [Double]
  {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let color: [Double] = tap(px, py)
    let tl: Double = luma(tap(px - e, py + e))
    let tc: Double = luma(tap(px, py + e))
    let tr: Double = luma(tap(px + e, py + e))
    let ml: Double = luma(tap(px - e, py))
    let mr: Double = luma(tap(px + e, py))
    let bl: Double = luma(tap(px - e, py - e))
    let bc: Double = luma(tap(px, py - e))
    let br: Double = luma(tap(px + e, py - e))
    let gx: Double = tr + 2 * mr + br - tl - 2 * ml - bl
    let gy: Double = tl + 2 * tc + tr - bl - 2 * bc - br
    let outline: Double = smoothstep(0.2, 0.7, hypot(gx, gy))
    let around: Double = tl + tc + tr + ml + mr + bl + bc + br
    let l: Double = (luma(color) + around) / 9
    let g: Double = max(3, s / 160 / setting(settings, "density", 1))
    let w: Double = max(1, s / 900)
    let a: Double =
      hatch(px, py, nx: 0.70710678, ny: 0.70710678, g: g, w: w) * (1 - smoothstep(0.62, 0.82, l))
    let b: Double =
      hatch(px, py, nx: 0.70710678, ny: -0.70710678, g: g, w: w) * (1 - smoothstep(0.35, 0.55, l))
    let c: Double =
      hatch(px, py, nx: 0.25881905, ny: 0.96592583, g: g, w: w) * (1 - smoothstep(0.12, 0.3, l))
    let shade: Double = 1 - (1 - a) * (1 - b) * (1 - c)
    let tooth: Double = noise((px / e).rounded(.down), (py / e).rounded(.down))
    let lead: Double = 1 - 0.7 * shade * (0.8 + 0.2 * tooth)
    let mark: Double = 1 - lead * (1 - min(0.85 * outline * setting(settings, "outline", 1), 1))
    let paper: [Double] = [0.97, 0.95, 0.91]
    let graphite: [Double] = [0.2, 0.2, 0.22]
    var sketch = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let sheet: Double = paper[k] * (0.97 + 0.03 * tooth)
      sketch[k] = sheet + (graphite[k] - sheet) * mark
    }
    return mix(color, sketch, intensity)
  }

  /// How the brightness changes across a point, from taps `d` pixels to each
  /// side.
  private func slope(_ px: Double, _ py: Double, _ d: Double) -> (Double, Double) {
    let x: Double = luma(tap(px + d, py)) - luma(tap(px - d, py))
    let y: Double = luma(tap(px, py + d)) - luma(tap(px, py - d))
    return (x, y)
  }

  private func neonEdges(_ px: Double, _ py: Double, intensity: Double, settings: [String: Any])
    -> [Double]
  {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540) * setting(settings, "width", 1)
    let single: Bool = setting(settings, "single", 0) == 1
    let one: [Double] = settingColor(settings, "color", 0xFF00_E5FF)
    let color: [Double] = tap(px, py)
    let near: (Double, Double) = slope(px, py, e)
    let mid: (Double, Double) = slope(px, py, 3 * e)
    let far: (Double, Double) = slope(px, py, 7 * e)
    let core: Double = smoothstep(0.08, 0.35, hypot(near.0, near.1))
    let midGlow: Double = smoothstep(0.08, 0.45, hypot(mid.0, mid.1))
    let farGlow: Double = smoothstep(0.08, 0.55, hypot(far.0, far.1))
    let glow: Double = 0.9 * core + 0.4 * midGlow + 0.2 * farGlow
    let dx: Double = near.0 + mid.0 + far.0
    let dy: Double = near.1 + mid.1 + far.1
    let size: Double = hypot(dx, dy)
    let hue: Double = (size > 0.0001 ? atan2(dy, dx) : 0) / 6.2831853 + 0.5
    let lo: Double = color.min()!
    let hi: Double = color.max()!
    let own: Double = smoothstep(0.08, 0.25, hi - lo)
    let offsets: [Double] = [0, 0.6666667, 0.3333333]
    var neon = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let turning: Double = clamp(abs(fract(hue + offsets[k]) * 6 - 3) - 1)
      let picture: Double = (color[k] - lo) / max(hi - lo, 0.001)
      let tint: Double = single ? one[k] : turning + (picture - turning) * own
      neon[k] = clamp(tint * glow + 0.6 * core * core)
    }
    return mix(color, neon, intensity)
  }

  private func stainedGlass(_ px: Double, _ py: Double, intensity: Double, settings: [String: Any])
    -> [Double]
  {
    let s = Double(min(width, height))
    let g: Double = max(8, s / 16 * setting(settings, "size", 1))
    let cellX: Double = (px / g).rounded(.down)
    let cellY: Double = (py / g).rounded(.down)
    let inX: Double = px / g - cellX
    let inY: Double = py / g - cellY
    var best: (Double, Double) = (0, 0)
    var toBest: (Double, Double) = (0, 0)
    var nearest: Double = 8
    for j in -1...1 {
      for i in -1...1 {
        let (hx, hy): (Double, Double) = hash2(cellX + Double(i), cellY + Double(j))
        let rx: Double = Double(i) + 0.1 + 0.8 * hx - inX
        let ry: Double = Double(j) + 0.1 + 0.8 * hy - inY
        let d: Double = rx * rx + ry * ry
        if d < nearest {
          nearest = d
          toBest = (rx, ry)
          best = (Double(i), Double(j))
        }
      }
    }
    var border: Double = 8
    for j in -1...1 {
      for i in -1...1 {
        let ox: Double = best.0 + Double(i)
        let oy: Double = best.1 + Double(j)
        let (hx, hy): (Double, Double) = hash2(cellX + ox, cellY + oy)
        let rx: Double = ox + 0.1 + 0.8 * hx - inX
        let ry: Double = oy + 0.1 + 0.8 * hy - inY
        let bx: Double = rx - toBest.0
        let by: Double = ry - toBest.1
        let length: Double = hypot(bx, by)
        if bx * bx + by * by > 0.00001 {
          let along: Double = 0.5 * ((toBest.0 + rx) * bx + (toBest.1 + ry) * by) / length
          border = min(border, along)
        }
      }
    }
    let color: [Double] = tap(px, py)
    let pane: [Double] = tap(px + toBest.0 * g, py + toBest.1 * g)
    let tint: Double = 0.9 + 0.2 * hash2(cellX + best.0 + 17, cellY + best.1 + 17).0
    let shine: Double = 1.15 - 0.35 * nearest.squareRoot()
    let lead: Double = max(1, s / 400) * setting(settings, "outline", 1)
    let edge: Double = 1 - smoothstep(lead - 0.75, lead + 0.75, border * g)
    let l: Double = luma(pane)
    let leadColor: [Double] = [0.06, 0.06, 0.07]
    var window = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let glass: Double = clamp((l + (pane[k] - l) * 1.4) * tint * shine)
      window[k] = glass + (leadColor[k] - glass) * edge
    }
    return mix(color, window, intensity)
  }

  /// The ASCII effect, reading the glyph atlas `glyphs` as the kernel reads
  /// it: red values row by row from the top, `glyphsWidth` wide.
  private func ascii(
    _ px: Double, _ py: Double, intensity: Double, glyphs: [Double], glyphsWidth: Int,
    settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let c: Double = max(8, s / 60 * setting(settings, "size", 1))
    let single: Bool = setting(settings, "single", 0) == 1
    let one: [Double] = settingColor(settings, "color", 0xFF33_FF66)
    let cellX: Double = (px / c).rounded(.down)
    let cellY: Double = (py / c).rounded(.down)
    let middleX: Double = (cellX + 0.5) * c
    let middleY: Double = (cellY + 0.5) * c
    var ink = [Double](repeating: 0, count: 3)
    for (dx, dy) in [(-0.25, -0.25), (0.25, -0.25), (-0.25, 0.25), (0.25, 0.25)] {
      let corner: [Double] = tap(middleX + dx * c, middleY + dy * c)
      for k in 0..<3 { ink[k] += 0.25 * corner[k] }
    }
    let level: Double = min((luma(ink) * 10).rounded(.down), 9)
    let inX: Double = px / c - cellX
    let inY: Double = py / c - cellY
    let texelX: Double = min(max(inX * 24, 0.5), 23.5)
    let texelY: Double = min(max((1 - inY) * 24, 0.5), 23.5)
    let glyphsHeight: Int = glyphs.count / glyphsWidth
    let ax: Double = level * 24 + texelX - 0.5
    let ay: Double = texelY - 0.5
    let x0 = Int(ax)
    let y0 = Int(ay)
    let x1: Int = min(x0 + 1, glyphsWidth - 1)
    let y1: Int = min(y0 + 1, glyphsHeight - 1)
    let fx: Double = ax - Double(x0)
    let fy: Double = ay - Double(y0)
    let top: Double = glyphs[y0 * glyphsWidth + x0] * (1 - fx) + glyphs[y0 * glyphsWidth + x1] * fx
    let bottom: Double =
      glyphs[y1 * glyphsWidth + x0] * (1 - fx) + glyphs[y1 * glyphsWidth + x1] * fx
    let glyph: Double = top + (bottom - top) * fy
    let hi: Double = ink.max()!
    var drawn = [Double](repeating: 0, count: 3)
    for k in 0..<3 { drawn[k] = (single ? one[k] : clamp(ink[k] / max(hi, 0.25))) * glyph }
    return mix(tap(px, py), drawn, intensity)
  }

  /// The thermal camera's warmth of a colour.
  private func warmth(_ c: [Double]) -> Double {
    let redness: Double = max(c[0] - 0.5 * (c[1] + c[2]), 0)
    return 0.3 * luma(c) + 1.6 * redness
  }

  /// The thermal camera's ironbow palette, one stretch after another.
  private func ironbow(_ t: Double) -> [Double] {
    let stretches: [(Double, Double, [Double])] = [
      (0.25, 0.25, [0.85, 0.1, 0.25]),
      (0.5, 0.2, [1, 0.5, 0]),
      (0.7, 0.15, [1, 0.85, 0.1]),
      (0.85, 0.15, [1, 1, 0.9]),
    ]
    var color: [Double] = mix([0, 0, 0.12], [0.35, 0, 0.55], clamp(t / 0.25))
    for (start, length, to) in stretches {
      color = mix(color, to, clamp((t - start) / length))
    }
    return color
  }

  private func thermal(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 270)
    let color: [Double] = tap(px, py)
    let sides: Double =
      warmth(tap(px + e, py)) + warmth(tap(px - e, py)) + warmth(tap(px, py + e))
      + warmth(tap(px, py - e))
    let heat: Double = (2 * warmth(color) + sides) / 6
    let shift: Double = 0.6 * (setting(settings, "sensitivity", 0.5) - 0.5)
    return mix(color, ironbow(smoothstep(0.1 - shift, 0.75 - shift, heat)), intensity)
  }

  private func nightVision(
    _ px: Double, _ py: Double, intensity: Double, noiseFrame: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let color: [Double] = tap(px, py)
    let level: Double = clamp(1.1 * pow(max(luma(color), 0), 0.75))
    let grainX: Double = (px / e).rounded(.down) + noiseFrame * 37
    let grainY: Double = (py / e).rounded(.down) + noiseFrame * 17
    let grain: Double = noise(grainX, grainY) - 0.5
    let scan: Double = 0.94 + 0.06 * (fract(py / (2 * e)) >= 0.5 ? 1 : 0)
    let corner: Double = hypot(px / Double(width) - 0.5, py / Double(height) - 0.5)
    let tube: Double = 1 - 0.65 * smoothstep(0.35, 0.75, corner)
    let glow: Double = clamp((level + 0.12 * setting(settings, "grain", 1) * grain) * scan * tube)
    // The phosphor's colour, and how far it lifts towards white as it glows:
    // as far off the default's lift as the colour is off the default.
    let base: [Double] = settingColor(settings, "color", 0xFF1A_FF26)
    let defaultBase: [Double] = rgb(0xFF1A_FF26)
    let defaultLift: [Double] = [0.5, 0, 0.4]
    let floor: [Double] = [0, 0.03, 0.01]
    let phosphor: [Double] = (0..<3).map { k -> Double in
      let lift: Double = defaultLift[k] + 0.5 * (defaultBase[k] - base[k])
      return clamp((base[k] + lift * glow) * glow + floor[k])
    }
    return mix(color, phosphor, intensity)
  }

  private func xRay(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let color: [Double] = tap(px, py)
    let tl: Double = luma(tap(px - e, py + e))
    let tc: Double = luma(tap(px, py + e))
    let tr: Double = luma(tap(px + e, py + e))
    let ml: Double = luma(tap(px - e, py))
    let mr: Double = luma(tap(px + e, py))
    let bl: Double = luma(tap(px - e, py - e))
    let bc: Double = luma(tap(px, py - e))
    let br: Double = luma(tap(px + e, py - e))
    let gx: Double = tr + 2 * mr + br - tl - 2 * ml - bl
    let gy: Double = tl + 2 * tc + tr - bl - 2 * bc - br
    let bone: Double = smoothstep(0.1, 0.6, hypot(gx, gy))
    let darkness: Double = max(1 - luma(color), 0)
    let density: Double = clamp(1.1 * pow(darkness, 1.6) + 0.5 * bone)
    let film: [Double] = mix([0, 0.02, 0.06], settingColor(settings, "color", 0xFFC7_E6FF), density)
    return mix(color, film, intensity)
  }

  /// The hologram's shader, for the frame at `clock`, as
  /// `Hologram.clock(effectTimeUs:loopUs:flicker:)` gives it.
  private func hologram(
    _ px: Double, _ py: Double, intensity: Double, clock: [Double], settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let beam: [Double] = settingColor(settings, "color", 0xFF40_D0FF)
    let d: Double = (py / Double(height) - clock[1]) / 0.035
    let band: Double = clock[2] * exp(-d * d)
    let qx: Double = px + (clock[4] + 0.02 * band) * s
    let f: Double = 2 * e * setting(settings, "fringe", 1)
    let g: Double = 4 * e
    let bright: [Double] = [luma(tap(qx + f, py)), luma(tap(qx, py)), luma(tap(qx - f, py))]
    let gx: Double = luma(tap(qx + g, py)) - luma(tap(qx - g, py))
    let gy: Double = luma(tap(qx, py + g)) - luma(tap(qx, py - g))
    let edge: Double = smoothstep(0.04, 0.4, hypot(gx, gy))
    let lines: Double = 0.5 + 0.5 * cos(6.2831853 * (py / (3 * e) + clock[0]))
    let scan: Double = 1 - min(0.4 * setting(settings, "scanlines", 1), 0.8) * lines
    let stripes: Double = 1 + clock[5] * sin(6.2831853 * (py / (8 * e) + clock[6]))
    let glow: [Double] = mix(beam, [1, 1, 1], 0.5)
    let floor: [Double] = [0.01, 0.03, 0.06]
    let holo: [Double] = (0..<3).map { k -> Double in
      let level: Double = pow(clamp(bright[k]), 0.8)
      let light: Double = beam[k] * (0.1 + level) + glow[k] * 0.5 * edge
      return clamp(floor[k] + light * scan * stripes * clock[3] * (1 + 0.25 * band))
    }
    return mix(tap(px, py), holo, intensity)
  }

  /// The emboss's shader.
  private func emboss(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let r: Double = 2 * max(1, s / 540)
    let depth: Double = setting(settings, "depth", 1)
    let color: [Double] = tap(px, py)
    let tl: Double = luma(tap(px - r, py + r))
    let tc: Double = luma(tap(px, py + r))
    let tr: Double = luma(tap(px + r, py + r))
    let ml: Double = luma(tap(px - r, py))
    let mr: Double = luma(tap(px + r, py))
    let bl: Double = luma(tap(px - r, py - r))
    let bc: Double = luma(tap(px, py - r))
    let br: Double = luma(tap(px + r, py - r))
    let gx: Double = tr + 2 * mr + br - tl - 2 * ml - bl
    let gy: Double = tl + 2 * tc + tr - bl - 2 * bc - br
    let sum: Double = luma(color) + tl + tc + tr + ml + mr + bl + bc + br
    let level: Double = sum / 9
    let nx: Double = -0.5 * depth * gx
    let ny: Double = -0.5 * depth * gy
    let norm: Double = sqrt(nx * nx + ny * ny + 1)
    let facing: Double = 0.57735027 * (-nx + ny + 1) / norm
    let lit: Double = max(facing, 0) / 0.57735027
    let halfway: Double = (-0.32505758 * nx + 0.32505758 * ny + 0.88807383) / norm
    let shine: Double = pow(max(halfway, 0), 16)
    let diagonal: Double = (0.5 - px / Double(width)) + (py / Double(height) - 0.5)
    let tone: Double = (0.8 + 0.3 * level) * (1 + 0.14 * diagonal)
    let shade: Double = 0.1 + 0.9 * lit
    let plate: [Double] = [0.56, 0.58, 0.61].map { (metal: Double) -> Double in
      clamp(metal * tone * shade + 0.6 * shine)
    }
    return mix(color, plate, intensity)
  }

  /// What `effect` draws over the frame at its start, as red, green and blue
  /// for each pixel, bottom row first, as ``eachPixel`` lays them out.
  private func drawn(_ effect: ShaderVideoEffect) -> [Double] {
    let output = effect.render(frame, history: [], timeUs: 0, effectTimeUs: 0)
    var pixels = [Float](repeating: 0, count: width * height * 4)
    pixels.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: frame.extent, format: .RGBAf, colorSpace: nil)
    }
    var out = [Double](repeating: 0, count: rgb.count)
    for y in 0..<height {
      for x in 0..<width {
        for k in 0..<3 {
          out[(y * width + x) * 3 + k] = Double(pixels[((height - 1 - y) * width + x) * 4 + k])
        }
      }
    }
    return out
  }

  /// The blueprint's shader.
  private func blueprint(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1, s / 540)
    let sensitivity: Double = setting(settings, "sensitivity", 0.5)
    let density: Double = setting(settings, "density", 1)
    let color: [Double] = tap(px, py)
    let tl: Double = luma(tap(px - e, py + e))
    let tc: Double = luma(tap(px, py + e))
    let tr: Double = luma(tap(px + e, py + e))
    let ml: Double = luma(tap(px - e, py))
    let mr: Double = luma(tap(px + e, py))
    let bl: Double = luma(tap(px - e, py - e))
    let bc: Double = luma(tap(px, py - e))
    let br: Double = luma(tap(px + e, py - e))
    let gx: Double = tr + 2 * mr + br - tl - 2 * ml - bl
    let gy: Double = tl + 2 * tc + tr - bl - 2 * bc - br
    let edge: Double = hypot(gx, gy)
    let lo: Double = 0.5 - 0.4 * sensitivity
    let ink: Double = smoothstep(lo, lo + 0.2, edge)
    let white: Double = smoothstep(lo + 0.2, lo + 0.8, edge)
    let around: Double = tl + tc + tr + ml + mr + bl + bc + br
    let tone: Double = (luma(color) + around) / 9
    let qx: Double = px - 0.5 * Double(width)
    let qy: Double = py - 0.5 * Double(height)
    let g: Double = max(6, s / 24 / density)
    let w: Double = max(1, s / 1080)
    let minor: Double = max(rule(qx, g, w), rule(qy, g, w))
    let major: Double = max(rule(qx, 5 * g, w), rule(qy, 5 * g, w))
    let grid: Double = max(0.12 * minor, 0.3 * major)
    let fibre: Double = noise((px / e).rounded(.down), (py / e).rounded(.down))
    let cloud: Double = mottle(qx / (0.25 * s), qy / (0.25 * s))
    let cx: Double = qx / s
    let cy: Double = qy / s
    let sheen: Double = 0.86 + 0.12 * cloud + 0.06 * fibre + 0.16 * tone
    let shade: Double = sheen * max(0, 1 - 0.15 * (cx * cx + cy * cy))
    let paper: [Double] = [0.04, 0.2, 0.38]
    let gridLine: [Double] = [0.66, 0.86, 0.98]
    let cyan: [Double] = [0.62, 0.87, 0.98]
    let chalkWhite: [Double] = [0.97, 0.99, 1.0]
    let amount: Double = ink * (0.85 + 0.15 * fibre)
    var drawn = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let sheet: Double = paper[k] * shade
      let board: Double = sheet + (gridLine[k] - sheet) * grid
      let chalk: Double = cyan[k] + (chalkWhite[k] - cyan[k]) * white
      drawn[k] = board + (chalk - board) * amount
    }
    return mix(color, drawn, intensity)
  }

  /// How much of the pixel at `x` the blueprint's grid lines `g` apart and
  /// `w` wide cover, one of them at 0.
  private func rule(_ x: Double, _ g: Double, _ w: Double) -> Double {
    let d: Double = abs(fract(x / g + 0.5) - 0.5) * g
    return clamp(0.5 * w - d + 0.5)
  }

  /// The blueprint paper's smooth noise: the grain of the four cells around a
  /// point, blended.
  private func mottle(_ x: Double, _ y: Double) -> Double {
    let ix: Double = x.rounded(.down)
    let iy: Double = y.rounded(.down)
    let tx: Double = x - ix
    let ty: Double = y - iy
    let fx: Double = tx * tx * (3 - 2 * tx)
    let fy: Double = ty * ty * (3 - 2 * ty)
    let a: Double = noise(ix, iy)
    let b: Double = noise(ix + 1, iy)
    let c: Double = noise(ix, iy + 1)
    let d: Double = noise(ix + 1, iy + 1)
    let bottom: Double = a + (b - a) * fx
    let top: Double = c + (d - c) * fx
    return bottom + (top - bottom) * fy
  }

  /// Pop art's colour for copy `i` among `a`, `b`, `c` and `d`.
  private func pick(
    _ i: Double, _ a: [Double], _ b: [Double], _ c: [Double], _ d: [Double]
  ) -> [Double] {
    let first: [Double] = mix(a, b, i >= 0.5 ? 1 : 0)
    let second: [Double] = mix(c, d, i >= 2.5 ? 1 : 0)
    return mix(first, second, i >= 1.5 ? 1 : 0)
  }

  private func popArt(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let n: Double = setting(settings, "grid", 2)
    let tileX: Double = Double(width) / n
    let tileY: Double = Double(height) / n
    let qx: Double = min((px / tileX).rounded(.down), n - 1)
    let qy: Double = min((py / tileY).rounded(.down), n - 1)
    let grid: Double = intensity >= 0.0001 ? 1 : 0
    let lx: Double = px + ((px - tileX * qx) * n - px) * grid
    let ly: Double = py + ((py - tileY * qy) * n - py) * grid
    let copy: [Double] = tap(lx, ly)
    let l: Double = luma(copy)
    let level: Double = smoothstep(0.28, 0.32, l) + smoothstep(0.58, 0.62, l)
    let sum: Double = qx + 2 * qy
    let i: Double = sum - 4 * (sum / 4).rounded(.down)
    let dark: [Double] = pick(i, [0.1, 0.1, 0.35], [0.3, 0.05, 0.4], [0.55, 0, 0.1], [0, 0.25, 0.3])
    let mid: [Double] = pick(i, [1, 0.2, 0.6], [1, 0.5, 0.1], [0.45, 0.85, 0.2], [1, 0.85, 0])
    let light: [Double] = pick(i, [1, 0.9, 0.2], [0.3, 0.9, 1], [1, 0.75, 0.85], [0.8, 0.7, 1])
    let print: [Double] = mix(mix(dark, mid, clamp(level)), light, clamp(level - 1))
    return mix(copy, print, intensity)
  }

  /// The mean colour of four taps inside the square cell `c` pixels wide
  /// that holds a point, as the bricks and the cross stitches read it.
  private func cellColor(_ px: Double, _ py: Double, c: Double) -> [Double] {
    let middleX: Double = ((px / c).rounded(.down) + 0.5) * c
    let middleY: Double = ((py / c).rounded(.down) + 0.5) * c
    var ink = [Double](repeating: 0, count: 3)
    for (dx, dy) in [(-0.25, -0.25), (0.25, -0.25), (-0.25, 0.25), (0.25, 0.25)] {
      let corner: [Double] = tap(middleX + dx * c, middleY + dy * c)
      for k in 0..<3 { ink[k] += 0.25 * corner[k] }
    }
    return ink
  }

  /// `color` a little more colourful, cut to `steps` + 1 levels a channel.
  private func quantize(_ color: [Double], boost: Double, steps: Double) -> [Double] {
    let l: Double = luma(color)
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let vivid: Double = clamp(l + (color[k] - l) * boost)
      out[k] = (vivid * steps + 0.5).rounded(.down) / steps
    }
    return out
  }

  private func bricks(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let c: Double = max(6, s / 28 * setting(settings, "size", 1))
    let brick: [Double] = quantize(cellColor(px, py, c: c), boost: 1.2, steps: 4)
    let dx: Double = px / c - (px / c).rounded(.down) - 0.5
    let dy: Double = py / c - (py / c).rounded(.down) - 0.5
    let aa: Double = 1 / c
    let edge: Double = 0.5 - max(abs(dx), abs(dy))
    let seam: Double = smoothstep(0, 1.5 * aa, edge)
    let outward: (Double, Double) = abs(dx) > abs(dy) ? (sign(dx), 0) : (0, sign(dy))
    let facing: Double = (outward.1 - outward.0) * 0.70710678
    let bevel: Double = 1 + 0.3 * (1 - clamp(edge / 0.08)) * facing
    let r: Double = hypot(dx, dy)
    let stud: Double = 1 - smoothstep(0.3 - aa, 0.3 + aa, r)
    let shadow: Double = 1 - smoothstep(0.3 - aa, 0.3 + aa, hypot(dx - 0.05, dy + 0.05))
    let toward: Double = (dy - dx) / max(r, 0.0001) * 0.70710678
    let rim: Double = 1.08 + 0.35 * smoothstep(0.22, 0.3, r) * toward
    let flat: Double = bevel * (1 - 0.25 * shadow)
    let shade: Double = flat + (rim - flat) * stud
    var out = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let lit: Double = brick[k] * shade + 0.12 * max(shade - 1, 0)
      out[k] = clamp(lit * (0.35 + 0.65 * seam))
    }
    return mix(tap(px, py), out, intensity)
  }

  private func crossStitch(_ px: Double, _ py: Double, intensity: Double, settings: [String: Any])
    -> [Double]
  {
    let s = Double(min(width, height))
    let c: Double = max(6, s / 36 * setting(settings, "size", 1))
    let floss: [Double] = quantize(cellColor(px, py, c: c), boost: 1.15, steps: 6)
    let inX: Double = px / c - (px / c).rounded(.down)
    let inY: Double = py / c - (py / c).rounded(.down)
    let aa: Double = 1 / c
    let w: Double = 0.2
    let under: Double = abs(inX - inY) * 0.70710678
    let over: Double = abs(inX + inY - 1) * 0.70710678
    let ends: Double = max(abs(inX - 0.5), abs(inY - 0.5))
    let inside: Double = 1 - smoothstep(0.47 - aa, 0.47 + aa, ends)
    let underMask: Double = (1 - smoothstep(w - aa, w + aa, under)) * inside
    let overMask: Double = (1 - smoothstep(w - aa, w + aa, over)) * inside
    let underTwist: Double = 0.9 + 0.1 * sin(6.2831853 * fract((inX + inY) * 2.5))
    let overTwist: Double = 0.9 + 0.1 * sin(6.2831853 * fract((inX - inY) * 2.5))
    let underRound: Double = 1 - 0.25 * min(under / w, 1) * min(under / w, 1)
    let overRound: Double = 1 - 0.25 * min(over / w, 1) * min(over / w, 1)
    let beside: Double = max(1 - smoothstep(w, w + 0.08, under), 1 - smoothstep(w, w + 0.08, over))
    let holeX: Double = inX - (inX + 0.5).rounded(.down)
    let holeY: Double = inY - (inY + 0.5).rounded(.down)
    let holes: Double = smoothstep(0.04, 0.09, hypot(holeX, holeY))
    let cloth: [Double] = settingColor(settings, "color", 0xFFF0_EBDB)
    var stitch = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let fabric: Double = cloth[k] * (0.7 + 0.3 * holes) * (1 - 0.25 * beside * inside)
      let lower: Double = floss[k] * underTwist * underRound
      let upper: Double = floss[k] * overTwist * overRound * 1.05
      let withUnder: Double = fabric + (lower - fabric) * underMask
      stitch[k] = clamp(withUnder + (upper - withUnder) * overMask)
    }
    return mix(tap(px, py), stitch, intensity)
  }

  /// The paper cut's picture at a point, softened over its centre and eight
  /// taps on a ring `e` around it.
  private func soft(_ qx: Double, _ qy: Double, e: Double) -> [Double] {
    let d: Double = 0.70710678 * e
    let offsets: [(Double, Double)] = [
      (0, 0), (e, 0), (-e, 0), (0, e), (0, -e), (d, d), (-d, -d), (d, -d), (-d, d),
    ]
    var out = [Double](repeating: 0, count: 3)
    for (dx, dy) in offsets {
      let sample: [Double] = tap(qx + dx, qy + dy)
      for k in 0..<3 { out[k] += sample[k] / 9 }
    }
    return out
  }

  /// Which of the paper cut's four layers a colour lies on, 0 the lowest.
  private func layer(_ c: [Double], _ n: Double) -> Double {
    min((clamp(luma(c)) * n).rounded(.down), n - 1)
  }

  private func paperCut(
    _ px: Double, _ py: Double, intensity: Double, settings: [String: Any]
  ) -> [Double] {
    let s = Double(min(width, height))
    let e: Double = max(1.5, s / 180)
    let n: Double = setting(settings, "layers", 4)
    let depth: Double = setting(settings, "shadow", 1)
    let stepX: Double = -0.70710678 * e * depth
    let stepY: Double = 0.70710678 * e * depth
    let here: [Double] = soft(px, py, e: e)
    let h: Double = layer(here, n)
    let near: Double = layer(soft(px + stepX, py + stepY, e: e), n)
    let far: Double = layer(soft(px + 2 * stepX, py + 2 * stepY, e: e), n)
    let shadow: Double = max(near > h ? 0.7 : 0, far > h ? 0.35 : 0)
    let lit: Double = h > near ? 1 : 0
    let l: Double = luma(here)
    let sheetLuma: Double = 0.16 + 0.72 * h / (n - 1)
    let scale: Double = min(sheetLuma / max(l, 0.05), 1.5)
    let g: Double = max(1, s / 540)
    let fibre: Double = 0.97 + 0.03 * noise((px / g).rounded(.down), (py / g).rounded(.down))
    var paper = [Double](repeating: 0, count: 3)
    for k in 0..<3 {
      let sheet: Double = clamp(sheetLuma + (here[k] - l) * 0.8 * scale)
      paper[k] = clamp(sheet * (1 - 0.4 * shadow) * (1 + 0.12 * lit) * fibre)
    }
    return mix(tap(px, py), paper, intensity)
  }
}

/// Highlights, shadows, vibrance, sharpening, the Color section and the tone
/// curve are drawn with a Metal kernel on iOS and macOS, and with the same
/// shader in GLSL on Android (`AdjustVideoEffect`). This checks every pixel of
/// the kernel against the shader's formulas computed here on the CPU, for the
/// whole frame and for a tile Core Image renders on its own, so a change to
/// the kernel that the formulas here do not share fails, and so does a kernel
/// that reads its textures upside down or samples outside the region it asked
/// for. No test runs the Android copy: a change to it has to be made here as
/// well.
final class AdjustVideoEffectTests: XCTestCase {
  private let width = 90
  private let height = 160

  /// The values the shader draws with, as `AdjustSettings` reads them.
  private struct Values {
    var h = 0.0
    var s = 0.0
    var v = 0.0
    var k = 0.0
    var hue = [Double](repeating: 0, count: 8)
    var saturation = [Double](repeating: 0, count: 8)
    var lightness = [Double](repeating: 0, count: 8)
    /// The master, red, green and blue curves, each from blacks to whites.
    var curves = [[Double]](repeating: [Double](repeating: 0, count: 5), count: 4)
  }

  func testDrawsWhatTheAndroidShaderDraws() {
    // Brightness ramps up the frame for the tone curve, with a
    // checkerboard in the bottom quarter for the sharpening; red runs ahead
    // of green and blue, so skin-like tones and saturated ones both occur.
    var rgb = [Double](repeating: 0, count: width * height * 3)
    for y in 0..<height {
      for x in 0..<width {
        let i = (y * width + x) * 3
        let fx = (Double(x) + 0.5) / Double(width), fy = (Double(y) + 0.5) / Double(height)
        let isLight = (x / 3 + y / 3) % 2 == 0
        let check: Double = y < 40 ? (isLight ? 0.08 : -0.08) : 0
        rgb[i] = min(max(fy + check, 0), 1)
        rgb[i + 1] = fy * (0.4 + 0.6 * fx)
        rgb[i + 2] = fy * fx * fx
      }
    }

    // Params, and the values the shader draws them with: out of range ones
    // are clamped, as on Android.
    let cases: [([String: Any], Values)] = [
      (["highlights": -1.0], Values(h: -1)),
      (["highlights": 1.0, "shadows": -1.0], Values(h: 1, s: -1)),
      (["shadows": 1.0, "vibrance": 1.0], Values(s: 1, v: 1)),
      (["vibrance": -1.0, "sharpen": 1.0], Values(v: -1, k: 1)),
      (
        ["highlights": -0.6, "shadows": 0.7, "vibrance": 0.5, "sharpen": 0.4],
        Values(h: -0.6, s: 0.7, v: 0.5, k: 0.4)
      ),
      (["highlights": -3.0, "sharpen": -0.5], Values(h: -1)),
      ([:], Values()),
    ]
    assertDraws(rgb, cases)
  }

  func testDrawsTheColorSectionAndToneCurveAsTheAndroidShaderDoes() {
    // Every hue runs across the frame and dark to light up it, in stripes
    // from full strength to almost grey, so each band and its blend into the
    // next occur, and so do the greys the Color section leaves alone.
    let strengths = [1.0, 0.65, 0.3, 0.08]
    var rgb = [Double](repeating: 0, count: width * height * 3)
    for y in 0..<height {
      for x in 0..<width {
        let hue = (Double(x) + 0.5) / Double(width) * 6
        let value = 0.12 + 0.86 * (Double(y) + 0.5) / Double(height)
        let chroma = value * strengths[(y / 8) % strengths.count]
        let second = chroma * (1 - abs(hue.truncatingRemainder(dividingBy: 2) - 1))
        let (r, g, b): (Double, Double, Double)
        switch Int(hue) {
        case 0: (r, g, b) = (chroma, second, 0)
        case 1: (r, g, b) = (second, chroma, 0)
        case 2: (r, g, b) = (0, chroma, second)
        case 3: (r, g, b) = (0, second, chroma)
        case 4: (r, g, b) = (second, 0, chroma)
        default: (r, g, b) = (chroma, 0, second)
        }
        let i = (y * width + x) * 3
        // On a 1/1024 grid, which the half-float textures hold exactly, so the
        // kernel reads what the formulas here read.
        for (k, c) in [r, g, b].enumerated() {
          rgb[i + k] = ((c + value - chroma) * 1024).rounded() / 1024
        }
      }
    }

    var bands = Values()
    bands.hue = [0.6, -0.4, 0, 1, -1, 0.3, 0, -0.7]
    bands.saturation = [-1, 0.5, 1, -0.3, 0, 0.8, -0.6, 0]
    bands.lightness = [0.7, 0, -0.5, 0.4, -1, 1, 0, -0.2]
    var curves = Values()
    curves.curves = [
      [0.08, 0.1, 0.05, -0.05, -0.1],
      [0, -0.1, 0, 0.1, 0],
      [0.1, 0, 0, 0, 0],
      [0, 0.2, 0.2, 0.15, 0],
    ]
    var both = bands
    both.curves = curves.curves
    both.s = 0.4
    both.v = 0.3
    func params(_ values: Values) -> [String: Any] {
      var params: [String: Any] = ["shadows": values.s, "vibrance": values.v]
      for (i, band) in AdjustSettings.bands.enumerated() {
        params["\(band)Hue"] = values.hue[i]
        params["\(band)Saturation"] = values.saturation[i]
        params["\(band)Lightness"] = values.lightness[i]
      }
      for (c, curve) in AdjustSettings.curveNames.enumerated() {
        for (p, point) in AdjustSettings.curvePoints.enumerated() {
          params["curve\(curve)\(point)"] = values.curves[c][p]
        }
      }
      return params
    }
    var clamped = Values()
    clamped.hue[5] = 1
    clamped.curves[0] = [0, 0.75, 0, 0, -1]
    let cases: [([String: Any], Values)] = [
      (params(bands), bands),
      (params(curves), curves),
      (params(both), both),
      // Out of range: a band past 1, a point below black or above white.
      (["blueHue": 4.0, "curveRgbShadows": 2.0, "curveRgbWhites": -3.0], clamped),
    ]
    assertDraws(rgb, cases)
  }

  /// Checks the kernel draws each case's params as the formulas draw its
  /// values, over the whole frame and over a tile on its own.
  private func assertDraws(
    _ rgb: [Double], _ cases: [([String: Any], Values)], file: StaticString = #filePath,
    line: UInt = #line
  ) {
    // A bitmap's first row is the top of the image, Core Image's y = 0 the bottom.
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let s = (y * width + x) * 3, d = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[d + k] = Float(rgb[s + k]) }
      }
    }
    let frame = CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
    let context = CIContext(options: [.workingColorSpace: NSNull()])

    let tile = CGRect(x: 20, y: 50, width: 31, height: 47)
    for (params, values) in cases {
      let output = AdjustVideoEffect(params: params)
        .render(frame, history: [], timeUs: 0, effectTimeUs: 0)
      XCTAssertEqual(output.extent, frame.extent, file: file, line: line)
      let expected = draw(rgb, values)
      for bounds in [frame.extent, tile] {
        let w = Int(bounds.width), h = Int(bounds.height)
        var drawn = [Float](repeating: 0, count: w * h * 4)
        drawn.withUnsafeMutableBytes {
          context.render(
            output.cropped(to: bounds), toBitmap: $0.baseAddress!, rowBytes: w * 16,
            bounds: bounds, format: .RGBAf, colorSpace: nil)
        }
        let left = Int(bounds.minX), bottom = Int(bounds.minY)
        var worst = 0.0
        for y in 0..<h {
          for x in 0..<w {
            for k in 0..<3 {
              let got = Double(drawn[((h - 1 - y) * w + x) * 4 + k])
              worst = max(worst, abs(got - expected[((y + bottom) * width + x + left) * 3 + k]))
            }
          }
        }
        // Half-float textures round to about 0.0005.
        XCTAssertLessThan(worst, 0.003, "\(params) in \(bounds)", file: file, line: line)
      }
    }
  }

  /// The shader on the CPU, for an RGB frame stored bottom row first.
  private func draw(_ rgb: [Double], _ v: Values) -> [Double] {
    let w = Double(width), h = Double(height)
    func tap(_ qx: Double, _ qy: Double) -> [Double] {
      let x = min(max(qx, 0.5), w - 0.5) - 0.5, y = min(max(qy, 0.5), h - 0.5) - 0.5
      let x0 = Int(x), y0 = Int(y), x1 = min(x0 + 1, width - 1), y1 = min(y0 + 1, height - 1)
      let fx = x - Double(x0), fy = y - Double(y0)
      return (0..<3).map { k in
        let row0 = rgb[(y0 * width + x0) * 3 + k] * (1 - fx) + rgb[(y0 * width + x1) * 3 + k] * fx
        let row1 = rgb[(y1 * width + x0) * 3 + k] * (1 - fx) + rgb[(y1 * width + x1) * 3 + k] * fx
        return row0 * (1 - fy) + row1 * fy
      }
    }
    func luma(_ c: [Double]) -> Double { c[0] * 0.2126 + c[1] * 0.7152 + c[2] * 0.0722 }
    func unit(_ x: Double) -> Double { min(max(x, 0), 1) }
    func smoothstep(_ a: Double, _ b: Double, _ x: Double) -> Double {
      let t = unit((x - a) / (b - a))
      return t * t * (3 - 2 * t)
    }
    func sign(_ x: Double) -> Double { x > 0 ? 1 : x < 0 ? -1 : 0 }
    func slope(_ before: Double, _ after: Double) -> Double {
      (sign(before) + sign(after)) * min(min(abs(before), abs(after)), 0.25 * abs(before + after))
    }
    func curve(_ x: Double, _ points: [Double]) -> Double {
      if points.allSatisfy({ $0 == 0 }) { return x }
      let ys = points.enumerated().map { unit(Double($0.offset) / 4 + $0.element) }
      let d = (0..<4).map { 4 * (ys[$0 + 1] - ys[$0]) }
      let m = [d[0], slope(d[0], d[1]), slope(d[1], d[2]), slope(d[2], d[3]), d[3]]
      let s = unit(x) * 4
      let k = min(s.rounded(.down), 3)
      let t = s - k, i = Int(k)
      let t2 = t * t, t3 = t2 * t
      return unit(
        (2 * t3 - 3 * t2 + 1) * ys[i] + (t3 - 2 * t2 + t) * 0.25 * m[i]
          + (3 * t2 - 2 * t3) * ys[i + 1] + (t3 - t2) * 0.25 * m[i + 1])
    }
    func band(_ hue: Double, _ before: Double, _ centre: Double, _ after: Double) -> Double {
      if hue < before || hue > after { return 0 }
      let t = hue < centre ? (hue - before) / (centre - before) : (after - hue) / (after - centre)
      return t * t * (3 - 2 * t)
    }
    func mixColors(_ color: [Double]) -> [Double] {
      let hi = color.max()!, lo = color.min()!
      let chroma = hi - lo
      if chroma < 0.00001 { return color }
      var lightness = (hi + lo) * 0.5
      var saturation = min(chroma / (1 - abs(2 * lightness - 1)), 1)
      var hue: Double
      if hi == color[0] {
        hue = (color[1] - color[2]) / chroma
      } else if hi == color[1] {
        hue = (color[2] - color[0]) / chroma + 2
      } else {
        hue = (color[0] - color[1]) / chroma + 4
      }
      hue *= 60
      if hue < 0 { hue += 360 }
      let redHue = hue > 180 ? hue - 360 : hue
      let weights = [
        band(redHue, -60, 0, 30), band(hue, 0, 30, 60), band(hue, 30, 60, 120),
        band(hue, 60, 120, 180), band(hue, 120, 180, 240), band(hue, 180, 240, 270),
        band(hue, 240, 270, 300), band(hue, 270, 300, 360),
      ]
      func blend(_ values: [Double]) -> Double { zip(weights, values).map(*).reduce(0, +) }
      let light = blend(v.lightness) * smoothstep(0, 0.2, chroma)
      hue += 30 * blend(v.hue)
      if hue < 0 { hue += 360 }
      if hue >= 360 { hue -= 360 }
      saturation = unit(saturation * (1 + blend(v.saturation)))
      lightness =
        light > 0 ? lightness + (1 - lightness) * light * 0.5 : lightness * (1 + light * 0.5)
      let a = saturation * min(lightness, 1 - lightness)
      return [0.0, 8, 4].map { n in
        var k = n + hue / 30
        k -= 12 * (k / 12).rounded(.down)
        return unit(lightness - a * min(max(min(k - 3, 9 - k), -1), 1))
      }
    }

    let r = max(1, 1.5 * min(w, h) / 1080)
    let colorMix = !(v.hue + v.saturation + v.lightness).allSatisfy { $0 == 0 }
    var out = [Double](repeating: 0, count: rgb.count)
    for yi in 0..<height {
      for xi in 0..<width {
        let px = Double(xi) + 0.5, py = Double(yi) + 0.5
        var color = tap(px, py)
        if v.k > 0 {
          let y = luma(color)
          let edges = [
            luma(tap(px + r, py)), luma(tap(px - r, py)),
            luma(tap(px, py + r)), luma(tap(px, py - r)),
          ]
          let corners = [
            luma(tap(px + r, py + r)), luma(tap(px - r, py + r)),
            luma(tap(px + r, py - r)), luma(tap(px - r, py - r)),
          ]
          let edgeSum: Double = edges.reduce(0, +)
          let cornerSum: Double = corners.reduce(0, +)
          let blur = (4 * y + 2 * edgeSum + cornerSum) / 16
          let around = edges + corners + [y]
          let sharp = min(max(y + 3 * v.k * (y - blur), around.min()!), around.max()!)
          color = color.map { unit($0 + sharp - y) }
        }
        let l = luma(color), dark = 1 - l
        let lows = l * dark * dark * dark * dark * 12.20703125
        let highs = l * l * l * l * dark * 12.20703125
        let shadowGain: Double = v.s > 0 ? 0.2 : 0.065
        let highlightGain: Double = v.h < 0 ? 0.2 : 0.065
        let toned = l + v.s * shadowGain * lows + v.h * highlightGain * highs
        color = color.map { unit(l > 0.0001 ? $0 * (toned / l) : $0 + (toned - l)) }
        color = (0..<3).map { curve(curve(color[$0], v.curves[0]), v.curves[$0 + 1]) }
        if v.v != 0 {
          let chroma = color.max()! - color.min()!
          var skin = 0.0
          if color[0] >= color[1] && color[1] >= color[2] && chroma > 0.0001 {
            let hue = (color[1] - color[2]) / chroma
            let hueWeight = smoothstep(0.05, 0.25, hue) * (1 - smoothstep(0.6, 0.85, hue))
            let chromaWeight =
              smoothstep(0.02, 0.08, chroma) * (1 - smoothstep(0.5, 0.75, chroma))
            skin = hueWeight * chromaWeight
          }
          let keep = 1 - 0.85 * skin
          let amount: Double
          if v.v > 0 {
            amount = v.v * 1.25 * (1 - chroma) * (1 - chroma) * keep
          } else {
            amount = v.v * (0.4 + 0.6 * chroma) * keep
          }
          let grey = luma(color)
          color = color.map { unit(grey + ($0 - grey) * (1 + amount)) }
        }
        if colorMix { color = mixColors(color) }
        for k in 0..<3 { out[(yi * width + xi) * 3 + k] = color[k] }
      }
    }
    return out
  }
}

/// The looks map colours through a lookup table with Core Image's
/// `CIColorCube` on iOS and macOS, and with a shader that interpolates the
/// same table trilinearly on Android (`LookVideoEffect`) and in the effects
/// picker (`shaders/look.frag`). These tests read a table laid out as
/// `tools/generate_looks.dart` writes it, load every look's table from the
/// app's Flutter assets, as the effect does, and check every pixel the filter
/// draws against that interpolation computed here on the CPU. So a table read
/// upside down or with its channels swapped fails, and so does a filter that
/// interpolates differently. No test runs the Android copy: a change to it has
/// to be made here as well.
final class LookVideoEffectTests: XCTestCase {
  private let points = LookVideoEffect.points

  /// Colours that fall between the table's points, on a 23-step grid in each
  /// channel.
  private let steps = 23

  func testEveryLookCarriesItsTable() {
    for look in LookVideoEffect.Look.allCases {
      let cube = LookVideoEffect.cube(of: look)
      XCTAssertEqual(cube?.count, points * points * points * 4 * 4, "\(look)")
    }
  }

  func testReadsATableAsTheGeneratorLaysItOut() throws {
    func level(_ index: Int) -> UInt8 { UInt8((Double(index) * 255 / 32).rounded()) }
    // The identity: pixel (b * 33 + r, g) holds (r, g, b) / 32.
    let url = try writeTable { r, g, b in [level(r), level(g), level(b)] }
    defer { try? FileManager.default.removeItem(at: url) }

    let cube = try XCTUnwrap(LookVideoEffect.cubeData(fromTableAt: url))
    let table: [Float] = cube.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
    XCTAssertEqual(table.count, points * points * points * 4)
    var worst: Float = 0
    for b in 0..<points {
      for g in 0..<points {
        for r in 0..<points {
          let i = ((b * points + g) * points + r) * 4
          let expected: [UInt8] = [level(r), level(g), level(b)]
          for k in 0..<3 {
            worst = max(worst, abs(table[i + k] - Float(expected[k]) / 255))
          }
          XCTAssertEqual(table[i + 3], 1)
        }
      }
    }
    XCTAssertLessThan(worst, 1e-6)
  }

  func testGradesWithTheTrilinearLookupTheAndroidShaderDoes() throws {
    let width = steps * steps, height = steps
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for b in 0..<steps {
      for g in 0..<steps {
        for r in 0..<steps {
          let i = (g * width + b * steps + r) * 4
          pixels[i] = Float(r) / Float(steps - 1)
          pixels[i + 1] = Float(g) / Float(steps - 1)
          pixels[i + 2] = Float(b) / Float(steps - 1)
        }
      }
    }
    let frame = CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
    let context = CIContext(options: [.workingColorSpace: NSNull()])

    for look in LookVideoEffect.Look.allCases {
      let cube = try XCTUnwrap(LookVideoEffect.cube(of: look), "\(look)")
      let table: [Float] = cube.withUnsafeBytes { Array($0.bindMemory(to: Float.self)) }
      for intensity in [1.0, 0.4] {
        let output = LookVideoEffect(look: look, params: ["intensity": intensity])
          .render(frame, history: [], timeUs: 0, effectTimeUs: 0)
        XCTAssertEqual(output.extent, frame.extent)
        var drawn = [Float](repeating: 0, count: pixels.count)
        drawn.withUnsafeMutableBytes {
          context.render(
            output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
            bounds: frame.extent, format: .RGBAf, colorSpace: nil)
        }
        var worst: Double = 0
        for i in stride(from: 0, to: pixels.count, by: 4) {
          let color: [Double] = (0..<3).map { Double(pixels[i + $0]) }
          let graded: [Double] = lookUp(color, in: table)
          for k in 0..<3 {
            let expected: Double = color[k] + (graded[k] - color[k]) * intensity
            worst = max(worst, abs(Double(drawn[i + k]) - expected))
          }
        }
        // Core Image's half-float intermediates round to about 0.001.
        XCTAssertLessThan(worst, 0.003, "\(look), intensity \(intensity)")
      }
    }
  }

  func testLeavesTheFrameAloneAtNoIntensity() {
    let frame = CIImage(color: CIColor(red: 0.2, green: 0.5, blue: 0.7))
      .cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))
    let output = LookVideoEffect(look: .tealOrange, params: ["intensity": 0])
      .render(frame, history: [], timeUs: 0, effectTimeUs: 0)
    XCTAssertTrue(output === frame)
  }

  func testDrawsALookFromATableFile() throws {
    let url = try writeTable { r, g, b in
      [r, g, b].map { UInt8(((1 - Double($0) / 32) * 255).rounded()) }
    }
    defer { try? FileManager.default.removeItem(at: url) }

    let half = try draw(["tablePath": url.path, "intensity": 0.5])
    let full = try draw(["tablePath": url.path, "intensity": 1])
    // The frame is 0.2, 0.5, 0.7, and the table inverts it.
    for (channel, expected) in [0.8, 0.5, 0.3].enumerated() {
      XCTAssertEqual(Double(full[channel]), expected, accuracy: 0.003)
    }
    XCTAssertEqual(Double(half[0]), 0.5, accuracy: 0.003)
  }

  func testLeavesTheFrameAloneWithoutAReadableTableFile() throws {
    let missing = FileManager.default.temporaryDirectory
      .appendingPathComponent("missing_look_\(UUID().uuidString).png")
    for params in [["intensity": 1.0], ["intensity": 1.0, "tablePath": missing.path]] {
      let drawn = try draw(params)
      for (channel, expected) in [0.2, 0.5, 0.7].enumerated() {
        XCTAssertEqual(Double(drawn[channel]), expected, accuracy: 0.001)
      }
    }
  }

  func testKeepsOnlyTheTableFilesUsedLast() throws {
    let urls = try (0..<3).map { level in try writeTable { _, _, _ in [UInt8(level), 0, 0] } }
    defer { urls.forEach { try? FileManager.default.removeItem(at: $0) } }
    let cache = LookTableFileCache(capacity: 2)

    XCTAssertNotNil(cache.cube(at: urls[0].path))
    XCTAssertNotNil(cache.cube(at: urls[1].path))
    XCTAssertNotNil(cache.cube(at: urls[0].path))
    XCTAssertNotNil(cache.cube(at: urls[2].path))

    XCTAssertEqual(cache.paths, [urls[0].path, urls[2].path])
  }

  /// The colour a look from a table file, with `params`, draws a frame of
  /// 0.2, 0.5, 0.7 in.
  private func draw(_ params: [String: Any]) throws -> [Float] {
    let frame = CIImage(color: CIColor(red: 0.2, green: 0.5, blue: 0.7))
      .cropped(to: CGRect(x: 0, y: 0, width: 4, height: 4))
    let output = LookVideoEffect(tableFileParams: params)
      .render(frame, history: [], timeUs: 0, effectTimeUs: 0)
    XCTAssertEqual(output.extent, frame.extent)
    var pixel = [Float](repeating: 0, count: 4)
    pixel.withUnsafeMutableBytes {
      CIContext(options: [.workingColorSpace: NSNull()]).render(
        output, toBitmap: $0.baseAddress!, rowBytes: 16,
        bounds: CGRect(x: 1, y: 1, width: 1, height: 1), format: .RGBAf, colorSpace: nil)
    }
    return pixel
  }

  /// Writes the table that maps each point's red, green and blue index to
  /// `color`, laid out as the generator lays it out, and returns its file.
  private func writeTable(_ color: (Int, Int, Int) -> [UInt8]) throws -> URL {
    let width = points * points
    var bytes = [UInt8](repeating: 255, count: width * points * 4)
    for b in 0..<points {
      for g in 0..<points {
        for r in 0..<points {
          let i = (g * width + b * points + r) * 4
          for (channel, value) in color(r, g, b).enumerated() { bytes[i + channel] = value }
        }
      }
    }
    let image = try XCTUnwrap(
      CGImage(
        width: width, height: points, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
        provider: CGDataProvider(data: Data(bytes) as CFData)!, decode: nil,
        shouldInterpolate: false, intent: .defaultIntent))
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("look_table_\(UUID().uuidString).png")
    let destination = try XCTUnwrap(
      CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
    CGImageDestinationAddImage(destination, image, nil)
    XCTAssertTrue(CGImageDestinationFinalize(destination))
    return url
  }

  /// `color` looked up in `table`, `CIColorCube` data with red changing
  /// fastest: red and green interpolated within the two nearest blue slices,
  /// then blue between them, as the Android shader does.
  private func lookUp(_ color: [Double], in table: [Float]) -> [Double] {
    let last = Double(points - 1)
    let p: [Double] = color.map { min(max($0, 0), 1) * last }
    let lower: [Int] = p.map { min(Int($0), points - 2) }
    let f: [Double] = (0..<3).map { p[$0] - Double(lower[$0]) }
    var out = [Double](repeating: 0, count: 3)
    for corner in 0..<8 {
      let dr = corner & 1, dg = (corner >> 1) & 1, db = corner >> 2
      let wr: Double = dr == 1 ? f[0] : 1 - f[0]
      let wg: Double = dg == 1 ? f[1] : 1 - f[1]
      let wb: Double = db == 1 ? f[2] : 1 - f[2]
      let index: Int =
        (((lower[2] + db) * points + lower[1] + dg) * points + lower[0] + dr) * 4
      for k in 0..<3 { out[k] += wr * wg * wb * Double(table[index + k]) }
    }
    return out
  }
}

/// The shader effects the effect catalog loads: drawn from a text in a file,
/// which must never stop a preview or an export, whatever it holds.
final class ShaderFileVideoEffectTests: XCTestCase {
  private let size = 40
  private let gray = 0.4
  private var file: URL!

  override func setUp() {
    super.setUp()
    file = FileManager.default.temporaryDirectory
      .appendingPathComponent("shader_file_\(UUID().uuidString).metal")
  }

  override func tearDown() {
    try? FileManager.default.removeItem(at: file)
    super.tearDown()
  }

  func testIsDrawnUnderTheIdTheEditorHandsItOver() {
    // `shaderFileRendererId` in the Dart model.
    XCTAssertEqual(ShaderFileVideoEffect.id, "divine.shaderFile")
  }

  func testDrawsWhatTheTextInTheFileSays() throws {
    // The left half in the tint, the lower quarter of the rest darker, and
    // nothing above the middle: y runs up.
    let effect = try effect(
      """
      const float LOW = 0.25;
      vec3 shade(vec2 p) { return p.y < LOW * uSize.y ? tap(p) * pSize : tap(p); }
      vec3 effect(vec2 p) { return p.x < uCenter.x ? pTint : shade(p); }
      """,
      [
        "centerX": 0.5,
        "shaderInputs": [
          ["name": "pSize", "values": [0.5]],
          ["name": "pTint", "values": [1.0, 0.0, 0.25]],
        ],
      ])

    let drawn = draw(effect)

    assertColor(drawn, x: 10, up: 20, [1, 0, 0.25])
    assertColor(drawn, x: 30, up: 5, [gray / 2, gray / 2, gray / 2])
    assertColor(drawn, x: 30, up: 35, [gray, gray, gray])
  }

  func testKnowsHowStrongItIsAndHowLongItRuns() throws {
    let effect = try effect(
      "vec3 effect(vec2 p) { return vec3(uIntensity, mod(uTime, 2.0) / 2.0, 0.0); }",
      ["intensity": 0.6])

    assertColor(draw(effect, at: 3_000_000), x: 20, up: 20, [0.6, 0.5, 0])
  }

  func testLeavesTheFrameAloneAtNoIntensity() throws {
    let effect = try effect(
      "vec3 effect(vec2 p) { return vec3(1.0, 0.0, 0.0); }", ["intensity": 0.0])

    assertColor(draw(effect), x: 20, up: 20, [gray, gray, gray])
  }

  func testLeavesTheFrameAloneWhenItsTextCannotBeDrawn() throws {
    for text in ["", "vec3 effect(vec2 p) { return undeclared; }", "not a shader"] {
      let effect = try effect(text)
      XCTAssertNil(effect.text, text)
      assertColor(draw(effect), x: 20, up: 20, [gray, gray, gray])
    }
    for params: [String: Any] in [[:], ["shaderPath": "/no/such/file.metal"]] {
      let effect = ShaderFileVideoEffect(params: params)
      XCTAssertNil(effect.text)
      assertColor(draw(effect), x: 20, up: 20, [gray, gray, gray])
    }
  }

  func testTheCheckTimesAShaderThatCompiles() throws {
    try "vec3 effect(vec2 p) { return tap(p).bgr; }"
      .write(to: file, atomically: true, encoding: .utf8)

    let answer = try ShaderEffectCheck.run(params: ["shaderPath": file.path, "intensity": 1.0])

    XCTAssertEqual(answer["compiled"] as? Bool, true)
    XCTAssertGreaterThan(try XCTUnwrap(answer["frameUs"] as? Int), 0)
  }

  func testTheCheckRefusesAShaderThatDoesNotCompile() throws {
    try "vec3 effect(vec2 p) { return undeclared; }"
      .write(to: file, atomically: true, encoding: .utf8)

    let answer = try ShaderEffectCheck.run(params: ["shaderPath": file.path, "intensity": 1.0])

    XCTAssertEqual(answer["compiled"] as? Bool, false)
    XCTAssertNil(answer["frameUs"])
    XCTAssertTrue(try XCTUnwrap(answer["reason"] as? String).contains("undeclared"))
  }

  func testTheCheckHasNoAnswerForAFileItCannotRead() {
    XCTAssertThrowsError(
      try ShaderEffectCheck.run(params: ["shaderPath": "/no/such/file.metal", "intensity": 1.0]))
  }

  func testRefusesAnInputWhoseNameIsMoreThanAName() {
    let long = "p" + String(repeating: "A", count: 32)
    for name in ["", "size", "psize", "pSize;", "pSize\n", "pSize = 1.0", long] {
      XCTAssertThrowsError(
        try ShaderFileInput.list([["name": name, "values": [1.0]]]), name)
    }
    XCTAssertNoThrow(try ShaderFileInput.list([["name": "pSize", "values": [1.0]]]))
  }

  func testTheTileShowsTheMiddleOfThePictureWithTheEffectOnIt() throws {
    // White at the ends, which the tile cuts off; between them red over blue.
    let picture = try writePicture(width: 100, height: 200) { context in
      context.setFillColor(CGColor(srgbRed: 1, green: 1, blue: 1, alpha: 1))
      context.fill(CGRect(x: 0, y: 0, width: 100, height: 200))
      context.setFillColor(CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1))
      context.fill(CGRect(x: 0, y: 50, width: 100, height: 50))
      context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
      context.fill(CGRect(x: 0, y: 100, width: 100, height: 50))
    }
    defer { try? FileManager.default.removeItem(at: picture) }
    try "vec3 effect(vec2 p) { return p.x < uCenter.x ? tap(p) : tap(p).bgr; }"
      .write(to: file, atomically: true, encoding: .utf8)

    let jpeg = try ShaderEffectTile.jpeg([
      "effect": ["shaderPath": file.path, "intensity": 1.0],
      "picturePath": picture.path,
    ])

    let tile = try XCTUnwrap(UIImage(data: jpeg)?.cgImage)
    XCTAssertEqual(tile.width, ShaderEffectTile.size)
    XCTAssertEqual(tile.height, ShaderEffectTile.size)
    let red = [1.0, 0, 0]
    let blue = [0, 0, 1.0]
    assertColor(tile, x: 0.25, down: 0.05, red)
    assertColor(tile, x: 0.25, down: 0.95, blue)
    assertColor(tile, x: 0.75, down: 0.05, blue)
    assertColor(tile, x: 0.75, down: 0.95, red)
  }

  func testDrawsNoTileWithoutAPictureOrWithATextThatDoesNotCompile() throws {
    let picture = try writePicture(width: 10, height: 10) { _ in }
    defer { try? FileManager.default.removeItem(at: picture) }
    try "vec3 effect(vec2 p) { return tap(p); }"
      .write(to: file, atomically: true, encoding: .utf8)
    let effect: [String: Any] = ["shaderPath": file.path, "intensity": 1.0]

    XCTAssertThrowsError(
      try ShaderEffectTile.jpeg(["effect": effect, "picturePath": "/no/such/picture.jpg"]))
    XCTAssertNoThrow(
      try ShaderEffectTile.jpeg(["effect": effect, "picturePath": picture.path]))
    try "not a shader".write(to: file, atomically: true, encoding: .utf8)
    XCTAssertThrowsError(
      try ShaderEffectTile.jpeg(["effect": effect, "picturePath": picture.path]))
  }

  private func writePicture(
    width: Int, height: Int, draw: (CGContext) -> Void
  ) throws -> URL {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    format.preferredRange = .standard
    let size = CGSize(width: width, height: height)
    let image = UIGraphicsImageRenderer(size: size, format: format).image { renderer in
      // As Core Graphics draws: y runs up.
      renderer.cgContext.translateBy(x: 0, y: size.height)
      renderer.cgContext.scaleBy(x: 1, y: -1)
      draw(renderer.cgContext)
    }
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("shader_tile_\(UUID().uuidString).png")
    try XCTUnwrap(image.pngData()).write(to: url)
    return url
  }

  /// The colour of `image` at shares of its width and height from the top left.
  private func assertColor(
    _ image: CGImage, x: Double, down y: Double, _ color: [Double],
    file: StaticString = #filePath, line: UInt = #line
  ) {
    var pixel = [UInt8](repeating: 0, count: 4)
    pixel.withUnsafeMutableBytes { buffer in
      let context = CGContext(
        data: buffer.baseAddress, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
        space: CGColorSpace(name: CGColorSpace.sRGB)!,
        bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)
      let width = Double(image.width)
      let height = Double(image.height)
      context?.draw(
        image, in: CGRect(x: -x * width, y: -(1 - y) * height, width: width, height: height))
    }
    for (channel, value) in color.enumerated() {
      XCTAssertEqual(
        Double(pixel[channel]) / 255, value, accuracy: 0.05, file: file, line: line)
    }
  }

  private func effect(
    _ text: String, _ params: [String: Any] = [:]
  ) throws -> ShaderFileVideoEffect {
    try text.write(to: file, atomically: true, encoding: .utf8)
    return ShaderFileVideoEffect(
      params: ["intensity": 1.0, "shaderPath": file.path].merging(params) { $1 })
  }

  /// A gray frame with `effect` over it, as RGBA from the top row down.
  private func draw(_ effect: ShaderFileVideoEffect, at timeUs: Int64 = 0) -> [Float] {
    let bounds = CGRect(x: 0, y: 0, width: size, height: size)
    let context = CIContext(options: [.workingColorSpace: NSNull()])
    let frame = CIImage(color: CIColor(red: gray, green: gray, blue: gray)).cropped(to: bounds)
    let output = effect.render(frame, history: [], timeUs: timeUs, effectTimeUs: timeUs)
    var pixels = [Float](repeating: 0, count: size * size * 4)
    pixels.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: size * 16, bounds: bounds,
        format: .RGBAf, colorSpace: nil)
    }
    return pixels
  }

  private func assertColor(
    _ pixels: [Float], x: Int, up y: Int, _ color: [Double],
    file: StaticString = #filePath, line: UInt = #line
  ) {
    let start = ((size - 1 - y) * size + x) * 4
    for (channel, value) in color.enumerated() {
      XCTAssertEqual(
        Double(pixels[start + channel]), value, accuracy: 0.01, file: file, line: line)
    }
  }
}

/// Native coverage for the device-storage channel. The Dart side rejects a
/// reading whose free space exceeds its capacity, so the two figures must come
/// from the same volume — the one the app's data lives on.
final class DeviceStorageSpaceTests: XCTestCase {
  func testReportsTheVolumeHoldingTheAppsData() throws {
    let space = try XCTUnwrap(AppDelegate.deviceStorageSpace())
    let total = try XCTUnwrap(space["totalBytes"])
    let free = try XCTUnwrap(space["freeBytes"])
    let unused = try XCTUnwrap(space["unusedBytes"])

    XCTAssertGreaterThan(total, 0)
    XCTAssertGreaterThanOrEqual(free, 0)
    XCTAssertLessThanOrEqual(free, total)
    XCTAssertGreaterThanOrEqual(unused, 0)
    XCTAssertLessThanOrEqual(unused, total)
  }
}

/// The Time effects' kernels against the formulas the Android shaders use,
/// with earlier frames handed in as the export and the preview hand them: one
/// image per offset, at the frame's extent, or `nil` before the clip has played
/// that far.
final class TimeVideoEffectsTests: XCTestCase {
  private let width = 72
  private let height = 128
  private let context = CIContext(options: [.workingColorSpace: NSNull()])

  /// The current frame: red and green hold each pixel's position, blue is a
  /// checkerboard. Every value is a multiple of 1/256, which the kernels'
  /// half-float textures hold exactly.
  private func frameColor(_ px: Double, _ py: Double) -> [Double] {
    let x = Int(px)
    let y = Int(py)
    return [
      Double(x * 256 / width) / 256, Double(y * 256 / height) / 256,
      (x / 12 + y / 12) % 2 == 0 ? 0 : 1,
    ]
  }

  /// An earlier frame `k` frames back, for the effects that keep them whole:
  /// the current frame moved `4 × k` pixels to the right and `3 × k` up, as if
  /// the picture moved, so every channel differs.
  private func movedColor(_ k: Int) -> (Double, Double) -> [Double] {
    { px, py in self.frameColor(max(0.5, px - Double(4 * k)), max(0.5, py - Double(3 * k))) }
  }

  /// An earlier frame for the effects that keep them at half size: plain
  /// ramps, which survive being scaled down and read back with bilinear
  /// filtering unchanged, each of its own brightness.
  private func rampColor(_ k: Int) -> (Double, Double) -> [Double] {
    { px, py in
      let base = Double(k + 1) / 8
      return [
        min(1, base + 0.3 * px / Double(self.width)),
        min(1, base * 0.8 + 0.4 * py / Double(self.height)), 1 - base,
      ]
    }
  }

  private func image(_ shade: (Double, Double) -> [Double]) -> CIImage {
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let color = shade(Double(x) + 0.5, Double(y) + 0.5)
        // A bitmap's first row is the top of the image, Core Image's y = 0
        // the bottom.
        let d: Int = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[d + k] = Float(color[k]) }
      }
    }
    return CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
  }

  /// The largest difference between `output` and `expected` over the pixels
  /// at least `border` from the edge; the half-size frames clamp at the edge.
  private func worst(
    _ output: CIImage, _ expected: (Double, Double) -> [Double], border: Int = 0
  ) -> Double {
    var drawn = [Float](repeating: 0, count: width * height * 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: CGRect(x: 0, y: 0, width: width, height: height), format: .RGBAf,
        colorSpace: nil)
    }
    var worst: Double = 0
    for y in border..<(height - border) {
      for x in border..<(width - border) {
        let want = expected(Double(x) + 0.5, Double(y) + 0.5)
        for k in 0..<3 {
          let got = Double(drawn[((height - 1 - y) * width + x) * 4 + k])
          worst = max(worst, abs(got - want[k]))
        }
      }
    }
    return worst
  }

  private func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
    let t = min(max((x - edge0) / (edge1 - edge0), 0), 1)
    return t * t * (3 - 2 * t)
  }

  private func luma(_ c: [Double]) -> Double { c[0] * 0.299 + c[1] * 0.587 + c[2] * 0.114 }

  func testTimeSplitTakesGreenAndBlueFromTheEarlierFrames() {
    let frame = image(frameColor)
    let history: [CIImage?] = [image(movedColor(3)), image(movedColor(6))]
    for intensity in [1.0, 0.4] {
      let effect = TimeSplitVideoEffect(params: ["intensity": intensity])
      XCTAssertEqual(
        effect.historyOffsetsUs, [100_000, 200_000], "100 ms and 200 ms, three and six frames")
      XCTAssertEqual(effect.historyScale, 1)
      let output = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 0)
      let difference = worst(output) { px, py in
        let now = self.frameColor(px, py)
        let split = [now[0], self.movedColor(3)(px, py)[1], self.movedColor(6)(px, py)[2]]
        return (0..<3).map { now[$0] + (split[$0] - now[$0]) * intensity }
      }
      XCTAssertLessThan(difference, 0.003, "intensity \(intensity)")
    }
  }

  func testTimeMirrorShowsTheEarlierLeftHalfMirroredOnTheRight() {
    let frame = image(frameColor)
    for intensity in [1.0, 0.4] {
      let effect = TimeMirrorVideoEffect(params: ["intensity": intensity])
      XCTAssertEqual(effect.historyOffsetsUs, [400_000], "0.4 s, twelve frames")
      let output = effect.render(
        frame, history: [image(movedColor(3))], timeUs: 0, effectTimeUs: 0)
      let difference = worst(output) { px, py in
        let now = self.frameColor(px, py)
        guard px > Double(self.width) / 2 else { return now }
        let late = self.movedColor(3)(Double(self.width) - px, py)
        return (0..<3).map { now[$0] + (late[$0] - now[$0]) * intensity }
      }
      XCTAssertLessThan(difference, 0.003, "intensity \(intensity)")
    }
    XCTAssertEqual(
      TimeMirrorVideoEffect(params: ["intensity": 1.0, "delay": 3]).historyOffsetsUs,
      [TimeVideoEffects.frameOffsetUs(36)])
  }

  func testTimeMirrorKeepsNoMoreOfTheEarlierFramesThanTheTimeSplit() {
    func scale(_ delay: Double) -> Double {
      TimeMirrorVideoEffect(params: ["intensity": 1.0, "delay": delay]).historyScale
    }
    XCTAssertEqual(scale(1), 1, "whole at the default delay")
    XCTAssertEqual(scale(1.5), 1)
    // Twice the frames of the time split's longest delay, each half the pixels.
    XCTAssertEqual(scale(3) * scale(3), 0.5, accuracy: 0.001)
  }

  func testBurningMotionOnlyBurnsWhereTheEarlierFramesDiffer() {
    XCTAssertEqual(BurningMotionVideoEffect.spread(0), 1.2, accuracy: 1e-9)
    XCTAssertEqual(BurningMotionVideoEffect.spread(0.5), 0.6, accuracy: 1e-9)
    XCTAssertEqual(BurningMotionVideoEffect.spread(1), 0.2, accuracy: 1e-9)
    let effect = BurningMotionVideoEffect(params: ["intensity": 1])
    XCTAssertEqual(effect.historyOffsetsUs, [100_000, 200_000, 400_000])
    let now = image(frameColor)
    func furthest(_ history: [CIImage?]) -> Double {
      worst(effect.render(now, history: history, timeUs: 0, effectTimeUs: 1_000_000), frameColor)
    }
    let grey = image { _, _ in [0.5, 0.5, 0.5] }
    let white = image { _, _ in [1, 1, 1] }
    XCTAssertGreaterThan(furthest([grey, white, grey]), 0.3, "Everything moved")
    XCTAssertLessThan(furthest([grey, grey, grey]), 0.003, "Nothing moved")
    // At the start of a clip its small copies differ from the sharp current
    // frame, which is no movement.
    XCTAssertLessThan(furthest([grey, nil, nil]), 0.003)
    XCTAssertLessThan(furthest([]), 0.003)
  }

  func testZoetropeShowsEarlierFramesOnItsStrip() {
    let effect = ZoetropeVideoEffect(params: ["intensity": 1, "speed": 0])
    XCTAssertEqual(
      effect.historyOffsetsUs, [100_000, 200_000, 300_000, 400_000, 500_000])
    let now = image(frameColor)
    func drawn(_ history: [CIImage?]) -> CIImage {
      effect.render(now, history: history, timeUs: 0, effectTimeUs: 0)
    }
    let start = drawn([])
    func change(_ history: [CIImage?]) -> Double {
      let difference = drawn(history).applyingFilter(
        "CIDifferenceBlendMode", parameters: [kCIInputBackgroundImageKey: start])
      return worst(difference) { _, _ in [0, 0, 0] }
    }
    // A clip that has not played far enough back shows the current frame.
    XCTAssertLessThan(change([nil, nil, nil, nil, nil]), 0.003)
    XCTAssertGreaterThan(worst(start, frameColor), 0.2, "The drum covers the picture")
    // The two pictures beside the current one are in view on the strip.
    let white = image { _, _ in [1, 1, 1] }
    XCTAssertGreaterThan(change([white, nil, nil, nil, nil]), 0.2)
    XCTAssertGreaterThan(change([nil, white, nil, nil, nil]), 0.2)
  }

  func testEarlierFramesTheClipHasNotReachedAreTheCurrentOneOrTheNextNewerOne() {
    func bound(_ repeatsNewer: Bool, _ history: Int?...) -> [Int] {
      ShaderVideoEffect.boundHistory(history, count: 3, current: 9, repeatsNewer: repeatsNewer)
    }
    XCTAssertEqual(bound(false, 1, nil), [1, 9, 9])
    XCTAssertEqual(bound(true, 1, nil), [1, 1, 1])
    XCTAssertEqual(bound(true, 1, 2, nil), [1, 2, 2])
    XCTAssertEqual(bound(true), [9, 9, 9])
    XCTAssertEqual(bound(true, 1, 2, 3), [1, 2, 3])
  }

  func testLenticularShowsTheCurrentPictureTiltedOneWayAndTheEarlierOneTheOther() {
    let effect = LenticularVideoEffect(params: ["intensity": 0.5, "delay": 1])
    XCTAssertEqual(effect.historyOffsetsUs, [400_000], "0.4 s, twelve frames")
    // One plain colour each, so the ribs only shade them.
    let now = image { _, _ in [0.8, 0.1, 0.1] }
    let late = image { _, _ in [0.1, 0.1, 0.8] }
    func mean(at timeUs: Int64) -> [Double] {
      let output = effect.render(now, history: [late], timeUs: 0, effectTimeUs: timeUs)
      let average = output.applyingFilter(
        "CIAreaAverage", parameters: [kCIInputExtentKey: CIVector(cgRect: now.extent)])
      var drawn = [Float](repeating: 0, count: 4)
      drawn.withUnsafeMutableBytes {
        context.render(
          average, toBitmap: $0.baseAddress!, rowBytes: 16,
          bounds: CGRect(x: 0, y: 0, width: 1, height: 1), format: .RGBAf, colorSpace: nil)
      }
      return drawn.prefix(3).map(Double.init)
    }
    let current = mean(at: 0)
    let earlier = mean(at: 1_200_000)
    XCTAssertGreaterThan(current[0], current[2] + 0.3)
    XCTAssertGreaterThan(earlier[2], earlier[0] + 0.3)
  }

  func testDivineTransitionsRunFromTheOutgoingClipToTheIncomingOne() {
    let outgoing = image(frameColor)
    let incoming = image(movedColor(6))
    for transition in DivineClipTransition.allCases {
      func difference(_ progress: Double, _ expected: (Double, Double) -> [Double]) -> Double {
        let frame = CustomClipTransitionFrame(
          outgoing: outgoing, incoming: incoming, size: outgoing.extent.size,
          progress: progress, linearProgress: min(1, max(0, progress)), timeUs: 0,
          durationUs: 600_000, direction: .left)
        return worst(ShaderClipTransition(transition).render(frame), expected)
      }
      // An elastic curve overshoots both ends.
      for progress in [0, -0.2] {
        XCTAssertLessThan(
          difference(progress, frameColor), 0.003, "\(transition) at \(progress)")
      }
      for progress in [1, 1.2] {
        XCTAssertLessThan(
          difference(progress, movedColor(6)), 0.003, "\(transition) at \(progress)")
      }
      XCTAssertGreaterThan(difference(0.5, frameColor), 0.1, "\(transition)")
      XCTAssertGreaterThan(difference(0.5, movedColor(6)), 0.1, "\(transition)")
    }
  }

  func testEchoSpacesItsCopiesAsSet() {
    let echo = EchoVideoEffect(params: ["intensity": 0.5, "spacing": 2.5])
    // Four copies at half intensity, a quarter of a second apart.
    XCTAssertEqual(echo.historyOffsetsUs, [250_000, 500_000, 750_000, 1_000_000])
    XCTAssertEqual(
      EchoVideoEffect(params: ["intensity": 0.5]).historyOffsetsUs,
      [100_000, 200_000, 300_000, 400_000])
  }

  func testTimeSplitReadsFramesAsFarBackAsTheDelaySet() {
    func offsets(_ delay: Double) -> [Int64] {
      TimeSplitVideoEffect(params: ["intensity": 1.0, "delay": delay]).historyOffsetsUs
    }
    XCTAssertEqual(
      offsets(2), [TimeVideoEffects.frameOffsetUs(6), TimeVideoEffects.frameOffsetUs(12)])
    // The shortest delay still reads two different frames.
    XCTAssertEqual(
      offsets(0.34), [TimeVideoEffects.frameOffsetUs(1), TimeVideoEffects.frameOffsetUs(2)])
  }

  func testTimeSplitLeavesTheFrameAsItIsBeforeTheClipHasPlayedFarEnough() {
    let frame = image(frameColor)
    let effect = TimeSplitVideoEffect(params: ["intensity": 1.0])
    let output = effect.render(frame, history: [nil, nil], timeUs: 0, effectTimeUs: 0)
    XCTAssertLessThan(worst(output, frameColor), 0.003)
  }

  func testTimeSplitOnTheBeatOnlySplitsOnEachHit() {
    let frame = image(frameColor)
    let history: [CIImage?] = [image(movedColor(3)), image(movedColor(6))]
    let effect = TimeSplitVideoEffect(params: ["intensity": 1.0, "beatsUs": [400_000]])
    let before = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 100_000)
    XCTAssertLessThan(worst(before, frameColor), 0.003, "before the first beat")
    let onHit = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 400_000)
    XCTAssertGreaterThan(worst(onHit, frameColor), 0.1, "on the beat")
  }

  func testMotionOnlyDarkensWhatStaysAndLightsWhatMoved() {
    let frame = image(frameColor)
    let history: [CIImage?] = [image(movedColor(1))]
    for (intensity, sensitivity) in [(1.0, 0.5), (0.5, 0.5), (0.8, 0.9), (0.8, 0.1)] {
      let effect = MotionOnlyVideoEffect(params: [
        "intensity": intensity, "sensitivity": sensitivity,
      ])
      XCTAssertEqual(effect.historyOffsetsUs, [33_333], "one frame back")
      let output = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 0)
      let spread = max(0.2, 2 - 2 * sensitivity)
      let difference = worst(output) { px, py in
        let now = self.frameColor(px, py)
        let before = self.movedColor(1)(px, py)
        let distance = sqrt((0..<3).map { pow(now[$0] - before[$0], 2) }.reduce(0, +))
        let moved = self.smoothstep(0.05 * spread, 0.15 * spread, distance)
        return (0..<3).map { k -> Double in
          let glow = min(now[k] * (1 + 0.5 * intensity) + 0.1 * intensity, 1)
          let dark = now[k] * (1 - intensity)
          return dark + (glow - dark) * moved
        }
      }
      XCTAssertLessThan(difference, 0.004, "intensity \(intensity), sensitivity \(sensitivity)")
    }
  }

  func testLongExposureKeepsTheBrightestOfTheFrameAndItsBrightEarlierFrames() {
    let frame = image(frameColor)
    let cases: [(intensity: Double, copies: Int, length: Double, sensitivity: Double)] = [
      (1.0, 6, 1, 0.5), (0.3, 3, 1, 0.5), (0.6, 4, 1.5, 0.8),
    ]
    for (intensity, copies, length, sensitivity) in cases {
      let effect = LongExposureVideoEffect(params: [
        "intensity": intensity, "length": length, "sensitivity": sensitivity,
      ])
      XCTAssertEqual(
        effect.historyOffsetsUs,
        (1...copies).map { k in
          TimeVideoEffects.frameOffsetUs(Int((Double(2 * k) * length).rounded()))
        })
      XCTAssertEqual(effect.historyScale, 0.5)
      let history: [CIImage?] = (0..<copies).map { image(rampColor($0)) }
      let output = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 0)
      let threshold = 0.7 - 0.25 * intensity - 0.4 * (sensitivity - 0.5)
      let difference = worst(output, { px, py in
        var color = self.frameColor(px, py)
        for k in 0..<copies {
          let earlier = self.rampColor(k)(px, py)
          let bright = self.smoothstep(threshold, threshold + 0.25, self.luma(earlier))
          let weight = pow(0.7 + 0.25 * intensity, Double(k + 1))
          color = (0..<3).map { max(color[$0], earlier[$0] * bright * weight) }
        }
        return color
      }, border: 3)
      XCTAssertLessThan(difference, 0.004, "intensity \(intensity)")
    }
  }

  func testTimeWarpShowsEachBandFromAMomentFurtherBack() {
    let frame = image(frameColor)
    // Which way leads back: down, up, right, left; as the share of the way
    // from the present edge at a point.
    let towardsPast: [(Double, Double) -> Double] = [
      { _, py in 1 - py / Double(self.height) }, { _, py in py / Double(self.height) },
      { px, _ in px / Double(self.width) }, { px, _ in 1 - px / Double(self.width) },
    ]
    let cases: [(intensity: Double, copies: Int, direction: Int)] = [
      (1.0, 7, 0), (0.45, 4, 0), (0.8, 6, 1), (0.8, 6, 2), (0.8, 6, 3),
    ]
    for (intensity, copies, direction) in cases {
      let effect = TimeWarpVideoEffect(params: ["intensity": intensity, "direction": direction])
      XCTAssertEqual(
        effect.historyOffsetsUs, (1...copies).map { TimeVideoEffects.frameOffsetUs(2 * $0) })
      XCTAssertEqual(effect.historyScale, 0.5)
      let history: [CIImage?] = (0..<copies).map { image(rampColor($0)) }
      let output = effect.render(frame, history: history, timeUs: 0, effectTimeUs: 0)
      let depth = 7 * intensity
      let difference = worst(output, { px, py in
        let t = towardsPast[direction](px, py) * depth
        func band(_ k: Double) -> Double { 1 - self.smoothstep(0.35, 0.65, abs(t - k)) }
        var color = self.frameColor(px, py).map { $0 * band(0) }
        for k in 0..<copies {
          let earlier = self.rampColor(k)(px, py)
          color = (0..<3).map { color[$0] + earlier[$0] * band(Double(k + 1)) }
        }
        return color
      }, border: 3)
      XCTAssertLessThan(difference, 0.004, "intensity \(intensity)")
    }
  }

  func testStutterHoldsTheFirstFrameOfEachHold() {
    let frame = image(frameColor)
    let history: [CIImage?] = (1...4).map { image(movedColor($0)) }
    // At 6 frames a second each hold lasts five frames: back 0, 1, 2, 3, 4.
    let effect = StutterVideoEffect(params: ["intensity": 1.0])
    XCTAssertEqual(effect.historyOffsetsUs, [33_333, 66_666, 100_000, 133_333])
    XCTAssertEqual(effect.historyScale, 1)
    for (frames, back) in [(0, 0), (3, 3), (4, 4), (5, 0), (7, 2)] {
      let output = effect.render(
        frame, history: history, timeUs: 0,
        effectTimeUs: TimeVideoEffects.frameOffsetUs(frames))
      XCTAssertTrue(output === (back == 0 ? frame : history[back - 1]), "frame \(frames)")
    }
    // A frame the clip has not played far enough back for is shown as it is.
    let early = effect.render(
      frame, history: [nil, nil, nil, nil], timeUs: 0,
      effectTimeUs: TimeVideoEffects.frameOffsetUs(3))
    XCTAssertTrue(early === frame)
  }

  func testStutterOnTheBeatOnlyHoldsFramesForHalfASecondAfterEachBeat() {
    let beat = TimeVideoEffects.frameOffsetUs(3)
    for (frames, back) in [(2, 0), (3, 0), (5, 2), (8, 0), (9, 1), (18, 0)] {
      XCTAssertEqual(
        StutterHolds.framesBack(
          intensity: 1, beatsUs: [beat], effectTimeUs: TimeVideoEffects.frameOffsetUs(frames)),
        back, "frame \(frames)")
    }
  }

  func testStutterPlaysAtTwelveFramesASecondAtTheLowestIntensity() {
    let backs = (0..<10).map {
      StutterHolds.framesBack(
        intensity: 0, beatsUs: nil, effectTimeUs: TimeVideoEffects.frameOffsetUs($0))
    }
    // Holds of three and two frames in turn, 2.5 on average.
    XCTAssertEqual(backs, [0, 1, 2, 0, 1, 0, 1, 2, 0, 1])
  }

  /// The color of `output` at the middle of the pixel `x`, `y` from the
  /// bottom left.
  private func color(_ output: CIImage, _ x: Int, _ y: Int) -> [Double] {
    var drawn = [Float](repeating: 0, count: 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: 16,
        bounds: CGRect(x: x, y: y, width: 1, height: 1), format: .RGBAf, colorSpace: nil)
    }
    return drawn.prefix(3).map(Double.init)
  }

  private func assertColor(
    _ got: [Double], _ want: [Double], _ message: String, line: UInt = #line
  ) {
    let difference = zip(got, want).map { abs($0 - $1) }.max() ?? 0
    XCTAssertLessThan(difference, 0.03, "\(message): \(got) instead of \(want)", line: line)
  }

  func testCloneTrailSpacesItsCopiesAsSet() {
    let effect = CloneTrailVideoEffect(params: ["intensity": 0.5, "spacing": 1.6])
    // Four copies, eight frames apart.
    XCTAssertEqual(effect.historyOffsetsUs, (1...4).map { TimeVideoEffects.frameOffsetUs(8 * $0) })
    XCTAssertEqual(effect.historyScale, 0.5)
    XCTAssertEqual(
      CloneTrailVideoEffect(params: [:]).historyOffsetsUs,
      (1...5).map { TimeVideoEffects.frameOffsetUs(5 * $0) }, "five copies, five frames apart")
    XCTAssertEqual(CloneTrailVideoEffect.copies(0), 2)
    XCTAssertEqual(CloneTrailVideoEffect.copies(1), 6)
    XCTAssertEqual(CloneTrailVideoEffect.interval(0.4), 2)
    XCTAssertEqual(CloneTrailVideoEffect.interval(1.8), 9)
    XCTAssertEqual(CloneTrailVideoEffect.interval(2), 9)
  }

  func testCloneTrailDrawsWhatMovedBehindTheSubjectNewestInFront() {
    // A subject moving 8 pixels to the right each copy, over a soft ramp, in
    // a colour of its own at each moment, so each copy can be told apart.
    let subjects: [[Double]] = [[1, 0, 0], [0, 1, 0], [0, 0, 1], [1, 1, 0], [0, 1, 1]]
    func background(_ px: Double, _ py: Double) -> [Double] {
      [0.3 + 0.2 * px / Double(width), 0.3 + 0.2 * py / Double(height), 0.4]
    }
    func moment(_ k: Int) -> (Double, Double) -> [Double] {
      { px, py in
        let distance = hypot(px - Double(56 - 8 * k), py - 64)
        let inside = 1 - self.smoothstep(4.5, 6, distance)
        let ground = background(px, py)
        return (0..<3).map { ground[$0] + (subjects[k][$0] - ground[$0]) * inside }
      }
    }
    let effect = CloneTrailVideoEffect(params: ["intensity": 0.5])
    let history: [CIImage?] = (1...4).map { image(moment($0)) }
    let output = effect.render(image(moment(0)), history: history, timeUs: 0, effectTimeUs: 0)

    assertColor(color(output, 56, 64), subjects[0], "the subject")
    for k in 1...4 {
      assertColor(color(output, 56 - 8 * k, 64), subjects[k], "copy \(k)")
    }
    assertColor(color(output, 52, 64), subjects[0], "the subject in front of its newest copy")
    // Halfway between two copies lies the soft edge of both half-size frames,
    // where a little of the background shows; the newer one's green still
    // covers the older one's blue.
    let between = color(output, 44, 64)
    XCTAssertGreaterThan(between[1], 0.9, "the newest copy in front of the next: \(between)")
    XCTAssertLessThan(between[2], 0.1, "the newest copy in front of the next: \(between)")
    assertColor(color(output, 40, 20), background(40.5, 20.5), "the background")
  }

  func testCloneTrailLeavesTheFrameAsItIsBeforeItFadesIn() {
    let frame = image(frameColor)
    let effect = CloneTrailVideoEffect(params: [
      "intensity": 1.0, "fadeInUs": 500_000, "durationUs": 2_000_000,
    ])
    let output = effect.render(
      frame, history: Array(repeating: image(movedColor(2)), count: 6), timeUs: 0,
      effectTimeUs: 0)
    XCTAssertTrue(output === frame)
  }

  func testTapeRewindReachesFurtherBackAsTheIntensityRises() {
    for (intensity, step) in [(0.0, 5), (0.7, 7), (1.0, 8)] {
      let effect = TapeRewindVideoEffect(params: ["intensity": intensity])
      XCTAssertEqual(
        effect.historyOffsetsUs, (1...7).map { TimeVideoEffects.frameOffsetUs(step * $0) },
        "intensity \(intensity)")
      XCTAssertEqual(effect.historyScale, 0.25)
    }
  }

  func testTapeRewindShowsEachEarlierFrameForTwoFramesThenStartsOver() {
    XCTAssertEqual(
      (0..<16).map { TapeRewindSweep.shown(Int64($0)) },
      [1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 1, 1])
    XCTAssertEqual(
      [0, 1, 2, 13, 14].map { TapeRewindSweep.burst(Int64($0)) }, [1, 0.5, 0, 0, 1])
    XCTAssertEqual(TapeRewindSweep.frame(TimeVideoEffects.frameOffsetUs(3) - 500), 3)
    XCTAssertEqual(TapeRewindSweep.frame(TimeVideoEffects.frameOffsetUs(3) - 2_000), 2)
  }

  func testTapeRewindDrawsTheEarlierFrameItsSweepShowsAsATape() {
    // A plain colour stays plain however the tape wobbles and smears it; away
    // from the tracking bands and the bottom rows it only washes out.
    func taped(_ c: [Double]) -> [Double] {
      let luma = self.luma(c)
      return c.map { ($0 + (luma - $0) * 0.25) * 0.9 + 0.05 }
    }
    let colors: [[Double]] = (0..<7).map { [Double($0) / 8, 0.75, 1 - Double($0) / 8] }
    let history: [CIImage?] = colors.map { color in image { _, _ in color } }
    let frame = image { _, _ in [1, 0, 0] }
    let effect = TapeRewindVideoEffect(params: ["intensity": 1.0])
    // Frame 5 of the sweep shows the third earlier frame; at its time the
    // bands lie around 22% and 68% of the height.
    let effectTimeUs = TimeVideoEffects.frameOffsetUs(5)
    let output = effect.render(frame, history: history, timeUs: 0, effectTimeUs: effectTimeUs)
    for y in [45, 58, 70] {
      for x in [3, 36, 68] {
        assertColor(color(output, x, y), taped(colors[2]), "at \(x), \(y)")
      }
    }
    let early = effect.render(
      frame, history: Array(repeating: nil, count: 7), timeUs: 0, effectTimeUs: effectTimeUs)
    assertColor(color(early, 36, 58), taped([1, 0, 0]), "the current frame stands in")

    let fading = TapeRewindVideoEffect(params: [
      "intensity": 1.0, "fadeInUs": 500_000, "durationUs": 2_000_000,
    ])
    XCTAssertTrue(
      fading.render(frame, history: history, timeUs: 0, effectTimeUs: 0) === frame,
      "before it fades in")
  }

  func testTapeRewindKeepsItsBrightnessAsASweepStartsOver() {
    // As a sweep starts over, the lower band tears the rows from 7% to 53% of
    // the height instead of 27% to 33%. A plain colour stays as bright in the
    // torn rows, here 38% to 43%, as anywhere else, so the jump back does not
    // flash.
    func taped(_ c: [Double]) -> [Double] {
      let luma = self.luma(c)
      return c.map { ($0 + (luma - $0) * 0.25) * 0.9 + 0.05 }
    }
    let colors: [[Double]] = (0..<7).map { [0.9, 0.85, 0.8 - Double($0) / 20] }
    let history: [CIImage?] = colors.map { color in image { _, _ in color } }
    let effect = TapeRewindVideoEffect(params: ["intensity": 1.0])
    let output = effect.render(
      image { _, _ in [1, 1, 1] }, history: history, timeUs: 0, effectTimeUs: 0)
    for y in [48, 51, 54] {
      for x in [3, 36, 68] {
        assertColor(color(output, x, y), taped(colors[0]), "at \(x), \(y)")
      }
    }
  }
}

/// The datamosh finds how the picture moved on the GPU, the same way on
/// Android, iOS and macOS, so these tests check what it does with movement
/// rather than every pixel: it carries the earliest frame along with the
/// picture, keeps it where the picture changed beyond recognition, and leaves
/// it behind where something moved away.
final class DatamoshVideoEffectTests: XCTestCase {
  private let width = 144
  private let height = 256
  private let context = CIContext(options: [.workingColorSpace: NSNull()])

  /// A soft pattern that looks different everywhere within the search's
  /// reach, so each block's match is clear, bright enough that it matches no
  /// part of ``dark``.
  private func bright(_ px: Double, _ py: Double) -> [Double] {
    [
      0.75 + 0.2 * sin(px / 9) + 0.05 * cos(py / 13), 0.75 + 0.2 * sin((px + py) / 11),
      0.75 + 0.2 * cos((px - 2 * py) / 7),
    ]
  }

  /// A dark pattern of its own, no brighter than a fifth.
  private func dark(_ px: Double, _ py: Double) -> [Double] {
    [
      0.1 + 0.08 * sin(px / 7), 0.1 + 0.08 * cos(py / 9), 0.1 + 0.08 * sin((px + py) / 5),
    ]
  }

  private func image(_ shade: (Double, Double) -> [Double]) -> CIImage {
    var pixels = [Float](repeating: 1, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width {
        let color = shade(Double(x) + 0.5, Double(y) + 0.5)
        // A bitmap's first row is the top of the image, Core Image's y = 0
        // the bottom.
        let d: Int = ((height - 1 - y) * width + x) * 4
        for k in 0..<3 { pixels[d + k] = Float(color[k]) }
      }
    }
    return CIImage(
      bitmapData: Data(bytes: pixels, count: pixels.count * 4),
      bytesPerRow: width * 16,
      size: CGSize(width: width, height: height),
      format: .RGBAf,
      colorSpace: nil)
  }

  /// `output`'s pixels, bottom row first, as red, green and blue.
  private func pixels(_ output: CIImage) -> [Double] {
    var drawn = [Float](repeating: 0, count: width * height * 4)
    drawn.withUnsafeMutableBytes {
      context.render(
        output, toBitmap: $0.baseAddress!, rowBytes: width * 16,
        bounds: CGRect(x: 0, y: 0, width: width, height: height), format: .RGBAf,
        colorSpace: nil)
    }
    var rgb = [Double](repeating: 0, count: width * height * 3)
    for y in 0..<height {
      for x in 0..<width {
        for k in 0..<3 {
          rgb[(y * width + x) * 3 + k] = Double(drawn[((height - 1 - y) * width + x) * 4 + k])
        }
      }
    }
    return rgb
  }

  /// The mean difference of `drawn` from `expected` over the pixels in
  /// `xs` and `ys`.
  private func meanDifference(
    _ drawn: [Double], _ expected: (Double, Double) -> [Double], xs: Range<Int>, ys: Range<Int>
  ) -> Double {
    var sum: Double = 0
    for y in ys {
      for x in xs {
        let want = expected(Double(x) + 0.5, Double(y) + 0.5)
        for k in 0..<3 { sum += abs(drawn[(y * width + x) * 3 + k] - want[k]) }
      }
    }
    return sum / Double(xs.count * ys.count * 3)
  }

  private func luma(_ drawn: [Double], xs: Range<Int>, ys: Range<Int>) -> Double {
    var sum: Double = 0
    for y in ys {
      for x in xs {
        let i = (y * width + x) * 3
        sum += drawn[i] * 0.299 + drawn[i + 1] * 0.587 + drawn[i + 2] * 0.114
      }
    }
    return sum / Double(xs.count * ys.count)
  }

  func testReadsThreeEarlierFramesUpToTwelveBackWhole() {
    func offsets(_ intensity: Double) -> [Int64] {
      DatamoshVideoEffect(params: ["intensity": intensity]).historyOffsetsUs
    }
    XCTAssertEqual(offsets(0), [1, 2, 3].map(TimeVideoEffects.frameOffsetUs))
    XCTAssertEqual(offsets(0.5), [3, 5, 8].map(TimeVideoEffects.frameOffsetUs))
    XCTAssertEqual(offsets(1), [4, 8, 12].map(TimeVideoEffects.frameOffsetUs))
    XCTAssertEqual(DatamoshVideoEffect(params: ["intensity": 1]).historyScale, 1)
  }

  func testSplitsTheFrameIntoAboutSquareBlocksSixtyAlongTheLongerSide() {
    XCTAssertTrue(DatamoshVideoEffect.grid(width: 1080, height: 1920) == (34, 60))
    XCTAssertTrue(DatamoshVideoEffect.grid(width: 1920, height: 1080) == (60, 34))
    XCTAssertTrue(DatamoshVideoEffect.grid(width: 10, height: 4000) == (1, 60))
  }

  func testCarriesTheEarliestFrameAlongWithAPictureThatMoves() {
    // The picture moves 6 pixels to the left and 4 up each frame.
    func back(_ k: Int) -> (Double, Double) -> [Double] {
      { px, py in self.bright(px + Double(6 * k), py - Double(4 * k)) }
    }
    let effect = DatamoshVideoEffect(params: ["intensity": 0])
    let output = effect.render(
      image(back(0)), history: [image(back(1)), image(back(2)), image(back(3))], timeUs: 0,
      effectTimeUs: 0)
    // Away from the edges, where the earliest frame has no picture to carry.
    let xs = 32..<(width - 32)
    let ys = 32..<(height - 32)
    let drawn = pixels(output)
    let carried = meanDifference(drawn, back(0), xs: xs, ys: ys)
    let reference = meanDifference(pixels(image(back(3))), back(0), xs: xs, ys: ys)

    // Blocks whose match is too poor to trust stay where they are, so a
    // smooth pattern like this one is carried along only in part.
    XCTAssertGreaterThan(reference, 0.05)
    XCTAssertLessThan(carried, 0.5 * reference)
  }

  func testKeepsTheEarliestFrameWhereThePictureChangedBeyondRecognition() {
    // A cut: the earlier frames show another picture, which stays still.
    let effect = DatamoshVideoEffect(params: ["intensity": 0.5])
    let output = effect.render(
      image(bright), history: [image(dark), image(dark), image(dark)], timeUs: 0,
      effectTimeUs: 0)

    XCTAssertLessThan(
      meanDifference(pixels(output), dark, xs: 0..<width, ys: 0..<height), 0.003)
  }

  func testLeavesWhatMovedAwayBehindWhereItWas() {
    // A bright patch 40 pixels wide moves 8 pixels to the right each frame
    // over a dark background that stays still.
    func back(_ k: Int) -> (Double, Double) -> [Double] {
      { px, py in
        let left = Double(80 - 8 * k)
        let inside = px >= left && px < left + 40 && py >= 108 && py < 148
        return inside ? self.bright(px - left, py) : self.dark(px, py)
      }
    }
    let effect = DatamoshVideoEffect(params: ["intensity": 0])
    let output = effect.render(
      image(back(0)), history: [image(back(1)), image(back(2)), image(back(3))], timeUs: 0,
      effectTimeUs: 0)
    // Where the patch was three frames ago and the background shows now.
    let trail = (xs: 60..<72, ys: 116..<140)
    let drawn = pixels(output)

    XCTAssertLessThan(luma(pixels(image(back(0))), xs: trail.xs, ys: trail.ys), 0.25)
    XCTAssertGreaterThan(luma(drawn, xs: trail.xs, ys: trail.ys), 0.45)
    // Where the patch is now, it shows.
    XCTAssertLessThan(meanDifference(drawn, back(0), xs: 88..<112, ys: 116..<140), 0.05)
  }

  func testShowsTheFrameBeforeTheClipHasPlayedFarEnoughOrAtTheStartOfAFadeIn() {
    let frame = image(bright)
    let missing = DatamoshVideoEffect(params: ["intensity": 1]).render(
      frame, history: [nil, nil, nil], timeUs: 0, effectTimeUs: 0)
    XCTAssertLessThan(
      meanDifference(pixels(missing), bright, xs: 0..<width, ys: 0..<height), 0.003)
    let fadingIn = DatamoshVideoEffect(params: [
      "intensity": 1, "fadeInUs": 500_000, "durationUs": 2_000_000,
    ])
    let output = fadingIn.render(
      frame, history: [image(dark), image(dark), image(dark)], timeUs: 0, effectTimeUs: 0)
    XCTAssertTrue(output === frame)
  }
}

final class CameraPurposeLocalizationTests: XCTestCase {
  func testEveryDeclaredLanguageBundlesItsOwnCameraPurpose() throws {
    let app = Bundle.main
    let languages = try XCTUnwrap(
      app.object(forInfoDictionaryKey: "CFBundleLocalizations") as? [String]
    )
    XCTAssertFalse(languages.isEmpty)
    let resources = try XCTUnwrap(app.resourceURL)
    let english = try XCTUnwrap(
      app.infoDictionary?["NSCameraUsageDescription"] as? String
    )

    for language in languages {
      // Read the exact resource, so Bundle's fallback cannot hide a missing file.
      let directory = resources.appendingPathComponent("\(language).lproj")
      let data = try Data(contentsOf: directory.appendingPathComponent("InfoPlist.strings"))
      let values = try XCTUnwrap(
        PropertyListSerialization.propertyList(from: data, format: nil) as? [String: String]
      )
      let purpose = try XCTUnwrap(values["NSCameraUsageDescription"], language)
      XCTAssertFalse(purpose.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, language)
      let localized = try XCTUnwrap(Bundle(url: directory))
      XCTAssertEqual(
        localized.localizedString(forKey: "NSCameraUsageDescription", value: nil, table: "InfoPlist"),
        purpose,
        language
      )
      if language == "en" {
        XCTAssertEqual(purpose, english)
      } else {
        XCTAssertNotEqual(purpose, english, language)
      }
    }
  }
}

/// The error details the Zendesk bridge hands Dart when the iOS SDK fails to
/// create a ticket. Dart retries on `authFailed` with the `expectedAuth`
/// identity type, keeps `networkError` out of crash reports and gives up on an
/// HTTP 4xx refusal, so a wrong flag here either loses a report or resends it
/// on every sweep. The errors are built in the shape the SDK raises them.
final class ZendeskCreateTicketErrorDetailsTests: XCTestCase {
  private func sdkError(
    _ domain: String,
    _ code: Int,
    _ userInfo: [String: Any] = [:]
  ) -> NSError {
    NSError(domain: domain, code: code, userInfo: userInfo)
  }

  func testTicketApiRefusalCarriesItsStatus() {
    let details = zendeskCreateTicketErrorDetails(
      sdkError(ZendeskSdkErrorDomain.http, 422),
      identity: "jwt"
    )

    XCTAssertEqual(details["status"] as? Int, 422)
    XCTAssertEqual(details["authFailed"] as? Bool, false)
    XCTAssertEqual(details["networkError"] as? Bool, false)
    XCTAssertNil(details["expectedAuth"])
    XCTAssertEqual(details["errorDomain"] as? String, "com.zendesk.sdk")
    XCTAssertEqual(details["errorCode"] as? Int, 422)
    XCTAssertEqual(details["identity"] as? String, "jwt")
  }

  func testTicketApi401IsAnAuthFailureForTheHeldType() {
    let details = zendeskCreateTicketErrorDetails(
      sdkError(ZendeskSdkErrorDomain.http, 401),
      identity: "jwt"
    )

    XCTAssertEqual(details["status"] as? Int, 401)
    XCTAssertEqual(details["authFailed"] as? Bool, true)
    XCTAssertEqual(details["expectedAuth"] as? String, "jwt")
  }

  func testFailedTokenExchangeIsAnAuthFailureWithTheExchangeStatus() {
    let details = zendeskCreateTicketErrorDetails(
      sdkError(ZendeskSdkErrorDomain.tokenExchange, 1000, ["HTTP Status code": 401]),
      identity: "jwt"
    )

    XCTAssertEqual(details["status"] as? Int, 401)
    XCTAssertEqual(details["authFailed"] as? Bool, true)
    XCTAssertEqual(details["expectedAuth"] as? String, "jwt")
  }

  func testIdentityOfTheWrongTypeExpectsTheOtherType() {
    let mismatch = sdkError(
      ZendeskSdkErrorDomain.identityCheck,
      ZendeskSdkErrorDomain.identityMismatchCode
    )

    let anonymous = zendeskCreateTicketErrorDetails(mismatch, identity: "anonymous")
    let jwt = zendeskCreateTicketErrorDetails(mismatch, identity: "jwt")

    XCTAssertEqual(anonymous["authFailed"] as? Bool, true)
    XCTAssertEqual(anonymous["status"] as? Int, -1)
    XCTAssertEqual(anonymous["expectedAuth"] as? String, "jwt")
    XCTAssertEqual(jwt["expectedAuth"] as? String, "anonymous")
  }

  func testMissingSettingsIsNotAnAuthFailure() {
    // The SDK raises 808 when it could not load its settings, including when
    // the settings request failed offline. Another identity cannot help.
    let details = zendeskCreateTicketErrorDetails(
      sdkError(ZendeskSdkErrorDomain.identityCheck, 808),
      identity: "jwt"
    )

    XCTAssertEqual(details["authFailed"] as? Bool, false)
    XCTAssertNil(details["expectedAuth"])
    XCTAssertEqual(details["errorCode"] as? Int, 808)
  }

  func testOfflineIsANetworkErrorEvenDuringTheTokenExchange() {
    let offline = sdkError(NSURLErrorDomain, NSURLErrorNotConnectedToInternet)
    let exchange = sdkError(
      ZendeskSdkErrorDomain.tokenExchange,
      1000,
      [NSUnderlyingErrorKey: offline]
    )

    for error in [offline, exchange] {
      let details = zendeskCreateTicketErrorDetails(error, identity: "jwt")
      XCTAssertEqual(details["networkError"] as? Bool, true, "\(error.domain)")
      XCTAssertEqual(details["authFailed"] as? Bool, false, "\(error.domain)")
      XCTAssertNil(details["expectedAuth"], "\(error.domain)")
    }
  }

  func testNoIdentityNamesNoExpectedType() {
    let details = zendeskCreateTicketErrorDetails(
      sdkError(ZendeskSdkErrorDomain.access, 0),
      identity: nil
    )

    XCTAssertEqual(details["authFailed"] as? Bool, true)
    XCTAssertNil(details["expectedAuth"])
    XCTAssertNil(details["identity"])
  }
}

/// What the camera's Live Activity shows comes from the map the recorder
/// publishes for remote controls. A misread key leaves the Activity at
/// `00:00` with no error anywhere.
@available(iOS 16.2, *)
final class RecorderActivityContentStateTests: XCTestCase {
  func testReadsRecordedTimeWhileNoTakeRuns() {
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 3900, "budgetMs": 6300, "modeName": "Capture"]
    )

    XCTAssertEqual(state.recordedDuration, 3.9, accuracy: 0.001)
    XCTAssertFalse(state.isRecording)
    XCTAssertNil(state.timerStart)
    XCTAssertEqual(state.durationLabel, "00:03")
  }

  func testTimerStartsBeforeTheTakeByTheTimeAlreadyRecorded() {
    let takeStartedAtMs: Double = 1_800_000_000_000
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 2000, "activeTakeStartedAtMs": takeStartedAtMs]
    )

    XCTAssertTrue(state.isRecording)
    XCTAssertEqual(
      state.timerStart,
      Date(timeIntervalSince1970: takeStartedAtMs / 1000 - 2)
    )
  }

  func testATakeThatIsNotRunningArrivesAsNull() {
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 1000, "activeTakeStartedAtMs": NSNull()]
    )

    XCTAssertFalse(state.isRecording)
  }

  func testAnIntervalCaptureShowsAsActiveWithoutCountingTime() {
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 0, "shutterActive": true]
    )

    XCTAssertTrue(state.isShutterActive)
    XCTAssertFalse(state.isRecording)
    XCTAssertNil(state.timerStart)
  }

  func testAnIdleShutterIsReadFromTheRecorder() {
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 1000, "shutterActive": false]
    )

    XCTAssertFalse(state.isShutterActive)
  }

  func testARunningTakeShowsAsActiveWhenTheRecorderSendsNoShutterState() {
    let state = RecorderActivityAttributes.ContentState(
      recorderState: ["recordedMs": 0, "activeTakeStartedAtMs": 1_800_000_000_000.0]
    )

    XCTAssertTrue(state.isShutterActive)
  }
}

@MainActor
final class OpenDivineCameraIntentTests: XCTestCase {
  func testPerformOpensTheCameraWidgetLink() async throws {
    let appOpenURL = OpenDivineCameraIntent.openURL
    defer { OpenDivineCameraIntent.openURL = appOpenURL }
    var openedURLs: [URL] = []
    OpenDivineCameraIntent.openURL = { openedURLs.append($0) }

    _ = try await OpenDivineCameraIntent().perform()

    // The quick-actions plugin routes only this link to the camera.
    XCTAssertEqual(openedURLs, [URL(string: "divine://quick-action/camera")!])
  }
}

final class EffectFadeTests: XCTestCase {
  private func fade(_ fadeInUs: Int64, _ fadeOutUs: Int64, durationUs: Int64?) -> EffectFade {
    var params: [String: Any] = ["fadeInUs": fadeInUs, "fadeOutUs": fadeOutUs]
    if let durationUs { params["durationUs"] = durationUs }
    return EffectFade.read(params)
  }

  func testAnEffectWithoutAFadeShowsInFullThroughoutItsWindow() {
    let none = EffectFade.read(["intensity": 0.7])

    XCTAssertTrue(none.isNone)
    for t: Int64 in [0, 500_000, 3_000_000] { XCTAssertEqual(none.at(t), 1) }
  }

  func testGrowsFromNothingOverTheFadeInAlongAnEaseInOutCurve() {
    let fadeIn = fade(1_000_000, 0, durationUs: 3_000_000)

    XCTAssertEqual(fadeIn.at(0), 0)
    XCTAssertEqual(fadeIn.at(250_000), 0.15625, accuracy: 1e-9)
    XCTAssertEqual(fadeIn.at(500_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(fadeIn.at(1_000_000), 1)
    XCTAssertEqual(fadeIn.at(2_999_999), 1)
  }

  func testShrinksToNothingOverTheFadeOutAtTheEndOfItsWindow() {
    let fadeOut = fade(0, 1_000_000, durationUs: 3_000_000)

    XCTAssertEqual(fadeOut.at(2_000_000), 1)
    XCTAssertEqual(fadeOut.at(2_500_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(fadeOut.at(3_000_000), 0)
  }

  func testShrinksFadesThatOutlastTheWindowUntilTheyMeet() {
    // 3 s in and 1 s out over 2 s: 1.5 s in, 0.5 s out.
    let fades = fade(3_000_000, 1_000_000, durationUs: 2_000_000)

    XCTAssertEqual(fades.at(750_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(fades.at(1_500_000), 1, accuracy: 1e-9)
    XCTAssertEqual(fades.at(1_750_000), 0.5, accuracy: 1e-9)
  }

  func testCannotFadeOutWithoutKnowingWhereTheWindowEnds() {
    let fades = fade(1_000_000, 1_000_000, durationUs: nil)

    XCTAssertEqual(fades.at(500_000), 0.5, accuracy: 1e-9)
    XCTAssertEqual(fades.at(60_000_000), 1)
  }

  func testFollowsTheSoundLevelsBetweenTheirStepsAndHoldsTheLastOne() {
    let sound = EffectFade.read([
      "soundLevels": [0.0, 1.0, 0.5], "soundLevelStepUs": 100_000,
    ])

    XCTAssertFalse(sound.isNone)
    XCTAssertEqual(sound.at(0), 0)
    XCTAssertEqual(sound.at(25_000), 0.25, accuracy: 1e-9)
    XCTAssertEqual(sound.at(100_000), 1, accuracy: 1e-9)
    XCTAssertEqual(sound.at(150_000), 0.75, accuracy: 1e-9)
    XCTAssertEqual(sound.at(5_000_000), 0.5, accuracy: 1e-9)
  }

  func testScalesItsFadesByTheSoundLevels() {
    let both = EffectFade.read([
      "fadeInUs": 1_000_000, "durationUs": 3_000_000,
      "soundLevels": [0.5], "soundLevelStepUs": 16_666,
    ])

    XCTAssertEqual(both.at(500_000), 0.25, accuracy: 1e-9)
    XCTAssertEqual(both.at(2_000_000), 0.5, accuracy: 1e-9)
  }

  func testIgnoresSoundLevelsWithoutAStep() {
    let sound = EffectFade.read(["soundLevels": [0.0, 0.0]])

    XCTAssertTrue(sound.isNone)
    XCTAssertEqual(sound.at(0), 1)
  }
}

/// The editor preview draws Divine's shader effects and the echo straight in
/// Metal (`MetalFrameEffectRenderer`), while the export draws them through
/// Core Image. These tests draw each kind of effect both ways over the same
/// frames and check the two match, so a kernel bound differently, a texture
/// read upside down or a pass left out on one side fails.
final class MetalPreviewEffectTests: XCTestCase {
  private let width = 144
  private let height = 256
  private let context = VideoFrameEffectProcessor.makeRenderContext()
  private lazy var renderer: MetalFrameEffectRenderer = {
    let context = self.context
    return MetalFrameEffectRenderer(device: MTLCreateSystemDefaultDevice()!) { image, buffer in
      context.render(image, to: buffer)
    }!
  }()

  /// Red and green hold each pixel's position, so an offset or a flip shows;
  /// blue is a checkerboard, so edges and dots show.
  private func frame() -> CVPixelBuffer {
    buffer(width: width, height: height) { x, y in
      [Double(x) / Double(width), Double(y) / Double(height), (x / 12 + y / 12) % 2 == 0 ? 0 : 1]
    }
  }

  /// A soft earlier frame that differs from `frame()` everywhere.
  private func earlier(_ k: Int, scale: Double = 1) -> CVPixelBuffer {
    let w = Int(Double(width) * scale)
    let h = Int(Double(height) * scale)
    return buffer(width: w, height: h) { x, y in
      let px = Double(x) / scale
      let py = Double(y) / scale
      return [
        0.5 + 0.4 * sin(px / 17 + Double(k)), 0.5 + 0.4 * cos(py / 23 - Double(k)),
        0.5 + 0.4 * sin((px + 2 * py) / 29),
      ]
    }
  }

  func testPlainKernelDrawsWhatCoreImageDraws() throws {
    try assertSameBothWays(ComicVideoEffect(params: ["intensity": 1.0]))
  }

  func testKernelWithPassesDrawsWhatCoreImageDraws() throws {
    try assertSameBothWays(LensFlareVideoEffect(params: ["intensity": 1.0]))
  }

  func testKernelReadingAnImageDrawsWhatCoreImageDraws() throws {
    XCTAssertNotNil(AsciiVideoEffect.glyphs(), "The app carries the glyph atlas")
    try assertSameBothWays(AsciiVideoEffect(params: ["intensity": 1.0]))
  }

  func testKernelReadingEarlierFramesDrawsWhatCoreImageDraws() throws {
    let effect = TimeSplitVideoEffect(params: ["intensity": 1.0])
    try assertSameBothWays(effect, history: [earlier(0), earlier(1)])
  }

  func testEchoDrawsWhatCoreImageDraws() throws {
    let effect = EchoVideoEffect(params: ["intensity": 1.0])
    XCTAssertEqual(effect.historyOffsetsUs.count, 7)
    // Copies the clip has not played far enough back for yet are skipped.
    let history: [CVPixelBuffer?] = (0..<7).map { $0 < 4 ? earlier($0, scale: 0.5) : nil }
    try assertSameBothWays(effect, history: history)
  }

  func testChainedEffectsDrawWhatCoreImageDraws() throws {
    let comic = ComicVideoEffect(params: ["intensity": 1.0])
    let leak = LightLeakVideoEffect(params: ["intensity": 1.0])
    let source = frame()
    let timeUs: Int64 = 1_500_000
    let first = comic.render(
      CIImage(cvPixelBuffer: source), history: [], timeUs: timeUs, effectTimeUs: timeUs)
    let both = leak.render(first, history: [], timeUs: timeUs, effectTimeUs: timeUs)
    let expected = try pixels(rendering: both)

    let output = buffer(width: width, height: height) { _, _ in [0, 0, 0] }
    let steps: [MetalFrameEffectRenderer.Step] = [comic, leak].map {
      .init(effect: $0, history: [], timeUs: timeUs, effectTimeUs: timeUs)
    }
    XCTAssertEqual(renderer.draw(steps, over: source, into: output), .drawn)
    assertClose(pixels(of: output), expected)
  }

  func testLeavesTheFrameAloneWhenNoEffectDraws() {
    let source = frame()
    let output = buffer(width: width, height: height) { _, _ in [0, 0, 0] }
    let step = MetalFrameEffectRenderer.Step(
      effect: ComicVideoEffect(params: ["intensity": 0.0]), history: [], timeUs: 0,
      effectTimeUs: 0)
    XCTAssertEqual(renderer.draw([step], over: source, into: output), .unchanged)
  }

  func testFailsWhenAnEffectCannotDrawWithMetal() {
    let source = frame()
    let output = buffer(width: width, height: height) { _, _ in [0, 0, 0] }
    // The comic draws first, so a failure after it must not hand over a
    // frame missing the second effect.
    let effects: [MetalVideoFrameEffect] = [
      ComicVideoEffect(params: ["intensity": 1.0]), FailingMetalEffect(),
    ]
    let steps = effects.map {
      MetalFrameEffectRenderer.Step(effect: $0, history: [], timeUs: 0, effectTimeUs: 0)
    }
    XCTAssertEqual(renderer.draw(steps, over: source, into: output), .failed)
  }

  // MARK: Drawn at the size the preview shows

  /// The preview draws effects at the size the video shows on screen. Every
  /// effect that allows it has to look the same that way as drawn at the
  /// frame's size and shown smaller: each length it measures in pixels is a
  /// pixel of the frame, not of the smaller texture.
  func testEveryEffectLooksTheSameDrawnSmaller() throws {
    let ids = VideoFrameEffects.registeredIds.sorted()
    XCTAssertGreaterThan(ids.count, 40, "The app registered its effects")
    let shader = FileManager.default.temporaryDirectory
      .appendingPathComponent("drawn_smaller_\(UUID().uuidString).metal")
    defer { try? FileManager.default.removeItem(at: shader) }
    try "vec3 effect(vec2 p) { return tap(p + 24.0 * sin(p.yx / 60.0)).brg; }"
      .write(to: shader, atomically: true, encoding: .utf8)
    // Effects that need more than an intensity to draw: an emoji's picture, a
    // loaded effect's shader, and a strike or hit shortly before 1.5 s.
    let params: [String: Any] = [
      "intensity": 1.0, "emoji": ["text": "🍕", "image": emojiPng()],
      "shaderPath": shader.path,
      "strikesUs": [1_400_000],
      "bolts": [Double](repeating: 0.5, count: LightningStrikes.boltValues),
    ]
    let source = blockMeans(of: wholeFrame)
    var compared = 0
    var silent: [String] = []
    var wholeOnly: [String] = []
    for id in ids {
      guard let make = VideoFrameEffects.factory(for: id),
        make(params) is MetalVideoFrameEffect
      else { continue }
      let effect = { make(params) as! MetalVideoFrameEffect }
      guard effect().drawsSmaller else {
        wholeOnly.append(id)
        continue
      }
      // Some effects start or end their show partway, so the first of these
      // times they draw at is compared.
      let drawn = [1_500_000, 500_000, 3_000_000, 6_000_000].lazy.compactMap {
        (timeUs: Int64) in self.draw(effect(), at: 1, timeUs: timeUs).map { (timeUs, $0) }
      }.first
      guard let (timeUs, whole) = drawn else {
        silent.append(id)
        continue
      }
      let wholeMeans = blockMeans(of: whole)
      XCTAssertGreaterThan(
        zip(wholeMeans.fine, source.fine).map { abs($0 - $1) }.max() ?? 0, 8,
        "\(id) changes the frame")
      for scale in [0.5, 0.625] {
        let small = try XCTUnwrap(
          draw(effect(), at: scale, timeUs: timeUs), "\(id) draws at \(scale)")
        let off = sizeDifference(blockMeans(of: small), wholeMeans)
        XCTAssertLessThan(off.coarse, 8, "\(id) at \(scale): \(off)")
        XCTAssertLessThan(off.fine, 0.01, "\(id) at \(scale): \(off)")
      }
      compared += 1
    }
    XCTAssertEqual(silent, [], "Effects that drew nothing")
    XCTAssertGreaterThan(compared, 30, "Most effects draw with Metal")
    // Their detail is finer than a pixel of a smaller picture; see each
    // effect's drawsSmaller.
    XCTAssertEqual(wholeOnly, ["divine.datamosh", "divine.pixelSort"])
  }

  /// A spatial effect must sample the same full-size picture whether it is
  /// alone or follows another effect. Fine detail in imported footage can
  /// become a whole pane's colour, so reducing that input changes large parts
  /// of the picture, not just details too small to show on screen.
  func testSpatialEffectSamplesTheWholeFrameWhenDrawnSmaller() throws {
    try assertSpatialChainMatches([
      StainedGlassVideoEffect(params: ["intensity": 1.0]),
    ])
  }

  func testSpatialEffectSamplesTheWholeIntermediateWhenDrawnSmaller() throws {
    try assertSpatialChainMatches([
      LightLeakVideoEffect(params: ["intensity": 0.01]),
      StainedGlassVideoEffect(params: ["intensity": 1.0]),
    ])
  }

  func testBlueprintKeepsGridLinesVisibleWhenDrawnSmaller() throws {
    // 720x1280 at default density has even grid spacing (g = 30, w = 1). At
    // scale 0.5 (step = 2), output pixel centres land on odd frame coordinates
    // while every grid line sits on an even coordinate; box-filtered coverage
    // keeps the central major axis visibly brighter than neighbouring paper.
    let source = fill(blank(width: 720, height: 1280)) { _, _ in (0.5, 0.5, 0.5) }
    let effect = BlueprintVideoEffect(params: ["intensity": 1.0, "sensitivity": 0])
    let small = try XCTUnwrap(drawChain([effect], over: source, at: 0.5))
    CVPixelBufferLockBaseAddress(small, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(small, .readOnly) }
    let base = try XCTUnwrap(CVPixelBufferGetBaseAddress(small))
      .assumingMemoryBound(to: UInt8.self)
    let stride = CVPixelBufferGetBytesPerRow(small)
    func red(_ x: Int, _ y: Int) -> Int {
      Int(base[y * stride + x * 4 + 2])
    }
    let row = 325
    XCTAssertGreaterThan(
      red(180, row), red(184, row) + 8,
      "central blueprint grid line should remain visible at 0.5 preview scale")
  }

  private func assertSpatialChainMatches(_ effects: [MetalVideoFrameEffect]) throws {
    let source = fill(blank(width: wholeWidth, height: wholeHeight)) { u, _ in
      let shade = Int(u * Double(self.wholeWidth)) % 2 == 0 ? 0.0 : 1.0
      return (shade, shade, shade)
    }
    let whole = try XCTUnwrap(drawChain(effects, over: source, at: 1))
    let small = try XCTUnwrap(drawChain(effects, over: source, at: 0.5))
    let off = sizeDifference(blockMeans(of: small), blockMeans(of: whole))
    XCTAssertLessThan(off.coarse, 8, "The spatial effect changed its pane colours: \(off)")
    XCTAssertLessThan(off.fine, 0.01, "The spatial effect changed its pane colours: \(off)")
  }

  private func drawChain(
    _ effects: [MetalVideoFrameEffect], over source: CVPixelBuffer, at scale: Double
  ) -> CVPixelBuffer? {
    let output = blank(
      width: Int((Double(CVPixelBufferGetWidth(source)) * scale).rounded()),
      height: Int((Double(CVPixelBufferGetHeight(source)) * scale).rounded()))
    let steps = effects.map {
      MetalFrameEffectRenderer.Step(
        effect: $0, history: [], timeUs: 1_500_000, effectTimeUs: 1_500_000)
    }
    guard renderer.draw(steps, over: source, into: output) == .drawn else { return nil }
    return output
  }

  /// An effect that draws a size in its texture's own pixels instead of the
  /// frame's grows with the frame when drawn smaller, which the comparison
  /// catches by far.
  func testAnEffectMeasuringInItsTexturesPixelsLooksDifferentDrawnSmaller() throws {
    let whole = try XCTUnwrap(draw(TextureSizedDiskEffect(), at: 1))
    let small = try XCTUnwrap(draw(TextureSizedDiskEffect(), at: 0.5))
    let off = sizeDifference(blockMeans(of: small), blockMeans(of: whole))
    XCTAssertGreaterThan(off.coarse, 40, "\(off)")
    XCTAssertGreaterThan(off.fine, 0.05, "\(off)")
  }

  /// Draws a white disk 200 of its texture's pixels wide around the middle,
  /// the mistake every effect must avoid.
  private final class TextureSizedDiskEffect: MetalVideoFrameEffect {
    let historyOffsetsUs: [Int64] = []
    let historyScale = 1.0

    func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
      -> CIImage
    { image }

    func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
      let library = try commandBuffer.device.makeLibrary(
        source: """
          #include <metal_stdlib>
          using namespace metal;
          kernel void disk(
            texture2d<float, access::sample> source [[texture(0)]],
            texture2d<float, access::write> target [[texture(1)]],
            uint2 gid [[thread_position_in_grid]]
          ) {
            uint2 size = uint2(target.get_width(), target.get_height());
            if (gid.x >= size.x || gid.y >= size.y) return;
            constexpr sampler linear(coord::normalized, filter::linear);
            float2 at = float2(gid) + 0.5;
            float2 middle = float2(size) / 2.0;
            bool inside = distance(at, middle) < 200.0;
            target.write(inside ? float4(1.0) : source.sample(linear, at / float2(size)), gid);
          }
          """, options: nil)
      let pipeline = try commandBuffer.device.makeComputePipelineState(
        function: library.makeFunction(name: "disk")!)
      let encoder = commandBuffer.makeComputeCommandEncoder()!
      encoder.setComputePipelineState(pipeline)
      encoder.setTexture(frame.source, index: 0)
      encoder.setTexture(frame.target, index: 1)
      encoder.dispatchThreads(
        MTLSize(width: frame.target.width, height: frame.target.height, depth: 1),
        threadsPerThreadgroup: MTLSize(width: 8, height: 8, depth: 1))
      encoder.endEncoding()
      return true
    }
  }

  /// The size of the video the comparison draws over, the largest the
  /// editor takes.
  private let wholeWidth = 1080
  private let wholeHeight = 1920

  /// The picture the comparison draws over: `frame()`'s colours across the
  /// whole video, its squares 90 pixels wide with edges about 4 pixels soft,
  /// as a camera's are. A hard edge one pixel wide would have an effect that
  /// samples single points, such as pixelate, pick a different colour once
  /// the frame is scaled down, which no camera picture shows.
  private lazy var wholeFrame: CVPixelBuffer = fill(
    blank(width: wholeWidth, height: wholeHeight)
  ) { u, v in
    (u, v, 0.5 + 0.5 * min(1, max(-1, 14 * sin(.pi * u * 12) * sin(.pi * v * 21))))
  }

  /// Soft earlier frames that differ from the frame everywhere, by number
  /// and size.
  private var earlierFrames: [String: CVPixelBuffer] = [:]

  private func sizedEarlier(_ k: Int, width: Int, height: Int) -> CVPixelBuffer {
    let key = "\(k) \(width)x\(height)"
    if let kept = earlierFrames[key] { return kept }
    let made = fill(blank(width: width, height: height)) { u, v in
      (
        0.5 + 0.4 * sin(u * 9 + Double(k)), 0.5 + 0.4 * cos(v * 11 - Double(k)),
        0.5 + 0.4 * sin((u + 2 * v) * 5)
      )
    }
    earlierFrames[key] = made
    return made
  }

  /// `effect` drawn over the whole frame at `timeUs` into `scale` times its
  /// size, as the preview draws it; `nil` when it did not draw.
  private func draw(
    _ effect: MetalVideoFrameEffect, at scale: Double, timeUs: Int64 = 1_500_000
  ) -> CVPixelBuffer? {
    let history: [CVPixelBuffer?] = effect.historyOffsetsUs.indices.map { k in
      sizedEarlier(
        k, width: max(1, Int((Double(wholeWidth) * effect.historyScale).rounded())),
        height: max(1, Int((Double(wholeHeight) * effect.historyScale).rounded())))
    }
    let output = blank(
      width: Int((Double(wholeWidth) * scale).rounded()),
      height: Int((Double(wholeHeight) * scale).rounded()))
    let step = MetalFrameEffectRenderer.Step(
      effect: effect, history: history, timeUs: timeUs, effectTimeUs: timeUs)
    guard renderer.draw([step], over: wholeFrame, into: output) == .drawn else { return nil }
    return output
  }

  /// How far a picture drawn smaller lies from the one drawn at the frame's
  /// size, by their `blockMeans(of:)`: `coarse`, the largest difference of
  /// any colour channel's mean over a coarse block, out of 255; `fine`, the
  /// share of fine blocks with a channel's mean more than 24 apart.
  ///
  /// Comparing means rather than pixels lets an effect's grain, drawn anew
  /// at every point, come out different point by point.
  private func sizeDifference(_ small: BlockMeans, _ whole: BlockMeans)
    -> (coarse: Double, fine: Double)
  {
    let coarse = zip(small.coarse, whole.coarse).map { abs($0 - $1) }.max() ?? 0
    let fine = zip(small.fine, whole.fine).map { abs($0 - $1) }
    let blocksOff = stride(from: 0, to: fine.count, by: 3).filter { i in
      fine[i..<i + 3].contains { $0 > 24 }
    }
    return (coarse, Double(blocksOff.count) / Double(fine.count / 3))
  }

  /// Each colour channel's mean over the blocks of a coarse 12×16 grid, a
  /// tenth of the video's width, and of a fine 36×64 one, block by block.
  private struct BlockMeans {
    let coarse: [Double]
    let fine: [Double]
  }

  private func blockMeans(of buffer: CVPixelBuffer) -> BlockMeans {
    let (columns, rows) = (36, 64)
    let width = CVPixelBufferGetWidth(buffer)
    let height = CVPixelBufferGetHeight(buffer)
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    let columnOf = (0..<width).map { $0 * columns / width }
    var sums = [Int](repeating: 0, count: columns * rows * 3)
    var counts = [Int](repeating: 0, count: columns * rows)
    for y in 0..<height {
      let row = base + y * rowBytes
      let block = y * rows / height * columns
      for x in 0..<width {
        let b = block + columnOf[x]
        let p = row + x * 4
        // BGRA: red, green and blue in that order.
        sums[b * 3] += Int(p[2])
        sums[b * 3 + 1] += Int(p[1])
        sums[b * 3 + 2] += Int(p[0])
        counts[b] += 1
      }
    }
    let fine = sums.indices.map { Double(sums[$0]) / Double(max(1, counts[$0 / 3])) }
    // Each coarse block is 3×4 fine ones.
    var coarseSums = [Int](repeating: 0, count: 12 * 16 * 3)
    var coarseCounts = [Int](repeating: 0, count: 12 * 16)
    for b in 0..<columns * rows {
      let coarse = (b / columns / 4) * 12 + (b % columns) / 3
      for c in 0..<3 { coarseSums[coarse * 3 + c] += sums[b * 3 + c] }
      coarseCounts[coarse] += counts[b]
    }
    let coarse = coarseSums.indices.map {
      Double(coarseSums[$0]) / Double(max(1, coarseCounts[$0 / 3]))
    }
    return BlockMeans(coarse: coarse, fine: fine)
  }

  /// A BGRA buffer the GPU can read and write, its pixels unset.
  private func blank(width: Int, height: Int) -> CVPixelBuffer {
    var made: CVPixelBuffer?
    let attributes: [String: Any] = [
      kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
    CVPixelBufferCreate(
      nil, width, height, kCVPixelFormatType_32BGRA, attributes as CFDictionary, &made)
    return made!
  }

  /// `buffer` with each pixel's red, green and blue from `shade` at the
  /// pixel's middle, `u` and `v` from 0 to 1 across and down.
  private func fill(
    _ buffer: CVPixelBuffer, _ shade: (Double, Double) -> (Double, Double, Double)
  ) -> CVPixelBuffer {
    let width = CVPixelBufferGetWidth(buffer)
    let height = CVPixelBufferGetHeight(buffer)
    CVPixelBufferLockBaseAddress(buffer, [])
    defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    func byte(_ value: Double) -> UInt8 { UInt8((min(max(value, 0), 1) * 255).rounded()) }
    for y in 0..<height {
      for x in 0..<width {
        let (r, g, b) = shade(
          (Double(x) + 0.5) / Double(width), (Double(y) + 0.5) / Double(height))
        let p = base + y * rowBytes + x * 4
        p[0] = byte(b)
        p[1] = byte(g)
        p[2] = byte(r)
        p[3] = 255
      }
    }
    return buffer
  }

  /// A PNG, base64-encoded, of a 32×32 picture standing in for an emoji:
  /// red, green, blue and white quarters inside a transparent edge.
  private func emojiPng() -> String {
    let side = 32
    var bytes = [UInt8](repeating: 0, count: side * side * 4)
    for y in 4..<(side - 4) {
      for x in 4..<(side - 4) {
        let color: [UInt8] =
          y < side / 2
          ? (x < side / 2 ? [255, 0, 0] : [0, 255, 0])
          : (x < side / 2 ? [0, 0, 255] : [255, 255, 255])
        let i = (y * side + x) * 4
        bytes[i..<i + 3] = color[...]
        bytes[i + 3] = 255
      }
    }
    let context = CGContext(
      data: &bytes, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
      space: CGColorSpace(name: CGColorSpace.sRGB)!,
      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    let data = NSMutableData()
    let destination = CGImageDestinationCreateWithData(data, "public.png" as CFString, 1, nil)!
    CGImageDestinationAddImage(destination, context.makeImage()!, nil)
    CGImageDestinationFinalize(destination)
    return (data as Data).base64EncodedString()
  }

  /// An effect whose Metal setup fails, as a texture it could not create.
  private final class FailingMetalEffect: MetalVideoFrameEffect {
    let historyOffsetsUs: [Int64] = []
    let historyScale = 1.0

    func render(_ image: CIImage, history: [CIImage?], timeUs: Int64, effectTimeUs: Int64)
      -> CIImage
    {
      image
    }

    func encode(_ frame: MetalVideoFrame, on commandBuffer: MTLCommandBuffer) throws -> Bool {
      throw ShaderVideoEffectKernel.Failure.noTexture
    }
  }

  // MARK: Helpers

  /// Draws `effect` over `frame()` at 1.5 s through Core Image, as the
  /// export and the preview's fallback do, and through Metal, and checks
  /// both drew the same, visibly changed picture.
  private func assertSameBothWays(
    _ effect: MetalVideoFrameEffect, history: [CVPixelBuffer?] = [],
    file: StaticString = #filePath, line: UInt = #line
  ) throws {
    let source = frame()
    let timeUs: Int64 = 1_500_000
    let image = CIImage(cvPixelBuffer: source)
    // The preview hands Core Image the earlier frames scaled back up to the
    // frame's size.
    let earlierImages: [CIImage?] = history.map { kept in
      kept.map { buffer in
        let small = CIImage(cvPixelBuffer: buffer)
        return small.samplingLinear().transformed(
          by: CGAffineTransform(
            scaleX: image.extent.width / small.extent.width,
            y: image.extent.height / small.extent.height))
      }
    }
    let drawn = effect.render(image, history: earlierImages, timeUs: timeUs, effectTimeUs: timeUs)
      .cropped(to: image.extent)
    let expected = try pixels(rendering: drawn)
    XCTAssertGreaterThan(
      difference(expected, pixels(of: source)).share, 0.01, "The effect changes the frame",
      file: file, line: line)

    let output = buffer(width: width, height: height) { _, _ in [0, 0, 0] }
    let step = MetalFrameEffectRenderer.Step(
      effect: effect, history: history, timeUs: timeUs, effectTimeUs: timeUs)
    XCTAssertEqual(
      renderer.draw([step], over: source, into: output), .drawn, file: file, line: line)
    assertClose(pixels(of: output), expected, file: file, line: line)
  }

  /// Nearly every channel within 2 of 255 of the other's.
  ///
  /// Effects that threshold the picture, such as the comic ink or the ASCII
  /// glyph choice, tip a few pixels the other way: Core Image hands a kernel
  /// the frame in 16-bit floats, Metal in the video's 8 bits, and filtering
  /// rounds the two differently. That leaves well under 0.1 % of channels
  /// apart; a texture read upside down or bound in the wrong place moves far
  /// more.
  private func assertClose(
    _ got: [UInt8], _ expected: [UInt8], file: StaticString = #filePath, line: UInt = #line
  ) {
    let off = difference(got, expected, beyond: 2)
    XCTAssertLessThan(off.share, 0.002, "worst \(off.worst)", file: file, line: line)
  }

  /// The largest difference of any colour channel, and the share of
  /// channels differing by more than `beyond`.
  private func difference(_ a: [UInt8], _ b: [UInt8], beyond: Int = 8)
    -> (worst: Int, share: Double)
  {
    var worst = 0
    var changed = 0
    for i in a.indices where i % 4 != 3 {
      let d = abs(Int(a[i]) - Int(b[i]))
      worst = max(worst, d)
      if d > beyond { changed += 1 }
    }
    return (worst, Double(changed) / Double(a.count / 4 * 3))
  }

  private func pixels(rendering image: CIImage) throws -> [UInt8] {
    let output = buffer(width: width, height: height) { _, _ in [0, 0, 0] }
    context.render(image, to: output)
    return pixels(of: output)
  }

  /// A BGRA buffer, top row first, with `shade` giving each pixel's RGB.
  private func buffer(width: Int, height: Int, _ shade: (Int, Int) -> [Double]) -> CVPixelBuffer {
    var made: CVPixelBuffer?
    let attributes: [String: Any] = [
      kCVPixelBufferIOSurfacePropertiesKey as String: [:] as [String: Any],
      kCVPixelBufferMetalCompatibilityKey as String: true,
    ]
    CVPixelBufferCreate(
      nil, width, height, kCVPixelFormatType_32BGRA, attributes as CFDictionary, &made)
    let buffer = made!
    CVPixelBufferLockBaseAddress(buffer, [])
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    for y in 0..<height {
      for x in 0..<width {
        let rgb = shade(x, y).map { UInt8((min(max($0, 0), 1) * 255).rounded()) }
        let p = base + y * rowBytes + x * 4
        p[0] = rgb[2]
        p[1] = rgb[1]
        p[2] = rgb[0]
        p[3] = 255
      }
    }
    CVPixelBufferUnlockBaseAddress(buffer, [])
    return buffer
  }

  /// `buffer`'s pixels, BGRA, rows packed.
  private func pixels(of buffer: CVPixelBuffer) -> [UInt8] {
    CVPixelBufferLockBaseAddress(buffer, .readOnly)
    defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
    let width = CVPixelBufferGetWidth(buffer)
    let height = CVPixelBufferGetHeight(buffer)
    let base = CVPixelBufferGetBaseAddress(buffer)!.assumingMemoryBound(to: UInt8.self)
    let rowBytes = CVPixelBufferGetBytesPerRow(buffer)
    var out = [UInt8](repeating: 0, count: width * height * 4)
    for y in 0..<height {
      for x in 0..<width * 4 { out[y * width * 4 + x] = base[y * rowBytes + x] }
    }
    return out
  }
}

/// The parts of the Instagram story share that need no Instagram: the
/// channel's method names and argument keys, which files it will share, the
/// URL and the pasteboard item its story composer is handed, the pasteboard
/// cleanup after a failed launch, the video read, the error detail Dart logs,
/// and the queried scheme. Instagram's side of the contract is literal here
/// on purpose, so a changed scheme, query name or pasteboard type fails a
/// test, not a share on someone's phone.
final class InstagramStoryShareChannelTests: XCTestCase {
  private static let codec = FlutterStandardMethodCodec.sharedInstance()

  /// Calls [method] on a channel set up the way the app sets it up, and
  /// returns its answer, which every path gives at once when no Instagram is
  /// involved.
  private func invoke(_ method: String, _ arguments: Any? = nil) throws -> Any? {
    let messenger = FakeBinaryMessenger()
    InstagramStoryShareChannel.setup(messenger: messenger)
    let handler = try XCTUnwrap(messenger.handlers[InstagramStoryShareChannel.channelName])
    var answer: Any?
    var answered = false
    handler(Self.codec.encode(FlutterMethodCall(methodName: method, arguments: arguments))) {
      reply in
      XCTAssertFalse(answered, "\(method) answered twice")
      answered = true
      answer = reply.flatMap { Self.codec.decodeEnvelope($0) }
    }
    XCTAssertTrue(answered, "\(method) did not answer")
    return answer
  }
  private func temporaryPasteboard() throws -> UIPasteboard {
    let name = UIPasteboard.Name(rawValue: UUID().uuidString)
    let pasteboard = try XCTUnwrap(UIPasteboard(name: name, create: true))
    addTeardownBlock { UIPasteboard.remove(withName: name) }
    return pasteboard
  }

  private func temporaryFile(holding bytes: Data) throws -> String {
    let url = FileManager.default.temporaryDirectory
      .appendingPathComponent("instagram-story-share-\(UUID().uuidString).mp4")
    try bytes.write(to: url)
    addTeardownBlock { try? FileManager.default.removeItem(at: url) }
    return url.path
  }

  func testIsAvailableAnswersWhetherInstagramCanBeOpened() throws {
    XCTAssertTrue(try invoke("isAvailable") is Bool)
  }

  func testShareVideoNeedsAPathAndAnAppId() throws {
    let answer = try XCTUnwrap(try invoke("shareVideo") as? FlutterError)

    XCTAssertEqual(answer.code, "INVALID_ARGUMENT")
    XCTAssertEqual(answer.message, "A video path and an app id are required")
  }

  /// Reaching the path check proves both argument keys were read.
  func testShareVideoRefusesAFileThatIsNotTheWatermarkedRender() throws {
    let documents = try XCTUnwrap(
      FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    )
    let answer = try XCTUnwrap(
      try invoke(
        "shareVideo",
        ["path": documents.appendingPathComponent("v.mp4").path, "appId": "1234567890"]
      ) as? FlutterError
    )

    XCTAssertEqual(answer.code, "INVALID_ARGUMENT")
    XCTAssertEqual(answer.message, "The video is not the app's watermarked render")
  }

  func testOnlyAWatermarkedRenderInTheAppsCachesIsShareable() throws {
    let files = FileManager.default
    let caches = try XCTUnwrap(files.urls(for: .cachesDirectory, in: .userDomainMask).first)
    let documents = try XCTUnwrap(files.urls(for: .documentDirectory, in: .userDomainMask).first)
    let id = UUID().uuidString
    let render = caches.appendingPathComponent("watermarked_\(id).mp4")
    let dmFolder = caches.appendingPathComponent("dm_videos/owner-\(id)", isDirectory: true)
    let dmVideo = dmFolder.appendingPathComponent("watermarked_1.mp4")
    let link = caches.appendingPathComponent("watermarked_link_\(id).mp4")
    try files.createDirectory(at: dmFolder, withIntermediateDirectories: true)
    try Data([1]).write(to: render)
    try Data([1]).write(to: dmVideo)
    try files.createSymbolicLink(at: link, withDestinationURL: dmVideo)
    addTeardownBlock {
      for url in [render, link, dmFolder] { try? files.removeItem(at: url) }
    }
    func shareable(_ path: String) -> Bool {
      InstagramStoryShareChannel.isShareableVideoPath(path)
    }

    XCTAssertTrue(shareable(render.path))
    // Not yet on disk: its folder still resolves the way the caches folder does.
    XCTAssertTrue(shareable(caches.appendingPathComponent("watermarked_\(id)-gone.mp4").path))
    XCTAssertFalse(shareable(dmVideo.path))
    XCTAssertFalse(shareable(link.path))
    XCTAssertFalse(shareable(caches.appendingPathComponent("video.mp4").path))
    XCTAssertFalse(shareable(caches.appendingPathComponent("watermarked_1.mov").path))
    XCTAssertFalse(
      shareable(files.temporaryDirectory.appendingPathComponent("watermarked_1.mp4").path)
    )
    XCTAssertFalse(shareable(documents.appendingPathComponent("watermarked_1.mp4").path))
    XCTAssertFalse(shareable(caches.path + "/../Documents/watermarked_1.mp4"))
    XCTAssertFalse(shareable(caches.path))
    XCTAssertFalse(shareable(""))
  }

  func testShareURLOpensTheStoryComposerAndNamesTheSharingApp() {
    XCTAssertEqual(
      InstagramStoryShareChannel.shareURL(appId: "1234567890")?.absoluteString,
      "instagram-stories://share?source_application=1234567890"
    )
  }

  func testPasteboardCarriesTheVideoUnderInstagramsBackgroundVideoTypeOnly() {
    let video = Data([1, 2, 3, 4])

    let items = InstagramStoryShareChannel.pasteboardItems(video: video)

    XCTAssertEqual(items.count, 1)
    XCTAssertEqual(
      items.first.map { Set($0.keys) },
      ["com.instagram.sharedSticker.backgroundVideo"]
    )
    XCTAssertEqual(
      items.first?["com.instagram.sharedSticker.backgroundVideo"] as? Data,
      video
    )
  }

  func testFailedLaunchClearsTheVideoStillOnThePasteboard() throws {
    let pasteboard = try temporaryPasteboard()
    let video = Data([1, 2, 3, 4])
    let changeCount = InstagramStoryShareChannel.writeVideo(video, to: pasteboard)
    XCTAssertEqual(
      pasteboard.data(forPasteboardType: InstagramStoryShareChannel.backgroundVideoType),
      video
    )

    InstagramStoryShareChannel.clearVideo(from: pasteboard, ifUnchangedSince: changeCount)

    XCTAssertEqual(pasteboard.numberOfItems, 0)
  }

  func testFailedLaunchLeavesNewerPasteboardContentAlone() throws {
    let pasteboard = try temporaryPasteboard()
    let changeCount = InstagramStoryShareChannel.writeVideo(Data([1]), to: pasteboard)
    pasteboard.string = "new clipboard content"

    InstagramStoryShareChannel.clearVideo(from: pasteboard, ifUnchangedSince: changeCount)

    XCTAssertEqual(pasteboard.string, "new clipboard content")
  }

  func testReadVideoReturnsTheFilesBytes() throws {
    let video = Data([9, 8, 7])

    XCTAssertEqual(
      try InstagramStoryShareChannel.readVideo(atPath: temporaryFile(holding: video)),
      video
    )
  }

  func testReadVideoFailsForAMissingFileAndSaysWhy() {
    let missing = FileManager.default.temporaryDirectory
      .appendingPathComponent("instagram-story-share-missing-\(UUID().uuidString).mp4").path

    XCTAssertThrowsError(try InstagramStoryShareChannel.readVideo(atPath: missing)) { error in
      let detail = InstagramStoryShareChannel.errorDetail(error)
      // Cocoa's "no such file" read error: the cause, not a fixed message.
      XCTAssertTrue(detail.hasPrefix("NSCocoaErrorDomain 260: "), detail)
    }
  }

  func testReadVideoFailsForAnEmptyFileAndSaysWhy() throws {
    let empty = try temporaryFile(holding: Data())

    XCTAssertThrowsError(try InstagramStoryShareChannel.readVideo(atPath: empty)) { error in
      XCTAssertTrue(error is InstagramStoryShareChannel.EmptyVideoError)
      XCTAssertTrue(
        InstagramStoryShareChannel.errorDetail(error).hasSuffix(": The video file is empty"),
        InstagramStoryShareChannel.errorDetail(error)
      )
    }
  }

  /// `canOpenURL` answers false for a scheme the app has not declared, and
  /// the share is then never offered. The test host is the real app.
  func testTheAppDeclaresInstagramsStorySchemeAsQueryable() {
    let queryable =
      Bundle.main.object(forInfoDictionaryKey: "LSApplicationQueriesSchemes") as? [String]

    XCTAssertEqual(InstagramStoryShareChannel.scheme, "instagram-stories")
    XCTAssertTrue(queryable?.contains("instagram-stories") ?? false, "\(queryable ?? [])")
  }
}

/// Stands in for webview_flutter's own `WKUIDelegate`, which the sandbox file
/// panel wraps.
private final class RecordingUIDelegate: NSObject, WKUIDelegate {
  var closedWebViews = 0

  func webViewDidClose(_ webView: WKWebView) {
    closedWebViews += 1
  }
}

/// The open-panel hook that keeps a sandboxed app from receiving a picked
/// photo's GPS and device metadata on iOS and macOS (#9074).
final class NostrSandboxFilePanelTests: XCTestCase {
  private static let openPanelSelector = NSSelectorFromString(
    "webView:runOpenPanelWithParameters:initiatedByFrame:completionHandler:"
  )

  func testDelegateClaimsTheOpenPanelSoWebKitStopsUsingItsOwn() {
    let delegate = NostrSandboxFilePanelDelegate(
      forwardingTo: nil
    ) { _, _, _ in }

    XCTAssertTrue(delegate.responds(to: Self.openPanelSelector))
  }

  func testDelegateForwardsOtherCallbacksToTheWrappedDelegate() {
    let original = RecordingUIDelegate()
    let delegate = NostrSandboxFilePanelDelegate(forwardingTo: original) { _, _, _ in }

    XCTAssertTrue(delegate.responds(to: #selector(WKUIDelegate.webViewDidClose(_:))))
    (delegate as WKUIDelegate).webViewDidClose?(WKWebView())

    XCTAssertEqual(original.closedWebViews, 1)
  }

  func testDelegateDoesNotClaimCallbacksTheWrappedDelegateLacks() {
    let original = RecordingUIDelegate()
    let delegate = NostrSandboxFilePanelDelegate(forwardingTo: original) { _, _, _ in }

    withExtendedLifetime(original) {
      XCTAssertFalse(
        delegate.responds(
          to: #selector(
            WKUIDelegate.webView(_:runJavaScriptAlertPanelWithMessage:initiatedByFrame:completionHandler:)
          )
        )
      )
    }
  }

  func testOpenPanelAsksForFilesWithThePanelFlags() {
    var received: (multiple: Bool, directories: Bool)?
    let picked = [URL(fileURLWithPath: "/tmp/stripped.jpg")]
    let delegate = NostrSandboxFilePanelDelegate(forwardingTo: nil) {
      multiple, directories, completion in
      received = (multiple, directories)
      completion(picked)
    }

    var answered: [URL]?
    delegate.openPanel(allowsMultipleSelection: true, allowsDirectories: false) {
      answered = $0
    }

    XCTAssertEqual(received?.multiple, true)
    XCTAssertEqual(received?.directories, false)
    XCTAssertEqual(answered, picked)
  }

  func testOpenPanelAnswersWebKitExactlyOnce() {
    let delegate = NostrSandboxFilePanelDelegate(forwardingTo: nil) { _, _, completion in
      completion([URL(fileURLWithPath: "/tmp/a.jpg")])
      completion(nil)
    }

    var answers = 0
    delegate.openPanel(allowsMultipleSelection: false, allowsDirectories: false) { _ in
      answers += 1
    }

    XCTAssertEqual(answers, 1)
  }

  func testAttachWrapsTheWebViewDelegateAndDetachRestoresIt() {
    let webView = WKWebView()
    let original = RecordingUIDelegate()
    webView.uiDelegate = original
    let plugin = NostrSandboxFilePanelPlugin(
      resolveWebView: { $0 == 3 ? webView : nil },
      requestFiles: { _, _, _, completion in completion(nil) },
      openPanelHookAvailable: true
    )

    XCTAssertEqual(plugin.attach(webViewId: 3), "picker")
    XCTAssertTrue(webView.uiDelegate is NostrSandboxFilePanelDelegate)

    plugin.detach(webViewId: 3)
    XCTAssertTrue(webView.uiDelegate === original)
  }

  func testAttachInstallsNothingWithoutTheOpenPanelHook() {
    let webView = WKWebView()
    let original = RecordingUIDelegate()
    webView.uiDelegate = original
    let plugin = NostrSandboxFilePanelPlugin(
      resolveWebView: { _ in webView },
      requestFiles: { _, _, _, completion in completion(nil) },
      openPanelHookAvailable: false
    )

    XCTAssertEqual(plugin.attach(webViewId: 3), "unsupported")

    XCTAssertTrue(webView.uiDelegate === original)
    XCTAssertTrue(webView.configuration.userContentController.userScripts.isEmpty)
  }

  func testAttachWithoutAWebViewInstallsNothing() {
    let plugin = NostrSandboxFilePanelPlugin(
      resolveWebView: { _ in nil },
      requestFiles: { _, _, _, completion in completion(nil) },
      openPanelHookAvailable: true
    )

    XCTAssertNil(plugin.attach(webViewId: 3))
  }
}

/// Stands in for App Attest, which does not run on the Simulator.
/// `attestError` and `sign` decide what happens to the keys it makes.
private final class FakeAppAttestService: AppAttestService {
  enum Signing {
    case signs
    case fails(Int)
    case hangs
  }

  let isSupported = true
  var attestError: DCError.Code?
  var sign: (String) -> Signing = { _ in .signs }
  private(set) var madeKeys: [String] = []

  func generateKey(completionHandler: @escaping @Sendable (String?, Error?) -> Void) {
    let key = "key-\(madeKeys.count + 1)"
    madeKeys.append(key)
    completionHandler(key, nil)
  }

  func attestKey(
    _ keyId: String,
    clientDataHash: Data,
    completionHandler: @escaping @Sendable (Data?, Error?) -> Void
  ) {
    if let attestError {
      completionHandler(nil, Self.error(attestError.rawValue))
      return
    }
    completionHandler(Data("attestation of \(keyId)".utf8), nil)
  }

  func generateAssertion(
    _ keyId: String,
    clientDataHash: Data,
    completionHandler: @escaping @Sendable (Data?, Error?) -> Void
  ) {
    switch sign(keyId) {
    case .signs: completionHandler(Data("assertion of \(keyId)".utf8), nil)
    case .fails(let code): completionHandler(nil, Self.error(code))
    case .hangs: break
    }
  }

  private static func error(_ code: Int) -> Error {
    NSError(domain: DCError.errorDomain, code: code)
  }
}

/// Coverage for the App Attest key an account keeps between posts. A key that
/// stopped signing used to stay cached unless it failed as `invalidKey`, and
/// every later post of the account went out without a device attestation.
final class DivineDeviceAttestationKeyTests: XCTestCase {
  private let scope = UUID().uuidString
  private let service = FakeAppAttestService()

  override func tearDown() {
    let defaults = UserDefaults.standard
    for key in defaults.dictionaryRepresentation().keys where key.hasSuffix(scope) {
      defaults.removeObject(forKey: key)
    }
    super.tearDown()
  }

  @discardableResult
  private func attest(_ challenge: String) throws -> DivineDeviceAttestation? {
    let attestation = try XCTUnwrap(
      DivineDeviceAttestation(
        challengeString: challenge,
        keyScope: scope,
        attestService: service,
        assertionTimeout: .milliseconds(50)
      )
    )
    let answered = expectation(description: "\(challenge) answered")
    var succeeded = false
    attestation.generateKeyAndAttest { success in
      succeeded = success
      answered.fulfill()
    }
    wait(for: [answered], timeout: 5)
    lastFailure = attestation.failureReason
    return succeeded ? attestation : nil
  }

  private var lastFailure = ""

  func testAKeyThatSignsIsKept() throws {
    try attest("first")

    let second = try XCTUnwrap(attest("second"))
    let third = try XCTUnwrap(attest("third"))

    XCTAssertEqual(second.keyIdentifier(), "key-1")
    XCTAssertEqual(third.keyIdentifier(), "key-1")
    XCTAssertNotNil(third.assertionString)
    XCTAssertEqual(service.madeKeys, ["key-1"])
  }

  func testAKeyThatCannotSignIsReplacedWhateverTheError() throws {
    for code in [
      DCError.unknownSystemFailure.rawValue,
      DCError.invalidInput.rawValue,
      DCError.invalidKey.rawValue,
    ] {
      try attest("before error \(code)")
      let dead = try XCTUnwrap(service.madeKeys.last)
      service.sign = { $0 == dead ? .fails(code) : .signs }

      let replaced = try XCTUnwrap(attest("error \(code)"), "error \(code)")
      let next = try XCTUnwrap(attest("after error \(code)"), "after error \(code)")

      XCTAssertNotEqual(replaced.keyIdentifier(), dead)
      XCTAssertNil(replaced.assertionString, "a new key's attestation binds the challenge")
      XCTAssertEqual(next.keyIdentifier(), replaced.keyIdentifier())
      XCTAssertNotNil(next.assertionString)
    }
  }

  func testAKeyThatNeverAnswersIsReplaced() throws {
    try attest("first")
    service.sign = { $0 == "key-1" ? .hangs : .signs }

    XCTAssertEqual(try attest("second")?.keyIdentifier(), "key-2")
    XCTAssertEqual(try attest("third")?.keyIdentifier(), "key-2")
  }

  func testADeadKeyIsReplacedOnALaterPostWhenAppleCannotBeReached() throws {
    try attest("first")
    service.sign = { $0 == "key-1" ? .fails(DCError.unknownSystemFailure.rawValue) : .signs }
    service.attestError = .serverUnavailable

    XCTAssertNil(try attest("offline"))
    XCTAssertEqual(
      lastFailure,
      "generateAssertion: \(DCError.errorDomain) 0; attestKey: \(DCError.errorDomain) 4"
    )

    service.attestError = nil
    XCTAssertEqual(try attest("online")?.keyIdentifier(), "key-2")
  }

  func testAKeyAppleDidNotAttestIsNotTriedAgain() throws {
    service.attestError = .unknownSystemFailure
    XCTAssertNil(try attest("first"))

    service.attestError = nil
    let second = try XCTUnwrap(attest("second"))

    XCTAssertEqual(second.keyIdentifier(), "key-2")
    XCTAssertNil(second.assertionString, "a resumed key would have needed one")
  }
}

/// A creator binding signs the hard binding of its manifest as the C2PA reader
/// prints it, and `C2paHardBinding` in Dart turns that into a digest. A c2pa
/// release that prints it differently would take the credit from every clip
/// signed before, with no Dart test noticing: those read a stored report.
final class C2paReaderTests: XCTestCase {
  func testTheHardBindingIsPrintedAsTheDartTestsHaveIt() throws {
    let fixtures = URL(fileURLWithPath: #filePath)
      .deletingLastPathComponent()
      .appendingPathComponent("../../test/fixtures/c2pa")
    let stored = try String(
      contentsOf: fixtures.appendingPathComponent("signed_recording_report.json"),
      encoding: .utf8
    )
    let clip = fixtures.appendingPathComponent("signed_recording.mp4")
    let printed = try Reader(format: "video/mp4", stream: Stream(readFrom: clip)).detailedJSON()

    XCTAssertEqual(try hardBinding(in: printed), try hardBinding(in: stored))
  }

  private func hardBinding(in report: String) throws -> NSDictionary {
    let report = try XCTUnwrap(
      JSONSerialization.jsonObject(with: Data(report.utf8)) as? [String: Any]
    )
    let manifests = try XCTUnwrap(report["manifests"] as? [String: [String: Any]])
    let active = try XCTUnwrap(report["active_manifest"] as? String)
    let assertions = try XCTUnwrap(manifests[active]?["assertion_store"] as? [String: Any])
    return try XCTUnwrap(assertions["c2pa.hash.bmff.v3"] as? NSDictionary)
  }
}

/// The main thread's stacks behind the hang log. The watchdog runs while the
/// main thread cannot, so only blocking the real one shows that it works.
final class MainThreadWatchdogTests: XCTestCase {
  func testSamplesTheMainThreadWhileItIsBlocked() throws {
    let watchdog = MainThreadWatchdog()
    watchdog.start()
    defer { watchdog.stop() }
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))

    Thread.sleep(forTimeInterval: 1.8)
    watchdog.stop()

    let samples = watchdog.take()
    XCTAssertFalse(samples.isEmpty)
    let frames = try XCTUnwrap(samples.first?["frames"] as? [String])
    XCTAssertTrue(
      frames.contains { $0.contains("sleepForTimeInterval") },
      "The blocking call is missing from \(frames)"
    )
    let age = try XCTUnwrap(samples.first?["age_ms"] as? Int)
    XCTAssertLessThan(age, 1_800)
    XCTAssertTrue(watchdog.take().isEmpty)
  }

  func testTakesNoSamplesOnceStopped() {
    let watchdog = MainThreadWatchdog()
    watchdog.start()
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
    watchdog.stop()

    Thread.sleep(forTimeInterval: 1.2)

    XCTAssertTrue(watchdog.take().isEmpty)
  }
}

/// Native coverage for `BackgroundTaskChannel` — verifies acquire/release,
/// expiration idempotency, reused UIKit identifiers, `.invalid` handling, and
/// synchronous `didEnterBackgroundNotification` handoff without invoking
/// `UIApplication.shared`.
final class BackgroundTaskChannelTests: XCTestCase {
  private static let codec = FlutterStandardMethodCodec.sharedInstance()

  private func invoke(
    on messenger: FakeBinaryMessenger,
    _ method: String,
    _ arguments: Any? = nil
  ) throws -> Any? {
    let handler = try XCTUnwrap(messenger.handlers[BackgroundTaskChannel.channelName])
    var answer: Any?
    var answered = false
    handler(Self.codec.encode(FlutterMethodCall(methodName: method, arguments: arguments))) {
      reply in
      XCTAssertFalse(answered, "\(method) answered twice")
      answered = true
      answer = reply.flatMap { Self.codec.decodeEnvelope($0) }
    }
    XCTAssertTrue(answered, "\(method) did not answer")
    return answer
  }

  func testBeginAndEndEndsMatchingTaskIdOnce() throws {
    let messenger = FakeBinaryMessenger()
    var begunNames: [String?] = []
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { name, _ in
        begunNames.append(name)
        return UIBackgroundTaskIdentifier(rawValue: 42)
      },
      endTask: { id in
        endedIds.append(id)
      },
      observeLifecycle: false
    )

    let token = try XCTUnwrap(
      try invoke(on: messenger, "begin", ["name": "notification_activity_background"]) as? Int
    )
    XCTAssertEqual(begunNames, ["notification_activity_background"])

    _ = try invoke(on: messenger, "end", ["taskId": token])
    _ = try invoke(on: messenger, "end", ["taskId": token])
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 42)])
  }

  func testExpirationHandlerEndsTaskAndMakesLaterEndIdempotent() throws {
    let messenger = FakeBinaryMessenger()
    var expirationHandlers: [() -> Void] = []
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, handler in
        expirationHandlers.append(handler)
        return UIBackgroundTaskIdentifier(rawValue: 101)
      },
      endTask: { id in
        endedIds.append(id)
      },
      observeLifecycle: false
    )

    let token = try XCTUnwrap(try invoke(on: messenger, "begin", ["name": "test"]) as? Int)
    XCTAssertEqual(expirationHandlers.count, 1)

    expirationHandlers[0]()
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 101)])

    // Late Dart finally end must not end the task a second time.
    _ = try invoke(on: messenger, "end", ["taskId": token])
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 101)])
  }

  func testLateEndOfExpiredTokenDoesNotEndNewerTaskReusingSameUiKitId() throws {
    let messenger = FakeBinaryMessenger()
    var expirationHandlers: [() -> Void] = []
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, handler in
        expirationHandlers.append(handler)
        // Simulate UIKit reusing rawValue 7 after the first task expired.
        return UIBackgroundTaskIdentifier(rawValue: 7)
      },
      endTask: { id in
        endedIds.append(id)
      },
      observeLifecycle: false
    )

    let token1 = try XCTUnwrap(try invoke(on: messenger, "begin", ["name": "first"]) as? Int)
    expirationHandlers[0]()
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 7)])

    let token2 = try XCTUnwrap(try invoke(on: messenger, "begin", ["name": "second"]) as? Int)
    XCTAssertNotEqual(token1, token2)

    // Late end for token1 must NOT end token2 even though both used rawValue 7.
    _ = try invoke(on: messenger, "end", ["taskId": token1])
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 7)])

    _ = try invoke(on: messenger, "end", ["taskId": token2])
    XCTAssertEqual(endedIds, [
      UIBackgroundTaskIdentifier(rawValue: 7),
      UIBackgroundTaskIdentifier(rawValue: 7),
    ])
  }

  func testInvalidBackgroundTaskReturnsNilWithoutEnding() throws {
    let messenger = FakeBinaryMessenger()
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, _ in .invalid },
      endTask: { id in endedIds.append(id) },
      observeLifecycle: false
    )

    let token = try invoke(on: messenger, "begin", ["name": "declined"])
    XCTAssertNil(token)
    XCTAssertTrue(endedIds.isEmpty)
  }

  func testSynchronousExpirationEndsTaskImmediatelyAndReturnsNil() throws {
    let messenger = FakeBinaryMessenger()
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, handler in
        handler()
        return UIBackgroundTaskIdentifier(rawValue: 88)
      },
      endTask: { id in endedIds.append(id) },
      observeLifecycle: false
    )

    let token = try invoke(on: messenger, "begin", ["name": "immediate_expiry"])
    XCTAssertNil(token)
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 88)])
  }

  func testEndRequiresTaskIdArgument() throws {
    let messenger = FakeBinaryMessenger()
    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, _ in .invalid },
      endTask: { _ in },
      observeLifecycle: false
    )

    let error = try XCTUnwrap(try invoke(on: messenger, "end", [:]) as? FlutterError)
    XCTAssertEqual(error.code, "INVALID_ARGUMENT")
  }

  func testDidEnterBackgroundBridgeHandsOffSeamlesslyToDartBegin() throws {
    let messenger = FakeBinaryMessenger()
    let center = NotificationCenter()
    var events: [String] = []
    var nextRawId = 10

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { name, _ in
        let rawId = nextRawId
        nextRawId += 1
        events.append("begin:\(name ?? "nil"):\(rawId)")
        return UIBackgroundTaskIdentifier(rawValue: rawId)
      },
      endTask: { id in
        events.append("end:\(id.rawValue)")
      },
      notificationCenter: center,
      bridgeTimeout: 10.0,
      observeLifecycle: true
    )

    center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
    XCTAssertEqual(events, ["begin:\(BackgroundTaskChannel.transitionBridgeTaskName):10"])

    let token = try XCTUnwrap(
      try invoke(on: messenger, "begin", ["name": "notification_activity_background"]) as? Int
    )
    // Dart's task (11) must be active BEFORE the bridge task (10) ends.
    XCTAssertEqual(events, [
      "begin:\(BackgroundTaskChannel.transitionBridgeTaskName):10",
      "begin:notification_activity_background:11",
      "end:10",
    ])

    _ = try invoke(on: messenger, "end", ["taskId": token])
    XCTAssertEqual(events, [
      "begin:\(BackgroundTaskChannel.transitionBridgeTaskName):10",
      "begin:notification_activity_background:11",
      "end:10",
      "end:11",
    ])
  }

  func testWillEnterForegroundEndsUnclaimedBridgeTask() {
    let messenger = FakeBinaryMessenger()
    let center = NotificationCenter()
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, _ in UIBackgroundTaskIdentifier(rawValue: 55) },
      endTask: { id in endedIds.append(id) },
      notificationCenter: center,
      bridgeTimeout: 10.0,
      observeLifecycle: true
    )

    center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
    XCTAssertTrue(endedIds.isEmpty)

    center.post(name: UIApplication.willEnterForegroundNotification, object: nil)
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 55)])
  }

  func testUnclaimedBridgeTaskExpiresAfterBridgeTimeout() {
    let messenger = FakeBinaryMessenger()
    let center = NotificationCenter()
    let ended = expectation(description: "bridge task ended after cap timeout")
    var endedIds: [UIBackgroundTaskIdentifier] = []

    BackgroundTaskChannel.setup(
      messenger: messenger,
      beginTask: { _, _ in UIBackgroundTaskIdentifier(rawValue: 66) },
      endTask: { id in
        endedIds.append(id)
        ended.fulfill()
      },
      notificationCenter: center,
      bridgeTimeout: 0.05,
      observeLifecycle: true
    )

    center.post(name: UIApplication.didEnterBackgroundNotification, object: nil)
    wait(for: [ended], timeout: 1.0)
    XCTAssertEqual(endedIds, [UIBackgroundTaskIdentifier(rawValue: 66)])
  }
}
