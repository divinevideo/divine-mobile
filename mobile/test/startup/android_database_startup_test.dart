import 'dart:async';
import 'dart:io';

import 'package:db_client/db_client.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/services/app_engagement_store.dart';
import 'package:openvine/services/database_encryption_bootstrap.dart';
import 'package:openvine/startup/app_bootstrap.dart';
import 'package:openvine/startup/database_bootstrap_failure_app.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../mocks/mock_path_provider_platform.dart';

String _databasePath(String root) =>
    p.join(root, 'openvine', 'database', 'divine_db.db');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late String supportPath;
  late String documentsPath;
  late SharedPreferences preferences;

  setUp(() async {
    final directory = await Directory.systemTemp.createTemp('db_startup_test_');
    addTearDown(() => directory.delete(recursive: true));
    supportPath = p.join(directory.path, 'support');
    documentsPath = p.join(directory.path, 'documents');
    final originalPaths = PathProviderPlatform.instance;
    addTearDown(() => PathProviderPlatform.instance = originalPaths);
    PathProviderPlatform.instance = MockPathProviderPlatform()
      ..setApplicationDocumentsPath(documentsPath)
      ..setApplicationSupportPath(supportPath);
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
  });

  group('shouldDeferAndroidDatabaseBootstrap', () {
    test(
      'defers a fresh Android launch without creating a database marker',
      () async {
        expect(await shouldDeferAndroidDatabaseBootstrap(preferences), isTrue);
        expect(Directory(supportPath).existsSync(), isFalse);
      },
    );

    test('bootstraps eagerly on a subsequent launch', () async {
      await AppEngagementStore(sharedPreferences: preferences).recordSession();

      expect(await shouldDeferAndroidDatabaseBootstrap(preferences), isFalse);
    });

    test(
      'bootstraps eagerly when a restored account can open the database',
      () async {
        await preferences.setString(
          kAuthenticationSourceKey,
          AuthenticationSource.divineOAuth.code,
        );

        expect(await shouldDeferAndroidDatabaseBootstrap(preferences), isFalse);
      },
    );

    test(
      'bootstraps eagerly for current or legacy database directories',
      () async {
        for (final basePath in [supportPath, documentsPath]) {
          final database = File(_databasePath(basePath));
          await database.parent.create(recursive: true);

          // An interrupted migration can leave only the encrypted replacement.
          await File('${database.path}.sqlcipher_migrating').create();

          expect(
            await shouldDeferAndroidDatabaseBootstrap(preferences),
            isFalse,
          );
          await database.parent.delete(recursive: true);
        }
      },
    );

    test('bootstraps eagerly on a fresh iOS launch', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      expect(await shouldDeferAndroidDatabaseBootstrap(preferences), isFalse);
    });

    test(
      'bootstraps eagerly when the filesystem check is unavailable',
      () async {
        PathProviderPlatform.instance = MockPathProviderPlatform();

        expect(await shouldDeferAndroidDatabaseBootstrap(preferences), isFalse);
      },
    );
  });

  group('deferred database bootstrap', () {
    test(
      'rasterizes first and holds early queries until the key is ready',
      () async {
        final rasterized = Completer<void>();
        final resolvingKey = Completer<void>();
        final keyReady = Completer<String>();
        final key = generateCipherKeyHex();
        final bootstrap = resolveDatabaseBootstrapForAppStart(
          firstFrameRasterized: rasterized.future,
          resolveCipherKey: () {
            resolvingKey.complete();
            return keyReady.future;
          },
          runApp: (_) => fail('Database startup should succeed'),
          removeNativeSplash: () => fail('The first frame is already visible'),
        );
        final database = createAppDatabase(
          cipherKey: null,
          resolveCipherKey: () async => (await bootstrap).cipherKey,
          corruptionService: null,
        );
        addTearDown(database.close);

        final queries = Future.wait([
          database.customSelect('SELECT 1 AS value').getSingle(),
          database.customSelect('SELECT 2 AS value').getSingle(),
        ]);
        await Future<void>(() {});
        expect(resolvingKey.isCompleted, isFalse);

        rasterized.complete();
        await resolvingKey.future;
        final databasePath = _databasePath(supportPath);
        expect(File(databasePath).existsSync(), isFalse);

        keyReady.complete(key);
        expect((await queries).map((row) => row.read<int>('value')), [1, 2]);
        expect(
          await encryptedDatabaseKeyDecrypts(
            rawKeyHex: key,
            databasePath: databasePath,
          ),
          isTrue,
        );
      },
    );

    test(
      'shows the failure screen and fails a queued query if key creation fails',
      () async {
        final rasterized = Completer<void>();
        Widget? renderedApp;
        final error = StateError('Secure storage unavailable');
        final bootstrap = resolveDatabaseBootstrapForAppStart(
          firstFrameRasterized: rasterized.future,
          resolveCipherKey: () async => throw error,
          runApp: (app) => renderedApp = app,
          removeNativeSplash: () {},
        );
        final database = createAppDatabase(
          cipherKey: null,
          resolveCipherKey: () async => (await bootstrap).cipherKey,
          corruptionService: null,
        );
        addTearDown(() => expectLater(database.close(), throwsA(same(error))));
        final failedQuery = expectLater(
          database.customSelect('SELECT 1').getSingle(),
          throwsA(same(error)),
        );

        rasterized.complete();
        await failedQuery;

        expect(renderedApp, isA<DatabaseBootstrapFailureApp>());
        expect(Directory(supportPath).existsSync(), isFalse);
      },
    );
  });
}
