import 'package:bloc_test/bloc_test.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/effect_catalog/effect_catalog_cubit.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';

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
          shaderCheck: FakeShaderCheck(),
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
        build: () => EffectCatalogCubit(
          repository: catalog,
          shaderCheck: FakeShaderCheck(),
        ),
        act: (_) => catalog.currentCatalog(),
        expect: () => [EffectCatalogState(catalog: published)],
      );
    });

    group('refresh', () {
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'shows the catalog on the device and then the new one',
        build: () => EffectCatalogCubit(
          shaderCheck: FakeShaderCheck(),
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
            shaderCheck: FakeShaderCheck(),
            repository: _FailingEffectCatalog(error, stored: stored),
          ),
          act: (cubit) => cubit.refresh(),
          expect: () => [EffectCatalogState(catalog: stored)],
        );
      }

      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'never goes back to an older catalog than the one it shows',
        build: () => EffectCatalogCubit(
          shaderCheck: FakeShaderCheck(),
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
          shaderCheck: FakeShaderCheck(),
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
        build: () => EffectCatalogCubit(
          repository: offline,
          shaderCheck: FakeShaderCheck(),
        ),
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

    group('shader effects', () {
      final effect = catalogShader();
      final shader = RemoteShader.of(effect.spec)!;
      final next = catalogShader(
        id: 'divine.remoteShader.next',
        spec: shaderSpec(glslHash: 'f' * 64),
      );
      const path = '/looks/honeycomb.glsl';

      EffectCatalogCubit cubitWith({
        Map<String, String> files = const {},
        List<CatalogShader> shaders = const [],
        FakeShaderCheck? check,
      }) => EffectCatalogCubit(
        repository: FakeEffectCatalog(
          stored: EffectCatalog(
            revision: 1,
            looks: const [],
            shaders: shaders,
          ),
          files: files,
        ),
        shaderCheck: check ?? FakeShaderCheck(),
      );

      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'keepShader says where the text is of one this device can draw',
        build: () => cubitWith(files: {shader.textHash: path}),
        act: (cubit) => cubit.keepShader(shader),
        expect: () => [
          EffectCatalogState(shaderPaths: {shader: path}),
        ],
      );

      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'keepShader says which one this device cannot draw, and does not ask '
        'again',
        build: () => cubitWith(
          files: {shader.textHash: path},
          check: FakeShaderCheck(unusable: {shader}),
        ),
        act: (cubit) async {
          await cubit.keepShader(shader);
          await cubit.keepShader(shader);
        },
        expect: () => [
          EffectCatalogState(unusableShaders: {shader}),
        ],
      );

      final untried = FakeShaderCheck();
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'keepShader says which text did not download, without trying it out',
        build: () => cubitWith(check: untried),
        act: (cubit) => cubit.keepShader(shader),
        expect: () => [
          EffectCatalogState(failedTables: {shader.textHash}),
        ],
        errors: () => [isA<EffectCatalogDownloadException>()],
        verify: (_) => expect(untried.checked, isEmpty),
      );

      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'prepareShaders leaves only the ones this device can draw to be '
        'offered, whatever became of the others',
        build: () => cubitWith(
          files: {shader.textHash: path, next.spec.glslHash: '/looks/f.glsl'},
          shaders: [
            catalogShader(
              id: 'divine.remoteShader.offline',
              spec: shaderSpec(glslHash: '9' * 64),
            ),
            catalogShader(
              id: 'divine.remoteShader.fromTheFuture',
              spec: shaderSpec(category: 'fromTheFuture'),
            ),
            catalogShader(
              id: 'divine.remoteShader.retired',
              state: CatalogEntryState.retired,
            ),
            next,
            effect,
          ],
          check: FakeShaderCheck(unusable: {RemoteShader.of(next.spec)!}),
        ),
        setUp: () =>
            debugDefaultTargetPlatformOverride = TargetPlatform.android,
        tearDown: () => debugDefaultTargetPlatformOverride = null,
        act: (cubit) async {
          await cubit.loadStored();
          expect(cubit.state.offeredShaders, isEmpty);
          await cubit.prepareShaders();
        },
        errors: () => [isA<EffectCatalogDownloadException>()],
        verify: (cubit) {
          expect(cubit.state.offeredShaders, [
            EditorEffectType.shader(honeycombId, shader),
          ]);
          expect(cubit.state.offeredShaders.single.remoteShader, shader);
        },
      );

      late EffectCatalogCubit withdrawing;
      final tryingFirst = FakeShaderCheck(onTry: () => withdrawing.refresh());
      test('prepareShaders tries none a newer catalog withdrew '
          'meanwhile', () async {
        withdrawing = EffectCatalogCubit(
          repository: FakeEffectCatalog(
            stored: EffectCatalog(
              revision: 1,
              looks: const [],
              shaders: [effect, next],
            ),
            published: const EffectCatalog(
              revision: 2,
              looks: [],
              areShadersOff: true,
            ),
            files: {
              shader.textHash: path,
              RemoteShader.of(next.spec)!.textHash: '/looks/f.glsl',
            },
          ),
          shaderCheck: tryingFirst,
        );
        addTearDown(withdrawing.close);
        await withdrawing.loadStored();

        await withdrawing.prepareShaders();

        expect(withdrawing.state.catalog!.revision, 2);
        expect(tryingFirst.checked, [shader]);
      });

      final busy = FakeShaderCheck(error: Exception('no GPU'));
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'keepShader neither offers nor gives up one that could not be tried '
        'out, and tries it again',
        build: () => cubitWith(files: {shader.textHash: path}, check: busy),
        act: (cubit) async {
          await cubit.keepShader(shader);
          busy.error = null;
          await cubit.keepShader(shader);
        },
        expect: () => [
          EffectCatalogState(failedTables: {shader.textHash}),
          const EffectCatalogState(),
          EffectCatalogState(shaderPaths: {shader: path}),
        ],
        errors: () => [isA<Exception>()],
        verify: (_) => expect(busy.checked, [shader, shader]),
      );

      const picture = '/clips/first.jpg';
      final tile = Uint8List.fromList([1, 2, 3]);
      final drawing = FakeShaderCheck(tile: tile);
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'drawTile shows an effect on a picture, drawn once',
        build: () => cubitWith(files: {shader.textHash: path}, check: drawing),
        act: (cubit) async {
          await cubit.drawTile(shader, picturePath: picture);
          await cubit.drawTile(shader, picturePath: picture);
        },
        skip: 1,
        expect: () => [
          EffectCatalogState(
            shaderPaths: {shader: path},
            shaderTiles: {(shader, picture): tile},
          ),
        ],
        verify: (_) => expect(drawing.drawn, [(shader, path, picture)]),
      );

      final incapable = FakeShaderCheck(unusable: {shader}, tile: tile);
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'drawTile draws nothing this device cannot draw',
        build: () =>
            cubitWith(files: {shader.textHash: path}, check: incapable),
        act: (cubit) => cubit.drawTile(shader, picturePath: picture),
        expect: () => [
          EffectCatalogState(unusableShaders: {shader}),
        ],
        verify: (_) => expect(incapable.drawn, isEmpty),
      );

      final failing = FakeShaderCheck();
      blocTest<EffectCatalogCubit, EffectCatalogState>(
        'drawTile tries one that was not drawn again the next time',
        build: () => cubitWith(files: {shader.textHash: path}, check: failing),
        act: (cubit) async {
          await cubit.drawTile(shader, picturePath: picture);
          failing.tile = tile;
          await cubit.drawTile(shader, picturePath: picture);
        },
        verify: (cubit) {
          expect(failing.drawn, hasLength(2));
          expect(cubit.state.shaderTiles, {(shader, picture): tile});
        },
      );
    });
  });
}
