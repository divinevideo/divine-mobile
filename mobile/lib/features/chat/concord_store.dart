// ABOUTME: Stores encrypted Concord wraps and outbox state in the app database.
// ABOUTME: Isolates account and relay/channel scopes; never stores identity signing keys.

import 'package:concord_repository/concord_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';

class DriftConcordStore implements AccountScopedStore {
  DriftConcordStore({
    required this.dao,
    required this.account,
    required this.scope,
  });

  /// Look up account metadata before opening the invite that resolves the
  /// community scope. Never read history or held roots for this check.
  static Stream<bool> watchEnrollment({
    required AppDatabase database,
    required String account,
    required String relay,
    required bool invited,
    required String key,
    required bool Function(String) enrolled,
  }) {
    final suffix = invited ? r'/[0-9a-f]{64}/mentions$' : r'/mentions$';
    final scopes = RegExp('^${RegExp.escape(relay)}$suffix');
    return (database.select(database.concordStoreEntries)
          ..where((row) => row.account.equals(account) & row.key.equals(key)))
        .watch()
        .map(
          (rows) => rows.any(
            (row) => scopes.hasMatch(row.scope) && enrolled(row.value),
          ),
        )
        .distinct();
  }

  final ConcordStoreDao dao;
  final String account;
  final String scope;
  @override
  Future<void> put(String key, String value) =>
      dao.put(account: account, scope: scope, key: key, value: value);
  @override
  Future<String?> get(String key) =>
      dao.get(account: account, scope: scope, key: key);
  @override
  Future<void> remove(String key) =>
      dao.remove(account: account, scope: scope, key: key);
  @override
  Future<void> clearAccount() => dao.clearAccount(account);
  @override
  Future<void> writeBatch(
    Map<String, String> values, {
    List<String> remove = const [],
  }) => dao.transaction(() async {
    for (final entry in values.entries) {
      await put(entry.key, entry.value);
    }
    for (final key in remove) {
      await this.remove(key);
    }
  });
}
