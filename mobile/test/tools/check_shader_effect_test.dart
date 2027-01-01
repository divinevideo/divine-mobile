import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';

import '../../tools/check_shader_effect.dart';

void main() {
  const example = 'tools/shader_effect_check/example';
  final text = File('$example/effect.glsl').readAsStringSync();
  Map<String, dynamic> entry() =>
      jsonDecode(File('$example/effect.json').readAsStringSync())
          as Map<String, dynamic>;

  List<String> problemsOf(Object? json, {String? glslText}) => readEntry(
    json,
    glslText: glslText ?? text,
    metalText: text,
  ).problems;

  group('readEntry', () {
    test('takes the example, which the app can offer as well', () {
      final (:spec, :problems) = readEntry(
        entry(),
        glslText: text,
        metalText: text,
      );

      expect(problems, isEmpty);
      expect(RemoteShader.of(spec!), isNotNull);
    });

    test('says what the app would refuse', () {
      Map<String, dynamic> withSetting(Map<String, Object?> changes) =>
          entry()
            ..['settings'] = [
              {
                'type': 'slider',
                'key': 'size',
                'label': 'size',
                'group': 'look',
                'default': 0.5,
                ...changes,
              },
            ];

      expect(problemsOf(withSetting(const {})), isEmpty);
      for (final (json, problem) in [
        (entry()..['id'] = 'divine.remoteLook.honeycomb', 'id has to be'),
        (entry()..['name'] = {'de': 'Wabe'}, 'English'),
        (entry()..remove('flashes'), 'cannot be read'),
        (entry()..['category'] = 'intro', 'no category intro'),
        (entry()..['category'] = 'fromTheFuture', 'no category'),
        (withSetting({'label': 'fromTheFuture'}), 'no label'),
        (withSetting({'group': null}), 'no group'),
        (withSetting({'unit': 'seconds'}), 'no unit seconds'),
        (withSetting({'key': 'intensity'}), 'cannot be read'),
        (entry()..['version'] = 0, '1 or more'),
        (entry()..['flash'] = true, 'unknown field flash'),
        (withSetting({'maximum': 2}), 'size: unknown field maximum'),
      ]) {
        expect(problemsOf(json), [contains(problem)], reason: problem);
      }
      expect(problemsOf('no object'), [contains('is no object')]);
      expect(problemsOf(entry(), glslText: ''), [contains('0 bytes')]);
      expect(
        problemsOf(entry(), glslText: 'a' * (64 * 1024 + 1)),
        hasLength(1),
      );
    });
  });

  group('readShaderEffect', () {
    late Directory folder;

    setUp(() => folder = Directory.systemTemp.createTempSync('shader-test-'));
    tearDown(() => folder.deleteSync(recursive: true));

    void write(String name, String content) =>
        File('${folder.path}/$name').writeAsStringSync(content);

    test('takes the GLSL text for Metal as well, unless there is one', () {
      write('effect.json', jsonEncode(entry()));
      write('effect.glsl', text);

      final shared = readShaderEffect(folder).effect!;
      expect(shared.metalText, text);
      expect(shared.spec.metalHash, shared.spec.glslHash);

      write('effect.metal', '$text\n');
      final own = readShaderEffect(folder).effect!;
      expect(own.metalText, '$text\n');
      expect(own.spec.metalHash, isNot(own.spec.glslHash));
    });

    test('says what it cannot read', () {
      expect(
        readShaderEffect(folder).problems,
        [endsWith('effect.json is missing')],
      );
      write('effect.json', '{');
      expect(
        readShaderEffect(folder).problems,
        [endsWith('effect.glsl is missing')],
      );
      write('effect.glsl', text);
      expect(readShaderEffect(folder).problems, [contains('is not JSON')]);
    });
  });

  group('enumNames', () {
    test('reads the names the app has', () {
      const settings = 'lib/models/video_editor/effect_setting.dart';

      expect(
        enumNames(
          'lib/models/video_editor/editor_video_effect.dart',
          'EditorEffectCategory',
        ),
        EditorEffectCategory.values.asNameMap().keys.toSet(),
      );
      expect(
        enumNames(settings, 'EffectSettingLabel'),
        EffectSettingLabel.values.asNameMap().keys.toSet(),
      );
      expect(
        enumNames(settings, 'EffectSettingGroup'),
        EffectSettingGroup.values.asNameMap().keys.toSet(),
      );
      expect(
        enumNames(settings, 'EffectSliderUnit'),
        EffectSliderUnit.values.asNameMap().keys.toSet(),
      );
    });
  });

  group('the shaders around a text', () {
    final spec = readEntry(entry(), glslText: text, metalText: text).spec!;

    test('are the ones of the app, with every marker filled in', () {
      final fragmentShader = fragmentShaderOf(spec, text);
      final kernel = kernelOf(spec, text);

      expect(fragmentShader, contains('uniform float pSize;'));
      expect(fragmentShader, contains('uniform vec3 pColor;'));
      expect(kernel, contains('float pSize;'));
      expect(kernel, contains('float3 pColor;'));
      expect(kernel, contains('kernel void $kernelFunction('));
      for (final shader in [fragmentShader, kernel]) {
        expect(shader, contains(text));
        for (final marker in ['//INPUTS//', '//ARGUMENTS//', '//EFFECT//']) {
          expect(shader, isNot(contains(marker)));
        }
      }
    });
  });

  group('settingVariants', () {
    test('has each setting alone at both of its ends', () {
      final spec = ShaderSpec(
        version: 1,
        category: 'art',
        flashes: false,
        glslHash: 'a' * 64,
        metalHash: 'b' * 64,
        settings: const [
          ShaderSetting(
            type: ShaderSettingType.slider,
            key: 'size',
            label: 'size',
            defaultValue: 1,
            min: 0.5,
            max: 2,
          ),
          ShaderSetting(
            type: ShaderSettingType.toggle,
            key: 'edges',
            label: 'outline',
            defaultValue: 1,
          ),
        ],
      );

      expect(settingVariants(spec), [
        <String, num>{},
        {'size': 0.5},
        {'size': 2},
        {'edges': 0},
      ]);
    });
  });

  group('difference', () {
    test('leaves the opacity out, and one value in a thousand', () {
      final gray = Uint8List(1000 * 4)..fillRange(0, 4000, 100);
      final opacity = Uint8List.fromList(gray);
      for (var i = 3; i < opacity.length; i += 4) {
        opacity[i] = 0;
      }
      expect(difference(gray, opacity), (mean: 0.0, nearlyAll: 0));

      final few = Uint8List.fromList(gray)..fillRange(0, 3, 200);
      expect(difference(gray, few).nearlyAll, 0);
      final more = Uint8List.fromList(few)..[4] = 130;
      expect(difference(gray, more).nearlyAll, 30);
      expect(difference(gray, more).mean, closeTo(330 / 3000, 1e-9));
    });
  });
}
