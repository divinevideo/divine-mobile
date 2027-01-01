import 'dart:io';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/services/video_editor/look_tables.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:openvine/services/video_editor/video_render_failures.dart';
import 'package:openvine/utils/effect_catalog.dart';
import 'package:pro_image_editor/pro_image_editor.dart' show CompleteParameters;
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/fake_effect_catalog.dart';

/// A catalog whose downloads find the disk full.
class _FullDiskEffectCatalog extends FakeEffectCatalog {
  @override
  Future<String> keepTable(String tableHash) async =>
      throw const FileSystemException(
        'writeFrom failed',
        '/looks/a.png.part',
        OSError('No space left on device', 28),
      );
}

void main() {
  const sunsetId = 'divine.remoteLook.sunset';
  const duneId = 'divine.remoteLook.dune';
  final sunsetHash = 'a' * 64;
  final duneHash = 'b' * 64;

  EditorVideoEffect look(String id, String tableHash) => EditorVideoEffect.of(
    id: id,
    type: EditorEffectType.custom(id),
    intensity: 1,
    remoteLook: RemoteLook(version: 1, tableHash: tableHash),
  );
  final sunset = look(sunsetId, sunsetHash);
  final dune = look(duneId, duneHash);
  const snow = CustomVideoEffect(id: snowVideoEffectId);

  final honeycomb = shaderEffect();
  final shader = honeycomb.type.remoteShader!;

  setUp(() => debugShaderCheck = FakeShaderCheck());

  tearDown(() {
    debugEffectCatalog = null;
    debugShaderCheck = null;
  });

  group('prepareLooksForRender', () {
    test('leaves out a look that was blocked since the last catalog', () async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(revision: 1, looks: [catalogLook()]),
        published: EffectCatalog(
          revision: 2,
          looks: [catalogLook(state: CatalogEntryState.blocked)],
        ),
        tables: {sunsetHash: '/looks/a.png', duneHash: '/looks/b.png'},
      );
      debugEffectCatalog = catalog;

      final drawn = await prepareLooksForRender(
        CompleteParameters.fromMap(const {}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: [
              sunset.toMap(),
              dune.toMap(),
            ],
          },
        ),
        RenderCancellationRegistry.start('render'),
      );

      expect(loadedEffectsOf(drawn).map((effect) => effect.id), [duneId]);
      expect(await withLoadedLooks([snow, sunset.custom!]), [snow]);
      expect(catalog.requestedTables, [duneHash]);
    });

    test('leaves out a shader effect whose text is blocked under another '
        'id', () async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(
          revision: 1,
          looks: const [],
          shaders: [
            catalogShader(
              id: 'divine.remoteShader.copy',
              state: CatalogEntryState.blocked,
            ),
          ],
        ),
        tables: {duneHash: '/looks/b.png'},
        files: {shader.textHash: '/looks/honeycomb'},
      );
      debugEffectCatalog = catalog;
      final parameters = CompleteParameters.fromMap(const {}).copyWith(
        meta: {
          VideoEditorConstants.effectsStateHistoryKey: [
            honeycomb.toMap(),
            dune.toMap(),
          ],
        },
      );

      final drawn = await prepareLooksForRender(
        parameters,
        RenderCancellationRegistry.start('render'),
      );

      expect(withdrawnEffectsOf(parameters), {honeycombId});
      expect(loadedEffectsOf(drawn).map((effect) => effect.id), [duneId]);
      expect(catalog.requestedFiles, isEmpty);
    });
  });

  group('withLoadedLooks', () {
    test(
      'downloads the tables and hands their paths to the renderer',
      () async {
        debugEffectCatalog = FakeEffectCatalog(
          tables: {sunsetHash: '/looks/a.png', duneHash: '/looks/b.png'},
        );

        final drawn = await withLoadedLooks([
          snow,
          sunset.custom!,
          dune.custom!,
        ]);

        expect(drawn.map((effect) => effect.id), [
          snowVideoEffectId,
          lookTableRendererId,
          lookTableRendererId,
        ]);
        expect(drawn.map((effect) => effect.params[lookTablePathParam]), [
          null,
          '/looks/a.png',
          '/looks/b.png',
        ]);
      },
    );

    test('names every table that did not download', () async {
      debugEffectCatalog = FakeEffectCatalog();

      await expectLater(
        withLoadedLooks([sunset.custom!, dune.custom!]),
        throwsA(
          isA<LooksUnavailableException>().having(
            (error) => error.tableHashes,
            'tableHashes',
            {sunsetHash, duneHash},
          ),
        ),
      );
    });

    test('blames a full disk rather than the look', () async {
      debugEffectCatalog = _FullDiskEffectCatalog();

      await expectLater(
        withLoadedLooks([sunset.custom!]),
        throwsA(
          isA<VideoRenderFailedException>().having(
            (error) => error.reason,
            'reason',
            VideoRenderFailureReason.insufficientStorage,
          ),
        ),
      );
    });

    test('neither downloads nor draws a blocked look', () async {
      final catalog = FakeEffectCatalog(
        stored: EffectCatalog(
          revision: 1,
          looks: [catalogLook(state: CatalogEntryState.blocked)],
        ),
      );
      debugEffectCatalog = catalog;

      expect(await withLoadedLooks([snow, sunset.custom!]), [snow]);
      expect(catalog.requestedTables, isEmpty);
    });

    test(
      'honors an explicit blocked set instead of re-reading the catalog',
      () async {
        final catalog = FakeEffectCatalog(
          stored: EffectCatalog(
            revision: 2,
            looks: [catalogLook(state: CatalogEntryState.blocked)],
          ),
          tables: {sunsetHash: '/looks/a.png'},
        );
        debugEffectCatalog = catalog;

        final drawn = await withLoadedLooks(
          [snow, sunset.custom!],
          blocked: const {},
        );

        expect(drawn.map((effect) => effect.id), [
          snowVideoEffectId,
          lookTableRendererId,
        ]);
        expect(drawn.last.params[lookTablePathParam], '/looks/a.png');
      },
    );

    test('hands the renderer the text of a shader effect, in its place among '
        'the others', () async {
      final catalog = FakeEffectCatalog(
        tables: {sunsetHash: '/looks/a.png'},
        files: {shader.textHash: '/looks/honeycomb'},
      );
      debugEffectCatalog = catalog;

      final drawn = await withLoadedLooks([
        honeycomb.custom!,
        snow,
        sunset.custom!,
      ]);

      expect(drawn.map((effect) => effect.id), [
        shaderFileRendererId,
        snowVideoEffectId,
        lookTableRendererId,
      ]);
      expect(drawn.first.params[shaderPathParam], '/looks/honeycomb');
      expect(catalog.requestedFiles, [(platformShaderFile, shader.textHash)]);
    });

    test('names a shader text that did not download', () async {
      debugEffectCatalog = FakeEffectCatalog();

      await expectLater(
        withLoadedLooks([honeycomb.custom!]),
        throwsA(
          isA<LooksUnavailableException>().having(
            (error) => error.tableHashes,
            'tableHashes',
            {shader.textHash},
          ),
        ),
      );
    });

    test('goes on without a shader effect this device cannot draw', () async {
      debugEffectCatalog = FakeEffectCatalog(
        files: {shader.textHash: '/looks/honeycomb'},
      );
      debugShaderCheck = FakeShaderCheck(unusable: {shader});
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);

      expect(await withLoadedLooks([snow, honeycomb.custom!]), [snow]);
      expect(
        LogCaptureService().getRecentLogs().map((entry) => entry.message),
        contains(contains(shader.textHash)),
      );
    });

    test('names a shader effect that could not be tried out, rather than leave '
        'it out', () async {
      debugEffectCatalog = FakeEffectCatalog(
        files: {shader.textHash: '/looks/honeycomb'},
      );
      debugShaderCheck = FakeShaderCheck(error: Exception('no GPU'));

      await expectLater(
        withLoadedLooks([snow, honeycomb.custom!]),
        throwsA(
          isA<LooksUnavailableException>().having(
            (error) => error.tableHashes,
            'tableHashes',
            {shader.textHash},
          ),
        ),
      );
    });

    test('draws none that names a file itself', () async {
      final foreign = shaderFileEffect(
        shader,
        honeycomb.custom!,
        path: '/other',
      );

      expect(await withLoadedLooks([foreign, snow]), [snow]);
    });

    test('neither downloads nor draws a shader effect where they are switched '
        'off', () async {
      final catalog = FakeEffectCatalog(
        stored: const EffectCatalog(
          revision: 1,
          looks: [],
          areShadersOff: true,
        ),
      );
      debugEffectCatalog = catalog;

      expect(await withLoadedLooks([snow, honeycomb.custom!]), [snow]);
      expect(catalog.requestedFiles, isEmpty);
    });
  });

  group('withoutLooks', () {
    CompleteParameters parametersWith(List<Map<String, dynamic>> effects) =>
        CompleteParameters.fromMap(const {}).copyWith(
          meta: {
            VideoEditorConstants.effectsStateHistoryKey: effects,
            'other': 1,
          },
        );

    test('takes out the looks with those tables and nothing else', () {
      const unknown = {
        'id': 'later',
        'custom': {'id': 'divine.fromANewerBuild'},
      };
      final parameters = parametersWith([
        sunset.toMap(),
        unknown,
        dune.toMap(),
      ]);

      final left = withoutLooks(parameters, {sunsetHash})!;

      expect(left.meta, {
        VideoEditorConstants.effectsStateHistoryKey: [unknown, dune.toMap()],
        'other': 1,
      });
    });

    test('takes out the shader effects with those texts', () {
      final parameters = parametersWith([honeycomb.toMap(), dune.toMap()]);

      final left = withoutLooks(parameters, {shader.textHash})!;

      expect(left.meta[VideoEditorConstants.effectsStateHistoryKey], [
        dune.toMap(),
      ]);
    });
  });

  group('renderWithLookFallback', () {
    final parameters = CompleteParameters.fromMap(const {}).copyWith(
      meta: {
        VideoEditorConstants.effectsStateHistoryKey: [sunset.toMap()],
      },
    );

    /// Renders with [choices] made one after the other; every render of the
    /// look fails. Returns how many effects each render was given.
    Future<List<int>> render(List<LooksMissingChoice?> choices) async {
      final given = <int>[];
      final left = [...choices];
      await renderWithLookFallback<void>(
        parameters: parameters,
        render: (parameters) async {
          final effects =
              parameters!.meta[VideoEditorConstants.effectsStateHistoryKey]
                  as List;
          given.add(effects.length);
          if (effects.isNotEmpty) {
            throw LooksUnavailableException({sunsetHash});
          }
        },
        choose: () async => left.removeAt(0),
      );
      return given;
    }

    test('renders again with the look, and then without it', () async {
      expect(
        await render([LooksMissingChoice.retry, LooksMissingChoice.leaveOut]),
        [1, 1, 0],
      );
    });

    test('keeps the failure when the question is dismissed', () async {
      await expectLater(
        render([null]),
        throwsA(isA<LooksUnavailableException>()),
      );
    });
  });
}
