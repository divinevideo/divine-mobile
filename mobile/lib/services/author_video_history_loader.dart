// ABOUTME: Loads one author's older videos from the relays, a page at a time.
// ABOUTME: Pages a profile whose videos the REST API could not serve.

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/relay/query_result.dart';
import 'package:nostr_sdk/relay/read_scope.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:unified_logger/unified_logger.dart';

/// Asks the relays for one page of an author's older videos.
class AuthorVideoHistoryLoader {
  AuthorVideoHistoryLoader(this._nostrClient);

  static const _logName = 'AuthorVideoHistoryLoader';

  /// The most a page may take, for relays that keep sending.
  static const _pageReadCap = Duration(seconds: 60);

  /// How long a relay that still owes its answer may send nothing before the
  /// page ends without it.
  static const _pageSilenceBound = Duration(seconds: 5);

  /// Reposts requested per requested video.
  static const _repostShare = 0.2;

  final NostrClient _nostrClient;

  /// Hands [onEvent] the videos, reposts and deletion requests that [pubkey]
  /// signed at or before [until], once the page has ended.
  ///
  /// Returns whether the relays finished the page. When they did not, because
  /// one stayed silent or could not be asked, or the caller's [ReadScope]
  /// ended, older videos may still exist; the events that did arrive are handed
  /// over anyway. Rethrows an error from the relays.
  Future<bool> load(
    String pubkey, {
    required void Function(Event event) onEvent,
    int? until,
    int limit = 50,
  }) async {
    final author = pubkeyForLogs(pubkey);
    if (!_nostrClient.isInitialized) {
      Log.warning(
        'Cannot load older videos of $author: Nostr client not initialized',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }

    Log.info(
      'Loading older videos of $author: until=$until limit=$limit',
      name: _logName,
      category: LogCategory.video,
    );

    try {
      final page = await _nostrClient.readEvents(
        _filters(pubkey, until: until, limit: limit),
        useCache: false,
        requireAllRelaysSettled: true,
        timeout: _pageReadCap,
        silentRelayTimeout: _pageSilenceBound,
      );
      final finished = _isFinished(page);
      Log.info(
        'Loaded older videos of $author: ${page.events.length} events, '
        '${finished ? 'finished' : 'not finished'}',
        name: _logName,
        category: LogCategory.video,
      );
      // In a scope of their own, so that the reads they start, such as the
      // video behind a repost, do not end with the page.
      ReadScope().run(() => page.events.forEach(onEvent));
      return finished;
    } catch (error) {
      Log.error(
        'Failed to load older videos of $author: $error',
        name: _logName,
        category: LogCategory.video,
      );
      rethrow;
    }
  }

  /// Whether every relay the user reads from answered [page], or refused it
  /// for good while another answered.
  static bool _isFinished(QueryResult page) =>
      page.answeredNetworkRelayCount > 0 &&
      page.unsentNetworkRelayCount == 0 &&
      (page.isComplete || NostrClient.isSettledByRefusals(page));

  List<Filter> _filters(
    String pubkey, {
    required int? until,
    required int limit,
  }) => [
    // First: a relay answers in this order, so a page cut short still has them.
    Filter(
      kinds: const [EventKind.eventDeletion],
      authors: [pubkey],
      until: until,
      limit: limit,
    ),
    Filter(
      kinds: NIP71VideoKinds.getAllVideoKinds(),
      authors: [pubkey],
      until: until,
      limit: limit,
    ),
    Filter(
      kinds: const [EventKind.genericRepost],
      authors: [pubkey],
      until: until,
      limit: (limit * _repostShare).round(),
    ),
  ];
}
