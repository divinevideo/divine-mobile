// Tests for readiness gate providers
// Ensures subscriptions only start when the app is foregrounded

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/readiness_gate_providers.dart';

void main() {
  group('Readiness Gate Providers', () {
    group('appReadyProvider', () {
      test('should return true when app is foregrounded', () {
        // Arrange
        final container = ProviderContainer(
          overrides: [
            appForegroundProvider.overrideWith(_FakeAppForeground.new),
          ],
        );

        // Set foreground state after initialization
        // (default is already true)
        container.read(appForegroundProvider.notifier).setForeground(true);

        // Act
        final isReady = container.read(appReadyProvider);

        // Assert
        expect(isReady, isTrue);

        container.dispose();
      });

      test('should return false when app is backgrounded', () {
        // Arrange
        final container = ProviderContainer(
          overrides: [
            appForegroundProvider.overrideWith(_FakeAppForeground.new),
          ],
        );

        // Set background state after initialization
        container.read(appForegroundProvider.notifier).setForeground(false);

        // Act
        final isReady = container.read(appReadyProvider);

        // Assert
        expect(
          isReady,
          isFalse,
          reason: 'App should not be ready when backgrounded',
        );

        container.dispose();
      });

      test('should reactively update when foreground state changes', () {
        // Arrange
        final container = ProviderContainer(
          overrides: [
            appForegroundProvider.overrideWith(_FakeAppForeground.new),
          ],
        );

        // Set initial background state
        container.read(appForegroundProvider.notifier).setForeground(false);

        // Initially not ready (backgrounded)
        expect(container.read(appReadyProvider), isFalse);

        // Act: Foreground the app
        container.read(appForegroundProvider.notifier).setForeground(true);

        // Assert: Should now be ready
        expect(container.read(appReadyProvider), isTrue);

        container.dispose();
      });
    });
  });
}

// Fake AppForeground notifier for testing
class _FakeAppForeground extends AppForeground {
  @override
  bool build() => true; // Default to foreground
}
