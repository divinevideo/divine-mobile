// ABOUTME: Tests that DeviceScope shares device singletons across containers so
// ABOUTME: an account switch does not open a second DB connection.

import 'dart:async';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/notifications/providers/announcement_providers.dart';
import 'package:openvine/notifications/services/announcement_store.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/container_swap_host.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/device_scope.dart';
import 'package:openvine/providers/documents_path_provider.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/log_message_batcher_provider.dart';
import 'package:openvine/providers/pending_verification_storage_queue_provider.dart';
import 'package:openvine/providers/player_cache_budget_provider.dart';
import 'package:openvine/providers/post_live_activity_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/shorebird_availability_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/services/feed_mode_persistence.dart';
import 'package:openvine/services/post_live_activity_channel.dart';
import 'package:openvine/services/post_live_activity_registrar.dart';
import 'package:openvine/services/post_live_activity_settings_store.dart';
import 'package:openvine/services/startup_performance_service.dart';
import 'package:openvine/utils/log_message_batcher.dart';
import 'package:post_live_activity_repository/post_live_activity_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _AnnouncementsRepository extends Mock
    implements AnnouncementsRepository {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase database;
  late SharedPreferences prefs;
  late LogMessageBatcher logMessageBatcher;
  late DeviceScope deviceScope;

  setUp(() async {
    database = AppDatabase.test(NativeDatabase.memory());
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    logMessageBatcher = LogMessageBatcher();
    deviceScope = DeviceScope(
      database: database,
      sharedPreferences: prefs,
      announcementSessions: AnnouncementSessions(),
      feedModePersistence: FeedModePersistenceRegistry(
        sharedPreferences: prefs,
      ),
      switchController: AccountSwitchController(),
      appVersion: '1.2.3',
      crashReporting: CrashReportingService(),
      startupPerformance: StartupPerformanceService(
        crashReporting: CrashReportingService(),
      ),
      documentsPath: '/documents',
      logMessageBatcher: logMessageBatcher,
      installSource: InstallSource.playStore,
      shorebirdAvailable: true,
      playerCacheBudgetBytes: 32 * 1024 * 1024,
    );
  });

  tearDown(() => database.close());

  group(DeviceScope, () {
    test(
      'swapped account container drains a disposed owner before erasure',
      () async {
        final owner = 'a' * 64;
        final key = 'account_state_divine/preferences/v1_${owner}_state';
        await prefs.setString(key, 'original');
        final release = Completer<void>();
        final write = () async {
          await release.future;
          await prefs.setString(key, 'late local write');
        }();
        final writerProvider = Provider<void>((ref) {
          final close = ref
              .read(accountStateWriteBarrierProvider)
              .register(owner, () => write);
          ref.onDispose(() => unawaited(close()));
        });
        final departing = buildAccountContainer(deviceScope);
        departing.read(writerProvider);
        departing.dispose();
        final incoming = buildAccountContainer(deviceScope);
        Future<void>? removal;
        addTearDown(() async {
          if (!release.isCompleted) release.complete();
          await write;
          await removal;
          incoming.dispose();
        });
        final cleanup = incoming.read(userDataCleanupServiceProvider);
        var erased = false;
        cleanup.onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              erased = true;
            };
        removal = cleanup
            .clearUserSpecificData(userPubkey: owner, forgetAccount: true)
            .then((_) {});
        await pumpEventQueue();
        expect(erased, isFalse);
        expect(prefs.getString(key), 'original');
        release.complete();
        await removal;
        expect(erased, isTrue);
        expect(prefs.containsKey(key), isFalse);
      },
    );

    test('every container reads the same shared database instance', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(databaseProvider), same(database));
      expect(b.read(databaseProvider), same(a.read(databaseProvider)));
      expect(
        b.read(profileVanishStateProvider),
        same(a.read(profileVanishStateProvider)),
      );
    });

    test('account containers share pending-verification storage ordering', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(
        a.read(pendingVerificationStorageQueueProvider),
        same(deviceScope.pendingVerificationStorageQueue),
      );
      expect(
        b.read(pendingVerificationStorageQueueProvider),
        same(a.read(pendingVerificationStorageQueueProvider)),
      );
    });

    test('account containers share the curated cache write barrier', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);
      expect(
        a.read(curatedListCacheWriteCoordinatorProvider),
        same(b.read(curatedListCacheWriteCoordinatorProvider)),
      );
    });

    test(
      'removing an account after a swap drains its outgoing announcement writes',
      () async {
        const owner =
            '31ef21a624ab5576f14705fdbb56bead914b20154baf8a47d7c28c8103718b04';
        final store = SharedPreferencesAnnouncementStore(
          prefs: prefs,
          owner: owner,
        );
        await store.writeSeen(['announcement:old']);
        final repository = _AnnouncementsRepository();
        final finishing = Completer<void>();
        final closeFuture = finishing.future.then(
          (_) => store.writeSeen(['announcement:late']),
        );
        when(repository.close).thenAnswer((_) => closeFuture);
        final outgoing = buildAccountContainer(deviceScope);
        final sessions = outgoing.read(announcementSessionsProvider);
        sessions.register(owner, repository);
        final release = sessions.release(owner, repository);
        outgoing.dispose();

        final incoming = buildAccountContainer(deviceScope);
        addTearDown(incoming.dispose);
        var cleaned = false;
        final cleanup = incoming
            .read(announcementOwnerCleanupProvider)(owner)
            .then((_) => cleaned = true);
        await pumpEventQueue();
        try {
          expect(cleaned, isFalse);
        } finally {
          finishing.complete();
          await release;
          await cleanup;
        }
        expect(await store.readSeen(), isEmpty);
      },
    );

    test('shared instances survive disposing a container', () {
      final a = buildAccountContainer(deviceScope);
      expect(a.read(sharedPreferencesProvider), same(prefs));

      // Simulate a swap: the leaving account's container is disposed.
      a.dispose();

      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);
      expect(b.read(sharedPreferencesProvider), same(prefs));
    });

    test('every container reads the same install source override', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(installSourceProvider), InstallSource.playStore);
      expect(b.read(installSourceProvider), InstallSource.playStore);
    });

    test('every container reads the same Shorebird availability override', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(shorebirdAvailableProvider), isTrue);
      expect(b.read(shorebirdAvailableProvider), isTrue);
    });

    test('every container reads the same player cache budget override', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(playerCacheBudgetBytesProvider), equals(32 * 1024 * 1024));
      expect(b.read(playerCacheBudgetBytesProvider), equals(32 * 1024 * 1024));
    });

    test('every container reads the same documents path override', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(documentsPathProvider), '/documents');
      expect(b.read(documentsPathProvider), '/documents');
    });

    test('every container reads the same log message batcher', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(logMessageBatcherProvider), same(logMessageBatcher));
      expect(b.read(logMessageBatcherProvider), same(logMessageBatcher));
    });

    test('post Live Activity providers are null without a device bundle', () {
      final container = buildAccountContainer(deviceScope);
      addTearDown(container.dispose);

      expect(container.read(postLiveActivityRepositoryProvider), isNull);
      expect(container.read(postLiveActivityRegistrarProvider), isNull);
    });

    test('every container reads the same post Live Activity repository', () {
      final channel = PostLiveActivityChannel(isSupported: () => false);
      final registrar = PostLiveActivityRegistrar();
      final repository = PostLiveActivityRepository(
        platform: channel,
        registrar: registrar,
        settings: SharedPreferencesPostLiveActivitySettingsStore(prefs),
      );
      final scope = DeviceScope(
        database: database,
        sharedPreferences: prefs,
        announcementSessions: AnnouncementSessions(),
        feedModePersistence: FeedModePersistenceRegistry(
          sharedPreferences: prefs,
        ),
        switchController: AccountSwitchController(),
        appVersion: '1.2.3',
        crashReporting: CrashReportingService(),
        startupPerformance: StartupPerformanceService(
          crashReporting: CrashReportingService(),
        ),
        documentsPath: '/documents',
        logMessageBatcher: logMessageBatcher,
        postLiveActivity: PostLiveActivityDevice(
          channel: channel,
          registrar: registrar,
          repository: repository,
        ),
      );
      final a = buildAccountContainer(scope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(scope);
      addTearDown(b.dispose);

      expect(a.read(postLiveActivityRepositoryProvider), same(repository));
      expect(b.read(postLiveActivityRepositoryProvider), same(repository));
      expect(a.read(postLiveActivityRegistrarProvider), same(registrar));
    });

    test('every container reads the same performance monitor', () {
      // Startup initializes the monitor once. A per-container instance would
      // never be, so an account switch would drop every later trace and an
      // analytics opt-out made after it would not reach the SDK (#11398).
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(
        a.read(performanceMonitoringServiceProvider),
        same(deviceScope.performanceMonitoring),
      );
      expect(
        b.read(performanceMonitoringServiceProvider),
        same(deviceScope.performanceMonitoring),
      );
    });

    test('every container reads the same app version override', () {
      final a = buildAccountContainer(deviceScope);
      addTearDown(a.dispose);
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);

      expect(a.read(appVersionProvider), '1.2.3');
      expect(b.read(appVersionProvider), '1.2.3');
    });

    test('disposing a container does not close the shared database', () async {
      final a = buildAccountContainer(deviceScope);
      // Touch the DB through the container to prove it is live.
      await a.read(databaseProvider).notificationsDao.getAllNotifications();

      a.dispose();

      // The shared DB must still be usable from a new container after the
      // old one was disposed — the override-with-value path never registered
      // the factory's onDispose(db.close).
      final b = buildAccountContainer(deviceScope);
      addTearDown(b.dispose);
      await expectLater(
        b.read(databaseProvider).notificationsDao.getAllNotifications(),
        completes,
      );
    });
  });
}
