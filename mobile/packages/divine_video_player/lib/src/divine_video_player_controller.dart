import 'dart:async';

import 'package:divine_video_player/src/audio_equalizer.dart';
import 'package:divine_video_player/src/audio_track.dart';
import 'package:divine_video_player/src/linux/linux_video_player_backend.dart';
import 'package:divine_video_player/src/video_buffer_profile.dart';
import 'package:divine_video_player/src/video_clip.dart';
import 'package:divine_video_player/src/video_player_state.dart';
import 'package:divine_video_player/src/web/web_video_player_backend.dart';
import 'package:divine_video_player/src/web/web_video_player_backend_factory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:unified_logger/unified_logger.dart';

/// Default maximum size of the Android player's disk cache (500 MB).
///
/// The cache lives at `<cacheDir>/divine_video_cache`, see
/// [kNativeVideoCacheDirectoryName].
const int kDefaultCacheMaxSizeBytes = 500 * 1024 * 1024;

/// Directory under the platform cache directory that holds the Android
/// player's own disk cache (ExoPlayer's `SimpleCache`).
///
/// Nothing is written there on other platforms. The app's storage screen
/// counts and clears the directory by this name, so it is part of the
/// package's contract with `VideoCache.kt`.
const String kNativeVideoCacheDirectoryName = 'divine_video_cache';

/// Logger name for the Dart half of the player.
///
/// Native diagnostics arrive under their own `DivineVideoPlayer.*` names, so
/// this one marks the lines that come from a Dart-side call.
const _logName = 'DivineVideoPlayerController';

/// Controls a native multi-clip video player that treats multiple clips
/// as a single continuous timeline.
///
/// Usage:
/// ```dart
/// final controller = DivineVideoPlayerController();
/// await controller.initialize();
/// await controller.setSource(VideoClip(uri: '/path/to/video.mp4'));
/// await controller.play();
/// // ...
/// await controller.dispose();
/// ```
class DivineVideoPlayerController {
  /// Creates a controller. Call [initialize] before using playback methods.
  ///
  /// When [useTexture] is `true` the native side renders frames into a
  /// Flutter texture instead of a platform view. This allows Flutter
  /// widgets like `ColorFiltered` to affect the video pixels — required
  /// on iOS/macOS where `UiKitView`/`AppKitView` are composited as
  /// separate `CALayer`s that bypass Flutter's rendering pipeline.
  /// Defaults to `false` (platform view).
  ///
  /// When [useLegacySurface] is `true` AND [useTexture] is `true`, the
  /// Android side allocates a legacy `SurfaceTextureEntry` instead of
  /// the default `SurfaceProducer`. The legacy backend has no
  /// surface-recreate callback (so it can't transparently survive
  /// permission dialogs / OEM compositor events), and under
  /// Impeller/Vulkan its texture needs a per-frame GL→Vulkan trampoline
  /// in the engine. It exists as the workaround for a 1-frame ghost
  /// frame that surfaced when many `SurfaceProducer`-backed players
  /// coexisted and a sibling decoder was released on the Exynos C2
  /// driver (the feed flicker). That ghost did not reproduce on Flutter
  /// 3.47.2, and the feed — the screen that opted in for it — moved back
  /// to the producer. The editor's detached-clip players still opt in, so
  /// the timeline player beside them is alone on the producer's pool: two
  /// producer-backed players there showed each other's frames. The legacy
  /// surface goes black while the decoder is rebuilt, as it is at a cut
  /// between clips of different formats, so a player of several clips should
  /// stay on the producer. It also reaches the screen 2 to 3 frames after the
  /// producer, so the player releases its frames that much early while it
  /// plays, which keeps it level with a producer-backed player beside it.
  /// No effect on iOS/macOS. Defaults to `false`.
  ///
  /// [bufferProfile] caps how much media each native player buffers into
  /// memory. Defaults to [VideoBufferProfile.full] (platform defaults);
  /// short-form many-player surfaces like the feed should pass
  /// [VideoBufferProfile.feed] to bound read-ahead on Android and Apple
  /// platforms.
  ///
  /// [exclusivePlayback] opts this controller into the app-wide rule that
  /// only one video plays at a time. Defaults to `true`, which is right for
  /// anything the user perceives as *a* video — a feed item, a preview, a
  /// full-screen player. Pass `false` only for a companion player that is
  /// part of another player's picture rather than a video of its own, such as
  /// the chroma-key backdrop composited behind a keyed clip. See
  /// [_pauseOtherLiveControllers].
  ///
  /// [allowAutomaticPlayback] exempts this player from the Mac host's
  /// explicit-resume rule: [playAutomatically] plays even while unfocused and
  /// the native player resumes after the app regains focus or the Mac wakes.
  /// Pass `true` only for an editor preview the user is working in, never for
  /// a video someone watches. Defaults to `false`. See
  /// [requiresExplicitPlayback].
  ///
  /// [debugLabel] names the surface that owns this player in diagnostic logs.
  /// Player IDs are wall-clock seeded and identical on both sides of the
  /// channel, so a `Player 665404` line in a bug report is only traceable
  /// back to a screen if that screen labelled itself here. The label is
  /// forwarded to the native player, so its lines carry it too.
  DivineVideoPlayerController({
    this.useTexture = false,
    this.useLegacySurface = false,
    this.bufferProfile = VideoBufferProfile.full,
    this.exclusivePlayback = true,
    this.allowAutomaticPlayback = false,
    this.debugLabel,
  }) {
    _ensureNativeLogHandler();
  }

  /// Guards one-time installation of the global-channel handler that
  /// receives native diagnostics (`onNativeLog`).
  static bool _nativeLogHandlerInstalled = false;

  /// Installs the handler that receives curated native diagnostics from the
  /// platform side and forwards them into the app's [UnifiedLogger], so video
  /// playback problems show up in bug reports. Idempotent.
  static void _ensureNativeLogHandler() {
    if (_nativeLogHandlerInstalled) return;
    _nativeLogHandlerInstalled = true;
    _globalChannel.setMethodCallHandler(_handleGlobalChannelCall);
  }

  static final _hostForegroundChanges = StreamController<bool>.broadcast(
    sync: true,
  );

  static int _hostPlaybackEpoch = 0;

  /// Changes when an explicit-Play host loses focus or sleeps. Capture this
  /// before awaiting player setup so a wake cannot revive a pending Play,
  /// even when Flutter reported no lifecycle transition.
  static int get hostPlaybackEpoch {
    _ensureNativeLogHandler();
    return _hostPlaybackEpoch;
  }

  /// Emits `false` when a Mac-hosted app loses focus or, in the macOS build,
  /// the Mac sleeps, and `true` once it is active again.
  ///
  /// Only hosts that require an explicit Play emit: the macOS build and an
  /// iOS build running on a Mac. Elsewhere the stream stays silent.
  static Stream<bool> get hostForegroundChanges {
    _ensureNativeLogHandler();
    return _hostForegroundChanges.stream;
  }

  static Future<dynamic> _handleGlobalChannelCall(MethodCall call) async {
    if (call.method == 'onHostPlaybackForegroundChanged' &&
        call.arguments is bool) {
      final foreground = call.arguments as bool;
      if (!foreground) _hostPlaybackEpoch++;
      _hostForegroundChanges.add(foreground);
      return null;
    }
    if (call.method == 'onNativeLog') {
      final args = call.arguments;
      if (args is Map) {
        _forwardNativeLog(args);
      }
    }
    return null;
  }

  /// Forwards a curated native diagnostic into the app's [UnifiedLogger].
  ///
  /// The native side only sends events worth surfacing for diagnosing
  /// playback problems (player lifecycle, clip-composition skips, asset /
  /// playback errors, audio-track setup) — see `DivineVideoPlayerLog` on each
  /// platform. Per-frame and verbose native logs stay on the device console.
  static void _forwardNativeLog(Map<dynamic, dynamic> args) {
    final message = args['message'] as String?;
    if (message == null || message.isEmpty) return;
    final level = args['level'] as String? ?? 'info';
    final name = args['name'] as String? ?? 'DivineVideoPlayerNative';
    switch (level) {
      case 'error':
        Log.error(message, name: name, category: LogCategory.video);
      case 'warning':
        Log.warning(message, name: name, category: LogCategory.video);
      case 'debug':
        Log.debug(message, name: name, category: LogCategory.video);
      case 'verbose':
        Log.verbose(message, name: name, category: LogCategory.video);
      case 'info':
      default:
        Log.info(message, name: name, category: LogCategory.video);
    }
  }

  /// Whether this player renders via a Flutter texture instead of a
  /// platform view. When `true` the widget should use the [Texture]
  /// widget with [textureId].
  final bool useTexture;

  /// Whether to use the legacy Android `SurfaceTextureEntry` backend
  /// instead of `SurfaceProducer`. See the constructor docs.
  final bool useLegacySurface;

  /// How aggressively the native player buffers media into memory.
  /// See the constructor docs and [VideoBufferProfile].
  final VideoBufferProfile bufferProfile;

  /// Whether this player takes part in the one-video-at-a-time rule.
  /// See the constructor docs and [_pauseOtherLiveControllers].
  final bool exclusivePlayback;

  /// Whether this player is exempt from the Mac host's explicit-Play rule.
  /// See the constructor docs.
  final bool allowAutomaticPlayback;

  /// Names the surface that owns this player in diagnostic logs.
  ///
  /// See the constructor docs. `null` when the owner did not label itself,
  /// which leaves both halves logging a bare `Player <id>`.
  final String? debugLabel;

  static const _globalChannel = MethodChannel('divine_video_player');

  /// Factory for the media_kit backend used on Linux.
  @visibleForTesting
  static LinuxVideoPlayerBackendFactory linuxBackendFactory =
      MediaKitLinuxVideoPlayerBackend.new;

  /// Factory used to create the [WebVideoPlayerBackend] instance.
  ///
  /// The default factory ([createDefaultWebVideoPlayerBackend]) returns an
  /// `HtmlVideoElementBackend` on real web builds. On every other target it
  /// returns a stub that throws — the controller never reaches the factory
  /// when `kIsWeb` is `false`, so this is safe in production.
  ///
  /// **Test usage:** The default factory cannot be used in unit tests because
  /// `HtmlVideoElementBackend` requires a live `HTMLVideoElement` in the
  /// browser DOM — which does not exist in the Dart VM (`flutter test`).
  /// Replace this factory with a fake before calling [initialize], and
  /// combine it with [debugForceWebBackend] to actually activate the web
  /// code path:
  ///
  /// ```dart
  /// setUp(() {
  ///   DivineVideoPlayerController.debugForceWebBackend = true;
  ///   DivineVideoPlayerController.webBackendFactory =
  ///       () => FakeWebVideoPlayerBackend();
  /// });
  ///
  /// tearDown(() {
  ///   DivineVideoPlayerController.debugForceWebBackend = null;
  ///   DivineVideoPlayerController.webBackendFactory =
  ///       createDefaultWebVideoPlayerBackend;
  /// });
  /// ```
  ///
  /// Without both this override and [debugForceWebBackend], the entire web
  /// code path inside the controller is unreachable from unit tests.
  @visibleForTesting
  static WebVideoPlayerBackendFactory webBackendFactory =
      createDefaultWebVideoPlayerBackend;

  /// Test hook that forces Linux backend selection regardless of platform.
  @visibleForTesting
  static bool? debugForceLinuxBackend;

  /// Test hook that forces web backend selection regardless of platform.
  ///
  /// Normally the controller selects the web backend only when `kIsWeb` is
  /// `true`. Because `kIsWeb` is always `false` in the Dart VM (including
  /// all `flutter test` runs), the web code path is unreachable without this
  /// hook.
  ///
  /// Set to `true` before calling [initialize] to force the controller into
  /// the web code path. This **must** be combined with a [webBackendFactory]
  /// override that returns a fake — the default factory creates an
  /// `HtmlVideoElementBackend` that requires a real browser DOM and will
  /// throw in a headless test environment.
  ///
  /// Reset to `null` in `tearDown` to avoid leaking state across tests.
  @visibleForTesting
  static bool? debugForceWebBackend;

  /// Seeded from the current time so that IDs are unique across hot
  /// restarts. Without this, Dart's static reset would reuse id 0
  /// while the native side still holds a zombie player with that ID.
  ///
  /// The modulo keeps the value within int32 range because platform
  /// channels transmit integers as 32-bit on the native side.
  static int _nextId = DateTime.now().microsecondsSinceEpoch % 1000000;

  /// The next player ID that will be assigned by [initialize].
  ///
  /// Exposed so tests can set up mock channels before calling
  /// [initialize].
  @visibleForTesting
  static int get nextId => _nextId;

  /// Resets the player ID counter to 0.
  ///
  /// Call in test `setUp` to make IDs deterministic regardless of
  /// test ordering.
  @visibleForTesting
  static void resetIdCounterForTesting() {
    _nextId = 0;
    _liveControllers.clear();
  }

  static final Set<DivineVideoPlayerController> _liveControllers =
      <DivineVideoPlayerController>{};

  /// Number of controllers that have been initialized and not yet disposed.
  ///
  /// Exposed as an always-on gauge for memory instrumentation; each live
  /// controller holds a native player and its buffers.
  static int get liveControllerCount => _liveControllers.length;

  /// Disposes native player instances that may still be alive.
  ///
  /// Call at app startup to clean up zombie players from a previous
  /// Dart VM (e.g. after hot restart). The native plugin keeps its
  /// process-level state across hot restarts, so old ExoPlayer /
  /// AVPlayer instances and their timers survive unless explicitly
  /// released.
  ///
  /// Releases only the players belonging to the engine that made the call, so
  /// a second live FlutterEngine (the notification isolate) keeps its own.
  ///
  /// No-op on web and Linux, where no native channel is registered.
  static Future<void> disposeAll() {
    if (kIsWeb || defaultTargetPlatform == TargetPlatform.linux) {
      return Future.value();
    }
    return _globalChannel.invokeMethod<void>('disposeAll');
  }

  /// Configures the Android player's disk cache.
  ///
  /// Call once at app startup before creating any controllers. On Android
  /// this sets up ExoPlayer's disk-backed `SimpleCache`, which fills
  /// progressively while an HTTP(S) source streams and serves later reads
  /// of the same URL from disk. Local sources (`VideoClip.file`, or any
  /// non-HTTP URI) are played directly and never copied into it.
  ///
  /// A no-op everywhere else. AVFoundation loads media through its own
  /// stack and never reads `URLCache`, so there is nothing to configure on
  /// iOS or macOS; Windows keeps what it fetched in a bounded in-memory cache
  /// instead of on disk; web and Linux have no native plugin.
  ///
  /// [maxSizeBytes] is the maximum cache size on disk. Defaults to
  /// [kDefaultCacheMaxSizeBytes] (500 MB). Least-recently-used entries
  /// are evicted automatically when the cache is full.
  ///
  /// ```dart
  /// void main() async {
  ///   WidgetsFlutterBinding.ensureInitialized();
  ///   await DivineVideoPlayerController.configureCache();
  ///   runApp(MyApp());
  /// }
  /// ```
  static Future<void> configureCache({
    int maxSizeBytes = kDefaultCacheMaxSizeBytes,
  }) {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return Future.value();
    }
    return _globalChannel.invokeMethod<void>('configureCache', {
      'maxSizeBytes': maxSizeBytes,
    });
  }

  /// Pre-loads video metadata, and on Android the initial buffer of an
  /// HTTP(S) source into the disk cache, without creating a player instance.
  ///
  /// Call this for upcoming videos (e.g. the next item in a feed) so
  /// that playback starts instantly when the user reaches them.
  /// No controller needs to be alive — the work happens on the native
  /// side. On iOS and macOS this only makes a best-effort metadata request;
  /// nothing is retained by this plugin or written to disk there. On
  /// Windows the first MiB of an HTTP(S) file without app headers is kept in
  /// memory, where a player opening the same URL starts from it.
  ///
  /// ```dart
  /// await DivineVideoPlayerController.preload([
  ///   VideoClip.network('https://example.com/next.mp4'),
  /// ]);
  /// ```
  static Future<void> preload(List<VideoClip> clips) {
    return _globalChannel.invokeMethod<void>('preload', {
      'clips': clips.map((c) => c.toMap()).toList(),
    });
  }

  late final int _playerId;
  late final MethodChannel _methodChannel;
  late final EventChannel _eventChannel;
  LinuxVideoPlayerBackend? _linuxBackend;
  WebVideoPlayerBackend? _webBackend;

  final _stateController = StreamController<DivineVideoPlayerState>.broadcast();

  StreamSubscription<dynamic>? _eventSubscription;

  var _state = const DivineVideoPlayerState();
  var _initialized = false;
  var _initializationStarted = false;
  var _disposed = false;
  var _isLinuxBackend = false;
  var _isWebBackend = false;
  bool _requiresExplicitPlayback = false;

  // A newer command can supersede Play while a sibling is still pausing,
  // even if the host never lost focus (e.g. a feed warning just arrived).
  int _playbackRevision = 0;

  // Monotonic epoch bumped by [prepareForReuse] and passed to native
  // `setClips` so stale EventChannel updates from an outgoing video cannot
  // flip `isFirstFrameRendered` or layout dimensions on a recycled slot.
  int _sourceEpoch = 0;
  Future<void>? _pendingReuseReset;

  /// Whether this player requires explicit foreground eligibility and does
  /// not auto-resume after the host loses focus, hides, or sleeps.
  ///
  /// True on macOS, and for an iOS build running on a Mac once [initialize]
  /// has completed, unless [allowAutomaticPlayback] is set.
  bool get requiresExplicitPlayback =>
      !allowAutomaticPlayback &&
      (_requiresExplicitPlayback ||
          (!kIsWeb && defaultTargetPlatform == TargetPlatform.macOS));
  var _firstFrameCompleter = Completer<bool>();

  /// The texture ID returned by the native side when [useTexture] is
  /// `true`. `null` when using platform views.
  int? _textureId;

  /// The texture ID for use with the [Texture] widget.
  ///
  /// Only non-null after [initialize] completes when [useTexture] is
  /// `true`, or on Windows, which has no platform views and renders every
  /// player into a texture.
  int? get textureId => _textureId;

  /// Whether this instance uses the media_kit backend on Linux.
  bool get usesLinuxBackend => _isLinuxBackend;

  /// Whether this controller instance is backed by the web HTML backend.
  bool get usesWebBackend => _isWebBackend;

  /// The current player state.
  DivineVideoPlayerState get state => _state;

  /// Stream of player state updates.
  ///
  /// Emits whenever position, status, or clip index changes.
  Stream<DivineVideoPlayerState> get stateStream => _stateController.stream;

  /// Completes when the first video frame has been rendered to the
  /// native surface.
  ///
  /// Resets each time [setClips] or [setSource] loads new media.
  /// [prepareForReuse] completes a pending wait with false for the outgoing
  /// clip before creating a new wait for the next owner.
  /// Safe to await multiple times — a completed future stays completed
  /// until the next source change.
  /// On Linux, follows the accepted output while a replacement validates,
  /// and completes false if that output fails, stops or retires before
  /// rendering. On Windows it completes false when the loaded media fails
  /// or is stopped before rendering.
  Future<bool> get firstFrameRendered => switch (_linuxBackend) {
    final DesktopVideoFrameReadiness backend => backend.firstFrameRendered,
    _ => _firstFrameCompleter.future,
  };

  /// Whether [initialize] has completed successfully.
  bool get isInitialized => _initialized;

  /// Whether disposal of this controller has begun.
  bool get isDisposed => _disposed;

  /// The platform view type identifier used to render this player's video.
  String get viewType => 'divine_video_player_view';

  /// The player ID passed to the native platform view as a creation parameter.
  int get playerId => _playerId;

  /// Creates the native player instance. Must be called before any
  /// other method.
  ///
  /// Throws [StateError] if called more than once or after disposal.
  Future<void> initialize() async {
    if (_disposed) {
      throw StateError('Controller has been disposed.');
    }
    if (_initializationStarted) {
      throw StateError('Controller is already initialized.');
    }
    _initializationStarted = true;

    _playerId = _nextId++;
    _isWebBackend = debugForceWebBackend ?? kIsWeb;
    _isLinuxBackend =
        !_isWebBackend && (debugForceLinuxBackend ?? _usesLinuxBackend);
    if (_isWebBackend) {
      _webBackend = webBackendFactory();
      await _webBackend!.initialize(
        onStateChanged: _handleWebState,
        onError: _handleEventError,
      );
    } else if (_isLinuxBackend) {
      _linuxBackend = linuxBackendFactory();
      await _linuxBackend!.initialize(
        onStateChanged: _handleLinuxState,
        onError: _handleEventError,
      );
    } else {
      _methodChannel = MethodChannel('divine_video_player/player_$_playerId');
      _eventChannel = EventChannel(
        'divine_video_player/player_$_playerId/events',
      );

      final result = await _globalChannel.invokeMethod<Map<Object?, Object?>>(
        'create',
        {
          'id': _playerId,
          'useTexture': useTexture,
          'allowAutomaticPlayback': allowAutomaticPlayback,
          'useLegacySurface': useLegacySurface,
          'bufferProfile': bufferProfile.wireValue,
          'debugLabel': debugLabel,
        },
      );
      // A late create response must release its player before exposing it.
      if (_disposed) {
        await _disposePlayer();
        return;
      }
      _supportsSurfaceActivity = result?['surfaceActivitySupported'] == true;
      _supportsPlaybackTelemetry =
          result?['playbackTelemetrySupported'] == true;
      _requiresExplicitPlayback = result?['requiresExplicitPlayback'] == true;
      if ((useTexture || _isWindows) && result != null) {
        _textureId = result['textureId'] as int?;
      }

      _eventSubscription = _eventChannel.receiveBroadcastStream().listen(
        _handleEvent,
        onError: _handleEventError,
      );
    }

    // Dart backends can also finish initializing after disposal.
    if (_disposed) {
      await _disposePlayer();
      return;
    }
    _initialized = true;
    _liveControllers.add(this);
  }

  /// Clears future request correlation on live players without reloading them.
  static Future<void> clearPlaybackTelemetryContext() async {
    for (final controller in _liveControllers.toList()) {
      if (controller._isWebBackend || controller._isLinuxBackend) continue;
      try {
        await controller._methodChannel.invokeMethod<void>(
          'clearPlaybackTelemetry',
        );
      } on Object catch (_) {
        // Older native binaries do not support operational telemetry.
      }
    }
  }

  final _playbackNetworkEvents =
      StreamController<Map<String, Object?>>.broadcast(sync: true);

  /// Actual upstream callback samples, separate from native playback state.
  Stream<Map<String, Object?>> get playbackNetworkEvents =>
      _playbackNetworkEvents.stream;

  bool _supportsPlaybackTelemetry = false;
  bool _supportsSurfaceActivity = false;

  /// Native binary supports measured callbacks and correlation revocation.
  /// Older binaries fail closed, including when applying a Dart-only update.
  bool get supportsPlaybackTelemetry => _supportsPlaybackTelemetry;

  /// Sets a single video source.
  ///
  /// Convenience wrapper around [setClips] for the common single-video
  /// case. Replaces any previously loaded clips.
  Future<void> setSource(VideoClip clip) => setClips([clip]);

  /// Sets the list of clips to play as a continuous timeline.
  ///
  /// Replaces any previously loaded clips. The player must be
  /// [isInitialized] before calling this.
  ///
  /// Pass [startPosition] to begin playback at a specific point on the
  /// global timeline. ExoPlayer will start buffering at the matching
  /// clip and local offset directly — no extra seekTo needed.
  Future<void> setClips(
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {
    _ensureInitialized();
    if (clips.isEmpty) {
      throw ArgumentError.value(clips, 'clips', 'must not be empty');
    }
    _playbackRevision++;
    final reset = _pendingReuseReset;
    if (reset != null) {
      await reset;
      _ensureInitialized();
    }
    if (_linuxBackend is! DesktopVideoFrameReadiness &&
        _firstFrameCompleter.isCompleted) {
      _firstFrameCompleter = Completer<bool>();
    }
    if (_isWebBackend) {
      await _webBackend!.setClips(clips, startPosition: startPosition);
      return;
    }
    if (_isLinuxBackend) {
      await _linuxBackend!.setClips(clips, startPosition: startPosition);
      return;
    }
    try {
      await _methodChannel.invokeMethod<void>('setClips', {
        'clips': clips.map((c) => c.toMap()).toList(),
        'sourceEpoch': _sourceEpoch,
        if (startPosition != null && startPosition > Duration.zero)
          'startPositionMs': startPosition.inMilliseconds,
      });
    } on PlatformException catch (e) {
      // The native side cancels an in-flight setClips when a newer call
      // supersedes it. This is benign — the newer call will succeed.
      if (e.code != 'CANCELLED') rethrow;
    }
  }

  /// Starts playback automatically when foreground playback is allowed.
  ///
  /// When [requiresExplicitPlayback] is true (Mac-hosted watching surfaces),
  /// playback starts only while [isForeground] is true and the native host is
  /// active; if unfocused, hidden, or sleeping, the request is skipped rather
  /// than deferred so refocusing or waking never auto-starts playback.
  ///
  /// Throws a [StateError] if called before [initialize] completes.
  Future<void> playAutomatically({bool isForeground = true}) async {
    _ensureInitialized();
    if (requiresExplicitPlayback && !isForeground) {
      Log.debug(
        '$_logTarget: automatic play skipped while host is not foregrounded',
        name: _logName,
        category: LogCategory.video,
      );
      return;
    }
    await play();
  }

  /// Whether this host makes viewers press Play: the macOS build, and an iOS
  /// build running on a Mac, which Flutter reports as iOS.
  ///
  /// Answers `false` when the iOS plugin is missing or gives no answer.
  static Future<bool> requiresExplicitPlaybackOnHost() async {
    if (kIsWeb) return false;
    if (defaultTargetPlatform == TargetPlatform.macOS) return true;
    if (defaultTargetPlatform != TargetPlatform.iOS) return false;
    try {
      return await _globalChannel.invokeMethod<bool>(
            'requiresExplicitPlayback',
          ) ??
          false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Starts or resumes playback.
  ///
  /// Disposal, new media or a newer playback command cancels a pending start
  /// while other players are pausing. Losing focus on an explicit-Play host
  /// also cancels that start. On iPhone and iPad, a start made
  /// while inactive waits for the app to return to the foreground, unless the
  /// clip has ended; [pause], [stop] or new media cancel that wait.
  Future<void> play() async {
    _ensureInitialized();
    Log.debug(
      '$_logTarget: play() requested',
      name: _logName,
      category: LogCategory.video,
    );
    if (exclusivePlayback) {
      final epoch = _hostPlaybackEpoch;
      final sourceEpoch = _sourceEpoch;
      final revision = ++_playbackRevision;
      await _pauseOtherLiveControllers();
      if (_disposed ||
          sourceEpoch != _sourceEpoch ||
          revision != _playbackRevision) {
        return;
      }
      if (requiresExplicitPlayback && epoch != _hostPlaybackEpoch) return;
    }
    if (_isWebBackend) return _webBackend!.play();
    if (_isLinuxBackend) return _linuxBackend!.play();
    await _methodChannel.invokeMethod<void>('play');
  }

  /// Pauses playback.
  Future<void> pause() async {
    _ensureInitialized();
    _playbackRevision++;
    Log.debug(
      '$_logTarget: pause() requested',
      name: _logName,
      category: LogCategory.video,
    );
    if (_isWebBackend) return _webBackend!.pause();
    if (_isLinuxBackend) return _linuxBackend!.pause();
    await _methodChannel.invokeMethod<void>('pause');
  }

  /// Resets media and transient state so this initialized controller (and its
  /// native player, texture, and warm decoder) can be pooled and reused for
  /// another video without a full teardown/create round-trip.
  ///
  /// Drops any late-arriving native state events from the outgoing clip via a
  /// monotonic source epoch so a recycled slot never flashes a stale first
  /// frame or stale dimensions. Falls back to [stop] on older native binaries
  /// that do not implement `resetForReuse`.
  Future<void> prepareForReuse() => _pendingReuseReset ??= _resetForReuse()
      .whenComplete(() => _pendingReuseReset = null);

  Future<void> _resetForReuse() async {
    _ensureInitialized();
    _sourceEpoch++;
    _playbackRevision++;
    _state = DivineVideoPlayerState(
      volume: _state.volume,
      isLooping: _state.isLooping,
    );
    if (_linuxBackend is! DesktopVideoFrameReadiness) {
      if (!_firstFrameCompleter.isCompleted) {
        _firstFrameCompleter.complete(false);
      }
      _firstFrameCompleter = Completer<bool>();
    }
    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
    if (_isWebBackend) {
      await _webBackend!.stop();
    } else if (_isLinuxBackend) {
      await _linuxBackend!.stop();
    } else {
      try {
        await _methodChannel.invokeMethod<void>('resetForReuse');
      } on MissingPluginException {
        await _methodChannel.invokeMethod<void>('stop');
      }
    }
  }

  /// Stops playback and clears the current media.
  ///
  /// After calling this the player surface is blank (no stale frame)
  /// and position resets to zero.  The player remains alive and can
  /// be reused by calling [setSource] or [setClips] again.
  Future<void> stop() async {
    _ensureInitialized();
    _playbackRevision++;
    Log.debug(
      '$_logTarget: stop() requested',
      name: _logName,
      category: LogCategory.video,
    );
    if (_isWebBackend) return _webBackend!.stop();
    if (_isLinuxBackend) return _linuxBackend!.stop();
    await _methodChannel.invokeMethod<void>('stop');
    _settleDesktopFirstFrame();
  }

  /// Seeks to [position] on the global timeline.
  Future<void> seekTo(Duration position) async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.seekTo(position);
    if (_isLinuxBackend) return _linuxBackend!.seekTo(position);
    await _methodChannel.invokeMethod<void>('seekTo', {
      'positionMs': position.inMilliseconds,
    });
  }

  /// Replaces the per-clip volumes of the loaded clips without reloading
  /// them, one entry per clip passed to [setClips] (0.0 silent, 1.0 original,
  /// above 1.0 amplified).
  ///
  /// Cheap enough to follow a volume control while it is dragged; ignored
  /// when [volumes] does not have one entry per loaded clip. Native only: the
  /// web and Linux backends keep the volumes [setClips] gave them. Windows
  /// amplifies above 1.0 only when the app manifest registers the plugin's
  /// audio effect (see the package README), and plays at 1.0 otherwise.
  Future<void> setClipVolumes(List<double> volumes) async {
    _ensureInitialized();
    if (_isWebBackend || _isLinuxBackend) return;
    await _methodChannel.invokeMethod<void>('setClipVolumes', {
      'volumes': [
        for (final volume in volumes)
          if (volume < 0) 0.0 else volume,
      ],
    });
  }

  /// Replaces the equalizers of the loaded clips without reloading them, one
  /// entry per clip passed to [setClips]; `null` plays a clip unchanged.
  ///
  /// Cheap enough to follow an equalizer control while it is dragged, except
  /// for a single looping clip on Android: its sound is filtered again once
  /// the equalizer has rested for about half a second, so the new curve is
  /// heard then rather than during the drag. Ignored when [equalizers] does
  /// not have one entry per loaded clip. Native only, and only on players
  /// created with [VideoBufferProfile.full]; Windows also needs the app
  /// manifest to register the plugin's audio effect (see the package
  /// README).
  Future<void> setClipEqualizers(List<AudioEqualizer?> equalizers) async {
    _ensureInitialized();
    if (_isWebBackend || _isLinuxBackend) return;
    await _methodChannel.invokeMethod<void>('setClipEqualizers', {
      // One entry per clip, so a clip without an equalizer is a null.
      'equalizers': equalizers.map(_equalizerMap).toList(),
    });
  }

  static Map<String, dynamic>? _equalizerMap(AudioEqualizer? equalizer) =>
      equalizer == null || equalizer.isFlat ? null : equalizer.toMap();

  /// Whether this player's surface should repaint when the app foregrounds.
  /// Standalone players are active by default.
  Future<void> setSurfaceActive({required bool active}) async {
    _ensureInitialized();
    if (!_supportsSurfaceActivity) return;
    await _methodChannel.invokeMethod<void>('setSurfaceActive', {
      'active': active,
    });
  }

  /// Sets the volume (0.0 silent, 1.0 full).
  Future<void> setVolume(double volume) async {
    _ensureInitialized();
    final vol = volume.clamp(0.0, 1.0);
    if (_isWebBackend) return _webBackend!.setVolume(vol);
    if (_isLinuxBackend) return _linuxBackend!.setVolume(vol);
    _state = _state.copyWith(volume: vol);
    _stateController.add(_state);
    await _methodChannel.invokeMethod<void>('setVolume', {'volume': vol});
  }

  /// Sets the playback speed multiplier.
  Future<void> setPlaybackSpeed(double speed) async {
    _ensureInitialized();
    if (speed == 0) _playbackRevision++;
    if (_isWebBackend) return _webBackend!.setPlaybackSpeed(speed);
    if (_isLinuxBackend) return _linuxBackend!.setPlaybackSpeed(speed);
    await _methodChannel.invokeMethod<void>('setPlaybackSpeed', {
      'speed': speed,
    });
  }

  /// Draws the frame effects the app registered natively under each
  /// effect's `id` on the video, for a preview of what an export renders.
  ///
  /// Each entry is a map of `id`, `params`, and `startUs` / `endUs` on the
  /// player's timeline (null for open). An empty list switches them off. An
  /// entry's optional `shapeMasks` limit the effect to a shape over the
  /// player's frame, once the app registered masks natively with
  /// `VideoFrameEffects.registerMasks`: pieces of a `fromUs` on the player's
  /// timeline and a `shapeMask`, a mask as pro_video_editor's
  /// `LayerShapeMask.toMap` writes it, its keyframes timed from `startUs`.
  /// Each piece holds from its `fromUs` until the next one, the first one also
  /// before it starts, so a mask can sit differently on each clip.
  /// Effects that look at earlier frames get them from what the player shows
  /// while playing, and after a seek from frames decoded for them. On iOS and
  /// macOS a texture player can draw their final output at the size the
  /// `DivineVideoPlayer` widget shows it at, when that is smaller than the
  /// video (see [reportShownSize]). Intermediate effects keep the video's
  /// size so later effects can sample their detail.
  ///
  /// **Note:** Android, iOS and macOS; elsewhere this does nothing. On Android
  /// the first non-empty list prepares the player again once.
  Future<void> setFrameEffects(List<Map<String, Object?>> effects) async {
    _ensureInitialized();
    if (_isWebBackend || _isLinuxBackend) return;
    await _methodChannel.invokeMethod<void>('setFrameEffects', {
      'effects': effects,
    });
  }

  /// Whether the native player draws frame effects at the size its texture
  /// shows at: a texture player on iOS and macOS.
  bool get _reportsShownSize =>
      useTexture &&
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  /// The size, in physical pixels, each widget showing this player shows its
  /// texture at.
  final _shownSizes = <Object, Size>{};

  /// The size last sent to the native player, so an unchanged one is not.
  Size? _sentShownSize;

  /// Records the size, in physical pixels, the widget [shower] shows this
  /// player's texture at, or forgets it when [size] is null.
  ///
  /// On iOS and macOS a texture player can draw the final effect of
  /// [setFrameEffects] at the largest size any widget shows the video at,
  /// when every effect supports it and that size is smaller than the video.
  /// Intermediate effects keep the video's detail for later effects to
  /// sample. The export keeps the video's size. Elsewhere this sends nothing.
  @internal
  void reportShownSize(Object shower, Size? size) {
    if (size == null) {
      _shownSizes.remove(shower);
    } else {
      _shownSizes[shower] = size;
    }
    if (!_reportsShownSize || !_initialized || _disposed) return;
    Size? largest;
    for (final shown in _shownSizes.values) {
      largest = largest == null
          ? shown
          : Size(
              shown.width > largest.width ? shown.width : largest.width,
              shown.height > largest.height ? shown.height : largest.height,
            );
    }
    if (largest == _sentShownSize) return;
    _sentShownSize = largest;
    unawaited(
      _methodChannel.invokeMethod<void>(
        'setFrameEffectsShownSize',
        largest == null
            ? null
            : {'width': largest.width, 'height': largest.height},
      ),
    );
  }

  /// Enables or disables looping.
  ///
  /// When enabled, playback restarts from the beginning after all
  /// clips finish.
  Future<void> setLooping({required bool looping}) async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.setLooping(looping: looping);
    if (_isLinuxBackend) return _linuxBackend!.setLooping(looping: looping);
    await _methodChannel.invokeMethod<void>('setLooping', {'looping': looping});
  }

  /// Jumps playback to the start of the clip at [index].
  Future<void> jumpToClip(int index) async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.jumpToClip(index);
    if (_isLinuxBackend) return _linuxBackend!.jumpToClip(index);
    await _methodChannel.invokeMethod<void>('jumpToClip', {'index': index});
  }

  /// Sets overlay audio tracks that play in sync with the video.
  ///
  /// Each track is mixed on top of the video's original audio with
  /// independent volume, video-timeline range, and track range.
  ///
  /// Replaces any previously set audio tracks.
  Future<void> setAudioTracks(List<AudioTrack> tracks) async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.setAudioTracks(tracks);
    if (_isLinuxBackend) return _linuxBackend!.setAudioTracks(tracks);
    await _methodChannel.invokeMethod<void>('setAudioTracks', {
      'tracks': tracks.map((t) => t.toMap()).toList(),
    });
  }

  /// Removes all overlay audio tracks.
  Future<void> removeAllAudioTracks() async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.removeAllAudioTracks();
    if (_isLinuxBackend) return _linuxBackend!.removeAllAudioTracks();
    await _methodChannel.invokeMethod<void>('removeAllAudioTracks');
  }

  /// Sets the volume of the overlay audio track at [index]
  /// (0.0 silent, 1.0 original, above 1.0 amplified; Windows amplifies only
  /// when the app manifest registers the plugin's audio effect).
  ///
  /// Has no effect if [index] is out of range.
  Future<void> setAudioTrackVolume(int index, double volume) async {
    _ensureInitialized();
    if (_isWebBackend) return _webBackend!.setAudioTrackVolume(index, volume);
    if (_isLinuxBackend) {
      return _linuxBackend!.setAudioTrackVolume(index, volume);
    }
    await _methodChannel.invokeMethod<void>('setAudioTrackVolume', {
      'index': index,
      'volume': volume < 0 ? 0.0 : volume,
    });
  }

  /// Sets the equalizer of the overlay audio track at [index]; `null` plays it
  /// unchanged. Heard without reloading the track.
  ///
  /// Has no effect if [index] is out of range. Native only; Windows also
  /// needs the app manifest to register the plugin's audio effect.
  Future<void> setAudioTrackEqualizer(
    int index,
    AudioEqualizer? equalizer,
  ) async {
    _ensureInitialized();
    if (_isWebBackend || _isLinuxBackend) return;
    await _methodChannel.invokeMethod<void>('setAudioTrackEqualizer', {
      'index': index,
      if (equalizer != null && !equalizer.isFlat)
        'equalizer': equalizer.toMap(),
    });
  }

  /// Releases all native resources. The controller cannot be reused
  /// after disposal.
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _liveControllers.remove(this);

    // Cancel the event subscription before disposing the native player.
    // The native dispose tears down the EventChannel stream handler, so if
    // dispose races ahead of the cancel message the channel is already gone
    // and Flutter throws MissingPluginException on the cancel call.
    await _eventSubscription?.cancel();
    _eventSubscription = null;

    await Future.wait<void>([
      if (_initialized) _disposePlayer(),
      _stateController.close(),
      _playbackNetworkEvents.close(),
    ]);
  }

  // -- internals --

  Future<void> _disposePlayer() {
    if (_isWebBackend) return _webBackend!.dispose();
    if (_isLinuxBackend) return _linuxBackend!.dispose();
    return _globalChannel.invokeMethod<void>('dispose', {'id': _playerId});
  }

  /// Enforces Divine's app-wide invariant that only one live
  /// [DivineVideoPlayerController] is playing at a time.
  ///
  /// Controllers with [exclusivePlayback] set to `false` sit outside the rule
  /// in both directions: they neither pause anyone when they start, nor get
  /// paused when someone else does. Otherwise a companion player and the clip
  /// it belongs to would stop each other — whichever started last would win.
  Future<void> _pauseOtherLiveControllers() async {
    final otherControllers = _liveControllers
        .where(
          (controller) =>
              !identical(controller, this) &&
              controller.exclusivePlayback &&
              controller._initialized &&
              !controller._disposed,
        )
        .toList(growable: false);
    if (otherControllers.isEmpty) return;

    // The only record that a player was stopped by *someone else* rather than
    // by its own screen. Without it a pause from this rule is indistinguishable
    // from the user pressing pause.
    Log.info(
      '$_logTarget: exclusive playback pausing ${otherControllers.length} '
      'sibling player(s): '
      '${otherControllers.map((c) => c._logTarget).join(', ')}',
      name: _logName,
      category: LogCategory.video,
    );

    await Future.wait<void>(
      otherControllers.map((controller) async {
        try {
          await controller.pause();
        } on Object catch (error) {
          Log.warning(
            '$_logTarget: failed to pause sibling player '
            '${controller._logTarget} before starting playback: $error',
            name: _logName,
            category: LogCategory.video,
          );
        }
      }),
    );
  }

  /// Identifies this player in diagnostic logs.
  ///
  /// Reads [_playerId], so it is only safe after [initialize] has run.
  String get _logTarget => debugLabel == null
      ? 'Player $_playerId'
      : 'Player $_playerId ($debugLabel)';

  void _ensureInitialized() {
    if (!_initialized) {
      throw StateError(
        'Controller is not initialized. Call initialize() first.',
      );
    }
    if (_disposed) {
      throw StateError('Controller has been disposed.');
    }
  }

  void _handleEvent(dynamic event) {
    if (event is! Map) return;
    final map = event.cast<Object?, Object?>();
    if (map['type'] == 'playback_network') {
      if (!_playbackNetworkEvents.isClosed) {
        _playbackNetworkEvents.add(map.cast<String, Object?>());
      }
      return;
    }
    if (_pendingReuseReset != null) return;
    final eventEpoch = map['sourceEpoch'];
    if (eventEpoch is int && eventEpoch < _sourceEpoch) return;
    final update = DivineVideoPlayerState.fromMap(map);
    // A listener that attaches later must never replay a completed lap.
    _state = update.didCompleteLoop ? update.copyWith() : update;

    if (_state.isFirstFrameRendered && !_firstFrameCompleter.isCompleted) {
      _firstFrameCompleter.complete(true);
    }
    if (_state.hasError) _settleDesktopFirstFrame();
    if (!_stateController.isClosed) {
      _stateController.add(update);
    }
  }

  /// Completes [firstFrameRendered] with false on Windows once the loaded
  /// media can no longer render, matching the media_kit backend on Linux.
  ///
  /// Android and Apple platforms leave the future pending until the next
  /// load instead.
  void _settleDesktopFirstFrame() {
    if (_isWindows && !_firstFrameCompleter.isCompleted) {
      _firstFrameCompleter.complete(false);
    }
  }

  void _handleLinuxState(DivineVideoPlayerState state) {
    _state = state;
    if (_state.isFirstFrameRendered && !_firstFrameCompleter.isCompleted) {
      _firstFrameCompleter.complete(true);
    }
    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
  }

  void _handleWebState(DivineVideoPlayerState state) {
    _state = state;
    if (_state.isFirstFrameRendered && !_firstFrameCompleter.isCompleted) {
      _firstFrameCompleter.complete(true);
    }
    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
  }

  void _handleEventError(Object error) {
    _state = _state.copyWith(status: PlaybackStatus.error);
    if (!_stateController.isClosed) {
      _stateController.add(_state);
    }
  }

  bool get _usesLinuxBackend =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.linux;

  /// Windows plays through the plugin's native Media Foundation player,
  /// which renders into a texture because Windows has no platform views.
  static bool get _isWindows =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.windows;

  /// Builds the media_kit video surface on Linux.
  ///
  /// See [LinuxVideoPlayerBackend.buildView] for [stretchToBox].
  @internal
  Widget buildLinuxView({bool stretchToBox = false}) {
    if (!_isLinuxBackend || _linuxBackend == null) {
      throw StateError('Linux view is not available.');
    }
    return _linuxBackend!.buildView(stretchToBox: stretchToBox);
  }

  /// Builds the web video surface for this controller instance.
  ///
  /// See [WebVideoPlayerBackend.buildView] for [stretchToBox].
  @internal
  Widget buildWebView({bool stretchToBox = false}) {
    if (!_isWebBackend || _webBackend == null) {
      throw StateError('Web view is not available.');
    }
    return _webBackend!.buildView(stretchToBox: stretchToBox);
  }
}
