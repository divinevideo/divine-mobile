// ABOUTME: Provides singleton AppDatabase instance with proper lifecycle management
// ABOUTME: Database auto-closes when provider container is disposed
// ABOUTME: Also hosts the durable vanished-profile pubkey stream read off Drift
import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/database_corruption_provider.dart';
import 'package:openvine/providers/db_cipher_key_provider.dart';
import 'package:openvine/services/database_corruption_service.dart';
import 'package:openvine/utils/startup_timing.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'database_provider.g.dart';

/// The in-memory vanish index used by every profile repository on this DB.
final profileVanishStateProvider = Provider<ProfileVanishState>((ref) {
  ref.watch(databaseProvider);
  return ProfileVanishState();
});

@Riverpod(keepAlive: true) // Singleton - lives for app lifetime
AppDatabase database(Ref ref) {
  // In production every container overrides this provider with the shared
  // DeviceScope database (so an account switch never opens a second
  // connection). This factory is the fallback for tests / any container built
  // without a DeviceScope override.
  final cipherKey = ref.watch(dbCipherKeyProvider);
  // A null cipher key leaves the connection uninstrumented — the startup
  // bootstrap only knows how to recover an encrypted database. (#570)
  final corruptionService = cipherKey == null
      ? null
      : ref.watch(databaseCorruptionServiceProvider);
  final db = createAppDatabase(
    cipherKey: cipherKey,
    corruptionService: corruptionService,
  );
  ref.onDispose(db.close);
  return db;
}

/// Opens an [AppDatabase] the same way [database] does, without a container.
///
/// Used by `main()` to construct the single device-lifetime connection that
/// [DeviceScope] shares across container swaps, unless the iOS startup probe
/// already opened it with [openProbedAppDatabase]. When [cipherKey] is present
/// an at-rest-encrypted native connection is opened (routed through
/// [corruptionService] when given so a runtime `SQLITE_CORRUPT` schedules a
/// next-launch salvage, #570); otherwise the default connection is used (web,
/// tests, or a deferred migration).
///
/// When startup supplies [resolveCipherKey], all queries wait for bootstrap
/// before choosing and opening the connection.
AppDatabase createAppDatabase({
  required String? cipherKey,
  required DatabaseCorruptionService? corruptionService,
  Future<String?> Function()? resolveCipherKey,
}) {
  final report = corruptionService?.report;
  return AppDatabase(
    resolveCipherKey == null
        ? _openAppExecutor(cipherKey, report)
        : LazyDatabase(
            () async => _openAppExecutor(await resolveCipherKey(), report),
          ),
  );
}

/// Probes an encrypted database and keeps the successful connection for runtime.
Future<AppDatabase?> openProbedAppDatabase({
  required String cipherKey,
  required DatabaseCorruptionService corruptionService,
}) async {
  // Bootstrap handles corruption during this open. Runtime reports should
  // only start once bootstrap can hand a usable connection to the app.
  var ready = false;
  final database = await openDatabaseWithStartupProbe(
    AppDatabase(
      _openAppExecutor(cipherKey, (error, stack) {
        if (ready) corruptionService.report(error, stack);
      }),
    ),
  );
  ready = database != null;
  return database;
}

QueryExecutor _openAppExecutor(
  String? key,
  DatabaseCorruptionReporter? report,
) {
  final executor =
      (key == null ? openConnection() : openEncryptedConnection(rawKeyHex: key))
          .interceptWith(_StartupDatabaseTiming());
  return key == null || report == null
      ? executor
      : reportCorruptionFrom(executor, report);
}

/// AppDbClient wrapping the database for NostrClient integration.
/// Enables optimistic caching of Nostr events in the local database.
@Riverpod(keepAlive: true)
AppDbClient appDbClient(Ref ref) {
  final db = ref.watch(databaseProvider);
  // Note: DbClient constructor with generatedDatabase is @visibleForTesting
  // but works correctly for production use
  final dbClient = DbClient(generatedDatabase: db);
  return AppDbClient(dbClient, db);
}

/// Live view of the durable NIP-62 `vanished_profiles` table.
///
/// Housed with the database handle rather than with either consumer: building
/// the profile repository primes it and `profileVanishedProvider` derives from
/// it, so a home owned by either of those files would close an import cycle.
final vanishedProfilePubkeysProvider = StreamProvider<Set<String>>((ref) {
  return ref
      .watch(databaseProvider)
      .vanishedProfilesDao
      .watchAllPubkeys()
      .map((pubkeys) => pubkeys.toSet());
});

/// Times the lazy open (including Drift migrations and cleanup), once per DB.
class _StartupDatabaseTiming extends QueryInterceptor {
  bool _started = false;

  @override
  Future<bool> ensureOpen(QueryExecutor executor, QueryExecutorUser user) {
    if (_started) return executor.ensureOpen(user);
    _started = true;
    return traceStartupStage(
      StartupStage.databaseOpen,
      () => executor.ensureOpen(user),
    );
  }
}
