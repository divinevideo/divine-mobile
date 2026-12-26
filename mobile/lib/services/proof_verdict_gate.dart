// ABOUTME: The backend's proof verdicts for relay videos, asked for in batches
// ABOUTME: and remembered, so "verified only" can judge videos relays deliver.

import 'dart:async';
import 'dart:math';

import 'package:models/models.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show isNewerVideoRevision, mergeProofSummary;

/// The backend's proof verdict for each of the event ids it has one for.
///
/// Throws when the backend cannot be asked, for instance with
/// [ProofVerdictsUnavailable]; the gate then asks again later.
typedef ProofVerdictLookup =
    Future<Map<String, ProofVerificationSummary>> Function(
      List<String> eventIds,
    );

/// Thrown by a [ProofVerdictLookup] that has no backend to ask.
class ProofVerdictsUnavailable implements Exception {
  /// Creates the exception.
  const ProofVerdictsUnavailable();

  @override
  String toString() => 'ProofVerdictsUnavailable: no backend to ask';
}

/// The backend's proof verdicts for relay videos.
///
/// A relay delivers a video without that verdict, and under "verified only"
/// only the verdict lets a video through, so judging it on arrival would hide
/// every one. The gate asks about such videos in batches, one request at a
/// time, and remembers each answer: [withKnownVerdict] then attaches it to any
/// copy of the video. A video [hold] keeps is handed back once answered, with
/// its verdict attached or unchanged when the backend has none, so the
/// caller's filter judges it strictly.
///
/// A request that fails is not an answer: its videos stay waiting and are
/// asked about again after [retryDelay], doubling up to [maxRetryDelay].
/// Missing or undecided (`present` / `unknown`) answers expire after
/// [undecidedTtl] so a later resend or resubscribe can check again once the
/// backend finishes judging the video.
class ProofVerdictGate {
  /// Creates a gate that asks [lookUpVerdicts] about videos while
  /// [verifiedOnly] is on, gathering the ones that arrive within [batchWindow]
  /// into one request.
  ProofVerdictGate({
    required ProofVerdictLookup lookUpVerdicts,
    required bool Function() verifiedOnly,
    this.batchWindow = const Duration(milliseconds: 300),
    this.retryDelay = const Duration(seconds: 15),
    this.undecidedTtl = const Duration(minutes: 2),
    DateTime Function()? now,
  }) : _lookUpVerdicts = lookUpVerdicts,
       _verifiedOnly = verifiedOnly,
       _now = now ?? DateTime.now;

  /// How long the gate gathers videos before it asks about them.
  final Duration batchWindow;

  /// How long the gate waits before asking again after a failed request.
  final Duration retryDelay;

  /// How long a missing or undecided answer is remembered before a later
  /// arrival asks the backend again.
  final Duration undecidedTtl;

  /// The longest wait between retries.
  static const Duration maxRetryDelay = Duration(minutes: 5);

  /// The most event ids one request names.
  static const int maxIdsPerRequest = 100;

  /// How many answers the gate remembers, so it does not ask again.
  static const int maxRememberedIds = 2000;

  /// How many videos may wait for an answer; the oldest are dropped first.
  static const int maxWaitingIds = 2000;

  final ProofVerdictLookup _lookUpVerdicts;
  final bool Function() _verifiedOnly;
  final DateTime Function() _now;
  // Map literals keep insertion order, so the first id is the oldest.
  final _waiting = <String, List<_HeldVideo>>{};
  final _asking = <String, List<_HeldVideo>>{};
  // A null verdict means the backend had no answer yet; undecided entries
  // carry an expiry so a later resend can ask again.
  final _verdicts = <String, _RememberedVerdict>{};
  Timer? _timer;
  var _failures = 0;
  var _disposed = false;

  /// Whether "verified only" is on, so a video without a verdict waits.
  bool get waitsForVerdicts => !_disposed && _verifiedOnly();

  /// Whether [video] has to wait for its verdict before "verified only" can
  /// accept it.
  bool awaitsVerdict(VideoEvent video) =>
      waitsForVerdicts &&
      video.id.isNotEmpty &&
      video.proofSummary == null &&
      !video.countsAsArchiveVine &&
      _remembered(video.id) == null;

  /// [video] with the verdict the backend gave an earlier copy of it, if any.
  /// Asks about nothing.
  VideoEvent withKnownVerdict(VideoEvent video) {
    if (video.proofSummary != null) return video;
    final verdict = _remembered(video.id)?.verdict;
    return verdict == null ? video : video.copyWith(proofSummary: verdict);
  }

  /// [video] with the backend's decided verdict on it when known, or else
  /// that of a revision among [sent] it replaces that plays the same file:
  /// the answer describes the media, so a caption edit keeps it. Asks about
  /// nothing.
  VideoEvent withCarriedVerdict(VideoEvent video, Iterable<VideoEvent> sent) {
    final own = withKnownVerdict(video);
    final verdict = own.proofSummary?.verdict;
    if (verdict == .verified || verdict == .rejected) return own;
    final carried = [
      for (final old in sent)
        if (old.id == video.id || isNewerVideoRevision(video, old))
          ?mergeProofSummary(video, withKnownVerdict(old)),
    ].firstOrNull;
    return own.copyWith(proofSummary: carried);
  }

  /// Holds [video] when it [awaitsVerdict] and returns whether it did.
  ///
  /// [onAnswered] later receives the video with the backend's verdict
  /// attached, or unchanged when the backend has none.
  bool hold(VideoEvent video, void Function(VideoEvent video) onAnswered) {
    if (!awaitsVerdict(video)) return false;
    _wait(video.id).add((video, onAnswered));
    return true;
  }

  /// The held copies of any revision of [video], itself included.
  Iterable<VideoEvent> heldRevisionsOf(VideoEvent video) => [
    for (final held in [..._waiting.values, ..._asking.values])
      for (final (copy, _) in held)
        if (copy.pubkey == video.pubkey &&
            copy.stableId == video.stableId &&
            copy.referenceKind == video.referenceKind)
          copy,
  ];

  /// Hands every video it holds back unchanged once "verified only" is off,
  /// when none of them waits for a verdict any more, and stops asking. A
  /// request already out hands its videos back when it ends.
  void handBackIfNotWaiting() {
    if (_disposed || waitsForVerdicts) return;
    _timer?.cancel();
    _timer = null;
    _failures = 0;
    final held = [for (final videos in _waiting.values) ...videos];
    _waiting.clear();
    for (final (video, onAnswered) in held) {
      _answer(video, onAnswered);
    }
  }

  /// Stops asking and drops every video it holds.
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    _timer = null;
    _waiting.clear();
    _asking.clear();
  }

  List<_HeldVideo> _wait(String id) {
    final waiting = _asking[id] ?? _waiting.putIfAbsent(id, () => []);
    if (_waiting.length > maxWaitingIds) _waiting.remove(_waiting.keys.first);
    _schedule(batchWindow);
    return waiting;
  }

  void _schedule(Duration delay) {
    if (_timer != null || _asking.isNotEmpty || _waiting.isEmpty) return;
    _timer = Timer(delay, _askAboutWaitingVideos);
  }

  Future<void> _askAboutWaitingVideos() async {
    _timer = null;
    for (final id in _waiting.keys.take(maxIdsPerRequest).toList()) {
      _asking[id] = _waiting.remove(id)!;
    }
    final Map<String, ProofVerificationSummary> verdicts;
    try {
      verdicts = await _lookUpVerdicts(_asking.keys.toList());
    } on Exception catch (error, stackTrace) {
      if (_disposed) return;
      _failures++;
      Log.warning(
        'Proof verdict lookup failed for ${_asking.length} relay video(s); '
        'asking again later',
        name: 'ProofVerdictGate',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      // Back in front of the queue, so they are asked first.
      final retried = {..._asking, ..._waiting};
      _asking.clear();
      _waiting
        ..clear()
        ..addAll(retried);
      if (!waitsForVerdicts) return handBackIfNotWaiting();
      final backoff = retryDelay * pow(2, min(_failures - 1, 5));
      _schedule(backoff > maxRetryDelay ? maxRetryDelay : backoff);
      return;
    }
    if (_disposed) return;
    _failures = 0;
    final answered = Map.of(_asking);
    _asking.clear();
    for (final MapEntry(key: id, value: held) in answered.entries) {
      final verdict = verdicts[id];
      _remember(id, verdict);
      for (final (video, onAnswered) in held) {
        _answer(
          verdict == null ? video : video.copyWith(proofSummary: verdict),
          onAnswered,
        );
      }
    }
    if (_disposed) return;
    _schedule(batchWindow);
  }

  /// Hands [video] to [onAnswered]. One holder's failure must not keep the
  /// others' videos back.
  void _answer(VideoEvent video, void Function(VideoEvent) onAnswered) {
    try {
      onAnswered(video);
    } on Object catch (error, stackTrace) {
      Log.error(
        'Showing a relay video after its proof verdict failed',
        name: 'ProofVerdictGate',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  _RememberedVerdict? _remembered(String id) {
    final entry = _verdicts[id];
    if (entry == null) return null;
    final expiresAt = entry.expiresAt;
    if (expiresAt != null && !_now().isBefore(expiresAt)) {
      _verdicts.remove(id);
      return null;
    }
    return entry;
  }

  void _remember(String id, ProofVerificationSummary? verdict) {
    final isFinal =
        verdict != null && verdict.verdict != ProofVerdict.undecided;
    _verdicts
      ..remove(id)
      ..[id] = (
        verdict: verdict,
        expiresAt: isFinal ? null : _now().add(undecidedTtl),
      );
    if (_verdicts.length > maxRememberedIds) {
      _verdicts.remove(_verdicts.keys.first);
    }
  }
}

typedef _RememberedVerdict = ({
  ProofVerificationSummary? verdict,
  DateTime? expiresAt,
});

typedef _HeldVideo = (VideoEvent video, void Function(VideoEvent) onAnswered);
