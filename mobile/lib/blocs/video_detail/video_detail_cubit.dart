// ABOUTME: Resolves video links with bounded recovery for delayed availability.
// ABOUTME: Owns retry timers, relay readiness, and stale-request cancellation.

import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/video_visibility.dart';
import 'package:openvine/observability/screen_load_telemetry.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart';

part 'video_detail_state.dart';

/// Searches for a route's video while connections or indexing catch up.
class VideoDetailCubit extends Cubit<VideoDetailState>
    with CloseGuardedEmit<VideoDetailState> {
  VideoDetailCubit({
    required VideosRepository Function() videosRepository,
    required bool Function() isRelayReady,
    required Stream<bool> Function() relayReadyStream,
    required VideoVisibility Function(VideoEvent video) visibilityOf,
    bool Function()? isAwaitingAccountStatus,
    Future<void> Function()? askForAccountStatus,
    ScreenLoadTelemetry? loadTelemetry,
  }) : _videosRepository = videosRepository,
       _isRelayReady = isRelayReady,
       _relayReadyStream = relayReadyStream,
       _visibilityOf = visibilityOf,
       _isAwaitingAccountStatus = isAwaitingAccountStatus ?? _never,
       _askForAccountStatus = askForAccountStatus ?? _noAsk,
       _loadTelemetry = loadTelemetry,
       super(const VideoDetailState());

  static const _retryDelays = [
    Duration(seconds: 2),
    Duration(seconds: 4),
    Duration(seconds: 8),
  ];
  static const _searchTimeout = Duration(seconds: 30);

  // Resolve per attempt so replacement clients are used without discarding an
  // already-resolved video or remounting its player when filters change.
  final VideosRepository Function() _videosRepository;
  final bool Function() _isRelayReady;
  final Stream<bool> Function() _relayReadyStream;

  /// What the viewer's settings say about a video. Asked at the time of an
  /// override, so the answer follows their current settings and age
  /// verification.
  final VideoVisibility Function(VideoEvent video) _visibilityOf;

  /// Whether it is not yet known if the account is a protected minor, which
  /// keeps the viewer from confirming 18+.
  final bool Function() _isAwaitingAccountStatus;

  /// Asks for that answer now, completing once it is in or given up on.
  final Future<void> Function() _askForAccountStatus;

  static bool _never() => false;
  static Future<void> _noAsk() async {}

  /// Times each lookup until the video, its hidden notice or the load error
  /// shows; null where unmeasured.
  final ScreenLoadTelemetry? _loadTelemetry;
  StreamSubscription<bool>? _relayReadySubscription;
  Timer? _retryTimer;
  Timer? _timeoutTimer;

  /// Starts a new bounded search, replacing any previous route or request.
  void search({
    required String routeId,
    String? expectedAuthor,
    List<String> fallbackRouteIds = const [],
    VideoEvent? initialVideo,
    bool allowRelayReadyRetry = true,
  }) => _startSearch(
    routeId: routeId,
    expectedAuthor: expectedAuthor,
    fallbackRouteIds: fallbackRouteIds,
    initialVideo: initialVideo,
    allowRelayReadyRetry: allowRelayReadyRetry,
    loadEntryPoint: ScreenLoadEntryPoint.link,
  );

  /// Starts a fresh search after the viewer chooses Retry.
  void retry() => _startSearch(
    routeId: state.routeId,
    expectedAuthor: state.expectedAuthor,
    fallbackRouteIds: state.fallbackRouteIds,
    allowRelayReadyRetry: false,
    loadEntryPoint: ScreenLoadEntryPoint.retry,
  );

  void _startSearch({
    required String routeId,
    required String? expectedAuthor,
    required List<String> fallbackRouteIds,
    required bool allowRelayReadyRetry,
    required String? loadEntryPoint,
    VideoEvent? initialVideo,
  }) {
    if (isClosed) return;
    cancelSearch();
    // A video handed over by the screen that opened this one shows at once,
    // so only a lookup is timed.
    if (initialVideo == null && loadEntryPoint != null) {
      _loadTelemetry?.start(entryPoint: loadEntryPoint);
    } else {
      _loadTelemetry?.dismiss();
    }
    emitIfOpen(
      VideoDetailState(
        routeId: routeId,
        expectedAuthor: expectedAuthor,
        fallbackRouteIds: List.unmodifiable(fallbackRouteIds),
        generation: state.generation,
        status: initialVideo == null
            ? VideoDetailStatus.searching
            : VideoDetailStatus.ready,
        video: initialVideo,
        isVerifyingAge: state.isVerifyingAge,
      ),
    );
    if (initialVideo != null) return;
    _timeoutTimer = Timer(_searchTimeout, _showLoadFailure);
    _loadDetached(allowRelayReadyRetry: allowRelayReadyRetry);
  }

  /// Stops scheduled work and invalidates results already in flight.
  void cancelSearch() {
    _cancelResources();
    if (!isClosed) {
      emitIfOpen(
        state.copyWith(
          generation: state.generation + 1,
          waitingForRelay: false,
        ),
      );
    }
  }

  void _cancelResources() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _timeoutTimer?.cancel();
    _timeoutTimer = null;
    _cancelRelayReadySubscription();
  }

  /// Overrides the viewer's filter for this already-resolved video only,
  /// when the viewer may override what hides it.
  void showHiddenVideoAnyway() {
    final video = state.video;
    if (video == null) return;
    final visibility = _visibilityOf(video);
    if (!visibility.allowsOverride) return;
    emitIfOpen(
      state.copyWith(status: VideoDetailStatus.ready, overridden: visibility),
    );
  }

  /// Verify age on the age notice. Confirming 18+ waits on whether the account
  /// is a protected minor, so while that is unknown this asks for the answer
  /// first, as the feed's Verify age does, and says what the notice does next.
  Future<VerifyAgeOutcome> verifyAge() async {
    if (isClosed || state.isVerifyingAge) return VerifyAgeOutcome.answered;
    if (_isAwaitingAccountStatus()) {
      emitIfOpen(state.copyWith(isVerifyingAge: true));
      try {
        await _askForAccountStatus();
      } finally {
        emitIfOpen(state.copyWith(isVerifyingAge: false));
      }
      // The screen that supplies these checks is gone once this closes.
      if (isClosed) return VerifyAgeOutcome.answered;
      if (_isAwaitingAccountStatus()) return VerifyAgeOutcome.noAnswer;
    }
    // Only a viewer who still has to confirm 18+ goes on to settings; any
    // other answer changes the notice or plays the video.
    final video = state.video;
    final stillAgeGated =
        video != null &&
        _visibilityOf(video).hiddenReason ==
            HiddenVideoReason.ageVerificationRequired;
    return stillAgeGated
        ? VerifyAgeOutcome.openSettings
        : VerifyAgeOutcome.answered;
  }

  /// Looks a hidden video up again after the settings that hid it changed, so
  /// it plays with everything a lookup adds. Not timed: it is neither the
  /// screen's first load nor the viewer's Retry.
  void searchAgainIfHidden() {
    if (state.status != VideoDetailStatus.hiddenBySettings) return;
    _startSearch(
      routeId: state.routeId,
      expectedAuthor: state.expectedAuthor,
      fallbackRouteIds: state.fallbackRouteIds,
      allowRelayReadyRetry: false,
      loadEntryPoint: null,
    );
  }

  /// Completes a timed lookup once its outcome shows. A video the viewer's
  /// settings hide shows a notice instead of the video, so it counts as
  /// empty.
  @override
  void onChange(Change<VideoDetailState> change) {
    super.onChange(change);
    final telemetry = _loadTelemetry;
    if (telemetry == null || !telemetry.isTiming) return;
    switch (change.nextState.status) {
      case VideoDetailStatus.ready:
        telemetry.completeLoaded(itemCount: 1);
      case VideoDetailStatus.hiddenBySettings:
        telemetry.completeLoaded(itemCount: 0);
      case VideoDetailStatus.loadFailed:
        telemetry.completeFailure();
      case VideoDetailStatus.searching:
        break;
    }
  }

  @override
  Future<void> close() {
    _loadTelemetry?.dismiss();
    _cancelResources();
    return super.close();
  }

  bool _isCurrent(int generation) =>
      !isClosed && generation == state.generation;

  void _loadDetached({
    bool allowRelayReadyRetry = true,
    bool recheckUnexplained = true,
  }) {
    final generation = state.generation + 1;
    emitIfOpen(state.copyWith(generation: generation));
    runDetached(
      _load(
        generation,
        allowRelayReadyRetry: allowRelayReadyRetry,
        recheckUnexplained: recheckUnexplained,
      ),
      'search for video',
      logName: 'VideoDetailCubit',
      category: LogCategory.video,
    );
  }

  Future<void> _load(
    int generation, {
    required bool allowRelayReadyRetry,
    required bool recheckUnexplained,
  }) async {
    try {
      final wasRelayReady = _isRelayReady();
      Log.info(
        'Searching for video: ${state.routeId}',
        name: 'VideoDetailCubit',
        category: LogCategory.video,
      );
      final lookup = await _videosRepository().lookupVideoForRouteId(
        state.routeId,
        fallbackRouteIds: state.fallbackRouteIds,
        expectedAuthor: state.expectedAuthor,
        onPlayable: (video) => _onPlayableVideo(generation, video),
      );
      if (!_isCurrent(generation)) return;

      switch (lookup) {
        case VideoRouteFound(:final video, :final hydration):
          _cancelResources();
          emitIfOpen(
            state.copyWith(
              status: VideoDetailStatus.ready,
              video: video,
              waitingForRelay: false,
            ),
          );
          if (hydration != null) {
            _awaitHydration(generation, hydration);
          }
        case VideoRouteHiddenByFilter(:final video):
          if (state.filterOverridden) return;
          // A setting, an age verification or a label can change while the
          // lookup runs, so a hide that nothing explains gets one more lookup.
          if (recheckUnexplained && _visibilityOf(video).hiddenReason == null) {
            _loadDetached(
              allowRelayReadyRetry: allowRelayReadyRetry,
              recheckUnexplained: false,
            );
            return;
          }
          cancelSearch();
          emitIfOpen(
            state.copyWith(
              status: VideoDetailStatus.hiddenBySettings,
              video: video,
            ),
          );
        case VideoRouteMissing():
          // A connected relay can still lag behind notification delivery.
          if (_scheduleRetry()) {
            if (allowRelayReadyRetry && (!wasRelayReady || !_isRelayReady())) {
              _scheduleRelayReadyRetry();
            }
            return;
          }
          _showLoadFailure();
      }
    } catch (error, stackTrace) {
      if (!_isCurrent(generation)) return;
      addError(error, stackTrace);
      final relayReady = _isRelayReady();
      final transient =
          error is FunnelcakeException ||
          error is RelayReadUnavailableException ||
          error is ProofVerdictUnavailableException ||
          error is TimeoutException;
      if (transient && _scheduleRetry()) {
        if (allowRelayReadyRetry && !relayReady) _scheduleRelayReadyRetry();
        return;
      }
      if (allowRelayReadyRetry && !relayReady && _scheduleRelayReadyRetry()) {
        return;
      }
      _showLoadFailure();
    }
  }

  /// Displays a playable video immediately (for example, a localCache hit)
  /// without incrementing [VideoDetailState.generation] so the in-flight stats
  /// hydration for this lookup can still emit updates when it completes.
  void _onPlayableVideo(int generation, VideoEvent video) {
    if (!_isCurrent(generation)) return;
    if (_visibilityOf(video).hiddenReason != null) return;
    _cancelResources();
    emitIfOpen(
      state.copyWith(
        status: VideoDetailStatus.ready,
        video: video,
        waitingForRelay: false,
      ),
    );
  }

  /// Attaches to a background bulk-stats hydration continuation so late stats
  /// responses (past the initial 3s wait or after a transient wake retry)
  /// update the mounted video instead of staying stuck at stale counts.
  void _awaitHydration(
    int generation,
    Future<VideoRouteLookupResult?> hydration,
  ) {
    runDetached(
      () async {
        final result = await hydration;
        if (!_isCurrent(generation) || result == null) return;
        switch (result) {
          case VideoRouteFound(:final video):
            emitIfOpen(
              state.copyWith(status: VideoDetailStatus.ready, video: video),
            );
          case VideoRouteHiddenByFilter(:final video):
            if (state.filterOverridden) return;
            if (_visibilityOf(video).hiddenReason == null) return;
            cancelSearch();
            emitIfOpen(
              state.copyWith(
                status: VideoDetailStatus.hiddenBySettings,
                video: video,
              ),
            );
          case VideoRouteMissing():
            break;
        }
      }(),
      'hydrate video detail stats',
      logName: 'VideoDetailCubit',
      category: LogCategory.video,
    );
  }

  bool _scheduleRetry() {
    if (state.retryCount >= _retryDelays.length) return false;
    final delay = _retryDelays[state.retryCount];
    emitIfOpen(state.copyWith(retryCount: state.retryCount + 1));
    final generation = state.generation;
    Log.info(
      'Video lookup incomplete; searching again in ${delay.inSeconds}s '
      '(retry ${state.retryCount}): ${state.routeId}',
      name: 'VideoDetailCubit',
      category: LogCategory.video,
    );
    _retryTimer = Timer(delay, () {
      if (_isCurrent(generation)) _retryLookup();
    });
    return true;
  }

  void _retryLookup() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _cancelRelayReadySubscription();
    emitIfOpen(state.copyWith(waitingForRelay: false));
    _loadDetached(allowRelayReadyRetry: false);
  }

  bool _scheduleRelayReadyRetry() {
    if (state.waitingForRelay || state.hasRetriedAfterRelayReady) return false;
    emitIfOpen(state.copyWith(waitingForRelay: true));
    _cancelRelayReadySubscription();
    final generation = state.generation;
    void retryWhenReady() {
      if (!_isCurrent(generation)) return;
      emitIfOpen(state.copyWith(hasRetriedAfterRelayReady: true));
      _retryLookup();
    }

    if (_isRelayReady()) {
      retryWhenReady();
      return true;
    }
    _relayReadySubscription = _relayReadyStream().listen((ready) {
      if (ready) retryWhenReady();
    });
    return true;
  }

  void _cancelRelayReadySubscription() {
    final cancelled = _relayReadySubscription?.cancel();
    _relayReadySubscription = null;
    if (cancelled == null) return;
    runDetached(
      cancelled,
      'cancel relay-ready subscription',
      logName: 'VideoDetailCubit',
      category: LogCategory.video,
    );
  }

  void _showLoadFailure() {
    if (isClosed) return;
    Log.warning(
      'Video search exhausted; offering retry: ${state.routeId}',
      name: 'VideoDetailCubit',
      category: LogCategory.video,
    );
    cancelSearch();
    emitIfOpen(state.copyWith(status: VideoDetailStatus.loadFailed));
  }
}
