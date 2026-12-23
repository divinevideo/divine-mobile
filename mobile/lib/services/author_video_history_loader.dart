// ABOUTME: Loads one author's older videos from the relays, a page at a time.
// ABOUTME: Pages a profile whose videos the REST API could not serve.

import 'dart:async';

import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:unified_logger/unified_logger.dart';

/// Asks the relays for one page of an author's older videos.
class AuthorVideoHistoryLoader {
  AuthorVideoHistoryLoader(this._nostrClient);

  static const _logName = 'AuthorVideoHistoryLoader';

  /// How long a page may take. The request stays open after the stored events
  /// have arrived, so this is also how long a page usually takes.
  static const _pageTimeout = Duration(seconds: 5);

  /// Reposts requested per requested video.
  static const _repostShare = 0.2;

  final NostrClient _nostrClient;

  /// Hands [onEvent] the videos, reposts and deletion requests that [pubkey]
  /// signed at or before [until], as they arrive.
  ///
  /// Returns whether the relays were asked, which they are not while the
  /// client is starting up. Rethrows an error from the relays.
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

    final ended = Completer<String>();
    void end(String reason) {
      if (!ended.isCompleted) ended.complete(reason);
    }

    var receivedCount = 0;
    StreamSubscription<Event>? subscription;
    final timer = Timer(_pageTimeout, () => end('timed out'));
    try {
      subscription = _nostrClient
          .subscribe(_filters(pubkey, until: until, limit: limit))
          .listen(
            (event) {
              receivedCount++;
              onEvent(event);
            },
            onDone: () => end('stream closed'),
            onError: (Object error, StackTrace stackTrace) {
              if (!ended.isCompleted) ended.completeError(error, stackTrace);
            },
          );
      final reason = await ended.future;
      Log.info(
        'Loaded older videos of $author: $receivedCount events, $reason',
        name: _logName,
        category: LogCategory.video,
      );
      return true;
    } catch (error) {
      Log.error(
        'Failed to load older videos of $author '
        'after $receivedCount events: $error',
        name: _logName,
        category: LogCategory.video,
      );
      rethrow;
    } finally {
      timer.cancel();
      await subscription?.cancel();
    }
  }

  List<Filter> _filters(
    String pubkey, {
    required int? until,
    required int limit,
  }) => [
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
    Filter(
      kinds: const [EventKind.eventDeletion],
      authors: [pubkey],
      until: until,
      limit: limit,
    ),
  ];
}
