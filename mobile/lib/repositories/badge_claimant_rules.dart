// ABOUTME: Per-account, device-local opt-ins to block new badge claimants.
// ABOUTME: Remembers handled claims, so a later individual unblock sticks.

import 'dart:convert';

import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// Thrown when the signed-in account changed before a badge rule was saved.
class BadgeRuleAccountChangedException implements Exception {
  /// Creates a [BadgeRuleAccountChangedException].
  const BadgeRuleAccountChangedException();

  @override
  String toString() =>
      'BadgeRuleAccountChangedException: the signed-in account changed';
}

/// A rule is local. Its matches become ordinary blocks via the same batch
/// operation used on the badge page. Removing a rule never undoes a block.
///
/// A rule keeps every pubkey it has handled until it is removed. Dropping one
/// would block that person again after a manual unblock.
class BadgeClaimantRules {
  BadgeClaimantRules({
    required this.owner,
    required SharedPreferences preferences,
    required ContentBlocklistRepository blocks,
    required Future<Set<String>> Function(BadgeCoordinate) loadClaimants,
    required bool Function() isCurrent,
  }) : _prefs = preferences,
       _blocks = blocks,
       _load = loadClaimants,
       _isCurrent = isCurrent {
    final raw = _prefs.get(storageKey(owner));
    if (raw == null) return;
    try {
      // An unreadable record cannot authorize automatic blocks.
      final decoded = raw is String ? jsonDecode(raw) : null;
      if (decoded is! Map<String, dynamic>) {
        _logUnreadable();
        return;
      }
      for (final entry in decoded.entries) {
        final badge = BadgeCoordinate.parse(entry.key);
        final peers = entry.value;
        if (badge == null ||
            peers is! List ||
            !peers.every((p) => p is String && isBadgePubkey(p))) {
          _logUnreadable();
          continue;
        }
        _handled[badge] = peers.cast<String>().toSet();
      }
    } on FormatException {
      _logUnreadable();
    }
  }

  /// A badge must never become a way to suppress enforcement notices.
  static bool canBlock(String peer, {required String? viewer}) =>
      isBadgePubkey(peer) &&
      peer != viewer &&
      !isCurrentModerationAccount(peer);

  static const storagePrefix = 'badge_claimant_rules_v1:';

  /// The preference that holds the rules of [owner].
  static String storageKey(String owner) => '$storagePrefix$owner';
  static const _logName = 'BadgeClaimantRules';

  final String owner;
  final SharedPreferences _prefs;
  final ContentBlocklistRepository _blocks;
  final Future<Set<String>> Function(BadgeCoordinate) _load;
  final bool Function() _isCurrent;
  final _handled = <BadgeCoordinate, Set<String>>{};
  Future<void> _writes = Future.value();
  Future<void>? _refreshing;
  bool _closed = false;

  /// The badges with automatic blocking.
  Set<BadgeCoordinate> get enabled => Set.unmodifiable(_handled.keys);

  /// Whether [owner] is still signed in and [close] has not been called.
  bool get isCurrent => !_closed && owner.isNotEmpty && _isCurrent();

  /// Turns on automatic blocking for [badge]. Checks leave out the accounts in
  /// [alreadyHandled] and those the rule has handled before.
  ///
  /// Throws a [BadgeRuleAccountChangedException] when [isCurrent] is false, and
  /// a [StateError] or the storage's own error when saving fails. Nothing
  /// changes then.
  Future<void> enable(
    BadgeCoordinate badge, {
    required Set<String> alreadyHandled,
  }) => _update((next) {
    next[badge] = {...?next[badge], ...alreadyHandled.where(isBadgePubkey)};
  });

  /// Turns off automatic blocking for [badge]. Throws like [enable].
  Future<void> stop(BadgeCoordinate badge) =>
      _update((next) => next.remove(badge));

  /// Serialize preference writes. A stopped or replaced rule invalidates the
  /// snapshot captured before its outstanding network read.
  Future<void> _update(void Function(Map<BadgeCoordinate, Set<String>>) edit) {
    final write = _writes.then((_) async {
      if (!isCurrent) throw const BadgeRuleAccountChangedException();
      final previous = Map.of(_handled);
      edit(_handled);
      final key = storageKey(owner);
      try {
        final saved = _handled.isEmpty
            ? await _prefs.remove(key)
            : await _prefs.setString(
                key,
                jsonEncode({
                  for (final entry in _handled.entries)
                    entry.key.value: entry.value.toList(),
                }),
              );
        if (!saved) throw StateError('Could not save badge rules');
      } on Object {
        _handled
          ..clear()
          ..addAll(previous);
        await _dropUnsaved();
        rethrow;
      }
    });
    // The caller observes the original failure. It must not poison the queue.
    _writes = write.then<void>((_) {}, onError: (Object _) {});
    return write;
  }

  /// SharedPreferences caches a value before saving it. Failing to drop that
  /// value must not replace the save error the caller is about to get.
  Future<void> _dropUnsaved() async {
    try {
      await _prefs.reload();
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not reload the badge block rules after a failed save',
        name: _logName,
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// Blocks the new claimants of every badge in [enabled]. Joins a check that
  /// is already running.
  ///
  /// A badge that cannot be loaded waits for the next check. Throws when the
  /// blocks or the handled claims cannot be saved, and passes on a programming
  /// error from loading a badge once the other badges are done.
  Future<void> refresh() =>
      _refreshing ??= _refresh().whenComplete(() => _refreshing = null);

  Future<void> _refresh() async {
    await _writes;
    if (_handled.isEmpty || !isCurrent) return;
    // The blocklist exposes its owner-scoped hides only after adopting this
    // account and draining any durable DM revocations. This works even before
    // the account has ever published its first kind 10000.
    if (_blocks.dmHiddenPubkeysForAccount(owner) == null) return _logSkipped();
    final snapshot = Map.of(_handled);
    final matches = <BadgeCoordinate, Set<String>>{};
    (Object, StackTrace)? defect;
    for (final entry in snapshot.entries) {
      if (!isCurrent) return;
      try {
        // The repository verifies the latest profile badge list for each
        // candidate. An award by the issuer alone never counts as a claim.
        final peers = await _load(entry.key);
        matches[entry.key] = {
          for (final peer in peers)
            if (canBlock(peer, viewer: owner) && !entry.value.contains(peer))
              peer,
        };
      } catch (error, stackTrace) {
        // Retry this badge on the next sync. Other rules still run.
        Log.warning(
          'Could not check badge ${entry.key.value} for new claimants',
          name: _logName,
          category: LogCategory.system,
          error: error,
          stackTrace: stackTrace,
        );
        if (error is! Exception) defect ??= (error, stackTrace);
      }
    }
    await _blockMatches(matches, snapshot);
    if (defect case (final error, final stackTrace)?) {
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  Future<void> _blockMatches(
    Map<BadgeCoordinate, Set<String>> matches,
    Map<BadgeCoordinate, Set<String>> snapshot,
  ) async {
    await _writes;
    if (!isCurrent) return;
    matches.removeWhere(
      (badge, peers) =>
          peers.isEmpty || !identical(snapshot[badge], _handled[badge]),
    );
    if (matches.isEmpty) return;
    final hidden = _blocks.dmHiddenPubkeysForAccount(owner);
    if (hidden == null) return _logSkipped();
    final fresh = <String>{for (final peers in matches.values) ...peers}
      ..removeAll(hidden);
    // A false result can mean the local block is active and awaiting sync.
    // Leave that retry to the blocklist. Reissuing this same intent could
    // reverse a manual unblock that landed while publication was pending.
    if (fresh.isNotEmpty) await _blocks.blockUsers(fresh);
    if (!isCurrent) return;
    await _update((next) {
      for (final entry in matches.entries) {
        if (identical(snapshot[entry.key], next[entry.key])) {
          next[entry.key] = {
            ...snapshot[entry.key]!,
            ...entry.value,
          };
        }
      }
    });
  }

  static void _logUnreadable() => Log.warning(
    'Ignored a saved badge block rule that cannot be read',
    name: _logName,
    category: LogCategory.system,
  );

  void _logSkipped() => Log.info(
    'Skipped the check for new badge claimants: '
    "this account's block list is not available yet",
    name: _logName,
    category: LogCategory.system,
  );

  /// Account erasure drains local writes without waiting on the network.
  Future<void> close() {
    _closed = true;
    return _writes;
  }
}
