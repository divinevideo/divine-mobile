// ABOUTME: Shares pending publications between profile cards and visible avatars.
// ABOUTME: Reads watch history locally before requesting a batch of authors.

import 'dart:async';
import 'dart:math' show min;

import 'package:clock/clock.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/profile_playback_history.dart';
import 'package:rxdart/rxdart.dart';
import 'package:videos_repository/videos_repository.dart';

/// Watches the newest videos by a group of authors, newest first.
/// `VideosRepository.watchVideosByAuthors` has this signature.
typedef AuthorVideosWatcher = Stream<List<VideoEvent>> Function({
  required List<String> authorPubkeys,
  void Function(AuthorVideoRevision)? onDiscardedRevision,
  int limit,
  int? publishedAfter,
  int? until,
});

class NewProfileVideosRepository {
  /// [videos] is called for each page, so nothing it creates starts before an
  /// author has playback history.
  NewProfileVideosRepository({
    required ProfilePlaybackHistory history,
    required AuthorVideosWatcher Function() videos,
  }) : _history = history,
       _videos = videos;

  final ProfilePlaybackHistory _history;
  final AuthorVideosWatcher Function() _videos;
  final _entries = <String, _Author>{};
  final _queued = <String>{};
  static const _pageSize = 100;
  // Always refresh the newest page. Use two more pages to work backwards
  // through history without rereading the entire archive on every refresh.
  static const _pagesPerRefresh = 3;
  static const _freshFor = Duration(minutes: 2);
  Timer? _refreshTimer;
  final _writes = <Future<void>>{};
  bool _disposed = false;
  bool _scheduled = false;

  bool accepts(String author) {
    final owner = _history.ownerPubkey;
    return !_disposed &&
        owner != null &&
        owner.isNotEmpty &&
        author.isNotEmpty &&
        author != owner;
  }

  /// A relay can identify the publication of an ID-only player copy after
  /// the player mounts, even if a newer edit won the merge.
  String? knownPublicationKey(String author, String id) =>
      _entries[author]?._addresses[id.toLowerCase()]?.key;

  /// A repeated avatar replays the last answer without opening another read.
  Stream<List<VideoEvent>> watch(String author) {
    if (!accepts(author)) return Stream.value(const []);
    final entry = _entries.remove(author) ?? _Author();
    _entries[author] = entry;
    if (_entries.length > 128) {
      final evict = _entries.keys
          .where((key) => key != author && !_entries[key]!.result.hasListener)
          .firstOrNull;
      if (evict != null) _entries.remove(evict)!.close();
    }
    final last = entry.loaded;
    if (!entry.loading &&
        (last == null || clock.now().difference(last) >= _freshFor)) {
      refresh(author);
    }
    _refreshTimer ??= Timer.periodic(_freshFor, _refreshVisible);
    return entry.result.stream;
  }

  void _refreshVisible(Timer timer) {
    var visible = false;
    for (final item in _entries.entries) {
      final entry = item.value;
      if (!entry.result.hasListener) continue;
      visible = true;
      final last = entry.loaded;
      if (!entry.loading &&
          (last == null ||
              (entry.since != null &&
                  clock.now().difference(last) >= _freshFor))) {
        refresh(item.key);
      }
    }
    if (!visible) {
      timer.cancel();
      _refreshTimer = null;
    }
  }

  /// Retire cached and in-flight answers under the old visibility rules.
  /// Keep watch history and the card's other state intact.
  void invalidateVisibility() {
    for (final item in _entries.entries) {
      final entry = item.value;
      if (entry.since == null) continue;
      entry.loaded = null;
      entry.scan = null;
      entry.replace(const []);
      if (entry.result.hasListener) {
        refresh(item.key);
      } else {
        entry.generation++;
        entry.loading = false;
      }
    }
  }

  /// Re-read when relays become available after an early API-only answer.
  void refresh(String author) {
    final entry = _entries[author];
    if (entry == null || _disposed) return;
    entry.generation++;
    entry.loading = true;
    _queued.add(author);
    if (_scheduled) return;
    _scheduled = true;
    // Coalesce all avatar builds from the same frame.
    scheduleMicrotask(_flush);
  }

  void _flush() {
    _scheduled = false;
    final authors = _queued.toList();
    _queued.clear();
    for (var start = 0; start < authors.length; start += 20) {
      final batch = <String, _Author>{};
      for (final author in authors.skip(start).take(20)) {
        final entry = _entries[author];
        if (entry == null) continue;
        if (entry.result.hasListener) {
          batch[author] = entry;
        } else {
          entry.loading = false;
        }
      }
      // A continuation belongs to its original inclusive cursor. A new
      // author joining this frame must still start at the newest page.
      final groups = <int?, Map<String, _Author>>{};
      for (final item in batch.entries) {
        (groups[item.value.scan?.until] ??= {})[item.key] = item.value;
      }
      for (final group in groups.values) {
        unawaited(_load(group));
      }
    }
  }

  Future<void> _trackWrite(Future<void> write) async {
    _writes.add(write);
    try {
      await write;
    } finally {
      _writes.remove(write);
    }
  }

  // Include writes already in flight when learning a new address. Their
  // callers own any errors, and close waits for the alias write too.
  Future<void> _drainWrites() =>
      Future.wait(_writes.map((write) => write.catchError((Object _) {})));

  /// Playback, not visiting a profile or simply mounting a feed page, counts.
  Future<void> recordPlayback(VideoEvent video) async {
    final author = video.pubkey;
    if (!accepts(author)) return;
    final entry = _entries[author];
    final resolved = entry?.withKnownTags(video) ?? video;
    // The player may hold the ID-only API copy, and another read may
    // return only that copy even after the address was known.
    final keys = {video.id.toLowerCase(), resolved.feedDedupKey};
    if (entry != null) {
      entry.watched.addAll(keys);
      entry.publish();
    }
    await _trackWrite(
      Future.wait([
        for (final key in keys) _history.recordPlayback(author, key),
      ]),
    );
    if (_disposed) return;
    final current = _entries[author];
    if (current != null) {
      if (!current.watched.containsAll(keys)) {
        current.watched.addAll(keys);
        current.publish();
      }
      if (current.since == null) {
        current.loaded = null;
        if (current.result.hasListener) refresh(author);
      }
    }
  }

  Future<void> _load(Map<String, _Author> batch) async {
    final found = <String, Map<String, VideoEvent>>{};
    final resume = batch.values.first.scan?.until;
    final generations = {for (final e in batch.values) e: e.generation};
    bool stale(String author, _Author entry) =>
        _disposed ||
        _entries[author] != entry ||
        generations[entry] != entry.generation;
    try {
      final history = await _history.playbacks(batch.keys);
      batch.removeWhere(stale);
      final persisted = <(String, String)>{};
      for (final watch in history) {
        final entry = batch[watch.authorPubkey];
        if (entry == null) continue;
        persisted.add((watch.authorPubkey, watch.videoKey));
        entry.watched.add(watch.videoKey);
        if (entry.since == null || watch.watchedAt < entry.since!) {
          entry.since = watch.watchedAt;
        }
      }
      // A first playback this second cannot have any later publications.
      // Avoid fetching an author feed for every new person swiped past.
      final now = clock.now().millisecondsSinceEpoch ~/ 1000;
      final active = Map.of(batch)
        ..removeWhere(
          (_, e) =>
              e.since == null ||
              e.since! ~/ 1000 >= now ||
              !e.result.hasListener,
        );
      batch.removeWhere((_, e) => !e.result.hasListener);
      for (final key in active.keys) {
        final entry = active[key]!;
        final scanned = entry.scan?.ids;
        found[key] = {
          if (scanned != null)
            for (final post in entry.videos)
              if (scanned.contains(post.id)) post.feedDedupKey: post,
        };
      }
      int? until;
      (Object, StackTrace)? incomplete;
      var pageNumber = 0;
      while (active.isNotEmpty && pageNumber < _pagesPerRefresh) {
        pageNumber++;
        var page = <VideoEvent>[];
        int? oldest;
        final discarded = <AuthorVideoRevision>[];
        final snapshots = _videos()(
          onDiscardedRevision: discarded.add,
          authorPubkeys: active.keys.toList(),
          limit: _pageSize,
          publishedAfter:
              active.values.map((e) => e.since!).reduce(min) ~/ 1000,
          until: until,
        );
        int? refill;
        // A healthy source can still supply a full page when its peer
        // times out. Defer the error until its cursor stops advancing.
        final pages = snapshots.handleError((Object error, StackTrace stack) {
          if (error is AuthorPageLimitException && error.until > 0) {
            refill = error.until;
            if (error.failure case final failure?) {
              incomplete ??= (failure, stack);
            }
          } else {
            incomplete ??= (error, stack);
          }
        });
        await for (final videos in pages) {
          active.removeWhere(stale);
          if (active.isEmpty) break;
          final retired = <String>{};
          if (page.isNotEmpty) {
            // Each snapshot replaces this page. The merge can discard an
            // ID-only API row when its address reveals a newer edit.
            final ids = {for (final video in videos) video.id.toLowerCase()};
            for (final prior in page) {
              final id = prior.id.toLowerCase();
              if (!ids.contains(id)) {
                found[prior.pubkey]?.remove(id);
                retired.add(id);
              }
            }
          }
          page = videos;
          // Resolving an ID-only copy to an edit can shorten a full page.
          // Keep the last full snapshot's inclusive paging boundary.
          if (page.length >= _pageSize) oldest = page[_pageSize - 1].createdAt;
          final aliases = <String, Map<String, String>>{};
          void learnAlias(_Author entry, String author, String id, String key) {
            if (key != id &&
                entry.watched.contains(id) &&
                persisted.add((author, key))) {
              (aliases[author] ??= {})[id] = key;
              entry.watched.add(key);
            }
          }

          if (discarded.isNotEmpty) {
            // Keep discarded revisions through both snapshots of this page.
            // An API original can identify an edit only the relay returns.
            final known = {
              ...retired,
              for (final video in videos) video.feedDedupKey,
              for (final entry in active.values)
                for (final cached in entry.videos) ...[
                  cached.id.toLowerCase(),
                  cached.feedDedupKey,
                ],
            };
            for (final revision in discarded) {
              final entry = active[revision.author];
              if (entry == null ||
                  (!known.contains(revision.id) &&
                      !known.contains(revision.key) &&
                      !entry.watched.contains(revision.id))) {
                continue;
              }
              entry.remember(revision);
              learnAlias(entry, revision.author, revision.id, revision.key);
            }
          }
          for (final video in videos) {
            final entry = active[video.pubkey];
            if (entry == null || video.isRepost) continue;
            learnAlias(
              entry,
              video.pubkey,
              video.id.toLowerCase(),
              video.feedDedupKey,
            );
            if (video.createdAt * 1000 <= entry.since!) continue;
            entry.include(found[video.pubkey]!, video);
          }
          // Apply learned deadlines immediately, even if the next page
          // stalls. Keep cached posts until the read completes, except for
          // provisional IDs the merged snapshot has already superseded.
          for (final author in active.keys) {
            final entry = active[author]!;
            final pending = Map.of(found[author]!);
            for (final cached in entry.videos) {
              if (!retired.contains(cached.feedDedupKey)) {
                entry.include(pending, cached);
              }
            }
            entry.replace(pending.values);
          }
          if (aliases.isNotEmpty) {
            final priorWrites = _drainWrites();
            await _trackWrite(
              priorWrites.then((_) => _history.recordPlaybackAliases(aliases)),
            );
          }
        }
        active.removeWhere(stale);
        // Filtered raw pages can exhaust a source's budget before a
        // visible page fills. Resume from the newer of the two bounds.
        final raw = refill;
        if (raw != null && (oldest == null || raw > oldest)) oldest = raw;
        if (oldest == null || (until != null && oldest > until)) {
          active.clear();
          break;
        }
        until = oldest == until ? oldest - 1 : oldest;
        if (pageNumber == 1 && resume != null) until = min(until, resume);
        final boundary = until * 1000;
        // Never cache a partial page as complete when a list scrolls away.
        batch.removeWhere(
          (key, e) => active.containsKey(key) && !e.result.hasListener,
        );
        active.removeWhere(
          (key, e) => e.since! >= boundary || !batch.containsKey(key),
        );
      }
      // Save progress independently of timeouts from the other source.
      // A partial scan keeps the reconciled cache until a full pass succeeds.
      for (final item in batch.entries) {
        if (stale(item.key, item.value)) continue;
        if (active.containsKey(item.key)) {
          final scanned = incomplete == null
              ? found[item.key]!.values
              : item.value.videos;
          item.value.scan = (
            until: until!,
            ids: {for (final post in scanned) post.id},
          );
        } else {
          item.value.scan = null;
        }
      }
      final failure = incomplete;
      if (failure != null) {
        Error.throwWithStackTrace(failure.$1, failure.$2);
      }
      batch.removeWhere(stale);
      for (final item in batch.entries) {
        final entry = item.value;
        if (entry.scan == null) {
          entry.replace(found[item.key]?.values ?? const []);
        } else {
          entry.publish();
        }
        entry.loaded = clock.now();
      }
    } on Object catch (error, stack) {
      batch.removeWhere(stale);
      for (final item in batch.entries) {
        final entry = item.value;
        // Keep usable answers warm after a slow relay or stalled API.
        // A failed first read without a snapshot can retry immediately.
        entry.loaded = entry.result.hasValue ? clock.now() : null;
        entry.result.addError(error, stack);
        // Replay the last reconciled snapshot after the error so a new
        // listener still gets the usable pages while the retry runs.
        entry.publish();
      }
    } finally {
      for (final entry in generations.keys) {
        if (generations[entry] == entry.generation) entry.loading = false;
      }
    }
  }

  Future<void> close() async {
    _disposed = true;
    _refreshTimer?.cancel();
    _queued.clear();
    for (final entry in _entries.values) {
      entry.close();
    }
    _entries.clear();
    await _drainWrites();
  }
}

class _Author {
  final result = BehaviorSubject<List<VideoEvent>>();
  final watched = <String>{};
  List<VideoEvent> videos = const [];
  int? since;
  int generation = 0;
  bool loading = false;
  DateTime? loaded;
  ({int until, Set<String> ids})? scan;
  Timer? _expiry;

  // Keep only immutable tags per event, including after expiration. A
  // slower API refresh can omit both the deadline and the address.
  final _expirations = <String, int>{};
  final _addresses = <String, ({String dTag, String key})>{};

  void remember(AuthorVideoRevision revision) {
    if (revision.expiration case final expires?) {
      _expirations[revision.id] = expires;
    }
    if (revision.dTag case final address?) {
      _addresses[revision.id] = (dTag: address, key: revision.key);
    }
  }

  VideoEvent withKnownTags(VideoEvent video) {
    final id = video.id.toLowerCase();
    final expires = video.expirationTimestamp;
    if (expires != null) _expirations[id] = expires;
    if (video.hasAddressableDTag) {
      _addresses[id] = (dTag: video.addressableDTag!, key: video.feedDedupKey);
    }
    final resolved = withMissingVideoTags(
      video,
      dTag: _addresses[id]?.dTag,
      expiration: _expirations[id],
    );
    if (watched.contains(id)) watched.add(resolved.feedDedupKey);
    return resolved;
  }

  void include(Map<String, VideoEvent> posts, VideoEvent video) {
    final candidate = withKnownTags(video);
    final id = video.id.toLowerCase();
    final key = candidate.feedDedupKey;
    // Move an earlier ID-only API copy to its learned address and keep its
    // metadata. A later page may also echo an older edit at that address.
    final indexed = key == id ? null : posts.remove(id);
    final previous = posts[key];
    if (previous == null || isNewerVideoRevision(candidate, previous)) {
      posts[key] = indexed == null ? candidate : withKnownTags(indexed);
    } else if (previous.id.toLowerCase() == id) {
      posts[key] = withKnownTags(previous);
    }
  }

  void replace(Iterable<VideoEvent> items) {
    videos = items.toList()..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    publish();
  }

  void publish() {
    _expiry?.cancel();
    final now = clock.now().millisecondsSinceEpoch;
    int? next;
    final pending = <VideoEvent>[];
    for (final video in videos) {
      if (watched.contains(video.feedDedupKey) ||
          watched.contains(video.id.toLowerCase())) {
        continue;
      }
      final expires =
          video.expirationTimestamp ?? _expirations[video.id.toLowerCase()];
      if (expires != null) {
        final remaining = expires * 1000 - now;
        if (remaining <= 0) continue;
        if (next == null || remaining < next) next = remaining;
      }
      pending.add(video);
    }
    // Expiration applies to cached and in-flight posts even while offline.
    if (next != null) {
      // Browser timers overflow beyond a signed 32-bit millisecond delay.
      // Each wakeup checks the absolute deadline again, including offline.
      _expiry = Timer(Duration(milliseconds: min(next, 0x7fffffff)), publish);
    }
    videos = pending;
    result.add(pending);
  }

  void close() {
    _expiry?.cancel();
    unawaited(result.close());
  }
}
