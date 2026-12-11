// ABOUTME: The 18+ checkbox in Safety Settings while Keycast has not said
// ABOUTME: whether the account is a protected minor, and once it has.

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
    late Completer<http.Response> answer;

    Future<AccountStatusViewer> openSettings(
      WidgetTester tester, {
      Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
    }) async {
      // Created here, not in setUp, so it completes on the test's clock.
      answer = Completer<http.Response>();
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
        keycast: (_) => answer.future,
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
      if (!answer.isCompleted) answer.complete(notProtectedMinorResponse());
      await viewer.settle();
      await tester.pumpWidget(const SizedBox.shrink());
      viewer.container.dispose();
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('cannot be changed until the status is known', (tester) async {
      final viewer = await openSettings(tester);

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeRequired);
      await close(tester, viewer);
    });

    testWidgets('becomes ticked for a verified adult', (tester) async {
      final viewer = await openSettings(tester);

      answer.complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isTrue);
      expect(checkbox(tester).onChanged, isNotNull);
      await close(tester, viewer);
    });

    testWidgets('can be ticked by an adult who has not confirmed yet', (
      tester,
    ) async {
      final viewer = await openSettings(tester, synced: const {});
      expect(checkbox(tester).onChanged, isNull);

      answer.complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNotNull);
      await close(tester, viewer);
    });

    testWidgets('follows a confirmation given somewhere else', (tester) async {
      final viewer = await openSettings(tester, synced: const {});
      answer.complete(notProtectedMinorResponse());
      await viewer.settle();
      expect(checkbox(tester).value, isFalse);

      await viewer.age.setAdultContentVerified(true);
      await viewer.settle();

      expect(checkbox(tester).value, isTrue);
      await close(tester, viewer);
    });

    testWidgets('stays locked for a protected minor', (tester) async {
      final viewer = await openSettings(tester);

      answer.complete(protectedMinorResponse());
      await viewer.settle();

      expect(checkbox(tester).value, isFalse);
      expect(checkbox(tester).onChanged, isNull);
      expect(checkbox(tester).subtitle, l10n.safetySettingsAgeLockedForMinor);
      await close(tester, viewer);
    });
  });
}
