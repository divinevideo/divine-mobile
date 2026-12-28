// ABOUTME: Unit tests for HapticService.
// ABOUTME: Verifies that centralized haptic methods dispatch correct platform
// calls.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/haptic_service.dart';

void main() {
  group(HapticService, () {
    late List<String> hapticCalls;
    late TestWidgetsFlutterBinding binding;

    setUp(() {
      binding = TestWidgetsFlutterBinding.ensureInitialized();
      hapticCalls = [];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            hapticCalls.add(call.arguments as String? ?? 'vibrate');
          }
          return null;
        },
      );
    });

    tearDown(() {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      );
    });

    test('lightImpact dispatches HapticFeedbackType.lightImpact', () async {
      await HapticService.lightImpact();

      expect(hapticCalls, equals(['HapticFeedbackType.lightImpact']));
    });

    test(
      'selectionTick dispatches HapticFeedbackType.selectionClick',
      () async {
        await HapticService.selectionTick();

        expect(hapticCalls, equals(['HapticFeedbackType.selectionClick']));
      },
    );

    test('heavyImpact dispatches HapticFeedbackType.heavyImpact', () async {
      await HapticService.heavyImpact();

      expect(hapticCalls, equals(['HapticFeedbackType.heavyImpact']));
    });

    test('recordingFeedback delegates to lightImpact', () async {
      await HapticService.recordingFeedback();

      expect(hapticCalls, equals(['HapticFeedbackType.lightImpact']));
    });

    test('snapFeedback delegates to selectionTick', () async {
      await HapticService.snapFeedback();

      expect(hapticCalls, equals(['HapticFeedbackType.selectionClick']));
    });

    for (final (platform, call) in [
      (TargetPlatform.iOS, 'HapticFeedbackType.heavyImpact'),
      // A heavy impact is a weak context click on some Android phones.
      (TargetPlatform.android, 'vibrate'),
    ]) {
      test(
        'destructiveZoneFeedback dispatches $call on ${platform.name}',
        () async {
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);

          await HapticService.destructiveZoneFeedback();

          expect(hapticCalls, equals([call]));
        },
      );
    }

    test('immersiveModeFeedback delegates to lightImpact', () async {
      await HapticService.immersiveModeFeedback();

      expect(hapticCalls, equals(['HapticFeedbackType.lightImpact']));
    });
  });
}
