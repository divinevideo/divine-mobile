import Flutter
import UIKit
import UniformTypeIdentifiers
import UserNotifications
import AVFoundation
import divine_camera
import LibProofMode
import ZendeskCoreSDK
import SupportSDK
import SupportProvidersSDK
import flutter_local_notifications

extension FlutterError: @retroactive Error {}

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    // Divine's own video effects, for the editor preview and the export (#9708).
    // An effect limited to a shape draws it in the preview as the export
    // does (#11692).
    EffectShapeMasks.register()
    EchoVideoEffect.register()
    TimeVideoEffects.register()
    PixelSortVideoEffect.register()
    DeepFriedVideoEffect.register()
    PixelStretchVideoEffect.register()
    FisheyeVideoEffect.register()
    DropsVideoEffect.register()
    LightLeakVideoEffect.register()
    LightRaysVideoEffect.register()
    AnamorphicVideoEffect.register()
    PrismVideoEffect.register()
    WindowLightVideoEffect.register()
    SpotlightVideoEffect.register()
    DiscoVideoEffect.register()
    LaserVideoEffect.register()
    LightningVideoEffect.register()
    LensFlareVideoEffect.register()
    PoliceLightsVideoEffect.register()
    AuroraVideoEffect.register()
    FirelightVideoEffect.register()
    BlackLightVideoEffect.register()
    ParticlesVideoEffect.register()
    EmojiRainVideoEffect.register()
    TiltShiftVideoEffect.register()
    SwirlVideoEffect.register()
    RippleVideoEffect.register()
    FlutedGlassVideoEffect.register()
    FrostedGlassVideoEffect.register()
    TunnelVideoEffect.register()
    HeatHazeVideoEffect.register()
    ShatteredGlassVideoEffect.register()
    TinyPlanetVideoEffect.register()
    HandheldSwayVideoEffect.register()
    ZoomBlurVideoEffect.register()
    SpinBlurVideoEffect.register()
    SpeedLinesVideoEffect.register()
    BassHitVideoEffect.register()
    HeartbeatVideoEffect.register()
    SlowZoomVideoEffect.register()
    BlastVideoEffect.register()
    ComicVideoEffect.register()
    EightBitVideoEffect.register()
    AnaglyphVideoEffect.register()
    CamcorderVideoEffect.register()
    HandheldVideoEffect.register()
    FilmBurnVideoEffect.register()
    LedWallVideoEffect.register()
    CctvVideoEffect.register()
    RisoVideoEffect.register()
    PaintVideoEffect.register()
    PencilSketchVideoEffect.register()
    NeonEdgesVideoEffect.register()
    AsciiVideoEffect.register()
    StainedGlassVideoEffect.register()
    ThermalVideoEffect.register()
    NightVisionVideoEffect.register()
    XRayVideoEffect.register()
    HologramVideoEffect.register()
    EmbossVideoEffect.register()
    BlueprintVideoEffect.register()
    PopArtVideoEffect.register()
    PaperCutVideoEffect.register()
    CrossStitchVideoEffect.register()
    BricksVideoEffect.register()
    IntroOutroVideoEffect.register()
    LookVideoEffect.register()
    ShaderFileVideoEffect.register()
    ColorSplashVideoEffect.register()
    StylizedLookVideoEffect.register()
    RainbowCycleVideoEffect.register()
    AdjustVideoEffect.register()
    InstantPhotoVideoEffect.register()
    WebcamVideoEffect.register()
    BrokenScreenVideoEffect.register()
    DigitalRainVideoEffect.register()
    ChalkboardVideoEffect.register()
    UnderwaterVideoEffect.register()
    BlackHoleVideoEffect.register()
    InsectEyeVideoEffect.register()
    StarGlintVideoEffect.register()
    Tilt3dVideoEffect.register()
    FrozenWindowVideoEffect.register()
    PixelDustVideoEffect.register()
    RobotVisionVideoEffect.register()
    KnittedVideoEffect.register()
    LineReliefVideoEffect.register()
    FunhouseMirrorVideoEffect.register()
    MirrorLakeVideoEffect.register()
    FrostVideoEffect.register()
    NeonFrameVideoEffect.register()
    PassingCarVideoEffect.register()
    PhotoRainVideoEffect.register()
    ScratchArtVideoEffect.register()
    VinylVideoEffect.register()
    SandstormVideoEffect.register()
    DayNightVideoEffect.register()
    FourSeasonsVideoEffect.register()
    VideoCubeVideoEffect.register()
    BurningMotionVideoEffect.register()
    EmojiMosaicVideoEffect.register()
    SandDrawingVideoEffect.register()
    SnowCoverVideoEffect.register()
    SparklerVideoEffect.register()
    GhostsVideoEffect.register()
    EndlessZoomVideoEffect.register()
    ZoetropeVideoEffect.register()
    DoodleNotebookVideoEffect.register()
    HeartBokehVideoEffect.register()
    ConfettiCannonVideoEffect.register()
    DivineClipTransition.register()
    if #available(iOS 16.2, *) {
      // A Live Activity while the camera is open puts the Apple Watch remote
      // in the Watch's Smart Stack.
      let recorderLiveActivity = RecorderLiveActivityController()
      DivineCameraPlugin.onWatchRemoteChanged = { recorderState in
        recorderLiveActivity.show(recorderState: recorderState)
      }
    }
    // The Action Button, Siri and the Control Center control reach the camera
    // through the same link as the camera widget.
    OpenDivineCameraIntent.openURL = { url in
      await UIApplication.shared.open(url)
    }
    #if DEBUG
    exportScreenshotLaunchConfig()
    #endif
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  #if DEBUG
  // Bridges the App Store screenshot pipeline's launch environment into
  // shared_preferences, which Dart reads reliably. Dart's Platform.environment
  // is empty on iOS and a custom method channel races engine init under the
  // UIScene implicit-engine model, so the launch env (XCUITest
  // launchEnvironment / simctl SIMCTL_CHILD_) is surfaced via UserDefaults
  // instead — the "flutter." prefix matches shared_preferences' key space.
  // DEBUG-only; absent from Release binaries.
  private func exportScreenshotLaunchConfig() {
    let env = ProcessInfo.processInfo.environment
    guard env["SCREENSHOT_INITIAL_ROUTE"] != nil || env["SCREENSHOT_SEED_CLIPS"] != nil else {
      return
    }
    let defaults = UserDefaults.standard
    defaults.set(
      env["SCREENSHOT_INITIAL_ROUTE"] ?? "",
      forKey: "flutter.screenshot_initial_route"
    )
    defaults.set(
      env["SCREENSHOT_SEED_CLIPS"] ?? "",
      forKey: "flutter.screenshot_seed_clips"
    )
  }
  #endif

  // UIScene lifecycle: Called when Flutter engine is ready
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    // Register plugins for any background notification action isolate.
    FlutterLocalNotificationsPlugin.setPluginRegistrantCallback { registry in
      GeneratedPluginRegistrant.register(with: registry)
    }

    // Register plugins with the engine
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    // Set up Nostr bridge frame attestation channel.
    // Must run after GeneratedPluginRegistrant so WebViewFlutterPlugin is
    // already registered — FWFWebViewFlutterWKWebViewExternalAPI requires it.
    NostrBridgeAttestationPlugin.setup(
      messenger: engineBridge.applicationRegistrar.messenger(),
      pluginRegistry: engineBridge.pluginRegistry
    )

    // Route sandboxed apps' file inputs through the metadata-stripping
    // picker (#9074). Same ordering requirement as the attestation channel.
    NostrSandboxFilePanelPlugin.setup(
      messenger: engineBridge.applicationRegistrar.messenger(),
      pluginRegistry: engineBridge.pluginRegistry
    )

    // Set up the post Live Activity bridge (ActivityKit).
    PostLiveActivityPlugin.setup(messenger: engineBridge.applicationRegistrar.messenger())

    // Set up ProofMode platform channel
    setupProofModeChannel(with: engineBridge)

    // Set up Zendesk platform channel
    setupZendeskChannel(with: engineBridge)

    // Set up install-source channel (App Store / TestFlight / sideload).
    // Drives the in-app review prompt's store-install gate and the
    // AppUpdateRepository's download-URL resolution (#6296).
    setupInstallSourceChannel(with: engineBridge)

    // Set up app-icon badge channel.
    setupAppBadgeChannel(with: engineBridge)

    // Physical RAM, which sizes Flutter's decoded-image cache (#10301).
    setupDeviceMemoryChannel(with: engineBridge)

    // Disk capacity and free space, which size the media caches.
    setupDeviceStorageChannel(with: engineBridge)

    // Tries a shader effect out before the editor offers it (#12856).
    ShaderEffectCheckChannel.register(with: engineBridge.applicationRegistrar.messenger())

    // Library backups: where they are saved and which one is restored (#11841).
    LibraryBackupFilesChannel.setup(
      messenger: engineBridge.applicationRegistrar.messenger()
    )

    // Hands a video to Instagram's story composer.
    InstagramStoryShareChannel.setup(
      messenger: engineBridge.applicationRegistrar.messenger()
    )

    // Samples the main thread while it is blocked, for the hang log.
    MainThreadWatchdogChannel.setup(
      messenger: engineBridge.applicationRegistrar.messenger()
    )

    // Short iOS background execution window for critical lifecycle work
    // (such as reporting background notification presence before suspension).
    BackgroundTaskChannel.setup(
      messenger: engineBridge.applicationRegistrar.messenger()
    )

    NSLog("✅ AppDelegate: Implicit Flutter engine initialized with UIScene lifecycle")
  }

  // Portrait for the entire app (including camera preview), except on a large
  // screen — an iPad, or the iPhone Duo's inner display. There every
  // orientation is allowed here and Dart narrows it through SystemChrome
  // (AdaptiveLayoutScope), asking for portrait while the camera is on top.
  // Asked again on every rotation. The Duo honors only this mask: it refuses
  // programmatic orientation changes, so there the camera keeps the window's
  // orientation (PortraitOrientationLock).
  override func application(
    _ application: UIApplication,
    supportedInterfaceOrientationsFor window: UIWindow?
  ) -> UIInterfaceOrientationMask {
    guard let screen = window?.windowScene?.screen,
          min(screen.bounds.width, screen.bounds.height)
            >= Self.largeScreenMinShortestSide
    else {
      return .portrait
    }
    return .all
  }

  /// AdaptiveBreakpoints.large: the shortest side, in points, from which a
  /// screen counts as large.
  private static let largeScreenMinShortestSide: CGFloat = 600

  private func setupProofModeChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "org.openvine/proofmode",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "generateProof":
        guard let args = call.arguments as? [String: Any],
              let mediaPath = args["mediaPath"] as? String else {
          result(FlutterError(
            code: "INVALID_ARGUMENT",
            message: "Media path is required",
            details: nil
          ))
          return
        }

        NSLog("🔐 ProofMode: Generating proof for: \(mediaPath)")

        do {
          // Create MediaItem from file URL
          let fileURL = URL(fileURLWithPath: mediaPath)
          guard FileManager.default.fileExists(atPath: mediaPath) else {
            NSLog("🔐 ProofMode: FILE NOT FOUND: \(mediaPath)")
            result(FlutterError(
              code: "FILE_NOT_FOUND",
              message: "Media file does not exist: \(mediaPath)",
              details: nil
            ))
            return
          }

          let mediaItem = MediaItem(mediaUrl: fileURL)

          // Configure proof generation options.
          // All three signals are deliberately off: Divine proves the media
          // hash only, and collects no device ID, location, or carrier data.
          // Keep them false unless the privacy manifest and the App Store
          // privacy label are updated to match (#8803).
          let options = ProofGenerationOptions(
            showDeviceIds: false,
            showLocation: false,
            showMobileNetwork: false,
            notarizationProviders: []
          )

		Proof.shared.process(mediaItem: mediaItem, options: options, whenDone: { mediaItem in
                    if let proofHash = mediaItem.mediaItemHash {
          		NSLog("🔐 ProofMode: Proof generated successfully: \(proofHash)")
          		result(proofHash)
                    } else {
            		NSLog("❌ ProofMode: Proof generation did not produce hash")
            		result(FlutterError(
              		code: "PROOF_HASH_MISSING",
              		message: "LibProofMode did not generate video hash",
              		details: nil
            		))
            		return
                    }
                })



        } catch {
          NSLog("❌ ProofMode: Proof generation failed: \(error.localizedDescription)")
          result(FlutterError(
            code: "PROOF_GENERATION_FAILED",
            message: error.localizedDescription,
            details: nil
          ))
        }

      case "getProofDir":
        guard let args = call.arguments as? [String: Any],
              let proofHash = args["proofHash"] as? String else {
          result(FlutterError(
            code: "INVALID_ARGUMENT",
            message: "Proof hash is required",
            details: nil
          ))
          return
        }

        NSLog("🔐 ProofMode: Getting proof directory for hash: \(proofHash)")

        // ProofMode stores proof in documents directory under hash subfolder
        let documentsPath = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0]
        let proofDirPath = (documentsPath as NSString).appendingPathComponent(proofHash)

        if FileManager.default.fileExists(atPath: proofDirPath) {
          NSLog("🔐 ProofMode: Proof directory found: \(proofDirPath)")
          result(proofDirPath)
        } else {
          NSLog("⚠️ ProofMode: Proof directory not found for hash: \(proofHash)")
          result(nil)
        }

      case "isAvailable":
        // iOS ProofMode library is now available
        NSLog("🔐 ProofMode: isAvailable check - true (LibProofMode installed)")
        result(true)

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    NSLog("✅ ProofMode: Platform channel registered with LibProofMode")
  }

  /// Install-source platform channel.
  ///
  /// iOS distinguishes install source by the app store receipt URL: TestFlight
  /// builds ship a `sandboxReceipt`, App Store builds ship a `receipt`. The
  /// Dart side maps `isSandbox` → testFlight/appStore via the shared
  /// `resolveIosInstallSource` resolver in app_update_repository.
  private func setupInstallSourceChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "divine/install_source",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "isSandboxReceipt":
        // The receipt URL is nil in simulator/debug runs without a store
        // receipt. Return nil so Dart fails closed to sideload instead of
        // pretending an unknown receipt environment is the App Store.
        guard let receiptURL = Bundle.main.appStoreReceiptURL else {
          NSLog("📦 InstallSource: no receipt URL — returning unknown")
          result(nil)
          return
        }
        let isSandbox = receiptURL.lastPathComponent == "sandboxReceipt"
        NSLog("📦 InstallSource: isSandbox=\(isSandbox) (\(receiptURL.lastPathComponent))")
        result(isSandbox)

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    NSLog("✅ InstallSource: Platform channel registered")
  }

  /// App-icon badge platform channel.
  ///
  /// The Dart side invokes this best-effort on launch, resume, and when the
  /// unfiltered notifications surface advances the seen watermark. Divine does
  /// not currently own a persistent app-icon badge count, so the only native
  /// operation exposed here is clearing it.
  private func setupAppBadgeChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "divine/app_badge",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "clear":
        UNUserNotificationCenter.current().setBadgeCount(0) { error in
          DispatchQueue.main.async {
            if let error = error {
              result(FlutterError(
                code: "BADGE_CLEAR_FAILED",
                message: error.localizedDescription,
                details: nil
              ))
              return
            }
            result(nil)
          }
        }

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    NSLog("✅ AppBadge: Platform channel registered")
  }

  /// Device-memory platform channel.
  ///
  /// The Dart side reads the physical RAM once at startup to size Flutter's
  /// decoded-image cache.
  private func setupDeviceMemoryChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "divine/device_memory",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "getPhysicalMemoryBytes":
        result(Int(clamping: ProcessInfo.processInfo.physicalMemory))

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Device-storage platform channel.
  ///
  /// The Dart side reads the disk's capacity and free space to shrink the
  /// media caches as the disk fills, and to show both in Settings → Storage.
  private func setupDeviceStorageChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "divine/device_storage",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      switch call.method {
      case "getStorageSpace":
        result(AppDelegate.deviceStorageSpace())

      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// Capacity and free space of the volume holding the app's home directory,
  /// or nil when the OS does not report them.
  ///
  /// `freeBytes` counts what iOS would purge to make room; `unusedBytes` is
  /// what is free right now.
  static func deviceStorageSpace() -> [String: Int]? {
    let home = URL(fileURLWithPath: NSHomeDirectory())
    guard
      let values = try? home.resourceValues(forKeys: [
        .volumeTotalCapacityKey,
        .volumeAvailableCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey,
      ]),
      let total = values.volumeTotalCapacity,
      let unused = values.volumeAvailableCapacity,
      let free = values.volumeAvailableCapacityForImportantUsage
    else {
      return nil
    }
    return [
      "totalBytes": total,
      "freeBytes": Int(clamping: free),
      "unusedBytes": unused,
    ]
  }

  private func setupZendeskChannel(with engineBridge: FlutterImplicitEngineBridge) {
    let channel = FlutterMethodChannel(
      name: "com.openvine/zendesk_support",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { (call, result) in
      // Get the root view controller for presenting UI
      guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
            let controller = windowScene.windows.first?.rootViewController else {
        result(FlutterError(code: "NO_CONTROLLER", message: "FlutterViewController not available", details: nil))
        return
      }

      switch call.method {
      case "initialize":
        guard let args = call.arguments as? [String: Any],
              let appId = args["appId"] as? String,
              let clientId = args["clientId"] as? String,
              let zendeskUrl = args["zendeskUrl"] as? String else {
          result(FlutterError(
            code: "INVALID_ARGUMENT",
            message: "appId, clientId, and zendeskUrl are required",
            details: nil
          ))
          return
        }

        NSLog("🎫 Zendesk: Initializing with URL: \(zendeskUrl)")

        // Initialize Zendesk Core SDK
        Zendesk.initialize(appId: appId, clientId: clientId, zendeskUrl: zendeskUrl)

        // Initialize Support SDK
        Support.initialize(withZendesk: Zendesk.instance)

        // No identity set at init — JWT identity will be set when the user
        // accesses support. Setting anonymous here would lock the SDK into
        // anonymous auth mode and prevent switching to JWT later.

        NSLog("✅ Zendesk: Initialized (identity deferred to JWT)")
        result(true)

      case "showNewTicket":
        let args = call.arguments as? [String: Any]
        let subject = args?["subject"] as? String ?? ""
        let tags = args?["tags"] as? [String] ?? []
        // Note: description parameter not supported by Zendesk iOS SDK RequestUiConfiguration

        NSLog("🎫 Zendesk: Showing new ticket screen")

        // Configure request UI
        let config = RequestUiConfiguration()
        config.subject = subject
        config.tags = tags

        // Build request screen
        let requestScreen = RequestUi.buildRequestUi(with: [config])

        // Present modally
        controller.present(requestScreen, animated: true) {
          NSLog("✅ Zendesk: Ticket screen presented")
        }

        result(true)

      case "showTicketList":
        NSLog("🎫 Zendesk: Showing ticket list screen")

        // Build request list screen
        let requestListScreen = RequestUi.buildRequestList()

        // CRITICAL: Zendesk RequestUi requires UINavigationController for ticket navigation
        // Without this, tapping tickets won't open the conversation view
        let navigationController = UINavigationController(rootViewController: requestListScreen)

        // Present modally with navigation controller
        controller.present(navigationController, animated: true) {
          NSLog("✅ Zendesk: Ticket list presented in navigation controller")
        }

        result(true)

      case "setUserIdentity":
        guard let args = call.arguments as? [String: Any],
              let name = args["name"] as? String,
              let email = args["email"] as? String else {
          result(FlutterError(
            code: "INVALID_ARGUMENT",
            message: "name and email are required",
            details: nil
          ))
          return
        }

        NSLog("🎫 Zendesk: Setting user identity")

        // Create anonymous identity with name and email identifiers
        let identity = Identity.createAnonymous(name: name, email: email)
        Zendesk.instance?.setIdentity(identity)

        NSLog("✅ Zendesk: User identity set successfully")
        result(true)

      case "clearUserIdentity":
        NSLog("🎫 Zendesk: Clearing user identity")

        // Reset to plain anonymous identity
        let identity = Identity.createAnonymous()
        Zendesk.instance?.setIdentity(identity)

        NSLog("✅ Zendesk: User identity cleared")
        result(true)

      case "setJwtIdentity":
        guard let args = call.arguments as? [String: Any],
              let userToken = args["userToken"] as? String else {
          result(FlutterError(
            code: "INVALID_ARGUMENT",
            message: "userToken is required",
            details: nil
          ))
          return
        }

        NSLog("🎫 Zendesk: Setting JWT identity with user token")

        // Pass user token (npub) to SDK - Zendesk will call our JWT endpoint to get the actual JWT
        let identity = Identity.createJwt(token: userToken)
        Zendesk.instance?.setIdentity(identity)

        NSLog("✅ Zendesk: JWT identity set - Zendesk will callback to get JWT")
        result(true)

      case "setAnonymousIdentity":
        NSLog("🎫 Zendesk: Setting anonymous identity")

        // Set plain anonymous identity (for non-logged-in users)
        let identity = Identity.createAnonymous()
        Zendesk.instance?.setIdentity(identity)

        NSLog("✅ Zendesk: Anonymous identity set")
        result(true)

      case "createTicket":
        NSLog("🎫 Zendesk: Creating ticket programmatically (no UI)")

        // Extract parameters
        guard let args = call.arguments as? [String: Any],
              let subject = args["subject"] as? String,
              let description = args["description"] as? String else {
          NSLog("❌ Zendesk: Missing required parameters for createTicket")
          result(FlutterError(code: "INVALID_ARGS",
                            message: "Missing subject or description",
                            details: nil))
          return
        }

        guard let zendesk = Zendesk.instance else {
          result(FlutterError(code: "SDK_NOT_INITIALIZED",
                            message: "Zendesk SDK not initialized",
                            details: nil))
          return
        }
        // Without an identity the SDK fails the ticket before sending it, as
        // Android's does. Dart can set one and retry.
        guard zendesk.identity != nil else {
          result(FlutterError(code: "NO_IDENTITY",
                            message: "Set an identity before creating a ticket",
                            details: nil))
          return
        }

        let tags = args["tags"] as? [String] ?? []
        let ticketFormId = args["ticketFormId"] as? NSNumber
        let customFieldsData = args["customFields"] as? [[String: Any]] ?? []
        let attachmentPaths = args["attachmentPaths"] as? [String] ?? []

        // Build create request object using ZDK API
        let createRequest = ZDKCreateRequest()
        createRequest.subject = subject
        createRequest.requestDescription = description
        createRequest.tags = tags

        // Set ticket form ID if provided
        if let formId = ticketFormId {
          createRequest.ticketFormId = formId
          NSLog("🎫 Zendesk: Using ticket form ID: \(formId)")
        }

        // Set custom fields if provided
        if !customFieldsData.isEmpty {
          var customFields: [CustomField] = []
          for fieldData in customFieldsData {
            if let fieldId = fieldData["id"] as? NSNumber,
               let fieldValue = fieldData["value"] {
              let customField = CustomField(dictionary: ["id": fieldId, "value": fieldValue])
              customFields.append(customField)
              NSLog("🎫 Zendesk: Custom field \(fieldId) = \(fieldValue)")
            }
          }
          createRequest.customFields = customFields
        }

        NSLog("🎫 Zendesk: Submitting ticket - subject: '\(subject)', tags: \(tags), attachments: \(attachmentPaths.count)")

        let submitRequest = {
          ZDKRequestProvider().createRequest(createRequest) { (request, error) in
            DispatchQueue.main.async {
              if let error = error {
                let nsError = error as NSError
                NSLog("❌ Zendesk: Failed to create ticket - \(nsError.domain) \(nsError.code): \(nsError.localizedDescription)")
                result(FlutterError(
                  code: "CREATE_FAILED",
                  message: nsError.localizedDescription,
                  details: zendeskCreateTicketErrorDetails(
                    error,
                    identity: Zendesk.instance?.identity.map(zendeskIdentityName)
                  )
                ))
              } else if let request = request as? ZDKRequest {
                NSLog("✅ Zendesk: Ticket created successfully - ID: \(request.requestId)")
                result(true)
              } else {
                NSLog("✅ Zendesk: Ticket created (no error, response type: \(type(of: request)))")
                result(true)
              }
            }
          }
        }

        if attachmentPaths.isEmpty {
          submitRequest()
        } else {
          self.uploadAttachments(attachmentPaths) { uploadResult in
            switch uploadResult {
            case .success(let uploadResponses):
              DispatchQueue.main.async {
                createRequest.attachments = uploadResponses
                NSLog("🎫 Zendesk: All \(uploadResponses.count) attachments uploaded, creating ticket")
                submitRequest()
              }
            case .failure(let error):
              DispatchQueue.main.async {
                result(error)
              }
            }
          }
        }

      default:
        result(FlutterMethodNotImplemented)
      }
    }

    NSLog("✅ Zendesk: Platform channel registered")
  }

  private func uploadAttachments(
    _ paths: [String],
    completion: @escaping (Result<[ZDKUploadResponse], FlutterError>) -> Void
  ) {
    var responses: [ZDKUploadResponse] = []
    let uploadProvider = ZDKUploadProvider()

    func uploadNext(index: Int) {
      guard index < paths.count else {
        completion(.success(responses))
        return
      }

      let path = paths[index]
      guard let data = FileManager.default.contents(atPath: path) else {
        completion(.failure(FlutterError(
          code: "UPLOAD_FAILED",
          message: "Could not read the selected image",
          details: nil
        )))
        return
      }

      let filename = (path as NSString).lastPathComponent
      let contentType = attachmentContentType(for: filename)

      uploadProvider.uploadAttachment(data, withFilename: filename, andContentType: contentType) {
        uploadResponse, error in
        if let error = error {
          NSLog("❌ Zendesk: Upload failed for \(filename) - \(error.localizedDescription)")
          completion(.failure(FlutterError(
            code: "UPLOAD_FAILED",
            message: "Failed to upload selected image",
            details: nil
          )))
          return
        }

        guard let response = uploadResponse else {
          completion(.failure(FlutterError(
            code: "UPLOAD_FAILED",
            message: "Attachment upload did not return a token",
            details: nil
          )))
          return
        }

        // Do not log uploadToken: short-lived Zendesk secure-download credential.
        NSLog("✅ Zendesk: Uploaded \(filename) successfully")
        responses.append(response)
        uploadNext(index: index + 1)
      }
    }

    uploadNext(index: 0)
  }

  private func attachmentContentType(for filename: String) -> String {
    switch (filename as NSString).pathExtension.lowercased() {
    case "png":
      return "image/png"
    case "jpg", "jpeg":
      return "image/jpeg"
    case "heic":
      return "image/heic"
    case "heif":
      return "image/heif"
    case "webp":
      return "image/webp"
    case "gif":
      return "image/gif"
    default:
      return "image/jpeg"
    }
  }
}

/// The errors the Zendesk iOS SDK (ZendeskCoreSDK 5.0, SupportProvidersSDK 9.0)
/// fails a ticket with. None of them is public API: they were read from the SDK
/// binaries, and the identity check's were also raised against a stub server.
enum ZendeskSdkErrorDomain {
  /// The ticket API answered with an HTTP error. The code is the HTTP status.
  static let http = "com.zendesk.sdk"
  /// Exchanging the identity for an access token failed (code 1000). The
  /// exchange's HTTP status is in the user info under `HTTP Status code`.
  static let tokenExchange = "com.zendesk.sdk.core"
  /// The SDK held no identity when it tried to authenticate.
  static let access = "com.zendesk.core.access"
  /// The identity check that runs before the token exchange failed:
  /// `identityMismatchCode`, 808 when the SDK has no settings that say which
  /// type the app expects (also when the settings request fails offline), or
  /// 809 when a request that needs no access token asked for one.
  static let identityCheck = "com.zendesk.core.identity"
  /// The identity's type differs from the one the SDK app is set up for.
  static let identityMismatchCode = 303
}

/// The name Dart uses for the type of `identity`, as in `expectedAuth`.
func zendeskIdentityName(_ identity: Identity) -> String {
  switch identity.type {
  case .jwt: return "jwt"
  case .anonymous: return "anonymous"
  @unknown default: return "unknown"
  }
}

/// The `details` of the `CREATE_FAILED` error that `createTicket` raises when
/// the Zendesk SDK fails to create a ticket, with the keys Android's
/// `zendeskCreateTicketErrorDetails` uses.
///
/// `status` is the HTTP status, or -1 when none arrived; `networkError` marks
/// an I/O failure; `authFailed` marks a failure to authenticate `identity`,
/// which Dart retries with another identity; `expectedAuth`, `jwt` or
/// `anonymous`, names the identity type the SDK app is set up for, so Dart
/// never retries with a type the app refuses. `identity` is the type the SDK
/// held, and `errorDomain` and `errorCode` identify the error, because iOS
/// gives no reason as specific as Android's.
func zendeskCreateTicketErrorDetails(_ error: Error, identity: String?) -> [String: Any] {
  let nsError = error as NSError
  let underlying = nsError.userInfo[NSUnderlyingErrorKey] as? NSError
  let networkError =
    nsError.domain == NSURLErrorDomain || underlying?.domain == NSURLErrorDomain

  let status: Int
  switch nsError.domain {
  case ZendeskSdkErrorDomain.http:
    status = nsError.code
  case ZendeskSdkErrorDomain.tokenExchange:
    status = zendeskStatusCode(nsError.userInfo["HTTP Status code"]) ?? -1
  default:
    status = -1
  }

  let identityMismatch =
    nsError.domain == ZendeskSdkErrorDomain.identityCheck
    && nsError.code == ZendeskSdkErrorDomain.identityMismatchCode
  let authFailed = !networkError && (
    identityMismatch
      || nsError.domain == ZendeskSdkErrorDomain.tokenExchange
      || nsError.domain == ZendeskSdkErrorDomain.access
      || (nsError.domain == ZendeskSdkErrorDomain.http && status == 401)
  )

  var details: [String: Any] = [
    "status": status,
    "networkError": networkError,
    "authFailed": authFailed,
    "errorDomain": nsError.domain,
    "errorCode": nsError.code,
  ]
  if let identity { details["identity"] = identity }
  if authFailed {
    // The identity check runs before authentication, so an identity that got
    // as far as authenticating has the type the app expects. One refused by
    // the check has the other type.
    let expectedAuth: String?
    switch (identityMismatch, identity) {
    case (true, "jwt"): expectedAuth = "anonymous"
    case (true, "anonymous"): expectedAuth = "jwt"
    case (true, _): expectedAuth = nil
    case (false, let held): expectedAuth = held
    }
    if let expectedAuth { details["expectedAuth"] = expectedAuth }
  }
  return details
}

private func zendeskStatusCode(_ value: Any?) -> Int? {
  guard let value else { return nil }
  switch value {
  case let number as NSNumber: return number.intValue
  case let text as String: return Int(text)
  default: return nil
  }
}

/// The iOS side of `LibraryBackupFiles` (#11841).
///
/// Dart writes a backup to a temporary file and this hands it to the user
/// with an export picker that moves it, so a library of gigabytes is never
/// on disk twice. A backup to restore is opened in place, holding its
/// security-scoped access until Dart has read it twice: once for the header,
/// once for everything.
final class LibraryBackupFilesChannel: NSObject, UIDocumentPickerDelegate {
  static let channelName = "divine/library_backup_files"
  private static let backupTypeIdentifier = "co.openvine.app.library-backup"
  private static let exportDirectoryName = "library_backups"

  // Process-lifetime, like the channel. Holds no engine reference.
  private static var shared: LibraryBackupFilesChannel?

  private enum PendingPick {
    case export(URL)
    case open
  }

  private var pendingResult: FlutterResult?
  private var pendingPick: PendingPick?
  private var accessedURLs: [String: URL] = [:]

  static func setup(messenger: FlutterBinaryMessenger) {
    let instance = LibraryBackupFilesChannel()
    shared = instance
    FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        instance.handle(call, result: result)
      }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    let path = args?["path"] as? String
    switch call.method {
    case "createExport":
      createExport(fileName: args?["fileName"] as? String, result: result)
    case "finishExport":
      guard let path else { return result(Self.noPath) }
      let url = URL(fileURLWithPath: path)
      present(
        UIDocumentPickerViewController(forExporting: [url], asCopy: false),
        pick: .export(url),
        result: result
      )
    case "discardExport":
      if let path { try? FileManager.default.removeItem(atPath: path) }
      result(nil)
    case "pickImport":
      let type = UTType(Self.backupTypeIdentifier) ?? .data
      present(
        UIDocumentPickerViewController(forOpeningContentTypes: [type], asCopy: false),
        pick: .open,
        result: result
      )
    case "releaseImport":
      if let path, let url = accessedURLs.removeValue(forKey: path) {
        url.stopAccessingSecurityScopedResource()
      }
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func createExport(fileName: String?, result: @escaping FlutterResult) {
    let manager = FileManager.default
    let directory = manager.temporaryDirectory
      .appendingPathComponent(Self.exportDirectoryName, isDirectory: true)
    // Only an unfinished export is ever left here, by a crash or a kill.
    try? manager.removeItem(at: directory)
    do {
      try manager.createDirectory(at: directory, withIntermediateDirectories: true)
      let name = (fileName as NSString?)?.lastPathComponent ?? "library.divinebackup"
      let url = directory.appendingPathComponent(name)
      guard manager.createFile(atPath: url.path, contents: nil) else {
        return result(FlutterError(code: "IO", message: "Could not create the backup file", details: nil))
      }
      result(["path": url.path])
    } catch {
      result(FlutterError(code: "IO", message: error.localizedDescription, details: nil))
    }
  }

  private func present(
    _ picker: UIDocumentPickerViewController,
    pick: PendingPick,
    result: @escaping FlutterResult
  ) {
    guard pendingResult == nil else {
      return result(FlutterError(code: "ALREADY_ACTIVE", message: "A backup pick is already in progress", details: nil))
    }
    guard let presenter = Self.topViewController() else {
      return result(FlutterError(code: "NO_CONTROLLER", message: "No view controller to present the picker", details: nil))
    }
    pendingResult = result
    pendingPick = pick
    picker.delegate = self
    presenter.present(picker, animated: true)
  }

  func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
    guard let result = pendingResult, let pick = pendingPick else { return }
    pendingResult = nil
    pendingPick = nil
    switch pick {
    case .export:
      result(true)
    case .open:
      guard let url = urls.first else { return result(nil) }
      let accessing = url.startAccessingSecurityScopedResource()
      // A coordinated read downloads a file that is only in iCloud first.
      DispatchQueue.global(qos: .userInitiated).async {
        var coordinationError: NSError?
        var readable = false
        NSFileCoordinator().coordinate(readingItemAt: url, options: [], error: &coordinationError) { _ in
          readable = true
        }
        DispatchQueue.main.async {
          guard readable else {
            if accessing { url.stopAccessingSecurityScopedResource() }
            return result(FlutterError(
              code: "UNREADABLE",
              message: coordinationError?.localizedDescription,
              details: nil
            ))
          }
          if accessing { self.accessedURLs[url.path] = url }
          result(["path": url.path, "name": url.lastPathComponent])
        }
      }
    }
  }

  func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
    guard let result = pendingResult, let pick = pendingPick else { return }
    pendingResult = nil
    pendingPick = nil
    switch pick {
    case .export(let url):
      try? FileManager.default.removeItem(at: url)
      result(false)
    case .open:
      result(nil)
    }
  }

  private static let noPath = FlutterError(code: "NO_PATH", message: "The call names no file", details: nil)

  private static func topViewController() -> UIViewController? {
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    let scene = scenes.first { $0.activationState == .foregroundActive } ?? scenes.first
    let window = scene?.windows.first { $0.isKeyWindow } ?? scene?.windows.first
    var top = window?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}

/// The iOS side of `InstagramStoryShareService`.
///
/// Instagram takes a story background from the general pasteboard: the app
/// puts the video there under Instagram's own type, then opens the
/// `instagram-stories` scheme, and Instagram shows it in its story composer.
/// Nothing is published until the user posts the story there.
enum InstagramStoryShareChannel {
  static let channelName = "divine/instagram_story_share"

  /// The pasteboard type Instagram reads a story's background video from.
  static let backgroundVideoType = "com.instagram.sharedSticker.backgroundVideo"

  /// Instagram's documented time to live for the shared pasteboard items.
  private static let pasteboardLifetime: TimeInterval = 5 * 60

  /// Instagram's story composer scheme. `canOpenURL` answers for it only
  /// while `LSApplicationQueriesSchemes` lists it.
  static let scheme = "instagram-stories"

  /// The methods `InstagramStoryShareService` calls.
  enum Method {
    static let isAvailable = "isAvailable"
    static let shareVideo = "shareVideo"
  }

  /// The arguments of `shareVideo`.
  enum Argument {
    static let path = "path"
    static let appId = "appId"
  }

  /// The video file exists but holds no bytes.
  struct EmptyVideoError: LocalizedError {
    var errorDescription: String? { "The video file is empty" }
  }

  static func setup(messenger: FlutterBinaryMessenger) {
    FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        switch call.method {
        case Method.isAvailable:
          result(isAvailable)
        case Method.shareVideo:
          let args = call.arguments as? [String: Any]
          shareVideo(
            path: args?[Argument.path] as? String,
            appId: args?[Argument.appId] as? String,
            result: result
          )
        default:
          result(FlutterMethodNotImplemented)
        }
      }
  }

  /// The story composer's URL, which names the sharing app to Instagram.
  static func shareURL(appId: String) -> URL? {
    var components = URLComponents()
    components.scheme = scheme
    components.host = "share"
    components.queryItems = [URLQueryItem(name: "source_application", value: appId)]
    return components.url
  }

  /// What goes on the pasteboard for Instagram: the video, under the one
  /// type its story composer reads a background video from.
  static func pasteboardItems(video: Data) -> [[String: Any]] {
    [[backgroundVideoType: video]]
  }

  /// Local only, so Universal Clipboard never carries the video to the
  /// person's other devices.
  static func writeVideo(_ video: Data, to pasteboard: UIPasteboard) -> Int {
    pasteboard.setItems(
      pasteboardItems(video: video),
      options: [
        .localOnly: true,
        .expirationDate: Date().addingTimeInterval(pasteboardLifetime)
      ]
    )
    return pasteboard.changeCount
  }

  static func clearVideo(from pasteboard: UIPasteboard, ifUnchangedSince changeCount: Int) {
    guard pasteboard.changeCount == changeCount else { return }
    pasteboard.items = []
  }

  /// Names the watermarked copy `WatermarkDownloadService` renders straight
  /// into the app's caches folder, `watermarked_<micros>.mp4`.
  static let renderFilePrefix = "watermarked_"
  static let renderFileExtension = ".mp4"

  /// Whether `path` is a watermarked render directly in the app's caches
  /// folder, the only file the share puts on the pasteboard. Symlinks and `..`
  /// are resolved first, so neither can pass off another file, such as a
  /// decrypted DM video in a folder under the caches, as one.
  static func isShareableVideoPath(_ path: String) -> Bool {
    guard !path.isEmpty,
      let caches = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
    else { return false }
    let file = URL(fileURLWithPath: path).standardizedFileURL.resolvingSymlinksInPath()
    let name = file.lastPathComponent
    // Resolved again: a missing file keeps the `/private` its folder drops.
    let folder = file.deletingLastPathComponent().resolvingSymlinksInPath().path
    return folder == caches.resolvingSymlinksInPath().path
      && name.hasPrefix(renderFilePrefix) && name.hasSuffix(renderFileExtension)
  }

  /// The bytes of the video at `path`, for the pasteboard.
  ///
  /// Throws when the file is missing, unreadable or empty.
  static func readVideo(atPath path: String) throws -> Data {
    // Mapped, not read: the pasteboard copies the bytes itself.
    let video = try Data(contentsOf: URL(fileURLWithPath: path), options: .mappedIfSafe)
    guard !video.isEmpty else { throw EmptyVideoError() }
    return video
  }

  /// What went wrong, as the message of the error Dart receives. Dart logs
  /// it, and that log is what a bug report carries.
  static func errorDetail(_ error: Error) -> String {
    let nsError = error as NSError
    return "\(nsError.domain) \(nsError.code): \(nsError.localizedDescription)"
  }

  // True only when Instagram is installed: `canOpenURL` needs the scheme in
  // `LSApplicationQueriesSchemes`.
  private static var isAvailable: Bool {
    guard let url = URL(string: "\(scheme)://share") else { return false }
    return UIApplication.shared.canOpenURL(url)
  }

  private static func shareVideo(path: String?, appId: String?, result: @escaping FlutterResult) {
    guard let path, let appId, !appId.isEmpty, let url = shareURL(appId: appId) else {
      return result(error("INVALID_ARGUMENT", "A video path and an app id are required"))
    }
    guard isShareableVideoPath(path) else {
      return result(error("INVALID_ARGUMENT", "The video is not the app's watermarked render"))
    }
    guard isAvailable else {
      return result(error("UNAVAILABLE", "Instagram is not installed"))
    }
    let video: Data
    do {
      video = try readVideo(atPath: path)
    } catch let readError {
      return result(error("FILE_UNREADABLE", errorDetail(readError)))
    }
    let pasteboard = UIPasteboard.general
    let changeCount = writeVideo(video, to: pasteboard)
    UIApplication.shared.open(url, options: [:]) { opened in
      if opened {
        result(nil)
      } else {
        clearVideo(from: pasteboard, ifUnchangedSince: changeCount)
        result(error("LAUNCH_FAILED", "Instagram did not open"))
      }
    }
  }

  private static func error(_ code: String, _ message: String) -> FlutterError {
    FlutterError(code: code, message: message, details: nil)
  }
}

/// The iOS side of `IosBackgroundTaskService`.
///
/// Requests short-lived `UIApplication` background execution windows keyed by
/// monotonic opaque tokens so Dart can finish critical lifecycle HTTP requests
/// (such as reporting background notification presence) before iOS suspends the
/// isolate. Also listens synchronously to `didEnterBackgroundNotification` to
/// hold a brief bridge task across the `main -> Dart -> main` method-channel
/// handoff (preventing immediate suspension on screen lock). Every granted task
/// is ended at most once — either when Dart calls `end`, when the bridge hands
/// off/expires, or when iOS invokes the expiration handler.
final class BackgroundTaskChannel {
  static let channelName = "divine/background_task"
  static let transitionBridgeTaskName = "divine.background_transition"
  static let defaultBridgeTimeout: TimeInterval = 2.0

  enum Method {
    static let begin = "begin"
    static let end = "end"
  }

  enum Argument {
    static let name = "name"
    static let taskId = "taskId"
  }

  typealias BeginTask =
    (_ name: String?, _ expirationHandler: @escaping () -> Void)
    -> UIBackgroundTaskIdentifier
  typealias EndTask = (_ identifier: UIBackgroundTaskIdentifier) -> Void

  // Process-lifetime, like the channel. Holds no engine reference.
  private static var shared: BackgroundTaskChannel?

  private let lock = NSLock()
  private let beginTask: BeginTask
  private let endTask: EndTask
  private let notificationCenter: NotificationCenter
  private let bridgeTimeout: TimeInterval
  private var nextToken = 1
  private var activeTasks: [Int: UIBackgroundTaskIdentifier] = [:]
  private var pendingTokens: Set<Int> = []
  private var expiredSynchronouslyTokens: Set<Int> = []
  private var bridgeToken: Int?
  private var bridgeExpiryWorkItem: DispatchWorkItem?
  private var observers: [NSObjectProtocol] = []

  init(
    beginTask: @escaping BeginTask = { name, handler in
      UIApplication.shared.beginBackgroundTask(withName: name, expirationHandler: handler)
    },
    endTask: @escaping EndTask = { identifier in
      UIApplication.shared.endBackgroundTask(identifier)
    },
    notificationCenter: NotificationCenter = .default,
    bridgeTimeout: TimeInterval = defaultBridgeTimeout,
    observeLifecycle: Bool = true
  ) {
    self.beginTask = beginTask
    self.endTask = endTask
    self.notificationCenter = notificationCenter
    self.bridgeTimeout = bridgeTimeout
    if observeLifecycle {
      installLifecycleObservers()
    }
  }

  deinit {
    removeLifecycleObservers()
    endAll()
  }

  static func setup(
    messenger: FlutterBinaryMessenger,
    beginTask: @escaping BeginTask = { name, handler in
      UIApplication.shared.beginBackgroundTask(withName: name, expirationHandler: handler)
    },
    endTask: @escaping EndTask = { identifier in
      UIApplication.shared.endBackgroundTask(identifier)
    },
    notificationCenter: NotificationCenter = .default,
    bridgeTimeout: TimeInterval = defaultBridgeTimeout,
    observeLifecycle: Bool = true
  ) {
    let instance = BackgroundTaskChannel(
      beginTask: beginTask,
      endTask: endTask,
      notificationCenter: notificationCenter,
      bridgeTimeout: bridgeTimeout,
      observeLifecycle: observeLifecycle
    )
    let previous = shared
    shared = instance
    previous?.teardown()
    FlutterMethodChannel(name: channelName, binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        instance.handle(call, result: result)
      }
  }

  /// Begins a background task and returns a monotonic opaque token, or `nil`
  /// when iOS declines to grant background execution time (`.invalid`).
  func begin(name: String?) -> Int? {
    let token = beginTrackedTask(name: name)
    // Dart now owns an explicit task (or iOS declined one); end any short
    // lifecycle bridge task after the new task is already active so there is
    // no unprotected gap between them.
    endBridgeTask()
    return token
  }

  /// Ends the background task for `token` if it is still active. Idempotent.
  func end(token: Int) {
    lock.lock()
    let taskId = activeTasks.removeValue(forKey: token)
    if bridgeToken == token {
      bridgeToken = nil
      bridgeExpiryWorkItem?.cancel()
      bridgeExpiryWorkItem = nil
    }
    lock.unlock()
    if let taskId {
      endTask(taskId)
    }
  }

  /// Removes notification observers and ends every active background task.
  func teardown() {
    removeLifecycleObservers()
    endAll()
  }

  /// Ends every currently active background task.
  func endAll() {
    lock.lock()
    let remaining = activeTasks
    activeTasks.removeAll()
    pendingTokens.removeAll()
    expiredSynchronouslyTokens.removeAll()
    bridgeToken = nil
    let workItem = bridgeExpiryWorkItem
    bridgeExpiryWorkItem = nil
    lock.unlock()
    workItem?.cancel()
    for taskId in remaining.values {
      endTask(taskId)
    }
  }

  private func installLifecycleObservers() {
    let enterBackground = notificationCenter.addObserver(
      forName: UIApplication.didEnterBackgroundNotification,
      object: nil,
      queue: nil
    ) { [weak self] _ in
      self?.beginBridgeTask()
    }
    let enterForeground = notificationCenter.addObserver(
      forName: UIApplication.willEnterForegroundNotification,
      object: nil,
      queue: nil
    ) { [weak self] _ in
      self?.endBridgeTask()
    }
    observers = [enterBackground, enterForeground]
  }

  private func removeLifecycleObservers() {
    for observer in observers {
      notificationCenter.removeObserver(observer)
    }
    observers.removeAll()
  }

  private func beginBridgeTask() {
    let newToken = beginTrackedTask(name: Self.transitionBridgeTaskName)
    guard let newToken else { return }

    let workItem = DispatchWorkItem { [weak self] in
      self?.end(token: newToken)
    }
    lock.lock()
    let previousToken = bridgeToken
    let previousWorkItem = bridgeExpiryWorkItem
    bridgeToken = newToken
    bridgeExpiryWorkItem = workItem
    lock.unlock()

    previousWorkItem?.cancel()
    if let previousToken {
      end(token: previousToken)
    }
    DispatchQueue.main.asyncAfter(
      deadline: .now() + bridgeTimeout,
      execute: workItem
    )
  }

  private func endBridgeTask() {
    lock.lock()
    let token = bridgeToken
    let workItem = bridgeExpiryWorkItem
    bridgeToken = nil
    bridgeExpiryWorkItem = nil
    lock.unlock()

    workItem?.cancel()
    if let token {
      end(token: token)
    }
  }

  private func beginTrackedTask(name: String?) -> Int? {
    lock.lock()
    let token = nextToken
    nextToken += 1
    pendingTokens.insert(token)
    lock.unlock()

    let taskId = beginTask(name) { [weak self] in
      self?.expire(token: token)
    }

    guard taskId != .invalid else {
      lock.lock()
      pendingTokens.remove(token)
      expiredSynchronouslyTokens.remove(token)
      lock.unlock()
      return nil
    }

    lock.lock()
    pendingTokens.remove(token)
    if expiredSynchronouslyTokens.remove(token) != nil {
      lock.unlock()
      endTask(taskId)
      return nil
    }
    activeTasks[token] = taskId
    lock.unlock()
    return token
  }

  private func expire(token: Int) {
    lock.lock()
    if let taskId = activeTasks.removeValue(forKey: token) {
      if bridgeToken == token {
        bridgeToken = nil
        bridgeExpiryWorkItem?.cancel()
        bridgeExpiryWorkItem = nil
      }
      lock.unlock()
      endTask(taskId)
    } else if pendingTokens.contains(token) {
      expiredSynchronouslyTokens.insert(token)
      lock.unlock()
    } else {
      lock.unlock()
    }
  }

  private func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any]
    switch call.method {
    case Method.begin:
      let name = args?[Argument.name] as? String
      result(begin(name: name))
    case Method.end:
      guard let taskId = args?[Argument.taskId] as? Int else {
        result(FlutterError(
          code: "INVALID_ARGUMENT",
          message: "taskId is required",
          details: nil
        ))
        return
      }
      end(token: taskId)
      result(nil)
    default:
      result(FlutterMethodNotImplemented)
    }
  }
}
