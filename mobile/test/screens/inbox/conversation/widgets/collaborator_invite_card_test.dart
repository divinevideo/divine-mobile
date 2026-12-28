// ABOUTME: Widget tests for CollaboratorInviteCard: its chrome (border over
// ABOUTME: content, rounded clip, alignment) and that it shows nothing of a
// ABOUTME: video by an account the viewer hides.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show DmMessage, VideoEvent;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/dm/conversation/collaborator_invite_actions_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/collaborator_invite.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/screens/inbox/conversation/widgets/collaborator_invite_card.dart';
import 'package:openvine/services/collaborator_invite_parser.dart';
import 'package:openvine/services/collaborator_invite_state_store.dart';
import 'package:openvine/services/collaborator_response_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../../helpers/stored_relay_events.dart';
import '../../../../helpers/test_provider_overrides.dart';
import '../../../../helpers/test_pubkeys.dart';

class _MockCollaboratorInviteActionsCubit
    extends MockCubit<CollaboratorInviteActionsState>
    implements CollaboratorInviteActionsCubit {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockResponseService extends Mock
    implements CollaboratorResponseService {}

/// The accounts the viewer has blocked or muted, changeable mid-test.
class _HiddenAccounts extends Notifier<Set<String>> {
  @override
  Set<String> build() => const {};

  void hide(String pubkey) => state = {...state, pubkey};

  void unhide(String pubkey) => state = {...state}..remove(pubkey);
}

final _hiddenAccountsProvider = NotifierProvider<_HiddenAccounts, Set<String>>(
  _HiddenAccounts.new,
);

const _creatorPubkey =
    '1122334411223344112233441122334411223344112233441122334411223344';

const _testInvite = CollaboratorInvite(
  messageId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
  videoAddress: '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
  videoKind: 34236,
  creatorPubkey: _creatorPubkey,
  videoDTag: 'skate-loop',
  role: 'Collaborator',
  title: 'Skate loop',
);

void main() {
  late _MockCollaboratorInviteActionsCubit mockCubit;
  late _MockVideosRepository mockVideosRepository;
  late MockNostrClient mockNostrClient;

  setUpAll(() {
    registerFallbackValue(<String>[]);
  });

  setUp(() {
    mockCubit = _MockCollaboratorInviteActionsCubit();
    mockVideosRepository = _MockVideosRepository();
    mockNostrClient = createMockNostrService();

    when(() => mockCubit.state).thenReturn(
      const CollaboratorInviteActionsState(),
    );
    when(
      () => mockCubit.loadInvites(any()),
    ).thenReturn(null);
    when(
      () => mockVideosRepository.fetchVideoWithStatsForRouteId(
        any(),
        fallbackRouteIds: any(named: 'fallbackRouteIds'),
      ),
    ).thenAnswer((_) async => null);
  });

  Widget buildSubject({bool isSent = false}) {
    return ProviderScope(
      overrides: [
        nostrServiceProvider.overrideWithValue(mockNostrClient),
        videosRepositoryProvider.overrideWithValue(mockVideosRepository),
        hiddenAuthorFilterProvider.overrideWithValue((_) => false),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<CollaboratorInviteActionsCubit>.value(
            value: mockCubit,
            child: CollaboratorInviteCard(
              invite: _testInvite,
              isSent: isSent,
            ),
          ),
        ),
      ),
    );
  }

  group(CollaboratorInviteCard, () {
    group('card chrome', () {
      testWidgets(
        'clips content to rounded corners via Clip.antiAlias on the container',
        (tester) async {
          await tester.pumpWidget(buildSubject());
          await tester.pump();

          final container = tester.widget<Container>(
            find.descendant(
              of: find.byType(CollaboratorInviteCard),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.clipBehavior == Clip.antiAlias &&
                    w.decoration is BoxDecoration,
              ),
            ),
          );

          expect(container.clipBehavior, Clip.antiAlias);

          final decoration = container.decoration! as BoxDecoration;
          expect(
            decoration.borderRadius,
            BorderRadius.circular(16),
          );
        },
      );

      testWidgets(
        'foregroundDecoration has a border that paints over the video content',
        (tester) async {
          await tester.pumpWidget(buildSubject());
          await tester.pump();

          final container = tester.widget<Container>(
            find.descendant(
              of: find.byType(CollaboratorInviteCard),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Container &&
                    w.foregroundDecoration is BoxDecoration &&
                    (w.foregroundDecoration! as BoxDecoration).border != null,
              ),
            ),
          );

          final foreground = container.foregroundDecoration! as BoxDecoration;
          expect(foreground.border, isNotNull);
          expect(
            foreground.borderRadius,
            BorderRadius.circular(16),
          );
        },
      );

      testWidgets(
        'sent card aligns to end of row',
        (tester) async {
          await tester.pumpWidget(buildSubject(isSent: true));
          await tester.pump();

          final align = tester.widget<Align>(
            find.descendant(
              of: find.byType(CollaboratorInviteCard),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Align && w.alignment == AlignmentDirectional.centerEnd,
              ),
            ),
          );

          expect(align.alignment, AlignmentDirectional.centerEnd);
        },
      );

      testWidgets(
        'received card aligns to start of row',
        (tester) async {
          await tester.pumpWidget(buildSubject());
          await tester.pump();

          final align = tester.widget<Align>(
            find.descendant(
              of: find.byType(CollaboratorInviteCard),
              matching: find.byWidgetPredicate(
                (w) =>
                    w is Align &&
                    w.alignment == AlignmentDirectional.centerStart,
              ),
            ),
          );

          expect(align.alignment, AlignmentDirectional.centerStart);
        },
      );
    });

    group('a video by an account the viewer hides', () {
      final creator = testPubkeyFromSeed(2);
      const title = 'Hidden loop';
      final l10n = lookupAppLocalizations(const Locale('en'));
      final inlinePlayer = find.byKey(
        const ValueKey('collaborator_invite_inline_player'),
      );
      final thumbnail = find.byKey(
        const ValueKey('collaborator_invite_thumbnail'),
      );
      final coPostExplanation = find.text(
        l10n.inboxCollabInviteTimelineConsequence,
      );
      final playBadge = find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.playFill,
      );

      setUpAll(() => registerFallbackValue(<Filter>[]));

      // The inline player sits in a VisibilityDetector, whose default update
      // interval leaves a timer pending when the test ends.
      setUp(() {
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
      });

      // The invite as the conversation builds it, from the creator's DM.
      CollaboratorInvite invite({
        String? addressPubkey,
      }) => CollaboratorInviteParser.parse(
        DmMessage(
          id: 'e' * 64,
          conversationId: 'f' * 64,
          senderPubkey: creator,
          content: 'You were invited to collaborate.',
          createdAt: 1739350200,
          giftWrapId: 'a' * 64,
          tags: [
            const ['divine', 'collab-invite'],
            [
              'a',
              '34236:${addressPubkey ?? creator}:hidden-loop',
              'wss://relay.example',
            ],
            ['p', addressPubkey ?? creator],
            const ['role', 'Collaborator'],
            const ['title', title],
            const ['thumb', 'https://example.com/invite-thumb.jpg'],
          ],
        ),
      )!;

      // The card resolves the video through the real route lookup, which
      // keeps a hidden account's video so its detail screen can offer an
      // unblock.
      ProviderContainer containerWithVideoOnRelay() {
        final nostrClient = _MockNostrClient();
        answerQueriesFromStoredEvents(nostrClient, [
          Event.fromJson({
            'id': '7' * 64,
            'pubkey': creator,
            'created_at': 1739350100,
            'kind': 34236,
            'tags': [
              ['d', 'hidden-loop'],
              ['title', title],
              ['url', 'https://example.com/hidden-loop.mp4'],
              ['thumb', 'https://example.com/hidden-loop.jpg'],
            ],
            'content': '',
            'sig': '',
          }),
        ]);
        final container = ProviderContainer(
          overrides: [
            nostrServiceProvider.overrideWithValue(mockNostrClient),
            videosRepositoryProvider.overrideWith(
              (ref) => VideosRepository(
                nostrClient: nostrClient,
                visibilityPolicy: VideoVisibilityPolicy(
                  isAuthorBlocked: (pubkey) =>
                      ref.read(_hiddenAccountsProvider).contains(pubkey),
                ),
              ),
            ),
            hiddenAuthorFilterProvider.overrideWith(
              (ref) => ref.watch(_hiddenAccountsProvider).contains,
            ),
          ],
        );
        addTearDown(container.dispose);
        return container;
      }

      Future<void> pumpCard(
        WidgetTester tester,
        ProviderContainer container,
        CollaboratorInvite invite, {
        CollaboratorInviteActionsCubit? cubit,
        TextDirection textDirection = TextDirection.ltr,
        TextScaler textScaler = TextScaler.noScaling,
      }) async {
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => Directionality(
                textDirection: textDirection,
                child: MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                  child: child!,
                ),
              ),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                    value: cubit ?? mockCubit,
                    child: CollaboratorInviteCard(
                      invite: invite,
                      isSent: false,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('plays the video while its account is not hidden', (
        tester,
      ) async {
        await pumpCard(tester, containerWithVideoOnRelay(), invite());

        expect(inlinePlayer, findsOneWidget);
        expect(find.text(title), findsOneWidget);
        expect(coPostExplanation, findsOneWidget);
      });

      testWidgets('shows the video as unavailable', (tester) async {
        final container = containerWithVideoOnRelay();
        container.read(_hiddenAccountsProvider.notifier).hide(creator);

        await pumpCard(tester, container, invite());

        expect(inlinePlayer, findsNothing);
        expect(thumbnail, findsNothing);
        expect(playBadge, findsNothing);
        expect(coPostExplanation, findsNothing);
        expect(find.text(title), findsNothing);
        expect(find.text(l10n.notificationsVideoUnavailable), findsOneWidget);
      });

      testWidgets("matches the account whatever its pubkey's letter case", (
        tester,
      ) async {
        final upperCase = invite(addressPubkey: creator.toUpperCase());
        final container = containerWithVideoOnRelay();
        await pumpCard(tester, container, upperCase);
        expect(inlinePlayer, findsOneWidget);

        container.read(_hiddenAccountsProvider.notifier).hide(creator);
        await tester.pump();

        expect(inlinePlayer, findsNothing);
        expect(thumbnail, findsNothing);
        expect(find.text(title), findsNothing);
        expect(find.text(l10n.notificationsVideoUnavailable), findsOneWidget);
      });

      for (final (description, lookup) in [
        ('is still loading', () => Completer<VideoEvent?>().future),
        ('finds nothing', () async => null),
      ]) {
        testWidgets('shows none of the invite when its lookup $description', (
          tester,
        ) async {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              any(),
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer((_) => lookup());
          final container = ProviderContainer(
            overrides: [
              nostrServiceProvider.overrideWithValue(mockNostrClient),
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
              hiddenAuthorFilterProvider.overrideWith(
                (ref) => ref.watch(_hiddenAccountsProvider).contains,
              ),
            ],
          );
          addTearDown(container.dispose);
          await pumpCard(tester, container, invite());
          expect(thumbnail, findsOneWidget);
          expect(find.text(title), findsOneWidget);
          expect(coPostExplanation, findsOneWidget);

          container.read(_hiddenAccountsProvider.notifier).hide(creator);
          await tester.pump();

          expect(thumbnail, findsNothing);
          expect(find.text(title), findsNothing);
          expect(
            find.text(l10n.notificationsVideoUnavailable),
            findsOneWidget,
          );
        });
      }

      testWidgets('keeps its text inside the card on a small screen with '
          'large text', (tester) async {
        await tester.binding.setSurfaceSize(const Size(375, 667));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        final container = containerWithVideoOnRelay();
        container.read(_hiddenAccountsProvider.notifier).hide(creator);

        await pumpCard(
          tester,
          container,
          invite(),
          textScaler: const TextScaler.linear(3),
        );

        final preview = tester.getRect(
          find.byKey(const ValueKey('collaborator_invite_video_placeholder')),
        );
        for (final text in [
          l10n.inboxCollabInvitePreviewTitle,
          l10n.notificationsVideoUnavailable,
        ]) {
          final line = tester.getRect(find.text(text));
          expect(preview.expandToInclude(line), preview, reason: text);
        }
      });

      testWidgets('drops the video once its account is hidden', (
        tester,
      ) async {
        final container = containerWithVideoOnRelay();
        await pumpCard(tester, container, invite());
        expect(inlinePlayer, findsOneWidget);

        container.read(_hiddenAccountsProvider.notifier).hide(creator);
        await tester.pump();

        expect(inlinePlayer, findsNothing);
        expect(find.text(title), findsNothing);
        expect(find.text(l10n.notificationsVideoUnavailable), findsOneWidget);
      });

      testWidgets('plays the video again once its account is unhidden', (
        tester,
      ) async {
        final container = containerWithVideoOnRelay();
        container.read(_hiddenAccountsProvider.notifier).hide(creator);
        await pumpCard(tester, container, invite());
        expect(inlinePlayer, findsNothing);

        container.read(_hiddenAccountsProvider.notifier).unhide(creator);
        await tester.pump();
        await tester.pump();

        expect(inlinePlayer, findsOneWidget);
      });

      group('actions', () {
        final viewer = testPubkeyFromSeed(4);
        final coPost = find.text(l10n.inboxCollabInviteCoPostButton);
        final notMine = find.widgetWithText(
          DivineButton,
          l10n.inboxCollabInviteNotMineButton,
        );
        final acceptError = find.text(l10n.inboxCollabInviteAcceptError);
        late _MockResponseService responseService;
        late CollaboratorInviteStateStore store;

        setUpAll(() => registerFallbackValue(_testInvite));

        Future<CollaboratorInviteActionsCubit> actionsCubit({
          CollaboratorInviteState? stored,
        }) async {
          SharedPreferences.setMockInitialValues({});
          store = CollaboratorInviteStateStore(
            prefs: await SharedPreferences.getInstance(),
          );
          if (stored != null) {
            await store.setState(
              videoAddress: invite().videoAddress,
              creatorPubkey: creator,
              collaboratorPubkey: viewer,
              state: stored,
            );
          }
          responseService = _MockResponseService();
          final cubit = CollaboratorInviteActionsCubit(
            stateStore: store,
            responseService: responseService,
            currentUserPubkey: viewer,
          );
          addTearDown(cubit.close);
          return cubit;
        }

        CollaboratorInviteState storedState() => store.getState(
          videoAddress: invite().videoAddress,
          creatorPubkey: creator,
          collaboratorPubkey: viewer,
        );

        Future<void> settle(WidgetTester tester) async {
          await tester.runAsync(pumpEventQueue);
          await tester.pump();
        }

        testWidgets('offer only Not mine, which still ignores the invite', (
          tester,
        ) async {
          final cubit = await actionsCubit();
          final container = containerWithVideoOnRelay();
          container.read(_hiddenAccountsProvider.notifier).hide(creator);
          await pumpCard(tester, container, invite(), cubit: cubit);

          expect(coPost, findsNothing);
          expect(notMine, findsOneWidget);

          await tester.ensureVisible(notMine);
          await tester.pump();
          await tester.tap(notMine);
          await settle(tester);

          expect(storedState(), CollaboratorInviteState.ignored);
          expect(
            find.text(l10n.inboxCollabInviteIgnoredStatus),
            findsOneWidget,
          );
          expect(notMine, findsNothing);
        });

        testWidgets('offer Co-post again once the account is unhidden', (
          tester,
        ) async {
          final cubit = await actionsCubit();
          final container = containerWithVideoOnRelay();
          container.read(_hiddenAccountsProvider.notifier).hide(creator);
          await pumpCard(tester, container, invite(), cubit: cubit);
          expect(coPost, findsNothing);

          container.read(_hiddenAccountsProvider.notifier).unhide(creator);
          await tester.pump();
          await tester.pump();

          expect(coPost, findsOneWidget);
          expect(notMine, findsOneWidget);
        });

        group('when the account is hidden while a co-post is sending', () {
          late Completer<CollaboratorResponseResult> response;

          Future<ProviderContainer> hideMidCoPost(WidgetTester tester) async {
            final cubit = await actionsCubit();
            response = Completer();
            when(
              () => responseService.acceptInvite(any()),
            ).thenAnswer((_) => response.future);
            final container = containerWithVideoOnRelay();
            await pumpCard(tester, container, invite(), cubit: cubit);
            await tester.ensureVisible(coPost);
            await tester.pump();
            await tester.tap(coPost);
            await settle(tester);
            expect(storedState(), CollaboratorInviteState.accepting);

            container.read(_hiddenAccountsProvider.notifier).hide(creator);
            await tester.pump();
            return container;
          }

          testWidgets('keep Not mine disabled, then show Accepted', (
            tester,
          ) async {
            await hideMidCoPost(tester);

            expect(coPost, findsNothing);
            expect(tester.widget<DivineButton>(notMine).onPressed, isNull);

            response.complete(CollaboratorResponseResult.success('a' * 64));
            await settle(tester);

            expect(
              find.text(l10n.inboxCollabInviteAcceptedStatus),
              findsOneWidget,
            );
            expect(notMine, findsNothing);
          });

          testWidgets('drop the retry prompt if it fails until the account is '
              'unhidden', (tester) async {
            final container = await hideMidCoPost(tester);

            response.complete(
              const CollaboratorResponseResult.failure('offline'),
            );
            await settle(tester);

            expect(storedState(), CollaboratorInviteState.failed);
            expect(acceptError, findsNothing);
            expect(coPost, findsNothing);
            expect(tester.widget<DivineButton>(notMine).onPressed, isNotNull);

            container.read(_hiddenAccountsProvider.notifier).unhide(creator);
            await tester.pump();
            await tester.pump();

            expect(acceptError, findsOneWidget);
            expect(coPost, findsOneWidget);
          });
        });

        for (final (stored, status) in [
          (
            CollaboratorInviteState.accepted,
            l10n.inboxCollabInviteAcceptedStatus,
          ),
          (
            CollaboratorInviteState.ignored,
            l10n.inboxCollabInviteIgnoredStatus,
          ),
        ]) {
          testWidgets('give way to $status on an answered invite', (
            tester,
          ) async {
            final cubit = await actionsCubit(stored: stored);
            final container = containerWithVideoOnRelay();
            container.read(_hiddenAccountsProvider.notifier).hide(creator);
            await pumpCard(tester, container, invite(), cubit: cubit);

            expect(find.text(status), findsOneWidget);
            expect(coPost, findsNothing);
            expect(notMine, findsNothing);
          });
        }

        for (final textDirection in TextDirection.values) {
          testWidgets(
            'give Not mine the full row with large ${textDirection.name} text',
            (tester) async {
              final cubit = await actionsCubit();
              final container = containerWithVideoOnRelay();
              container.read(_hiddenAccountsProvider.notifier).hide(creator);
              await pumpCard(
                tester,
                container,
                invite(),
                cubit: cubit,
                textDirection: textDirection,
                textScaler: const TextScaler.linear(2),
              );

              final preview = tester.getRect(
                find.byKey(
                  const ValueKey('collaborator_invite_video_placeholder'),
                ),
              );
              final button = tester.getRect(notMine);
              expect(button.left, preview.left + 12);
              expect(button.right, preview.right - 12);
              expect(tester.takeException(), isNull);
            },
          );
        }
      });
    });
  });
}
