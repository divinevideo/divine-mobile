// ABOUTME: Tests for the playback eligibility providers
// ABOUTME: Verifies the Play-request epoch moves whenever playback stops being
// ABOUTME: eligible, so a stale Play tap cannot start a player afterwards

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('playbackRequestEpochProvider', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
      addTearDown(container.dispose);
    });

    Future<void> hostForeground({required bool foreground}) async {
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            'divine_video_player',
            const StandardMethodCodec().encodeMethodCall(
              MethodCall('onHostPlaybackForegroundChanged', foreground),
            ),
            (_) {},
          );
    }

    test('moves when the app leaves the foreground', () {
      final before = container.read(playbackRequestEpochProvider);

      container.read(appForegroundProvider.notifier).setForeground(false);
      expect(container.read(playbackRequestEpochProvider), before + 1);

      container.read(appForegroundProvider.notifier).setForeground(true);
      expect(container.read(playbackRequestEpochProvider), before + 1);
    });

    test('moves when the window loses focus', () {
      final before = container.read(playbackRequestEpochProvider);

      container.read(playbackWindowFocusedProvider.notifier).setFocused(false);
      expect(container.read(playbackRequestEpochProvider), before + 1);

      container.read(playbackWindowFocusedProvider.notifier).setFocused(true);
      expect(container.read(playbackRequestEpochProvider), before + 1);
    });

    test('moves when the native host sleeps or loses focus', () async {
      final before = container.read(playbackRequestEpochProvider);

      await hostForeground(foreground: false);
      expect(container.read(playbackRequestEpochProvider), before + 1);

      await hostForeground(foreground: true);
      expect(container.read(playbackRequestEpochProvider), before + 1);
    });
  });
}
