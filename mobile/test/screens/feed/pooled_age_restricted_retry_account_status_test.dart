// ABOUTME: Tapping Verify age while Keycast has not said whether the account is
// ABOUTME: a protected minor: the tap asks again and goes on with the answer.

import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:infinite_video_feed/infinite_video_feed.dart'
    show VideoRetryResult;
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/feed/pooled_age_restricted_retry.dart';
import 'package:openvine/services/media_viewer_auth_service.dart';
import 'package:openvine/widgets/age_verification_dialog.dart';

import '../../helpers/account_status_viewer.dart';

class _MockMediaViewerAuthService extends Mock
    implements MediaViewerAuthService {}

const _sha256 =
    'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';

final _video = VideoEvent(
  id: 'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234',
  pubkey: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
  createdAt: 1704067200,
  content: 'Test video',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1704067200 * 1000),
  videoUrl: 'https://media.divine.video/$_sha256/720p.mp4',
  sha256: _sha256,
);

final http.Response _unavailable = http.Response('unavailable', 503);

void main() {
  group('tapping Verify age while the account status is unknown', () {
    final failureText = lookupAppLocalizations(
      const Locale('en'),
    ).videoErrorVerifyAgeFailed;
    late int checks;
    late int played;
    late VideoPlaybackStatusCubit playback;

    setUp(() {
      checks = 0;
      played = 0;
    });

    Future<AccountStatusViewer> pumpVerify(
      WidgetTester tester, {
      required FutureOr<http.Response> Function() onTap,
      Map<String, Object> synced = AccountStatusViewer.verifiedSettings,
    }) async {
      final viewerAuth = _MockMediaViewerAuthService();
      when(() => viewerAuth.canCreateHeaders).thenReturn(true);
      when(
        () => viewerAuth.createAuthHeaders(
          sha256Hash: any(named: 'sha256Hash'),
          url: any(named: 'url'),
          serverUrl: any(named: 'serverUrl'),
        ),
      ).thenAnswer(
        (_) async =>
            const ViewerAuthAuthorized({'Authorization': 'Nostr token'}),
      );
      final viewer = await openAccountStatusViewer(
        platform: TargetPlatform.android,
        synced: synced,
        keycast: (_) async => checks++ == 0 ? _unavailable : onTap(),
        overrides: [
          mediaViewerAuthServiceProvider.overrideWithValue(viewerAuth),
        ],
        settle: () async {
          for (var i = 0; i < 10; i++) {
            await tester.pump();
          }
        },
      );
      await viewer.loadAccountSettings();
      viewer.startAgeVerification();
      await viewer.settle();
      expect(viewer.age.isAwaitingAccountStatus, isTrue);

      playback = VideoPlaybackStatusCubit();
      addTearDown(playback.close);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: viewer.container,
          child: BlocProvider<VideoPlaybackStatusCubit>.value(
            value: playback,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => TextButton(
                    onPressed: () => retryAgeRestrictedPooledVideo(
                      context: context,
                      ref: ref,
                      video: _video,
                      index: 0,
                      resolveSha256: ({explicitSha256, videoUrl}) =>
                          explicitSha256,
                      retryPlayback: (_) {
                        played++;
                        return (
                          status: VideoRetryResult.played,
                          errorType: null,
                        );
                      },
                    ),
                    child: const Text('Verify'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Verify'));
      await viewer.settle();
      return viewer;
    }

    Future<void> close(WidgetTester tester, AccountStatusViewer viewer) async {
      await tester.pumpWidget(const SizedBox.shrink());
      viewer.container.dispose();
      debugDefaultTargetPlatformOverride = null;
    }

    testWidgets('plays for a verified adult', (tester) async {
      final viewer = await pumpVerify(tester, onTap: notProtectedMinorResponse);

      expect(checks, 2);
      expect(played, 1);
      expect(find.byType(AgeVerificationDialog), findsNothing);
      expect(find.text(failureText), findsNothing);
      await close(tester, viewer);
    });

    testWidgets('goes on to the 18+ question for anyone else', (tester) async {
      final viewer = await pumpVerify(
        tester,
        onTap: notProtectedMinorResponse,
        synced: const {},
      );

      expect(checks, 2);
      expect(played, 0);
      expect(find.byType(AgeVerificationDialog), findsOneWidget);
      expect(find.text(failureText), findsNothing);
      await close(tester, viewer);
    });

    testWidgets('asks to try again when there is still no answer', (
      tester,
    ) async {
      final viewer = await pumpVerify(tester, onTap: () => _unavailable);

      expect(checks, 2);
      expect(played, 0);
      expect(find.byType(AgeVerificationDialog), findsNothing);
      expect(find.text(failureText), findsOneWidget);
      await close(tester, viewer);
    });

    group('and Keycast does not reply', () {
      late Completer<http.Response> answer;

      // Created in the test, so it completes on the test's clock.
      Future<AccountStatusViewer> tapWithoutReply(WidgetTester tester) {
        answer = Completer<http.Response>();
        return pumpVerify(tester, onTap: () => answer.future);
      }

      testWidgets('asks to try again after ten seconds, and a late answer '
          'still counts', (tester) async {
        final viewer = await tapWithoutReply(tester);

        await tester.pump(const Duration(seconds: 9));
        expect(playback.state.isVerifying(_video.id), isTrue);
        expect(find.text(failureText), findsNothing);

        await tester.pump(const Duration(seconds: 2));
        await viewer.settle();
        expect(playback.state.isVerifying(_video.id), isFalse);
        expect(find.text(failureText), findsOneWidget);
        expect(find.byType(AgeVerificationDialog), findsNothing);
        expect(
          viewer.container.read(protectedMinorStatusProvider).isLoading,
          isTrue,
        );

        answer.complete(notProtectedMinorResponse());
        await viewer.settle();
        expect(viewer.age.isAdultContentVerified, isTrue);
        expect(checks, 2);
        await close(tester, viewer);
      });

      testWidgets('waits on the same check when tapped again', (tester) async {
        final viewer = await tapWithoutReply(tester);
        await tester.pump(const Duration(seconds: 11));
        await viewer.settle();
        expect(playback.state.isVerifying(_video.id), isFalse);

        await tester.tap(find.text('Verify'));
        await viewer.settle();
        expect(playback.state.isVerifying(_video.id), isTrue);
        expect(checks, 2);

        answer.complete(notProtectedMinorResponse());
        await viewer.settle();
        expect(played, 1);
        expect(checks, 2);
        await close(tester, viewer);
      });

      testWidgets('plays for a verified adult when it replies in time', (
        tester,
      ) async {
        final viewer = await tapWithoutReply(tester);
        await tester.pump(const Duration(seconds: 9));

        answer.complete(notProtectedMinorResponse());
        await viewer.settle();

        expect(played, 1);
        expect(checks, 2);
        expect(find.text(failureText), findsNothing);
        await close(tester, viewer);
      });
    });

    testWidgets('stops when the video is gone before the answer', (
      tester,
    ) async {
      final answer = Completer<http.Response>();
      final viewer = await pumpVerify(tester, onTap: () => answer.future);
      expect(checks, 2);

      await tester.pumpWidget(const SizedBox.shrink());
      answer.complete(notProtectedMinorResponse());
      await viewer.settle();

      expect(tester.takeException(), isNull);
      expect(played, 0);
      await close(tester, viewer);
    });

    testWidgets('stays locked when the account is a protected minor', (
      tester,
    ) async {
      final viewer = await pumpVerify(tester, onTap: protectedMinorResponse);

      expect(checks, 2);
      expect(played, 0);
      expect(find.byType(AgeVerificationDialog), findsNothing);
      expect(find.text(failureText), findsNothing);
      await close(tester, viewer);
    });
  });
}
