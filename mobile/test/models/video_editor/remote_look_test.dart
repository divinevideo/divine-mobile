import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

void main() {
  const sunsetId = 'divine.remoteLook.sunset';
  final hash = 'a' * 64;
  final look = RemoteLook(version: 3, tableHash: hash);
  final sunset = EditorVideoEffect.of(
    id: 'sunset-1',
    type: const EditorEffectType.custom(sunsetId),
    intensity: 0.6,
    startTime: const Duration(seconds: 1),
    endTime: const Duration(seconds: 4),
    remoteLook: look,
  );

  group('a remote look on the timeline', () {
    test('survives toMap and fromMap with its version and its table, but no '
        'path', () {
      final read = EditorVideoEffect.fromMap(sunset.toMap(), fallbackId: 'x');

      expect(read, sunset);
      expect(read.remoteLook, look);
      expect(read.custom!.params, {
        RemoteLook.versionParam: 3,
        RemoteLook.tableHashParam: hash,
        EditorVideoEffect.intensityParam: 0.6,
      });
    });

    for (final (name, params) in [
      ('without a table', {RemoteLook.versionParam: 3}),
      (
        'whose table is a path',
        {
          RemoteLook.versionParam: 3,
          RemoteLook.tableHashParam: '../../secret',
        },
      ),
    ]) {
      test('cannot be read $name', () {
        final map = {
          EditorVideoEffect.idKey: 'a',
          EditorVideoEffect.customKey: CustomVideoEffect(
            id: sunsetId,
            params: params,
          ).toMap(),
        };

        expect(
          () => EditorVideoEffect.fromMap(map, fallbackId: 'x'),
          throwsArgumentError,
        );
      });
    }

    test('cannot be read under the id the renderers draw looks with, which '
        'reads a table from any path', () {
      final map = {
        EditorVideoEffect.idKey: 'a',
        EditorVideoEffect.customKey: const CustomVideoEffect(
          id: lookTableRendererId,
          params: {lookTablePathParam: '/elsewhere.png'},
        ).toMap(),
      };

      expect(
        () => EditorVideoEffect.fromMap(map, fallbackId: 'x'),
        throwsArgumentError,
      );
    });

    test('grades the finished picture, after the other effects', () {
      const echo = CustomVideoEffect(id: echoVideoEffectId);
      const snow = CustomVideoEffect(id: snowVideoEffectId);

      expect(
        customVideoEffectsInRenderOrder([sunset.custom!, snow, echo]),
        [echo, snow, sunset.custom],
      );
    });

    test('fades but does not follow the sound', () {
      final type = sunset.type;

      expect(type.canFade, isTrue);
      expect(type.canFollowSound, isFalse);
      expect(
        EditorVideoEffect.of(
          id: 'a',
          type: type,
          intensity: 1,
          soundBand: .values.first,
          remoteLook: look,
        ).custom!.params,
        isNot(contains(EditorVideoEffect.soundBandParam)),
      );
    });
  });

  group('withLookTables', () {
    test('hands a look to the native renderer with the path of its table, in '
        'place, and leaves the other effects alone', () {
      const snow = CustomVideoEffect(id: snowVideoEffectId);

      final drawn = withLookTables(
        [snow, sunset.custom!],
        tablePaths: {hash: '/looks/a.png'},
      );

      expect(drawn, [
        snow,
        CustomVideoEffect(
          id: 'divine.lookTable',
          params: {
            ...sunset.custom!.params,
            'tablePath': '/looks/a.png',
          },
          startTime: const Duration(seconds: 1),
          endTime: const Duration(seconds: 4),
        ),
      ]);
    });

    test('reads a table only from the path its hash names, never from one '
        'the effect carries', () {
      final carried = CustomVideoEffect(
        id: sunsetId,
        params: {...sunset.custom!.params, 'tablePath': '/elsewhere.png'},
      );

      final drawn = withLookTables(
        [carried],
        tablePaths: {hash: '/looks/a.png'},
      );

      expect(drawn.single.params['tablePath'], '/looks/a.png');
    });

    test('leaves out a look whose table is not here, or that is blocked', () {
      expect(withLookTables([sunset.custom!], tablePaths: const {}), isEmpty);
      expect(
        withLookTables(
          [sunset.custom!],
          tablePaths: {hash: '/looks/a.png'},
          blocked: {sunsetId},
        ),
        isEmpty,
      );
    });
  });
}
