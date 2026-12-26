// ABOUTME: Verifies the hang samples read from the native watchdog's channel.

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/observability/main_thread_stacks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(NativeMainThreadStacks, () {
    const stacks = NativeMainThreadStacks();
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    late List<String> calls;

    void answer(Object? Function() take) =>
        messenger.setMockMethodCallHandler(NativeMainThreadStacks.channel, (
          call,
        ) async {
          calls.add(call.method);
          return call.method == 'take' ? take() : null;
        });

    setUp(() => calls = []);

    tearDown(() {
      debugDefaultTargetPlatformOverride = null;
      messenger.setMockMethodCallHandler(NativeMainThreadStacks.channel, null);
    });

    group('take', () {
      test('reads the samples and skips malformed ones', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        answer(
          () => [
            {
              'age_ms': 1200,
              'frames': ['App+0x1f', 'UIKitCore -[UIView layout]'],
            },
            {'age_ms': null, 'frames': <String>[]},
          ],
        );

        final samples = await stacks.take();

        expect(samples, hasLength(1));
        expect(samples.single.age, const Duration(milliseconds: 1200));
        expect(samples.single.frames, [
          'App+0x1f',
          'UIKitCore -[UIView layout]',
        ]);
      });

      test('returns nothing without a watchdog', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        expect(await stacks.take(), isEmpty);
      });
    });

    group('start and stop', () {
      test('reach the watchdog on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        answer(() => null);

        await stacks.start();
        await stacks.stop();

        expect(calls, ['start', 'stop']);
      });

      test('do nothing on a platform without a watchdog', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        answer(() => null);

        await stacks.start();
        await stacks.stop();

        expect(calls, isEmpty);
      });
    });
  });
}
