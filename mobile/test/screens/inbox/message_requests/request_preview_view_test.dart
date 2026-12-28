// ABOUTME: Widget tests for RequestPreviewView.
// ABOUTME: Verifies rendering of profile info, action buttons, message count,
// ABOUTME: and navigation to profile view, conversation, and decline action.

import 'package:bloc_test/bloc_test.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/collaborator_invite_actions_cubit.dart';
import 'package:openvine/blocs/dm/message_requests/message_request_actions_cubit.dart';
import 'package:openvine/blocs/dm/message_requests/request_preview_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/collaborator_invite.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/app_router.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/conversation/widgets/collaborator_invite_card.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/inbox/message_requests/request_preview_view.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/string_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../helpers/finders.dart';
import '../../../helpers/go_router.dart';
import '../../../helpers/retired_key_custody.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockMessageRequestActionsCubit
    extends MockCubit<MessageRequestActionsState>
    implements MessageRequestActionsCubit {}

class _MockRequestPreviewCubit extends MockCubit<RequestPreviewState>
    implements RequestPreviewCubit {}

class _MockCollaboratorInviteActionsCubit
    extends MockCubit<CollaboratorInviteActionsState>
    implements CollaboratorInviteActionsCubit {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockAuthService extends MockAuthService {
  _MockAuthService(this._pubkey) {
    when(() => authState).thenReturn(AuthState.authenticated);
    when(
      () => authStateStream,
    ).thenAnswer((_) => const Stream<AuthState>.empty());
  }
  final String _pubkey;

  @override
  String? get currentPublicKeyHex => _pubkey;
}

void main() {
  const currentPubkey =
      'aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd';
  const otherPubkey =
      '1122334411223344112233441122334411223344112233441122334411223344';
  const conversationId =
      'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
  const fallbackInvite = CollaboratorInvite(
    messageId:
        'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
    videoAddress: '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
    videoKind: 34236,
    creatorPubkey: otherPubkey,
    videoDTag: 'skate-loop',
    role: 'Collaborator',
  );
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(RequestPreviewView, () {
    late _MockMessageRequestActionsCubit mockActionsCubit;
    late _MockRequestPreviewCubit mockPreviewCubit;
    late _MockCollaboratorInviteActionsCubit mockInviteActionsCubit;
    late _MockVideosRepository mockVideosRepository;
    late MockNostrClient mockNostrClient;
    late _MockAuthService mockAuthService;
    late MockGoRouter mockGoRouter;
    late UserProfile testProfile;

    setUpAll(() {
      registerFallbackValue(fallbackInvite);
      registerFallbackValue(<String>[]);
    });

    setUp(() {
      mockActionsCubit = _MockMessageRequestActionsCubit();
      mockPreviewCubit = _MockRequestPreviewCubit();
      mockInviteActionsCubit = _MockCollaboratorInviteActionsCubit();
      mockVideosRepository = _MockVideosRepository();
      mockNostrClient = createMockNostrService();
      mockAuthService = _MockAuthService(currentPubkey);
      mockGoRouter = MockGoRouter();

      // Default to the settled success status: the action buttons read this
      // after awaiting to decide whether to confirm-and-pop or surface an
      // error. Individual tests override it for the error / in-flight paths.
      when(() => mockActionsCubit.state).thenReturn(
        const MessageRequestActionsState(
          status: MessageRequestActionsStatus.success,
        ),
      );

      when(() => mockPreviewCubit.state).thenReturn(
        const RequestPreviewState(
          status: RequestPreviewStatus.loaded,
          messageCount: 3,
          participantPubkeys: [otherPubkey],
        ),
      );

      when(() => mockPreviewCubit.conversationId).thenReturn(conversationId);
      when(
        () => mockInviteActionsCubit.state,
      ).thenReturn(const CollaboratorInviteActionsState());
      when(
        () => mockInviteActionsCubit.acceptInvite(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockInviteActionsCubit.ignoreInvite(any()),
      ).thenAnswer((_) async {});
      when(
        () => mockVideosRepository.fetchVideoWithStatsForRouteId(
          any(),
          fallbackRouteIds: any(named: 'fallbackRouteIds'),
        ),
      ).thenAnswer((_) async => null);

      testProfile = UserProfile(
        pubkey: otherPubkey,
        displayName: 'TestUser',
        rawData: const {},
        createdAt: DateTime.now(),
        eventId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
      );
    });

    Widget buildSubject({
      RequestPreviewState? previewState,
      List<Override> extraOverrides = const [],
    }) {
      if (previewState != null) {
        when(() => mockPreviewCubit.state).thenReturn(previewState);
      }

      return testMaterialApp(
        mockAuthService: mockAuthService,
        mockNostrService: mockNostrClient,
        additionalOverrides: [
          goRouterProvider.overrideWithValue(mockGoRouter),
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          userProfileReactiveProvider(
            otherPubkey,
          ).overrideWith((ref) => Stream.value(testProfile)),
          ...extraOverrides,
        ],
        home: MockGoRouterProvider(
          goRouter: mockGoRouter,
          child: MultiBlocProvider(
            providers: [
              BlocProvider<RequestPreviewCubit>.value(value: mockPreviewCubit),
              BlocProvider<MessageRequestActionsCubit>.value(
                value: mockActionsCubit,
              ),
              BlocProvider<CollaboratorInviteActionsCubit>.value(
                value: mockInviteActionsCubit,
              ),
            ],
            child: const RequestPreviewView(),
          ),
        ),
      );
    }

    // #7486. These counts had never rendered. The widget read them off the
    // profile object, whose REST counts are only ever populated by the
    // people-search shape (never written to the cache this screen reads) and
    // whose Kind 0 fallback read `rawData` for keys the archive importer writes
    // as tags. Both were structurally null, so the line was dead. Counts now
    // come from the `profile_statistics` store.
    group('stats line', () {
      Widget buildStatsSubject(
        ProfileStats? stats, {
        bool vanished = false,
        SharedPreferences? prefs,
      }) {
        return testMaterialApp(
          mockAuthService: mockAuthService,
          mockNostrService: mockNostrClient,
          mockSharedPreferences: prefs,
          additionalOverrides: [
            goRouterProvider.overrideWithValue(mockGoRouter),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            userProfileReactiveProvider(
              otherPubkey,
            ).overrideWith((ref) => Stream.value(testProfile)),
            userProfileStatsReactiveProvider(
              otherPubkey,
            ).overrideWith((ref) => Stream.value(stats)),
            profileVanishedProvider(
              otherPubkey,
            ).overrideWith((ref) => vanished),
          ],
          home: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<RequestPreviewCubit>.value(
                  value: mockPreviewCubit,
                ),
                BlocProvider<MessageRequestActionsCubit>.value(
                  value: mockActionsCubit,
                ),
                BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                ),
              ],
              child: const RequestPreviewView(),
            ),
          ),
        );
      }

      // The skeleton shimmer animates forever, so `pumpAndSettle` would time
      // out. Pump explicitly instead.
      Future<void> pumpStats(WidgetTester tester, Widget subject) async {
        await tester.pumpWidget(subject);
        await tester.pump();
        await tester.pump();
      }

      ProfileStats statsWith({
        int? followers,
        int videoCount = 0,
        int totalViews = 0,
      }) => ProfileStats(
        pubkey: otherPubkey,
        followers: followers,
        videoCount: videoCount,
        totalViews: totalViews,
      );

      // The regression guard: on the pre-fix build the widget ignored
      // ProfileStats entirely and rendered no counts at all, so this fails
      // without the source change rather than merely re-asserting it.
      testWidgets('renders the follower count from ProfileStats', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        try {
          await pumpStats(
            tester,
            buildStatsSubject(statsWith(followers: 2100)),
          );

          final followerText = l10n.messageRequestFollowersCount(2100, '2.1K');
          expect(
            find.textContaining(followerText, findRichText: true),
            findsOneWidget,
          );
          expect(find.bySemanticsLabel(followerText), findsOneWidget);
        } finally {
          semantics.dispose();
        }
      });

      testWidgets('renders the video count from ProfileStats', (tester) async {
        await pumpStats(tester, buildStatsSubject(statsWith(videoCount: 15)));

        expect(
          find.textContaining(
            l10n.messageRequestVideosCount(15, '15'),
            findRichText: true,
          ),
          findsOneWidget,
        );
      });

      // A zero is indistinguishable from "never indexed" and from a stats
      // outage — funnelcake collapses a ClickHouse failure into zeros behind
      // an HTTP 200 — so it is withheld, matching the repository's own
      // follower/following guard.
      testWidgets('omits the video count when it is zero', (tester) async {
        await pumpStats(tester, buildStatsSubject(statsWith(followers: 5)));

        expect(
          find.textContaining(
            l10n.messageRequestVideosCount(0, '0'),
            findRichText: true,
          ),
          findsNothing,
        );
      });

      // Null followers means "not known yet", never zero.
      testWidgets('omits the follower count when it is null', (tester) async {
        await pumpStats(tester, buildStatsSubject(statsWith(videoCount: 3)));

        expect(
          find.textContaining(
            l10n.messageRequestFollowersCount(0, '0'),
            findRichText: true,
          ),
          findsNothing,
        );
      });

      testWidgets('omits the follower count when it is zero', (tester) async {
        await pumpStats(
          tester,
          buildStatsSubject(statsWith(followers: 0, videoCount: 3)),
        );

        expect(
          find.textContaining(
            l10n.messageRequestFollowersCount(0, '0'),
            findRichText: true,
          ),
          findsNothing,
        );
      });

      testWidgets('renders loops when the viewer shows total loops', (
        tester,
      ) async {
        await pumpStats(
          tester,
          buildStatsSubject(statsWith(videoCount: 3, totalViews: 250)),
        );

        expect(
          find.textContaining(
            l10n.videoFeedLoopCountLine(
              StringUtils.formatCompactNumber(250),
              250,
            ),
            findRichText: true,
          ),
          findsOneWidget,
        );
      });

      // A zero is not data, so it is withheld like a missing count. The videos
      // part is the control that proves the line rendered; `statsWith`
      // defaults the loops total to zero.
      testWidgets('omits loops when the total is zero', (tester) async {
        await pumpStats(tester, buildStatsSubject(statsWith(videoCount: 3)));

        expect(
          find.textContaining(
            l10n.messageRequestVideosCount(3, '3'),
            findRichText: true,
          ),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            l10n.videoFeedLoopCountLine('0', 0),
            findRichText: true,
          ),
          findsNothing,
        );
      });

      testWidgets('follows the total-loops setting while mounted', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await pumpStats(
          tester,
          buildStatsSubject(
            statsWith(videoCount: 3, totalViews: 250),
            prefs: prefs,
          ),
        );
        final settings = ProviderScope.containerOf(
          tester.element(find.byType(RequestPreviewView)),
        ).read(statsVisibilityPreferencesProvider);
        final loopsText = l10n.videoFeedLoopCountLine(
          StringUtils.formatCompactNumber(250),
          250,
        );
        expect(
          find.textContaining(loopsText, findRichText: true),
          findsOneWidget,
        );

        await tester.runAsync(() => settings.setShowTotalLoops(false));
        await tester.pump();
        expect(
          find.textContaining(loopsText, findRichText: true),
          findsNothing,
        );

        await tester.runAsync(() => settings.setShowTotalLoops(true));
        await tester.pump();
        expect(
          find.textContaining(loopsText, findRichText: true),
          findsOneWidget,
        );
      });

      // The sender is never the viewer, so there is no owner exemption: the
      // viewer's choice is the only thing that decides.
      testWidgets('omits loops when the viewer hides total loops', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({
          StatsVisibilityPreferences.showTotalLoopsKey: false,
          StatsVisibilityPreferences.showVideoLoopsKey: false,
          StatsVisibilityPreferences.showPublishedDateKey: false,
        });
        final prefs = await SharedPreferences.getInstance();
        await pumpStats(
          tester,
          buildStatsSubject(
            statsWith(videoCount: 3, totalViews: 250),
            prefs: prefs,
          ),
        );

        expect(
          find.textContaining(
            l10n.videoFeedLoopCountLine(
              StringUtils.formatCompactNumber(250),
              250,
            ),
            findRichText: true,
          ),
          findsNothing,
        );
      });

      // An ICU plural fuses its numeral and its noun, so there is no numeral
      // to swap for a dash the way the profile header's columns do. The line
      // shimmers, then gives up.
      testWidgets('hides the line once the skeleton times out', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        try {
          await pumpStats(tester, buildStatsSubject(null));

          // A placeholder line stands in while the counts are still arriving.
          final placeholderFollowers = l10n.messageRequestFollowersCount(
            99,
            '99',
          );
          final placeholderVideos = l10n.messageRequestVideosCount(99, '99');
          expect(
            find.textContaining(placeholderFollowers, findRichText: true),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(
              '$placeholderFollowers \u2022 $placeholderVideos',
            ),
            findsNothing,
          );

          await tester.pump(const Duration(seconds: 8));

          // Once the store has plainly not answered, the line goes rather than
          // shimmering forever or degrading to a dash it cannot pluralise.
          expect(
            find.textContaining(placeholderFollowers, findRichText: true),
            findsNothing,
          );
          expect(
            find.textContaining(placeholderVideos, findRichText: true),
            findsNothing,
          );
        } finally {
          semantics.dispose();
        }
      });

      // Matches the avatar/handle suppression: a vanished account shows no
      // counts, and does not shimmer waiting for counts that never arrive.
      testWidgets('renders no stats for a vanished account', (tester) async {
        await pumpStats(
          tester,
          buildStatsSubject(
            statsWith(followers: 2100, videoCount: 9),
            vanished: true,
          ),
        );

        expect(
          find.textContaining(
            l10n.messageRequestFollowersCount(2100, '2.1K'),
            findRichText: true,
          ),
          findsNothing,
        );
        expect(
          find.textContaining(
            l10n.messageRequestVideosCount(9, '9'),
            findRichText: true,
          ),
          findsNothing,
        );
      });
    });

    // #6416. This screen is where an inbound-first moderation notice is first
    // seen, and it offered "Decline and remove" against an unidentified
    // "Adjective Animal N" — moderation recognition never reached the requests
    // flow, and neither moderation key has a kind-0 the app can read.
    group('moderation identity', () {
      Widget buildModerationSubject(
        String counterparty, {
        List<Override> extraOverrides = const [],
        UserProfile? profile,
        bool isRemovalProtected = false,
        RequestPreviewCubit? previewCubit,
      }) {
        when(() => mockPreviewCubit.state).thenReturn(
          RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [counterparty],
            isRemovalProtected: isRemovalProtected,
          ),
        );

        return testMaterialApp(
          mockAuthService: mockAuthService,
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            goRouterProvider.overrideWithValue(mockGoRouter),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            userProfileReactiveProvider(
              counterparty,
            ).overrideWith((ref) => Stream.value(profile)),
            ...extraOverrides,
          ],
          home: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<RequestPreviewCubit>.value(
                  value: previewCubit ?? mockPreviewCubit,
                ),
                BlocProvider<MessageRequestActionsCubit>.value(
                  value: mockActionsCubit,
                ),
                BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                ),
              ],
              child: const RequestPreviewView(),
            ),
          ),
        );
      }

      testWidgets('a retired moderation request identifies itself as Divine', (
        tester,
      ) async {
        final retired = kLegacyModerationPubkeys.first;

        await tester.pumpWidget(buildModerationSubject(retired));
        await tester.pumpAndSettle();

        // Header, the name under the avatar, and the "wants to message you"
        // sentence all read from the same resolved name.
        expect(find.text(l10n.inboxSupportRowTitle), findsWidgets);
        expect(
          find.textContaining(UserProfile.defaultDisplayNameFor(retired)),
          findsNothing,
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.divineMark,
            description: 'bundled Divine mark',
          ),
          findsOneWidget,
        );
      });

      // Official branding follows recorded custody (#9963). Removal and the
      // closed notice are safety behaviors and hold for every custody.
      group('by recorded custody (#9963)', () {
        final retired = shippedRetiredKey;
        const claimedNip05 = 'moderation@looks-official.example';

        Finder moderationMarkFinder() => find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.divineMark,
          description: 'bundled Divine mark',
        );

        Future<void> pumpPreviewFor(
          WidgetTester tester,
          RetiredKeyCustody custody,
        ) async {
          await tester.pumpWidget(
            buildModerationSubject(
              retired,
              extraOverrides: [retiredKeyCustody(custody)],
              // The key's holder controls its kind-0, so the test gives it one
              // that tries to look official.
              profile: UserProfile(
                pubkey: retired,
                displayName: 'Looks Official',
                picture: 'https://example.invalid/looks-official.png',
                nip05: claimedNip05,
                rawData: const {},
                createdAt: DateTime(2026),
                eventId: 'c' * 64,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        for (final custody in keptCustodies) {
          testWidgets("${custody.name}: keeps Divine's name and mark", (
            tester,
          ) async {
            await pumpPreviewFor(tester, custody);

            expect(find.text(l10n.inboxSupportRowTitle), findsWidgets);
            expect(moderationMarkFinder(), findsOneWidget);
            expect(find.text(l10n.dmFormerModerationAccountName), findsNothing);
          });
        }

        for (final custody in withdrawnCustodies) {
          testWidgets('${custody.name}: neutral label, no mark, no '
              'picture', (tester) async {
            await pumpPreviewFor(tester, custody);

            expect(
              find.text(l10n.dmFormerModerationAccountName),
              findsWidgets,
            );
            expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
            expect(find.text('Looks Official'), findsNothing);
            expect(moderationMarkFinder(), findsNothing);
            expect(
              tester.widget<UserAvatar>(find.byType(UserAvatar).first).imageUrl,
              isNull,
            );
          });
        }

        for (final custody in keptCustodies) {
          testWidgets('${custody.name}: shows the NIP-05 the key published', (
            tester,
          ) async {
            await pumpPreviewFor(tester, custody);

            expect(find.text(claimedNip05), findsOneWidget);
          });
        }

        for (final custody in withdrawnCustodies) {
          testWidgets('${custody.name}: hides the NIP-05 its holder chose', (
            tester,
          ) async {
            await pumpPreviewFor(tester, custody);

            expect(find.text(claimedNip05), findsNothing);
          });
        }

        for (final custody in RetiredKeyCustody.values) {
          testWidgets('${custody.name}: still closed', (tester) async {
            await pumpPreviewFor(tester, custody);

            expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
          });
        }
      });

      testWidgets('an ordinary request is untouched', (tester) async {
        await tester.pumpWidget(buildModerationSubject(otherPubkey));
        await tester.pumpAndSettle();

        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsWidgets,
        );
        expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
      });

      // #6971. Removal here is permanent — it writes a tombstone that
      // suppresses relay replay for the account's lifetime — and the notice is
      // the user's only copy of why they were actioned. Which conversations
      // are protected is the repository's answer, which the cubit carries.
      testWidgets('a notice the repository protects offers no removal', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildModerationSubject(
            kLegacyModerationPubkeys.first,
            isRemovalProtected: true,
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.messageRequestDeclineAndRemoveButton),
          findsNothing,
        );
        expect(
          find.text(l10n.messageRequestViewMessagesButton),
          findsOneWidget,
        );
      });

      testWidgets('a notice can be dismissed once it is marked as read '
          '(#12038)', (tester) async {
        final retired = kLegacyModerationPubkeys.first;
        final notice = DmConversation(
          id: conversationId,
          participantPubkeys: [currentPubkey, retired],
          isGroup: false,
          createdAt: 1700000000,
          isRead: false,
        );
        final repository = _MockDmRepository();
        when(
          () => repository.getConversation(conversationId),
        ).thenAnswer((_) async => notice);
        when(
          () => repository.countMessagesInConversation(conversationId),
        ).thenAnswer((_) async => 1);
        when(
          () => repository.getMessages(
            conversationId,
            limit: any(named: 'limit'),
          ),
        ).thenAnswer((_) async => const []);
        when(() => repository.isRemovalProtected(notice)).thenReturn(true);
        when(
          () => repository.isRemovalProtectedParticipants(any()),
        ).thenReturn(true);
        when(
          () => repository.markConversationAsRead(conversationId),
        ).thenAnswer((_) async => true);
        final previewCubit = RequestPreviewCubit(
          dmRepository: repository,
          conversationId: conversationId,
          initialParticipantPubkeys: [retired],
          isDmRestricted: () => false,
          isApprovedRecipient: (_) => true,
        );
        addTearDown(previewCubit.close);
        await previewCubit.load();
        await tester.pumpWidget(
          buildModerationSubject(
            retired,
            previewCubit: previewCubit,
            extraOverrides: [
              dmRepositoryProvider.overrideWithValue(repository),
              isDmRestrictedProvider.overrideWithValue(false),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(l10n.inboxRequestDismiss), findsNothing);

        await tester.tap(find.text(l10n.inboxThreadMarkRead));
        await tester.pumpAndSettle();

        expect(find.text(l10n.inboxRequestDismiss), findsOneWidget);
      });

      // #10151. A room's members are whoever its author listed, so naming a
      // moderation account does not make it a notice. The repository says
      // which conversations are protected; the view must not second-guess it
      // from the participants.
      testWidgets('a group with a moderation participant offers removal', (
        tester,
      ) async {
        when(() => mockPreviewCubit.state).thenReturn(
          RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [otherPubkey, kLegacyModerationPubkeys.first],
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.messageRequestDeclineAndRemoveButton),
          findsOneWidget,
        );
      });

      testWidgets('an ordinary request still offers removal', (tester) async {
        await tester.pumpWidget(buildModerationSubject(otherPubkey));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.messageRequestDeclineAndRemoveButton),
          findsOneWidget,
        );
      });

      // #6971. The row that opens this preview already reads "This
      // conversation is closed"; the preview dropped every closed signal and
      // replaced it with an overture. "Wants to message you" is false twice
      // over on a retired key: nobody is behind it, and an enforcement notice
      // is not a social approach.
      testWidgets('a retired moderation notice reads as closed, not as an '
          'overture', (tester) async {
        await tester.pumpWidget(
          buildModerationSubject(kLegacyModerationPubkeys.first),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadClosedBody), findsOneWidget);
        expect(
          find.text(
            l10n.messageRequestWantsToMessageYou(
              l10n.inboxSupportRowTitle,
              l10n.messageRequestMessageCount(1),
            ),
          ),
          findsNothing,
        );
      });

      // #10151. A room that includes a retired key can never be sent to, so
      // it reads as closed wherever that member sorts, without the reason that
      // belongs to the one-to-one.
      testWidgets('a group with a retired moderation member reads as closed, '
          'without the moderation reason', (tester) async {
        when(() => mockPreviewCubit.state).thenReturn(
          RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [otherPubkey, kLegacyModerationPubkeys.first],
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadClosedBody), findsNothing);
      });

      // #10151. A room's members are whoever its author listed, so a room
      // is never named, pictured or badged for the moderation account in it,
      // even in production, where that account's own profile carries Divine's
      // name.
      testWidgets('a group that includes the moderation account is named for '
          'another member, without the mark', (tester) async {
        final subject = buildModerationSubject(
          otherPubkey,
          extraOverrides: [
            userProfileReactiveProvider(kModerationPubkeyHex).overrideWith(
              (ref) => Stream.value(
                UserProfile(
                  pubkey: kModerationPubkeyHex,
                  displayName: l10n.inboxSupportRowTitle,
                  rawData: const {},
                  createdAt: DateTime(2026),
                  eventId: 'f' * 64,
                ),
              ),
            ),
          ],
        );
        when(() => mockPreviewCubit.state).thenReturn(
          const RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [kModerationPubkeyHex, otherPubkey],
          ),
        );

        await tester.pumpWidget(subject);
        await tester.pumpAndSettle();

        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsWidgets,
        );
        // The member list names every member, the moderation account's kind-0
        // name included (#10018); the room's title does not list it.
        expect(
          find.textContaining(', ${l10n.inboxSupportRowTitle}'),
          findsNothing,
        );
        expect(
          find.textContaining('${l10n.inboxSupportRowTitle}, '),
          findsNothing,
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.divineMark,
          ),
          findsNothing,
        );
      });

      // #10150. Blocking a member keeps the room, so the card stops naming
      // them while another member is visible.
      testWidgets('a group is named for a member the viewer has not blocked', (
        tester,
      ) async {
        const third =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
        final blocklist = ContentBlocklistRepository();
        addTearDown(blocklist.dispose);
        await tester.runAsync(
          () => blocklist.blockUsers([otherPubkey], ourPubkey: currentPubkey),
        );
        expect(blocklist.isBlocked(otherPubkey), isTrue);
        final subject = buildModerationSubject(
          otherPubkey,
          profile: UserProfile(
            pubkey: otherPubkey,
            displayName: 'Alice',
            rawData: const {},
            createdAt: DateTime(2026),
            eventId: 'c' * 64,
          ),
          extraOverrides: [
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            userProfileReactiveProvider(third).overrideWith(
              (ref) => Stream.value(
                UserProfile(
                  pubkey: third,
                  displayName: 'Bob',
                  rawData: const {},
                  createdAt: DateTime(2026),
                  eventId: 'd' * 64,
                ),
              ),
            ),
          ],
        );
        when(() => mockPreviewCubit.state).thenReturn(
          const RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [otherPubkey, third],
          ),
        );

        await tester.pumpWidget(subject);
        await tester.pumpAndSettle();

        // Named for Bob alone: the blocked member is still listed below,
        // marked (#10018), but the room's title does not list them.
        expect(find.text('Bob'), findsWidgets);
        expect(find.textContaining('Alice, '), findsNothing);
        expect(find.textContaining(', Alice'), findsNothing);
      });

      testWidgets('an ordinary request keeps the overture framing', (
        tester,
      ) async {
        await tester.pumpWidget(buildModerationSubject(otherPubkey));
        await tester.pumpAndSettle();

        expect(
          find.text(
            l10n.messageRequestWantsToMessageYou(
              UserProfile.defaultDisplayNameFor(otherPubkey),
              l10n.messageRequestMessageCount(1),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsNothing);
      });
    });

    // #8185. The same screen links straight through to the profile, which
    // already names a vanished account for the state — so this row rendering
    // a generated handle put both names one tap apart.
    group('deleted accounts', () {
      Widget buildVanishedSubject({required bool vanished}) {
        when(() => mockPreviewCubit.state).thenReturn(
          const RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 1,
            participantPubkeys: [otherPubkey],
          ),
        );

        return testMaterialApp(
          mockAuthService: mockAuthService,
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            goRouterProvider.overrideWithValue(mockGoRouter),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            userProfileReactiveProvider(
              otherPubkey,
            ).overrideWith((ref) => Stream.value(testProfile)),
            profileVanishedProvider(
              otherPubkey,
            ).overrideWith((ref) => vanished),
          ],
          home: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<RequestPreviewCubit>.value(
                  value: mockPreviewCubit,
                ),
                BlocProvider<MessageRequestActionsCubit>.value(
                  value: mockActionsCubit,
                ),
                BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                ),
              ],
              child: const RequestPreviewView(),
            ),
          ),
        );
      }

      testWidgets('names a vanished sender for the state everywhere', (
        tester,
      ) async {
        await tester.pumpWidget(buildVanishedSubject(vanished: true));
        await tester.pumpAndSettle();

        // Header, the name under the avatar, the "wants to message you"
        // sentence and the decline confirmation all read the same name.
        expect(find.text(l10n.profileDeletedAccountName), findsWidgets);
        expect(
          find.textContaining(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsNothing,
        );
        expect(find.textContaining('TestUser'), findsNothing);
      });

      testWidgets('leaves a live sender untouched', (tester) async {
        await tester.pumpWidget(buildVanishedSubject(vanished: false));
        await tester.pumpAndSettle();

        expect(find.text('TestUser'), findsWidgets);
        expect(find.text(l10n.profileDeletedAccountName), findsNothing);
      });
    });

    group('renders', () {
      testWidgets('renders app bar with display name as title', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('TestUser'), findsWidgets);
      });

      testWidgets('renders $UserAvatar', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.byType(UserAvatar), findsOneWidget);
      });

      testWidgets('renders "View profile" button', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('View profile'), findsOneWidget);
      });

      testWidgets('renders "View messages" button', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('View messages'), findsOneWidget);
      });

      testWidgets('renders "Decline and remove" button', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text('Decline and remove'), findsOneWidget);
      });

      // Chats no longer carry this row, so a request is its only home.
      testWidgets('renders the Mark as read and Dismiss row', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text(l10n.inboxThreadMarkRead), findsOneWidget);
        expect(find.text(l10n.inboxRequestDismiss), findsOneWidget);
      });

      testWidgets('renders only the approved request actions', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        final actionBar = find.byWidgetPredicate(
          (widget) => widget is SafeArea && !widget.top,
        );
        final actions = find.descendant(
          of: actionBar,
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.button == true,
          ),
        );

        expect(actionBar, findsOneWidget);
        expect(actions, findsNWidgets(2));
        expect(
          find.descendant(
            of: actionBar,
            matching: find.text(l10n.messageRequestViewMessagesButton),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: actionBar,
            matching: find.text(l10n.messageRequestDeclineAndRemoveButton),
          ),
          findsOneWidget,
        );
      });

      testWidgets('renders message count description', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.textContaining('3 messages'), findsOneWidget);
      });

      testWidgets('renders collaborator invite actions without plaintext', (
        tester,
      ) async {
        const inviteMessage = DmMessage(
          id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          conversationId: conversationId,
          senderPubkey: otherPubkey,
          content: 'You were invited to collaborate.',
          createdAt: 1700000000,
          giftWrapId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          tags: [
            ['divine', 'collab-invite'],
            [
              'a',
              '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
              'wss://relay.divine.video',
            ],
            ['p', otherPubkey],
            ['role', 'Collaborator'],
            ['title', 'Skate loop'],
            ['thumb', 'https://cdn.divine.video/thumbs/skate-loop.jpg'],
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            previewState: const RequestPreviewState(
              status: RequestPreviewStatus.loaded,
              messageCount: 1,
              participantPubkeys: [otherPubkey],
              messages: [inviteMessage],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.inboxCollabInvitePreviewTitleFrom('TestUser')),
          findsOneWidget,
        );
        expect(find.text('Skate loop'), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteCoPostButton), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteNotMineButton), findsOneWidget);
        expect(
          find.byKey(const ValueKey('collaborator_invite_thumbnail')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.inboxCollabInviteTimelineConsequence),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(
            l10n.notificationsVideoThumbnailFor('Skate loop'),
          ),
          findsOneWidget,
        );
        expect(find.text('You were invited to collaborate.'), findsNothing);
        expect(
          tester
              .widget<CollaboratorInviteCard>(
                find.byType(CollaboratorInviteCard),
              )
              .collaboratorPubkey,
          currentPubkey,
        );

        await tester.ensureVisible(
          find.text(l10n.inboxCollabInviteNotMineButton),
        );
        await tester.pump();
        await tester.tap(find.text(l10n.inboxCollabInviteNotMineButton));
        await tester.pump();

        verify(() => mockInviteActionsCubit.ignoreInvite(any())).called(1);
        verifyNever(() => mockActionsCubit.declineRequest(any()));
      });

      testWidgets("shows a hidden account's invited video as unavailable", (
        tester,
      ) async {
        final blocklist = ContentBlocklistRepository();
        addTearDown(blocklist.dispose);
        await tester.runAsync(
          () => blocklist.blockUsers([otherPubkey], ourPubkey: currentPubkey),
        );

        await tester.pumpWidget(
          buildSubject(
            previewState: const RequestPreviewState(
              status: RequestPreviewStatus.loaded,
              messageCount: 1,
              participantPubkeys: [otherPubkey],
              messages: [
                DmMessage(
                  id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
                  conversationId: conversationId,
                  senderPubkey: otherPubkey,
                  content: 'You were invited to collaborate.',
                  createdAt: 1700000000,
                  giftWrapId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
                  tags: [
                    ['divine', 'collab-invite'],
                    [
                      'a',
                      '34236:$otherPubkey:skate-loop',
                      'wss://relay.divine.video',
                    ],
                    ['p', otherPubkey],
                    ['role', 'Collaborator'],
                    ['title', 'Skate loop'],
                    ['thumb', 'https://cdn.divine.video/thumbs/skate-loop.jpg'],
                  ],
                ),
              ],
            ),
            extraOverrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CollaboratorInviteCard), findsOneWidget);
        expect(
          find.byKey(const ValueKey('collaborator_invite_thumbnail')),
          findsNothing,
        );
        expect(find.text('Skate loop'), findsNothing);
        expect(find.text(l10n.notificationsVideoUnavailable), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteNotMineButton), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
      });

      testWidgets('renders sent collaborator invite preview without actions', (
        tester,
      ) async {
        const inviteMessage = DmMessage(
          id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          conversationId: conversationId,
          senderPubkey: currentPubkey,
          content: 'You were invited to collaborate.',
          createdAt: 1700000000,
          giftWrapId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          tags: [
            ['divine', 'collab-invite'],
            [
              'a',
              '34236:aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd:skate-loop',
              'wss://relay.divine.video',
            ],
            ['p', currentPubkey],
            ['role', 'Collaborator'],
            ['title', 'Skate loop'],
          ],
        );

        await tester.pumpWidget(
          buildSubject(
            previewState: const RequestPreviewState(
              status: RequestPreviewStatus.loaded,
              messageCount: 1,
              participantPubkeys: [otherPubkey],
              messages: [inviteMessage],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.inboxCollabInviteCardTitle), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteSentStatus), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
        expect(find.text(l10n.inboxCollabInviteNotMineButton), findsNothing);
        expect(
          tester
              .widget<CollaboratorInviteCard>(
                find.byType(CollaboratorInviteCard),
              )
              .collaboratorPubkey,
          otherPubkey,
        );
      });

      testWidgets(
        'does not render an invite card when the sender did not create the '
        'referenced video',
        (tester) async {
          const realCreatorPubkey =
              '5566778855667788556677885566778855667788556677885566778855667788';
          const spoofedInviteMessage = DmMessage(
            id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            conversationId: conversationId,
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: 1700000000,
            giftWrapId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            tags: [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:$realCreatorPubkey:skate-loop',
                'wss://relay.divine.video',
                'root',
              ],
              ['p', currentPubkey],
              ['p', realCreatorPubkey],
              ['role', 'Collaborator'],
              ['title', 'Skate loop'],
              ['thumb', 'https://cdn.divine.video/thumbs/skate-loop.jpg'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              previewState: const RequestPreviewState(
                status: RequestPreviewStatus.loaded,
                messageCount: 1,
                participantPubkeys: [otherPubkey],
                messages: [spoofedInviteMessage],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(CollaboratorInviteCard), findsNothing);
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
          expect(find.text(l10n.inboxCollabInviteNotMineButton), findsNothing);
          verifyNever(() => mockInviteActionsCubit.loadInvites(any()));
        },
      );

      testWidgets(
        'renders an outgoing invite as sent when sender pubkey casing differs',
        (tester) async {
          final upperCurrentPubkey = currentPubkey.toUpperCase();
          final inviteMessage = DmMessage(
            id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            conversationId: conversationId,
            senderPubkey: upperCurrentPubkey,
            content: 'You were invited to collaborate.',
            createdAt: 1700000000,
            giftWrapId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:$currentPubkey:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', currentPubkey],
              ['role', 'Collaborator'],
              ['title', 'Skate loop'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              previewState: RequestPreviewState(
                status: RequestPreviewStatus.loaded,
                messageCount: 1,
                participantPubkeys: const [otherPubkey],
                messages: [inviteMessage],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.byType(CollaboratorInviteCard), findsOneWidget);
          expect(find.text('Skate loop'), findsOneWidget);
          expect(find.text(l10n.inboxCollabInviteSentStatus), findsOneWidget);
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
          expect(find.text(l10n.inboxCollabInviteNotMineButton), findsNothing);
          expect(
            tester
                .widget<CollaboratorInviteCard>(
                  find.byType(CollaboratorInviteCard),
                )
                .collaboratorPubkey,
            otherPubkey,
          );
        },
      );
    });

    group('navigation', () {
      testWidgets('navigates to profile view when "View profile" tapped', (
        tester,
      ) async {
        when(() => mockGoRouter.push<void>(any())).thenAnswer((_) async {});

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text('View profile'));
        await tester.pump();

        verify(
          () => mockGoRouter.push<void>(
            any(that: startsWith('/profile-view/')),
          ),
        ).called(1);
      });

      testWidgets('navigates to conversation when "View messages" tapped', (
        tester,
      ) async {
        when(
          () => mockGoRouter.pushReplacement(
            any(),
            extra: any(named: 'extra'),
          ),
        ).thenAnswer((_) async => null);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text('View messages'));
        await tester.pump();

        verify(
          () => mockGoRouter.pushReplacement(
            ConversationPage.pathForId(conversationId),
            extra: [otherPubkey],
          ),
        ).called(1);
      });

      testWidgets(
        'calls declineRequest and pops when "Decline and remove" tapped',
        (tester) async {
          when(
            () => mockActionsCubit.declineRequest(any()),
          ).thenAnswer((_) async => DeclineRequestOutcome.removed);

          when(mockGoRouter.canPop).thenReturn(true);
          when(() => mockGoRouter.pop()).thenAnswer((_) async {});

          await tester.pumpWidget(buildSubject());
          await tester.pumpAndSettle();

          await tester.tap(find.text('Decline and remove'));
          await tester.pumpAndSettle();

          verify(
            () => mockActionsCubit.declineRequest(conversationId),
          ).called(1);

          verify(() => mockGoRouter.pop()).called(1);
        },
      );

      // The loaded state is deep-linkable too: `loading` is only the first
      // frame of that same cold entry, so both of its navigating affordances
      // meet the one-entry stack that plain `pop()` throws on (#6112).
      testWidgets('back from a cold loaded entry lands on the inbox', (
        tester,
      ) async {
        when(mockGoRouter.canPop).thenReturn(false);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(findByTooltip('Back'));
        await tester.pump();

        verify(() => mockGoRouter.go(InboxPage.path)).called(1);
      });

      testWidgets('decline from a cold loaded entry lands on the inbox', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.removed);
        when(mockGoRouter.canPop).thenReturn(false);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Decline and remove'));
        await tester.pumpAndSettle();

        verify(() => mockGoRouter.go(InboxPage.path)).called(1);
      });
    });

    group('decline feedback', () {
      testWidgets('ignores decline while an action is in flight', (
        tester,
      ) async {
        when(() => mockActionsCubit.state).thenReturn(
          const MessageRequestActionsState(
            status: MessageRequestActionsStatus.processing,
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        verifyNever(() => mockActionsCubit.declineRequest(any()));
      });

      testWidgets('confirms with a snackbar after declining', (tester) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.removed);
        when(mockGoRouter.canPop).thenReturn(true);
        when(() => mockGoRouter.pop()).thenAnswer((_) async {});

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        expect(
          find.text(l10n.messageRequestDeclinedSnackbar('TestUser')),
          findsOneWidget,
        );
      });

      testWidgets('when the decline fails, warns and does not claim success', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.failed);
        when(mockGoRouter.canPop).thenReturn(true);
        when(() => mockGoRouter.pop()).thenAnswer((_) async {});

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
        expect(
          find.text(l10n.messageRequestDeclinedSnackbar('TestUser')),
          findsNothing,
        );
        verifyNever(() => mockGoRouter.pop());
      });
    });

    // #7335. `build` branched on `denied` only, so `loading` and `error` fell
    // through to the loaded layout with `participantPubkeys` still empty:
    // live accept/decline buttons over an unknown sender, a generated
    // "Adjective Animal N" name in the header, a count of 0, and — per the
    // August iOS release log — a profile fetch for the empty string that the
    // REST fallback rejects with "Pubkey cannot be empty" before falling back
    // to relays for `''`. `loaded` is included because `_resolveParticipants`
    // returns `[]` for a conversation the DB does not have, which reaches the
    // same layout by a different route.
    group('states without a resolved participant', () {
      late MockProfileRepository mockProfileRepository;

      setUp(() {
        mockProfileRepository = MockProfileRepository();
        when(
          () => mockProfileRepository.getCachedProfile(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () => mockProfileRepository.fetchFreshProfile(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) async => null);
        when(
          () =>
              mockProfileRepository.watchProfile(pubkey: any(named: 'pubkey')),
        ).thenAnswer((_) => const Stream<UserProfile?>.empty());
        when(
          () => mockProfileRepository.watchProfileStats(
            pubkey: any(named: 'pubkey'),
          ),
        ).thenAnswer((_) => const Stream<ProfileStats?>.empty());
        when(() => mockPreviewCubit.load()).thenAnswer((_) async {});
      });

      Widget buildStatusSubject(RequestPreviewState previewState) {
        when(() => mockPreviewCubit.state).thenReturn(previewState);

        return testMaterialApp(
          mockAuthService: mockAuthService,
          mockNostrService: mockNostrClient,
          mockProfileRepository: mockProfileRepository,
          additionalOverrides: [
            goRouterProvider.overrideWithValue(mockGoRouter),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          ],
          home: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<RequestPreviewCubit>.value(
                  value: mockPreviewCubit,
                ),
                BlocProvider<MessageRequestActionsCubit>.value(
                  value: mockActionsCubit,
                ),
                BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                ),
              ],
              child: const RequestPreviewView(),
            ),
          ),
        );
      }

      // A CircularProgressIndicator never settles, so these pump explicitly.
      Future<void> pumpTwice(WidgetTester tester, Widget subject) async {
        await tester.pumpWidget(subject);
        await tester.pump();
        await tester.pump();
      }

      // `loading` is the first frame of every entry to this route, deep links
      // included, so its back button is the one most likely to meet a one-entry
      // stack — where a plain `pop()` throws GoError (#6112).
      testWidgets('back from a cold entry lands on the inbox', (tester) async {
        when(mockGoRouter.canPop).thenReturn(false);

        await pumpTwice(
          tester,
          buildStatusSubject(const RequestPreviewState()),
        );

        await tester.tap(findByTooltip('Back'));
        await tester.pump();

        verify(() => mockGoRouter.go(InboxPage.path)).called(1);
      });

      testWidgets('loading offers no accept action', (tester) async {
        await pumpTwice(
          tester,
          buildStatusSubject(const RequestPreviewState()),
        );

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text(l10n.messageRequestViewMessagesButton), findsNothing);
      });

      testWidgets('error offers a retry instead of accept', (tester) async {
        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(status: RequestPreviewStatus.error),
          ),
        );

        expect(find.text(l10n.messageRequestLoadFailed), findsOneWidget);
        expect(find.text(l10n.messageRequestViewMessagesButton), findsNothing);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();

        verify(() => mockPreviewCubit.load()).called(1);
      });

      // The unresolved-counterparty gate must not take decline down with the
      // accept action: `declineRequest` keys off the conversation ID alone, and
      // stripping it leaves an unwanted request dismissable only by the
      // inbox-wide "Remove all requests".
      for (final entry in const {
        'loading': RequestPreviewState(),
        'error': RequestPreviewState(status: RequestPreviewStatus.error),
        'participant-less loaded': RequestPreviewState(
          status: RequestPreviewStatus.loaded,
        ),
      }.entries) {
        testWidgets('${entry.key} can still decline the request', (
          tester,
        ) async {
          when(
            () => mockActionsCubit.declineRequest(any()),
          ).thenAnswer((_) async => DeclineRequestOutcome.removed);
          when(mockGoRouter.canPop).thenReturn(true);
          when(() => mockGoRouter.pop()).thenAnswer((_) async {});

          await pumpTwice(tester, buildStatusSubject(entry.value));

          await tester.tap(
            find.text(l10n.messageRequestDeclineAndRemoveButton),
          );
          await tester.pump();

          verify(
            () => mockActionsCubit.declineRequest(conversationId),
          ).called(1);
          verify(() => mockGoRouter.pop()).called(1);
        });
      }

      // Same one-entry-stack exposure as the back button: decline navigates
      // away too, and a cold deep link has nothing to pop (#6112).
      testWidgets('decline from a cold entry lands on the inbox', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.removed);
        when(mockGoRouter.canPop).thenReturn(false);

        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(status: RequestPreviewStatus.error),
          ),
        );

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        verify(() => mockGoRouter.go(InboxPage.path)).called(1);
      });

      // With no resolved counterparty there is no name to put in the
      // confirmation, so decline falls back to the name-free "Removed
      // conversation" rather than either staying silent or naming a generated
      // "Adjective Animal N" placeholder (the #7335 leak / #7881 review).
      testWidgets('declining an unresolved request confirms without a name', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.removed);
        when(mockGoRouter.canPop).thenReturn(true);
        when(() => mockGoRouter.pop()).thenAnswer((_) async {});

        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(status: RequestPreviewStatus.error),
          ),
        );

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        verify(() => mockActionsCubit.declineRequest(conversationId)).called(1);
        expect(find.text(l10n.inboxRemovedConversation), findsOneWidget);
      });

      testWidgets('protected unresolved request is kept with an explanation', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.declineRequest(any()),
        ).thenAnswer((_) async => DeclineRequestOutcome.refused);
        when(mockGoRouter.canPop).thenReturn(true);

        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(status: RequestPreviewStatus.error),
          ),
        );

        await tester.tap(find.text(l10n.messageRequestDeclineAndRemoveButton));
        await tester.pump();

        expect(
          find.text(l10n.messageRequestModerationNoticeCannotBeRemoved),
          findsOneWidget,
        );
        verifyNever(() => mockGoRouter.pop());
        verifyNever(() => mockGoRouter.go(any()));
      });

      testWidgets('error does not name the sender or count its messages', (
        tester,
      ) async {
        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(status: RequestPreviewStatus.error),
          ),
        );

        expect(
          find.textContaining(UserProfile.defaultDisplayNameFor('')),
          findsNothing,
        );
        expect(
          find.textContaining(l10n.messageRequestMessageCount(0)),
          findsNothing,
        );
      });

      testWidgets('loaded without a participant renders the failure state', (
        tester,
      ) async {
        await pumpTwice(
          tester,
          buildStatusSubject(
            const RequestPreviewState(
              status: RequestPreviewStatus.loaded,
              messageCount: 2,
            ),
          ),
        );

        expect(find.text(l10n.messageRequestLoadFailed), findsOneWidget);
        expect(find.text(l10n.messageRequestViewMessagesButton), findsNothing);
      });

      for (final entry in const {
        'initial': RequestPreviewState(),
        'error': RequestPreviewState(status: RequestPreviewStatus.error),
        'participant-less loaded': RequestPreviewState(
          status: RequestPreviewStatus.loaded,
        ),
      }.entries) {
        testWidgets(
          'the ${entry.key} build never reads a profile for the empty pubkey',
          (tester) async {
            await pumpTwice(tester, buildStatusSubject(entry.value));

            verifyNever(
              () => mockProfileRepository.getCachedProfile(pubkey: ''),
            );
            verifyNever(
              () => mockProfileRepository.fetchFreshProfile(pubkey: ''),
            );
            verifyNever(() => mockProfileRepository.watchProfile(pubkey: ''));
          },
        );
      }
    });

    // #10018. A group request described one member: their photo, handle,
    // counts and profile link, under a title that named the room.
    group('group request', () {
      final alice = testPubkeyFromSeed(2);
      final bob = testPubkeyFromSeed(3);

      UserProfile memberProfile(String pubkey, String name) => UserProfile(
        pubkey: pubkey,
        displayName: name,
        picture: 'https://example.com/$name.jpg',
        nip05: '${name.toLowerCase()}@example.com',
        rawData: const {},
        createdAt: DateTime(2026),
        eventId: 'c' * 64,
      );

      Widget buildGroupSubject({List<DmMessage> messages = const []}) {
        when(() => mockPreviewCubit.state).thenReturn(
          RequestPreviewState(
            status: RequestPreviewStatus.loaded,
            messageCount: 3,
            participantPubkeys: [alice, bob],
            messages: messages,
          ),
        );
        return testMaterialApp(
          mockAuthService: mockAuthService,
          mockNostrService: mockNostrClient,
          additionalOverrides: [
            goRouterProvider.overrideWithValue(mockGoRouter),
            videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            userProfileReactiveProvider(
              alice,
            ).overrideWith(
              (ref) => Stream.value(memberProfile(alice, 'Alice')),
            ),
            userProfileReactiveProvider(
              bob,
            ).overrideWith((ref) => Stream.value(memberProfile(bob, 'Bob'))),
            // What DmPeerNameBuilder names a room's message author from.
            fetchUserProfileProvider(
              bob,
            ).overrideWith((ref) async => memberProfile(bob, 'Bob')),
            userProfileStatsReactiveProvider(alice).overrideWith(
              (ref) => Stream.value(
                ProfileStats(pubkey: alice, followers: 2100, videoCount: 7),
              ),
            ),
          ],
          home: MockGoRouterProvider(
            goRouter: mockGoRouter,
            child: MultiBlocProvider(
              providers: [
                BlocProvider<RequestPreviewCubit>.value(
                  value: mockPreviewCubit,
                ),
                BlocProvider<MessageRequestActionsCubit>.value(
                  value: mockActionsCubit,
                ),
                BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                ),
              ],
              child: const RequestPreviewView(),
            ),
          ),
        );
      }

      group('renders', () {
        testWidgets('the room avatar of its members instead of one member '
            'photo', (tester) async {
          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .widget<GroupConversationAvatar>(
                  find.byType(GroupConversationAvatar),
                )
                .memberPubkeys,
            equals([alice, bob]),
          );
          expect(
            find.byWidgetPredicate(
              (widget) => widget is UserAvatar && widget.size == 96,
            ),
            findsNothing,
          );
        });

        testWidgets("no member's handle, counts or single profile button", (
          tester,
        ) async {
          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          expect(find.text('alice@example.com'), findsNothing);
          expect(find.textContaining('2.1K'), findsNothing);
          expect(
            find.text(l10n.messageRequestViewProfileButton),
            findsNothing,
          );
        });

        testWidgets('every member under the group heading', (tester) async {
          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          expect(
            find.text(l10n.messageRequestGroupMembersHeading),
            findsOneWidget,
          );
          expect(find.text('Alice'), findsOneWidget);
          expect(find.text('Bob'), findsOneWidget);
        });

        testWidgets('the group overture instead of naming one sender', (
          tester,
        ) async {
          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          expect(
            find.text(
              l10n.messageRequestGroupWantsToMessageYou(
                l10n.messageRequestMessageCount(3),
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.text(
              l10n.messageRequestWantsToMessageYou(
                'Alice, Bob',
                l10n.messageRequestMessageCount(3),
              ),
            ),
            findsNothing,
          );
        });

        testWidgets('a collaborator invite as from the member who sent it', (
          tester,
        ) async {
          final invite = DmMessage(
            id: 'e' * 64,
            conversationId: conversationId,
            senderPubkey: bob,
            content: 'You were invited to collaborate.',
            createdAt: 1700000000,
            giftWrapId: 'f' * 64,
            tags: [
              const ['divine', 'collab-invite'],
              ['a', '34236:$bob:skate-loop', 'wss://relay.divine.video'],
              ['p', bob],
              const ['role', 'Collaborator'],
              const ['title', 'Skate loop'],
            ],
          );

          await tester.pumpWidget(buildGroupSubject(messages: [invite]));
          await tester.pump();
          await tester.pump();

          expect(
            find.text(l10n.inboxCollabInvitePreviewTitleFrom('Bob')),
            findsOneWidget,
          );
        });

        testWidgets(
          'skips a spoofed group invite and renders a later creator-authored '
          'invite',
          (tester) async {
            final spoofed = DmMessage(
              id: 'd' * 64,
              conversationId: conversationId,
              senderPubkey: alice,
              content: 'You were invited to collaborate.',
              createdAt: 1700000000,
              giftWrapId: 'c' * 64,
              tags: [
                const ['divine', 'collab-invite'],
                ['a', '34236:$bob:spoofed-loop', 'wss://relay.divine.video'],
                ['p', bob],
                const ['role', 'Collaborator'],
                const ['title', 'Spoofed loop'],
              ],
            );
            final genuine = DmMessage(
              id: 'e' * 64,
              conversationId: conversationId,
              senderPubkey: bob,
              content: 'You were invited to collaborate.',
              createdAt: 1700000001,
              giftWrapId: 'f' * 64,
              tags: [
                const ['divine', 'collab-invite'],
                ['a', '34236:$bob:skate-loop', 'wss://relay.divine.video'],
                ['p', bob],
                const ['role', 'Collaborator'],
                const ['title', 'Skate loop'],
              ],
            );

            await tester.pumpWidget(
              buildGroupSubject(messages: [spoofed, genuine]),
            );
            await tester.pump();
            await tester.pump();

            expect(find.byType(CollaboratorInviteCard), findsOneWidget);
            expect(
              find.text(l10n.inboxCollabInvitePreviewTitleFrom('Bob')),
              findsOneWidget,
            );
            expect(find.text('Skate loop'), findsOneWidget);
            expect(find.text('Spoofed loop'), findsNothing);
          },
        );

        testWidgets(
          'hides the invite card when a group request only has a spoofed '
          'invite',
          (tester) async {
            final spoofed = DmMessage(
              id: 'd' * 64,
              conversationId: conversationId,
              senderPubkey: alice,
              content: 'You were invited to collaborate.',
              createdAt: 1700000000,
              giftWrapId: 'c' * 64,
              tags: [
                const ['divine', 'collab-invite'],
                ['a', '34236:$bob:spoofed-loop', 'wss://relay.divine.video'],
                ['p', bob],
                const ['role', 'Collaborator'],
                const ['title', 'Spoofed loop'],
              ],
            );

            await tester.pumpWidget(buildGroupSubject(messages: [spoofed]));
            await tester.pump();
            await tester.pump();

            expect(find.byType(CollaboratorInviteCard), findsNothing);
            verifyNever(() => mockInviteActionsCubit.loadInvites(any()));
          },
        );
      });

      group('interactions', () {
        testWidgets("tapping a member opens that member's profile", (
          tester,
        ) async {
          when(() => mockGoRouter.push<void>(any())).thenAnswer((_) async {});

          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          // The member list sits below the card, under the action bar at the
          // test surface's height.
          await tester.ensureVisible(find.text('Bob'));
          await tester.pump();
          await tester.tap(find.text('Bob'));
          await tester.pump();

          verify(
            () => mockGoRouter.push<void>(
              any(that: contains(NostrKeyUtils.encodePubKey(bob))),
            ),
          ).called(1);
          verifyNever(
            () => mockGoRouter.push<void>(
              any(that: contains(NostrKeyUtils.encodePubKey(alice))),
            ),
          );
        });

        testWidgets('declining confirms without naming a member', (
          tester,
        ) async {
          when(
            () => mockActionsCubit.declineRequest(any()),
          ).thenAnswer((_) async => DeclineRequestOutcome.removed);
          when(mockGoRouter.canPop).thenReturn(true);
          when(() => mockGoRouter.pop()).thenAnswer((_) async {});

          await tester.pumpWidget(buildGroupSubject());
          await tester.pump();
          await tester.pump();

          await tester.tap(
            find.text(l10n.messageRequestDeclineAndRemoveButton),
          );
          await tester.pump();

          expect(find.text(l10n.inboxRemovedConversation), findsOneWidget);
          expect(
            find.textContaining(
              l10n.messageRequestDeclinedSnackbar('Alice').split('Alice').first,
            ),
            findsNothing,
          );
        });
      });
    });
  });
}
