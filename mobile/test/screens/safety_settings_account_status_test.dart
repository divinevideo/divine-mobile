// ABOUTME: The 18+ checkbox in Safety Settings while Keycast has not said
// ABOUTME: whether the account is a protected minor, its Try again, and after.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/video_event_service.dart';

import '../helpers/account_status_viewer.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockModerationLabelService extends Mock
    implements ModerationLabelService {}

class _MockVideoEventService extends Mock implements VideoEventService {}

void main() {
  group('the 18+ checkbox in Safety Settings', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    // One pending reply per request Keycast receives, in order.
    late List<Completer<http.Response>> replies;
    Completer<http.Response> answer() => replies.first;

    Future<AccountStatusViewer> openSettings(
      WidgetTester tester, {
      Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
    }) async {
      // Created here, not in setUp, so they complete on the test's clock.
      replies = [];
      final blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.runtimeBlockedUsers).thenReturn(const {});
      when(
        () => blocklist.stateStream,
      ).thenAnswer((_) => const Stream.empty());
      final labels = _MockModerationLabelService();
      when(labels.ensureLoaded).thenAnswer((_) async {});
      when(() => labels.isFollowingModerationEnabled).thenReturn(false);
      when(() => labels.isDivineLabelerSubscribed).thenReturn(true);
      when(() => labels.customLabelers).thenReturn(const {});

      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        synced: synced,
        keycast: (_) {
          final reply = Completer<http.Response>();
          replies.add(reply);
          return reply.future;
        },
        overrides: [
          contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          followRepositoryProvider.overrideWithValue(_MockFollowRepository()),
          moderationLabelServiceProvider.overrideWithValue(labels),
          videoEventServiceProvider.overrideWithValue(_MockVideoEventService()),
        ],
        settle: () async {
          for (var i = 0; i < 10; i++) {
            await tester.pump();
          }
        },
      );
      await viewer.loadAccountSettings();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: viewer.container,
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SafetySettingsScreen(),
          ),
        ),
      );
      await viewer.settle();
      return viewer;
    }

    DivineCheckboxTile checkbox(WidgetTester tester) =>
        tester.widget(find.byType(DivineCheckboxTile));

    Future<void> close(WidgetTester tester, AccountStatusViewer viewer) async {
      for (final reply in replies) {
        if (!reply.isCompleted) reply.complete(notProtectedMinorResponse());
      }
      await viewer.settle();
      await tester.pumpWidget(const SizedBox.shrink());
      viewer.container.dispose();
      debugDefaultTargetPlatformOverride = null;
    }

    Finder tryAgain() => find.widgetWithText(
      DivineButton,
      l10n.safetySettingsAgeCheckTryAgain,
    );

    Finder checking() => find.widgetWithText(
      DivineButton,
      l10n.safetySettingsAgeCheckInProgress,
    );

    /// Keycast fails the check that is running, which leaves the status
    /// unknown.
    Future<void> keycastFails(AccountStatusViewer viewer) async {
      replies.last.complete(http.Response('unavailable', 503));
      await viewer.settle();
    }

    testWidgets('cannot be changed until the status is known', (tester) async {
      final viewer = await openSettings(tester);

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      await close(tester, viewer);
    });

    testWidgets('says the account is not confirmed yet, not that 18+ is off', (
      tester,
    ) async {
      final viewer = await openSettings(tester);

      expect(
        checkbox(tester).subtitle,
        l10n.safetySettingsAgeAccountNotConfirmed,
      );
      expect(find.text(l10n.safetySettingsAgeRequired), findsNothing);
      expect(tryAgain(), findsOneWidget);
      await close(tester, viewer);
    });

    testWidgets('gives a screen reader the reason the checkbox is dimmed', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final viewer = await openSettings(tester);

      // One node that says what the row is, why it is dimmed, and that it
      // will announce the answer.
      expect(
        tester.getSemantics(find.byType(DivineCheckboxTile)),
        isSemantics(
          label:
              '${l10n.safetySettingsAgeConfirmation}\n'
              '${l10n.safetySettingsAgeAccountNotConfirmed}',
          hasCheckedState: true,
          isChecked: false,
          hasEnabledState: true,
          isEnabled: false,
          isLiveRegion: true,
        ),
      );
      expect(
        tester.getSemantics(tryAgain()),
        matchesSemantics(
          label: l10n.safetySettingsAgeCheckTryAgain,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasTapAction: true,
          hasFocusAction: true,
        ),
      );

      await keycastFails(viewer);
      await tester.tap(tryAgain());
      await viewer.settle();
      expect(
        tester.getSemantics(checking()),
        matchesSemantics(
          label: l10n.safetySettingsAgeCheckInProgress,
          isButton: true,
          hasEnabledState: true,
        ),
      );
      await close(tester, viewer);
      semantics.dispose();
    });

    testWidgets('Try again asks Keycast again and shows the answer', (
      tester,
    ) async {
      final viewer = await openSettings(tester);
      await keycastFails(viewer);
      expect(replies, hasLength(1));

      await tester.tap(tryAgain());
      await viewer.settle();
      expect(replies, hasLength(2));
      expect(checking(), findsOneWidget);
      expect(
        tester.widget<DivineButton>(checking()).isLoading,
        isTrue,
      );
      expect(checkbox(tester).onChanged, isNull);

      replies.last.complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isTrue);
      expect(checkbox(tester).onChanged, isNotNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeRequired);
      expect(tryAgain(), findsNothing);
      expect(checking(), findsNothing);
      await close(tester, viewer);
    });

    testWidgets('says so when Try again still gets no answer', (tester) async {
      final viewer = await openSettings(tester);
      await keycastFails(viewer);

      await tester.tap(tryAgain());
      await viewer.settle();
      await keycastFails(viewer);
      await tester.pump();

      expect(find.text(l10n.safetySettingsAgeCheckFailed), findsOneWidget);
      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(tryAgain(), findsOneWidget);
      await close(tester, viewer);
    });

    testWidgets('Try again cannot tick 18+ for a protected minor', (
      tester,
    ) async {
      final viewer = await openSettings(tester);
      await keycastFails(viewer);

      await tester.tap(tryAgain());
      await viewer.settle();
      replies.last.complete(protectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeLockedForMinor);
      expect(tryAgain(), findsNothing);
      await close(tester, viewer);
    });

    testWidgets('becomes ticked for a verified adult', (tester) async {
      final viewer = await openSettings(tester);

      answer().complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isTrue);
      expect(checkbox(tester).onChanged, isNotNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeRequired);
      expect(tryAgain(), findsNothing);
      await close(tester, viewer);
    });

    testWidgets('does not announce a tick of its own', (tester) async {
      final semantics = tester.ensureSemantics();
      final viewer = await openSettings(tester, synced: const {});
      answer().complete(notProtectedMinorResponse());
      await viewer.settle();
      final before = tester
          .getSemantics(find.byType(DivineCheckboxTile))
          .getSemanticsData();
      expect(before.flagsCollection.isLiveRegion, isTrue);

      await tester.tap(find.byType(DivineCheckboxTile));
      await viewer.settle();

      // The row stays a live region so the account's answer is announced, and
      // both platforms announce a live region only when its label changes. A
      // tick changes only the checked state, so it is not announced twice.
      final after = tester
          .getSemantics(find.byType(DivineCheckboxTile))
          .getSemanticsData();
      expect(checkbox(tester).value, isTrue);
      expect(after.label, before.label);
      await close(tester, viewer);
      semantics.dispose();
    });

    testWidgets('can be ticked by an adult who has not confirmed yet', (
      tester,
    ) async {
      final viewer = await openSettings(tester, synced: const {});
      expect(checkbox(tester).onChanged, isNull);

      answer().complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNotNull);
      await close(tester, viewer);
    });

    testWidgets('follows a confirmation given somewhere else', (tester) async {
      final viewer = await openSettings(tester, synced: const {});
      answer().complete(notProtectedMinorResponse());
      await viewer.settle();
      expect(checkbox(tester).value, isFalse);

      await viewer.age.setAdultContentVerified(true);
      await viewer.settle();

      expect(checkbox(tester).value, isTrue);
      await close(tester, viewer);
    });

    testWidgets('stays locked for a protected minor', (tester) async {
      final viewer = await openSettings(tester);

      answer().complete(protectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeLockedForMinor);
      expect(tryAgain(), findsNothing);
      await close(tester, viewer);
    });
  });
}
