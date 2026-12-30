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

void main() {
  group(EffectCatalogRepository, () {
    late _MockEffectCatalogClient client;
    late FakeCacheDao cache;
    late Directory tables;

    EffectCatalogRepository createRepository({Set<String>? trustedKeys}) =>
        EffectCatalogRepository(
          client: client,
          trustedKeys: trustedKeys ?? {trustedKey},
          tablesDirectory: () async => Directory(p.join(tables.path, 'looks')),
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

      test('asks for nothing while the build trusts no key', () async {
        final repository = createRepository(trustedKeys: const {});

        expect(repository.isEnabled, isFalse);
        expect(await repository.watchCatalog().toList(), isEmpty);
        expect(await repository.storedCatalog(), isNull);
        verifyNever(() => client.fetchCatalog());
      });
    });

    group('storedCatalog', () {
      test('drops one signed with a key the app no longer trusts', () async {
        await storeCatalog(signedCatalog(privateKey: otherPrivateKey));

        expect(await createRepository().storedCatalog(), isNull);
        expect(await cache.readEntry(EffectCatalogRepository.cacheKey), isNull);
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
