import 'package:bloc_test/bloc_test.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';

import '../../../helpers/fake_effect_catalog.dart';

/// A catalog whose refresh shows the stored one and then fails.
class _FailingEffectCatalog extends FakeEffectCatalog {
  _FailingEffectCatalog(this.error, {super.stored});

  final Exception error;

  @override
  Stream<EffectCatalog> watchCatalog() async* {
    yield stored!;
    throw error;
  }
}

/// A device whose cache still holds an older catalog than the one it
/// accepted last, as after a cache write that failed, and that is offline.
class _OlderCacheEffectCatalog extends FakeEffectCatalog {
  _OlderCacheEffectCatalog({required this.cached, super.stored});

  final EffectCatalog cached;

  @override
  Stream<EffectCatalog> watchCatalog() async* {
    yield cached;
    throw const EffectCatalogDownloadException('offline');
  }
}

void main() {
  group(EffectCatalogCubit, () {
    final stored = EffectCatalog(revision: 1, looks: [catalogLook()]);
    final published = EffectCatalog(
      revision: 2,
      looks: [
        catalogLook(),
        catalogLook(id: 'divine.remoteLook.dune'),
      ],
    );
    final hash = 'a' * 64;

    group('loadStored', () {
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'shows the catalog on the device',
        build: () => EffectCatalogCubit(
          repository: FakeEffectCatalog(stored: stored, published: published),
        ),
        act: (cubit) => cubit.loadStored(),
        expect: () => [EffectCatalogState(catalog: stored)],
      );
    });

    group('while the editor is open', () {
      final catalog = FakeEffectCatalog(stored: stored, published: published);
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'shows the catalog an export brought',
        build: () => EffectCatalogCubit(repository: catalog),
        act: (_) => catalog.currentCatalog(),
        expect: () => [EffectCatalogState(catalog: published)],
      );
    });

    group('refresh', () {
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'shows the catalog on the device and then the new one',
        build: () => EffectCatalogCubit(
          repository: FakeEffectCatalog(stored: stored, published: published),
        ),
        act: (cubit) => cubit.refresh(),
        expect: () => [
          EffectCatalogState(catalog: stored),
          EffectCatalogState(catalog: published),
        ],
      );

      for (final error in <Exception>[
        const EffectCatalogDownloadException('offline'),
        const EffectCatalogRejectedException(.invalidSignature),
      ]) {
        blocTest<EffectCatalogCubit, EffectCatalogState>(
          'keeps the catalog on the device after $error',
          build: () => EffectCatalogCubit(
            repository: _FailingEffectCatalog(error, stored: stored),
          ),
          act: (cubit) => cubit.refresh(),
          expect: () => [EffectCatalogState(catalog: stored)],
        );
      }

      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'never goes back to an older catalog than the one it shows',
        build: () => EffectCatalogCubit(
          repository: _OlderCacheEffectCatalog(
            cached: stored,
            stored: published,
          ),
        ),
        act: (cubit) async {
          await cubit.loadStored();
          await cubit.refresh();
        },
        expect: () => [EffectCatalogState(catalog: published)],
      );
    });

    group('keepTable', () {
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'says where a table is once it is here',
        build: () => EffectCatalogCubit(
          repository: FakeEffectCatalog(tables: {hash: '/looks/a.png'}),
        ),
        act: (cubit) => cubit.keepTable(hash),
        expect: () => [
          EffectCatalogState(tablePaths: {hash: '/looks/a.png'}),
        ],
      );

      final offline = FakeEffectCatalog();
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'shows each failure anew, and the table once it downloads after all',
        build: () => EffectCatalogCubit(repository: offline),
        act: (cubit) async {
          await cubit.keepTable(hash);
          await cubit.keepTable(hash);
          offline.tables[hash] = '/looks/a.png';
          await cubit.keepTable(hash);
        },
        expect: () => [
          EffectCatalogState(failedTables: {hash}),
          const EffectCatalogState(),
          EffectCatalogState(failedTables: {hash}),
          const EffectCatalogState(),
          EffectCatalogState(tablePaths: {hash: '/looks/a.png'}),
        ],
        errors: () => [
          isA<EffectCatalogDownloadException>(),
          isA<EffectCatalogDownloadException>(),
        ],
      );
    });
  });
}
