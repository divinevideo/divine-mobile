import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/collab_room/collab_room_service.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_room_card.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_sample_fan.dart';
import 'package:openvine/widgets/video_recorder/modes/together/video_recorder_together_stack.dart';

import '../../../../collab_room/view/collab_room_test_fixtures.dart';
import '../../../../helpers/test_provider_overrides.dart';

class _MockCollabRoomService extends Mock implements CollabRoomService {}

void main() {
  group(VideoRecorderTogetherStack, () {
    late _MockCollabRoomService service;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      service = _MockCollabRoomService();
    });

    /// Pumps the tab on a router whose room screen only names its room.
    Future<void> pump(
      WidgetTester tester, {
      String? hostName,
      TextScaler textScaler = TextScaler.noScaling,
    }) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) =>
                const Scaffold(body: VideoRecorderTogetherStack()),
          ),
          GoRoute(
            path: RoutePaths.collabRoom,
            builder: (_, state) =>
                Text('room ${state.pathParameters['roomId']}'),
          ),
        ],
      );
      addTearDown(router.dispose);
      final profile = hostName == null
          ? null
          : UserProfile(
              pubkey: author,
              rawData: const {},
              createdAt: DateTime(2026),
              eventId: '5' * 64,
              displayName: hostName,
            );
      await tester.pumpWidget(
        testProviderScope(
          additionalOverrides: [
            collabRoomServiceProvider.overrideWithValue(service),
            userProfileReactiveProvider(
              author,
            ).overrideWith((_) => Stream.value(profile)),
            userProfileReactiveProvider(
              sam,
            ).overrideWith((_) => Stream.value(null)),
          ],
          child: MaterialApp.router(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: textScaler),
              child: child!,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
    }

    void stubRooms(List<CollabRoom> rooms) => when(
      service.watchRooms,
    ).thenAnswer((_) => Stream.value(rooms));

    group('renders', () {
      testWidgets('sample videos, the explainer and the invite button', (
        tester,
      ) async {
        stubRooms(const []);
        await pump(tester);

        expect(find.byType(TogetherSampleFan), findsOneWidget);
        expect(find.text(l10n.collabRoomLobbyTitle), findsOneWidget);
        expect(find.text(l10n.collabRoomLobbyBody), findsOneWidget);
        expect(find.text(l10n.collabRoomLobbyInvite), findsOneWidget);
        expect(find.byType(TogetherRoomCard), findsNothing);
      });

      testWidgets('close and tips like the filming modes', (tester) async {
        stubRooms(const []);
        await pump(tester);

        expect(
          find.bySemanticsIdentifier(SemanticIds.cameraCloseButton),
          findsOneWidget,
        );
        expect(
          find.bySemanticsIdentifier(SemanticIds.cameraTipsButton),
          findsOneWidget,
        );
      });

      testWidgets('everything on a small phone with a large font', (
        tester,
      ) async {
        tester.view
          ..physicalSize = const Size(320, 480)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        stubRooms([
          twoPersonRoom(owner: sam),
          twoPersonRoom(owner: author, id: '1' * 32),
        ]);
        await pump(tester, textScaler: const TextScaler.linear(2));

        expect(tester.takeException(), isNull);
        expect(find.text(l10n.collabRoomLobbyInvite).hitTestable(), findsOne);
      });

      testWidgets('the rooms the account is in', (tester) async {
        when(service.watchRooms).thenAnswer(
          (_) => Stream.value([
            twoPersonRoom(owner: author),
            twoPersonRoom(owner: sam, id: '1' * 32),
          ]),
        );
        await pump(tester);

        expect(find.text(l10n.collabRoomLobbyBodyShort), findsOneWidget);
        expect(find.text(l10n.collabRoomTileHosting), findsOneWidget);
        expect(find.text(l10n.collabRoomTileGuest), findsOneWidget);
        // The host waits for the guest; the guest is the one invited.
        expect(find.text(l10n.collabRoomPhaseLobby), findsOneWidget);
        expect(find.text(l10n.collabRoomTileInvited), findsOneWidget);
      });

      testWidgets("a friend's room under its host's name", (tester) async {
        stubRooms([twoPersonRoom(owner: sam)]);
        await pump(tester, hostName: 'Zoe');

        expect(find.text(l10n.collabRoomTileOwner('Zoe')), findsOneWidget);
        expect(find.text(l10n.collabRoomTileGuest), findsNothing);
      });

      testWidgets('an invited guest as invited, not as waiting for others', (
        tester,
      ) async {
        when(service.watchRooms).thenAnswer(
          (_) => Stream.value([twoPersonRoom(owner: sam)]),
        );
        await pump(tester);

        expect(find.text(l10n.collabRoomTileInvited), findsOneWidget);
        expect(find.text(l10n.collabRoomJoinButton), findsOneWidget);
        expect(find.text(l10n.collabRoomPhaseLobby), findsNothing);
      });

      testWidgets('a host whose guest joined as ready to start', (
        tester,
      ) async {
        when(service.watchRooms).thenAnswer(
          (_) => Stream.value([
            twoPersonRoom(
              owner: author,
              samStatus: CollabRoomMemberStatus.joined,
            ),
          ]),
        );
        await pump(tester);

        expect(find.text(l10n.collabRoomPhaseReady), findsOneWidget);
        expect(find.text(l10n.collabRoomPhaseLobby), findsNothing);
      });

      testWidgets('a guest who joined as waiting for the host', (
        tester,
      ) async {
        when(service.watchRooms).thenAnswer(
          (_) => Stream.value([
            twoPersonRoom(
              owner: sam,
              samStatus: CollabRoomMemberStatus.joined,
            ),
          ]),
        );
        await pump(tester);

        expect(find.text(l10n.collabRoomPhaseWaitingForHost), findsOneWidget);
        expect(find.text(l10n.collabRoomJoinButton), findsNothing);
        expect(find.text(l10n.collabRoomPhaseLobby), findsNothing);
      });

      testWidgets('how many parts a room that is filming has', (tester) async {
        when(service.watchRooms).thenAnswer(
          (_) => Stream.value([
            twoPersonRoom(
              owner: sam,
              phase: CollabRoomPhase.recording,
              samStatus: CollabRoomMemberStatus.joined,
            ),
          ]),
        );
        await pump(tester);

        expect(find.text(l10n.collabRoomTilePartsIn('0', '2')), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('opens a tapped room without answering its invite', (
        tester,
      ) async {
        final invite = twoPersonRoom(owner: sam);
        stubRooms([invite]);
        await pump(tester);
        await tester.ensureVisible(find.byType(TogetherRoomCard));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.collabRoomTileInvited));
        await tester.pumpAndSettle();

        expect(find.text('room $roomId'), findsOneWidget);
        verifyNever(() => service.join(invite));
      });

      testWidgets('joins an invite and goes into the room', (tester) async {
        final invite = twoPersonRoom(owner: sam);
        final answer = Completer<void>();
        stubRooms([invite]);
        when(() => service.join(invite)).thenAnswer((_) => answer.future);
        await pump(tester);
        await tester.ensureVisible(find.byType(TogetherRoomCard));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.collabRoomJoinButton));
        await tester.pump();
        expect(find.text('room $roomId'), findsNothing);

        answer.complete();
        await tester.pumpAndSettle();
        expect(find.text('room $roomId'), findsOneWidget);
        verify(() => service.join(invite)).called(1);
      });

      testWidgets('opens the room once when it is tapped while joining', (
        tester,
      ) async {
        final invite = twoPersonRoom(owner: sam);
        final answer = Completer<void>();
        stubRooms([invite]);
        when(() => service.join(invite)).thenAnswer((_) => answer.future);
        await pump(tester);
        await tester.ensureVisible(find.byType(TogetherRoomCard));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.collabRoomJoinButton));
        await tester.pump();
        await tester.tap(find.text(l10n.collabRoomTileInvited));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        answer.complete();
        await tester.pumpAndSettle();

        expect(
          find.text('room $roomId', skipOffstage: false),
          findsOneWidget,
        );
      });

      testWidgets('stays and says so when joining failed', (tester) async {
        final invite = twoPersonRoom(owner: sam);
        stubRooms([invite]);
        when(
          () => service.join(invite),
        ).thenThrow(const CollabRoomException('offline'));
        await pump(tester);
        await tester.ensureVisible(find.byType(TogetherRoomCard));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.collabRoomJoinButton));
        await tester.pump();

        expect(find.text(l10n.collabRoomActionFailed), findsOneWidget);
        expect(find.text('room $roomId'), findsNothing);
        expect(find.text(l10n.collabRoomJoinButton), findsOneWidget);
      });
    });
  });
}
