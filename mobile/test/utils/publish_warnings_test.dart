import 'package:dm_repository/dm_repository.dart'
    show CollaboratorInviteRetrySummary, DmRepository;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_publish/publish_result.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:openvine/utils/publish_warnings.dart';

import '../helpers/test_pubkeys.dart';

class _MockDmRepository extends Mock implements DmRepository {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final creator = testPubkeyFromSeed(1);
  final alice = testPubkeyFromSeed(2);
  final bob = testPubkeyFromSeed(3);
  final first = '34236:$creator:first';
  final second = '34236:$creator:second';

  CollaboratorInviteWarning warning(String address, String collaborator) =>
      CollaboratorInviteWarning(
        collaboratorPubkey: collaborator,
        creatorPubkey: creator,
        videoAddress: address,
      );

  group('showPublishWarnings', () {
    late _MockDmRepository repository;

    setUp(() => repository = _MockDmRepository());

    Future<void> show(
      WidgetTester tester,
      PublishResult result, {
      bool accountGone = false,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: NavigatorKeys.root,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: SizedBox()),
        ),
      );
      showPublishWarnings(
        result,
        inviteRepository: () => accountGone ? null : repository,
      );
      await tester.pumpAndSettle();
    }

    Future<void> retry(WidgetTester tester) async {
      await tester.tap(find.text(l10n.profileCollaboratorInviteRetryAction));
      await tester.pumpAndSettle();
    }

    for (final (name, result) in [
      (
        'success',
        PublishSuccess(
          inviteWarnings: [warning(first, alice), warning(second, bob)],
          audioReuseDegraded: true,
        ),
      ),
      (
        'failure after episodes went out',
        PublishError(
          PublishErrorKind.generic,
          inviteWarnings: [warning(first, alice), warning(second, bob)],
          audioReuseDegraded: true,
        ),
      ),
    ]) {
      testWidgets('shows both warnings of a $name, one after the other', (
        tester,
      ) async {
        await show(tester, result);

        expect(
          find.text(l10n.videoPublishCollaboratorInviteWarning(2)),
          findsOneWidget,
        );
        ScaffoldMessenger.of(
          tester.element(find.byType(SizedBox).first),
        ).hideCurrentSnackBar();
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.publishAudioReuseDegradedWarning),
          findsOneWidget,
        );
      });
    }

    testWidgets('shows the dropped sound of a scheduled post', (tester) async {
      await show(
        tester,
        PublishScheduled(
          eventId: 'e' * 64,
          publishAt: DateTime(2030),
          submitted: true,
          audioReuseDegraded: true,
        ),
      );

      expect(find.text(l10n.publishAudioReuseDegradedWarning), findsOneWidget);
    });

    testWidgets('shows nothing for a result without warnings', (tester) async {
      await show(tester, const PublishSuccess());

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('retries the invites of every episode at its own address', (
      tester,
    ) async {
      when(
        () => repository.retryPendingCollaboratorInvitesForVideo(
          videoAddress: first,
          collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
        ),
      ).thenAnswer(
        (_) async => const CollaboratorInviteRetrySummary(
          attemptedCount: 2,
          successCount: 1,
          failureCount: 1,
        ),
      );
      when(
        () => repository.retryPendingCollaboratorInvitesForVideo(
          videoAddress: second,
          collaboratorPubkeys: any(named: 'collaboratorPubkeys'),
        ),
      ).thenAnswer(
        (_) async => const CollaboratorInviteRetrySummary(
          attemptedCount: 1,
          successCount: 0,
          failureCount: 1,
        ),
      );
      await show(
        tester,
        PublishSuccess(
          inviteWarnings: [
            warning(first, alice),
            warning(second, alice),
            warning(first, bob),
          ],
        ),
      );

      await retry(tester);

      expect(
        verify(
          () => repository.retryPendingCollaboratorInvitesForVideo(
            videoAddress: first,
            collaboratorPubkeys: captureAny(named: 'collaboratorPubkeys'),
          ),
        ).captured,
        [
          [alice, bob],
        ],
      );
      expect(
        verify(
          () => repository.retryPendingCollaboratorInvitesForVideo(
            videoAddress: second,
            collaboratorPubkeys: captureAny(named: 'collaboratorPubkeys'),
          ),
        ).captured,
        [
          [alice],
        ],
      );
      // One failure of each episode.
      expect(
        find.text(l10n.videoPublishCollaboratorInviteWarning(2)),
        findsOneWidget,
      );
    });

    testWidgets('says a retry is unavailable once the account is gone', (
      tester,
    ) async {
      await show(
        tester,
        PublishSuccess(inviteWarnings: [warning(first, alice)]),
        accountGone: true,
      );

      await retry(tester);

      expect(
        find.text(l10n.profileCollaboratorInviteRetryUnavailable),
        findsOneWidget,
      );
    });
  });

  group('collaboratorInviteRetryResultMessage', () {
    for (final (name, failed, blocked, expected) in [
      (
        'transient failures before blocks',
        1,
        1,
        l10n.videoPublishCollaboratorInviteWarning(1),
      ),
      (
        'blocks when nothing else failed',
        0,
        1,
        l10n.profileCollaboratorInviteBlockedResult(1),
      ),
      (
        'delivery when every invite went out',
        0,
        0,
        l10n.profileCollaboratorInviteRetryResult(0),
      ),
    ]) {
      test('reports $name', () {
        expect(
          collaboratorInviteRetryResultMessage(
            l10n,
            CollaboratorInviteRetrySummary(
              attemptedCount: 3,
              successCount: 3 - failed - blocked,
              failureCount: failed,
              blockedCount: blocked,
            ),
          ),
          expected,
        );
      });
    }
  });
}
