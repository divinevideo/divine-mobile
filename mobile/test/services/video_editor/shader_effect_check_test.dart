import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:openvine/services/video_editor/shader_effect_check.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/fake_effect_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(ShaderEffectCheck, () {
    const channel = MethodChannel('divine/shader_effect_check');
    const path = '/looks/honeycomb.glsl';
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final honeycomb = RemoteShader.of(shaderSpec())!;
    final other = RemoteShader.of(shaderSpec(settings: const []))!;

    late Directory folder;
    late List<Map<Object?, Object?>> tries;
    late Object? Function() answer;

    setUp(() {
      folder = Directory.systemTemp.createTempSync('shader_effect_check');
      tries = [];
      answer = () => {'compiled': true, 'frameUs': 5000};
      messenger.setMockMethodCallHandler(channel, (call) async {
        tries.add(call.arguments as Map<Object?, Object?>);
        return answer();
      });
    });

    tearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      folder.deleteSync(recursive: true);
    });

    /// The app started anew on the system version [system].
    ShaderEffectCheck start({String system = '16'}) => ShaderEffectCheck(
      directory: () async => Directory(p.join(folder.path, 'looks')),
      systemVersion: system,
    );

    test('tries an effect at full strength, and only once', () async {
      final check = start();

      expect(await check.passes(honeycomb, path: path), isTrue);
      expect(await check.passes(honeycomb, path: path), isTrue);
      expect(await start().passes(honeycomb, path: path), isTrue);

      expect(tries, hasLength(1));
      expect(tries.single, containsPair('intensity', 1.0));
      expect(tries.single, containsPair(shaderPathParam, path));
      expect(tries.single[shaderInputsParam], hasLength(2));
    });

    test('tries it again once the system was updated', () async {
      answer = () => {'compiled': false};
      expect(await start().passes(honeycomb, path: path), isFalse);

      answer = () => {'compiled': true, 'frameUs': 5000};
      expect(await start().passes(honeycomb, path: path), isFalse);
      expect(await start(system: '17').passes(honeycomb, path: path), isTrue);

      expect(tries, hasLength(2));
    });

    test('does not mistake one for another with the same text', () async {
      final check = start();

      await check.passes(honeycomb, path: path);
      await check.passes(other, path: path);

      expect(honeycomb.textHash, other.textHash);
      expect(tries, hasLength(2));
    });

    test('takes one that is as slow as allowed and not a bit slower', () async {
      final limit = ShaderEffectCheck.maxFrameTime.inMicroseconds;

      answer = () => {'compiled': true, 'frameUs': limit};
      expect(await start().passes(honeycomb, path: path), isTrue);
      answer = () => {'compiled': true, 'frameUs': limit + 1};
      expect(await start().passes(other, path: path), isFalse);
    });

    test('gives one that was too slow another chance, but not for '
        'ever', () async {
      answer = () => {'compiled': true, 'frameUs': 90000};
      for (var i = 0; i < ShaderEffectCheck.maxTries + 2; i++) {
        final check = start();
        expect(await check.passes(honeycomb, path: path), isFalse);
        // Not twice while the app runs.
        expect(await check.passes(honeycomb, path: path), isFalse);
      }

      expect(tries, hasLength(ShaderEffectCheck.maxTries));
    });

    test('stops trying one that takes the app down with it', () async {
      final checks = File(p.join(folder.path, 'looks', 'shader_checks.json'));
      late String duringTheTry;
      answer = () {
        duringTheTry = checks.readAsStringSync();
        return {'compiled': true, 'frameUs': 5000};
      };

      for (var i = 0; i < ShaderEffectCheck.maxTries; i++) {
        await start().passes(honeycomb, path: path);
        // What is left when the app goes down in the middle of it.
        checks.writeAsStringSync(duringTheTry);
      }

      expect(await start().passes(honeycomb, path: path), isFalse);
      expect(tries, hasLength(ShaderEffectCheck.maxTries));
    });

    test('has no answer for one it could not try out, which counts as no try, '
        'and goes on with the next', () async {
      final check = start();
      final isNotDrawn = throwsA(isA<PlatformException>());
      answer = () => throw PlatformException(code: 'NOT_DRAWN');
      for (var i = 0; i < ShaderEffectCheck.maxTries + 1; i++) {
        final first = check.passes(honeycomb, path: path);
        final next = check.passes(other, path: path);
        await expectLater(first, isNotDrawn);
        await expectLater(next, isNotDrawn);
      }

      answer = () => {'compiled': true, 'frameUs': 5000};
      expect(await check.passes(honeycomb, path: path), isTrue);
      expect(await start().passes(other, path: path), isTrue);
    });

    test('tries none it could not write down first', () async {
      File(p.join(folder.path, 'looks')).writeAsStringSync('not a folder');

      await expectLater(
        start().passes(honeycomb, path: path),
        throwsA(isA<FileSystemException>()),
      );
      expect(tries, isEmpty);
    });

    test('logs why the driver refuses one', () async {
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);
      answer = () => {'compiled': false, 'reason': 'undeclared identifier'};

      expect(await start().passes(honeycomb, path: path), isFalse);

      expect(
        LogCaptureService().getRecentLogs().map((entry) => entry.message),
        contains(
          allOf(
            contains(honeycomb.textHash),
            contains('undeclared identifier'),
          ),
        ),
      );
    });

    test('tries every effect again when what it kept is damaged', () async {
      await start().passes(honeycomb, path: path);
      File(
        p.join(folder.path, 'looks', 'shader_checks.json'),
      ).writeAsStringSync('{');

      expect(await start().passes(honeycomb, path: path), isTrue);
      expect(tries, hasLength(2));
    });

    group('drawTile', () {
      const picturePath = '/clips/first.jpg';
      final tile = Uint8List.fromList([1, 2, 3]);

      test('hands the effect at full strength and the picture over, once for '
          'the tiles that ask at the same time', () async {
        final check = start();
        answer = () => tile;

        final drawn = await Future.wait([
          for (var i = 0; i < 2; i++)
            check.drawTile(honeycomb, path: path, picturePath: picturePath),
        ]);

        expect(drawn, [tile, tile]);
        expect(tries, hasLength(1));
        expect(tries.single, containsPair('picturePath', picturePath));
        final effect = tries.single['effect']! as Map<Object?, Object?>;
        expect(effect, containsPair('intensity', 1.0));
        expect(effect, containsPair(shaderPathParam, path));
        expect(effect[shaderInputsParam], hasLength(2));
      });

      test('goes without one that was not drawn, and tries it again', () async {
        final check = start();
        Future<Uint8List?> draw() =>
            check.drawTile(honeycomb, path: path, picturePath: picturePath);
        answer = () => throw PlatformException(code: 'NOT_DRAWN');
        expect(await draw(), isNull);

        answer = () => tile;
        expect(await draw(), tile);
      });
    });

    test('tries one effect at a time', () async {
      final check = start();
      var running = 0;
      var most = 0;
      messenger.setMockMethodCallHandler(channel, (call) async {
        running++;
        if (running > most) most = running;
        await pumpEventQueue();
        running--;
        return {'compiled': true, 'frameUs': 5000};
      });

      await Future.wait([
        check.passes(honeycomb, path: path),
        check.passes(other, path: path),
      ]);

      expect(most, 1);
    });
  });
}
