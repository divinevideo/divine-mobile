// ABOUTME: Tests for overlay visibility provider (settings, modal tracking)
// ABOUTME: Verifies which overlays are visible and which retain the player

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';

void main() {
  group(OverlayVisibilityState, () {
    test('hasVisibleOverlay returns false when no overlays are open', () {
      const state = OverlayVisibilityState();
      expect(state.hasVisibleOverlay, isFalse);
    });

    test('hasVisibleOverlay returns true when page is open', () {
      const state = OverlayVisibilityState(isPageOpen: true);
      expect(state.hasVisibleOverlay, isTrue);
    });

    test('hasVisibleOverlay returns true when bottom sheet is open', () {
      const state = OverlayVisibilityState(isBottomSheetOpen: true);
      expect(state.hasVisibleOverlay, isTrue);
    });

    test('shouldRetainPlayer returns true for bottom sheet overlays', () {
      // Only bottom sheet - retain player
      const onlyBottomSheet = OverlayVisibilityState(isBottomSheetOpen: true);
      expect(onlyBottomSheet.shouldRetainPlayer, isTrue);

      // Bottom sheet with page - do NOT retain (page takes precedence)
      const withPage = OverlayVisibilityState(
        isBottomSheetOpen: true,
        isPageOpen: true,
      );
      expect(withPage.shouldRetainPlayer, isFalse);

      // No overlays - do NOT retain
      const noOverlays = OverlayVisibilityState();
      expect(noOverlays.shouldRetainPlayer, isFalse);

      // Only page - do NOT retain
      const onlyPage = OverlayVisibilityState(isPageOpen: true);
      expect(onlyPage.shouldRetainPlayer, isFalse);
    });

    test('copyWith creates correct copy', () {
      const state = OverlayVisibilityState();
      final withPage = state.copyWith(isPageOpen: true);

      expect(state.isPageOpen, isFalse);
      expect(withPage.isPageOpen, isTrue);
      expect(withPage.isBottomSheetOpen, isFalse);
    });
  });

  group('OverlayVisibility notifier', () {
    test('setPageOpenForOwner updates state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final owner = Object();

      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);

      container
          .read(overlayVisibilityProvider.notifier)
          .setPageOpenForOwner(owner, isOpen: true);
      expect(container.read(overlayVisibilityProvider).isPageOpen, isTrue);
    });

    test('page stays open until every independent owner releases it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final firstOwner = Object();
      final secondOwner = Object();

      notifier.setPageOpenForOwner(firstOwner, isOpen: true);
      notifier.setPageOpenForOwner(secondOwner, isOpen: true);
      notifier.setPageOpenForOwner(firstOwner, isOpen: false);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isTrue);

      notifier.setPageOpenForOwner(secondOwner, isOpen: false);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);
    });

    test('releasing an unknown owner preserves active page overlays', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setPageOpenForOwner(owner, isOpen: true);
      notifier.setPageOpenForOwner(Object(), isOpen: false);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isTrue);

      notifier.setPageOpenForOwner(owner, isOpen: false);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);
    });

    test('duplicate open for the same owner is idempotent', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setPageOpenForOwner(owner, isOpen: true);
      notifier.setPageOpenForOwner(owner, isOpen: true);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isTrue);

      notifier.setPageOpenForOwner(owner, isOpen: false);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);
    });

    test('provider rebuild preserves owner-held page overlays', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setPageOpenForOwner(owner, isOpen: true);
      container.invalidate(overlayVisibilityProvider);

      expect(container.read(overlayVisibilityProvider).isPageOpen, isTrue);

      notifier.setPageOpenForOwner(owner, isOpen: false);
      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);
    });

    test('clearPageOpen drops every page owner, not just one', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);

      // Two owners, so the test can tell a clear from a single remove.
      notifier.setPageOpenForOwner(Object(), isOpen: true);
      notifier.setPageOpenForOwner(Object(), isOpen: true);
      notifier.clearPageOpen();

      expect(container.read(overlayVisibilityProvider).isPageOpen, isFalse);
    });

    test('clearPageOpen leaves bottom sheet owners holding', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final sheetOwner = Object();

      notifier.setPageOpenForOwner(Object(), isOpen: true);
      notifier.setBottomSheetOpenForOwner(sheetOwner, isOpen: true);
      notifier.clearPageOpen();

      final state = container.read(overlayVisibilityProvider);
      expect(state.isPageOpen, isFalse);
      expect(
        state.isBottomSheetOpen,
        isTrue,
        reason:
            'AppShell.didPopNext uses this to recover stranded page tokens '
            'while a branch-navigator sheet is still on screen',
      );
    });

    test('isMounted returns false after container disposal', () {
      final container = ProviderContainer();
      final notifier = container.read(overlayVisibilityProvider.notifier);

      expect(notifier.isMounted, isTrue);

      container.dispose();

      expect(notifier.isMounted, isFalse);
    });

    test('setBottomSheetOpenForOwner updates state', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final owner = Object();

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isFalse,
      );

      container
          .read(overlayVisibilityProvider.notifier)
          .setBottomSheetOpenForOwner(owner, isOpen: true);
      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isTrue,
      );
    });

    test('bottom sheet stays open until every owner releases it', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final firstOwner = Object();
      final secondOwner = Object();

      notifier.setBottomSheetOpenForOwner(firstOwner, isOpen: true);
      notifier.setBottomSheetOpenForOwner(secondOwner, isOpen: true);
      notifier.setBottomSheetOpenForOwner(firstOwner, isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isTrue,
      );

      notifier.setBottomSheetOpenForOwner(secondOwner, isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isFalse,
      );
    });

    test('releasing an unknown owner preserves active bottom sheets', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setBottomSheetOpenForOwner(owner, isOpen: true);
      notifier.setBottomSheetOpenForOwner(Object(), isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isTrue,
        reason: "an unmatched release must not close another owner's sheet",
      );

      notifier.setBottomSheetOpenForOwner(owner, isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isFalse,
      );
    });

    test('duplicate open for the same bottom sheet owner is idempotent', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setBottomSheetOpenForOwner(owner, isOpen: true);
      notifier.setBottomSheetOpenForOwner(owner, isOpen: true);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isTrue,
      );

      notifier.setBottomSheetOpenForOwner(owner, isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isFalse,
        reason: 'one release must undo a repeated open for the same owner',
      );
    });

    test('provider rebuild preserves owner-held bottom sheet overlays', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);
      final owner = Object();

      notifier.setBottomSheetOpenForOwner(owner, isOpen: true);
      container.invalidate(overlayVisibilityProvider);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isTrue,
      );

      notifier.setBottomSheetOpenForOwner(owner, isOpen: false);

      expect(
        container.read(overlayVisibilityProvider).isBottomSheetOpen,
        isFalse,
      );
    });

    test('clearOverlays resets page and bottom sheet overlay owners', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier = container.read(overlayVisibilityProvider.notifier);

      // Two owners per set, so the test can tell a clear from a remove.
      notifier.setPageOpenForOwner(Object(), isOpen: true);
      notifier.setPageOpenForOwner(Object(), isOpen: true);
      notifier.setBottomSheetOpenForOwner(Object(), isOpen: true);
      notifier.setBottomSheetOpenForOwner(Object(), isOpen: true);
      notifier.clearOverlays();

      final state = container.read(overlayVisibilityProvider);
      expect(state.isPageOpen, isFalse);
      expect(state.isBottomSheetOpen, isFalse);
    });
  });
}
