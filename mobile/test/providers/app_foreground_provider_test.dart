// Tests for app foreground state provider
// Ensures videos never play when app is backgrounded

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/app_foreground_provider.dart';

void main() {
  group('AppForeground Provider', () {
    test('should start in foreground state', () {
      final container = ProviderContainer();

      final state = container.read(appForegroundProvider);
      expect(state, isTrue, reason: 'App should start in foreground');

      container.dispose();
    });

    test(
      'should transition to background when setForeground(false) is called',
      () {
        final container = ProviderContainer();

        // Initially foreground
        expect(container.read(appForegroundProvider), isTrue);

        // Background the app
        container.read(appForegroundProvider.notifier).setForeground(false);

        // Should now be background
        expect(container.read(appForegroundProvider), isFalse);

        container.dispose();
      },
    );

    test(
      'should transition back to foreground when setForeground(true) is called',
      () {
        final container = ProviderContainer();

        // Start foreground
        expect(container.read(appForegroundProvider), isTrue);

        // Background the app
        container.read(appForegroundProvider.notifier).setForeground(false);
        expect(container.read(appForegroundProvider), isFalse);

        // Resume to foreground
        container.read(appForegroundProvider.notifier).setForeground(true);
        expect(container.read(appForegroundProvider), isTrue);

        container.dispose();
      },
    );

    test('should notify listeners when foreground state changes', () {
      final container = ProviderContainer();

      final states = <bool>[];

      // Listen to state changes
      container.listen(appForegroundProvider, (previous, next) {
        states.add(next);
      });

      // Trigger state changes
      container.read(appForegroundProvider.notifier).setForeground(false);
      container.read(appForegroundProvider.notifier).setForeground(true);
      container.read(appForegroundProvider.notifier).setForeground(false);

      expect(
        states,
        equals([false, true, false]),
        reason: 'Should emit state change for each setForeground call',
      );

      container.dispose();
    });

    test('should handle rapid foreground/background transitions', () {
      final container = ProviderContainer();

      // Rapid transitions
      for (int i = 0; i < 10; i++) {
        container.read(appForegroundProvider.notifier).setForeground(i.isEven);
      }

      // Final state should be false (last iteration i=9, 9%2=1, so false)
      expect(container.read(appForegroundProvider), isFalse);

      container.dispose();
    });

    test(
      'isAppInForegroundProvider should mirror appForegroundProvider state',
      () {
        final container = ProviderContainer();

        // Initially both should be true
        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(isAppInForegroundProvider), isTrue);

        // Background
        container.read(appForegroundProvider.notifier).setForeground(false);
        expect(container.read(appForegroundProvider), isFalse);
        expect(container.read(isAppInForegroundProvider), isFalse);

        // Foreground
        container.read(appForegroundProvider.notifier).setForeground(true);
        expect(container.read(appForegroundProvider), isTrue);
        expect(container.read(isAppInForegroundProvider), isTrue);

        container.dispose();
      },
    );
  });

  group('appForegroundResumesProvider', () {
    test('emits when the app returns to the foreground', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      var resumes = 0;
      final subscription = container
          .read(appForegroundResumesProvider)
          .listen((_) => resumes++);
      addTearDown(subscription.cancel);
      final foreground = container.read(appForegroundProvider.notifier);

      foreground.setForeground(false);
      await pumpEventQueue();
      foreground.setForeground(true);
      await pumpEventQueue();

      expect(resumes, equals(1));
    });
  });

  group('initial lifecycle state', () {
    testWidgets('starts false when engine lifecycle is already hidden', (
      tester,
    ) async {
      addTearDown(() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(appForegroundProvider), isFalse);
    });

    testWidgets(
      'starts true on macOS when inactive, and false on iOS when inactive',
      (tester) async {
        addTearDown(() {
          debugDefaultTargetPlatformOverride = null;
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );

        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        final macContainer = ProviderContainer();
        addTearDown(macContainer.dispose);
        expect(macContainer.read(appForegroundProvider), isTrue);

        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        final iosContainer = ProviderContainer();
        addTearDown(iosContainer.dispose);
        expect(iosContainer.read(appForegroundProvider), isFalse);

        debugDefaultTargetPlatformOverride = null;
      },
    );
  });

  group('dmTypingAppActiveStreamProvider', () {
    // A backgrounded app sits in paused. It returns through hidden and
    // inactive, or is detached from its view and can only return through
    // resumed. Nothing before resumed may reopen a read that hidden closed.
    testWidgets('stays closed through paused, detached and inactive', (
      tester,
    ) async {
      addTearDown(() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final active = <bool>[];
      final subscription = container
          .read(dmTypingAppActiveStreamProvider)
          .listen(active.add);
      addTearDown(subscription.cancel);
      await tester.pump();
      expect(active, equals([true]));

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(active, equals([true, false]));

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(active, equals([true, false]));

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
        ..handleAppLifecycleStateChanged(AppLifecycleState.paused)
        ..handleAppLifecycleStateChanged(AppLifecycleState.detached);
      await tester.pump();
      expect(active, equals([true, false]));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(active, equals([true, false, true]));
    });

    // The notification shade, Control Center or a system alert makes an active
    // app inactive without hiding it, so the read stays open until hidden.
    testWidgets('stays open through inactive until the app is hidden', (
      tester,
    ) async {
      addTearDown(() {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
      });
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final active = <bool>[];
      final subscription = container
          .read(dmTypingAppActiveStreamProvider)
          .listen(active.add);
      addTearDown(subscription.cancel);
      await tester.pump();
      expect(active, equals([true]));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(active, equals([true]));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      await tester.pump();
      expect(active, equals([true, false]));
    });

    // Flutter applies the first lifecycle state it is told without the steps
    // before it, so a read can start while the app is already paused or
    // detached, with no hidden to have closed it.
    for (final state in [
      AppLifecycleState.paused,
      AppLifecycleState.detached,
    ]) {
      testWidgets('starts closed when the app is already ${state.name}', (
        tester,
      ) async {
        addTearDown(() {
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
        });
        tester.binding.handleAppLifecycleStateChanged(state);
        final container = ProviderContainer();
        addTearDown(container.dispose);
        final active = <bool>[];
        final subscription = container
            .read(dmTypingAppActiveStreamProvider)
            .listen(active.add);
        addTearDown(subscription.cancel);
        await tester.pump();

        expect(active, equals([false]));
      });
    }
  });
}
