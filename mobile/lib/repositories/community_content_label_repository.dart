// ABOUTME: Aggregates and publishes community NIP-32 content-warning labels.
// ABOUTME: Counts distinct Divine-identity authors per label for #4771.

import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show AId, Event, EventKind, Filter;
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/community_content_warning_constants.dart';
import 'package:unified_logger/unified_logger.dart';

/// Thrown when publishing a community content-warning suggestion fails.
class CommunityLabelPublishException implements Exception {
  /// Creates the exception with an optional [message].
  const CommunityLabelPublishException([this.message]);

  /// Human-readable context for logs (never surfaced directly to the UI).
  final String? message;

  @override
  String toString() =>
      'CommunityLabelPublishException: ${message ?? 'publish failed'}';
}

/// Thrown when the community-label aggregation could not complete because of a
/// transient failure (the relay query failed, or an undetermined identity
/// lookup could have changed the outcome).
///
/// Distinct from a genuine empty result: callers use it to avoid caching a
/// degraded "no warnings" answer, so the next attempt retries.
class CommunityLabelUnavailableException implements Exception {
  /// Creates the exception with an optional [message].
  const CommunityLabelUnavailableException([
    this.message,
    this.confirmedLabels = const {},
  ]);

  /// Labels that crossed the threshold despite an incomplete lookup.
  final Set<String> confirmedLabels;

  /// Human-readable context for logs (never surfaced directly to the UI).
  final String? message;

  @override
  String toString() =>
      'CommunityLabelUnavailableException: ${message ?? 'aggregation degraded'}';
}

/// Outcome of aggregating community content-warning labels for one video.
class CommunityLabelLookupOutcome {
  /// A complete lookup where [labels] is the full set of surfaced warnings.
  const CommunityLabelLookupOutcome.complete(this.labels)
    : isComplete = true,
      unavailableReason = null;

  /// A degraded lookup where [labels] holds any warnings already confirmed,
  /// while absence of additional warnings could not be proven.
  const CommunityLabelLookupOutcome.unavailable({
    required this.unavailableReason,
    this.labels = const {},
  }) : isComplete = false;

  /// Normalized labels that crossed the display threshold.
  final Set<String> labels;

  /// Whether the relay and identity lookups finished cleanly.
  final bool isComplete;

  /// Diagnostic reason when [isComplete] is `false`.
  final String? unavailableReason;
}

/// Whether an account has a Divine identity, or null when that could not be
/// determined. `ProfileRepository.resolveDivineIdentity` has this signature.
typedef DivineIdentityReader = Future<bool?> Function(String pubkey);

/// Repository for viewer-suggested (community) content-warning labels.
///
/// Reads all-author NIP-32 (kind 1985) labels targeting a video, counts the
/// distinct **Divine-identity** authors per label, and surfaces labels that
/// cross [CommunityContentWarningConstants.displayThreshold]. Also publishes a
/// viewer's own suggestion.
///
/// This is a client-side, advisory signal only. Authoritative aggregation and
/// auto-application are separate backend work under epic #5177.
class CommunityContentLabelRepository {
  /// Creates the repository.
  CommunityContentLabelRepository({
    required NostrClient nostrClient,
    required DivineIdentityReader resolveDivineIdentity,
  }) : _nostrClient = nostrClient,
       _resolveDivineIdentity = resolveDivineIdentity;

  final NostrClient _nostrClient;
  final DivineIdentityReader _resolveDivineIdentity;

  /// Labels this session successfully published, keyed by video event id.
  /// The relay's read model lags writes by a few seconds, so a reopened
  /// sheet would otherwise not see a suggestion the user just made (and
  /// could double-submit it). Session-scoped; the relay is authoritative
  /// across restarts.
  final Map<String, Set<String>> _ownSuggestionsThisSession = {};

  /// Content-warning labels the community has surfaced for [video].
  ///
  /// Returns the set of normalized label values suggested by at least
  /// [CommunityContentWarningConstants.displayThreshold] distinct authors that
  /// each resolve to a Divine identity.
  ///
  /// Throws [CommunityLabelUnavailableException] when the result could not be
  /// determined — the relay query failed, or an undetermined identity lookup
  /// could have tipped another label over the threshold. The exception carries
  /// any labels that did cross. A successful query where nothing crossed
  /// returns an empty set.
  Future<Set<String>> communityLabelsForVideo(VideoEvent video) async {
    final read = await _queryLabelEvents(video);
    if (read == null) {
      throw const CommunityLabelUnavailableException('relay query failed');
    }
    final events = read.events;

    final authorsByLabel = <String, Set<String>>{};
    for (final event in events) {
      for (final value in _contentWarningValues(event)) {
        (authorsByLabel[value] ??= <String>{}).add(event.pubkey);
      }
    }

    const threshold = CommunityContentWarningConstants.displayThreshold;

    // A label below the threshold on raw author count can never cross it
    // after Divine-identity filtering, so skip those authors' name-server
    // lookups entirely.
    final candidateLabels = <String, Set<String>>{
      for (final entry in authorsByLabel.entries)
        if (entry.value.length >= threshold) entry.key: entry.value,
    };
    if (candidateLabels.isEmpty) {
      if (!read.isComplete) {
        throw const CommunityLabelUnavailableException(
          'relay query incomplete',
        );
      }
      return {};
    }

    final divineByAuthor = await _resolveDivineAuthors(
      candidateLabels.values.expand((authors) => authors).toSet(),
    );

    final surfaced = <String>{};
    var couldHaveCrossed = false;
    for (final entry in candidateLabels.entries) {
      final confirmed = entry.value
          .where((author) => divineByAuthor[author] == true)
          .length;
      if (confirmed >= threshold) {
        surfaced.add(entry.key);
        continue;
      }
      final undetermined = entry.value
          .where((author) => divineByAuthor[author] == null)
          .length;
      // The undetermined authors could be Divine and tip this label over.
      if (confirmed + undetermined >= threshold) couldHaveCrossed = true;
    }

    if (!read.isComplete || couldHaveCrossed) {
      throw CommunityLabelUnavailableException(
        read.isComplete ? 'identity lookup failed' : 'relay query incomplete',
        surfaced,
      );
    }
    return surfaced;
  }

  /// Batched counterpart to [communityLabelsForVideo] for grid previews.
  ///
  /// Fetches kind-1985 labels for up to
  /// [CommunityContentWarningConstants.batchLookupMaxVideos] videos per relay
  /// REQ so an entire Explore or Profile screen resolves in a single round-trip
  /// instead of N serial per-tile queries.
  ///
  /// Never marks a video complete when the batch relay read was incomplete or
  /// possibly capped, preserving fail-closed preview gating.
  Future<Map<String, CommunityLabelLookupOutcome>> communityLabelsForVideos(
    List<VideoEvent> videos,
  ) async {
    if (videos.isEmpty) return const {};

    final uniqueVideos = <String, VideoEvent>{
      for (final video in videos) video.id: video,
    }.values.toList(growable: false);

    final outcomes = <String, CommunityLabelLookupOutcome>{};
    const chunkSize = CommunityContentWarningConstants.batchLookupMaxVideos;
    for (var start = 0; start < uniqueVideos.length; start += chunkSize) {
      final end = start + chunkSize < uniqueVideos.length
          ? start + chunkSize
          : uniqueVideos.length;
      final chunk = uniqueVideos.sublist(start, end);
      outcomes.addAll(await _communityLabelsForChunk(chunk));
    }
    return outcomes;
  }

  Future<Map<String, CommunityLabelLookupOutcome>> _communityLabelsForChunk(
    List<VideoEvent> chunk,
  ) async {
    final read = await _queryLabelEventsForBatch(chunk);
    if (read == null) {
      return {
        for (final video in chunk)
          video.id: const CommunityLabelLookupOutcome.unavailable(
            unavailableReason: 'relay query failed',
          ),
      };
    }

    final videoIds = {for (final video in chunk) video.id};
    final videoIdsByAddressable = <String, List<String>>{};
    for (final video in chunk) {
      final addressableId = _addressableTargetFor(video);
      if (addressableId != null && addressableId.isNotEmpty) {
        (videoIdsByAddressable[addressableId] ??= <String>[]).add(video.id);
      }
    }

    final authorsByLabelByVideo = <String, Map<String, Set<String>>>{};
    for (final event in read.events) {
      final matchedVideoIds = <String>{};
      for (final tag in event.tags) {
        if (tag.length < 2) continue;
        if (tag[0] == 'e' && videoIds.contains(tag[1])) {
          matchedVideoIds.add(tag[1]);
        } else if (tag[0] == 'a') {
          final targets = videoIdsByAddressable[tag[1]];
          if (targets != null) matchedVideoIds.addAll(targets);
        }
      }
      if (matchedVideoIds.isEmpty) continue;
      final values = _contentWarningValues(event).toList(growable: false);
      if (values.isEmpty) continue;
      for (final videoId in matchedVideoIds) {
        final byLabel = authorsByLabelByVideo.putIfAbsent(
          videoId,
          () => <String, Set<String>>{},
        );
        for (final value in values) {
          (byLabel[value] ??= <String>{}).add(event.pubkey);
        }
      }
    }

    const threshold = CommunityContentWarningConstants.displayThreshold;
    final candidatesByVideo = <String, Map<String, Set<String>>>{};
    final allCandidateAuthors = <String>{};
    for (final video in chunk) {
      final byLabel = authorsByLabelByVideo[video.id];
      if (byLabel == null) continue;
      final candidates = <String, Set<String>>{
        for (final entry in byLabel.entries)
          if (entry.value.length >= threshold) entry.key: entry.value,
      };
      if (candidates.isNotEmpty) {
        candidatesByVideo[video.id] = candidates;
        candidates.values.forEach(allCandidateAuthors.addAll);
      }
    }

    final divineByAuthor = allCandidateAuthors.isEmpty
        ? const <String, bool?>{}
        : await _resolveDivineAuthors(allCandidateAuthors);

    final outcomes = <String, CommunityLabelLookupOutcome>{};
    for (final video in chunk) {
      final candidateLabels = candidatesByVideo[video.id];
      if (candidateLabels == null || candidateLabels.isEmpty) {
        outcomes[video.id] = read.isComplete
            ? const CommunityLabelLookupOutcome.complete({})
            : const CommunityLabelLookupOutcome.unavailable(
                unavailableReason: 'relay query incomplete',
              );
        continue;
      }

      final surfaced = <String>{};
      var couldHaveCrossed = false;
      for (final entry in candidateLabels.entries) {
        final confirmed = entry.value
            .where((author) => divineByAuthor[author] == true)
            .length;
        if (confirmed >= threshold) {
          surfaced.add(entry.key);
          continue;
        }
        final undetermined = entry.value
            .where((author) => divineByAuthor[author] == null)
            .length;
        if (confirmed + undetermined >= threshold) couldHaveCrossed = true;
      }

      if (!read.isComplete || couldHaveCrossed) {
        outcomes[video.id] = CommunityLabelLookupOutcome.unavailable(
          unavailableReason: read.isComplete
              ? 'identity lookup failed'
              : 'relay query incomplete',
          labels: surfaced,
        );
      } else {
        outcomes[video.id] = CommunityLabelLookupOutcome.complete(surfaced);
      }
    }

    return outcomes;
  }

  /// Publishes a kind 1985 content-warning suggestion for [video].
  ///
  /// Throws [ArgumentError] if [labels] is empty and
  /// [CommunityLabelPublishException] if the relay publish does not succeed.
  Future<void> suggestLabels({
    required VideoEvent video,
    required Set<ContentLabel> labels,
  }) async {
    if (labels.isEmpty) {
      throw ArgumentError.value(labels, 'labels', 'must not be empty');
    }

    // Targets are the VIDEO (`e` + `a`) only. We deliberately do NOT add a
    // `p` target: per NIP-32 a `p` label targets the *pubkey*, which would
    // publish a signed, account-level content-warning claim about the creator
    // derived from a single video (a reputation-affecting assertion other
    // labelers ingest). The video-scoped targets carry all the intent needed.
    final addressableId = _addressableTargetFor(video);
    final tags = <List<String>>[
      ['L', CommunityContentWarningConstants.namespace],
      for (final label in labels)
        ['l', label.value, CommunityContentWarningConstants.namespace],
      ['e', video.id],
      if (addressableId != null && addressableId.isNotEmpty)
        ['a', addressableId],
    ];

    final event = Event(_nostrClient.publicKey, EventKind.label, tags, '');
    final result = await _nostrClient.publishEvent(event);
    if (result is! PublishSuccess) {
      throw CommunityLabelPublishException(result.runtimeType.toString());
    }
    (_ownSuggestionsThisSession[video.id] ??= <String>{}).addAll(
      labels.map((label) => label.value),
    );
  }

  /// Content-warning labels [myPubkey] has already suggested for [video].
  ///
  /// Used to show an "already suggested" state. Returns an empty set on query
  /// failure.
  Future<Set<String>> mySuggestedLabels(
    VideoEvent video,
    String myPubkey,
  ) async {
    // A relay failure here degrades to the session-remembered suggestions
    // only, rather than throwing — the "already suggested" hint is advisory.
    final events = (await _queryLabelEvents(video))?.events ?? const <Event>[];
    final labels = <String>{...?_ownSuggestionsThisSession[video.id]};
    for (final event in events.where((event) => event.pubkey == myPubkey)) {
      labels.addAll(_contentWarningValues(event));
    }
    return labels;
  }

  /// Keeps received labels on an incomplete read without treating the result
  /// as evidence that no additional warning exists.
  Future<({List<Event> events, bool isComplete})?> _queryLabelEvents(
    VideoEvent video,
  ) async {
    try {
      final addressableId = _addressableTargetFor(video);
      final filters = <Filter>[
        Filter(kinds: [EventKind.label], e: [video.id]),
        if (addressableId != null && addressableId.isNotEmpty)
          Filter(kinds: [EventKind.label], a: [addressableId]),
      ];
      final read = await _nostrClient
          .readEvents(
            filters,
            timeout: CommunityContentWarningConstants.relayReadTimeout,
            requireAllRelaysSettled: true,
            priority: QueryPriority.high,
          )
          .timeout(CommunityContentWarningConstants.queryTimeout);
      final seen = <String>{};
      return (
        events: read.events.where((event) => seen.add(event.id)).toList(),
        isComplete:
            read.isComplete &&
            read.answeredNetworkRelayCount > 0 &&
            read.unsentNetworkRelayCount == 0,
      );
    } on Exception catch (e) {
      Log.warning(
        'community label query failed: $e',
        name: 'CommunityContentLabelRepository',
        category: LogCategory.api,
      );
      return null;
    }
  }

  Future<({List<Event> events, bool isComplete})?> _queryLabelEventsForBatch(
    List<VideoEvent> videos,
  ) async {
    try {
      final eventIds = <String>[for (final video in videos) video.id];
      final addressableIds = <String>{
        for (final video in videos)
          if (_addressableTargetFor(video) case final id? when id.isNotEmpty)
            id,
      }.toList(growable: false);
      final filters = <Filter>[
        Filter(kinds: [EventKind.label], e: eventIds),
        if (addressableIds.isNotEmpty)
          Filter(kinds: [EventKind.label], a: addressableIds),
      ];
      final read = await _nostrClient
          .readEvents(
            filters,
            timeout: CommunityContentWarningConstants.relayReadTimeout,
            requireAllRelaysSettled: true,
            priority: QueryPriority.high,
          )
          .timeout(CommunityContentWarningConstants.queryTimeout);
      final seen = <String>{};
      return (
        events: read.events.where((event) => seen.add(event.id)).toList(),
        // A capped batch could omit labels for some videos in the chunk; only
        // an uncapped, settled read authorizes treating absent videos as clean.
        isComplete:
            read.isComplete &&
            !read.possiblyCapped &&
            read.answeredNetworkRelayCount > 0 &&
            read.unsentNetworkRelayCount == 0,
      );
    } on Exception catch (e) {
      Log.warning(
        'community label batch query failed: $e',
        name: 'CommunityContentLabelRepository',
        category: LogCategory.api,
      );
      return null;
    }
  }

  /// Resolves each author to `true` (Divine), `false` (not), or `null`
  /// (undetermined — a transient lookup failure). The `null` verdicts let the
  /// caller decide whether the uncertainty changes the outcome.
  ///
  /// Lookups run in bounded chunks
  /// ([CommunityContentWarningConstants.identityLookupConcurrency]) so a video
  /// farmed with many throwaway-key labels can't burst one simultaneous
  /// name-server request per distinct author.
  Future<Map<String, bool?>> _resolveDivineAuthors(Set<String> authors) async {
    const chunkSize =
        CommunityContentWarningConstants.identityLookupConcurrency;
    final authorList = authors.toList();
    final result = <String, bool?>{};
    for (var start = 0; start < authorList.length; start += chunkSize) {
      final end = start + chunkSize < authorList.length
          ? start + chunkSize
          : authorList.length;
      final entries = await Future.wait(
        authorList
            .getRange(start, end)
            .map(
              (author) async => MapEntry(
                author,
                await _resolveDivineIdentity(author),
              ),
            ),
      );
      result.addEntries(entries);
    }
    return result;
  }

  String? _addressableTargetFor(VideoEvent video) {
    final dTag = video.addressableDTag;
    if (!video.isAddressableShareKind || dTag == null || dTag.isEmpty) {
      return null;
    }
    return AId(
      kind: video.shareKind,
      pubkey: video.pubkey,
      dTag: dTag,
    ).toAString();
  }

  Iterable<String> _contentWarningValues(Event event) sync* {
    for (final tag in event.tags) {
      if (tag.length >= 3 &&
          tag[0] == 'l' &&
          tag[2] == CommunityContentWarningConstants.namespace) {
        // Constrain community-surfaced warnings to the known ContentLabel set.
        // The suggest UI only offers those, and this stops a few authors from
        // surfacing an arbitrary free-text string as a "community" warning.
        final label = ContentLabel.fromValue(tag[1]);
        if (label != null) yield label.value;
      }
    }
  }
}
