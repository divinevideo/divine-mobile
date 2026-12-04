// ABOUTME: Reads a video's poll and its votes, counted by Funnelcake or else
// ABOUTME: on the device, and publishes a viewer's NIP-88 kind:1018 vote.

import 'dart:math' as math;

import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Event, Filter, NostrTimestamp, PublishOutcome;
import 'package:poll_repository/src/poll.dart';
import 'package:poll_repository/src/poll_results.dart';

/// Signs an event of [kind] as the signed-in account, stamped [createdAt]
/// when given, or gives `null` when it cannot.
typedef PollEventSigner =
    Future<Event?> Function({
      required int kind,
      required String content,
      required List<List<String>> tags,
      int? createdAt,
    });

/// A vote that could not be signed or that no relay took.
class PollVoteException implements Exception {
  /// Creates the exception.
  const PollVoteException(this.message, {this.outcome});

  /// What went wrong.
  final String message;

  /// How the relays answered, when the vote was signed and sent.
  final PublishOutcome? outcome;

  @override
  String toString() => 'PollVoteException: $message';
}

/// Polls on videos and the votes on them.
///
/// Funnelcake counts the votes when it can, and the relays then only tell the
/// viewer's own. When Funnelcake is not configured or does not answer, the
/// votes are counted here from the `kind:1018` events the relays hold, read in
/// one request of at most [maxVotesRead]. A read that runs out of time returns
/// what arrived, so a large poll can count low. A vote the viewer cast here
/// counts as theirs before the relays return it, which can take minutes; see
/// [castVoteKept].
///
/// The relays are read hedged ([NostrClient.queryEventsHedged]): a read the
/// shared connections have not answered in time is asked over new ones too,
/// so the reads a profile's feed opens with do not hold the poll up.
class PollRepository {
  /// Creates the repository, reading and publishing through [nostrClient],
  /// signing votes with [signEvent] and telling the viewer's own vote by
  /// [currentPubkey]. [funnelcakeApiClient] counts the votes when given.
  /// Votes name [relayUrl] in their `e` tag. [now] is the Nostr time a vote is
  /// stamped with by default.
  PollRepository({
    required NostrClient nostrClient,
    required PollEventSigner signEvent,
    required String? Function() currentPubkey,
    FunnelcakeApiClient? funnelcakeApiClient,
    this.relayUrl,
    int Function() now = NostrTimestamp.now,
  }) : _nostrClient = nostrClient,
       _signEvent = signEvent,
       _currentPubkey = currentPubkey,
       _funnelcakeApiClient = funnelcakeApiClient,
       _now = now;

  final NostrClient _nostrClient;
  final FunnelcakeApiClient? _funnelcakeApiClient;
  final PollEventSigner _signEvent;
  final String? Function() _currentPubkey;
  final int Function() _now;

  /// When each viewer's latest vote on each poll is stamped, as far as read
  /// or cast here, by [_voteKey].
  final Map<String, int> _ownVoteTimes = {};

  /// The latest vote each viewer cast here on each poll that a relay took, by
  /// [_voteKey], counted for [castVoteKept].
  ///
  /// A relay can take minutes to return a vote it took, so a read soon after
  /// would miss it and offer the viewer the poll again as if unanswered.
  final Map<String, Event> _castVotes = {};

  /// How long a vote cast here counts while the relays do not return it.
  ///
  /// A relay's `OK` means it took the vote, not that it stored it. One the
  /// relays still do not return after this is taken as lost, and the viewer
  /// can vote again.
  static const Duration castVoteKept = Duration(minutes: 10);

  /// The relay a vote names in its `e` tag.
  final String? relayUrl;

  /// The most votes one read asks for, the most the Divine relays answer.
  static const int maxVotesRead = 5000;

  /// How long a read waits for Funnelcake's count once the relays answered,
  /// before counting on the device, so a slow server holds back no poll.
  static const Duration serverCountWait = Duration(seconds: 3);

  /// The poll [pollId] names and the votes on it, or `null` when no relay that
  /// answered has a poll of that id by [authorPubkey], the one whose video
  /// shows it. A read no relay answered in time looks the same.
  Future<PollSnapshot?> fetchPoll(
    String pollId, {
    required String authorPubkey,
  }) async {
    final viewerPubkey = _currentPubkey();
    final client = _funnelcakeApiClient;
    if (client == null || !client.isAvailable) {
      return _countOnDevice(pollId, authorPubkey, viewerPubkey);
    }

    final serverTally = _fetchServerTally(client, pollId);
    final fromRelays = await _readRelays(pollId, authorPubkey, [
      Filter(ids: [pollId], kinds: [Poll.eventKind]),
      if (viewerPubkey != null)
        Filter(kinds: [Poll.voteKind], e: [pollId], authors: [viewerPubkey]),
    ]);
    final events = [...fromRelays, ?_recentCastVote(pollId, viewerPubkey)];
    final poll = _pollIn(events, pollId, authorPubkey);
    final tally = await serverTally.timeout(
      serverCountWait,
      onTimeout: () => null,
    );
    if (poll == null) return null;
    _noteOwnVotes(events, pollId, viewerPubkey);
    if (tally == null) {
      return _countOnDevice(pollId, authorPubkey, viewerPubkey, known: events);
    }
    final counted = PollResults.counted(
      tally.votes,
      ownVoteId: PollResults.tally(
        poll,
        fromRelays,
        viewerPubkey: viewerPubkey,
      ).ownVoteId,
      replacedVoteId: viewerPubkey == null
          ? null
          : PollResults.replacedPick(
              poll,
              fromRelays,
              viewerPubkey: viewerPubkey,
            ),
    );
    // A later vote cast here that the relays do not return yet is not in
    // Funnelcake's count either: the relay stores what it takes in batches,
    // and the count is read from what it stored. It moves the count as it did
    // on the card when it was cast.
    final ownVoteId = PollResults.tally(
      poll,
      events,
      viewerPubkey: viewerPubkey,
    ).ownVoteId;
    return PollSnapshot(
      poll: poll,
      results: ownVoteId == null || ownVoteId == counted.ownVoteId
          ? counted
          : counted.withOwnVote(ownVoteId),
    );
  }

  Future<PollVoteTally?> _fetchServerTally(
    FunnelcakeApiClient client,
    String pollId,
  ) async {
    try {
      return await client.getPollResults(pollId);
    } on FunnelcakeException {
      // The device count stands in: capped, and without the server's filters
      // for deleted votes and moderated accounts.
      return null;
    }
  }

  /// Counts the votes on the device. What an earlier read found is [known],
  /// which a read that comes back short cannot lose.
  Future<PollSnapshot?> _countOnDevice(
    String pollId,
    String authorPubkey,
    String? viewerPubkey, {
    List<Event> known = const [],
  }) async {
    // A vote read twice, or also cast here, counts once: each pubkey's latest.
    final events = [
      ...known,
      ...await _readRelays(pollId, authorPubkey, [
        Filter(ids: [pollId], kinds: [Poll.eventKind]),
        Filter(kinds: [Poll.voteKind], e: [pollId], limit: maxVotesRead),
        // The viewer's own vote may be older than every vote read above.
        if (viewerPubkey != null)
          Filter(kinds: [Poll.voteKind], e: [pollId], authors: [viewerPubkey]),
      ]),
      ?_recentCastVote(pollId, viewerPubkey),
    ];
    final poll = _pollIn(events, pollId, authorPubkey);
    if (poll == null) return null;
    _noteOwnVotes(events, pollId, viewerPubkey);
    return PollSnapshot(
      poll: poll,
      results: PollResults.tally(poll, events, viewerPubkey: viewerPubkey),
    );
  }

  /// What the relays hold for [filters]. A read that holds the poll [pollId]
  /// by [authorPubkey] counts as answered, and what arrived counts even when
  /// no read was answered.
  Future<List<Event>> _readRelays(
    String pollId,
    String authorPubkey,
    List<Filter> filters,
  ) async {
    final read = await _nostrClient.queryEventsHedged(
      filters,
      isAnswer: (event) => event.id == pollId && event.pubkey == authorPubkey,
    );
    return read.events;
  }

  static String _voteKey(String? viewerPubkey, String pollId) =>
      '$viewerPubkey:$pollId';

  /// The vote [viewerPubkey] cast here on [pollId] within [castVoteKept], or
  /// `null` when there is none. An older one is forgotten.
  Event? _recentCastVote(String pollId, String? viewerPubkey) {
    if (viewerPubkey == null) return null;
    final key = _voteKey(viewerPubkey, pollId);
    final cast = _castVotes[key];
    if (cast == null) return null;
    if (_now() - cast.createdAt < castVoteKept.inSeconds) return cast;
    _castVotes.remove(key);
    return null;
  }

  /// Notes when [viewerPubkey]'s latest vote among [events] on [pollId] is
  /// stamped, so a vote they change it to is stamped later.
  void _noteOwnVotes(List<Event> events, String pollId, String? viewerPubkey) {
    if (viewerPubkey == null) return;
    for (final event in events) {
      if (event.kind != Poll.voteKind || event.pubkey != viewerPubkey) continue;
      if (!event.tags.any(
        (tag) => tag.length >= 2 && tag[0] == 'e' && tag[1] == pollId,
      )) {
        continue;
      }
      _noteOwnVote(_voteKey(viewerPubkey, pollId), event.createdAt);
    }
  }

  void _noteOwnVote(String key, int createdAt) {
    final known = _ownVoteTimes[key];
    if (known == null || createdAt > known) _ownVoteTimes[key] = createdAt;
  }

  Poll? _pollIn(List<Event> events, String pollId, String authorPubkey) =>
      events
          .where((event) => event.id == pollId && event.pubkey == authorPubkey)
          .map(Poll.fromEvent)
          .nonNulls
          .firstOrNull;

  /// Votes for [optionId] on [poll] as the signed-in account.
  ///
  /// A vote that changes an earlier one is stamped after it, even within the
  /// same second: the latest vote counts, and a tie would be decided by the
  /// events' ids.
  ///
  /// Throws:
  ///
  /// * [ArgumentError] if [optionId] names no answer of [poll].
  /// * [PollVoteException] if the vote cannot be signed or no relay takes it.
  Future<void> vote(Poll poll, String optionId) async {
    if (!poll.hasOption(optionId)) {
      throw ArgumentError.value(optionId, 'optionId', 'No answer of the poll');
    }
    final key = _voteKey(_currentPubkey(), poll.id);
    final previous = _ownVoteTimes[key];
    final Event event;
    final PublishOutcome outcome;
    try {
      final signed = await _signEvent(
        kind: Poll.voteKind,
        content: '',
        tags: Poll.voteTags(poll.id, optionId, relayUrl: relayUrl),
        createdAt: previous == null ? null : math.max(previous + 1, _now()),
      );
      if (signed == null) {
        throw const PollVoteException('Could not sign the vote');
      }
      event = signed;
      _noteOwnVote(key, event.createdAt);
      outcome = await _nostrClient.publishEventAwaitOk(event);
    } on PollVoteException {
      rethrow;
    } on Exception catch (error) {
      throw PollVoteException('Could not send the vote: $error');
    }
    if (outcome.failed) {
      throw PollVoteException(
        'No relay took the vote: ${outcome.summary}',
        outcome: outcome,
      );
    }
    _castVotes[key] = event;
  }
}
