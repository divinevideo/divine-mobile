// ABOUTME: The hidden-video notice while Keycast has not said whether the
// ABOUTME: account is a protected minor.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/safety_settings_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/account_status_viewer.dart';
import '../helpers/test_provider_overrides.dart';
import '../test_data/video_test_data.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

final http.Response _unavailable = http.Response('unavailable', 503);

void main() {
  group('the hidden-video notice while the account status is unknown', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late int checks;

    setUpAll(() {
      registerFallbackValue(createTestVideoEvent(id: 'fallback_video'));
    });

    setUp(() => checks = 0);

    Future<AccountStatusViewer> pumpNotice(
      WidgetTester tester, {
      required FutureOr<http.Response> Function() onRetry,
      Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
    }) async {
      final videoEvents = _MockVideoEventService();
      when(() => videoEvents.shouldHideVideo(any())).thenReturn(false);
      when(() => videoEvents.isVideoEventKnownDeleted(any())).thenReturn(false);
      when(
        () => videoEvents.isHiddenByHostingPreference(any()),
      ).thenReturn(false);
      final blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
      when(() => blocklist.hasMutedUs(any())).thenReturn(false);
      when(() => blocklist.hasBlockedUs(any())).thenReturn(false);
      final videos = _MockVideosRepository();

      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        synced: synced,
        keycast: (_) async => checks++ == 0 ? _unavailable : onRetry(),
        overrides: [
          videoEventServiceProvider.overrideWithValue(videoEvents),
          contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
          videosRepositoryProvider.overrideWithValue(videos),
          moderationLabelServiceProvider.overrideWithValue(
            createMockModerationLabelService(),
          ),
        ],
        settle: () async {
          for (var i = 0; i < 10; i++) {
            await tester.pump();
          }
        },
      );
      await viewer.loadAccountSettings();
      // The helper's relay client is a bare mock; the notice needs a relay.
      final relay = viewer.container.read(nostrServiceProvider);
      when(() => relay.isInitialized).thenReturn(true);
      when(() => relay.connectedRelayCount).thenReturn(1);
      when(() => relay.relayStatusStream)
          .thenAnswer((_) => const Stream.empty());
      expect(viewer.age.isAwaitingAccountStatus, isTrue);

      // The repository hides an adult-labeled video until the viewer counts as
      // a verified adult, as the real lookup does.
      final video = VideoEvent(
        id: 'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234',
        pubkey: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
        createdAt: 1704067200,
        content: 'Test video',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
        videoUrl: 'https://media.divine.video/labeled.mp4',
      ).copyWith(contentWarningLabels: const ['nudity']);
      when(
        () => videos.lookupVideoForRouteId(
          any(),
          fallbackRouteIds: any(named: 'fallbackRouteIds'),
        ),
      ).thenAnswer(
        (_) async => viewer.age.isAdultContentVerified
            ? VideoRouteFound(video)
            : VideoRouteHiddenByFilter(video),
      );

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => VideoDetailScreen(
              videoId: video.id,
              videoFeedBuilder: (_) =>
                  const SizedBox(key: Key('video-feed-placeholder')),
            ),
          ),
          GoRoute(
            path: SafetySettingsScreen.path,
            builder: (_, _) =>
                const Scaffold(body: Text('safety settings route')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: viewer.container,
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await viewer.settle();
      expect(find.text(l10n.videoErrorVerifyAgeButton), findsOneWidget);

      return viewer;
    }

    Future<void> close(WidgetTester tester, AccountStatusViewer viewer) async {
      await tester.pumpWidget(const SizedBox.shrink());
      viewer.container.dispose();
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('plays for a verified adult once the answer arrives', (
      tester,
    ) async {
      final viewer = await pumpNotice(
        tester,
        onRetry: notProtectedMinorResponse,
      );
      expect(find.text(l10n.videoErrorVerifyAgeBody), findsOneWidget);

      // The app asks Keycast again on its own after ten seconds.
      await tester.pump(const Duration(seconds: 11));
      await viewer.settle();

      expect(checks, 2);
      expect(viewer.age.isAdultContentVerified, isTrue);
      expect(find.byKey(const Key('video-feed-placeholder')), findsOneWidget);
      await close(tester, viewer);
    });

    group('Verify age', () {
      Future<AccountStatusViewer> tapVerifyAge(
        WidgetTester tester, {
        required FutureOr<http.Response> Function() onRetry,
        Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
      }) async {
        final viewer = await pumpNotice(
          tester,
          onRetry: onRetry,
          synced: synced,
        );
        await tester.tap(find.text(l10n.videoErrorVerifyAgeButton));
        await viewer.settle();
        return viewer;
      }

      testWidgets('asks again right away, and plays for a verified adult', (
        tester,
      ) async {
        final viewer = await tapVerifyAge(
          tester,
          onRetry: notProtectedMinorResponse,
        );

        expect(checks, 2);
        expect(find.text('safety settings route'), findsNothing);
        expect(
          find.byKey(const Key('video-feed-placeholder')),
          findsOneWidget,
        );
        await close(tester, viewer);
      });

      testWidgets('opens Content & Safety for a viewer who has not confirmed '
          '18+', (tester) async {
        final viewer = await tapVerifyAge(
          tester,
          onRetry: notProtectedMinorResponse,
          synced: const {},
        );

        expect(checks, 2);
        expect(find.text('safety settings route'), findsOneWidget);
        await close(tester, viewer);
      });

      testWidgets('asks to try again when there is still no answer', (
        tester,
      ) async {
        final viewer = await tapVerifyAge(tester, onRetry: () => _unavailable);

        expect(checks, 2);
        expect(find.text(l10n.videoErrorVerifyAgeFailed), findsOneWidget);
        expect(find.text('safety settings route'), findsNothing);
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsOneWidget);
        await close(tester, viewer);
      });

      testWidgets('shows the protected-minor notice when that is the '
          'answer', (tester) async {
        final viewer = await tapVerifyAge(
          tester,
          onRetry: protectedMinorResponse,
        );

        expect(checks, 2);
        expect(find.text('safety settings route'), findsNothing);
        expect(find.text(l10n.videoErrorAdultContentLocked), findsOneWidget);
        expect(find.text(l10n.videoErrorVerifyAgeButton), findsNothing);
        await close(tester, viewer);
      });

      testWidgets('shows the button as busy until Keycast replies', (
        tester,
      ) async {
        final answer = Completer<http.Response>();
        final viewer = await tapVerifyAge(
          tester,
          onRetry: () => answer.future,
        );

        expect(checks, 2);
        final button = tester.widget<DivineButton>(
          find.widgetWithText(DivineButton, l10n.videoErrorVerifyAgeButton),
        );
        expect(button.isLoading, isTrue);

        answer.complete(notProtectedMinorResponse());
        await viewer.settle();
        expect(
          find.byKey(const Key('video-feed-placeholder')),
          findsOneWidget,
        );
        await close(tester, viewer);
      });
    });
  });
}
