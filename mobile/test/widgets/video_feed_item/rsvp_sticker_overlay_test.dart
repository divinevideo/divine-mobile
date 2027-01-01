// ABOUTME: Tests an RSVP sticker on a playing video: it shows who is coming and
// ABOUTME: takes the viewer's answer, telling them what became of it.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/notifications_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/rsvp_sticker_overlay.dart';
import 'package:rsvp_repository/rsvp_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_pubkeys.dart';

class _MockRsvpRepository extends Mock implements RsvpRepository {}

class _MockNotificationService extends Mock implements NotificationService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _Session extends NostrSession {
  _Session(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

final String _host = testPubkeyFromSeed(1);
final String _viewer = testPubkeyFromSeed(2);
final String _friend = testPubkeyFromSeed(3);
final String _address = '31923:$_host:skate-1';

final VideoStickerRegion _region = VideoStickerRegion(
  kind: VideoStickerKind.rsvp,
  target: _address,
  centerX: 0.5,
  centerY: 0.5,
  width: 0.8,
  height: 0.5,
  style: 'light',
  // 2099-06-01 14:00 UTC, well ahead of any test run.
  label: 'Skate session\n4084005600',
);

final VideoEvent _video = VideoEvent(
  id: 'd' * 64,
  pubkey: _host,
  createdAt: 1778120201,
  content: '',
  timestamp: DateTime.utc(2026),
  stickerRegions: [_region],
);

void main() {
  group(RsvpStickerOverlay, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockRsvpRepository repository;
    late _MockNotificationService notifications;
    late int interactions;
    late bool restricted;
    late Set<String> hidden;

    setUpAll(() {
      registerFallbackValue(RsvpStatus.accepted);
      registerFallbackValue(DateTime(2000));
      registerFallbackValue(const RsvpAttendance());
    });

    setUp(() {
      repository = _MockRsvpRepository();
      notifications = _MockNotificationService();
      interactions = 0;
      restricted = false;
      hidden = {};
      when(() => repository.isRestricted).thenAnswer((_) => restricted);
      // As the repository does: the blocks in force when asked, the viewer
      // always kept.
      when(() => repository.visible(any())).thenAnswer((invocation) {
        final everyone = invocation.positionalArguments.first as RsvpAttendance;
        return RsvpAttendance(
          going: [
            for (final pubkey in everyone.going)
              if (pubkey == _viewer || !hidden.contains(pubkey)) pubkey,
          ],
          countIsAtLeast: everyone.countIsAtLeast,
          ownStatus: everyone.ownStatus,
        );
      });
      when(() => repository.fetchAttendance(_address)).thenAnswer(
        (_) async => RsvpAttendance(going: [_friend]),
      );
      when(
        () => repository.respond(any(), status: any(named: 'status')),
      ).thenAnswer((_) async {});
      when(
        () => notifications.setReminder(
          id: any(named: 'id'),
          enabled: any(named: 'enabled'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          at: any(named: 'at'),
          payload: any(named: 'payload'),
        ),
      ).thenAnswer((_) async => ReminderToggle.scheduled);
    });

    NostrSessionReadiness ready(String pubkey) {
      final client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(pubkey);
      return NostrSessionReadiness.nostrReady(pubkey: pubkey, client: client);
    }

    Future<void> pump(
      WidgetTester tester, {
      NostrSessionReadiness? session,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            rsvpRepositoryProvider.overrideWithValue(repository),
            notificationServiceProvider.overrideWithValue(notifications),
            nostrSessionProvider.overrideWith(
              () => _Session(session ?? ready(_viewer)),
            ),
            for (final pubkey in [_viewer, _friend])
              fetchUserProfileProvider(
                pubkey,
              ).overrideWith((ref) async => null),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MockGoRouterProvider(
                goRouter: MockGoRouter(),
                child: Center(
                  child: SizedBox(
                    width: 300,
                    height: 240,
                    child: RsvpStickerOverlay(
                      region: _region,
                      video: _video,
                      data: SocialStickerData.ofRegion(_region)!,
                      isActive: true,
                      onInteraction: () => interactions++,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    group('renders', () {
      testWidgets('who is coming once it is read', (tester) async {
        await pump(tester);

        expect(find.text('Skate session'), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpButton), findsOneWidget);
      });

      testWidgets('whoever comes without a picture as on their profile', (
        tester,
      ) async {
        await pump(tester);

        expect(
          tester
              .widget<UserAvatarPlaceholder>(find.byType(UserAvatarPlaceholder))
              .tone,
          equals(userAvatarToneForSeed(_friend)),
        );
      });
    });

    group('blocks', () {
      void block(WidgetTester tester, String pubkey) {
        hidden.add(pubkey);
        ProviderScope.containerOf(
          tester.element(find.byType(RsvpStickerOverlay)),
        ).read(blocklistVersionProvider.notifier).increment();
      }

      testWidgets('leaves out who the viewer blocks at once, without reading '
          'again', (tester) async {
        await pump(tester);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);

        block(tester, _friend);
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsNothing);
        verify(() => repository.fetchAttendance(_address)).called(1);
      });

      testWidgets('keeps an answer on its way through a block, and sends it '
          'once', (tester) async {
        final sent = Completer<void>();
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenAnswer((_) => sent.future);
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();
        block(tester, _friend);
        await tester.pump();

        // Only the viewer is left, and the card still says they come.
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoingButton), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpButton), findsNothing);

        await tester.tap(find.text(l10n.videoStickerRsvpGoingButton));
        sent.complete();
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpGoingButton), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
        verify(
          () => repository.respond(_address, status: RsvpStatus.accepted),
        ).called(1);
        verify(() => repository.fetchAttendance(_address)).called(1);
      });
    });

    group('interactions', () {
      testWidgets('says the viewer comes and tells them a reminder is set', (
        tester,
      ) async {
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(interactions, equals(1));
        expect(find.text(l10n.videoStickerRsvpGoingButton), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(2)), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpJoined), findsOneWidget);
        verify(
          () => repository.respond(_address, status: RsvpStatus.accepted),
        ).called(1);
      });

      testWidgets('asks a signed-out viewer to sign in, and sends nothing', (
        tester,
      ) async {
        await pump(tester, session: const NostrSessionReadiness.signedOut());

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpSignIn), findsOneWidget);
        expect(interactions, isZero);
        verifyNever(
          () => repository.respond(any(), status: any(named: 'status')),
        );
      });

      testWidgets('keeps a protected minor out of the event', (tester) async {
        restricted = true;
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpUnavailable), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
        verifyNever(
          () => repository.respond(any(), status: any(named: 'status')),
        );
      });

      testWidgets('lets a protected minor take back an answer given before', (
        tester,
      ) async {
        when(() => repository.fetchAttendance(_address)).thenAnswer(
          (_) async => RsvpAttendance(
            going: [_viewer, _friend],
            ownStatus: RsvpStatus.accepted,
          ),
        );
        restricted = true;
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpGoingButton));
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpButton), findsOneWidget);
        verify(
          () => repository.respond(_address, status: RsvpStatus.declined),
        ).called(1);
      });

      testWidgets('takes the answer back and says joining is not available '
          'when the account may no longer join', (tester) async {
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenThrow(const RsvpRestrictedException('may not join'));
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpUnavailable), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpButton), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
      });

      testWidgets('takes the answer back and says so when it cannot be '
          'sent', (tester) async {
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenThrow(const RsvpException('no relay'));
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(find.text(l10n.videoStickerRsvpFailed), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpButton), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
      });

      testWidgets('takes the answer back and names the relay that kept it '
          'from being sent', (tester) async {
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenThrow(
          const RsvpException(
            'silent relay',
            gap: RelaysUnanswered(['wss://silent.example']),
          ),
        );
        await pump(tester);

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pump();

        expect(
          find.text(l10n.relaysUnansweredNothingChanged(1, 'silent.example')),
          findsOneWidget,
        );
        expect(find.text(l10n.relaysManageAction), findsOneWidget);
        expect(find.text(l10n.videoStickerRsvpFailed), findsNothing);
        expect(find.text(l10n.videoStickerRsvpGoing(1)), findsOneWidget);
      });

      testWidgets('takes the message back when the viewer answers again', (
        tester,
      ) async {
        final namesTheRelay = find.text(
          l10n.relaysUnansweredNothingChanged(1, 'silent.example'),
        );
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenThrow(
          const RsvpException(
            'silent relay',
            gap: RelaysUnanswered(['wss://silent.example']),
          ),
        );
        await pump(tester);
        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pumpAndSettle();
        expect(namesTheRelay, findsOneWidget);
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenAnswer((_) async {});

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoStickerRsvpGoing(2)), findsOneWidget);
        expect(namesTheRelay, findsNothing);
      });

      testWidgets('says at once why the next answer is not possible, in place '
          'of the relay message', (tester) async {
        final namesTheRelay = find.text(
          l10n.relaysUnansweredNothingChanged(1, 'silent.example'),
        );
        when(
          () => repository.respond(any(), status: any(named: 'status')),
        ).thenThrow(
          const RsvpException(
            'silent relay',
            gap: RelaysUnanswered(['wss://silent.example']),
          ),
        );
        await pump(tester);
        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pumpAndSettle();
        expect(namesTheRelay, findsOneWidget);
        restricted = true;

        await tester.tap(find.text(l10n.videoStickerRsvpButton));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoStickerRsvpUnavailable), findsOneWidget);
        expect(namesTheRelay, findsNothing);
      });
    });
  });
}
