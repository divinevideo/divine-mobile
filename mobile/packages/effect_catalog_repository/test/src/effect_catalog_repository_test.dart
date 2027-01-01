import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:cache_sync/cache_sync.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../../../cache_sync/test/fake_cache_dao.dart';
import '../helpers/signed_catalog.dart';

class _MockEffectCatalogClient extends Mock implements EffectCatalogClient {}

/// A cache whose database cannot be opened.
class _BrokenCacheDao extends FakeCacheDao {
  @override
  Future<CacheEntry?> readEntry(String key) async =>
      throw StateError('no database');
}

void main() {
  group(EffectCatalogRepository, () {
    late _MockEffectCatalogClient client;
    late FakeCacheDao cache;
    late Directory tables;

    EffectCatalogRepository createRepository({
      Set<String>? trustedKeys,
      String platform = 'android',
    }) => EffectCatalogRepository(
      client: client,
      trustedKeys: trustedKeys ?? {trustedKey},
      tablesDirectory: () async => Directory(p.join(tables.path, 'looks')),
      platform: platform,
    );

    setUp(() async {
      client = _MockEffectCatalogClient();
      cache = FakeCacheDao();
      await CacheSync.init(dao: cache);
      tables = Directory.systemTemp.createTempSync('effect_catalog');
    });

    tearDown(() => tables.deleteSync(recursive: true));

    void publish(String source) =>
        when(() => client.fetchCatalog()).thenAnswer((_) async => source);

    Future<void> storeCatalog(String source, {Duration? ttl}) => cache.write(
      key: EffectCatalogRepository.cacheKey,
      payload: source,
      ttl: ttl,
    );

    group('watchCatalog', () {
      test('downloads the catalog when there is none and keeps it', () async {
        publish(signedCatalog(revision: 3));

        final catalogs = await createRepository().watchCatalog().toList();

        expect(catalogs.map((catalog) => catalog.revision), [3]);
        expect((await createRepository().storedCatalog())?.revision, 3);
      });

      test('asks for no new one while the one it has is current', () async {
        await storeCatalog(
          signedCatalog(revision: 3),
          ttl: const Duration(hours: 1),
        );

        final catalogs = await createRepository().watchCatalog().toList();

        expect(catalogs.map((catalog) => catalog.revision), [3]);
        verifyNever(() => client.fetchCatalog());
      });

      test('shows an outdated one before the new one', () async {
        await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
        publish(signedCatalog(revision: 4));

        final catalogs = await createRepository().watchCatalog().toList();

        expect(catalogs.map((catalog) => catalog.revision), [3, 4]);
      });

      test('keeps the one it has when the new one is not accepted', () async {
        for (final (source, reason) in [
          (signedCatalog(revision: 2), EffectCatalogRejection.olderRevision),
          (
            signedCatalog(revision: 9, privateKey: otherPrivateKey),
            EffectCatalogRejection.untrustedKey,
          ),
          (
            signedCatalog(
              tamper: (json) => json['content'] = catalogContent(revision: 9),
            ),
            EffectCatalogRejection.invalidSignature,
          ),
        ]) {
          await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
          publish(source);
          final repository = createRepository();

          await expectLater(
            repository.watchCatalog(),
            emitsInOrder([
              isA<EffectCatalog>().having((c) => c.revision, 'revision', 3),
              emitsError(
                isA<EffectCatalogRejectedException>().having(
                  (error) => error.reason,
                  'reason',
                  reason,
                ),
              ),
              emitsDone,
            ]),
          );
          expect((await repository.storedCatalog())?.revision, 3);
        }
      });

      test('keeps the one it has without a network', () async {
        await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
        when(
          () => client.fetchCatalog(),
        ).thenThrow(const EffectCatalogDownloadException('no network'));
        final repository = createRepository();

        await expectLater(
          repository.watchCatalog(),
          emitsInOrder([
            isA<EffectCatalog>(),
            emitsError(isA<EffectCatalogDownloadException>()),
            emitsDone,
          ]),
        );
        expect((await repository.storedCatalog())?.revision, 3);
      });

      test('knows on which platform shader effects are switched off', () async {
        publish(
          signedCatalog(effects: [shaderJson()], shadersOffOn: ['ios']),
        );

        final ios = createRepository(platform: 'ios');
        await ios.watchCatalog().toList();
        final android = createRepository();

        expect((await ios.storedCatalog())?.listedShaders, isEmpty);
        expect((await android.storedCatalog())?.listedShaders, hasLength(1));
      });

      test('asks for nothing while the build trusts no key', () async {
        final repository = createRepository(trustedKeys: const {});

        expect(repository.isEnabled, isFalse);
        expect(await repository.watchCatalog().toList(), isEmpty);
        expect(await repository.storedCatalog(), isNull);
        verifyNever(() => client.fetchCatalog());
      });
    });

    group('currentCatalog', () {
      final withdrawn = signedCatalog(
        revision: 4,
        effects: [effectJson(state: 'blocked')],
      );

      test('brings a new catalog when the one it has is outdated', () async {
        await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
        publish(withdrawn);

        final catalog = await createRepository().currentCatalog();

        expect(catalog?.blockedLooks, {'divine.remoteLook.sunset'});
      });

      test('goes on with the one it has when a new one does not come or is '
          'not accepted', () async {
        await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
        final repository = createRepository();

        when(
          () => client.fetchCatalog(),
        ).thenThrow(const EffectCatalogDownloadException('no network'));
        expect((await repository.currentCatalog())?.revision, 3);

        publish(signedCatalog(revision: 9, privateKey: otherPrivateKey));
        expect((await repository.currentCatalog())?.revision, 3);
      });

      test(
        'does not wait for a slow one, but keeps it once it is here',
        () async {
          await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
          final fetch = Completer<String>();
          when(() => client.fetchCatalog()).thenAnswer((_) => fetch.future);
          final repository = createRepository();

          final catalog = await repository.currentCatalog(
            patience: Duration.zero,
          );
          expect(catalog?.revision, 3);

          // Shares the download that is still under way.
          final next = repository.watchCatalog().toList();
          fetch.complete(withdrawn);
          await next;

          expect((await repository.storedCatalog())?.revision, 4);
          verify(() => client.fetchCatalog()).called(1);
        },
      );
    });

    group('newCatalogs', () {
      test('reports each new catalog, whoever asked for it, but none that is '
          'not accepted', () async {
        await storeCatalog(signedCatalog(revision: 3), ttl: Duration.zero);
        final repository = createRepository();
        final reported = <int>[];
        final subscription = repository.newCatalogs.listen(
          (catalog) => reported.add(catalog.revision),
        );
        addTearDown(subscription.cancel);

        publish(signedCatalog(revision: 2));
        await repository.currentCatalog();
        publish(signedCatalog(revision: 4));
        await repository.currentCatalog();
        await pumpEventQueue();

        expect(reported, [4]);
      });
    });

    group('storedCatalog', () {
      test('still blocks a look when the catalog could not be '
          'stored', () async {
        // Neither place takes it: a file is where the folder should be, and
        // the cache is empty again.
        File(p.join(tables.path, 'looks')).writeAsStringSync('not a dir');
        publish(
          signedCatalog(revision: 4, effects: [effectJson(state: 'blocked')]),
        );
        final repository = createRepository();
        expect(repository.newestCatalog, isNull);
        await repository.watchCatalog().toList();
        await CacheSync.init(dao: FakeCacheDao());

        const sunset = {'divine.remoteLook.sunset'};
        expect((await repository.storedCatalog())?.blockedLooks, sunset);
        expect(repository.newestCatalog?.blockedLooks, sunset);
      });

      test('reads the catalog from its file when the cache cannot be '
          'opened', () async {
        publish(signedCatalog(revision: 3));
        await createRepository().watchCatalog().toList();
        await CacheSync.init(dao: _BrokenCacheDao());

        expect((await createRepository().storedCatalog())?.revision, 3);
      });

      test('is none when neither the cache nor the file can be read', () async {
        await CacheSync.init(dao: _BrokenCacheDao());
        final repository = EffectCatalogRepository(
          client: client,
          trustedKeys: {trustedKey},
          tablesDirectory: () async =>
              throw const FileSystemException('no access'),
          platform: 'android',
        );

        expect(await repository.storedCatalog(), isNull);
      });

      test('deletes a file that is damaged', () async {
        final file = File(p.join(tables.path, 'looks', 'catalog.json'))
          ..createSync(recursive: true)
          ..writeAsBytesSync([0xff, 0xfe, 0x00]);

        expect(await createRepository().storedCatalog(), isNull);
        expect(file.existsSync(), isFalse);
      });

      test('drops one signed with a key the app no longer trusts', () async {
        await storeCatalog(signedCatalog(privateKey: otherPrivateKey));

        expect(await createRepository().storedCatalog(), isNull);
        expect(await cache.readEntry(EffectCatalogRepository.cacheKey), isNull);
      });

      test('keeps the accepted catalog and revision floor when the cache is '
          'cleared', () async {
        publish(
          signedCatalog(
            revision: 3,
            effects: [
              effectJson(id: 'divine.remoteLook.withdrawn', state: 'blocked'),
            ],
          ),
        );
        await createRepository().watchCatalog().toList();

        // Simulate "Clear cache" wiping cache_sync.db while keeping the looks
        // folder intact.
        cache = FakeCacheDao();
        await CacheSync.init(dao: cache);

        final repository = createRepository();
        final stored = await repository.storedCatalog();
        expect(stored?.revision, 3);
        expect(stored?.blockedLooks, {'divine.remoteLook.withdrawn'});

        publish(signedCatalog(revision: 2));
        await expectLater(
          repository.watchCatalog(),
          emitsError(
            isA<EffectCatalogRejectedException>().having(
              (error) => error.reason,
              'reason',
              EffectCatalogRejection.olderRevision,
            ),
          ),
        );
      });

      test('drops a durable catalog signed with a key the app no longer '
          'trusts', () async {
        publish(signedCatalog(revision: 3));
        await createRepository().watchCatalog().toList();

        cache = FakeCacheDao();
        await CacheSync.init(dao: cache);

        final untrustedRepo = createRepository(trustedKeys: {'3' * 64});
        expect(await untrustedRepo.storedCatalog(), isNull);
        expect(
          File(p.join(tables.path, 'looks', 'catalog.json')).existsSync(),
          isFalse,
        );
      });

      test(
        'prefers the higher revision between cache and durable file',
        () async {
          publish(
            signedCatalog(
              revision: 4,
              effects: [
                effectJson(id: 'divine.remoteLook.withdrawn', state: 'blocked'),
              ],
            ),
          );
          await createRepository().watchCatalog().toList();

          // Stale cache entry (rev 3) beside a newer catalog.json (rev 4).
          await storeCatalog(signedCatalog(revision: 3));
          final fromDurable = await createRepository().storedCatalog();
          expect(fromDurable?.revision, 4);
          expect(fromDurable?.blockedLooks, {'divine.remoteLook.withdrawn'});

          // Newer cache entry (rev 5) beside an older catalog.json (rev 4).
          await storeCatalog(signedCatalog(revision: 5));
          final fromCache = await createRepository().storedCatalog();
          expect(fromCache?.revision, 5);
        },
      );

      test(
        'still emits an accepted catalog when writing catalog.json fails',
        () async {
          // A regular file where the looks folder would be created, so writing
          // catalog.json fails with a FileSystemException.
          File(p.join(tables.path, 'looks')).writeAsStringSync('not a dir');
          publish(
            signedCatalog(
              revision: 4,
              effects: [
                effectJson(id: 'divine.remoteLook.withdrawn', state: 'blocked'),
              ],
            ),
          );

          final repository = createRepository();
          final catalogs = await repository.watchCatalog().toList();
          expect(catalogs.map((c) => c.revision), [4]);
          expect(catalogs.single.blockedLooks, {'divine.remoteLook.withdrawn'});
        },
      );

      test('shares a catalog fetch that is already under way', () async {
        final fetch = Completer<String>();
        when(() => client.fetchCatalog()).thenAnswer((_) => fetch.future);
        final repository = createRepository();

        final results = Future.wait([
          repository.watchCatalog().toList(),
          repository.watchCatalog().toList(),
        ]);
        fetch.complete(signedCatalog(revision: 3));

        final both = await results;
        expect(both[0].map((c) => c.revision), [3]);
        expect(both[1].map((c) => c.revision), [3]);
        verify(() => client.fetchCatalog()).called(1);
      });
    });

    group('keepTable', () {
      final table = pngBytes();
      final hash = hashOf(table);

      void serve(String hash, List<int> bytes) => when(
        () => client.fetchTable(hash),
      ).thenAnswer((_) async => Uint8List.fromList(bytes));

      test('downloads a table once and keeps it', () async {
        serve(hash, table);
        final repository = createRepository();
        expect(await repository.storedTable(hash), isNull);

        final path = await repository.keepTable(hash);

        expect(File(path).readAsBytesSync(), table);
        expect(p.basename(path), '$hash.png');
        expect(await createRepository().keepTable(hash), path);
        expect(await repository.storedTable(hash), path);
        verify(() => client.fetchTable(hash)).called(1);
      });

      test('shares a download that is under way', () async {
        final download = Completer<Uint8List>();
        when(
          () => client.fetchTable(hash),
        ).thenAnswer((_) => download.future);
        final repository = createRepository();

        final kept = Future.wait([
          repository.keepTable(hash),
          repository.keepTable(hash),
        ]);
        download.complete(table);

        expect((await kept).toSet(), hasLength(1));
        verify(() => client.fetchTable(hash)).called(1);
      });

      test('tries again after a failed download', () async {
        when(
          () => client.fetchTable(hash),
        ).thenThrow(const EffectCatalogDownloadException('no network'));
        final repository = createRepository();
        await expectLater(
          repository.keepTable(hash),
          throwsA(isA<EffectCatalogDownloadException>()),
        );

        serve(hash, table);

        expect(File(await repository.keepTable(hash)).existsSync(), isTrue);
      });

      test('keeps nothing that is not the table the hash names', () async {
        final other = pngBytes(width: 512, height: 512);
        final page = List.filled(100, 0x3c);
        for (final (hash, bytes) in [
          (hash, other),
          // A table of the right size, but another one than the catalog
          // names: only its hash tells them apart.
          (hash, [...table, 0]),
          (hashOf(other), other),
          (hashOf(page), page),
          (hashOf(const []), const <int>[]),
        ]) {
          serve(hash, bytes);
          final repository = createRepository();

          await expectLater(
            repository.keepTable(hash),
            throwsA(
              isA<LookTableRejectedException>().having(
                (error) => error.toString(),
                'text',
                contains(hash),
              ),
            ),
          );
          expect(await repository.storedTable(hash), isNull);
        }
      });

      test('downloads no table while the build trusts no key', () async {
        final repository = createRepository(trustedKeys: const {});

        await expectLater(
          repository.keepTable(hash),
          throwsA(isA<EffectCatalogDownloadException>()),
        );
        verifyNever(() => client.fetchTable(any()));
      });

      test('never makes a path of anything but a hash', () async {
        final repository = createRepository();

        await expectLater(
          repository.keepTable('../../secret'),
          throwsA(isA<LookTableRejectedException>()),
        );
        expect(await repository.storedTable('../../secret'), isNull);
        verifyNever(() => client.fetchTable(any()));
      });
    });

    group('keepFile', () {
      final shader = Uint8List.fromList('vec3 effect(vec2 p) {}'.codeUnits);
      final hash = hashOf(shader);

      void serve(CatalogFile file, String hash, List<int> bytes) => when(
        () => client.fetchFile(file, hash),
      ).thenAnswer((_) async => Uint8List.fromList(bytes));

      test('downloads a file once and keeps it', () async {
        for (final file in CatalogFile.values) {
          serve(file, hash, shader);
          final repository = createRepository();
          expect(await repository.storedFile(file, hash), isNull);

          final path = await repository.keepFile(file, hash);

          expect(File(path).readAsBytesSync(), shader);
          expect(p.basename(path), '$hash.${file.extension}');
          expect(await createRepository().keepFile(file, hash), path);
          verify(() => client.fetchFile(file, hash)).called(1);
        }
      });

      test('keeps nothing that is not the file the hash names', () async {
        final binary = [0xcf, 0xfa, 0, 0];
        for (final (file, hash, bytes) in [
          (CatalogFile.glsl, hash, [...shader, 0x20]),
          (CatalogFile.metal, hashOf(binary), binary),
          (CatalogFile.metal, hashOf(const []), const <int>[]),
        ]) {
          serve(file, hash, bytes);
          final repository = createRepository();

          await expectLater(
            repository.keepFile(file, hash),
            throwsA(
              isA<CatalogFileRejectedException>().having(
                (error) => error.toString(),
                'text',
                contains(hash),
              ),
            ),
          );
          expect(await repository.storedFile(file, hash), isNull);
        }
      });

      test('never makes a path of anything but a hash', () async {
        final repository = createRepository();

        await expectLater(
          repository.keepFile(CatalogFile.glsl, '../../secret'),
          throwsA(isA<CatalogFileRejectedException>()),
        );
        expect(
          await repository.storedFile(CatalogFile.glsl, '../../secret'),
          isNull,
        );
      });
    });
  });

  group(EffectCatalogRejectedException, () {
    test('says why in its text', () {
      expect(
        const EffectCatalogRejectedException(
          EffectCatalogRejection.untrustedKey,
        ).toString(),
        contains('untrustedKey'),
      );
    });
  });
}
