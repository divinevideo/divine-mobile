import 'dart:async';

import 'package:quest_api_client/quest_api_client.dart';
import 'package:quest_repository/src/quest_app_action.dart';
import 'package:quest_repository/src/quest_progress_cache.dart';

/// Resolves the device's IANA time zone, such as `Europe/London`.
typedef QuestTimeZoneResolver = Future<String> Function();

/// One account's 30 Days of Divine progress, reports and settings.
///
/// A repository belongs to the account [pubkey]: its cache key carries the
/// pubkey and the client refuses a request another account signed, so a new
/// account needs a new repository and never sees this account's progress.
class QuestRepository {
  /// Creates a repository for the account [pubkey].
  QuestRepository({
    required this.pubkey,
    required QuestApiClient client,
    required QuestProgressCache cache,
    required QuestTimeZoneResolver resolveTimeZone,
    Duration progressTtl = defaultProgressTtl,
    DateTime Function()? now,
  }) : _client = client,
       _cache = cache,
       _resolveTimeZone = resolveTimeZone,
       _progressTtl = progressTtl,
       _now = now ?? DateTime.now;

  /// How long read progress is trusted when deciding whether to report.
  static const Duration defaultProgressTtl = Duration(minutes: 5);

  /// The hex public key of the account this repository serves.
  final String pubkey;

  final QuestApiClient _client;
  final QuestProgressCache _cache;
  final QuestTimeZoneResolver _resolveTimeZone;
  final Duration _progressTtl;
  final DateTime Function() _now;
  final StreamController<QuestProgress> _changes =
      StreamController<QuestProgress>.broadcast();

  QuestProgress? _latest;
  DateTime? _liveAt;
  var _writeEpoch = 0;
  // Order both live entry points by request, even within one clock tick.
  // A later failed request must not discard a successful earlier answer.
  var _nextRead = 0;
  var _latestSuccessfulRead = 0;
  late QuestProgress _winningProgress;
  late int _winningReadEpoch;
  late DateTime _winningReadRequestedAt;
  Future<void> _reports = Future<void>.value();
  Future<void> _featuring = Future<void>.value();

  /// The cache key of this account's progress.
  String get progressCacheKey => '$pubkey:thirty_days_quest_progress';

  /// The newest progress this repository has seen, or `null`.
  QuestProgress? get currentProgress => _latest;

  /// Every progress this repository reads, caches or receives from a report.
  Stream<QuestProgress> get progressChanges => _changes.stream;

  /// Emits cached progress until a live snapshot is known, then live progress.
  ///
  /// A report or a featuring choice that lands after this call drops the
  /// cached value, and one that lands after the request was sent drops the
  /// live value, which is then not cached either: both are older than the
  /// write. The stream can then complete without a value. A report publishes
  /// its own progress on [progressChanges].
  ///
  /// A failed request is forwarded as a stream error after any cached value:
  /// a [QuestAuthorizationException], [QuestNetworkException],
  /// [QuestApiError] or [QuestInvalidResponseException].
  Stream<QuestProgress> watchProgress() {
    final initialEpoch = _writeEpoch;
    var fetchEpoch = initialEpoch;
    var read = 0;
    bool current() =>
        _writeEpoch == fetchEpoch && read == _latestSuccessfulRead;
    DateTime? fetchStartedAt;
    return _cache
        .watch(
          progressCacheKey,
          _progressTtl,
          () {
            fetchEpoch = _writeEpoch;
            final requestedAt = _now();
            fetchStartedAt = requestedAt;
            read = ++_nextRead;
            return _fetch(read, fetchEpoch, requestedAt);
          },
          // Do not cache a stale or signed-out response. See [_store].
          (document) => _changes.isClosed || !current() ? '' : document.json,
        )
        .where(
          // A disk read can finish after a refresh. A cached value cannot
          // inherit the freshness timestamp of a different, live snapshot.
          (result) => result.isLive
              ? current()
              : _liveAt == null && _writeEpoch == initialEpoch,
        )
        .map((result) {
          _publish(
            result.data.progress,
            requestedAt: result.isLive ? fetchStartedAt : null,
          );
          return result.data.progress;
        });
  }

  /// Reads live progress and caches it.
  ///
  /// When a report or a featuring choice lands while the read is in flight,
  /// the read is older than that write: it is neither published nor cached,
  /// and [currentProgress] is returned instead, or the read itself when there
  /// is none.
  ///
  /// Throws the exceptions [watchProgress] forwards.
  Future<QuestProgress> refreshProgress() async {
    final epoch = _writeEpoch;
    final requestedAt = _now();
    final read = ++_nextRead;
    final document = await _fetch(read, epoch, requestedAt);
    if (_writeEpoch != epoch) return _latest ?? document.progress;
    // A winning watch may still be writing its result to disk, so _latest
    // can describe yesterday even after today's live response has arrived.
    if (read != _latestSuccessfulRead) return _winningProgress;
    await _store(document, requestedAt: requestedAt);
    // A newer result or write can arrive while the cache write is pending.
    if (_writeEpoch != epoch) return _latest ?? document.progress;
    if (read != _latestSuccessfulRead) return _winningProgress;
    return document.progress;
  }

  /// Reports the quest [action] completes, when the account has one to report.
  ///
  /// Reports the earliest open day whose quest [action] completes and which
  /// the app confirms. Returns that day, or `null` when there is none: the
  /// account is not active, the day is done, locked or confirmed by the
  /// server, or the account has a substitute quest. The report carries only
  /// the quest id and the day. Reports run one at a time, so racing actions
  /// report a quest once.
  ///
  /// Throws the exceptions [watchProgress] forwards, for the progress read or
  /// the report itself.
  Future<QuestDay?> reportAppAction(QuestAppAction action) {
    final report = _reports.then((_) => _report(action));
    _reports = report.then<void>((_) {}, onError: (Object _) {});
    return report;
  }

  /// Records that [inviterPubkeyHex] invited this account.
  ///
  /// Throws an [ArgumentError] unless [inviterPubkeyHex] is 64 lowercase hex
  /// characters, and otherwise the client's [QuestAuthorizationException],
  /// [QuestNetworkException] or [QuestApiError].
  Future<void> recordReferral(String inviterPubkeyHex) =>
      _client.recordReferral(
        pubkey: pubkey,
        referral: QuestReferral(inviterPubkeyHex: inviterPubkeyHex),
      );

  /// Saves whether this finisher wants the New Diviners spot.
  ///
  /// Choices are sent one at a time, in call order, so an opt-in still in
  /// flight never lands after a later opt-out. The cached progress is
  /// dropped, so the next read shows the choice.
  /// Throws the client's [QuestAuthorizationException],
  /// [QuestNetworkException] or [QuestApiError].
  Future<void> setFeaturingOptIn({required bool optIn}) {
    final choice = _featuring.then((_) => _setFeaturing(optIn));
    _featuring = choice.then<void>((_) {}, onError: (Object _) {});
    return choice;
  }

  Future<void> _setFeaturing(bool optIn) async {
    await _client.setFeaturing(
      pubkey: pubkey,
      choice: QuestFeaturingChoice(optIn: optIn),
    );
    _writeEpoch++;
    _liveAt = null;
    try {
      await _cache.invalidate(progressCacheKey);
    } on Object {
      // The choice is saved. A cached progress that outlives a failed delete
      // is shown until the next live read replaces it, which is acceptable.
    }
  }

  /// Closes [progressChanges].
  Future<void> dispose() => _changes.close();

  Future<QuestProgressDocument> _fetch(
    int read,
    int epoch,
    DateTime requestedAt,
  ) async {
    final document = await _client.fetchProgress(
      pubkey: pubkey,
      timeZone: await _resolveTimeZone(),
    );
    if (epoch == _writeEpoch && read > _latestSuccessfulRead) {
      _latestSuccessfulRead = read;
      _winningProgress = document.progress;
      _winningReadEpoch = epoch;
      _winningReadRequestedAt = requestedAt;
    }
    return document;
  }

  Future<QuestDay?> _report(QuestAppAction action) async {
    // A live watch can have the newest answer before its cache write returns.
    final hasLiveWinner =
        _latestSuccessfulRead != 0 && _winningReadEpoch == _writeEpoch;
    final known = hasLiveWinner ? _winningProgress : _latest;
    final knownAt = hasLiveWinner ? _winningReadRequestedAt : _liveAt;
    if (known != null && !_mayBecomeReportable(known, action)) return null;
    final progress = known != null && _isFresh(knownAt)
        ? known
        : await refreshProgress();
    final day = _reportableDay(progress, action);
    if (day == null) return null;
    final requestedAt = _now();
    final document = await _client.reportQuest(
      pubkey: pubkey,
      report: QuestReport(questId: day.questId, day: day.day),
    );
    _writeEpoch++;
    await _store(document, requestedAt: requestedAt);
    return day;
  }

  bool _isFresh(DateTime? liveAt) {
    if (liveAt == null) return false;
    final now = _now();
    return liveAt.year == now.year &&
        liveAt.month == now.month &&
        liveAt.day == now.day &&
        !now.isBefore(liveAt) &&
        now.difference(liveAt) < _progressTtl;
  }

  Future<void> _store(
    QuestProgressDocument document, {
    required DateTime requestedAt,
  }) async {
    // Sign-out clears this account's cache entries and then disposes the
    // repository. A response that lands after that must not write them back.
    if (_changes.isClosed) return;
    _publish(document.progress, requestedAt: requestedAt);
    try {
      await _cache.write(
        key: progressCacheKey,
        value: document,
        toJson: (document) => document.json,
        ttl: _progressTtl,
      );
    } on Object {
      // The cache only speeds up the next read, as in watchProgress. A
      // failed write must not fail a read or a report that already succeeded.
    }
  }

  /// Publishes [progress]. A live snapshot passes the time its request
  /// started as [requestedAt]: it describes the day that request was sent
  /// in, so a response landing after local midnight is already stale.
  void _publish(QuestProgress progress, {DateTime? requestedAt}) {
    _latest = progress;
    if (requestedAt != null) _liveAt = requestedAt;
    if (!_changes.isClosed) _changes.add(progress);
  }
}

/// Whether [progress], or a later version of it, can hold a day to report.
///
/// Only an active account reports, and a done day stays done, so a known
/// progress without a matching unfinished day needs no request.
bool _mayBecomeReportable(QuestProgress progress, QuestAppAction action) =>
    progress.status == QuestStatus.active &&
    progress.days.any(
      (day) => _isAppQuestFor(day, action) && day.state != QuestDayState.done,
    );

QuestDay? _reportableDay(QuestProgress progress, QuestAppAction action) {
  if (progress.status != QuestStatus.active) return null;
  for (final day in progress.days) {
    if (_isAppQuestFor(day, action) && day.state == QuestDayState.open) {
      return day;
    }
  }
  return null;
}

bool _isAppQuestFor(QuestDay day, QuestAppAction action) =>
    day.confirmation == QuestConfirmation.app &&
    action.questIds.contains(day.questId);
