import Cocoa
import FlutterMacOS
import app_links

@main
class AppDelegate: FlutterAppDelegate {
  override func applicationDidFinishLaunching(_ notification: Notification) {
    let controller : FlutterViewController = mainFlutterWindow?.contentViewController as! FlutterViewController
    NativeCameraPlugin.register(with: controller.registrar(forPlugin: "NativeCameraPlugin"))
    // Divine's own video effects, for the editor preview and the export (#9708).
    // The source is shared with the iOS runner.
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
    ShaderEffectCheckChannel.register(with: controller.engine.binaryMessenger)
    // CameraMacOSPlugin removed - Flutter now has native macOS camera support
  }

  override func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
    return true
  }

  override func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool {
    return true
  }

  override func application(
    _ application: NSApplication,
    continue userActivity: NSUserActivity,
    restorationHandler: @escaping ([NSUserActivityRestoring]) -> Void
  ) -> Bool {
    if let url = AppLinks.shared.getUniversalLink(userActivity) {
      AppLinks.shared.handleLink(link: url.absoluteString)
      return true
    }

    return super.application(
      application,
      continue: userActivity,
      restorationHandler: restorationHandler
    )
  }
}
