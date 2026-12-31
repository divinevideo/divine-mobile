// ABOUTME: Widget tests for ConversationView.
// ABOUTME: Verifies loading, error, empty, and loaded message states,
// ABOUTME: plus the app bar and input bar rendering.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock/clock.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart' show ContentPolicyState;
// `ProfileStats` here is the domain model from `models`, not the Drift
// table class of the same name — the repository hides it the same way.
import 'package:db_client/db_client.dart' hide ProfileStats;
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart'
    show DmRepository, dmTypingIndicatorDuration;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:go_router/go_router.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:models/models.dart' as models show AspectRatio;
import 'package:openvine/blocs/dm/conversation/collaborator_invite_actions_cubit.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/blocs/dm/conversation/conversation_typing_bloc.dart';
import 'package:openvine/blocs/dm/conversation_actions/conversation_actions_cubit.dart';
import 'package:openvine/blocs/dm/reactions/conversation_reactions_cubit.dart';
import 'package:openvine/blocs/dm/restore_status/dm_restore_status_cubit.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/models/collaborator_invite.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart' show PublishStatus;
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/models/outgoing_video_dm.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/short_link_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/watermark_download_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/conversation/conversation_view.dart';
import 'package:openvine/screens/inbox/conversation/dm_clip_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_clip_recorder.dart';
import 'package:openvine/screens/inbox/conversation/dm_draft_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_share_notice.dart';
import 'package:openvine/screens/inbox/conversation/dm_sticker_picker.dart';
import 'package:openvine/screens/inbox/conversation/dm_video_play_page.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_leaving_messages.dart';
import 'package:openvine/screens/inbox/conversation/widgets/voice_message_card.dart';
import 'package:openvine/screens/inbox/conversation/widgets/widgets.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/inbox/widgets/dm_group_rename_notice.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/services/auth_service.dart' show AuthState;
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/dm_video_preview.dart';
import 'package:openvine/services/dm_video_preview_memory.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:openvine/services/short_link_client.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_content.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../../builders/video_event_builder.dart';
import '../../../helpers/go_router.dart';
import '../../../helpers/retired_key_custody.dart';
import '../../../helpers/stub_video_visibility.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockDmVideoStore extends Mock implements DmVideoStore {}

class _MockConversationBloc
    extends MockBloc<ConversationEvent, ConversationState>
    implements ConversationBloc {}

class _MockCollaboratorInviteActionsCubit
    extends MockCubit<CollaboratorInviteActionsState>
    implements CollaboratorInviteActionsCubit {}

class _MockConversationReactionsCubit
    extends MockBloc<ConversationReactionsEvent, ConversationReactionsState>
    implements ConversationReactionsCubit {}

class _MockDmRestoreStatusCubit extends MockCubit<DmRestoreStatusState>
    implements DmRestoreStatusCubit {}

class _MockConversationActionsCubit extends MockCubit<ConversationActionsState>
    implements ConversationActionsCubit {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockWatermarkDownloadService extends Mock
    implements WatermarkDownloadService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockProfileReader extends Mock implements ProfileReader {}

class _MockDmRepository extends Mock implements DmRepository {}

/// The share-typing preference, pinned for a test and flippable from it.
class _ShareTypingFlag extends DmShareTyping {
  _ShareTypingFlag(this._initial);

  final bool _initial;

  @override
  bool build() => _initial;

  void set({required bool value}) => state = value;
}

/// A flippable bool that stands in for an app-derived flag.
class _Flag extends Notifier<bool> {
  _Flag(this._initial);

  final bool _initial;

  @override
  bool build() => _initial;

  void set({required bool value}) => state = value;
}

final _restrictedFlag = NotifierProvider<_Flag, bool>(() => _Flag(false));

/// Whether the DM repository has been replaced, as a readiness rebuild does.
final _replacedRepositoryFlag = NotifierProvider<_Flag, bool>(
  () => _Flag(false),
);

/// Gallery picker stand-in: the real `ImagePicker` needs a platform plugin no
/// test binding provides.
class _FakeImagePicker extends ImagePicker {
  _FakeImagePicker(this.pickedVideo);

  final XFile? pickedVideo;

  @override
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async => pickedVideo;
}

class _MockAuthService extends MockAuthService {
  _MockAuthService(this._pubkey) {
    when(() => authState).thenReturn(AuthState.authenticated);
    when(
      () => authenticationSource,
    ).thenReturn(AuthenticationSource.importedKeys);
    when(() => authStateStream)
        .thenAnswer((_) => const Stream<AuthState>.empty());
  }
  final String _pubkey;

  @override
  String? get currentPublicKeyHex => _pubkey;
}

const _conversationId =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

const _groupDraftPeer =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

void main() {
  const currentPubkey =
      'aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd';
  const otherPubkey =
      '1122334411223344112233441122334411223344112233441122334411223344';
  const fallbackInvite = CollaboratorInvite(
    messageId:
        '9999999999999999999999999999999999999999999999999999999999999999',
    videoAddress: '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
    videoKind: 34236,
    creatorPubkey: otherPubkey,
    videoDTag: 'skate-loop',
    role: 'Collaborator',
  );

  final now = DateTime.now();
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(ConversationView, () {
    late _MockConversationBloc mockBloc;
    late _MockCollaboratorInviteActionsCubit mockInviteActionsCubit;
    late _MockConversationReactionsCubit mockReactionsCubit;
    late _MockDmRestoreStatusCubit mockRestoreStatusCubit;
    late _MockConversationActionsCubit mockActionsCubit;
    late _MockVideosRepository mockVideosRepository;
    late _MockWatermarkDownloadService mockWatermarkDownloadService;
    late MockNostrClient mockNostrClient;
    late _MockAuthService mockAuthService;
    late _MockContentBlocklistRepository mockBlocklist;

    setUpAll(() {
      registerFallbackValue(fallbackInvite);
      registerFallbackValue(<CollaboratorInvite>[]);
      registerFallbackValue(<String>[]);
      registerFallbackValue(
        const ConversationMessageSent(
          recipientPubkeys: [otherPubkey],
          content: '',
        ),
      );
      registerFallbackValue(
        const ConversationSelfWrapRecoveryRequested(rumorIds: <String>[]),
      );
      registerFallbackValue(
        const ConversationReactionSet(
          conversationId: '',
          messageId: '',
          messageAuthorPubkey: '',
          emoji: '',
        ),
      );
      registerFallbackValue(VideoEventBuilder().build());
    });

    setUp(() {
      VisibilityDetectorController.instance.updateInterval = Duration.zero;
      mockBloc = _MockConversationBloc();
      // The snackbar action callbacks guard on `bloc.isClosed` (the snackbar
      // can outlive the route); MockBloc leaves the getter unstubbed.
      when(() => mockBloc.isClosed).thenReturn(false);
      mockInviteActionsCubit = _MockCollaboratorInviteActionsCubit();
      mockReactionsCubit = _MockConversationReactionsCubit();
      mockRestoreStatusCubit = _MockDmRestoreStatusCubit();
      mockActionsCubit = _MockConversationActionsCubit();
      // Default: recovery finished, so the empty state stays unqualified.
      whenListen(
        mockRestoreStatusCubit,
        const Stream<DmRestoreStatusState>.empty(),
        initialState: const DmRestoreStatusState(),
      );
      mockVideosRepository = _MockVideosRepository();
      stubVideoVisibility(mockVideosRepository);
      mockWatermarkDownloadService = _MockWatermarkDownloadService();
      mockNostrClient = createMockNostrService();
      mockAuthService = _MockAuthService(currentPubkey);
      mockBlocklist = _MockContentBlocklistRepository();
      // Default: nobody blocked. Reaction-filtering tests re-stub this.
      when(
        () => mockBlocklist.dmHiddenPubkeys,
      ).thenReturn(const <String>{});
      when(() => mockBlocklist.isBlocked(any())).thenReturn(false);

      whenListen(
        mockReactionsCubit,
        Stream<ConversationReactionsState>.value(
          const ConversationReactionsState(),
        ),
        initialState: const ConversationReactionsState(),
      );

      when(() => mockInviteActionsCubit.state).thenReturn(
        const CollaboratorInviteActionsState(),
      );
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
    });

    void stubNobodyHiddenFromDms() {
      when(() => mockBlocklist.shouldFilterFromDms(any())).thenReturn(false);
    }

    // An invite card asks the content policy whether its video's creator is
    // hidden from the viewer.
    void stubNobodyHiddenByPolicy() {
      when(
        () => mockBlocklist.currentState,
      ).thenReturn(ContentPolicyState.empty());
    }

    Widget buildSubject({
      ConversationState? state,
      UserProfile? otherProfile,
      ProfileStats? otherStats,
      bool otherProfileVanished = false,
      MockGoRouter? goRouter,
      DmRestoreStatusState? restoreStatus,
      String counterparty = otherPubkey,
      List<String>? counterparties,
      String? subject,
      ConversationState? previousState,
      Future<UserProfile?>? otherProfileFuture,
      Future<bool>? otherProfileVanishedFuture,
      bool isIdentityResolving = false,
      Stream<ConversationState>? stateStream,
      ImagePicker? videoPicker,
      ProfileReader? profileReadRepository,
      FollowRepository? followRepository,
      List<Override> extraOverrides = const [],
      Locale? locale,
      SharedPreferences? sharedPreferences,
    }) {
      final effectiveState = state ?? const ConversationState();
      if (restoreStatus != null) {
        whenListen(
          mockRestoreStatusCubit,
          Stream<DmRestoreStatusState>.value(restoreStatus),
          initialState: restoreStatus,
        );
      }
      // `previousState` seeds a different initial state so the emission below
      // is a real transition. The view's send-outcome listener is gated on
      // `previous.sendStatus != current.sendStatus`, so a state emitted as both
      // initial and stream value never reaches it.
      whenListen(
        mockBloc,
        stateStream ?? Stream<ConversationState>.value(effectiveState),
        initialState: previousState ?? effectiveState,
      );

      final app = testMaterialApp(
        mockSharedPreferences: sharedPreferences,
        mockAuthService: mockAuthService,
        mockNostrService: mockNostrClient,
        mockFollowRepository: followRepository,
        locale: locale,
        additionalOverrides: [
          videosRepositoryProvider.overrideWithValue(mockVideosRepository),
          watermarkDownloadServiceProvider.overrideWithValue(
            mockWatermarkDownloadService,
          ),
          profileRepositoryProvider.overrideWithValue(null),
          profileReadRepositoryProvider.overrideWithValue(
            profileReadRepository,
          ),
          fetchUserProfileProvider(
            counterparty,
          ).overrideWith(
            (ref) => otherProfileFuture ?? Future.value(otherProfile),
          ),
          userProfileStatsReactiveProvider(
            counterparty,
          ).overrideWith((ref) => Stream.value(otherStats)),
          profileVanishedProvider(
            counterparty,
          ).overrideWith((ref) => otherProfileVanished),
          profileVanishedSnapshotProvider(
            counterparty,
          ).overrideWith(
            (ref) =>
                otherProfileVanishedFuture ??
                Future.value(otherProfileVanished),
          ),
          profileIdentityResolvingProvider(
            counterparty,
          ).overrideWithValue(isIdentityResolving),
          // The view now reads the blocklist eagerly in build() to filter
          // reaction reactors, so every pump needs a stubbed repository.
          contentBlocklistRepositoryProvider.overrideWithValue(mockBlocklist),
          nip05VerificationProvider.overrideWith(
            (ref, pubkey) async => Nip05VerificationStatus.none,
          ),
          followRelationshipProvider.overrideWith(
            (ref, pubkey) => Stream.value(FollowRelationship.mutual),
          ),
          if (videoPicker != null)
            dmVideoPickerProvider.overrideWithValue(videoPicker),
          ...extraOverrides,
        ],
        home: BlocProvider<ConversationBloc>.value(
          value: mockBloc,
          child: BlocProvider<CollaboratorInviteActionsCubit>.value(
            value: mockInviteActionsCubit,
            child: BlocProvider<ConversationReactionsCubit>.value(
              value: mockReactionsCubit,
              child: BlocProvider<DmRestoreStatusCubit>.value(
                value: mockRestoreStatusCubit,
                child: BlocProvider<ConversationActionsCubit>.value(
                  value: mockActionsCubit,
                  child: ConversationView(
                    conversationId: _conversationId,
                    participantPubkeys: counterparties ?? [counterparty],
                    subject: subject,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      return goRouter == null
          ? app
          : MockGoRouterProvider(goRouter: goRouter, child: app);
    }

    // A group has no single account for the one-to-one sheet to act on, so
    // it gets its own: its members and Leave (#11938).
    group('options sheet on a group thread', () {
      const secondPeer =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const groupPeers = [otherPubkey, secondPeer];

      late MockGoRouter goRouter;

      setUp(() {
        goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        when(goRouter.pop).thenReturn(null);
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
      });

      // The empty thread behind the sheet draws the group avatar, which asks
      // the blocklist whether each member's face may show.
      setUp(stubNobodyHiddenFromDms);

      Future<void> openOptions(
        WidgetTester tester, {
        required List<String> counterparties,
      }) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: counterparties,
            goRouter: goRouter,
            state: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          ),
        );
        await tester.pump();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('offers Group members and Leave group, and nothing that '
          'acts on one member', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: groupPeers);

        expect(find.byType(GroupOptionsSheet), findsOneWidget);
        expect(find.text(l10n.inboxGroupMembers), findsOneWidget);
        expect(find.text(l10n.inboxRenameGroup), findsOneWidget);
        expect(find.text(l10n.inboxActionLeaveGroup), findsOneWidget);
        expect(find.byType(MoreSheetContent), findsNothing);
        expect(find.text(l10n.profileCopyPublicKey), findsNothing);
        expect(
          find.textContaining(l10n.profileBlockDisplayName('')),
          findsNothing,
        );
        expect(
          find.textContaining(l10n.profileReportDisplayName('')),
          findsNothing,
        );
      });

      testWidgets('Group members opens the member list', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: groupPeers);

        await tester.tap(find.text(l10n.inboxGroupMembers));
        await tester.pumpAndSettle();

        verify(
          () => goRouter.push<void>(
            RoutePaths.groupMembersForId(_conversationId),
            extra: groupPeers,
          ),
        ).called(1);
      });

      group('Rename group', () {
        Future<Object?> renameExtra(
          WidgetTester tester, {
          String? subject,
          ConversationState state = const ConversationState(
            status: ConversationStatus.loaded,
          ),
        }) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.pumpWidget(
            buildSubject(
              counterparties: groupPeers,
              goRouter: goRouter,
              subject: subject,
              state: state,
            ),
          );
          await tester.pump();
          await tester.tap(
            find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.inboxRenameGroup));
          await tester.pumpAndSettle();
          return verify(
            () => goRouter.push<void>(
              RoutePaths.renameGroupForId(_conversationId),
              extra: captureAny(named: 'extra'),
            ),
          ).captured.single;
        }

        testWidgets('opens the rename screen with the members and the name', (
          tester,
        ) async {
          final extra = await renameExtra(tester, subject: 'Pier crew');

          expect(
            extra,
            equals({'participantPubkeys': groupPeers, 'subject': 'Pier crew'}),
          );
        });

        testWidgets('starts from a name the thread received after it opened', (
          tester,
        ) async {
          final extra = await renameExtra(
            tester,
            subject: 'Pier crew',
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: 'f' * 64,
                  conversationId: _conversationId,
                  senderPubkey: secondPeer,
                  content: '',
                  createdAt: 1700000000,
                  giftWrapId: 'e' * 64,
                  subject: 'Night swim',
                ),
              ],
            ),
          );

          expect(
            extra,
            equals({'participantPubkeys': groupPeers, 'subject': 'Night swim'}),
          );
        });

        testWidgets('sends no name for an unnamed group', (tester) async {
          final extra = await renameExtra(tester);

          expect(extra, equals({'participantPubkeys': groupPeers}));
        });
      });

      testWidgets('Leave group asks first and leaves nothing on Cancel', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: groupPeers);

        await tester.tap(find.text(l10n.inboxActionLeaveGroup));
        await tester.pumpAndSettle();

        expect(find.text(l10n.inboxLeaveGroupConfirmTitle), findsOneWidget);
        await tester.tap(find.text(l10n.commonCancel));
        await tester.pumpAndSettle();

        expect(find.byType(GroupOptionsSheet), findsNothing);
        verifyNever(() => mockActionsCubit.removeConversation(any()));
      });

      testWidgets('confirming Leave group leaves this group and closes it', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.removeConversation(any()),
        ).thenAnswer((_) async => RemoveConversationOutcome.removed);
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: groupPeers);

        await tester.tap(find.text(l10n.inboxActionLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.inboxLeaveGroupConfirmConfirm));
        await tester.pumpAndSettle();

        verify(
          () => mockActionsCubit.removeConversation(_conversationId),
        ).called(1);
        verify(goRouter.pop).called(1);
        expect(find.text(l10n.inboxLeftGroup), findsOneWidget);
      });

      testWidgets('a failed leave says so and keeps the thread open', (
        tester,
      ) async {
        when(
          () => mockActionsCubit.removeConversation(any()),
        ).thenAnswer((_) async => RemoveConversationOutcome.failed);
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: groupPeers);

        await tester.tap(find.text(l10n.inboxActionLeaveGroup));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.inboxLeaveGroupConfirmConfirm));
        await tester.pumpAndSettle();

        verifyNever(goRouter.pop);
        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
      });

      testWidgets('a 1:1 thread keeps its own sheet, with Report and Block', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await openOptions(tester, counterparties: const [otherPubkey]);

        expect(find.byType(MoreSheetContent), findsOneWidget);
        expect(find.byType(GroupOptionsSheet), findsNothing);
        expect(
          find.textContaining(l10n.profileBlockDisplayName('')),
          findsOneWidget,
        );
        expect(
          find.textContaining(l10n.profileReportDisplayName('')),
          findsOneWidget,
        );
      });
    });

    // NIP-17: the newest subject names the room. A rename is a message with
    // no text, drawn as a line across the thread rather than a bubble.
    group('a group rename', () {
      const secondPeer =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const groupPeers = [otherPubkey, secondPeer];
      final maya = UserProfile(
        pubkey: otherPubkey,
        displayName: 'Maya',
        rawData: const {},
        createdAt: now,
        eventId: 'c' * 64,
      );

      setUp(stubNobodyHiddenFromDms);

      DmMessage message({
        required String id,
        required String sender,
        required int createdAt,
        String content = '',
        String? subject,
      }) => DmMessage(
        id: id * 64,
        conversationId: _conversationId,
        senderPubkey: sender,
        content: content,
        createdAt: createdAt,
        giftWrapId: '${id}0' * 32,
        subject: subject,
      );

      testWidgets('is a line, not a bubble, and retitles the thread', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            subject: 'Old name',
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                message(
                  id: 'a',
                  sender: currentPubkey,
                  createdAt: 1700000060,
                  subject: 'Pier crew',
                ),
                message(
                  id: 'b',
                  sender: secondPeer,
                  createdAt: 1700000000,
                  content: 'hello',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsOneWidget,
        );
        expect(find.byType(DmGroupRenameNotice), findsOneWidget);
        expect(find.byType(MessageBubble), findsOneWidget);
        expect(find.text('Pier crew'), findsOneWidget);
        expect(find.text('Old name'), findsNothing);
      });

      testWidgets('marks a message with text that changes the name, above its '
          'bubble', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                message(
                  id: 'a',
                  sender: currentPubkey,
                  createdAt: 1700000060,
                  content: 'new name, same crew',
                  subject: 'Pier crew',
                ),
                message(
                  id: 'b',
                  sender: currentPubkey,
                  createdAt: 1700000000,
                  content: 'hello',
                  subject: 'Old name',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.inboxGroupRenamedByYou('Old name')),
          findsNothing,
        );
        expect(find.byType(MessageBubble), findsNWidgets(2));
      });

      testWidgets('names the member who renamed it, not the viewer', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            otherProfile: maya,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                message(
                  id: 'a',
                  sender: otherPubkey,
                  createdAt: 1700000060,
                  subject: 'Pier crew',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.inboxGroupRenamedBy('Maya', 'Pier crew')),
          findsOneWidget,
        );
        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsNothing,
        );
        expect(find.byType(MessageBubble), findsNothing);
      });

      testWidgets("marks a member's message with text that changes the name, "
          'above its bubble', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            otherProfile: maya,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                message(
                  id: 'a',
                  sender: otherPubkey,
                  createdAt: 1700000060,
                  content: 'new name, same crew',
                  subject: 'Pier crew',
                ),
                message(
                  id: 'b',
                  sender: otherPubkey,
                  createdAt: 1700000000,
                  content: 'hello',
                  subject: 'Old name',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.inboxGroupRenamedBy('Maya', 'Pier crew')),
          findsOneWidget,
        );
        expect(find.text('new name, same crew'), findsOneWidget);
      });

      // With no text the message is a rename anywhere else, so only the
      // one-to-one keeps the line away.
      testWidgets('is not drawn in a 1:1 thread', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                message(
                  id: 'a',
                  sender: otherPubkey,
                  createdAt: 1700000000,
                  subject: 'Topic',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(DmGroupRenameNotice), findsNothing);
        expect(find.byType(MessageBubble), findsOneWidget);
      });

      testWidgets(
        'marks a failed own rename, keeps the old title, and opens retry/delete on tap',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final rumorId = 'f' * 64;
          await tester.pumpWidget(
            buildSubject(
              counterparties: groupPeers,
              subject: 'Old name',
              state: ConversationState(
                status: ConversationStatus.loaded,
                pendingOutgoing: [
                  OutgoingDm(
                    id: 'q-failed-rename',
                    conversationId: _conversationId,
                    recipientPubkey: otherPubkey,
                    content: '',
                    createdAt: 1700000060,
                    rumorEventJson:
                        '{"id":"$rumorId","tags":[["subject","Pier crew"]]}',
                    recipientWrapStatus: OutgoingWrapStatus.failed,
                    selfWrapStatus: OutgoingWrapStatus.failed,
                    queuedAt: DateTime.fromMillisecondsSinceEpoch(
                      1700000060 * 1000,
                    ),
                    ownerPubkey: currentPubkey,
                    sendBatchId: 'batch-rename-fail',
                  ),
                ],
              ),
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
            findsOneWidget,
          );
          expect(find.text(l10n.dmStatusFailed), findsOneWidget);
          expect(find.text('Old name'), findsOneWidget);

          await tester.tap(find.byType(DmGroupRenameNotice));
          await tester.pumpAndSettle();

          expect(find.text(l10n.dmSendFailedMessage), findsOneWidget);
          expect(find.text(l10n.dmMessageActionRetrySend), findsOneWidget);
          expect(find.text(l10n.dmMessageActionCancelSend), findsOneWidget);
        },
      );

      // The tap opens the same resend-or-delete sheet as a failed bubble, so
      // it is named the same way.
      testWidgets('tells a screen reader what tapping a failed own rename '
          'does', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(
            buildSubject(
              counterparties: groupPeers,
              state: ConversationState(
                status: ConversationStatus.loaded,
                pendingOutgoing: [
                  OutgoingDm(
                    id: 'q-failed-rename',
                    conversationId: _conversationId,
                    recipientPubkey: otherPubkey,
                    content: '',
                    createdAt: 1700000060,
                    rumorEventJson:
                        '{"id":"${'f' * 64}",'
                        '"tags":[["subject","Pier crew"]]}',
                    recipientWrapStatus: OutgoingWrapStatus.failed,
                    selfWrapStatus: OutgoingWrapStatus.failed,
                    queuedAt: DateTime.fromMillisecondsSinceEpoch(
                      1700000060 * 1000,
                    ),
                    ownerPubkey: currentPubkey,
                    sendBatchId: 'batch-rename-fail',
                  ),
                ],
              ),
            ),
          );
          await tester.pump();

          expect(
            tester.getSemantics(find.byType(DmGroupRenameNotice)),
            isSemantics(
              isButton: true,
              onTapHint: l10n.dmMessageBubbleFailedTapHint,
            ),
          );
        } finally {
          semantics.dispose();
        }
      });

      // A refusal is final: the line says why and offers nothing to retry.
      testWidgets('marks a refused own rename and opens nothing on tap', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            subject: 'Old name',
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingOutgoing: [
                OutgoingDm(
                  id: 'q-blocked-rename',
                  conversationId: _conversationId,
                  recipientPubkey: otherPubkey,
                  content: '',
                  createdAt: 1700000060,
                  rumorEventJson:
                      '{"id":"${'f' * 64}","tags":[["subject","Pier crew"]]}',
                  recipientWrapStatus: OutgoingWrapStatus.blocked,
                  selfWrapStatus: OutgoingWrapStatus.blocked,
                  queuedAt: DateTime.fromMillisecondsSinceEpoch(
                    1700000060 * 1000,
                  ),
                  ownerPubkey: currentPubkey,
                  sendBatchId: 'batch-rename-blocked',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsOneWidget,
        );
        expect(find.text(l10n.dmSendBlockedRetiredMessage), findsOneWidget);

        await tester.tap(find.byType(DmGroupRenameNotice));
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmSendFailedMessage), findsNothing);
        expect(find.text(l10n.dmMessageActionRetrySend), findsNothing);
      });

      // A group whose every member is blocked is read-only, and a resend
      // would reach the members the viewer blocked (#10150).
      testWidgets('offers no retry for a failed own rename when every member '
          'is blocked', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
        when(() => mockBlocklist.isBlocked(secondPeer)).thenReturn(true);
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingOutgoing: [
                OutgoingDm(
                  id: 'q-failed-rename',
                  conversationId: _conversationId,
                  recipientPubkey: otherPubkey,
                  content: '',
                  createdAt: 1700000060,
                  rumorEventJson:
                      '{"id":"${'f' * 64}","tags":[["subject","Pier crew"]]}',
                  recipientWrapStatus: OutgoingWrapStatus.failed,
                  selfWrapStatus: OutgoingWrapStatus.failed,
                  queuedAt: DateTime.fromMillisecondsSinceEpoch(
                    1700000060 * 1000,
                  ),
                  ownerPubkey: currentPubkey,
                  sendBatchId: 'batch-rename-fail',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsOneWidget,
        );
        expect(find.text(l10n.dmStatusFailed), findsOneWidget);

        await tester.tap(find.byType(DmGroupRenameNotice));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.dmMessageActionRetrySend),
          findsNothing,
          reason: 'a retry would send the rename to the blocked members',
        );
        verifyNever(
          () => mockBloc.add(
            any(that: isA<ConversationFullSendRecoveryRequested>()),
          ),
        );
      });

      testWidgets('marks a rename that did not reach every member', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final msg = message(
          id: 'a',
          sender: currentPubkey,
          createdAt: 1700000060,
          subject: 'Pier crew',
        );
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupPeers,
            subject: 'Old name',
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: msg.id,
                  conversationId: msg.conversationId,
                  senderPubkey: msg.senderPubkey,
                  content: msg.content,
                  createdAt: msg.createdAt,
                  giftWrapId: msg.giftWrapId,
                  subject: msg.subject,
                  sendBatchId: 'batch-partial',
                ),
              ],
              pendingOutgoing: [
                OutgoingDm(
                  id: 'q-stopped',
                  conversationId: _conversationId,
                  recipientPubkey: secondPeer,
                  content: '',
                  createdAt: 1700000060,
                  rumorEventJson:
                      '{"id":"${'e' * 64}","tags":[["subject","Pier crew"]]}',
                  recipientWrapStatus: OutgoingWrapStatus.cancelled,
                  selfWrapStatus: OutgoingWrapStatus.sent,
                  queuedAt: DateTime.fromMillisecondsSinceEpoch(
                    1700000060 * 1000,
                  ),
                  ownerPubkey: currentPubkey,
                  sendBatchId: 'batch-partial',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
          findsOneWidget,
        );
        expect(find.text(l10n.dmStatusNotSentToEveryone), findsOneWidget);
      });
    });

    // A note to yourself carries drafts between your own devices, so an own
    // draft opens there and nowhere else. Another member's draft opens in a
    // group as in a one-to-one chat.
    group('an own shared draft', () {
      final ownDraft = DmMessage(
        id: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: currentPubkey,
        content: 'https://media.example.test/encrypted',
        createdAt: 1,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        messageKind: 15,
        fileMetadata: DmFileMetadata(
          fileType: DmFileMetadata.editableDraftMimeType,
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: '00' * 32,
          decryptionNonce: '00' * 12,
          fileHash: 'ab' * 32,
        ),
      );

      testWidgets('opens in a note to yourself', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparty: currentPubkey,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownDraft],
            ),
          ),
        );
        await tester.pump();

        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
        expect(find.text(l10n.dmOpenDraft), findsOneWidget);
      });

      testWidgets('does not open in a chat with someone else', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownDraft],
            ),
          ),
        );
        await tester.pump();

        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
        expect(find.text(l10n.dmOpenDraft), findsNothing);
      });

      testWidgets('does not open in a group', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: const [otherPubkey, _groupDraftPeer],
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownDraft],
            ),
          ),
        );
        await tester.pump();

        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
        expect(find.text(l10n.dmOpenDraft), findsNothing);
      });

      testWidgets("a member's draft opens in a group", (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparties: const [otherPubkey, _groupDraftPeer],
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: ownDraft.id,
                  conversationId: ownDraft.conversationId,
                  senderPubkey: _groupDraftPeer,
                  content: ownDraft.content,
                  createdAt: ownDraft.createdAt,
                  giftWrapId: ownDraft.giftWrapId,
                  messageKind: ownDraft.messageKind,
                  fileMetadata: ownDraft.fileMetadata,
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
        expect(find.text(l10n.dmOpenDraft), findsOneWidget);
      });
    });

    group('a note to yourself', () {
      testWidgets('is named "Me" in its header, not with your own name', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparty: currentPubkey,
            otherProfile: UserProfile(
              pubkey: currentPubkey,
              displayName: 'Alex',
              rawData: const {},
              createdAt: DateTime(2026),
              eventId: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
            ),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(ConversationAppBar),
            matching: find.text(l10n.dmNoteToSelfName),
          ),
          findsOneWidget,
        );
        expect(find.text('Alex'), findsNothing);
      });

      // Report and Block would act on the viewer's own account.
      testWidgets('offers no Report or Block in its options, keeps Copy', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.pumpWidget(
          buildSubject(
            counterparty: currentPubkey,
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();

        expect(find.byType(MoreSheetContent), findsOneWidget);
        expect(find.text(l10n.profileCopyPublicKey), findsOneWidget);
        expect(
          find.textContaining(l10n.profileBlockDisplayName('')),
          findsNothing,
        );
        expect(
          find.textContaining(l10n.profileReportDisplayName('')),
          findsNothing,
        );
      });
    });

    group('options sheet unfollow', () {
      testWidgets('never follows the account when Unfollow is chosen', (
        tester,
      ) async {
        final followRepository = createMockFollowRepository(
          followingPubkeys: const [otherPubkey],
        );
        when(() => followRepository.isFollowing(otherPubkey)).thenReturn(true);
        when(
          () => followRepository.follow(otherPubkey),
        ).thenAnswer((_) async {});
        when(
          () => followRepository.unfollow(otherPubkey),
        ).thenAnswer((_) async {});
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          buildSubject(
            followRepository: followRepository,
            state: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();
        // The follow list changes while the sheet is open.
        when(
          () => followRepository.isFollowing(otherPubkey),
        ).thenReturn(false);
        await tester.tap(
          find.textContaining(l10n.profileUnfollowDisplayName('')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        verifyNever(() => followRepository.follow(otherPubkey));
        verifyNever(() => followRepository.followWithResult(otherPubkey));
        verify(() => followRepository.unfollow(otherPubkey)).called(1);
      });

      testWidgets('tells the user when the unfollow fails', (tester) async {
        final followRepository = createMockFollowRepository(
          followingPubkeys: const [otherPubkey],
        );
        when(() => followRepository.isFollowing(otherPubkey)).thenReturn(true);
        when(
          () => followRepository.unfollow(otherPubkey),
        ).thenAnswer((_) async => throw Exception('publish failed'));
        final l10n = lookupAppLocalizations(const Locale('en'));

        await tester.pumpWidget(
          buildSubject(
            followRepository: followRepository,
            state: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.textContaining(l10n.profileUnfollowDisplayName('')),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text(l10n.followersUpdateFollowFailed), findsOneWidget);
      });
    });

    // Both ways of reporting from a conversation open a private report: one
    // that never becomes a public kind-1984 naming the counterparty (#7340).
    group('reporting from a conversation', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      const received = 'the message they sent me';

      Widget subjectWithReceivedMessage({String from = otherPubkey}) =>
          buildSubject(
            counterparty: from,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
                  conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
                  senderPubkey: from,
                  content: received,
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
                ),
              ],
            ),
          );

      void useTallSurface(WidgetTester tester) {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
      }

      testWidgets('reporting a received message opens a private report that '
          'offers that message', (tester) async {
        useTallSurface(tester);
        await tester.pumpWidget(subjectWithReceivedMessage());
        await tester.pump();

        await tester.longPress(find.text(received));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.dmMessageActionReport));
        await tester.pumpAndSettle();

        expect(find.byType(ReportContentDialog), findsOneWidget);
        expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
        expect(find.text(l10n.reportIncludeMessageTitle), findsOneWidget);
      });

      // The report would go to the account it is about (#7381).
      testWidgets('offers no Report on a message from the current moderation '
          'account', (tester) async {
        await tester.pumpWidget(
          subjectWithReceivedMessage(from: kModerationPubkeyHex),
        );
        await tester.pump();

        await tester.longPress(find.text(received));
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
        expect(find.text(l10n.dmMessageActionReport), findsNothing);
      });

      testWidgets('offers Report on a message from a retired moderation '
          'account', (tester) async {
        await tester.pumpWidget(
          subjectWithReceivedMessage(from: kLegacyModerationPubkeys.first),
        );
        await tester.pump();

        await tester.longPress(find.text(received));
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
      });

      // A file message's content is the encrypted file's URL, not words the
      // sender wrote, so there is nothing readable to include.
      testWidgets('reporting a received file message offers nothing to '
          'include', (tester) async {
        const fileUrl = 'https://media.example/encrypted';
        useTallSurface(tester);
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
                  conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
                  senderPubkey: otherPubkey,
                  content: fileUrl,
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
                  messageKind: 15,
                  fileMetadata: DmFileMetadata(
                    fileType: 'image/jpeg',
                    encryptionAlgorithm: 'aes-gcm',
                    decryptionKey: '00' * 32,
                    decryptionNonce: '00' * 12,
                    fileHash: 'ab' * 32,
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        await tester.longPress(find.text(l10n.inboxFileMessagePhoto));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.dmMessageActionReport));
        await tester.pumpAndSettle();

        // The sheet did open as a private message report.
        expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
        expect(find.text(l10n.reportIncludeMessageTitle), findsNothing);
      });

      testWidgets('reporting the account from the options sheet opens a '
          'private report', (tester) async {
        useTallSurface(tester);
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.textContaining(l10n.profileReportDisplayName('')),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ReportContentDialog), findsOneWidget);
        expect(find.text(l10n.reportPrivateNotice), findsOneWidget);
        expect(find.text(l10n.reportIncludeMessageTitle), findsNothing);
      });
    });

    group('back button', () {
      late MockGoRouter goRouter;

      setUp(() {
        goRouter = MockGoRouter();
        when(goRouter.pop).thenReturn(null);
      });

      Future<void> tapBack(WidgetTester tester) async {
        await tester.pumpWidget(
          buildSubject(
            goRouter: goRouter,
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.bySemanticsIdentifier(DiVineAppBarLeading.backButtonSemanticId),
        );
        await tester.pump();
      }

      testWidgets('returns to the page beneath the thread', (tester) async {
        when(goRouter.canPop).thenReturn(true);

        await tapBack(tester);

        verify(goRouter.pop).called(1);
      });

      testWidgets('opens the inbox when nothing is beneath the thread', (
        tester,
      ) async {
        when(goRouter.canPop).thenReturn(false);
        when(goRouter.pop).thenThrow(GoError('There is nothing to pop'));

        await tapBack(tester);

        verify(() => goRouter.go(InboxPage.path)).called(1);
      });
    });

    // The sheet and a group message's long-press share one block path, so the
    // one-to-one behavior is pinned here: a block closes the thread, an
    // unblock leaves it.
    group('options sheet block', () {
      const counterpartyName = 'Alice';
      late MockGoRouter goRouter;

      setUp(() {
        goRouter = MockGoRouter();
        when(goRouter.canPop).thenReturn(true);
        when(goRouter.pop).thenReturn(null);
        when(
          () => mockBlocklist.blockUser(
            any(),
            ourPubkey: any(named: 'ourPubkey'),
          ),
        ).thenAnswer((_) async => true);
        when(
          () => mockBlocklist.unblockUser(any()),
        ).thenAnswer((_) async => true);
      });

      Future<void> openOptions(WidgetTester tester) async {
        await tester.pumpWidget(
          buildSubject(
            goRouter: goRouter,
            otherProfile: UserProfile(
              pubkey: otherPubkey,
              displayName: counterpartyName,
              rawData: const {},
              createdAt: now,
              eventId: 'c' * 64,
            ),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();
        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('blocks the counterparty and closes the thread', (
        tester,
      ) async {
        await openOptions(tester);
        await tester.tap(
          find.text(l10n.profileBlockDisplayName(counterpartyName)),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(l10n.profileBlockConfirmButton(counterpartyName)),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockBlocklist.blockUser(otherPubkey, ourPubkey: currentPubkey),
        ).called(1);
        verify(goRouter.pop).called(1);
      });

      testWidgets('opens the inbox after a block when nothing is beneath the '
          'thread', (tester) async {
        when(goRouter.canPop).thenReturn(false);
        when(goRouter.pop).thenThrow(GoError('There is nothing to pop'));

        await openOptions(tester);
        await tester.tap(
          find.text(l10n.profileBlockDisplayName(counterpartyName)),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(l10n.profileBlockConfirmButton(counterpartyName)),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockBlocklist.blockUser(otherPubkey, ourPubkey: currentPubkey),
        ).called(1);
        verify(() => goRouter.go(InboxPage.path)).called(1);
      });

      testWidgets('unblocks the counterparty and leaves the thread open', (
        tester,
      ) async {
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

        await openOptions(tester);
        await tester.tap(
          find.text(l10n.profileUnblockDisplayName(counterpartyName)),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.profileUnblockButton));
        await tester.pumpAndSettle();

        verify(() => mockBlocklist.unblockUser(otherPubkey)).called(1);
        verifyNever(goRouter.pop);
      });
    });

    // A group thread is titled for the room, so nothing beside the title may
    // describe whichever counterparty sorted first: no identity line under
    // it, no profile behind a tap on it, and no member card while the thread
    // is empty.
    group('group thread header and empty state', () {
      const secondPeer =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const groupThread = [otherPubkey, secondPeer];
      const firstMemberNip05 = 'patrolb@example.com';
      final roomTitle =
          'Patrol B, ${UserProfile.defaultDisplayNameFor(secondPeer)}';
      final firstMemberProfilePath = OtherProfileScreen.pathForNpub(
        NostrKeyUtils.encodePubKey(otherPubkey),
      );
      final groupAvatar = find.byType(GroupConversationAvatar);

      // The group avatar draws every member, and asks the blocklist whether
      // each one's face may show.
      setUp(stubNobodyHiddenFromDms);

      UserProfile firstMember({
        String pubkey = otherPubkey,
        String? nip05,
        String? picture,
      }) => UserProfile(
        pubkey: pubkey,
        displayName: 'Patrol B',
        nip05: nip05,
        picture: picture,
        rawData: const {},
        createdAt: now,
        eventId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
      );

      Finder inAppBar(Finder matching) => find.descendant(
        of: find.byType(ConversationAppBar),
        matching: matching,
      );

      Finder inEmptyState(Finder matching) => find.descendant(
        of: find.byType(EmptyConversation),
        matching: matching,
      );

      MockGoRouter stubbedGoRouter() {
        final goRouter = MockGoRouter();
        when(() => goRouter.push<void>(any())).thenAnswer((_) async {});
        return goRouter;
      }

      testWidgets('titles the app bar for the room, with no member identity '
          'line under it', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfile: firstMember(),
            otherStats: const ProfileStats(
              pubkey: otherPubkey,
              followers: 2100,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(inAppBar(find.text(roomTitle)), findsOneWidget);
        // The line a 1:1 header puts under the name for this same member —
        // see 'uses social proof instead of kind-0 name as handle'.
        expect(
          find.text(
            '${l10n.socialProofMutual} · '
            '${l10n.socialProofFollowerCount(2100, '2.1K')}',
          ),
          findsNothing,
        );
        // Nor anything else: the room title is the bar's only text.
        expect(inAppBar(find.byType(Text)), findsOneWidget);
      });

      testWidgets('shows no deleted-account line when the first member '
          'vanished', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfileVanished: true,
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          inAppBar(
            find.text(
              '${l10n.profileDeletedAccountName}, '
              '${UserProfile.defaultDisplayNameFor(secondPeer)}',
            ),
          ),
          findsOneWidget,
        );
        // What a 1:1 header puts under the name of a vanished account — see
        // 'a 1:1 thread still shows the deleted-account line' below.
        expect(
          find.text(l10n.inboxConversationDeletedAccountSubtitle),
          findsNothing,
        );
        expect(inAppBar(find.byType(Text)), findsOneWidget);
      });

      // An untitled room's title still carries its first member's name. A
      // room with a subject does not, so nothing of that member is left.
      testWidgets('a titled room shows its subject and nothing of its first '
          'member', (tester) async {
        const subject = 'Weekend trip';
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            subject: subject,
            otherProfile: firstMember(nip05: firstMemberNip05),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(inAppBar(find.text(subject)), findsOneWidget);
        expect(inAppBar(find.byType(Text)), findsOneWidget);
        expect(inEmptyState(find.text(subject)), findsOneWidget);
        expect(inEmptyState(groupAvatar), findsOneWidget);
        expect(find.textContaining('Patrol B'), findsNothing);
        expect(find.text(firstMemberNip05), findsNothing);
        expect(
          find.text(l10n.inboxConversationViewProfileButton),
          findsNothing,
        );
      });

      testWidgets('tapping the room title opens its members, not a '
          'profile', (tester) async {
        final goRouter = stubbedGoRouter();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfile: firstMember(),
            goRouter: goRouter,
          ),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(inAppBar(find.text(roomTitle)));
        await tester.pump();

        verify(
          () => goRouter.push<void>(
            RoutePaths.groupMembersForId(_conversationId),
            extra: groupThread,
          ),
        ).called(1);
        verifyNever(() => goRouter.push<void>(firstMemberProfilePath));
      });

      testWidgets('exposes the room title to assistive tech as a button', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfile: firstMember(),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          tester.getSemantics(inAppBar(find.text(roomTitle))),
          isSemantics(label: roomTitle, isButton: true, hasTapAction: true),
        );
        semantics.dispose();
      });

      testWidgets('names the room under the group avatar when there are no '
          'messages', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfile: firstMember(
              nip05: firstMemberNip05,
              picture: 'https://example.com/patrol-b.jpg',
            ),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(inEmptyState(find.text(roomTitle)), findsOneWidget);
        expect(inEmptyState(groupAvatar), findsOneWidget);
        expect(
          tester.widget<GroupConversationAvatar>(groupAvatar).memberPubkeys,
          equals(groupThread),
        );
      });

      testWidgets('shows none of the card for its first member when there '
          'are no messages', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: groupThread,
            otherProfile: firstMember(
              nip05: firstMemberNip05,
              picture: 'https://example.com/patrol-b.jpg',
            ),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyConversation), findsOneWidget);
        expect(
          find.text(l10n.inboxConversationViewProfileButton),
          findsNothing,
        );
        // Neither under the room title in the app bar nor on the card.
        expect(find.text(firstMemberNip05), findsNothing);
        // Their photo is one tile of the room's avatar, never the card's own.
        expect(
          inEmptyState(
            find.byWidgetPredicate(
              (widget) => widget is UserAvatar && widget.size == 96,
            ),
          ),
          findsNothing,
        );
      });

      group('first-member lookups', () {
        // Not the suite's `otherPubkey`: `buildSubject` already overrides
        // that pubkey's stats provider, and Riverpod rejects a second
        // override of one provider. These tests record the lookups, so they
        // need the first member's providers to themselves.
        const watchedMember =
            '7777777777777777777777777777777777777777777777777777777777777777';

        // Which of the lookups behind a 1:1 header's identity line the view
        // starts for the thread's first counterparty.
        Future<({bool nip05, bool followerCount, bool followRelationship})>
        pumpRecordingLookups(
          WidgetTester tester, {
          required List<String> counterparties,
        }) async {
          var nip05 = false;
          var followerCount = false;
          var followRelationship = false;

          await tester.pumpWidget(
            buildSubject(
              counterparties: counterparties,
              extraOverrides: [
                // A claimed NIP-05 is what makes a 1:1 header verify one.
                fetchUserProfileProvider(watchedMember).overrideWith(
                  (ref) => Future.value(
                    firstMember(
                      pubkey: watchedMember,
                      nip05: firstMemberNip05,
                    ),
                  ),
                ),
                nip05VerificationProvider(watchedMember).overrideWith((ref) {
                  nip05 = true;
                  return Nip05VerificationStatus.none;
                }),
                userProfileStatsReactiveProvider(watchedMember).overrideWith((
                  ref,
                ) {
                  followerCount = true;
                  return const Stream<ProfileStats?>.empty();
                }),
                followRelationshipProvider(watchedMember).overrideWith((ref) {
                  followRelationship = true;
                  return Stream.value(FollowRelationship.none);
                }),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          return (
            nip05: nip05,
            followerCount: followerCount,
            followRelationship: followRelationship,
          );
        }

        testWidgets('a group thread starts none of them', (tester) async {
          final started = await pumpRecordingLookups(
            tester,
            counterparties: const [watchedMember, secondPeer],
          );

          // The profile itself is still read: an untitled room is named for
          // its first member.
          expect(inAppBar(find.text(roomTitle)), findsOneWidget);
          expect(
            started,
            equals((
              nip05: false,
              followerCount: false,
              followRelationship: false,
            )),
          );
        });

        // Positive control for the test above: the same overrides do record
        // a lookup the view starts.
        testWidgets('a 1:1 thread still starts all of them', (tester) async {
          final started = await pumpRecordingLookups(
            tester,
            counterparties: const [watchedMember],
          );

          expect(
            started,
            equals((
              nip05: true,
              followerCount: true,
              followRelationship: true,
            )),
          );
        });
      });

      // The social-proof form of a 1:1 identity line is pinned by 'uses
      // social proof instead of kind-0 name as handle'; these two pin its
      // other forms, which the group tests above assert are absent.
      testWidgets('a 1:1 thread still shows a claimed NIP-05 under the name', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(otherProfile: firstMember(nip05: firstMemberNip05)),
        );
        await tester.pump();
        await tester.pump();

        expect(inAppBar(find.text('Patrol B')), findsOneWidget);
        expect(inAppBar(find.text(firstMemberNip05)), findsOneWidget);
      });

      testWidgets('a 1:1 thread still shows the deleted-account line', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(otherProfileVanished: true));
        await tester.pump();
        await tester.pump();

        expect(
          inAppBar(find.text(l10n.profileDeletedAccountName)),
          findsOneWidget,
        );
        expect(
          inAppBar(find.text(l10n.inboxConversationDeletedAccountSubtitle)),
          findsOneWidget,
        );
      });

      testWidgets('a 1:1 thread still opens the profile from its title', (
        tester,
      ) async {
        final goRouter = stubbedGoRouter();
        await tester.pumpWidget(
          buildSubject(otherProfile: firstMember(), goRouter: goRouter),
        );
        await tester.pump();
        await tester.pump();

        await tester.tap(inAppBar(find.text('Patrol B')));
        await tester.pump();

        verify(() => goRouter.push<void>(firstMemberProfilePath)).called(1);
      });

      testWidgets('a 1:1 thread still shows the card for the other person '
          'when there are no messages', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            otherProfile: firstMember(nip05: firstMemberNip05),
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(inEmptyState(find.text('Patrol B')), findsOneWidget);
        expect(inEmptyState(find.text(firstMemberNip05)), findsOneWidget);
        expect(
          inEmptyState(find.text(l10n.inboxConversationViewProfileButton)),
          findsOneWidget,
        );
        expect(inEmptyState(groupAvatar), findsNothing);
      });

      testWidgets('a 1:1 thread still opens the profile from its empty '
          'state', (tester) async {
        final goRouter = stubbedGoRouter();
        await tester.pumpWidget(
          buildSubject(
            otherProfile: firstMember(),
            state: const ConversationState(status: ConversationStatus.loaded),
            goRouter: goRouter,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.inboxConversationViewProfileButton));
        await tester.pump();

        verify(() => goRouter.push<void>(firstMemberProfilePath)).called(1);
      });
    });

    group('a message leaving the thread', () {
      DmMessage ownText(String id, String content, int secondsAgo) => DmMessage(
        id: id,
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: currentPubkey,
        content: content,
        createdAt: now.millisecondsSinceEpoch ~/ 1000 - secondsAgo,
        giftWrapId: 'w$id'.padRight(64, '0').substring(0, 64),
      );

      testWidgets('folds away instead of jumping out', (tester) async {
        final newer = ownText('1' * 64, 'stays below', 10);
        final deleted = ownText('2' * 64, 'deleted one', 20);
        final older = ownText('3' * 64, 'stays above', 30);
        final before = ConversationState(
          status: ConversationStatus.loaded,
          messages: [newer, deleted, older],
        );
        final states = StreamController<ConversationState>();
        addTearDown(states.close);
        await tester.pumpWidget(
          buildSubject(state: before, stateStream: states.stream),
        );
        await tester.pump();
        final height = tester
            .getSize(find.byKey(ValueKey(deleted.id)).first)
            .height;

        states.add(
          ConversationState(
            status: ConversationStatus.loaded,
            messages: [newer, older],
          ),
        );
        // One frame brings the state in, the next starts the fold.
        await tester.pump();
        await tester.pump();
        await tester.pump(DmLeavingMessages.duration ~/ 2);

        expect(find.text('deleted one'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(ValueKey(deleted.id)).first).height,
          inExclusiveRange(0, height),
        );

        await tester.pumpAndSettle();
        expect(find.text('deleted one'), findsNothing);
        expect(find.text('stays above'), findsOneWidget);
      });
    });

    group('sticker messages', () {
      DmMessage receivedText(
        String content, {
        List<List<String>> tags = const [],
      }) => DmMessage(
        id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: otherPubkey,
        content: content,
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        tags: tags,
      );

      testWidgets('shows a received sticker as the sticker', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                receivedText(
                  DmSticker.contentFor(DivineStickerName.balloonDog),
                  tags: [DmSticker.emojiTagFor(DivineStickerName.balloonDog)],
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.widget<DivineSticker>(find.byType(DivineSticker)).sticker,
          equals(DivineStickerName.balloonDog),
        );
        expect(find.text(':balloon_dog:'), findsNothing);
      });

      testWidgets('keeps a typed shortcode as text', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [receivedText(':balloon_dog:')],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(DivineSticker), findsNothing);
        expect(find.text(':balloon_dog:'), findsOneWidget);
      });

      group('between own bubbles', () {
        DmMessage own(
          String id,
          int secondsAgo,
          String content, {
          List<List<String>> tags = const [],
        }) => DmMessage(
          id: id * 64,
          conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          senderPubkey: currentPubkey,
          content: content,
          createdAt: clock.now().millisecondsSinceEpoch ~/ 1000 - secondsAgo,
          giftWrapId: '${id}f'.padRight(64, 'f'),
          tags: tags,
        );
        DmMessage sticker() => own(
          '2',
          20,
          DmSticker.contentFor(DivineStickerName.balloonDog),
          tags: [DmSticker.emojiTagFor(DivineStickerName.balloonDog)],
        );

        MessageBubble bubbleOf(WidgetTester tester, String text) =>
            tester.widget<MessageBubble>(
              find.ancestor(
                of: find.text(text),
                matching: find.byType(MessageBubble),
              ),
            );

        testWidgets('ends the run above a sticker, keeping its tail', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [sticker(), own('3', 30, 'before the sticker')],
              ),
            ),
          );
          await tester.pump();

          expect(bubbleOf(tester, 'before the sticker').isLastInGroup, isTrue);
        });

        testWidgets('starts a run below a sticker, with its time', (
          tester,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [own('1', 10, 'after the sticker'), sticker()],
              ),
            ),
          );
          await tester.pump();

          expect(bubbleOf(tester, 'after the sticker').isFirstInGroup, isTrue);
        });

        // A shard can register tests before midnight and run them the next
        // day. Create and format each message on the same clock. Adjacent
        // messages from the same sender would share one visible timestamp.
        for (final secondsAgo in [10, 30]) {
          final today = secondsAgo == 10;
          testWidgets(
            today
                ? 'shows a clock time for a message sent just after midnight'
                : 'shows Yesterday for a message sent just before midnight',
            (tester) async {
              await withClock(
                Clock.fixed(DateTime(2026, 2, 3, 0, 0, 15)),
                () async {
                  await tester.pumpWidget(
                    buildSubject(
                      state: ConversationState(
                        status: ConversationStatus.loaded,
                        messages: [own('1', secondsAgo, 'just sent')],
                      ),
                    ),
                  );
                  await tester.pump();

                  expect(find.text(l10n.timeVerboseNow), findsNothing);
                  expect(
                    find.descendant(
                      of: find.byType(MessageBubble),
                      matching: today
                          ? find.textContaining(RegExp(r'\d{1,2}[:.]\d{2}'))
                          : find.text(l10n.timeYesterday),
                    ),
                    findsOneWidget,
                  );
                },
              );
            },
          );
        }
      });
    });

    group('double-tap to like', () {
      DmMessage reactableMessage({required bool sent}) => DmMessage(
        id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: sent ? currentPubkey : otherPubkey,
        content: 'React to me',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
      );

      // WidgetTester has no built-in double tap: synthesize two taps at the
      // same point with a gap inside the double-tap window (> 40 ms min,
      // < 300 ms timeout). pumpAndSettle only AFTER the second tap so the
      // gap doesn't overrun the window and register as two single taps.
      Future<void> doubleTapBubble(WidgetTester tester) async {
        final center = tester.getCenter(find.text('React to me'));
        await tester.tapAt(center);
        await tester.pump(const Duration(milliseconds: 50));
        await tester.tapAt(center);
        await tester.pumpAndSettle();
      }

      List<ConversationReactionSet> capturedReactionSets() => verify(
        () => mockReactionsCubit.add(captureAny()),
      ).captured.whereType<ConversationReactionSet>().toList();

      testWidgets('received bubble adds a ❤️ reaction to the message', (
        tester,
      ) async {
        final message = reactableMessage(sent: false);
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        await doubleTapBubble(tester);

        final sets = capturedReactionSets();
        expect(sets, hasLength(1));
        expect(sets.single.emoji, kDefaultDmReactionEmojis.first);
        expect(sets.single.messageId, message.id);
        expect(sets.single.messageAuthorPubkey, otherPubkey);
      });

      testWidgets('own delivered bubble also adds a ❤️ reaction', (
        tester,
      ) async {
        final message = reactableMessage(sent: true);
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        await doubleTapBubble(tester);

        final sets = capturedReactionSets();
        expect(sets, hasLength(1));
        expect(sets.single.emoji, kDefaultDmReactionEmojis.first);
      });

      testWidgets('failed own send does not dispatch a reaction', (
        tester,
      ) async {
        final failedRow = OutgoingDm(
          id: 'rumor-failed-id',
          conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          recipientPubkey: otherPubkey,
          content: 'React to me',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          rumorEventJson: '{}',
          recipientWrapStatus: OutgoingWrapStatus.failed,
          selfWrapStatus: OutgoingWrapStatus.failed,
          queuedAt: now,
          ownerPubkey: currentPubkey,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingOutgoing: [failedRow],
            ),
          ),
        );
        await tester.pump();

        await doubleTapBubble(tester);

        verifyNever(() => mockReactionsCubit.add(any()));
      });

      testWidgets('retired moderation thread disables double-tap reactions', (
        tester,
      ) async {
        final retired = kLegacyModerationPubkeys.first;
        final message = DmMessage(
          id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          senderPubkey: retired,
          content: 'React to me',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        );

        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        await doubleTapBubble(tester);

        verifyNever(() => mockReactionsCubit.add(any()));
      });

      testWidgets('retired moderation long-press keeps actions but hides '
          'reaction choices', (tester) async {
        final retired = kLegacyModerationPubkeys.first;
        final message = DmMessage(
          id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
          senderPubkey: retired,
          content: 'React to me',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        );

        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        await tester.longPress(find.text('React to me'));
        await tester.pumpAndSettle();

        expect(find.text(kDefaultDmReactionEmojis.first), findsNothing);
        expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
      });
    });

    // #8428. A group thread's title names the room, so a bubble alone never
    // said who wrote it: every message from someone else looked the same.
    group('group thread authorship (#8428)', () {
      const alice = otherPubkey;
      const bob =
          '3333333333333333333333333333333333333333333333333333333333333333';
      const aliceName = 'Alice';
      const bobName = 'Bob';
      const ownName = 'Mia Myself';

      UserProfile profileFor(String pubkey, String name) => UserProfile(
        pubkey: pubkey,
        displayName: name,
        rawData: const {},
        createdAt: now,
        eventId: 'c' * 64,
      );

      // `buildSubject` already answers for the first counterparty; every other
      // pubkey in the thread resolves through the same four providers.
      List<Override> memberOverrides(
        String pubkey, {
        String? name,
        bool resolving = false,
      }) => [
        fetchUserProfileProvider(pubkey).overrideWith(
          (ref) async => name == null ? null : profileFor(pubkey, name),
        ),
        profileVanishedProvider(pubkey).overrideWith((ref) => false),
        profileIdentityResolvingProvider(pubkey).overrideWithValue(resolving),
      ];

      var nextSecond = 0;
      DmMessage messageFrom(String sender, String content) {
        nextSecond += 1;
        return DmMessage(
          id: nextSecond.toRadixString(16).padLeft(64, '0'),
          conversationId: 'c' * 64,
          senderPubkey: sender,
          content: content,
          createdAt: now.millisecondsSinceEpoch ~/ 1000 + nextSecond,
          giftWrapId: 'a' * 64,
        );
      }

      // Oldest first, the way people read it. The bloc hands the view newest
      // first, so the helper reverses.
      List<DmMessage> thread(List<(String, String)> chronological) {
        nextSecond = 0;
        return [
          for (final (sender, content) in chronological)
            messageFrom(sender, content),
        ].reversed.toList();
      }

      Widget groupThread(List<DmMessage> messages) => buildSubject(
        counterparties: const [alice, bob],
        otherProfile: profileFor(alice, aliceName),
        state: ConversationState(
          status: ConversationStatus.loaded,
          messages: messages,
        ),
        extraOverrides: [
          ...memberOverrides(bob, name: bobName),
          ...memberOverrides(currentPubkey, name: ownName),
        ],
      );

      Future<void> pumpThread(WidgetTester tester, Widget subject) async {
        await tester.pumpWidget(subject);
        await tester.pumpAndSettle();
      }

      double dy(WidgetTester tester, Finder finder) =>
          tester.getTopLeft(finder).dy;

      // Top of the screen first: the list is reversed, so the element order
      // of a finder runs newest to oldest.
      List<double> topDownDys(WidgetTester tester, Finder finder) => [
        for (var i = 0; i < finder.evaluate().length; i++)
          tester.getTopLeft(finder.at(i)).dy,
      ]..sort();

      testWidgets('names the sender above the first bubble of each run', (
        tester,
      ) async {
        await pumpThread(
          tester,
          groupThread(
            thread([
              (alice, 'alice one'),
              (alice, 'alice two'),
              (bob, 'bob one'),
              (currentPubkey, 'my reply'),
              (alice, 'alice three'),
            ]),
          ),
        );

        // Two runs by Alice and one by Bob: a caption for the second bubble
        // of Alice's first run would make this three.
        expect(find.text(aliceName), findsNWidgets(2));
        expect(find.text(bobName), findsOneWidget);
        final aliceDys = topDownDys(tester, find.text(aliceName));

        // Each name sits above the first bubble of its own run.
        expect(
          aliceDys.first,
          lessThan(dy(tester, find.text('alice one'))),
        );
        expect(
          dy(tester, find.text(bobName)),
          allOf(
            greaterThan(dy(tester, find.text('alice two'))),
            lessThan(dy(tester, find.text('bob one'))),
          ),
        );
        // Alice speaks again after Bob and the viewer, so she is named again.
        expect(
          aliceDys.last,
          allOf(
            greaterThan(dy(tester, find.text('my reply'))),
            lessThan(dy(tester, find.text('alice three'))),
          ),
        );
      });

      testWidgets("names nobody above the viewer's own messages", (
        tester,
      ) async {
        await pumpThread(
          tester,
          groupThread(
            thread([(alice, 'alice one'), (currentPubkey, 'my reply')]),
          ),
        );

        expect(find.text('my reply'), findsOneWidget);
        expect(find.text(ownName), findsNothing);
        expect(find.text(aliceName), findsOneWidget);
      });

      testWidgets('puts the sender in the screen-reader label of every '
          'bubble, not only the first of a run', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpThread(
          tester,
          groupThread(
            thread([(alice, 'alice one'), (alice, 'alice two')]),
          ),
        );

        for (final content in ['alice one', 'alice two']) {
          final node = tester.getSemantics(
            find.bySemanticsLabel(RegExp(content)),
          );
          expect(node.label, contains(aliceName), reason: content);
          // Read once: the visible caption is not a second node.
          expect(aliceName.allMatches(node.label), hasLength(1));
        }

        handle.dispose();
      });

      testWidgets('keeps a generated name out of the label while the '
          "member's profile is still resolving", (tester) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            counterparties: const [alice, bob],
            otherProfile: profileFor(alice, aliceName),
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: thread([(bob, 'bob one')]),
            ),
            extraOverrides: memberOverrides(bob, resolving: true),
          ),
        );
        await tester.pump();

        final node = tester.getSemantics(
          find.bySemanticsLabel(RegExp('bob one')),
        );
        expect(node.label, isNot(contains(bobName)));
        expect(
          node.label,
          isNot(contains(UserProfile.defaultDisplayNameFor(bob))),
        );

        handle.dispose();
      });

      testWidgets('a one-to-one thread shows no sender names at all', (
        tester,
      ) async {
        await pumpThread(
          tester,
          buildSubject(
            otherProfile: profileFor(alice, aliceName),
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: thread([
                (alice, 'alice one'),
                (alice, 'alice two'),
                (currentPubkey, 'my reply'),
                (alice, 'alice three'),
              ]),
            ),
            extraOverrides: memberOverrides(currentPubkey, name: ownName),
          ),
        );

        expect(find.text('alice three'), findsOneWidget);
        // The only "Alice" is the thread's own title.
        expect(find.text(aliceName), findsOneWidget);
        expect(find.text(ownName), findsNothing);
      });

      // One name was handed to every received row: the room's title in a
      // group, so an invite card that must name a person named the room.
      group('names the author, not the room', () {
        setUp(stubNobodyHiddenByPolicy);

        DmMessage inviteFrom(String sender, String dTag) {
          final message = messageFrom(
            sender,
            'You were invited to collaborate.',
          );
          return DmMessage(
            id: message.id,
            conversationId: message.conversationId,
            senderPubkey: sender,
            content: message.content,
            createdAt: message.createdAt,
            giftWrapId: message.giftWrapId,
            tags: [
              const ['divine', 'collab-invite'],
              ['a', '34236:$sender:$dTag', 'wss://relay.divine.video'],
              ['p', sender],
              const ['role', 'Collaborator'],
              ['title', dTag],
            ],
          );
        }

        testWidgets('titles each collaborator invite after who sent it', (
          tester,
        ) async {
          // Each invite card is tall; the default surface builds only one.
          await tester.binding.setSurfaceSize(const Size(800, 4000));
          addTearDown(() => tester.binding.setSurfaceSize(null));
          nextSecond = 0;
          final fromAlice = inviteFrom(alice, 'skate-loop');
          final fromBob = inviteFrom(bob, 'surf-loop');

          await pumpThread(
            tester,
            groupThread([fromBob, fromAlice]),
          );

          expect(
            find.textContaining(
              l10n.inboxCollabInvitePreviewTitleFrom(aliceName),
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining(
              l10n.inboxCollabInvitePreviewTitleFrom(bobName),
            ),
            findsOneWidget,
          );
        });

        testWidgets('titles a one-to-one invite after the person it is with', (
          tester,
        ) async {
          nextSecond = 0;
          await pumpThread(
            tester,
            buildSubject(
              otherProfile: profileFor(alice, aliceName),
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [inviteFrom(alice, 'skate-loop')],
              ),
            ),
          );

          expect(
            find.textContaining(
              l10n.inboxCollabInvitePreviewTitleFrom(aliceName),
            ),
            findsOneWidget,
          );
        });

        testWidgets(
          'does not render an invite card in a group when a member sends '
          "another member's video",
          (tester) async {
            nextSecond = 0;
            final message = messageFrom(alice, 'Check out this collab');
            final spoofed = DmMessage(
              id: message.id,
              conversationId: message.conversationId,
              senderPubkey: alice,
              content: message.content,
              createdAt: message.createdAt,
              giftWrapId: message.giftWrapId,
              tags: const [
                ['divine', 'collab-invite'],
                ['a', '34236:$bob:surf-loop', 'wss://relay.divine.video'],
                ['p', bob],
                ['role', 'Collaborator'],
                ['title', 'Surf loop'],
              ],
            );

            await pumpThread(tester, groupThread([spoofed]));

            expect(find.byType(CollaboratorInviteCard), findsNothing);
            expect(find.byType(MessageBubble), findsOneWidget);
            expect(find.text('Check out this collab'), findsOneWidget);
          },
        );

        testWidgets('leaves an invite untitled by name while its sender '
            'resolves, rather than naming the room', (tester) async {
          nextSecond = 0;
          await tester.pumpWidget(
            buildSubject(
              counterparties: const [alice, bob],
              otherProfile: profileFor(alice, aliceName),
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [inviteFrom(bob, 'surf-loop')],
              ),
              extraOverrides: memberOverrides(bob, resolving: true),
            ),
          );
          await tester.pump();

          expect(
            find.textContaining(l10n.inboxCollabInvitePreviewTitle),
            findsOneWidget,
          );
          expect(
            find.textContaining(l10n.inboxCollabInvitePreviewTitleFrom('')),
            findsNothing,
          );
        });
      });
    });

    // #6416. The header resolved the peer from kind-0 only, and neither
    // moderation key has one the app can read — the current account's is not on
    // the single relay production queries, and a retired key has no events at
    // all — so an enforcement thread was titled "Adjective Animal N".
    group('moderation identity', () {
      testWidgets('titles a retired moderation thread as Divine', (
        tester,
      ) async {
        final retired = kLegacyModerationPubkeys.first;

        await tester.pumpWidget(buildSubject(counterparty: retired));
        await tester.pump();

        expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
        expect(
          find.text(UserProfile.defaultDisplayNameFor(retired)),
          findsNothing,
        );
      });

      // #10151. A room's members are whoever its author listed, so a room is
      // never titled for the moderation account in it, even in production,
      // where that account's own profile carries Divine's name.
      testWidgets('titles a room that includes the moderation account for '
          'another member', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: [kModerationPubkeyHex, otherPubkey],
            extraOverrides: [
              fetchUserProfileProvider(kModerationPubkeyHex).overrideWith(
                (ref) => Future.value(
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
          ),
        );
        await tester.pump();

        // Named for the other member alone: the moderation account is
        // neither the room's name nor one of the names listed.
        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsWidgets,
        );
        expect(find.textContaining(l10n.inboxSupportRowTitle), findsNothing);
      });

      testWidgets('leaves an ordinary thread on its generated name', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsOneWidget,
        );
        expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
      });

      // Official branding follows recorded custody (#9963). The closed notice
      // and the missing composer are safety behaviors and hold for every
      // custody.
      group('by recorded custody (#9963)', () {
        final retired = shippedRetiredKey;
        const claimedNip05 = 'moderation@looks-official.example';

        Finder moderationMarkFinder() => find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.divineMark,
          description: 'bundled Divine mark',
        );

        Future<void> pumpThreadFor(
          WidgetTester tester,
          RetiredKeyCustody custody,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              counterparty: retired,
              state: const ConversationState(status: ConversationStatus.loaded),
              extraOverrides: [retiredKeyCustody(custody)],
              // The key's holder controls its kind-0, so the test gives it one
              // that tries to look official.
              otherProfile: UserProfile(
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
          testWidgets('${custody.name}: titled as Divine, with the mark', (
            tester,
          ) async {
            await pumpThreadFor(tester, custody);

            expect(find.text(l10n.inboxSupportRowTitle), findsWidgets);
            expect(moderationMarkFinder(), findsOneWidget);
            expect(find.text(l10n.dmFormerModerationAccountName), findsNothing);
          });
        }

        for (final custody in withdrawnCustodies) {
          testWidgets('${custody.name}: neutral title, no mark, no '
              'picture', (tester) async {
            await pumpThreadFor(tester, custody);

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

        // The header and the empty-conversation card both carry the line.
        for (final custody in keptCustodies) {
          testWidgets('${custody.name}: shows the NIP-05 the key published', (
            tester,
          ) async {
            await pumpThreadFor(tester, custody);

            expect(find.text(claimedNip05), findsNWidgets(2));
          });
        }

        for (final custody in withdrawnCustodies) {
          testWidgets('${custody.name}: hides the NIP-05 its holder chose', (
            tester,
          ) async {
            await pumpThreadFor(tester, custody);

            expect(find.text(claimedNip05), findsNothing);
          });

          // Without the handle the header would fall back to social proof,
          // which vouches for a key someone else may hold.
          testWidgets('${custody.name}: leaves the header subtitle empty', (
            tester,
          ) async {
            await pumpThreadFor(tester, custody);

            expect(find.text(l10n.socialProofMutual), findsNothing);
          });
        }

        for (final custody in RetiredKeyCustody.values) {
          testWidgets('${custody.name}: still closed, composer still gone', (
            tester,
          ) async {
            await pumpThreadFor(tester, custody);

            expect(find.byType(MessageInputBar), findsNothing);
            expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
          });
        }
      });
    });

    // #11005. The notices that replace the composer grow with the text, and
    // nothing bounded them, so at the largest size they pushed the header and
    // the thread itself off a phone screen.
    group('at the largest text size (#11005)', () {
      // iOS's largest Larger Text setting: body text goes from 17 to 53 pt.
      const largestIosTextScale = 53 / 17;
      const message = 'the last message in this thread';

      void useLargestTextOnAPhone(WidgetTester tester) {
        tester.view.physicalSize = const Size(1170, 2532);
        tester.view.devicePixelRatio = 3;
        tester.platformDispatcher.textScaleFactorTestValue =
            largestIosTextScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      }

      ConversationState threadFrom(String sender) => ConversationState(
        status: ConversationStatus.loaded,
        messages: [
          DmMessage(
            id: 'd' * 64,
            conversationId: 'c' * 64,
            senderPubkey: sender,
            content: message,
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'a' * 64,
          ),
        ],
      );

      Finder header(AppLocalizations strings) =>
          find.bySemanticsLabel(strings.inboxConversationOptionsLabel);

      testWidgets('a closed thread keeps its header and its messages', (
        tester,
      ) async {
        useLargestTextOnAPhone(tester);
        await tester.pumpWidget(
          buildSubject(
            counterparty: shippedRetiredKey,
            state: threadFrom(shippedRetiredKey),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(header(l10n).hitTestable(), findsOneWidget);
        expect(find.text(message).hitTestable(), findsOneWidget);
      });

      testWidgets("a closed thread's way out stays reachable", (tester) async {
        useLargestTextOnAPhone(tester);
        await tester.pumpWidget(
          buildSubject(
            counterparty: shippedRetiredKey,
            state: threadFrom(shippedRetiredKey),
          ),
        );
        await tester.pumpAndSettle();

        final wayOut = find.text(l10n.dmRetiredThreadOpenSupport);
        await tester.ensureVisible(wayOut);
        await tester.pumpAndSettle();

        expect(wayOut.hitTestable(), findsOneWidget);
      });

      // The read-only notices share the slot. English's blocked notice
      // happens to fit; German's, like nine other locales', does not.
      testWidgets('a blocked thread keeps its header and its messages', (
        tester,
      ) async {
        const german = Locale('de');
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
        useLargestTextOnAPhone(tester);
        await tester.pumpWidget(
          buildSubject(state: threadFrom(otherPubkey), locale: german),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(
          header(lookupAppLocalizations(german)).hitTestable(),
          findsOneWidget,
        );
        expect(find.text(message).hitTestable(), findsOneWidget);
      });

      // Page Up and Page Down scroll whatever holds the route's primary
      // scroll controller. Had the notice's scroll view taken it as well,
      // the key would find two scroll views and throw instead of scrolling.
      testWidgets("a closed thread's messages still scroll by keyboard", (
        tester,
      ) async {
        useLargestTextOnAPhone(tester);
        await tester.pumpWidget(
          buildSubject(
            counterparty: shippedRetiredKey,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                for (var i = 0; i < 30; i++)
                  DmMessage(
                    id: i.toRadixString(16).padLeft(64, 'd'),
                    conversationId: 'c' * 64,
                    senderPubkey: shippedRetiredKey,
                    content: 'message $i',
                    createdAt: now.millisecondsSinceEpoch ~/ 1000 - i,
                    giftWrapId: i.toRadixString(16).padLeft(64, 'a'),
                  ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        final thread = tester.state<ScrollableState>(
          find
              .ancestor(
                of: find.text('message 0'),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(thread.position.pixels, equals(0));

        await tester.sendKeyEvent(LogicalKeyboardKey.pageUp);
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(thread.position.pixels, greaterThan(0));
      });
    });

    // #7025. Reachable from the inbox's Blocked chip so a user asked for
    // screenshots of abusive DMs can produce them without unblocking — which
    // would re-expose them to the person they blocked. Readable, not writable.
    group('blocked thread', () {
      testWidgets('replaces the composer with the blocked notice', (
        tester,
      ) async {
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmBlockedThreadTitle), findsOneWidget);
        expect(find.text(l10n.dmBlockedThreadBody), findsOneWidget);
      });

      testWidgets('keeps the history on screen', (tester) async {
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id:
                      'dddddddddddddddddddddddddddddddd'
                      'ddddddddddddddddddddddddddddddddd',
                  conversationId:
                      'cccccccccccccccccccccccccccccccc'
                      'cccccccccccccccccccccccccccccccc',
                  senderPubkey: otherPubkey,
                  content: 'the abusive message',
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId:
                      'aaaaaaaabbbbbbbbccccccccdddddddd'
                      'aaaaaaaabbbbbbbbccccccccdddddddd',
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        // The whole point: removing the composer must not remove the evidence.
        expect(find.text('the abusive message'), findsOneWidget);
      });

      testWidgets('an unblocked counterparty keeps its composer', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(MessageInputBar), findsOneWidget);
        expect(find.text(l10n.dmBlockedThreadTitle), findsNothing);
      });

      // Blocking some members keeps a group writable, with a banner above the
      // composer saying whom and that they still get what the viewer sends.
      // Only a group with every member blocked is read-only (#10150).
      group('a group with a blocked member (#10150)', () {
        const bob =
            '3333333333333333333333333333333333333333333333333333333333333333';
        const carol =
            '5555555555555555555555555555555555555555555555555555555555555555';

        List<Override> memberOverrides(
          String pubkey, {
          String? name,
          bool resolving = false,
          bool vanished = false,
        }) => [
          fetchUserProfileProvider(pubkey).overrideWith(
            (ref) async => name == null
                ? null
                : UserProfile(
                    pubkey: pubkey,
                    displayName: name,
                    rawData: const {},
                    createdAt: now,
                    eventId: 'c' * 64,
                  ),
          ),
          profileVanishedProvider(pubkey).overrideWith((ref) => vanished),
          profileIdentityResolvingProvider(pubkey).overrideWithValue(resolving),
        ];

        testWidgets('keeps the composer and names the blocked member in a '
            'banner', (tester) async {
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
            ),
          );
          await tester.pump();

          expect(find.byType(MessageInputBar), findsOneWidget);
          expect(
            find.text(l10n.dmBlockedGroupMemberTitle('Bob')),
            findsOneWidget,
          );
          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(1)),
            findsOneWidget,
          );
          expect(
            find.text(l10n.dmStartChatWithoutBlockedAction(1)),
            findsOneWidget,
          );
          expect(find.text(l10n.dmBlockedGroupThreadBody), findsNothing);
        });

        // English says "them" for one person and for several, so only a
        // locale that tells them apart shows which count the banner passed.
        group('in a locale that tells one person from several', () {
          const spanish = Locale('es');
          final es = lookupAppLocalizations(spanish);

          testWidgets('speaks of one person when one member is blocked', (
            tester,
          ) async {
            when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
            final semantics = tester.ensureSemantics();
            try {
              await tester.pumpWidget(
                buildSubject(
                  counterparties: const [otherPubkey, bob],
                  extraOverrides: memberOverrides(bob, name: 'Bob'),
                  locale: spanish,
                ),
              );
              await tester.pump();

              expect(
                find.text(es.dmBlockedGroupMembersBannerBody(1)),
                findsOneWidget,
              );
              expect(
                find.text(es.dmBlockedGroupMembersBannerBody(2)),
                findsNothing,
              );
              expect(
                find.bySemanticsLabel(es.dmStartChatWithoutBlockedAction(1)),
                findsOneWidget,
              );
              expect(
                find.bySemanticsLabel(es.dmStartChatWithoutBlockedAction(2)),
                findsNothing,
              );
            } finally {
              semantics.dispose();
            }
          });

          testWidgets('speaks of several people when several are blocked', (
            tester,
          ) async {
            when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
            when(() => mockBlocklist.isBlocked(carol)).thenReturn(true);
            final semantics = tester.ensureSemantics();
            try {
              await tester.pumpWidget(
                buildSubject(
                  counterparties: const [otherPubkey, bob, carol],
                  locale: spanish,
                ),
              );
              await tester.pump();

              expect(
                find.text(es.dmBlockedGroupMembersBannerBody(2)),
                findsOneWidget,
              );
              expect(
                find.text(es.dmBlockedGroupMembersBannerBody(1)),
                findsNothing,
              );
              expect(
                find.bySemanticsLabel(es.dmStartChatWithoutBlockedAction(2)),
                findsOneWidget,
              );
            } finally {
              semantics.dispose();
            }
          });
        });

        testWidgets('counts the members when several are blocked', (
          tester,
        ) async {
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
          when(() => mockBlocklist.isBlocked(carol)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(counterparties: const [otherPubkey, bob, carol]),
          );
          await tester.pump();

          expect(find.byType(MessageInputBar), findsOneWidget);
          expect(
            find.text(l10n.dmBlockedGroupMembersTitle(2)),
            findsOneWidget,
          );
          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(2)),
            findsOneWidget,
          );
          expect(
            find.text(l10n.dmStartChatWithoutBlockedAction(2)),
            findsOneWidget,
          );
        });

        testWidgets('does not name a member whose account is deleted', (
          tester,
        ) async {
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob', vanished: true),
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.dmBlockedGroupMembersTitle(1)),
            findsOneWidget,
          );
          expect(
            find.text(
              l10n.dmBlockedGroupMemberTitle(l10n.profileDeletedAccountName),
            ),
            findsNothing,
          );
          expect(
            find.text(l10n.dmBlockedGroupMemberTitle('Bob')),
            findsNothing,
          );
        });

        testWidgets('does not name a member whose profile is still loading', (
          tester,
        ) async {
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, resolving: true),
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.dmBlockedGroupMembersTitle(1)),
            findsOneWidget,
          );
        });

        testWidgets('is read-only with the group notice when every member is '
            'blocked', (tester) async {
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
            ),
          );
          await tester.pump();

          expect(find.byType(MessageInputBar), findsNothing);
          expect(
            find.text(l10n.dmBlockedGroupMembersTitle(2)),
            findsOneWidget,
          );
          expect(find.text(l10n.dmBlockedGroupThreadBody), findsOneWidget);
          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(2)),
            findsNothing,
          );
          expect(
            find.text(l10n.dmStartChatWithoutBlockedAction(2)),
            findsNothing,
          );
        });

        // A rename is a message to every member, so it would undo the block
        // just as a reply would.
        testWidgets('offers no Rename group when every member is blocked', (
          tester,
        ) async {
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
          when(() => mockBlocklist.shouldFilterFromDms(any())).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              state: const ConversationState(
                status: ConversationStatus.loaded,
              ),
              extraOverrides: memberOverrides(bob, name: 'Bob'),
            ),
          );
          await tester.pump();
          expect(find.byType(MessageInputBar), findsNothing);

          await tester.tap(
            find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
          );
          await tester.pumpAndSettle();

          expect(find.byType(GroupOptionsSheet), findsOneWidget);
          expect(find.text(l10n.inboxGroupMembers), findsOneWidget);
          expect(find.text(l10n.inboxRenameGroup), findsNothing);
        });

        // A group with every member blocked reads like a blocked one-to-one:
        // the thread is read-only, so nothing collapses (#7025).
        testWidgets('shows messages in full when every member is blocked', (
          tester,
        ) async {
          const otherText = 'a message from the first blocked member';
          const bobText = 'a message from the second blocked member';
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
          when(
            () => mockBlocklist.dmHiddenPubkeys,
          ).thenReturn(const {otherPubkey, bob});

          DmMessage messageFrom(String sender, String content, int second) =>
              DmMessage(
                id: second.toRadixString(16).padLeft(64, '0'),
                conversationId: 'c' * 64,
                senderPubkey: sender,
                content: content,
                createdAt: now.millisecondsSinceEpoch ~/ 1000 + second,
                giftWrapId: 'a' * 64,
              );

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [
                  messageFrom(bob, bobText, 2),
                  messageFrom(otherPubkey, otherText, 1),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(otherText), findsOneWidget);
          expect(find.text(bobText), findsOneWidget);
          expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
          expect(find.text(l10n.dmBlockedGroupThreadBody), findsOneWidget);
        });

        // A three-person room with one member blocked leaves a one-to-one.
        testWidgets('opens a chat with the remaining members', (tester) async {
          final goRouter = MockGoRouter();
          when(
            () => goRouter.push<void>(any(), extra: any(named: 'extra')),
          ).thenAnswer((_) async {});
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
              goRouter: goRouter,
            ),
          );
          await tester.pump();
          await tester.tap(find.text(l10n.dmStartChatWithoutBlockedAction(1)));
          await tester.pump();

          verify(
            () => goRouter.push<void>(
              ConversationPage.pathForId(
                DmRepository.computeConversationId([
                  currentPubkey,
                  otherPubkey,
                ]),
              ),
              extra: [otherPubkey],
            ),
          ).called(1);
        });

        testWidgets('drops the banner and expands messages once the member is '
            'unblocked', (tester) async {
          const hiddenText = 'a message from the blocked member';
          var hidden = {bob};
          var bobBlocked = true;
          when(() => mockBlocklist.dmHiddenPubkeys).thenAnswer((_) => hidden);
          when(
            () => mockBlocklist.isBlocked(bob),
          ).thenAnswer((_) => bobBlocked);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [
                  DmMessage(
                    id: '1'.padLeft(64, '0'),
                    conversationId: 'c' * 64,
                    senderPubkey: bob,
                    content: hiddenText,
                    createdAt: now.millisecondsSinceEpoch ~/ 1000,
                    giftWrapId: 'a' * 64,
                  ),
                ],
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(1)),
            findsOneWidget,
          );
          expect(find.text(hiddenText), findsNothing);

          hidden = {};
          bobBlocked = false;
          ProviderScope.containerOf(
            tester.element(find.byType(ConversationView)),
          ).read(blocklistVersionProvider.notifier).increment();
          await tester.pump();

          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(1)),
            findsNothing,
          );
          expect(find.text(hiddenText), findsOneWidget);
        });

        // The composer stays mounted while the banner comes and goes, so a
        // draft survives unblocking from the member's profile.
        testWidgets('keeps a typed draft when the banner goes', (
          tester,
        ) async {
          const draft = 'half a thought';
          var bobBlocked = true;
          when(
            () => mockBlocklist.isBlocked(bob),
          ).thenAnswer((_) => bobBlocked);

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              extraOverrides: memberOverrides(bob, name: 'Bob'),
            ),
          );
          await tester.pump();
          await tester.enterText(
            find.descendant(
              of: find.byType(MessageInputBar),
              matching: find.byType(TextField),
            ),
            draft,
          );
          await tester.pump();

          bobBlocked = false;
          ProviderScope.containerOf(
            tester.element(find.byType(ConversationView)),
          ).read(blocklistVersionProvider.notifier).increment();
          await tester.pump();

          expect(
            find.text(l10n.dmBlockedGroupMembersBannerBody(1)),
            findsNothing,
          );
          expect(find.text(draft), findsOneWidget);
        });
      });

      // Removing the composer is not the whole of "read-only": a send that
      // hard-failed before the block is still on screen as a red bubble, and
      // its tap opens the recovery sheet whose primary action republishes the
      // rumor — a DM delivered to the account the viewer blocked, from the one
      // screen built to make that impossible.
      testWidgets('a failed own bubble cannot be resent', (tester) async {
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

        const content = 'a message that never got through';
        final failedRow = OutgoingDm(
          id: 'rumor-failed-id',
          conversationId:
              'cccccccccccccccccccccccccccccccc'
              'cccccccccccccccccccccccccccccccc',
          recipientPubkey: otherPubkey,
          content: content,
          createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          rumorEventJson: '{}',
          recipientWrapStatus: OutgoingWrapStatus.failed,
          selfWrapStatus: OutgoingWrapStatus.failed,
          queuedAt: DateTime(2026),
          ownerPubkey: currentPubkey,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingOutgoing: [failedRow],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The bubble stays: it is the viewer's own record of the exchange.
        expect(find.text(content), findsOneWidget);

        await tester.tap(find.text(content));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.dmMessageActionRetrySend),
          findsNothing,
          reason: 'the recovery sheet must not open in a blocked thread',
        );
        verifyNever(
          () => mockBloc.add(
            any(that: isA<ConversationFullSendRecoveryRequested>()),
          ),
        );
      });

      testWidgets(
        'a retained blocked bubble is visible, non-retryable, and locally '
        'deletable',
        (tester) async {
          final retired = kLegacyModerationPubkeys.first;
          const ownConversationId =
              '3434343434343434343434343434343434343434343434343434343434343434';
          const content = 'my retained appeal';
          final blockedRow = OutgoingDm(
            id: 'rumor-blocked-retired',
            conversationId: ownConversationId,
            recipientPubkey: retired,
            content: content,
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.blocked,
            selfWrapStatus: OutgoingWrapStatus.blocked,
            queuedAt: DateTime(2026),
            ownerPubkey: currentPubkey,
          );

          await tester.pumpWidget(
            buildSubject(
              counterparty: retired,
              state: ConversationState(
                status: ConversationStatus.loaded,
                pendingOutgoing: [blockedRow],
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(content), findsOneWidget);
          expect(find.text(l10n.dmSendBlockedRetiredMessage), findsOneWidget);

          await tester.tap(find.text(content));
          await tester.pumpAndSettle();
          expect(find.text(l10n.dmMessageActionRetrySend), findsNothing);

          await tester.longPress(find.text(content));
          await tester.pumpAndSettle();
          expect(find.text(l10n.dmMessageActionCancelSend), findsOneWidget);
          expect(
            find.text(l10n.dmMessageActionDeleteForEveryone),
            findsNothing,
          );

          await tester.tap(find.text(l10n.dmMessageActionCancelSend));
          await tester.pumpAndSettle();
          verify(
            () => mockBloc.add(
              const ConversationMessageDeleted(
                rumorId: 'rumor-blocked-retired',
              ),
            ),
          ).called(1);
          verifyNever(
            () => mockBloc.add(
              any(that: isA<ConversationFullSendRecoveryRequested>()),
            ),
          );
        },
      );
    });

    // Blocking or muting one member of a group hides that member, not the
    // group: their messages collapse behind Show and stay on the device, so
    // unblocking restores them with no reload (#7025). A one-to-one keeps
    // showing a blocked peer's messages in full.
    group('a group with a hidden member (#10150)', () {
      const bob =
          '3333333333333333333333333333333333333333333333333333333333333333';
      const hiddenText = 'a message from the hidden member';
      const visibleText = 'a message from everyone else';

      var hidden = <String>{};

      setUp(() {
        hidden = {bob};
        when(() => mockBlocklist.dmHiddenPubkeys).thenAnswer((_) => hidden);
      });

      DmMessage messageFrom(String sender, String content, int second) =>
          DmMessage(
            id: second.toRadixString(16).padLeft(64, '0'),
            conversationId: 'c' * 64,
            senderPubkey: sender,
            content: content,
            createdAt: now.millisecondsSinceEpoch ~/ 1000 + second,
            giftWrapId: 'a' * 64,
          );

      // Newest first, the order the bloc hands the view.
      Widget groupThread() => buildSubject(
        counterparties: const [otherPubkey, bob],
        state: ConversationState(
          status: ConversationStatus.loaded,
          messages: [
            messageFrom(otherPubkey, visibleText, 2),
            messageFrom(bob, hiddenText, 1),
          ],
        ),
        extraOverrides: [
          fetchUserProfileProvider(bob).overrideWith((ref) async => null),
          profileVanishedProvider(bob).overrideWith((ref) => false),
          profileIdentityResolvingProvider(bob).overrideWithValue(false),
        ],
      );

      testWidgets("collapses a blocked member's message behind Show", (
        tester,
      ) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

        await tester.pumpWidget(groupThread());
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmHiddenMessageLabel), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageShowAction), findsOneWidget);
        expect(find.text(hiddenText), findsNothing);
        expect(find.text(visibleText), findsOneWidget);
      });

      // Several collapsed rows each carry a Show, so each must say what it
      // reveals and announce as a button.
      testWidgets('reads the collapsed row as one button naming what it '
          'reveals', (tester) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
        final semantics = tester.ensureSemantics();
        try {
          await tester.pumpWidget(groupThread());
          await tester.pumpAndSettle();

          final data = tester
              .getSemantics(find.text(l10n.dmHiddenMessageLabel))
              .getSemanticsData();
          expect(data.label, contains(l10n.dmHiddenMessageLabel));
          expect(data.label, contains(l10n.dmHiddenMessageShowAction));
          expect(data.flagsCollection.isButton, isTrue);
          expect(data.hasAction(SemanticsAction.tap), isTrue);
        } finally {
          semantics.dispose();
        }
      });

      testWidgets('reveals the message when Show is tapped', (tester) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

        await tester.pumpWidget(groupThread());
        await tester.pumpAndSettle();
        expect(find.text(hiddenText), findsNothing);

        await tester.tap(find.text(l10n.dmHiddenMessageShowAction));
        await tester.pumpAndSettle();

        expect(find.text(hiddenText), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      // A newer message shifts every row's index; the revealed one must keep
      // its State rather than collapse again.
      testWidgets('keeps a revealed message open when a newer one arrives', (
        tester,
      ) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);
        final states = StreamController<ConversationState>();
        addTearDown(states.close);
        final hiddenMessage = messageFrom(bob, hiddenText, 1);
        final visibleMessage = messageFrom(otherPubkey, visibleText, 2);

        await tester.pumpWidget(
          buildSubject(
            counterparties: const [otherPubkey, bob],
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [visibleMessage, hiddenMessage],
            ),
            stateStream: states.stream,
            extraOverrides: [
              fetchUserProfileProvider(bob).overrideWith((ref) async => null),
              profileVanishedProvider(bob).overrideWith((ref) => false),
              profileIdentityResolvingProvider(bob).overrideWithValue(false),
            ],
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.dmHiddenMessageShowAction));
        await tester.pumpAndSettle();
        expect(find.text(hiddenText), findsOneWidget);

        const newerText = 'a newer message from everyone else';
        states.add(
          ConversationState(
            status: ConversationStatus.loaded,
            messages: [
              messageFrom(otherPubkey, newerText, 3),
              visibleMessage,
              hiddenMessage,
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(newerText), findsOneWidget);
        expect(find.text(hiddenText), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      testWidgets("shows a blocked peer's messages in full in a one-to-one", (
        tester,
      ) async {
        hidden = {otherPubkey};
        when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [messageFrom(otherPubkey, hiddenText, 1)],
            ),
          ),
        );
        await tester.pump();

        expect(find.text(hiddenText), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      testWidgets('collapses a member on our own mute list too', (
        tester,
      ) async {
        // Muted, not blocked: `isBlocked` stays false, so only the DM-hide
        // set names this member.
        await tester.pumpWidget(groupThread());
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmHiddenMessageLabel), findsOneWidget);
        expect(find.text(hiddenText), findsNothing);
        expect(find.byType(MessageInputBar), findsOneWidget);
      });

      testWidgets('does not open message actions from a collapsed message', (
        tester,
      ) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

        await tester.pumpWidget(groupThread());
        await tester.pumpAndSettle();

        await tester.longPress(find.text(l10n.dmHiddenMessageLabel));
        await tester.pumpAndSettle();
        expect(find.text(l10n.dmMessageActionCopyText), findsNothing);

        // The same gesture on the revealed message does open them, so the
        // absence above is the gate's doing.
        await tester.tap(find.text(l10n.dmHiddenMessageShowAction));
        await tester.pumpAndSettle();
        await tester.longPress(find.text(hiddenText));
        await tester.pumpAndSettle();
        expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
      });

      testWidgets('expands the message when the member is unblocked '
          'mid-thread', (tester) async {
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

        await tester.pumpWidget(groupThread());
        await tester.pumpAndSettle();
        expect(find.text(hiddenText), findsNothing);

        hidden = {};
        when(() => mockBlocklist.isBlocked(bob)).thenReturn(false);
        ProviderScope.containerOf(
          tester.element(find.byType(ConversationView)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pump();

        expect(find.text(hiddenText), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      // Block and Unblock sit on another member's message, beside Report, so a
      // member is dealt with from the words that prompted it. The thread stays
      // open: blocking one member keeps the group.
      group('blocking from a message', () {
        const aliceName = 'Alice';
        const bobName = 'Bob';
        const ownText = 'my own words';

        late MockGoRouter goRouter;

        setUp(() {
          goRouter = MockGoRouter();
          when(goRouter.pop).thenReturn(null);
          when(
            () => mockBlocklist.blockUser(
              any(),
              ourPubkey: any(named: 'ourPubkey'),
            ),
          ).thenAnswer((_) async => true);
          when(() => mockBlocklist.unblockUser(any())).thenAnswer(
            (_) async => true,
          );
        });

        UserProfile profileNamed(String pubkey, String name) => UserProfile(
          pubkey: pubkey,
          displayName: name,
          rawData: const {},
          createdAt: now,
          eventId: 'c' * 64,
        );

        // Newest first, the order the bloc hands the view.
        Widget namedGroupThread({
          bool bobVanished = false,
          bool bobResolving = false,
        }) => buildSubject(
          counterparties: const [otherPubkey, bob],
          otherProfile: profileNamed(otherPubkey, aliceName),
          goRouter: goRouter,
          state: ConversationState(
            status: ConversationStatus.loaded,
            messages: [
              messageFrom(currentPubkey, ownText, 3),
              messageFrom(otherPubkey, visibleText, 2),
              messageFrom(bob, hiddenText, 1),
            ],
          ),
          extraOverrides: [
            fetchUserProfileProvider(bob).overrideWith(
              (ref) async => bobResolving ? null : profileNamed(bob, bobName),
            ),
            profileVanishedProvider(bob).overrideWith((ref) => bobVanished),
            profileIdentityResolvingProvider(
              bob,
            ).overrideWithValue(bobResolving),
          ],
        );

        // The confirmation sheet is taller than the default 600 px surface.
        void useTallSurface(WidgetTester tester) {
          tester.view.physicalSize = const Size(800, 1400);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
        }

        Future<void> longPress(WidgetTester tester, String text) async {
          await tester.longPress(find.text(text));
          await tester.pumpAndSettle();
        }

        Future<void> revealHiddenMessage(WidgetTester tester) async {
          await tester.tap(find.text(l10n.dmHiddenMessageShowAction));
          await tester.pumpAndSettle();
        }

        Finder blockRows() => find.textContaining(l10n.inboxActionBlock(''));
        Finder unblockRows() =>
            find.textContaining(l10n.inboxActionUnblock(''));

        testWidgets("offers Block <name> on another member's message", (
          tester,
        ) async {
          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();

          await longPress(tester, visibleText);

          expect(
            find.text(l10n.inboxActionBlock(aliceName)),
            findsOneWidget,
          );
          expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
          expect(unblockRows(), findsNothing);
        });

        testWidgets("offers no Block on the viewer's own message", (
          tester,
        ) async {
          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();

          await longPress(tester, ownText);

          // The overlay is up, so the absence is the row's, not the sheet's.
          expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
          expect(blockRows(), findsNothing);
          expect(unblockRows(), findsNothing);
        });

        testWidgets('offers no Block on a group message with no sender', (
          tester,
        ) async {
          const unsignedText = 'no sender on record';
          await tester.pumpWidget(
            buildSubject(
              counterparties: const [otherPubkey, bob],
              goRouter: goRouter,
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [messageFrom('', unsignedText, 1)],
              ),
            ),
          );
          await tester.pumpAndSettle();

          await longPress(tester, unsignedText);

          expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
          expect(blockRows(), findsNothing);
          expect(unblockRows(), findsNothing);
        });

        testWidgets('offers no Block in a one-to-one thread', (tester) async {
          await tester.pumpWidget(
            buildSubject(
              goRouter: goRouter,
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [messageFrom(otherPubkey, visibleText, 1)],
              ),
            ),
          );
          await tester.pumpAndSettle();

          await longPress(tester, visibleText);

          expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
          expect(blockRows(), findsNothing);
          expect(unblockRows(), findsNothing);
        });

        testWidgets('blocks the member once confirmed and keeps the thread '
            'open', (tester) async {
          useTallSurface(tester);
          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();

          await longPress(tester, visibleText);
          await tester.tap(find.text(l10n.inboxActionBlock(aliceName)));
          await tester.pumpAndSettle();
          expect(find.text(l10n.profileBlockTitle(aliceName)), findsOneWidget);

          await tester.tap(
            find.text(l10n.profileBlockConfirmButton(aliceName)),
          );
          await tester.pumpAndSettle();

          verify(
            () => mockBlocklist.blockUser(
              otherPubkey,
              ourPubkey: currentPubkey,
            ),
          ).called(1);
          verifyNever(goRouter.pop);
          expect(find.byType(ConversationView), findsOneWidget);
          expect(find.text(visibleText), findsOneWidget);
          expect(find.text(l10n.inboxBlockedUser(aliceName)), findsOneWidget);
        });

        testWidgets('blocks nobody when the confirmation is cancelled', (
          tester,
        ) async {
          useTallSurface(tester);
          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();

          await longPress(tester, visibleText);
          await tester.tap(find.text(l10n.inboxActionBlock(aliceName)));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.profileCancelButton));
          await tester.pumpAndSettle();

          verifyNever(
            () => mockBlocklist.blockUser(
              any(),
              ourPubkey: any(named: 'ourPubkey'),
            ),
          );
          expect(find.text(l10n.inboxBlockedUser(aliceName)), findsNothing);
        });

        testWidgets('offers Unblock on a revealed blocked member and '
            'unblocks once confirmed', (tester) async {
          useTallSurface(tester);
          when(() => mockBlocklist.isBlocked(bob)).thenReturn(true);

          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();
          await revealHiddenMessage(tester);

          await longPress(tester, hiddenText);
          expect(find.text(l10n.inboxActionUnblock(bobName)), findsOneWidget);
          expect(blockRows(), findsNothing);

          await tester.tap(find.text(l10n.inboxActionUnblock(bobName)));
          await tester.pumpAndSettle();
          verifyNever(() => mockBlocklist.unblockUser(any()));

          await tester.tap(find.text(l10n.profileUnblockButton));
          await tester.pumpAndSettle();

          verify(() => mockBlocklist.unblockUser(bob)).called(1);
          verifyNever(goRouter.pop);
          expect(find.text(l10n.inboxUnblockedUser(bobName)), findsOneWidget);
        });

        // A mute from another client hides a member without blocking them, so
        // the row blocks rather than pretending there is something to undo.
        testWidgets('offers Block, not Unblock, on a member who is only '
            'muted', (tester) async {
          await tester.pumpWidget(namedGroupThread());
          await tester.pumpAndSettle();
          await revealHiddenMessage(tester);

          await longPress(tester, hiddenText);

          expect(find.text(l10n.inboxActionBlock(bobName)), findsOneWidget);
          expect(unblockRows(), findsNothing);
        });

        testWidgets('says "this account" for a deleted account', (
          tester,
        ) async {
          useTallSurface(tester);
          hidden = {};

          await tester.pumpWidget(namedGroupThread(bobVanished: true));
          await tester.pumpAndSettle();
          await longPress(tester, hiddenText);

          expect(
            find.text(l10n.inboxActionBlockVanishedAccount),
            findsOneWidget,
          );
          // The caption over the bubble still reads "Deleted account"; the
          // action rows must not.
          expect(
            find.descendant(
              of: find.byType(ListTile),
              matching: find.textContaining(l10n.profileDeletedAccountName),
            ),
            findsNothing,
          );

          await tester.tap(find.text(l10n.inboxActionBlockVanishedAccount));
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(
              l10n.profileBlockConfirmButton(l10n.profileDeletedAccountName),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.inboxBlockedVanishedAccount),
            findsOneWidget,
          );
        });

        testWidgets('falls back to "user" while the member is still '
            'resolving', (tester) async {
          hidden = {};

          await tester.pumpWidget(namedGroupThread(bobResolving: true));
          await tester.pump();
          await tester.pump();
          await longPress(tester, hiddenText);

          expect(
            find.text(l10n.inboxActionBlock(l10n.profileUserFallback)),
            findsOneWidget,
          );
        });
      });

      // The app bar names an untitled room for one of its members, so it must
      // not keep naming the one the viewer hid while another is visible.
      group('titles the app bar', () {
        UserProfile namedProfile(String pubkey, String name) => UserProfile(
          pubkey: pubkey,
          displayName: name,
          rawData: const {},
          createdAt: now,
          eventId: 'c' * 64,
        );

        // Alice is `otherPubkey`, the first counterparty; Bob follows her.
        Widget aliceAndBob() => buildSubject(
          counterparties: const [otherPubkey, bob],
          otherProfile: namedProfile(otherPubkey, 'Alice'),
          extraOverrides: [
            fetchUserProfileProvider(
              bob,
            ).overrideWith((ref) async => namedProfile(bob, 'Bob')),
            profileVanishedProvider(bob).overrideWith((ref) => false),
            profileIdentityResolvingProvider(bob).overrideWithValue(false),
          ],
        );

        Finder inAppBar(String text) => find.descendant(
          of: find.byType(ConversationAppBar),
          matching: find.text(text),
        );

        testWidgets('for a member the viewer has not hidden', (tester) async {
          hidden = {otherPubkey};

          await tester.pumpWidget(aliceAndBob());
          await tester.pump();
          await tester.pump();

          // The hidden member is not listed either.
          expect(inAppBar('Bob'), findsOneWidget);
          expect(find.textContaining('Alice'), findsNothing);
        });

        testWidgets('as it always has when every member is hidden', (
          tester,
        ) async {
          hidden = {otherPubkey, bob};
          when(() => mockBlocklist.isBlocked(any())).thenReturn(true);

          await tester.pumpWidget(aliceAndBob());
          await tester.pump();
          await tester.pump();

          expect(inAppBar('Alice'), findsOneWidget);
          expect(inAppBar('Alice, Bob'), findsNothing);
        });

        testWidgets('for the first member again once they are unblocked', (
          tester,
        ) async {
          hidden = {otherPubkey};
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);

          await tester.pumpWidget(aliceAndBob());
          await tester.pump();
          await tester.pump();
          expect(inAppBar('Bob'), findsOneWidget);

          hidden = {};
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(false);
          ProviderScope.containerOf(
            tester.element(find.byType(ConversationView)),
          ).read(blocklistVersionProvider.notifier).increment();
          await tester.pump();
          await tester.pump();

          expect(inAppBar('Alice, Bob'), findsOneWidget);
        });
      });
    });

    // An invite card plays the video it names. One by an account the viewer
    // blocked or muted shows as unavailable, as a video shared by them does,
    // even in a one-to-one with them that stays readable in full.
    group("a collaborator invite to a hidden account's video", () {
      final creator = testPubkeyFromSeed(3);
      const title = 'Hidden loop';
      final inlinePlayer = find.byKey(
        const ValueKey('collaborator_invite_inline_player'),
      );

      setUp(stubNobodyHiddenByPolicy);

      setUp(() {
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            '34236:$creator:hidden-loop',
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer(
          (_) async => VideoEventBuilder(
            id: '7' * 64,
            pubkey: creator,
            title: title,
            videoUrl: 'https://cdn.divine.video/videos/hidden-loop.mp4',
            thumbnailUrl: 'https://cdn.divine.video/thumbs/hidden-loop.jpg',
          ).build(),
        );
      });

      void viewerHides({
        Set<String> blocked = const {},
        Set<String> muted = const {},
        Set<String> mutingUs = const {},
      }) {
        when(() => mockBlocklist.currentState).thenReturn(
          ContentPolicyState(
            currentUserPubkey: currentPubkey,
            mutedPubkeys: muted,
            blockedPubkeys: blocked,
            pubkeysBlockingUs: const {},
            pubkeysMutingUs: mutingUs,
          ),
        );
        for (final pubkey in blocked) {
          when(() => mockBlocklist.isBlocked(pubkey)).thenReturn(true);
        }
      }

      Future<void> pumpInvite(
        WidgetTester tester, {
        required String author,
      }) async {
        await tester.binding.setSurfaceSize(const Size(1800, 1200));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        await tester.pumpWidget(
          buildSubject(
            counterparty: creator,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: '8' * 64,
                  conversationId: 'f' * 64,
                  senderPubkey: creator,
                  content: 'Want to co-post this?',
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId: 'b' * 64,
                ),
                DmMessage(
                  id: '9' * 64,
                  conversationId: 'f' * 64,
                  senderPubkey: author,
                  content: 'You were invited to collaborate.',
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId: 'a' * 64,
                  tags: [
                    const ['divine', 'collab-invite'],
                    [
                      'a',
                      '34236:$author:hidden-loop',
                      'wss://relay.divine.video',
                    ],
                    ['p', author],
                    const ['role', 'Collaborator'],
                    const ['title', title],
                    const [
                      'thumb',
                      'https://cdn.divine.video/thumbs/hidden-loop.jpg',
                    ],
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      testWidgets('plays the video of an account the viewer does not hide', (
        tester,
      ) async {
        await pumpInvite(tester, author: creator);

        expect(inlinePlayer, findsOneWidget);
        expect(find.textContaining(title), findsOneWidget);
      });

      for (final (description, hide) in [
        ('the viewer blocked', () => viewerHides(blocked: {creator})),
        ('that muted the viewer', () => viewerHides(mutingUs: {creator})),
      ]) {
        testWidgets(
          'shows the video of an account $description as unavailable in a '
          'thread that stays readable',
          (tester) async {
            hide();

            await pumpInvite(tester, author: creator);

            expect(inlinePlayer, findsNothing);
            expect(find.textContaining(title), findsNothing);
            expect(
              find.text(l10n.notificationsVideoUnavailable),
              findsOneWidget,
            );
            expect(find.text('Want to co-post this?'), findsOneWidget);
            expect(
              find.text(l10n.inboxCollabInviteNotMineButton),
              findsOneWidget,
            );
            expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
          },
        );
      }

      testWidgets("keeps the viewer's own sent invite as it was", (
        tester,
      ) async {
        viewerHides(muted: {creator, currentPubkey});

        await pumpInvite(tester, author: currentPubkey);

        expect(find.textContaining(title), findsOneWidget);
        expect(find.text(l10n.notificationsVideoUnavailable), findsNothing);
        expect(find.text(l10n.inboxCollabInviteSentStatus), findsOneWidget);
        expect(find.text(l10n.inboxCollabInviteNotMineButton), findsNothing);
        expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
      });
    });

    // #6416. Nothing has read a retired moderation key since the rotation, so
    // an appeal typed here published, turned the bubble green, and reached
    // nobody. Replace the composer rather than disable it: `MessageInputBar`
    // has no disabled state, and a greyed-out field still reads as usable.
    group('retired moderation thread', () {
      final retired = kLegacyModerationPubkeys.first;

      testWidgets('replaces the composer with the closed-thread notice', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(counterparty: retired));
        await tester.pump();

        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadClosedBody), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadOpenSupport), findsOneWidget);
      });

      // #10151. A room is refused whole when any member is, so a room that
      // includes a retired key is closed too. The reason and the way out are
      // the one-to-one's: a room's members are whoever its author listed.
      testWidgets('closes a room that includes it, without the moderation '
          'reason or the way out', (tester) async {
        await tester.pumpWidget(
          buildSubject(counterparties: [otherPubkey, retired]),
        );
        await tester.pump();

        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadClosedBody), findsNothing);
        expect(find.text(l10n.dmRetiredThreadOpenSupport), findsNothing);
      });

      testWidgets('keeps the thread history readable', (tester) async {
        await tester.pumpWidget(buildSubject(counterparty: retired));
        await tester.pump();

        // Closing the composer must not hide the enforcement notice itself —
        // for an affected user this is their only record of the action.
        expect(find.byType(ConversationAppBar), findsOneWidget);
      });

      testWidgets('routes to the current moderation thread, replacing this '
          'route so back does not return to the dead one', (tester) async {
        final goRouter = MockGoRouter();
        when(
          () => goRouter.pushReplacement<Object?>(
            any(),
            extra: any(named: 'extra'),
          ),
        ).thenAnswer((_) async => null);

        await tester.pumpWidget(
          buildSubject(counterparty: retired, goRouter: goRouter),
        );
        await tester.pump();
        await tester.tap(find.text(l10n.dmRetiredThreadOpenSupport));
        await tester.pump();

        verify(
          () => goRouter.pushReplacement<Object?>(
            ConversationPage.pathForId(
              DmRepository.computeConversationId([
                currentPubkey,
                kModerationPubkeyHex,
              ]),
            ),
            extra: const [kModerationPubkeyHex],
          ),
        ).called(1);
      });

      // The composer is gone here, so this button is the ONLY control on the
      // screen and the only route back to a moderation account that reads. It
      // must not read as a third line of prose after the title and body.
      testWidgets('announces the escape route as a button', (tester) async {
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(buildSubject(counterparty: retired));
        await tester.pump();

        final node = tester.getSemantics(
          find.bySemanticsLabel(l10n.dmRetiredThreadOpenSupport),
        );

        expect(
          node.getSemanticsData().flagsCollection.isButton,
          isTrue,
          reason:
              "the closed thread's only escape route must announce itself "
              'as a button, not as static text',
        );
        expect(
          node.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );

        handle.dispose();
      });

      testWidgets('a live thread keeps its composer', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(MessageInputBar), findsOneWidget);
        expect(find.text(l10n.dmRetiredThreadClosedTitle), findsNothing);
      });

      testWidgets('the current moderation key keeps its composer', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(counterparty: kModerationPubkeyHex),
        );
        await tester.pump();

        expect(find.byType(MessageInputBar), findsOneWidget);
      });

      testWidgets('a blocked send explains the retired recipient', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            previousState: const ConversationState(),
            state: const ConversationState(sendStatus: SendStatus.blocked),
          ),
        );
        await tester.pump();

        // The protected-minor copy would be wrong here: a retired moderation
        // key IS an official Divine account, just one nobody reads.
        expect(find.text(l10n.dmSendBlockedRetiredMessage), findsOneWidget);
        expect(find.text(l10n.dmSendBlockedMessage), findsNothing);
      });

      // Closing the composer is not the whole of "closed". Every retraction
      // below publishes a kind-5 through the same send path, so `DmSendPolicy`
      // refuses it for a retired recipient — but each one drops the local row
      // first. The viewer sees the thing disappear; the copy the recipient
      // received before the rotation stays exactly where it was.
      const ownMessageId =
          '1212121212121212121212121212121212121212121212121212121212121212';
      const ownConversationId =
          '3434343434343434343434343434343434343434343434343434343434343434';

      DmMessage ownMessage() => DmMessage(
        id: ownMessageId,
        conversationId: ownConversationId,
        senderPubkey: currentPubkey,
        content: 'something I sent before the rotation',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
      );

      const ownReactionEmoji = '\u{2764}\u{FE0F}';

      /// Stubs the reactions cubit with one own reaction on [ownMessageId].
      /// Every case below differs only in the publish status under test, so
      /// the fixture is shared and the status is the argument.
      void primeOwnReaction({
        required String id,
        required DmReactionPublishStatus publishStatus,
      }) {
        final reaction = DmReaction(
          id: id,
          conversationId: ownConversationId,
          targetMessageId: ownMessageId,
          targetMessageAuthor: currentPubkey,
          reactorPubkey: currentPubkey,
          emoji: ownReactionEmoji,
          createdAt: 1700000000,
          ownerPubkey: currentPubkey,
          publishStatus: publishStatus,
        );
        final reactionsState = ConversationReactionsState(
          status: ConversationReactionsStatus.loaded,
          reactionsByMessageId: {
            ownMessageId: [reaction],
          },
        );
        whenListen(
          mockReactionsCubit,
          Stream<ConversationReactionsState>.value(reactionsState),
          initialState: reactionsState,
        );
      }

      testWidgets('an own bubble offers no delete-for-everyone', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.longPress(find.text(ownMessage().content));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.dmMessageActionDeleteForEveryone),
          findsNothing,
          reason:
              'the kind-5 is refused by the send policy, so the tile would '
              'only drop the local copy of a message the recipient still has',
        );
        // The read affordances stay: a closed thread is an archive.
        expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
      });

      testWidgets('a live thread still offers delete-for-everyone', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.longPress(find.text(ownMessage().content));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.dmMessageActionDeleteForEveryone),
          findsOneWidget,
        );
      });

      testWidgets('an own reaction cannot be retracted from the '
          'who-reacted sheet', (tester) async {
        primeOwnReaction(
          id: 'r-own-retired',
          publishStatus: DmReactionPublishStatus.received,
        );

        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(ownReactionEmoji));
        // Avoid pumpAndSettle: the view's async profile providers can schedule
        // continuous micro-tasks. Pump the bottom-sheet enter animation.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // The sheet still opens — reading who reacted is not a write.
        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
        expect(
          find.text(l10n.dmReactionRemoveAction),
          findsNothing,
          reason: 'the retraction is refused by the send policy',
        );

        // The sheet header is not the row. Tap the reactor ListTile so
        // this fails if onTap is still wired.
        expect(find.byType(ListTile), findsOneWidget);
        await tester.tap(find.byType(ListTile));
        await tester.pump();
        verifyNever(() => mockReactionsCubit.add(any()));
      });

      testWidgets('a failed own reaction announces no retry action on a '
          'closed thread', (tester) async {
        primeOwnReaction(
          id: 'r-own-retired-failed',
          publishStatus: DmReactionPublishStatus.failed,
        );

        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(ownReactionEmoji));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // The sheet rendered the own reaction row (so the retry-label check
        // below is not trivially satisfied by an absent row)...
        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
        // ...but the trailing collapses to a bare emoji, so the row must not
        // tell a screen reader to "double tap to retry" a retraction it cannot
        // make. The label falls back to the plain descriptive own-reaction one.
        expect(
          find.bySemanticsLabel(
            RegExp(
              RegExp.escape(
                l10n.dmReactionChipUnconfirmedA11yLabel(ownReactionEmoji),
              ),
            ),
          ),
          findsNothing,
        );
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape('Your reaction'))),
          findsWidgets,
        );
        handle.dispose();
      });

      // #8622 introduced `removalRefused` after the `failed` case above was
      // written. Both statuses reach the trailing through the same
      // `canRetract` gate, and the action this one offers publishes a kind-5
      // the send policy refuses for a retired recipient — so it needs its own
      // case rather than inheriting the `failed` one's coverage.
      testWidgets('a refused removal offers no retry on a closed thread', (
        tester,
      ) async {
        primeOwnReaction(
          id: 'r-own-retired-removal-refused',
          publishStatus: DmReactionPublishStatus.removalRefused,
        );

        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(ownReactionEmoji));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // The sheet rendered the own reaction row, so the absences below are
        // not trivially satisfied by a missing row.
        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
        expect(find.text(l10n.dmReactionRetryAction), findsNothing);
        expect(
          find.bySemanticsLabel(
            RegExp(
              RegExp.escape(
                l10n.dmReactionRemovalRefusedA11yLabel(ownReactionEmoji),
              ),
            ),
          ),
          findsNothing,
        );
        expect(
          find.bySemanticsLabel(
            RegExp(
              RegExp.escape(l10n.dmReactionChipOwnA11yLabel(ownReactionEmoji)),
            ),
          ),
          findsWidgets,
        );

        // `showAction` and `onTap` are separate expressions sharing only
        // `canRetract`, so the trailing's absence does not prove the row is
        // inert. Tap it. The refused-removal arm opens a confirm prompt and
        // only publishes the kind-5 once it is accepted, so the prompt — not
        // the dispatch — is what a still-wired onTap surfaces here.
        expect(find.byType(ListTile), findsOneWidget);
        await tester.tap(find.byType(ListTile));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        expect(find.text(l10n.dmReactionRemovalRefusedTitle), findsNothing);
        verifyNever(() => mockReactionsCubit.add(any()));
        handle.dispose();
      });

      testWidgets('a live thread still offers to retry a refused removal', (
        tester,
      ) async {
        primeOwnReaction(
          id: 'r-own-live-removal-refused',
          publishStatus: DmReactionPublishStatus.removalRefused,
        );

        final handle = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(ownReactionEmoji));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text(l10n.dmReactionRetryAction), findsOneWidget);
        expect(
          find.bySemanticsLabel(
            RegExp(
              RegExp.escape(
                l10n.dmReactionRemovalRefusedA11yLabel(ownReactionEmoji),
              ),
            ),
          ),
          findsWidgets,
        );
        handle.dispose();
      });

      testWidgets('a refused reaction removal retry shows failure feedback', (
        tester,
      ) async {
        final controller =
            StreamController<ConversationReactionsState>.broadcast();
        addTearDown(controller.close);
        const initial = ConversationReactionsState();
        whenListen(
          mockReactionsCubit,
          controller.stream,
          initialState: initial,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        controller.add(
          initial.copyWith(
            removalRetries: const {
              'reaction-id': ReactionRemovalRetryLocalStatus.retrying,
            },
          ),
        );
        await tester.pump();
        controller.add(
          initial.copyWith(
            removalRetries: const {
              'reaction-id': ReactionRemovalRetryLocalStatus.refused,
            },
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmReactionRemovalRefusedTitle), findsOneWidget);
      });

      testWidgets('a blocked reaction attempt shows refusal feedback', (
        tester,
      ) async {
        final controller =
            StreamController<ConversationReactionsState>.broadcast();
        addTearDown(controller.close);
        const initial = ConversationReactionsState();
        whenListen(
          mockReactionsCubit,
          controller.stream,
          initialState: initial,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        controller.add(initial.copyWith(blockedReactionAttempts: 1));
        await tester.pump();
        await tester.pump();

        expect(
          find.text(l10n.dmReactionAddBlockedByRemoval),
          findsOneWidget,
        );
      });

      for (final status in [
        ReactionRemovalRetryLocalStatus.retrying,
        ReactionRemovalRetryLocalStatus.sent,
      ]) {
        testWidgets('$status removal retry does not show failure feedback', (
          tester,
        ) async {
          final controller =
              StreamController<ConversationReactionsState>.broadcast();
          addTearDown(controller.close);
          const initial = ConversationReactionsState();
          whenListen(
            mockReactionsCubit,
            controller.stream,
            initialState: initial,
          );
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [ownMessage()],
              ),
            ),
          );
          await tester.pump();

          controller.add(
            initial.copyWith(removalRetries: {'reaction-id': status}),
          );
          await tester.pump();
          // A SnackBar needs an animation frame to reach the tree, so a single
          // pump asserts before it would have appeared and passes either way.
          await tester.pump(const Duration(milliseconds: 500));

          expect(
            find.text(l10n.dmReactionRemovalRefusedTitle),
            findsNothing,
          );
        });
      }

      testWidgets('a live thread still offers to remove an own reaction', (
        tester,
      ) async {
        primeOwnReaction(
          id: 'r-own-live',
          publishStatus: DmReactionPublishStatus.received,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [ownMessage()],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(ownReactionEmoji));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
        expect(find.text(l10n.dmReactionRemoveAction), findsOneWidget);
      });

      testWidgets('a failed own bubble cannot be resent', (tester) async {
        const content = 'a message that never got through';
        final failedRow = OutgoingDm(
          id: 'rumor-failed-retired',
          conversationId: ownConversationId,
          recipientPubkey: retired,
          content: content,
          createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
          rumorEventJson: '{}',
          recipientWrapStatus: OutgoingWrapStatus.failed,
          selfWrapStatus: OutgoingWrapStatus.failed,
          queuedAt: DateTime(2026),
          ownerPubkey: currentPubkey,
        );

        await tester.pumpWidget(
          buildSubject(
            counterparty: retired,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingOutgoing: [failedRow],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The bubble stays: it is the viewer's own record of the exchange.
        expect(find.text(content), findsOneWidget);

        await tester.tap(find.text(content));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.dmMessageActionRetrySend),
          findsNothing,
          reason: 'the recovery sheet must not open in a closed thread',
        );
        verifyNever(
          () => mockBloc.add(
            any(that: isA<ConversationFullSendRecoveryRequested>()),
          ),
        );
      });
    });

    // #8664, #8677. `ConversationParticipantsCubit` emits an empty
    // participant list when the conversation row is missing or the read
    // failed — nobody to address, so the resolver now fails the thread
    // closed the same way a retired or blocked one does, with its own notice.
    group('unresolved participants (#8664)', () {
      testWidgets('replaces the composer with the unresolved-thread notice', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject(counterparties: const []));
        await tester.pump();

        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmUnresolvedThreadTitle), findsOneWidget);
        expect(find.text(l10n.dmUnresolvedThreadBody), findsOneWidget);
      });

      testWidgets(
        'an own bubble offers no delete-for-everyone or reaction picker',
        (tester) async {
          final message = DmMessage(
            id: 'own-message',
            conversationId: 'conversation',
            senderPubkey: currentPubkey,
            content: 'sent before the thread lost its participants',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'wrap',
          );

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [],
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          await tester.longPress(find.text(message.content));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.dmMessageActionDeleteForEveryone),
            findsNothing,
            reason:
                'no participant is known, so there is nobody left to '
                'notify and nothing to retract on their side',
          );
          expect(
            find.text(kDefaultDmReactionEmojis.first),
            findsNothing,
            reason:
                'reacting to a message with no known recipient is '
                'meaningless',
          );
          // The read affordance stays: the thread is still an archive.
          expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
        },
      );

      // Device evidence, 2026-09-28: an empty participant list previously fell
      // through to the ordinary peer-resolution path, so the header watched
      // `fetchUserProfileProvider('')` and friends, and the empty-state card
      // offered a "View profile" that pushed a route for an empty npub. Both
      // sent relays an empty-author filter they rejected outright.
      testWidgets(
        'shows a neutral header and no peer card, and never resolves a '
        'profile for the empty pubkey',
        (tester) async {
          final mockProfileReader = _MockProfileReader();

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [],
              profileReadRepository: mockProfileReader,
              state: const ConversationState(status: ConversationStatus.loaded),
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.inboxConversationViewProfileButton),
            findsNothing,
          );
          expect(
            find.text(UserProfile.defaultDisplayNameFor('')),
            findsNothing,
          );
          verifyNever(() => mockProfileReader.getCachedProfile(pubkey: ''));
          verifyNever(() => mockProfileReader.fetchFreshProfile(pubkey: ''));
        },
      );

      testWidgets('hides the options button', (tester) async {
        await tester.pumpWidget(buildSubject(counterparties: const []));
        await tester.pump();

        expect(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
          findsNothing,
        );
      });

      // Pins the gate directly rather than only through
      // fetchUserProfileProvider('') short-circuiting at the provider
      // boundary (which the test above already covers): every per-pubkey
      // provider the view watches is overridden at the empty pubkey with a
      // stub that records whether it was read, so a removed `isUnresolved`
      // branch would flip one of these from false to true.
      testWidgets(
        'never reads any per-pubkey provider for the empty pubkey',
        (tester) async {
          var fetchProfileRead = false;
          var identityResolvingRead = false;
          var vanishedRead = false;
          var nip05Read = false;
          var statsRead = false;
          var followRead = false;

          await tester.pumpWidget(
            buildSubject(
              counterparties: const [],
              state: const ConversationState(
                status: ConversationStatus.loaded,
              ),
              extraOverrides: [
                fetchUserProfileProvider('').overrideWith((ref) {
                  fetchProfileRead = true;
                  return Future<UserProfile?>.value();
                }),
                profileIdentityResolvingProvider('').overrideWith((ref) {
                  identityResolvingRead = true;
                  return false;
                }),
                profileVanishedProvider('').overrideWith((ref) {
                  vanishedRead = true;
                  return false;
                }),
                nip05VerificationProvider('').overrideWith((ref) {
                  nip05Read = true;
                  return Nip05VerificationStatus.none;
                }),
                userProfileStatsReactiveProvider('').overrideWith((ref) {
                  statsRead = true;
                  return const Stream<ProfileStats?>.empty();
                }),
                followRelationshipProvider('').overrideWith((ref) {
                  followRead = true;
                  return Stream.value(FollowRelationship.none);
                }),
              ],
            ),
          );
          await tester.pump();

          expect(fetchProfileRead, isFalse);
          expect(identityResolvingRead, isFalse);
          expect(vanishedRead, isFalse);
          expect(nip05Read, isFalse);
          expect(statsRead, isFalse);
          expect(followRead, isFalse);
        },
      );
    });

    group('a group bubble one member did not get', () {
      const secondPeer =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const groupConversationId =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const batchId =
          '9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f9f';
      const messageId =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
      const wrapId =
          'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd';
      const body = 'dinner at eight';
      final createdAt = DateTime(2026).millisecondsSinceEpoch ~/ 1000;

      /// The stored message, and the queue row of the member it did not
      /// reach in [memberRow].
      ConversationState threadWith(OutgoingWrapStatus memberRow) =>
          ConversationState(
            status: ConversationStatus.loaded,
            messages: [
              DmMessage(
                id: messageId,
                conversationId: groupConversationId,
                senderPubkey: currentPubkey,
                content: body,
                createdAt: createdAt,
                giftWrapId: wrapId,
                sendBatchId: batchId,
              ),
            ],
            pendingOutgoing: [
              OutgoingDm(
                id: 'queue-handle-for-second-peer',
                conversationId: groupConversationId,
                recipientPubkey: secondPeer,
                content: body,
                createdAt: createdAt,
                rumorEventJson: '{"id":"$messageId"}',
                recipientWrapStatus: memberRow,
                selfWrapStatus: memberRow,
                queuedAt: DateTime(2026),
                ownerPubkey: currentPubkey,
                sendBatchId: batchId,
              ),
            ],
          );

      /// Pumps the thread and taps the line under the bubble. The text of a
      /// bubble that is not failing handles its own taps, so the line is the
      /// part where a tap reaches the bubble in both states.
      Future<void> pumpAndTapStatusLine(
        WidgetTester tester,
        ConversationState state,
        String statusLine,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: const [otherPubkey, secondPeer],
            state: state,
          ),
        );
        await tester.pump();
        await tester.tap(find.text(statusLine));
        // A bubble that takes double taps holds a single tap until the
        // double-tap window closes. Wait it out, or "nothing opened" would
        // pass on a tap that has not been delivered yet.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
      }

      testWidgets('offers Resend and Stop trying while that member is still '
          'failing', (tester) async {
        await pumpAndTapStatusLine(
          tester,
          threadWith(OutgoingWrapStatus.failed),
          l10n.dmStatusFailed,
        );

        expect(find.text(l10n.dmMessageActionRetrySend), findsOneWidget);
        expect(find.text(l10n.dmMessageActionCancelSend), findsOneWidget);
      });

      testWidgets('says so and offers nothing once that delivery was '
          'stopped', (tester) async {
        await pumpAndTapStatusLine(
          tester,
          threadWith(OutgoingWrapStatus.cancelled),
          l10n.dmStatusNotSentToEveryone,
        );

        expect(find.text(l10n.dmMessageActionRetrySend), findsNothing);
        expect(find.text(l10n.dmMessageActionCancelSend), findsNothing);
      });

      /// What a screen reader is told while [state] replaces [previous].
      Future<List<Object?>> announcementsFor(
        WidgetTester tester, {
        required ConversationState previous,
        required ConversationState state,
      }) async {
        final announced = <Object?>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map && message['type'] == 'announce') {
                  announced.add((message['data'] as Map?)?['message']);
                }
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );
        await tester.pumpWidget(
          buildSubject(
            counterparties: const [otherPubkey, secondPeer],
            previousState: previous,
            state: state,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        return announced;
      }

      // The line under the bubble changes with no toast, so the announcement
      // is the only signal assistive tech gets.
      testWidgets('tells a screen reader when that delivery is stopped', (
        tester,
      ) async {
        final announced = await announcementsFor(
          tester,
          previous: threadWith(OutgoingWrapStatus.failed),
          state: threadWith(OutgoingWrapStatus.cancelled),
        );

        expect(announced, contains(l10n.dmStatusNotSentToEveryone));
      });

      testWidgets('tells a screen reader nothing when the thread opens on a '
          'delivery that was already stopped', (tester) async {
        final announced = await announcementsFor(
          tester,
          previous: const ConversationState(),
          state: threadWith(OutgoingWrapStatus.cancelled),
        );

        expect(find.text(l10n.dmStatusNotSentToEveryone), findsOneWidget);
        expect(announced, isNot(contains(l10n.dmStatusNotSentToEveryone)));
      });
    });

    group('refused retraction', () {
      // #8201. The warning icon is the durable status; the toast is only the
      // immediate announcement and must not remain on screen indefinitely.
      testWidgets('a refused retraction shows a transient explanation', (
        tester,
      ) async {
        final refusedMessage = DmMessage(
          id: 'message',
          conversationId: 'conversation',
          senderPubkey: currentPubkey,
          content: 'Refused',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'wrap',
          retractionStatus: DmRetractionStatus.failed,
        );
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(
              awaitingRetraction: {'message'},
            ),
            state: ConversationState(messages: <DmMessage>[refusedMessage]),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmDeleteRefusedMessage), findsOneWidget);

        await tester.pump(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 5));
        await tester.pump(const Duration(seconds: 1));
        expect(find.text(l10n.dmDeleteRefusedMessage), findsNothing);
      });

      testWidgets('an ordinary tick raises no retraction toast', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(),
            state: const ConversationState(),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmDeleteRefusedMessage), findsNothing);
      });

      testWidgets('a confirmed retraction raises no refusal toast', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(
              awaitingRetraction: {'message'},
            ),
            state: const ConversationState(),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmDeleteRefusedMessage), findsNothing);
      });

      testWidgets('consecutive refusals each raise a retraction toast', (
        tester,
      ) async {
        final refusedMessage = DmMessage(
          id: 'first',
          conversationId: 'conversation',
          senderPubkey: currentPubkey,
          content: 'First refusal',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'wrap',
          retractionStatus: DmRetractionStatus.failed,
        );
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(
              awaitingRetraction: {'first', 'second'},
            ),
            state: ConversationState(
              awaitingRetraction: const {'second'},
              messages: <DmMessage>[refusedMessage],
            ),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmDeleteRefusedMessage), findsOneWidget);
      });

      testWidgets('a send outcome does not replay a prior retraction refusal', (
        tester,
      ) async {
        final previousAwaiting = Set<String>.of(const {'message'});
        final currentAwaiting = Set<String>.of(const {'message'});

        await tester.pumpWidget(
          buildSubject(
            previousState: ConversationState(
              awaitingRetraction: previousAwaiting,
            ),
            state: ConversationState(
              sendStatus: SendStatus.blocked,
              awaitingRetraction: currentAwaiting,
            ),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmSendBlockedMessage), findsOneWidget);
        expect(find.text(l10n.dmDeleteRefusedMessage), findsNothing);
      });
    });

    group('a message deleted for everyone', () {
      // The message folds away the moment its delete starts, and comes back
      // only if that delete does not reach everyone (#8201).
      const ownId =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const conversationId =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

      DmMessage own({
        DmRetractionStatus retraction = DmRetractionStatus.none,
        int age = 0,
      }) => DmMessage(
        id: ownId,
        conversationId: conversationId,
        senderPubkey: currentPubkey,
        content: 'Deleting this',
        createdAt: now.millisecondsSinceEpoch ~/ 1000 - age,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        retractionStatus: retraction,
      );

      DmMessage received(String id, String content, {required int age}) =>
          DmMessage(
            id: id,
            conversationId: conversationId,
            senderPubkey: otherPubkey,
            content: content,
            createdAt: now.millisecondsSinceEpoch ~/ 1000 - age,
            giftWrapId: id,
          );

      final older = received(
        'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
        'Older reply',
        age: 60,
      );

      // The first pump delivers the state, the second builds the list with
      // it and starts the fold.
      Future<void> deliver(WidgetTester tester) async {
        await tester.pump();
        await tester.pump();
      }

      testWidgets('folds away as soon as its delete starts', (tester) async {
        final states = StreamController<ConversationState>();
        addTearDown(states.close);
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [own(), older],
            ),
            stateStream: states.stream,
          ),
        );
        await tester.pump();
        expect(find.text('Deleting this'), findsOneWidget);
        final shownHeight = tester.getSize(find.byKey(const ValueKey(ownId)));

        states.add(
          ConversationState(
            status: ConversationStatus.loaded,
            messages: [
              own(retraction: DmRetractionStatus.pending),
              older,
            ],
            awaitingRetraction: const {ownId},
          ),
        );
        await deliver(tester);
        await tester.pump(RetractingMessage.duration ~/ 2);

        expect(
          tester.getSize(find.byKey(const ValueKey(ownId))).height,
          lessThan(shownHeight.height),
        );
        expect(find.byType(CircularProgressIndicator), findsNothing);

        await tester.pumpAndSettle();

        expect(find.text('Deleting this'), findsNothing);
        expect(find.text('Older reply'), findsOneWidget);
      });

      testWidgets('takes no space when the thread opens while it is pending', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                own(retraction: DmRetractionStatus.pending),
                older,
              ],
            ),
          ),
        );
        await tester.pump();

        expect(find.text('Deleting this'), findsNothing);
        expect(find.text('Older reply'), findsOneWidget);
      });

      testWidgets('comes back with its warning when the delete fails', (
        tester,
      ) async {
        final states = StreamController<ConversationState>();
        addTearDown(states.close);
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                own(retraction: DmRetractionStatus.pending),
                older,
              ],
              awaitingRetraction: const {ownId},
            ),
            stateStream: states.stream,
          ),
        );
        await tester.pump();
        expect(find.text('Deleting this'), findsNothing);

        states.add(
          ConversationState(
            status: ConversationStatus.loaded,
            messages: [
              own(retraction: DmRetractionStatus.failed),
              older,
            ],
          ),
        );
        await deliver(tester);
        await tester.pump(RetractingMessage.duration);

        expect(find.text('Deleting this'), findsOneWidget);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.warningCircle,
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.dmDeleteRefusedMessage), findsWidgets);

        await tester.tap(find.text('Deleting this'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.authTryAgain));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const ConversationMessageDeletionRetryRequested(rumorId: ownId),
          ),
        ).called(1);
      });

      testWidgets('groups the messages around it as if it were gone', (
        tester,
      ) async {
        final newer = received(
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          'Newer reply',
          age: 0,
        );
        final ownBetween = own(
          retraction: DmRetractionStatus.pending,
          age: 30,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [newer, ownBetween, older],
            ),
          ),
        );
        await tester.pump();

        MessageBubble bubbleOf(String text) => tester.widget<MessageBubble>(
          find.ancestor(
            of: find.text(text),
            matching: find.byType(MessageBubble),
          ),
        );
        expect(bubbleOf('Newer reply').isFirstInGroup, isFalse);
        expect(bubbleOf('Older reply').isLastInGroup, isFalse);
      });
    });

    group('renders', () {
      setUp(stubNobodyHiddenByPolicy);

      testWidgets('renders $ConversationAppBar', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(ConversationAppBar), findsOneWidget);
      });

      testWidgets(
        'waits for the peer identity before opening profile options',
        (
          tester,
        ) async {
          final profileCompleter = Completer<UserProfile?>();
          await tester.pumpWidget(
            buildSubject(
              otherProfileFuture: profileCompleter.future,
              isIdentityResolving: true,
            ),
          );
          await tester.pump();

          await tester.tap(
            find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
          );
          await tester.tap(
            find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
          );
          await tester.pump();

          expect(find.byType(MoreSheetContent), findsNothing);

          profileCompleter.complete(null);
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 400));

          expect(find.byType(MoreSheetContent), findsOneWidget);
        },
      );

      testWidgets('opens profile options when identity lookups fail', (
        tester,
      ) async {
        final profileCompleter = Completer<UserProfile?>();
        final vanishedCompleter = Completer<bool>();
        await tester.pumpWidget(
          buildSubject(
            otherProfileFuture: profileCompleter.future,
            otherProfileVanishedFuture: vanishedCompleter.future,
          ),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pump();
        vanishedCompleter.completeError(StateError('vanish read failed'));
        await tester.pump();
        profileCompleter.completeError(StateError('profile read failed'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(MoreSheetContent), findsOneWidget);
      });

      testWidgets('opens known moderation options without awaiting a profile', (
        tester,
      ) async {
        final profileCompleter = Completer<UserProfile?>();
        await tester.pumpWidget(
          buildSubject(
            counterparty: kModerationPubkeyHex,
            otherProfileFuture: profileCompleter.future,
            isIdentityResolving: true,
          ),
        );
        await tester.pump();

        await tester.tap(
          find.bySemanticsLabel(l10n.inboxConversationOptionsLabel),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(MoreSheetContent), findsOneWidget);
      });

      testWidgets(
        'a staff invitation stays in the field and rechecks permission on Send',
        (tester) async {
          var hidden = false;
          when(
            () => mockBlocklist.isHiddenFromDmsForAccount(
              currentPubkey,
              otherPubkey,
            ),
          ).thenAnswer((_) => hidden);
          await tester.pumpWidget(
            buildSubject(
              state: const ConversationState(status: ConversationStatus.loaded),
              extraOverrides: [
                nostrSessionProvider.overrideWith(
                  () => FixedNostrSession(
                    const NostrSessionReadiness.identityKnown(
                      pubkey: currentPubkey,
                    ),
                  ),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          MessageInputBar bar() =>
              tester.widget<MessageInputBar>(find.byType(MessageInputBar));
          final control = bar().actions
              .whereType<MessageInputButtonAction>()
              .where(
                (a) => a.semanticIdentifier == 'dm_composer_together_button',
              )
              .firstOrNull;
          if (!socialPreview) {
            expect(control, isNull);
            return;
          }
          control!.onPressed!();
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.dmInviteWeekAction));
          await tester.pumpAndSettle();
          expect(bar().controller!.text, l10n.dmInviteWeek);
          verifyNever(
            () => mockBloc.add(any(that: isA<ConversationMessageSent>())),
          );
          hidden = true;
          bar().onSend(l10n.dmInviteWeek);
          await tester.pump();
          verifyNever(
            () => mockBloc.add(any(that: isA<ConversationMessageSent>())),
          );
          expect(bar().controller!.text, l10n.dmInviteWeek);
          hidden = false;
          bar().onSend(l10n.dmInviteWeek);
          await tester.pumpAndSettle();
          final sent =
              verify(
                    () => mockBloc.add(
                      captureAny(that: isA<ConversationMessageSent>()),
                    ),
                  ).captured.single
                  as ConversationMessageSent;
          expect(sent.additionalTags, [
            [weekTag, 'invite'],
          ]);
          expect(sent.recipientPubkeys, [otherPubkey]);
        },
      );

      testWidgets(
        'leftover non-pending outgoing rows do not disable leaving an active week',
        (tester) async {
          final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final invite = DmMessage(
            id: 'invite-1',
            conversationId: _conversationId,
            senderPubkey: otherPubkey,
            content: l10n.dmInviteWeek,
            createdAt: now - 120,
            giftWrapId: 'wrap-invite',
            tags: const [
              [weekTag, 'invite'],
            ],
          );
          final accept = DmMessage(
            id: 'accept-1',
            conversationId: _conversationId,
            senderPubkey: currentPubkey,
            content: l10n.dmAcceptWeek,
            createdAt: now - 60,
            giftWrapId: 'wrap-accept',
            tags: [
              [weekTag, 'accept', invite.id],
            ],
          );
          final selfCopyFailed = OutgoingDm(
            id: 'partial-1',
            conversationId: _conversationId,
            recipientPubkey: otherPubkey,
            content: 'unrelated message',
            createdAt: now - 30,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.sent,
            selfWrapStatus: OutgoingWrapStatus.failed,
            queuedAt: DateTime.now(),
            ownerPubkey: currentPubkey,
          );
          final settledWithheld = OutgoingDm(
            id: 'withheld-1',
            conversationId: _conversationId,
            recipientPubkey: otherPubkey,
            content: 'earlier withheld message',
            createdAt: now - 20,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.withheld,
            selfWrapStatus: OutgoingWrapStatus.sent,
            queuedAt: DateTime.now(),
            ownerPubkey: currentPubkey,
          );
          when(
            () => mockBlocklist.isHiddenFromDmsForAccount(
              currentPubkey,
              otherPubkey,
            ),
          ).thenReturn(false);
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [accept, invite],
                pendingOutgoing: [selfCopyFailed, settledWithheld],
              ),
              extraOverrides: [
                nostrSessionProvider.overrideWith(
                  () => FixedNostrSession(
                    const NostrSessionReadiness.identityKnown(
                      pubkey: currentPubkey,
                    ),
                  ),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          MessageInputBar bar() =>
              tester.widget<MessageInputBar>(find.byType(MessageInputBar));
          final control = bar().actions
              .whereType<MessageInputButtonAction>()
              .where(
                (a) => a.semanticIdentifier == 'dm_composer_together_button',
              )
              .firstOrNull;
          if (!socialPreview) {
            expect(control, isNull);
            return;
          }
          control!.onPressed!();
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.dmExitWeek));
          await tester.pumpAndSettle();
          expect(bar().controller!.text, l10n.dmExitWeek);
          bar().onSend(l10n.dmExitWeek);
          await tester.pumpAndSettle();
          final sent =
              verify(
                    () => mockBloc.add(
                      captureAny(that: isA<ConversationMessageSent>()),
                    ),
                  ).captured.single
                  as ConversationMessageSent;
          expect(sent.additionalTags, [
            [weekTag, 'leave', invite.id],
          ]);
          expect(sent.recipientPubkeys, [otherPubkey]);
        },
      );

      testWidgets(
        'a failed queued invitation withholds a second invite until resolved',
        (tester) async {
          final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
          final failedInvite = OutgoingDm(
            id: 'failed-invite-1',
            conversationId: _conversationId,
            recipientPubkey: otherPubkey,
            content: l10n.dmInviteWeek,
            createdAt: now - 10,
            rumorEventJson:
                '{"id":"failed-invite-1","kind":14,"tags":[["$weekTag","invite"]]}',
            recipientWrapStatus: OutgoingWrapStatus.failed,
            selfWrapStatus: OutgoingWrapStatus.failed,
            queuedAt: DateTime.now(),
            ownerPubkey: currentPubkey,
          );
          when(
            () => mockBlocklist.isHiddenFromDmsForAccount(
              currentPubkey,
              otherPubkey,
            ),
          ).thenReturn(false);
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                pendingOutgoing: [failedInvite],
              ),
              extraOverrides: [
                nostrSessionProvider.overrideWith(
                  () => FixedNostrSession(
                    const NostrSessionReadiness.identityKnown(
                      pubkey: currentPubkey,
                    ),
                  ),
                ),
              ],
            ),
          );
          await tester.pumpAndSettle();
          MessageInputBar bar() =>
              tester.widget<MessageInputBar>(find.byType(MessageInputBar));
          final control = bar().actions
              .whereType<MessageInputButtonAction>()
              .where(
                (a) => a.semanticIdentifier == 'dm_composer_together_button',
              )
              .firstOrNull;
          if (!socialPreview) {
            expect(control, isNull);
            return;
          }
          control!.onPressed!();
          await tester.pumpAndSettle();
          expect(find.text(l10n.dmInviteWeekAction), findsNothing);
          expect(find.text(l10n.dmWeekClosed), findsOneWidget);
        },
      );

      testWidgets('renders $MessageInputBar', (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pump();

        expect(find.byType(MessageInputBar), findsOneWidget);
      });

      testWidgets('renders $CircularProgressIndicator when status is loading', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loading),
          ),
        );
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsOneWidget);
      });

      testWidgets('renders error text when status is error', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.error),
          ),
        );
        await tester.pump();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(ConversationView)),
        );
        expect(find.text(l10n.dmConversationLoadError), findsOneWidget);
        // Cross-check that the widget actually reads from l10n: the German
        // copy must NOT appear in an en-locale render. Catches a regression
        // where the migration accidentally hardcodes the English string
        // alongside the l10n key.
        expect(
          find.text(
            lookupAppLocalizations(
              const Locale('de'),
            ).dmConversationLoadError,
          ),
          findsNothing,
        );
      });

      testWidgets('renders $EmptyConversation when loaded with no messages', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(EmptyConversation), findsOneWidget);
      });

      testWidgets(
        'empty conversation hides stale avatar and nip05 for deleted account',
        (tester) async {
          await tester.pumpWidget(
            buildSubject(
              state: const ConversationState(status: ConversationStatus.loaded),
              otherProfile: UserProfile(
                pubkey: otherPubkey,
                name: 'Stale Name',
                displayName: 'Stale Display',
                picture: 'https://example.com/stale.jpg',
                nip05: 'stale@example.com',
                rawData: const {},
                createdAt: now,
                eventId: 'stale-profile',
              ),
              otherProfileVanished: true,
            ),
          );
          await tester.pumpAndSettle();

          final empty = tester.widget<EmptyConversation>(
            find.byType(EmptyConversation),
          );
          expect(empty.displayName, l10n.profileDeletedAccountName);
          expect(empty.imageUrl, isNull);
          expect(empty.nip05, isNull);
        },
      );

      testWidgets(
        'empty conversation stays unqualified when recovery is complete',
        (tester) async {
          // The genuinely-new thread (FAB, following bar, profile Message) must
          // keep reading as a clean profile card, not as a degraded state.
          await tester.pumpWidget(
            buildSubject(
              state: const ConversationState(status: ConversationStatus.loaded),
              restoreStatus: const DmRestoreStatusState(),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.byType(EmptyConversation), findsOneWidget);
          expect(
            find.text(l10n.conversationRestorePausedTitle),
            findsNothing,
          );
        },
      );

      testWidgets(
        'empty conversation is qualified while history recovery is unfinished',
        (tester) async {
          // watchMessages is a local DB projection, so an unsynced thread hits
          // `loaded` with zero rows and looks identical to a brand-new one.
          // Recovery status is the only signal that distinguishes them.
          await tester.pumpWidget(
            buildSubject(
              state: const ConversationState(status: ConversationStatus.loaded),
              restoreStatus: const DmRestoreStatusState(
                hasAttempted: true,
                isComplete: false,
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.conversationRestorePausedTitle),
            findsOneWidget,
          );
          // The profile card survives intact alongside the qualifier.
          expect(find.byType(EmptyConversation), findsOneWidget);
          expect(
            find.text(l10n.inboxConversationViewProfileButton),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'empty conversation stays unqualified before recovery has been attempted',
        (tester) async {
          await tester.pumpWidget(
            buildSubject(
              state: const ConversationState(status: ConversationStatus.loaded),
              restoreStatus: const DmRestoreStatusState(isComplete: false),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(find.byType(EmptyConversation), findsOneWidget);
          expect(
            find.text(l10n.conversationRestorePausedTitle),
            findsNothing,
          );
        },
      );

      testWidgets('renders $MessageBubble when loaded with messages', (
        tester,
      ) async {
        final message = DmMessage(
          id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          senderPubkey: otherPubkey,
          content: 'Hello there!',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(MessageBubble), findsOneWidget);
        expect(find.text('Hello there!'), findsOneWidget);
      });

      testWidgets('maps message keys to their new indices', (tester) async {
        DmMessage message(String id, String content) => DmMessage(
          id: id,
          conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          senderPubkey: otherPubkey,
          content: content,
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        );
        final older = message(
          '1111111111111111111111111111111111111111111111111111111111111111',
          'Older',
        );
        final newer = message(
          '2222222222222222222222222222222222222222222222222222222222222222',
          'Newer',
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [newer, older],
            ),
          ),
        );
        await tester.pump();

        final list = tester.widget<ListView>(find.byType(ListView));
        final delegate = list.childrenDelegate as SliverChildBuilderDelegate;
        expect(delegate.findChildIndexCallback, isNotNull);
        expect(
          delegate.findChildIndexCallback!(ValueKey(older.id)),
          equals(1),
        );
        expect(
          delegate.findChildIndexCallback!(ValueKey(newer.id)),
          equals(0),
        );
      });

      testWidgets(
        'keeps an expanded message open when a newer message arrives',
        (
          tester,
        ) async {
          final states = StreamController<ConversationState>();
          addTearDown(states.close);
          final olderMessage = DmMessage(
            id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'a' * (dmInitialDisplayCodeUnits + 1),
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
          );
          final initialState = ConversationState(
            status: ConversationStatus.loaded,
            messages: [olderMessage],
          );

          await tester.pumpWidget(
            buildSubject(state: initialState, stateStream: states.stream),
          );
          await tester.tap(find.text(l10n.profileShowMore));
          await tester.pump();
          expect(find.text(l10n.profileShowLess), findsOneWidget);

          final newerMessage = DmMessage(
            id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
            conversationId: olderMessage.conversationId,
            senderPubkey: currentPubkey,
            content: 'new reply',
            createdAt: olderMessage.createdAt + 1,
            giftWrapId: 'bbbbbbbbccccccccddddddddeeeeeeeebbbbbbbbccccccccddddddddeeeeeeee',
          );
          states.add(
            ConversationState(
              status: ConversationStatus.loaded,
              messages: [newerMessage, olderMessage],
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text(l10n.profileShowLess), findsOneWidget);
          expect(find.byKey(ValueKey(newerMessage.id)), findsOneWidget);
        },
      );

      // The whole retry affordance lived only in the view: the bloc test
      // covers the event's effects and the bubble test covers the icon, but
      // nothing proved a tap ever produces the event. That gap is how a
      // retry that could never run shipped green.
      testWidgets('tapping a failed retraction dispatches the retry', (
        tester,
      ) async {
        final message = DmMessage(
          id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          senderPubkey: currentPubkey,
          content: 'Still recognizable',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
          retractionStatus: DmRetractionStatus.failed,
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Still recognizable'));
        await tester.pumpAndSettle();

        // The sheet explains the partial-delivery caveat before offering
        // the retry — that wording is the whole point of the affordance.
        expect(find.text(l10n.dmDeleteRefusedDetails), findsOneWidget);

        await tester.tap(find.text(l10n.authTryAgain));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            ConversationMessageDeletionRetryRequested(rumorId: message.id),
          ),
        ).called(1);
      });

      // Regression for #4193 — the user-visible bubble list reads from
      // `state.displayedMessages`, which projects in-flight queue rows
      // (`state.pendingOutgoing`, sourced from `DmRepository.watchOutgoing`)
      // on top of the persisted ones. When the watchMessages stream
      // hasn't yet delivered the persisted row (the freshly-searched
      // conversation case, or the microsecond gap between the persistence
      // transaction commit and the watch tick), the queue row in
      // `pendingOutgoing` is the only thing the user has — and it must
      // be visible.
      testWidgets(
        'renders $MessageBubble when only pendingOutgoing is populated '
        '(regression for #4193)',
        (tester) async {
          final pendingRow = OutgoingDm(
            id: 'rumor-test-id',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            recipientPubkey: otherPubkey,
            content: 'Optimistic in flight',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.pending,
            selfWrapStatus: OutgoingWrapStatus.pending,
            queuedAt: now,
            ownerPubkey: currentPubkey,
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                pendingOutgoing: [pendingRow],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(MessageBubble), findsOneWidget);
          expect(find.text('Optimistic in flight'), findsOneWidget);
          // EmptyConversation must NOT render — `messages.isEmpty` alone
          // is not enough to declare the conversation empty when an
          // optimistic is in flight.
          expect(find.byType(EmptyConversation), findsNothing);
        },
      );

      testWidgets('renders display name from profile in app bar', (
        tester,
      ) async {
        final profile = UserProfile(
          pubkey: otherPubkey,
          displayName: 'Alice',
          name: 'alice',
          rawData: const {},
          createdAt: now,
          eventId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        );

        await tester.pumpWidget(buildSubject(otherProfile: profile));
        // Use pump() instead of pumpAndSettle() because the async
        // Riverpod provider may schedule continuous micro-tasks.
        await tester.pump();
        await tester.pump();

        expect(find.text('Alice'), findsOneWidget);
      });

      testWidgets('uses social proof instead of kind-0 name as handle', (
        tester,
      ) async {
        final profile = UserProfile(
          pubkey: otherPubkey,
          name: 'Jack',
          rawData: const {},
          createdAt: now,
          eventId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        );

        await tester.pumpWidget(
          buildSubject(
            otherProfile: profile,
            otherStats: const ProfileStats(
              pubkey: otherPubkey,
              followers: 2100,
            ),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Jack'), findsOneWidget);
        expect(find.text('@Jack'), findsNothing);
        expect(
          find.text(
            '${l10n.socialProofMutual} · '
            '${l10n.socialProofFollowerCount(2100, '2.1K')}',
          ),
          findsOneWidget,
        );
      });

      // The line's count comes from the `profile_statistics` store, never from
      // the profile object. `follower_count` below is a shape this screen's
      // cache can never produce anyway — only the people-search path writes
      // it — so it must not reach the line (#8403).
      testWidgets('ignores follower counts carried on the profile', (
        tester,
      ) async {
        final profile = UserProfile(
          pubkey: otherPubkey,
          name: 'Jack',
          rawData: const {'follower_count': 2100},
          createdAt: now,
          eventId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        );

        await tester.pumpWidget(buildSubject(otherProfile: profile));
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.socialProofMutual), findsOneWidget);
        expect(find.textContaining('2.1K'), findsNothing);
      });

      // A zero is indistinguishable from a stats outage: funnelcake answers
      // 200 with `{0, 0}` when the summary table is down.
      testWidgets('omits a zero follower count', (tester) async {
        final profile = UserProfile(
          pubkey: otherPubkey,
          name: 'Jack',
          rawData: const {},
          createdAt: now,
          eventId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        );

        await tester.pumpWidget(
          buildSubject(
            otherProfile: profile,
            otherStats: const ProfileStats(pubkey: otherPubkey, followers: 0),
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.socialProofMutual), findsOneWidget);
        expect(
          find.textContaining(l10n.socialProofFollowerCount(0, '0')),
          findsNothing,
        );
      });

      testWidgets(
        'renders collaborator invite as an inline video preview with co-post actions',
        (tester) async {
          const thumbnailUrl = 'https://cdn.divine.video/thumbs/skate-loop.jpg';
          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', otherPubkey],
              ['role', 'Collaborator'],
              ['title', 'Skate loop'],
              ['thumb', thumbnailUrl],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          final previewTitle = l10n.inboxCollabInvitePreviewTitle;
          expect(find.textContaining(previewTitle), findsOneWidget);
          expect(find.textContaining('Skate loop'), findsOneWidget);
          expect(
            find.text(l10n.inboxCollabInviteTimelineConsequence),
            findsOneWidget,
          );
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsOneWidget);
          expect(
            find.text(l10n.inboxCollabInviteNotMineButton),
            findsOneWidget,
          );
          expect(
            find.byKey(const ValueKey('collaborator_invite_thumbnail')),
            findsOneWidget,
          );
          expect(
            find.bySemanticsLabel(
              l10n.notificationsVideoThumbnailFor('Skate loop'),
            ),
            findsOneWidget,
          );
          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIcon &&
                  widget.icon == DivineIconName.playFill,
            ),
            findsOneWidget,
          );

          await tester.tap(find.text(l10n.inboxCollabInviteCoPostButton));
          await tester.pump();

          verify(
            () => mockInviteActionsCubit.acceptInvite(any()),
          ).called(1);
        },
      );

      testWidgets(
        'names the viewer as the collaborator on a received invite card',
        (tester) async {
          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:$otherPubkey:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', otherPubkey],
              ['role', 'Collaborator'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          final card = tester.widget<CollaboratorInviteCard>(
            find.byType(CollaboratorInviteCard),
          );
          expect(card.isSent, isFalse);
          expect(card.collaboratorPubkey, currentPubkey);
        },
      );

      testWidgets(
        'names the counterparty as the collaborator on a sent invite card',
        (tester) async {
          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: currentPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:$currentPubkey:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', currentPubkey],
              ['role', 'Collaborator'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          final card = tester.widget<CollaboratorInviteCard>(
            find.byType(CollaboratorInviteCard),
          );
          expect(card.isSent, isTrue);
          expect(card.collaboratorPubkey, otherPubkey);
        },
      );

      testWidgets(
        'renders collaborator invite card instead of plaintext invite copy',
        (tester) async {
          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', otherPubkey],
              ['role', 'Collaborator'],
              ['title', 'Skate loop'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(
            find.textContaining(l10n.inboxCollabInvitePreviewTitle),
            findsOneWidget,
          );
          expect(find.textContaining('Skate loop'), findsOneWidget);
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsOneWidget);
          expect(
            find.text(l10n.inboxCollabInviteNotMineButton),
            findsOneWidget,
          );
          expect(find.text('You were invited to collaborate.'), findsNothing);

          await tester.tap(find.text(l10n.inboxCollabInviteCoPostButton));
          await tester.pump();

          verify(
            () => mockInviteActionsCubit.acceptInvite(any()),
          ).called(1);
        },
      );

      testWidgets(
        'renders untitled fallback instead of raw d-tag when no title tag',
        (tester) async {
          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:1122334411223344112233441122334411223344112233441122334411223344:b25ba0952f63120d35dadcfd704f9017db09c32d10b4074ba51cd6593efbc916',
                'wss://relay.divine.video',
              ],
              ['p', otherPubkey],
              ['role', 'Collaborator'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(
            find.text(l10n.inboxCollabInviteCardUntitledVideo),
            findsOneWidget,
          );
          expect(
            find.textContaining(
              'b25ba0952f63120d35dadcfd704f9017db09c32d10b4074ba51cd6593efbc916',
            ),
            findsNothing,
          );
        },
      );

      testWidgets(
        'renders collaborator invite video inline without navigating away',
        (tester) async {
          await tester.binding.setSurfaceSize(const Size(1800, 1200));
          addTearDown(() => tester.binding.setSurfaceSize(null));

          final mockGoRouter = MockGoRouter();
          when(() => mockGoRouter.push(any())).thenAnswer((_) async => null);
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              '34236:$otherPubkey:skate-loop',
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          ).thenAnswer(
            (_) async => VideoEventBuilder(
              id: '7777777777777777777777777777777777777777777777777777777777777777',
              pubkey: otherPubkey,
              title: 'Skate loop',
              videoUrl: 'https://cdn.divine.video/videos/skate-loop.mp4',
              thumbnailUrl: 'https://cdn.divine.video/thumbs/skate-loop.jpg',
            ).build(),
          );

          final message = DmMessage(
            id: '9999999999999999999999999999999999999999999999999999999999999999',
            conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
            tags: const [
              ['divine', 'collab-invite'],
              [
                'a',
                '34236:1122334411223344112233441122334411223344112233441122334411223344:skate-loop',
                'wss://relay.divine.video',
              ],
              ['p', otherPubkey],
              ['role', 'Collaborator'],
              ['title', 'Skate loop'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
              goRouter: mockGoRouter,
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            find.byKey(const ValueKey('collaborator_invite_inline_player')),
            findsOneWidget,
          );
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsOneWidget);
          expect(
            find.text(l10n.inboxCollabInviteNotMineButton),
            findsOneWidget,
          );
          final playerSize = tester.getSize(
            find.byKey(const ValueKey('collaborator_invite_inline_player')),
          );
          expect(playerSize.width, lessThanOrEqualTo(420));
          expect(playerSize.height, lessThanOrEqualTo(748));

          verifyNever(() => mockGoRouter.push(any()));
        },
      );

      // #3559 — NIP-17 echoes a sender's gift wrap back to themselves,
      // so the inviter's own outgoing collab invite shows up in their
      // conversation feed. The renderer must surface it as a static
      // "Invitation sent" status, not Accept/Ignore (the inviter
      // accepting their own invite is nonsensical and would publish a
      // malformed kind-34238 with creator==responder).
      testWidgets(
        'renders sender-direction invite as Sent status, no Accept/Ignore',
        (tester) async {
          final message = DmMessage(
            id: '8888888888888888888888888888888888888888888888888888888888888888',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: currentPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'bbbbbbbbccccccccddddddddeeeeeeeebbbbbbbbccccccccddddddddeeeeeeee',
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
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.text(l10n.inboxCollabInviteCardTitle), findsOneWidget);
          expect(find.textContaining('Skate loop'), findsOneWidget);
          expect(find.text(l10n.inboxCollabInviteSentStatus), findsOneWidget);
          expect(find.text('Co-post'), findsNothing);
          expect(find.text('Not mine'), findsNothing);
          expect(find.text('You were invited to collaborate.'), findsNothing);

          // Stronger assertion than "no acceptInvite call": sender-side
          // cards do not subscribe to the cubit at all, so loadInvites
          // is never invoked. Prevents state-store pollution.
          verifyNever(() => mockInviteActionsCubit.loadInvites(any()));
        },
      );

      // #3559 Phase 2 — sender-side suppression handles the inviter's
      // own outgoing card. This test covers the recipient-side legacy
      // NIP-04 plaintext duplicate: when an older sender (or another
      // Nostr client) emits an invite as a plain DM with no Divine
      // structured tags, the bubble must not render — it would tell the
      // user to "open diVine" inside diVine itself, with no actionable
      // affordance.
      testWidgets(
        'suppresses legacy NIP-04 invite plaintext duplicates with no '
        'structured tags',
        (tester) async {
          final message = DmMessage(
            id: '7777777777777777777777777777777777777777777777777777777777777777',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: otherPubkey,
            content:
                'You were invited to collaborate on Skate loop. '
                'Open diVine to review and accept.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'ccccccccddddddddeeeeeeeeffffffff00000000111111112222222233333333',
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(CollaboratorInviteCard), findsNothing);
          expect(find.byType(MessageBubble), findsNothing);
          expect(
            find.textContaining('Open diVine to review and accept'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'still renders plain text DMs that do not match the invite suffix',
        (tester) async {
          final message = DmMessage(
            id: '6666666666666666666666666666666666666666666666666666666666666666',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: otherPubkey,
            content: 'Hey, want to ride together this weekend?',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'ddddddddeeeeeeeeffffffff0000000011111111222222223333333344444444',
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(MessageBubble), findsOneWidget);
          expect(
            find.text('Hey, want to ride together this weekend?'),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'falls back to a plain message bubble when invite sender did not '
        'create the referenced video',
        (tester) async {
          const realCreatorPubkey =
              '5566778855667788556677885566778855667788556677885566778855667788';
          final message = DmMessage(
            id: '5555555555555555555555555555555555555555555555555555555555555555',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: otherPubkey,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'eeeeeeeeffffffff000000001111111122222222333333334444444455555555',
            tags: const [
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
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(CollaboratorInviteCard), findsNothing);
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsNothing);
          expect(find.text(l10n.inboxCollabInviteNotMineButton), findsNothing);
          expect(find.byType(MessageBubble), findsOneWidget);
          expect(find.text('You were invited to collaborate.'), findsOneWidget);
          verifyNever(() => mockInviteActionsCubit.loadInvites(any()));
          verifyNever(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              any(),
              fallbackRouteIds: any(named: 'fallbackRouteIds'),
            ),
          );
        },
      );

      testWidgets(
        'suppresses a spoofed invite that carries the plaintext invite suffix',
        (tester) async {
          const realCreatorPubkey =
              '5566778855667788556677885566778855667788556677885566778855667788';
          final message = DmMessage(
            id: '4444444444444444444444444444444444444444444444444444444444444444',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: otherPubkey,
            content:
                'I invited you to collaborate on "Skate loop" on Divine: '
                'https://divine.video/video/skate-loop '
                'Open Divine to review and accept.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: 'ffffffff00000000111111112222222233333333444444445555555566666666',
            tags: const [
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
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(CollaboratorInviteCard), findsNothing);
          expect(find.byType(MessageBubble), findsNothing);
          verifyNever(() => mockInviteActionsCubit.loadInvites(any()));
        },
      );

      testWidgets(
        'renders collaborator invite card when sender matches creator '
        'case-insensitively',
        (tester) async {
          const creatorPubkey =
              'abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcd';
          final upperCreator = creatorPubkey.toUpperCase();
          final message = DmMessage(
            id: '3333333333333333333333333333333333333333333333333333333333333333',
            conversationId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
            senderPubkey: upperCreator,
            content: 'You were invited to collaborate.',
            createdAt: now.millisecondsSinceEpoch ~/ 1000,
            giftWrapId: '0000000011111111222222223333333344444444555555556666666677777777',
            tags: [
              const ['divine', 'collab-invite'],
              [
                'a',
                '34236:$upperCreator:skate-loop',
                'wss://relay.divine.video',
              ],
              const ['p', creatorPubkey],
              const ['role', 'Collaborator'],
              const ['title', 'Skate loop'],
            ],
          );

          await tester.pumpWidget(
            buildSubject(
              counterparty: creatorPubkey,
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [message],
              ),
            ),
          );
          await tester.pump();

          expect(find.byType(CollaboratorInviteCard), findsOneWidget);
          expect(find.textContaining('Skate loop'), findsOneWidget);
          expect(find.text(l10n.inboxCollabInviteCoPostButton), findsOneWidget);
        },
      );
    });

    // Send-failure UX (companion to ConversationBloc's clear-optimistic-on-
    // failure behavior). On `SendStatus.failed`, the bloc strips the
    // optimistic message; the UI's job is to surface a retry bottom sheet
    // so the user knows the send actually failed and has a one-tap recovery.
    // Without this listener, the only visible change would be a brief
    // spinner flicker, and the user would discover the loss only after
    // navigating away and back — the "looks sent, then disappeared" bug.
    group('send-outcome toasts + failed-bubble tap', () {
      const failedSendContent = 'Hi there';

      testWidgets(
        'shows NO toast on a hard failure — the failure is surfaced on the '
        'bubble (tap → resend/delete bottom sheet), not a snackbar',
        (tester) async {
          // Emit loaded → failed. listenWhen no longer fires for `failed`.
          whenListen(
            mockBloc,
            Stream<ConversationState>.fromIterable(const [
              ConversationState(status: ConversationStatus.loaded),
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.failed,
              ),
            ]),
            initialState: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text(l10n.dmSendFailedMessage), findsNothing);
          expect(find.text(l10n.dmMessageActionRetrySend), findsNothing);
        },
      );

      // #7335. The one send outcome with nothing to attach to: a send with no
      // recipient is refused before a queue row exists, so the red bubble that
      // carries `failed` is never built. Without a toast the composer just
      // cleared the text field and said nothing.
      testWidgets('shows a toast when the send had no recipient', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(),
            state: const ConversationState(
              sendStatus: SendStatus.noRecipient,
            ),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmSendNoRecipientMessage), findsOneWidget);
      });

      // #7331. Same shape as the no-recipient case above: an oversized rumor
      // is refused before the enqueue, so no queue row and no red bubble ever
      // exist. Verified on device — without this the message vanished with no
      // feedback at all.
      testWidgets('shows a toast when the message was too long', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(),
            state: const ConversationState(sendStatus: SendStatus.tooLong),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmSendTooLongMessage), findsOneWidget);
        // Not the generic failure copy: retrying an oversized message cannot
        // succeed, so the user needs the reason, not a retry prompt.
        expect(find.text(l10n.dmSendFailedMessage), findsNothing);
      });

      // #8461. A resend that fails again is the one failure the red bubble
      // cannot express: the bubble was ALREADY red when the user tapped it,
      // so re-raising `failed` leaves the before and after states identical
      // and the resend is indistinguishable from a tap that did nothing.
      testWidgets('shows a toast when a resend fails again', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            previousState: const ConversationState(
              status: ConversationStatus.loaded,
              sendStatus: SendStatus.sending,
            ),
            state: const ConversationState(
              status: ConversationStatus.loaded,
              sendStatus: SendStatus.resendFailed,
            ),
          ),
        );
        await tester.pump();

        expect(find.text(l10n.dmResendFailedMessage), findsOneWidget);
      });

      // Guards the split itself: the resend toast must not be the first-send
      // copy, or collapsing the two statuses back together would still pass.
      testWidgets(
        'the resend toast is distinct from the first-send failure copy',
        (tester) async {
          await tester.pumpWidget(
            buildSubject(
              previousState: const ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.sending,
              ),
              state: const ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.resendFailed,
              ),
            ),
          );
          await tester.pump();

          expect(find.text(l10n.dmSendFailedMessage), findsNothing);
        },
      );

      testWidgets(
        'does not show a SnackBar when sendStatus stays non-failed '
        '(e.g. sending → sent)',
        (tester) async {
          whenListen(
            mockBloc,
            Stream<ConversationState>.fromIterable(const [
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.sending,
              ),
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.sent,
              ),
            ]),
            initialState: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(find.text(l10n.dmSendFailedMessage), findsNothing);
        },
      );

      testWidgets(
        'tapping a failed bubble opens the recovery bottom sheet; Resend '
        'replays the row and Delete drops it (never a fresh '
        'ConversationMessageSent)',
        (tester) async {
          final failedRow = OutgoingDm(
            id: 'rumor-failed-id',
            conversationId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
            recipientPubkey: otherPubkey,
            content: failedSendContent,
            createdAt: DateTime(2026).millisecondsSinceEpoch ~/ 1000,
            rumorEventJson: '{}',
            recipientWrapStatus: OutgoingWrapStatus.failed,
            selfWrapStatus: OutgoingWrapStatus.failed,
            queuedAt: DateTime(2026),
            ownerPubkey: currentPubkey,
          );
          final failedState = ConversationState(
            status: ConversationStatus.loaded,
            sendStatus: SendStatus.failed,
            pendingOutgoing: [failedRow],
          );
          whenListen(
            mockBloc,
            Stream<ConversationState>.value(failedState),
            initialState: failedState,
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklist,
                ),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Tap the failed bubble to open the resend/delete bottom sheet.
          await tester.tap(find.text(failedSendContent));
          await tester.pumpAndSettle();

          expect(find.text(l10n.dmMessageActionRetrySend), findsOneWidget);
          expect(find.text(l10n.dmMessageActionCancelSend), findsOneWidget);
          // Rename guard: this action must never read "Delete message"
          // again — for a partially delivered group it stops retrying but
          // keeps the delivered copies, so a delete-y label would lie.
          expect(find.text('Delete message'), findsNothing);

          // Resend replays the existing row via recoverFullSend — never a
          // fresh ConversationMessageSent (no duplicate delivery).
          await tester.tap(find.text(l10n.dmMessageActionRetrySend));
          await tester.pumpAndSettle();
          final afterResend = verify(() => mockBloc.add(captureAny())).captured;
          expect(
            afterResend.last,
            isA<ConversationFullSendRecoveryRequested>().having(
              (e) => e.rumorIds,
              'rumorIds',
              equals(const ['rumor-failed-id']),
            ),
          );
          expect(
            afterResend.whereType<ConversationMessageSent>(),
            isEmpty,
            reason: 'resend must replay the row, never redispatch a send',
          );

          // Re-open and tap Stop trying → drops the queued row.
          await tester.tap(find.text(failedSendContent));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.dmMessageActionCancelSend));
          await tester.pumpAndSettle();
          final afterDelete = verify(() => mockBloc.add(captureAny())).captured;
          expect(
            afterDelete.last,
            isA<ConversationOutgoingSendCancelled>().having(
              (e) => e.rumorId,
              'rumorId',
              equals('rumor-failed-id'),
            ),
          );
        },
      );

      testWidgets(
        'on a partially delivered group bubble: Resend targets only the '
        'FAILED sibling; Stop trying cancels pending AND failed siblings but '
        'never one whose recipient already got the message',
        (tester) async {
          const groupConversationId =
              'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
          final batchCreatedAt = DateTime(2026).millisecondsSinceEpoch ~/ 1000;
          OutgoingDm sibling({
            required String id,
            required String recipientPubkey,
            required OutgoingWrapStatus recipientWrap,
            OutgoingWrapStatus selfWrap = OutgoingWrapStatus.pending,
          }) => OutgoingDm(
            id: id,
            conversationId: groupConversationId,
            recipientPubkey: recipientPubkey,
            content: failedSendContent,
            createdAt: batchCreatedAt,
            rumorEventJson: '{}',
            recipientWrapStatus: recipientWrap,
            selfWrapStatus: selfWrap,
            queuedAt: DateTime(2026),
            ownerPubkey: currentPubkey,
          );
          // The batch winner is persisted; three siblings survive in mixed
          // states.
          final persistedWinner = DmMessage(
            id: 'rumor-winner',
            conversationId: groupConversationId,
            senderPubkey: currentPubkey,
            content: failedSendContent,
            createdAt: batchCreatedAt,
            giftWrapId: 'wrap-winner',
          );
          final state = ConversationState(
            status: ConversationStatus.loaded,
            messages: [persistedWinner],
            pendingOutgoing: [
              sibling(
                id: 'rumor-pending',
                recipientPubkey: otherPubkey,
                recipientWrap: OutgoingWrapStatus.pending,
              ),
              sibling(
                id: 'rumor-failed',
                recipientPubkey: '4444444444444444444444444444444444444444444444444444444444444444',
                recipientWrap: OutgoingWrapStatus.failed,
                selfWrap: OutgoingWrapStatus.failed,
              ),
              sibling(
                id: 'rumor-delivered-selffailed',
                recipientPubkey: '5555555555555555555555555555555555555555555555555555555555555555',
                recipientWrap: OutgoingWrapStatus.sent,
                selfWrap: OutgoingWrapStatus.failed,
              ),
            ],
          );
          whenListen(
            mockBloc,
            Stream<ConversationState>.value(state),
            initialState: state,
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklist,
                ),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Exactly one bubble: the persisted winner, carrying the batch's
          // aggregated failed status (the surviving siblings are folded in).
          expect(find.text(failedSendContent), findsOneWidget);

          await tester.tap(find.text(failedSendContent));
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.dmMessageActionRetrySend));
          await tester.pumpAndSettle();
          final afterResend = verify(() => mockBloc.add(captureAny())).captured;
          expect(
            afterResend.whereType<ConversationFullSendRecoveryRequested>(),
            hasLength(1),
          );
          expect(
            afterResend
                .whereType<ConversationFullSendRecoveryRequested>()
                .single
                .rumorIds,
            equals(const ['rumor-failed']),
            reason:
                'resend must never re-deliver to recipients that '
                'already confirmed or are still pending',
          );

          // Re-open and Stop trying → cancels the undelivered siblings only.
          await tester.tap(find.text(failedSendContent));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.dmMessageActionCancelSend));
          await tester.pumpAndSettle();
          final cancelled = verify(() => mockBloc.add(captureAny())).captured
              .whereType<ConversationOutgoingSendCancelled>()
              .map((e) => e.rumorId)
              .toList();
          expect(
            cancelled,
            unorderedEquals(const ['rumor-pending', 'rumor-failed']),
            reason:
                'cancel-send drops every undelivered sibling, but a '
                'recipient that already has the message keeps its row '
                '(only its self-wrap sync is outstanding)',
          );
        },
      );

      // accessibility.md requires explicit SemanticsService announcements
      // on async visible state changes. A hard failure shows NO snackbar
      // (the red in-bubble row is the visual affordance), so the
      // announcement is the ONLY signal assistive tech gets. The test
      // intercepts the platform accessibility channel, where
      // sendAnnouncement ultimately delivers, and pins the localized
      // failure string.
      testWidgets(
        'announces the localized failure message via SemanticsService '
        'when sendStatus transitions to failed',
        (tester) async {
          final announcements = <Map<Object?, Object?>>[];
          tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                (Object? message) async {
                  if (message is Map) announcements.add(message);
                  return null;
                },
              );
          addTearDown(
            () => tester.binding.defaultBinaryMessenger
                .setMockDecodedMessageHandler<Object?>(
                  SystemChannels.accessibility,
                  null,
                ),
          );

          whenListen(
            mockBloc,
            Stream<ConversationState>.fromIterable(const [
              ConversationState(status: ConversationStatus.loaded),
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.failed,
              ),
            ]),
            initialState: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              mockNostrService: mockNostrClient,
              additionalOverrides: [
                videosRepositoryProvider.overrideWithValue(
                  mockVideosRepository,
                ),
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  mockBlocklist,
                ),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          final announceCalls = announcements.where(
            (m) => m['type'] == 'announce',
          );
          expect(
            announceCalls,
            isNotEmpty,
            reason:
                'expected SemanticsService.sendAnnouncement to deliver an '
                "'announce' event on SystemChannels.accessibility",
          );
          final announcedMessages = announceCalls.map(
            (m) => (m['data'] as Map?)?['message'],
          );
          expect(
            announcedMessages,
            contains(l10n.dmSendFailedMessage),
            reason: 'announce payload must carry the localized failure copy',
          );
        },
      );

      // The recipient-only partial-delivery path: NIP17MessageService
      // returned `success: true, selfWrapPublished: false`, so the bloc
      // emits SendStatus.sentPartial. The UI must show distinct copy
      // (the message *was* delivered) while still offering retry, and
      // the retry MUST go through the self-wrap-only recovery path so
      // recipients are not re-delivered to (#4102).
      const partialRumorId =
          '7777777777777777777777777777777777777777777777777777777777777777';
      const partialSend = PartialSend(rumorIds: [partialRumorId]);

      testWidgets(
        'shows the partial-delivery SnackBar copy when sendStatus '
        'transitions to sentPartial',
        (tester) async {
          whenListen(
            mockBloc,
            Stream<ConversationState>.fromIterable(const [
              ConversationState(status: ConversationStatus.loaded),
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.sentPartial,
                lastPartialSend: partialSend,
              ),
            ]),
            initialState: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 100));

          expect(
            find.text(l10n.dmSendPartialMessage),
            findsOneWidget,
            reason:
                'partial-delivery copy must come from context.l10n and be '
                'distinct from the full-failure copy',
          );
          expect(find.text(l10n.dmSendFailedMessage), findsNothing);
          expect(find.text(l10n.dmSendFailedRetry), findsOneWidget);
        },
      );

      testWidgets(
        'tapping Retry on the partial-delivery SnackBar dispatches '
        'ConversationSelfWrapRecoveryRequested with the rumor ids — '
        'never ConversationMessageSent (#4102: no duplicate recipient '
        'publish)',
        (tester) async {
          whenListen(
            mockBloc,
            Stream<ConversationState>.fromIterable(const [
              ConversationState(status: ConversationStatus.loaded),
              ConversationState(
                status: ConversationStatus.loaded,
                sendStatus: SendStatus.sentPartial,
                lastPartialSend: partialSend,
              ),
            ]),
            initialState: const ConversationState(
              status: ConversationStatus.loaded,
            ),
          );

          await tester.pumpWidget(
            testMaterialApp(
              mockAuthService: mockAuthService,
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: BlocProvider<ConversationBloc>.value(
                value: mockBloc,
                child: BlocProvider<CollaboratorInviteActionsCubit>.value(
                  value: mockInviteActionsCubit,
                  child: BlocProvider<ConversationReactionsCubit>.value(
                    value: mockReactionsCubit,
                    child: BlocProvider<DmRestoreStatusCubit>.value(
                      value: mockRestoreStatusCubit,
                      child: const ConversationView(
                        conversationId: _conversationId,
                        participantPubkeys: [otherPubkey],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          // Settle the floating divine snackbar's entrance animation so its
          // action is at its final, tappable position.
          await tester.pumpAndSettle();

          await tester.tap(find.text(l10n.dmSendFailedRetry));
          await tester.pump();

          final captured = verify(() => mockBloc.add(captureAny())).captured;
          expect(captured, isNotEmpty);
          final retryEvent = captured.last;
          expect(
            retryEvent,
            isA<ConversationSelfWrapRecoveryRequested>().having(
              (e) => e.rumorIds,
              'rumorIds',
              equals(const [partialRumorId]),
            ),
          );
          // The pinning contract from #4102: no recipient republish on
          // partial recovery.
          expect(
            captured.whereType<ConversationMessageSent>(),
            isEmpty,
            reason:
                'partial recovery must NOT redispatch ConversationMessageSent '
                '— that would re-deliver to the recipient',
          );
        },
      );
    });

    // A kind 15 carries the ciphertext URL as its content (#11894). Whatever
    // its type, and however incomplete its tags, nobody may be shown it.
    group('an encrypted file from another app', () {
      const fileUrl =
          'https://blossom.invalid/'
          '9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08';
      const caption = 'Sunset from the pier';
      final shownUrl = find.textContaining(
        'blossom.invalid',
        findRichText: true,
      );

      DmFileMetadata metadata(String fileType) => DmFileMetadata(
        fileType: fileType,
        encryptionAlgorithm: 'aes-gcm',
        decryptionKey: 'ab' * 32,
        decryptionNonce: 'cd' * 16,
        fileHash: 'ef' * 32,
      );

      Future<void> pumpFile(
        WidgetTester tester, {
        required DmFileMetadata? fileMetadata,
        String sender = otherPubkey,
        int messageKind = 15,
        String content = fileUrl,
        String? caption,
        DmSharedVideoRef? sharedVideoRef,
        List<String>? counterparties,
        String? textAfterwards,
      }) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: counterparties,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                if (textAfterwards != null)
                  DmMessage(
                    id: 'd' * 64,
                    conversationId: _conversationId,
                    senderPubkey: sender,
                    content: textAfterwards,
                    createdAt: 1700000010,
                    giftWrapId: 'c' * 64,
                  ),
                DmMessage(
                  id: 'e' * 64,
                  conversationId: _conversationId,
                  senderPubkey: sender,
                  content: content,
                  createdAt: 1700000000,
                  giftWrapId: 'a' * 64,
                  messageKind: messageKind,
                  fileMetadata: fileMetadata,
                  sharedVideoRef: sharedVideoRef,
                  tags: [
                    if (caption != null) ['alt', caption],
                  ],
                ),
              ],
            ),
          ),
        );
        await tester.pump();
      }

      Future<void> openActions(WidgetTester tester) async {
        tester.widget<MessageBubble>(find.byType(MessageBubble)).onLongPress!();
        await tester.pumpAndSettle();
      }

      // The finder's positive control: as a text message the same URL shows.
      testWidgets('is not what a text message holding a link is', (
        tester,
      ) async {
        await pumpFile(tester, fileMetadata: null, messageKind: 14);

        expect(shownUrl, findsOneWidget);
      });

      for (final (name, fileMetadata, card) in [
        (
          'an image',
          metadata('image/jpeg'),
          find.text(l10n.inboxFileMessagePhoto),
        ),
        (
          'a document',
          metadata('application/pdf'),
          find.text(l10n.inboxFileMessageFile),
        ),
        ('a video', metadata('video/mp4'), find.byType(EncryptedVideoCard)),
        (
          'a voice message',
          metadata('audio/mpeg'),
          find.byType(VoiceMessageCard),
        ),
        (
          'a file with incomplete tags',
          null,
          find.text(l10n.inboxFileMessageFile),
        ),
      ]) {
        testWidgets('shows a card, never the URL, for $name', (tester) async {
          await pumpFile(tester, fileMetadata: fileMetadata);

          expect(card, findsOneWidget);
          expect(shownUrl, findsNothing);
        });

        testWidgets('shows a card, never the URL, for $name of your own', (
          tester,
        ) async {
          await pumpFile(
            tester,
            fileMetadata: fileMetadata,
            sender: currentPubkey,
          );

          expect(card, findsOneWidget);
          expect(shownUrl, findsNothing);
        });

        testWidgets('offers no Copy text for $name', (tester) async {
          await pumpFile(tester, fileMetadata: fileMetadata);
          await openActions(tester);

          expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
          expect(find.text(l10n.dmMessageActionCopyText), findsNothing);
        });
      }

      testWidgets('never shows its URL in a group', (tester) async {
        await pumpFile(
          tester,
          fileMetadata: metadata('image/jpeg'),
          counterparties: [otherPubkey, testPubkeyFromSeed(2)],
        );

        expect(find.text(l10n.inboxFileMessagePhoto), findsOneWidget);
        expect(shownUrl, findsNothing);
      });

      for (final (name, fileMetadata) in [
        ('an image', metadata('image/jpeg')),
        ('a file with incomplete tags', null),
      ]) {
        testWidgets('shows the caption of $name', (tester) async {
          await pumpFile(tester, fileMetadata: fileMetadata, caption: caption);

          expect(find.text(caption), findsOneWidget);
        });
      }

      testWidgets('that cites a video shows it as a small quote, not as a '
          'video shared on its own', (tester) async {
        await pumpFile(
          tester,
          fileMetadata: metadata('image/jpeg'),
          sharedVideoRef: const DmSharedVideoRef(
            coordinateOrId: '34236:$otherPubkey:vid',
            videoKind: DmSharedVideoKind.addressableShortVideo,
            authorPubkey: otherPubkey,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.inboxFileMessagePhoto), findsOneWidget);
        expect(find.text(l10n.notificationsVideoUnavailable), findsOneWidget);

        await openActions(tester);
        expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
        expect(find.text(l10n.dmMessageActionCopyVideoUrl), findsNothing);
      });

      // The sender picks the address, so it can name a public Divine video.
      group('whose address is a Divine video link', () {
        const videoLink = 'https://divine.video/video/abc123';

        for (final (name, fileType) in [
          ('an image', 'image/jpeg'),
          ('an encrypted video', 'video/mp4'),
        ]) {
          testWidgets('offers no link to copy for $name', (tester) async {
            await pumpFile(
              tester,
              fileMetadata: metadata(fileType),
              content: videoLink,
            );
            await openActions(tester);

            expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
            expect(find.text(l10n.dmMessageActionCopyVideoUrl), findsNothing);
          });
        }

        testWidgets('stays in the run of its sender, as no card stands alone '
            'there', (tester) async {
          const after = 'did you see it?';
          await pumpFile(
            tester,
            fileMetadata: metadata('image/jpeg'),
            content: videoLink,
            textAfterwards: after,
          );

          final bubble = tester.widget<MessageBubble>(
            find.ancestor(
              of: find.text(after),
              matching: find.byType(MessageBubble),
            ),
          );
          expect(bubble.isFirstInGroup, isFalse);
        });
      });

      group('Copy text', () {
        String? copied;

        setUp(() {
          copied = null;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, (call) async {
                if (call.method == 'Clipboard.setData') {
                  copied = (call.arguments as Map)['text'] as String?;
                }
                return null;
              });
        });

        tearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        for (final (name, fileType) in [
          ('an image', 'image/jpeg'),
          ('a voice message', 'audio/mpeg'),
        ]) {
          testWidgets('copies the caption of $name', (tester) async {
            await pumpFile(
              tester,
              fileMetadata: metadata(fileType),
              caption: caption,
            );
            await openActions(tester);

            await tester.tap(find.text(l10n.dmMessageActionCopyText));
            await tester.pumpAndSettle();

            expect(copied, equals(caption));
          });
        }
      });

      testWidgets('includes its caption in a report', (tester) async {
        tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pumpFile(
          tester,
          fileMetadata: metadata('image/jpeg'),
          caption: caption,
        );
        await openActions(tester);

        await tester.tap(find.text(l10n.dmMessageActionReport));
        await tester.pumpAndSettle();

        expect(find.text(l10n.reportIncludeMessageTitle), findsOneWidget);
        expect(
          tester
              .widget<ReportContentDialog>(find.byType(ReportContentDialog))
              .messageExcerpt,
          equals(caption),
        );
      });
    });

    // Keyboard-dismissal contract: any pointer-down in the messages
    // area or a real finger-drag on the message list dismisses the
    // soft keyboard so the user can read history unobstructed. The
    // Listener-on-pointer-down handles the tap/long-press case;
    // ScrollViewKeyboardDismissBehavior.onDrag handles the scroll
    // case (gated internally on ScrollUpdateNotification.dragDetails
    // != null, so programmatic scrolls do NOT dismiss — which is the
    // intentional contract for any future auto-scroll-on-new-message
    // behavior).
    group('keyboard dismissal', () {
      Future<void> pumpWithMessage(WidgetTester tester) async {
        final message = DmMessage(
          id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
          conversationId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
          senderPubkey: otherPubkey,
          content: 'Hello there!',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          giftWrapId: 'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pump();
      }

      testWidgets(
        'dismisses keyboard when the message list is dragged',
        (tester) async {
          await pumpWithMessage(tester);
          await tester.showKeyboard(find.byType(TextField));
          expect(tester.testTextInput.isVisible, isTrue);

          // `tester.drag` synthesizes a real pointer drag, producing
          // a ScrollUpdateNotification with non-null dragDetails —
          // the same code path as a real finger. controller.jumpTo
          // would NOT trigger dismissal (no drag details).
          await tester.drag(find.byType(ListView), const Offset(0, 200));
          await tester.pump();

          expect(tester.testTextInput.isVisible, isFalse);
        },
      );

      testWidgets(
        'dismisses keyboard on pointer-down inside the messages area '
        '(regression guard for the Listener swap)',
        (tester) async {
          await pumpWithMessage(tester);
          await tester.showKeyboard(find.byType(TextField));
          expect(tester.testTextInput.isVisible, isTrue);

          await tester.tapAt(tester.getCenter(find.byType(MessageBubble)));
          await tester.pump();

          expect(tester.testTextInput.isVisible, isFalse);
        },
      );

      // Pins the second half of the GestureDetector → Listener swap
      // contract: dismissal on pointer-down must NOT eat the
      // descendant long-press recognizer on `MessageBubble`. A bare
      // `GestureDetector(onTap:)` competes in the gesture arena and
      // can swallow tap/long-press on descendants; `Listener` does
      // not. The earlier "renders MessageBubble" test only proves the
      // bubble renders — this test proves the full chain
      // Listener (conversation_view) → MessageBubble → onLongPress
      // → ReactionPickerOverlay.show is intact after the swap.
      testWidgets(
        'long-pressing a $MessageBubble still surfaces '
        'message actions',
        (tester) async {
          await pumpWithMessage(tester);

          // Mirror `message_bubble_test.dart`: long-press the bubble
          // by its rendered text. `find.byType(MessageBubble)` aims
          // at the widget's geometric center, which sits over the
          // padding/Semantics node above the bubble's inner
          // GestureDetector and misses the hit-test (Flutter warns
          // "warnIfMissed" in that case).
          await tester.longPress(find.text('Hello there!'));
          await tester.pumpAndSettle();

          // The sheet's localized action labels are the cheapest
          // proof the modal actually mounted — asserting on the
          // sheet widget class would also work but couples to its
          // current implementation (VineBottomSheetActionMenu).
          expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
          // `pumpWithMessage` constructs a received message
          // (senderPubkey = otherPubkey), so the sheet must offer
          // Report (received-only) and not Delete (sent-only).
          expect(find.text(l10n.dmMessageActionReport), findsOneWidget);
          expect(
            find.text(l10n.dmMessageActionDeleteForEveryone),
            findsNothing,
          );
          expect(find.text(l10n.dmMessageActionCopyVideoUrl), findsNothing);
          expect(find.text(l10n.shareSheetSaveVideo), findsNothing);
        },
      );

      // Closes #4710: the "+" affordance was a no-op stub. Proves the
      // long-press → "+" path now dismisses the reaction overlay and
      // opens the full emoji picker.
      testWidgets(
        'tapping "+" in the reaction row opens the full emoji picker',
        (tester) async {
          await pumpWithMessage(tester);

          await tester.longPress(find.text('Hello there!'));
          await tester.pumpAndSettle();

          await tester.tap(
            find.bySemanticsLabel(l10n.dmReactionAddCustomA11yLabel),
          );
          await tester.pumpAndSettle();

          expect(find.byType(EmojiEditor), findsOneWidget);
        },
      );
    });

    group('shared video saving', () {
      const stableId = 'skate-loop';

      DmMessage sharedVideoMessage({
        required String senderPubkey,
        String content = 'watch this',
        String? replyToId,
        DmSharedVideoRef? sharedVideoRef,
        bool includeSharedVideoRef = true,
      }) => DmMessage(
        id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
        conversationId:
            'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
        senderPubkey: senderPubkey,
        content: content,
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        replyToId: replyToId,
        sharedVideoRef: includeSharedVideoRef
            ? sharedVideoRef ??
                  DmSharedVideoRef(
                    coordinateOrId: '34236:$senderPubkey:$stableId',
                    videoKind: DmSharedVideoKind.addressableShortVideo,
                  )
            : null,
      );

      Future<void> openSaveAction(
        WidgetTester tester, {
        required DmMessage message,
      }) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.text('watch this'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmMessageActionCopyVideoUrl), findsOneWidget);
        expect(find.text(l10n.shareSheetSaveVideo), findsOneWidget);
      }

      group('Copy video URL', () {
        const shortUrl = 'https://divine.video/l/Abc12345';
        final videoUrl = divineVideoShareUrl(
          stableId,
          authorPubkey: currentPubkey,
          kind: NIP71VideoKinds.addressableShortVideo,
        );
        String? copied;

        setUp(() {
          copied = null;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, (call) async {
                if (call.method == 'Clipboard.setData') {
                  copied = (call.arguments as Map)['text'] as String?;
                }
                return null;
              });
        });

        tearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(SystemChannels.platform, null);
        });

        ShortLinkClient shortener(
          Future<http.Response> Function(http.Request request) respond,
        ) {
          final transport = MockClient(respond);
          final client = ShortLinkClient(client: transport);
          addTearDown(client.close);
          addTearDown(transport.close);
          return client;
        }

        http.Response created(String url) => http.Response(
          jsonEncode({'code': 'Abc12345', 'short_url': shortUrl, 'url': url}),
          201,
        );

        Future<void> copyVideoUrl(
          WidgetTester tester, {
          required ShortLinkClient? client,
        }) async {
          await tester.pumpWidget(
            buildSubject(
              state: ConversationState(
                status: ConversationStatus.loaded,
                messages: [
                  sharedVideoMessage(
                    senderPubkey: currentPubkey,
                    content: 'watch this\n$videoUrl',
                    includeSharedVideoRef: false,
                  ),
                ],
              ),
              extraOverrides: [
                shortLinkClientProvider.overrideWithValue(client),
              ],
            ),
          );
          await tester.pumpAndSettle();
          await tester.longPress(find.text('watch this'));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.dmMessageActionCopyVideoUrl));
        }

        testWidgets('copies the shortened link', (tester) async {
          String? requested;
          final client = shortener((request) async {
            requested = (jsonDecode(request.body) as Map)['url'] as String;
            return created(requested!);
          });

          await copyVideoUrl(tester, client: client);
          await tester.pumpAndSettle();

          expect(requested, videoUrl);
          expect(copied, shortUrl);
        });

        testWidgets('copies the full link without a shortener', (
          tester,
        ) async {
          await copyVideoUrl(tester, client: null);
          await tester.pumpAndSettle();

          expect(copied, videoUrl);
        });

        testWidgets('still copies when the chat closes while shortening', (
          tester,
        ) async {
          final response = Completer<http.Response>();
          final client = shortener((request) => response.future);

          await copyVideoUrl(tester, client: client);
          await tester.pump();
          await tester.pumpWidget(const SizedBox.shrink());
          response.complete(created(videoUrl));
          await tester.pumpAndSettle();

          expect(copied, shortUrl);
        });
      });

      testWidgets('saves a legacy Divine URL share', (tester) async {
        final message = sharedVideoMessage(
          senderPubkey: currentPubkey,
          content: 'watch this\nhttps://divine.video/video/$stableId',
          includeSharedVideoRef: false,
        );
        final video = VideoEventBuilder(
          id: stableId,
          pubkey: currentPubkey,
        ).build();
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            stableId,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).thenAnswer((_) async => video);
        when(
          () => mockWatermarkDownloadService.downloadOriginal(
            video: video,
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((invocation) async {
          final onProgress =
              invocation.namedArguments[#onProgress]
                  as void Function(OriginalSaveStage);
          onProgress(OriginalSaveStage.downloading);
          onProgress(OriginalSaveStage.saving);
          return const WatermarkDownloadSuccess('/tmp/original.mp4');
        });

        await openSaveAction(tester, message: message);
        clearInteractions(mockVideosRepository);
        await tester.tap(find.text(l10n.shareSheetSaveVideo));
        await tester.pumpAndSettle();

        verify(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            stableId,
            fallbackRouteIds: any(named: 'fallbackRouteIds'),
          ),
        ).called(1);
        verify(
          () => mockWatermarkDownloadService.downloadOriginal(
            video: video,
            onProgress: any(named: 'onProgress'),
          ),
        ).called(1);
      });

      testWidgets('does not offer video actions for a reply citation', (
        tester,
      ) async {
        final message = sharedVideoMessage(
          senderPubkey: otherPubkey,
          replyToId: '1111111111111111111111111111111111111111111111111111111111111111',
        );

        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [message],
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.text('watch this'));
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmMessageActionCopyText), findsOneWidget);
        expect(find.text(l10n.dmMessageActionCopyVideoUrl), findsNothing);
        expect(find.text(l10n.shareSheetSaveVideo), findsNothing);
      });

      testWidgets(
        'saves the original for the current user structured share',
        (tester) async {
          final message = sharedVideoMessage(senderPubkey: currentPubkey);
          final video = VideoEventBuilder(
            id: stableId,
            pubkey: currentPubkey,
          ).build();
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              '34236:$currentPubkey:$stableId',
            ),
          ).thenAnswer((_) async => video);
          when(
            () => mockWatermarkDownloadService.downloadOriginal(
              video: video,
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer((invocation) async {
            final onProgress =
                invocation.namedArguments[#onProgress]
                    as void Function(OriginalSaveStage);
            onProgress(OriginalSaveStage.downloading);
            onProgress(OriginalSaveStage.saving);
            return const WatermarkDownloadSuccess('/tmp/original.mp4');
          });

          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          verify(
            () => mockWatermarkDownloadService.downloadOriginal(
              video: video,
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
          verifyNever(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      testWidgets(
        'saves a watermarked copy for another creator structured share',
        (tester) async {
          final message = sharedVideoMessage(senderPubkey: otherPubkey);
          final video = VideoEventBuilder(
            id: stableId,
            pubkey: otherPubkey,
          ).build();
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              '34236:$otherPubkey:$stableId',
            ),
          ).thenAnswer((_) async => video);
          when(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer((invocation) async {
            final onProgress =
                invocation.namedArguments[#onProgress]
                    as void Function(WatermarkDownloadStage);
            onProgress(WatermarkDownloadStage.downloading);
            onProgress(WatermarkDownloadStage.watermarking);
            onProgress(WatermarkDownloadStage.saving);
            return const WatermarkDownloadSuccess('/tmp/watermarked.mp4');
          });

          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          verify(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
          verifyNever(
            () => mockWatermarkDownloadService.downloadOriginal(
              video: any(named: 'video'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        },
      );

      testWidgets('shows unavailable feedback when the video cannot resolve', (
        tester,
      ) async {
        final announcements = <Map<Object?, Object?>>[];
        tester.binding.defaultBinaryMessenger
            .setMockDecodedMessageHandler<Object?>(
              SystemChannels.accessibility,
              (Object? message) async {
                if (message is Map) announcements.add(message);
                return null;
              },
            );
        addTearDown(
          () => tester.binding.defaultBinaryMessenger
              .setMockDecodedMessageHandler<Object?>(
                SystemChannels.accessibility,
                null,
              ),
        );
        final message = sharedVideoMessage(senderPubkey: otherPubkey);

        await openSaveAction(tester, message: message);
        await tester.tap(find.text(l10n.shareSheetSaveVideo));
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(l10n.notificationsVideoUnavailable),
          ),
          findsOneWidget,
        );
        final announcedMessages = announcements
            .where((m) => m['type'] == 'announce')
            .map((m) => (m['data'] as Map?)?['message']);
        expect(announcedMessages, contains(l10n.notificationsVideoUnavailable));
        verifyNever(
          () => mockWatermarkDownloadService.downloadOriginal(
            video: any(named: 'video'),
            onProgress: any(named: 'onProgress'),
          ),
        );
        verifyNever(
          () => mockWatermarkDownloadService.downloadWithWatermark(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
          ),
        );
      });

      group('a video by an account the viewer hides', () {
        const hiddenCreator =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
        // Shared by someone the viewer has not hidden.
        final message = sharedVideoMessage(
          senderPubkey: otherPubkey,
          sharedVideoRef: const DmSharedVideoRef(
            coordinateOrId: '34236:$hiddenCreator:$stableId',
            videoKind: DmSharedVideoKind.addressableShortVideo,
          ),
        );
        final video = VideoEventBuilder(
          id: stableId,
          pubkey: hiddenCreator,
        ).build();

        setUp(() {
          // The route lookup keeps a hidden author's video, as it does for
          // the detail screen's unblock offer.
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              '34236:$hiddenCreator:$stableId',
            ),
          ).thenAnswer((_) async => video);
          when(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer(
            (_) async => const WatermarkDownloadSuccess('/tmp/watermarked.mp4'),
          );
        });

        testWidgets('saves it while that account is not hidden', (
          tester,
        ) async {
          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          verify(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
        });

        testWidgets('reports it unavailable instead of saving it', (
          tester,
        ) async {
          stubVideoVisibility(
            mockVideosRepository,
            visibilityPolicy: VideoVisibilityPolicy(
              isAuthorBlocked: (pubkey) => pubkey == hiddenCreator,
            ),
          );
          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: find.byType(SnackBar),
              matching: find.text(l10n.notificationsVideoUnavailable),
            ),
            findsOneWidget,
          );
          verifyNever(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          );
          verifyNever(
            () => mockWatermarkDownloadService.downloadOriginal(
              video: any(named: 'video'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        });
      });

      group('a video known to be deleted', () {
        final message = sharedVideoMessage(senderPubkey: otherPubkey);
        final video = VideoEventBuilder(
          id: stableId,
          pubkey: otherPubkey,
        ).build();

        setUp(() {
          when(
            () => mockVideosRepository.fetchVideoWithStatsForRouteId(
              '34236:$otherPubkey:$stableId',
            ),
          ).thenAnswer((_) async => video);
          when(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).thenAnswer(
            (_) async => const WatermarkDownloadSuccess('/tmp/watermarked.mp4'),
          );
        });

        testWidgets('saves it while no deletion is known', (tester) async {
          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          verify(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: video,
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          ).called(1);
        });

        testWidgets('reports it unavailable instead of saving it', (
          tester,
        ) async {
          stubVideoVisibility(
            mockVideosRepository,
            deletedFilter: (known) => known.id == video.id,
          );
          await openSaveAction(tester, message: message);
          await tester.tap(find.text(l10n.shareSheetSaveVideo));
          await tester.pumpAndSettle();

          expect(
            find.descendant(
              of: find.byType(SnackBar),
              matching: find.text(l10n.notificationsVideoUnavailable),
            ),
            findsOneWidget,
          );
          verifyNever(
            () => mockWatermarkDownloadService.downloadWithWatermark(
              video: any(named: 'video'),
              watermarkText: any(named: 'watermarkText'),
              onProgress: any(named: 'onProgress'),
            ),
          );
          verifyNever(
            () => mockWatermarkDownloadService.downloadOriginal(
              video: any(named: 'video'),
              onProgress: any(named: 'onProgress'),
            ),
          );
        });
      });

      testWidgets('drops a second save request while the first is resolving', (
        tester,
      ) async {
        final message = sharedVideoMessage(senderPubkey: currentPubkey);
        final video = VideoEventBuilder(
          id: stableId,
          pubkey: currentPubkey,
        ).build();
        final resolveCompleter = Completer<VideoEvent?>();
        var resolveCalls = 0;
        when(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            '34236:$currentPubkey:$stableId',
          ),
        ).thenAnswer((_) {
          resolveCalls += 1;
          if (resolveCalls == 1) return Future<VideoEvent?>.value();
          return resolveCompleter.future;
        });
        when(
          () => mockWatermarkDownloadService.downloadOriginal(
            video: video,
            onProgress: any(named: 'onProgress'),
          ),
        ).thenAnswer((invocation) async {
          final onProgress =
              invocation.namedArguments[#onProgress]
                  as void Function(OriginalSaveStage);
          onProgress(OriginalSaveStage.downloading);
          onProgress(OriginalSaveStage.saving);
          return const WatermarkDownloadSuccess('/tmp/original.mp4');
        });

        await openSaveAction(tester, message: message);
        clearInteractions(mockVideosRepository);
        await tester.tap(find.text(l10n.shareSheetSaveVideo));
        await tester.pump();
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(l10n.libraryPreparingVideo),
          ),
          findsOneWidget,
        );

        await tester.longPress(find.text('watch this'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.shareSheetSaveVideo));
        await tester.pump();

        verify(
          () => mockVideosRepository.fetchVideoWithStatsForRouteId(
            '34236:$currentPubkey:$stableId',
          ),
        ).called(1);

        resolveCompleter.complete(video);
        await tester.pumpAndSettle();

        verify(
          () => mockWatermarkDownloadService.downloadOriginal(
            video: video,
            onProgress: any(named: 'onProgress'),
          ),
        ).called(1);
      });
    });

    // Sending a video goes through ConversationBloc to the account's outbox,
    // and the thread shows each outgoing video as a pending bubble.
    group('encrypted video DM sends', () {
      late Directory tempDir;

      late SharedPreferences preferences;

      setUp(() async {
        tempDir = Directory.systemTemp.createTempSync('dm_video_view_');
        // What a recipient can do with clips and drafts was already said, so
        // a send goes straight out; the notice has tests of its own.
        SharedPreferences.setMockInitialValues({
          DmShareNoticePrefs.clipsNoticeShownKey: true,
          DmShareNoticePrefs.draftsNoticeShownKey: true,
        });
        preferences = await SharedPreferences.getInstance();
      });

      tearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });

      XFile pickedVideo() {
        final file = File('${tempDir.path}/clip.mp4')
          ..writeAsBytesSync(const [1, 2, 3]);
        return XFile(file.path);
      }

      OutgoingVideoDm pendingVideo({
        String id = 'video-1',
        OutgoingVideoDmPhase phase = OutgoingVideoDmPhase.uploading,
        OutgoingVideoDmFailure? failure,
        DateTime? stalledAt,
      }) => OutgoingVideoDm(
        id: id,
        conversationId: 'conversation-1',
        recipientPubkeys: const [otherPubkey],
        localPath: '${tempDir.path}/clip.mp4',
        requestedAt: now,
        phase: phase,
        uploadProgress: phase == OutgoingVideoDmPhase.uploading ? 0.42 : null,
        failure: failure,
        stalledAt: stalledAt,
      );

      DivineVideoClip libraryClip(String id) => DivineVideoClip(
        id: id,
        video: EditorVideo.file('${tempDir.path}/$id.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime.utc(2026, 9, 28),
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );

      Finder composerField() => find.descendant(
        of: find.byType(MessageInputBar),
        matching: find.byType(TextField),
      );

      /// Focuses the message field, which shows its row of actions.
      Future<void> openActions(WidgetTester tester) async {
        await tester.showKeyboard(composerField());
        await tester.pumpAndSettle();
      }

      Future<void> tapAction(WidgetTester tester, String identifier) async {
        await tester.tap(find.bySemanticsIdentifier(identifier));
        await tester.pumpAndSettle();
      }

      Future<void> tapSend(WidgetTester tester) async {
        await tester.tap(find.bySemanticsIdentifier('dm_message_send_button'));
        await tester.pumpAndSettle();
      }

      /// Picks a gallery video into the field. With no native decoder in a
      /// test, its frame read ends at its timeout, so the clock runs to it.
      Future<void> attachGalleryVideo(WidgetTester tester) async {
        await openActions(tester);
        await tapAction(tester, 'dm_composer_gallery_button');
        await tester.pump(dmVideoPreviewTimeout);
      }

      testWidgets('offers the camera, library clips, a gallery video, a '
          'sticker and a draft in the field, then emoji beside send', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();

        await openActions(tester);

        expect(find.bySemanticsLabel(l10n.dmAttachRecordVideo), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.dmAttachClipFromLibrary),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.dmAttachVideoFromGallery),
          findsOneWidget,
        );
        expect(find.bySemanticsLabel(l10n.dmComposerShowEmoji), findsOneWidget);
        expect(find.bySemanticsLabel(l10n.dmAttachSticker), findsOneWidget);
        expect(
          find.bySemanticsLabel(l10n.dmAttachDraftFromLibrary),
          findsOneWidget,
        );
        final drafts = tester.getCenter(
          find.bySemanticsIdentifier('dm_composer_drafts_button'),
        );
        final emoji = tester.getCenter(
          find.bySemanticsIdentifier('dm_emoji_toggle_button'),
        );
        final send = tester.getCenter(
          find.bySemanticsIdentifier('dm_message_send_button'),
        );
        expect(emoji.dx, greaterThan(drafts.dx));
        expect(emoji.dx, lessThan(send.dx));
      });

      testWidgets('a group sends a picked video to every other member', (
        tester,
      ) async {
        const secondMember =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
        stubNobodyHiddenFromDms();
        final picked = pickedVideo();
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
            counterparties: const [otherPubkey, secondMember],
            videoPicker: _FakeImagePicker(picked),
          ),
        );
        await tester.pump();

        await openActions(tester);
        expect(
          find.bySemanticsLabel(l10n.dmAttachDraftFromLibrary),
          findsOneWidget,
        );
        await attachGalleryVideo(tester);
        await tapSend(tester);

        verify(
          () => mockBloc.add(
            any(
              that: isA<ConversationVideoSendRequested>().having(
                (event) => event.recipientPubkeys,
                'recipientPubkeys',
                [otherPubkey, secondMember],
              ),
            ),
          ),
        ).called(1);
      });

      testWidgets('a picked draft waits in the field, and its X takes it '
          'out', (tester) async {
        final draft = DraftSummary(
          id: 'draft-1',
          title: 'Beach day',
          lastModified: DateTime.utc(2026, 12),
          publishStatus: PublishStatus.draft,
          clipCount: 2,
        );
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
            extraOverrides: [
              dmDraftPickerProvider.overrideWithValue((_, _) async => draft),
            ],
          ),
        );
        await tester.pump();

        await openActions(tester);
        await tapAction(tester, 'dm_composer_drafts_button');

        expect(
          find.bySemanticsLabel(l10n.dmComposerAttachmentDraft),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel(l10n.dmPendingVideoRemove));
        await tester.pumpAndSettle();

        expect(
          find.bySemanticsLabel(l10n.dmComposerAttachmentDraft),
          findsNothing,
        );
      });

      testWidgets('a picked gallery video waits in the field until send', (
        tester,
      ) async {
        final picked = pickedVideo();
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
            videoPicker: _FakeImagePicker(picked),
          ),
        );
        await tester.pump();

        await attachGalleryVideo(tester);

        expect(
          find.bySemanticsLabel(l10n.dmComposerAttachmentVideo),
          findsOneWidget,
        );
        verifyNever(
          () => mockBloc.add(any(that: isA<ConversationVideoSendRequested>())),
        );

        await tapSend(tester);

        verify(
          () => mockBloc.add(
            any(
              that: isA<ConversationVideoSendRequested>()
                  .having(
                    (event) => event.recipientPubkeys,
                    'recipientPubkeys',
                    [otherPubkey],
                  )
                  .having((event) => event.file.path, 'file', picked.path),
            ),
          ),
        ).called(1);
        expect(
          find.bySemanticsLabel(l10n.dmComposerAttachmentVideo),
          findsNothing,
        );
      });

      testWidgets('sends the waiting video before the text', (tester) async {
        final picked = pickedVideo();
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
            videoPicker: _FakeImagePicker(picked),
          ),
        );
        await tester.pump();

        await attachGalleryVideo(tester);
        await tester.enterText(composerField(), 'Look at this');
        await tester.pumpAndSettle();
        await tapSend(tester);

        final sent = verify(
          () => mockBloc.add(captureAny(that: isA<ConversationEvent>())),
        ).captured;
        expect(
          sent.whereType<ConversationVideoSendRequested>(),
          hasLength(1),
        );
        final message = sent.whereType<ConversationMessageSent>().single;
        expect(message.content, equals('Look at this'));
        expect(
          sent.indexOf(sent.whereType<ConversationVideoSendRequested>().single),
          lessThan(sent.indexOf(message)),
        );
        expect(
          tester.widget<TextField>(composerField()).controller!.text,
          isEmpty,
        );
      });

      group('picking clips from the library', () {
        Future<void> attachLibraryClips(
          WidgetTester tester,
          List<DivineVideoClip>? picked,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              sharedPreferences: preferences,
              state: const ConversationState(
                status: ConversationStatus.loaded,
              ),
              extraOverrides: [
                dmClipPickerProvider.overrideWithValue((_) async => picked),
              ],
            ),
          );
          await tester.pump();

          await openActions(tester);
          await tapAction(tester, 'dm_composer_clips_button');
        }

        testWidgets('sends the picked clips together, with the recipient, on '
            'send', (tester) async {
          final clips = [libraryClip('clip-a'), libraryClip('clip-b')];

          await attachLibraryClips(tester, clips);
          expect(find.bySemanticsLabel(l10n.dmClipBadge), findsNWidgets(2));
          await tapSend(tester);

          verify(
            () => mockBloc.add(
              any(
                that: isA<ConversationClipsSendRequested>()
                    .having(
                      (event) => event.recipientPubkeys,
                      'recipientPubkeys',
                      [otherPubkey],
                    )
                    .having((event) => event.clips, 'clips', equals(clips)),
              ),
            ),
          ).called(1);
        });

        testWidgets('puts nothing in the field when the library is '
            'dismissed', (tester) async {
          await attachLibraryClips(tester, null);

          expect(find.bySemanticsLabel(l10n.dmClipBadge), findsNothing);
        });

        testWidgets('says once, before the first clips go, that they can be '
            'posted', (tester) async {
          await preferences.remove(DmShareNoticePrefs.clipsNoticeShownKey);
          final clips = [libraryClip('clip-a')];

          await attachLibraryClips(tester, clips);
          expect(find.text(l10n.dmAttachReuseNotice), findsNothing);
          await tapSend(tester);

          expect(find.text(l10n.dmAttachReuseNotice), findsOneWidget);
          verifyNever(
            () => mockBloc.add(
              any(that: isA<ConversationClipsSendRequested>()),
            ),
          );

          await tester.tap(find.text(l10n.videoStickerQuestionAnswerSend));
          await tester.pumpAndSettle();

          verify(
            () => mockBloc.add(
              any(that: isA<ConversationClipsSendRequested>()),
            ),
          ).called(1);
          expect(find.bySemanticsLabel(l10n.dmClipBadge), findsNothing);
        });
      });

      testWidgets('sends a gallery video without the clips notice, which it '
          'rarely passes', (tester) async {
        await preferences.remove(DmShareNoticePrefs.clipsNoticeShownKey);
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: const ConversationState(status: ConversationStatus.loaded),
            videoPicker: _FakeImagePicker(pickedVideo()),
          ),
        );
        await tester.pump();

        await attachGalleryVideo(tester);
        await tapSend(tester);

        expect(find.text(l10n.dmShareNoticeTitle), findsNothing);
        verify(
          () => mockBloc.add(any(that: isA<ConversationVideoSendRequested>())),
        ).called(1);
      });

      group('picking a sticker', () {
        const balloonDog = StickerData(
          assetPath: 'assets/divine_stickers/balloon_dog.webp',
          description: LocalizedText({'en': 'Balloon dog'}),
          tags: [],
          packData: StickerPackData.fallback,
        );

        Future<void> attachSticker(
          WidgetTester tester,
          StickerData? picked, {
          List<String>? counterparties,
          DmRestoreStatusState? restoreStatus,
        }) async {
          await tester.pumpWidget(
            buildSubject(
              sharedPreferences: preferences,
              counterparties: counterparties,
              restoreStatus: restoreStatus,
              state: const ConversationState(
                status: ConversationStatus.loaded,
              ),
              extraOverrides: [
                dmStickerPickerProvider.overrideWithValue((_) async => picked),
              ],
            ),
          );
          await tester.pump();

          await openActions(tester);
          await tapAction(tester, 'dm_composer_sticker_button');
        }

        testWidgets('waits in the field, then goes out as a NIP-30 emoji '
            'message', (tester) async {
          await attachSticker(tester, balloonDog);

          expect(
            find.bySemanticsLabel(l10n.dmStickerLabel('Balloon dog')),
            findsOneWidget,
          );
          verifyNever(
            () => mockBloc.add(any(that: isA<ConversationMessageSent>())),
          );

          await tapSend(tester);

          verify(
            () => mockBloc.add(
              any(
                that: isA<ConversationMessageSent>()
                    .having(
                      (event) => event.recipientPubkeys,
                      'recipientPubkeys',
                      equals([otherPubkey]),
                    )
                    .having(
                      (event) => event.content,
                      'content',
                      ':balloon_dog:',
                    )
                    .having(
                      (event) => event.additionalTags,
                      'additionalTags',
                      equals([
                        [
                          'emoji',
                          'balloon_dog',
                          '${DmSticker.publicUrlBase}balloon_dog.webp',
                        ],
                      ]),
                    ),
              ),
            ),
          ).called(1);
          expect(
            find.bySemanticsLabel(l10n.dmStickerLabel('Balloon dog')),
            findsNothing,
          );
        });

        testWidgets('sends a sticker picked moving pointing at its moving '
            'version', (tester) async {
          await attachSticker(
            tester,
            balloonDog.copyWith(
              animation: const StickerAnimation(width: 512, height: 512),
            ),
          );

          await tapSend(tester);

          verify(
            () => mockBloc.add(
              any(
                that: isA<ConversationMessageSent>()
                    .having(
                      (event) => event.content,
                      'content',
                      ':balloon_dog:',
                    )
                    .having(
                      (event) => event.additionalTags,
                      'additionalTags',
                      equals([
                        [
                          'emoji',
                          'balloon_dog',
                          '${DmSticker.animatedPublicUrlBase}balloon_dog.webp',
                        ],
                      ]),
                    ),
              ),
            ),
          ).called(1);
        });

        testWidgets('dates the text sent with it a second after it', (
          tester,
        ) async {
          await attachSticker(tester, balloonDog);
          await tester.enterText(composerField(), 'Look at this');
          await tester.pumpAndSettle();

          await tapSend(tester);

          final sent = verify(
            () => mockBloc.add(
              captureAny(that: isA<ConversationMessageSent>()),
            ),
          ).captured.cast<ConversationMessageSent>();
          expect(
            sent.map((event) => event.content),
            equals([':balloon_dog:', 'Look at this']),
          );
          expect(sent.first.createdAt, isNotNull);
          expect(sent.last.createdAt, equals(sent.first.createdAt! + 1));
        });

        for (final isGroup in [false, true]) {
          testWidgets(
            'only group sends flag incomplete history for a sticker and text '
            '(group: $isGroup)',
            (tester) async {
              const secondMember =
                  'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
              if (isGroup) stubNobodyHiddenFromDms();
              await attachSticker(
                tester,
                balloonDog,
                counterparties: [otherPubkey, if (isGroup) secondMember],
                restoreStatus: const DmRestoreStatusState(isRestoring: true),
              );
              await tester.enterText(composerField(), 'Look at this');
              await tester.pumpAndSettle();

              await tapSend(tester);

              final sent = verify(
                () => mockBloc.add(
                  captureAny(that: isA<ConversationMessageSent>()),
                ),
              ).captured.cast<ConversationMessageSent>();
              expect(sent.map((event) => event.content), [
                ':balloon_dog:',
                'Look at this',
              ]);
              expect(
                sent.map((event) => event.historyMayBeIncomplete),
                [isGroup, isGroup],
              );
            },
          );
        }

        testWidgets('leaves text sent alone undated', (tester) async {
          await attachSticker(tester, null);
          await tester.enterText(composerField(), 'Just words');
          await tester.pumpAndSettle();

          await tapSend(tester);

          final sent = verify(
            () => mockBloc.add(
              captureAny(that: isA<ConversationMessageSent>()),
            ),
          ).captured.cast<ConversationMessageSent>();
          expect(sent.single.createdAt, isNull);
        });

        testWidgets('puts nothing in the field when the sheet is dismissed', (
          tester,
        ) async {
          await attachSticker(tester, null);

          expect(
            find.bySemanticsLabel(RegExp(RegExp.escape(l10n.dmSticker))),
            findsNothing,
          );
        });
      });

      group('recording with the camera', () {
        Future<void> attachRecording(
          WidgetTester tester,
          List<DivineVideoClip>? recorded,
        ) async {
          await tester.pumpWidget(
            buildSubject(
              sharedPreferences: preferences,
              state: const ConversationState(
                status: ConversationStatus.loaded,
              ),
              extraOverrides: [
                dmClipRecorderProvider.overrideWithValue(
                  (_, _) async => recorded,
                ),
              ],
            ),
          );
          await tester.pump();

          await openActions(tester);
          await tapAction(tester, 'dm_composer_record_button');
        }

        testWidgets('sends the recorded takes as clips, with the recipient, '
            'on send', (tester) async {
          final takes = [libraryClip('take-a')];

          await attachRecording(tester, takes);
          await tapSend(tester);

          verify(
            () => mockBloc.add(
              any(
                that: isA<ConversationClipsSendRequested>()
                    .having(
                      (event) => event.recipientPubkeys,
                      'recipientPubkeys',
                      [otherPubkey],
                    )
                    .having((event) => event.clips, 'clips', equals(takes)),
              ),
            ),
          ).called(1);
        });

        testWidgets('puts nothing in the field when the camera is closed', (
          tester,
        ) async {
          await attachRecording(tester, null);

          expect(find.bySemanticsLabel(l10n.dmClipBadge), findsNothing);
        });
      });

      testWidgets('a pending entry renders as a $PendingVideoBubble at the '
          'bottom of the thread', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: 'c' * 64,
                  conversationId: 'conversation-1',
                  senderPubkey: currentPubkey,
                  content: 'typed during the upload',
                  createdAt: now.millisecondsSinceEpoch ~/ 1000,
                  giftWrapId: 'd' * 64,
                ),
              ],
              pendingVideoSends: [pendingVideo()],
            ),
          ),
        );
        await tester.pump();

        expect(
          find.byKey(const ValueKey('pending-video-video-1')),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('42%')),
          findsOneWidget,
        );
        expect(
          tester.getTopLeft(find.byType(PendingVideoBubble)).dy,
          greaterThan(
            tester.getBottomLeft(find.text('typed during the upload')).dy,
          ),
        );
      });

      testWidgets('a video that waits on the sender stays above what is '
          'written after it stopped', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: [
                DmMessage(
                  id: 'c' * 64,
                  conversationId: 'conversation-1',
                  senderPubkey: currentPubkey,
                  content: 'written after it failed',
                  createdAt: now.millisecondsSinceEpoch ~/ 1000 + 60,
                  giftWrapId: 'd' * 64,
                ),
              ],
              pendingVideoSends: [
                pendingVideo(
                  phase: OutgoingVideoDmPhase.failed,
                  failure: OutgoingVideoDmFailure.clipNotVerified,
                  stalledAt: now,
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          tester.getBottomLeft(find.byType(PendingVideoBubble)).dy,
          lessThan(
            tester.getTopLeft(find.text('written after it failed')).dy,
          ),
        );
      });

      testWidgets('the clips of one batch read top to bottom in pick order', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              // One batch: both share a request time.
              pendingVideoSends: [
                pendingVideo(id: 'clip-first'),
                pendingVideo(id: 'clip-second'),
              ],
            ),
          ),
        );
        await tester.pump();

        expect(
          tester
              .getTopLeft(
                find.byKey(const ValueKey('pending-video-clip-first')),
              )
              .dy,
          lessThan(
            tester
                .getTopLeft(
                  find.byKey(const ValueKey('pending-video-clip-second')),
                )
                .dy,
          ),
        );
      });

      testWidgets('a pending entry renders in a thread with no messages yet', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingVideoSends: [pendingVideo()],
            ),
          ),
        );
        await tester.pump();

        expect(find.byType(PendingVideoBubble), findsOneWidget);
        expect(find.byType(EmptyConversation), findsNothing);
      });

      testWidgets('tapping Retry and Remove dispatches the matching events', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingVideoSends: [
                pendingVideo(
                  phase: OutgoingVideoDmPhase.failed,
                  failure: OutgoingVideoDmFailure.failed,
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();
        verify(
          () => mockBloc.add(const ConversationVideoSendRetried('video-1')),
        ).called(1);

        await tester.tap(find.text(l10n.dmPendingVideoRemove));
        await tester.pumpAndSettle();
        verify(
          () => mockBloc.add(const ConversationVideoSendRemoved('video-1')),
        ).called(1);
      });

      testWidgets('tapping Send anyway on an unverified clip dispatches '
          '$ConversationClipSentAnyway', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingVideoSends: [
                pendingVideo(
                  phase: OutgoingVideoDmPhase.failed,
                  failure: OutgoingVideoDmFailure.clipNotVerified,
                ),
              ],
            ),
          ),
        );
        await tester.pump();

        await tester.tap(find.text(l10n.dmClipSendAnyway));
        await tester.pump();

        verify(
          () => mockBloc.add(const ConversationClipSentAnyway('video-1')),
        ).called(1);
      });

      testWidgets('the gallery stays open while a video is sending', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            sharedPreferences: preferences,
            state: ConversationState(
              status: ConversationStatus.loaded,
              pendingVideoSends: [pendingVideo()],
            ),
            videoPicker: _FakeImagePicker(pickedVideo()),
          ),
        );
        await tester.pump();

        await attachGalleryVideo(tester);
        await tapSend(tester);
        await attachGalleryVideo(tester);
        await tapSend(tester);

        verify(
          () => mockBloc.add(any(that: isA<ConversationVideoSendRequested>())),
        ).called(2);
      });
    });

    // #5418 — the reaction pill + who-reacted sheet must hide reactions from
    // blocked/muted accounts. ConversationView builds the effective set
    // (shouldFilterFromFeeds semantics) from the blocklist and threads it into
    // every ReactionsRow, reactively via blocklistVersionProvider.
    group('blocked reaction filtering (#5418)', () {
      const blockedReactor =
          '1111111111111111111111111111111111111111111111111111111111111111';
      const mutedReactor =
          '2222222222222222222222222222222222222222222222222222222222222222';
      const visibleReactor =
          '3333333333333333333333333333333333333333333333333333333333333333';
      const reactionMessageId =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const reactionConversationId =
          'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';

      DmMessage reactedMessage() => DmMessage(
        id: reactionMessageId,
        conversationId: reactionConversationId,
        senderPubkey: otherPubkey,
        content: 'Hello there!',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
      );

      DmReaction reaction({
        required String id,
        required String reactor,
        required String emoji,
        int createdAt = 1_700_000_000,
      }) => DmReaction(
        id: id,
        conversationId: reactionConversationId,
        targetMessageId: reactionMessageId,
        targetMessageAuthor: otherPubkey,
        reactorPubkey: reactor,
        emoji: emoji,
        createdAt: createdAt,
        ownerPubkey: currentPubkey,
        publishStatus: DmReactionPublishStatus.received,
      );

      void primeReactions(List<DmReaction> reactions) {
        final state = ConversationReactionsState(
          status: ConversationReactionsStatus.loaded,
          reactionsByMessageId: {reactionMessageId: reactions},
        );
        whenListen(
          mockReactionsCubit,
          Stream<ConversationReactionsState>.value(state),
          initialState: state,
        );
      }

      // The flat DM-hide set the view reads from the repository
      // (`dmHiddenPubkeys`) — the viewer's own blocks and mutes only. A
      // third party's list must not reach a DM surface (#7345).
      Set<String> hiddenReactors({
        Set<String> blocked = const {},
        Set<String> muted = const {},
      }) => {...blocked, ...muted};

      Widget loadedWithReactedMessage() => buildSubject(
        state: ConversationState(
          status: ConversationStatus.loaded,
          messages: [reactedMessage()],
        ),
      );

      testWidgets('hides reactions from blocked and muted reactors in the '
          'pill', (tester) async {
        primeReactions([
          reaction(id: 'r-own', reactor: currentPubkey, emoji: '🔥'),
          reaction(
            id: 'r-vis',
            reactor: visibleReactor,
            emoji: '🎉',
            createdAt: 1_700_000_001,
          ),
          reaction(
            id: 'r-blk',
            reactor: blockedReactor,
            emoji: '😂',
            createdAt: 1_700_000_002,
          ),
          reaction(
            id: 'r-mut',
            reactor: mutedReactor,
            emoji: '👍',
            createdAt: 1_700_000_003,
          ),
        ]);
        when(() => mockBlocklist.dmHiddenPubkeys).thenReturn(
          hiddenReactors(blocked: {blockedReactor}, muted: {mutedReactor}),
        );

        await tester.pumpWidget(loadedWithReactedMessage());
        await tester.pump();

        // Owner + unblocked reactor remain; blocked and muted are gone.
        expect(find.text('🔥'), findsOneWidget);
        expect(find.text('🎉'), findsOneWidget);
        expect(find.text('😂'), findsNothing);
        expect(find.text('👍'), findsNothing);
      });

      testWidgets('renders no pill when every reactor is blocked', (
        tester,
      ) async {
        primeReactions([
          reaction(id: 'r-blk', reactor: blockedReactor, emoji: '😂'),
        ]);
        when(
          () => mockBlocklist.dmHiddenPubkeys,
        ).thenReturn(hiddenReactors(blocked: {blockedReactor}));

        await tester.pumpWidget(loadedWithReactedMessage());
        await tester.pump();

        // The bubble still renders; only its fully-blocked pill collapses.
        expect(find.byType(MessageBubble), findsOneWidget);
        expect(find.text('😂'), findsNothing);
      });

      testWidgets('excludes a blocked reactor from the who-reacted sheet', (
        tester,
      ) async {
        primeReactions([
          reaction(id: 'r-own', reactor: currentPubkey, emoji: '🔥'),
          reaction(
            id: 'r-blk',
            reactor: blockedReactor,
            emoji: '😂',
            createdAt: 1_700_000_002,
          ),
        ]);
        when(
          () => mockBlocklist.dmHiddenPubkeys,
        ).thenReturn(hiddenReactors(blocked: {blockedReactor}));

        await tester.pumpWidget(loadedWithReactedMessage());
        await tester.pump();

        await tester.tap(find.text('🔥'));
        // Avoid pumpAndSettle: the view's async profile providers can schedule
        // continuous micro-tasks. Pump the bottom-sheet enter animation.
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.text(l10n.dmReactionsSheetTitle), findsOneWidget);
        // The owner's reaction now renders twice — the pill glyph plus the
        // sheet's reactor row — proving the sheet lists reactions; the blocked
        // reactor's emoji appears in neither, proving the sheet itself filters
        // it out rather than the absence just reflecting the collapsed pill.
        expect(find.text('🔥'), findsNWidgets(2));
        expect(find.text('😂'), findsNothing);
      });

      testWidgets('refilters live when the blocklist changes mid-thread', (
        tester,
      ) async {
        var hidden = <String>{};
        when(() => mockBlocklist.dmHiddenPubkeys).thenAnswer((_) => hidden);
        primeReactions([
          reaction(id: 'r-own', reactor: currentPubkey, emoji: '🔥'),
          reaction(
            id: 'r-blk',
            reactor: blockedReactor,
            emoji: '😂',
            createdAt: 1_700_000_002,
          ),
        ]);

        await tester.pumpWidget(loadedWithReactedMessage());
        await tester.pump();

        // Nobody blocked yet: both reactions show.
        expect(find.text('🔥'), findsOneWidget);
        expect(find.text('😂'), findsOneWidget);

        // Block the reactor elsewhere → the version bump rebuilds the view.
        hidden = hiddenReactors(blocked: {blockedReactor});
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ConversationView)),
        );
        container.read(blocklistVersionProvider.notifier).increment();
        await tester.pump();

        expect(find.text('🔥'), findsOneWidget);
        expect(find.text('😂'), findsNothing);
      });
    });

    group('video DM previews', () {
      late _MockDmVideoStore store;
      late DmVideoPreviewMemory memory;

      DmMessage videoFrom(String sender, {String id = 'video'}) => DmMessage(
        id: id.padRight(64, '0'),
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: sender,
        content: 'https://media.example/encrypted',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        giftWrapId:
            'aaaaaaaabbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccdddddddd',
        messageKind: 15,
        fileMetadata: DmFileMetadata(
          fileType: 'video/mp4',
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: '00' * 32,
          decryptionNonce: '00' * 12,
          fileHash: 'ab' * 32,
        ),
      );

      DmMessage textFrom(String sender) => DmMessage(
        id: 'text'.padRight(64, '0'),
        conversationId:
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        senderPubkey: sender,
        content: 'Posting here',
        createdAt: now.millisecondsSinceEpoch ~/ 1000 - 60,
        giftWrapId:
            'bbbbbbbbccccccccddddddddaaaaaaaabbbbbbbbccccccccddddddddaaaaaaaa',
      );

      setUpAll(() => registerFallbackValue(videoFrom(otherPubkey)));

      setUp(() {
        memory = DmVideoPreviewMemory();
        store = _MockDmVideoStore();
        when(() => store.kept).thenAnswer((_) => const Stream.empty());
        when(
          () => store.previewFor(
            any(),
            stillWanted: any(named: 'stillWanted'),
          ),
        ).thenAnswer((_) async => null);
      });

      tearDown(() => memory.dispose());

      Future<DmVideoBlurPreferenceService> blurringOn() async {
        SharedPreferences.setMockInitialValues({
          DmVideoBlurPreferenceService.storageKey(currentPubkey): true,
        });
        final blur = DmVideoBlurPreferenceService(
          await SharedPreferences.getInstance(),
          account: currentPubkey,
        );
        addTearDown(blur.dispose);
        return blur;
      }

      Future<void> pumpThread(
        WidgetTester tester,
        List<DmMessage> messages, {
        required Map<String, FollowRelationship> follows,
        List<String>? members,
        DmVideoBlurPreferenceService? blur,
      }) async {
        await tester.pumpWidget(
          buildSubject(
            state: ConversationState(
              status: ConversationStatus.loaded,
              messages: messages,
            ),
            counterparties: members,
            extraOverrides: [
              dmVideoStoreProvider.overrideWithValue(store),
              dmVideoBlurPreferenceServiceProvider.overrideWithValue(blur),
              dmVideoPreviewMemoryProvider.overrideWithValue(memory),
              for (final MapEntry(key: pubkey, value: relationship)
                  in follows.entries)
                followRelationshipProvider(
                  pubkey,
                ).overrideWith((ref) => Stream.value(relationship)),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
      }

      void expectLoaded(DmMessage video) => verify(
        () => store.previewFor(
          video,
          stillWanted: any(named: 'stillWanted'),
        ),
      ).called(1);

      void expectHeldBack(DmMessage video) => verifyNever(
        () => store.previewFor(
          video,
          stillWanted: any(named: 'stillWanted'),
        ),
      );

      group('1:1', () {
        testWidgets('loads a video from someone the user follows', (
          tester,
        ) async {
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video],
            follows: {otherPubkey: FollowRelationship.youFollow},
          );

          expectLoaded(video);
          expect(find.text(l10n.dmVideoCardTapToLoad), findsNothing);
        });

        testWidgets(
          "blurs a followed sender's video, which still loads, when the user "
          'chose to',
          (tester) async {
            final video = videoFrom(otherPubkey);
            await pumpThread(
              tester,
              [video],
              follows: {otherPubkey: FollowRelationship.youFollow},
              blur: await blurringOn(),
            );

            expectLoaded(video);
            expect(find.text(l10n.dmVideoCardTapToWatch), findsOneWidget);
          },
        );

        testWidgets("never blurs the user's own video", (tester) async {
          final video = videoFrom(currentPubkey);
          await pumpThread(
            tester,
            [video],
            follows: {
              otherPubkey: FollowRelationship.none,
              currentPubkey: FollowRelationship.none,
            },
            blur: await blurringOn(),
          );

          expectLoaded(video);
          expect(find.text(l10n.dmVideoCardTapToWatch), findsNothing);
        });

        testWidgets('loads a video from a mutual follow', (tester) async {
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video],
            follows: {otherPubkey: FollowRelationship.mutual},
          );

          expectLoaded(video);
        });

        testWidgets('loads a video in a chat the user posted in, from someone '
            'they do not follow', (tester) async {
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            follows: {otherPubkey: FollowRelationship.none},
          );

          expectLoaded(video);
        });

        testWidgets('holds back a request from someone the user does not '
            'follow, and asks for a tap', (tester) async {
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video],
            follows: {otherPubkey: FollowRelationship.followsYou},
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardTapToLoad), findsOneWidget);
        });

        testWidgets('holds back a video from someone else filed into a chat '
            'the user posted in, whom they do not follow', (tester) async {
          const strangerPubkey =
              '5566778855667788556677885566778855667788556677885566778855667788';
          final video = videoFrom(strangerPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            follows: {
              otherPubkey: FollowRelationship.none,
              strangerPubkey: FollowRelationship.none,
            },
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardTapToLoad), findsOneWidget);
        });

        testWidgets("holds back a blocked sender's video, though the user "
            'follows them and posted there', (tester) async {
          when(
            () => mockBlocklist.dmHiddenPubkeys,
          ).thenReturn(const {otherPubkey});
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            follows: {otherPubkey: FollowRelationship.mutual},
          );

          expectHeldBack(video);
          expect(
            find.text(l10n.dmVideoCardHiddenSenderBlocked),
            findsOneWidget,
          );
        });

        testWidgets("opens a blocked sender's video on tap", (tester) async {
          when(
            () => mockBlocklist.dmHiddenPubkeys,
          ).thenReturn(const {otherPubkey});
          when(() => mockBlocklist.isBlocked(otherPubkey)).thenReturn(true);
          // The play page stays loading; that it opened is the point.
          when(
            () => store.videoFor(any()),
          ).thenAnswer((_) => Completer<File>().future);
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video],
            follows: {otherPubkey: FollowRelationship.mutual},
          );

          await tester.tap(find.byType(EncryptedVideoCard));
          await tester.pump();
          await tester.pump();

          expect(find.byType(DmVideoPlayPage), findsOneWidget);
          verify(() => store.videoFor(video)).called(1);
        });

        testWidgets('a mixed-case mute entry does not override a block hint', (
          tester,
        ) async {
          final sender = 'ab' * 32;
          when(() => mockBlocklist.dmHiddenPubkeys).thenReturn({
            sender,
            sender.toUpperCase(),
          });
          when(() => mockBlocklist.isBlocked(sender)).thenReturn(true);
          when(
            () => mockBlocklist.isBlocked(sender.toUpperCase()),
          ).thenReturn(false);
          final video = videoFrom(sender);
          await pumpThread(
            tester,
            [video],
            follows: {sender: FollowRelationship.none},
            members: [sender],
          );

          expectHeldBack(video);
          expect(
            find.text(l10n.dmVideoCardHiddenSenderBlocked),
            findsOneWidget,
          );
          expect(find.text(l10n.dmVideoCardHiddenSenderMuted), findsNothing);
        });

        testWidgets("holds back a muted sender's video, though the user "
            'follows them and posted there', (tester) async {
          when(
            () => mockBlocklist.dmHiddenPubkeys,
          ).thenReturn(const {otherPubkey});
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            follows: {otherPubkey: FollowRelationship.mutual},
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardHiddenSenderMuted), findsOneWidget);
        });
      });

      group('from a key a seal spells in uppercase', () {
        // Hex letters, so the uppercase spelling differs from the stored one.
        const lettered =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

        testWidgets("holds back a blocked sender's video, in a 1:1 the user "
            'posted in', (tester) async {
          when(() => mockBlocklist.dmHiddenPubkeys)
              .thenReturn(const {lettered});
          when(() => mockBlocklist.isBlocked(lettered)).thenReturn(true);
          final video = videoFrom(lettered.toUpperCase());
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            members: const [lettered],
            follows: const {},
          );

          expectHeldBack(video);
          expect(
            find.text(l10n.dmVideoCardHiddenSenderBlocked),
            findsOneWidget,
          );
        });

        testWidgets("holds back a muted sender's video, in a 1:1 the user "
            'posted in', (tester) async {
          when(() => mockBlocklist.dmHiddenPubkeys)
              .thenReturn(const {lettered});
          final video = videoFrom(lettered.toUpperCase());
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            members: const [lettered],
            follows: const {},
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardHiddenSenderMuted), findsOneWidget);
        });

        testWidgets('holds back the video of a sender a block list spells in '
            'uppercase', (tester) async {
          final listed = lettered.toUpperCase();
          when(() => mockBlocklist.dmHiddenPubkeys).thenReturn({listed});
          when(() => mockBlocklist.isBlocked(listed)).thenReturn(true);
          final video = videoFrom(lettered);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            members: const [lettered],
            follows: const {},
          );

          expectHeldBack(video);
          expect(
            find.text(l10n.dmVideoCardHiddenSenderBlocked),
            findsOneWidget,
          );
        });

        testWidgets('loads a video from someone the user follows', (
          tester,
        ) async {
          final video = videoFrom(lettered.toUpperCase());
          await pumpThread(
            tester,
            [video],
            members: const [lettered],
            follows: {
              lettered: FollowRelationship.youFollow,
              lettered.toUpperCase(): FollowRelationship.none,
            },
          );

          expectLoaded(video);
        });
      });

      testWidgets(
        'holds back a video in a thread whose members did not load, though '
        'the user posted there',
        (tester) async {
          final video = videoFrom(otherPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            members: const [],
            follows: {otherPubkey: FollowRelationship.none},
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardTapToLoad), findsOneWidget);
        },
      );

      group('group', () {
        const memberPubkey =
            '5566778855667788556677885566778855667788556677885566778855667788';
        const members = [otherPubkey, memberPubkey];

        testWidgets('holds back a member the user does not follow, though '
            'the user posted there', (tester) async {
          final video = videoFrom(memberPubkey);
          await pumpThread(
            tester,
            [video, textFrom(currentPubkey)],
            members: members,
            follows: {
              otherPubkey: FollowRelationship.none,
              memberPubkey: FollowRelationship.none,
            },
          );

          expectHeldBack(video);
          expect(find.text(l10n.dmVideoCardTapToLoad), findsOneWidget);
        });

        testWidgets('loads a member the user follows', (tester) async {
          final video = videoFrom(memberPubkey);
          await pumpThread(
            tester,
            [video],
            members: members,
            follows: {
              otherPubkey: FollowRelationship.none,
              memberPubkey: FollowRelationship.youFollow,
            },
          );

          expectLoaded(video);
        });

        testWidgets("loads the user's own video", (tester) async {
          final video = videoFrom(currentPubkey);
          await pumpThread(
            tester,
            [video],
            members: members,
            follows: {
              otherPubkey: FollowRelationship.none,
              memberPubkey: FollowRelationship.none,
              // Trusted for being the user's, not for any relationship.
              currentPubkey: FollowRelationship.none,
            },
          );

          expectLoaded(video);
        });
      });
    });

    group('typing signals from the composer', () {
      final thirdPubkey = testPubkeyFromSeed(51);
      final composerField = find.descendant(
        of: find.byType(MessageInputBar),
        matching: find.byType(TextField),
      );

      // A group draws the member avatars, which ask the blocklist.
      setUp(stubNobodyHiddenFromDms);

      Matcher composerTyped() => isA<ConversationComposerTyped>().having(
        (event) => event.recipientPubkeys,
        'recipientPubkeys',
        [otherPubkey],
      );

      void verifyComposerTyped(int times, {Matcher? matching}) => verify(
        () => mockBloc.add(
          any(that: matching ?? isA<ConversationComposerTyped>()),
        ),
      ).called(times);

      testWidgets('typing a character adds $ConversationComposerTyped once', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();

        await tester.enterText(composerField, 'h');
        await tester.pump();

        verifyComposerTyped(1, matching: composerTyped());
      });

      testWidgets('typing in a group chat adds nothing', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            counterparties: [otherPubkey, thirdPubkey],
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();

        await tester.enterText(composerField, 'h');
        await tester.pump();

        expect(tester.widget<TextField>(composerField).controller?.text, 'h');
        verifyNever(
          () => mockBloc.add(any(that: isA<ConversationComposerTyped>())),
        );
      });

      testWidgets('deleting text and a leading slash add nothing', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();

        await tester.enterText(composerField, 'hello');
        await tester.pump();
        await tester.enterText(composerField, 'hell');
        await tester.pump();
        await tester.enterText(composerField, '');
        await tester.pump();
        await tester.enterText(composerField, '/hel');
        await tester.pump();

        verifyComposerTyped(1);
      });

      testWidgets('sending clears the composer without adding anything', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
          ),
        );
        await tester.pump();
        // Focus shows the row of actions that holds Send.
        await tester.showKeyboard(composerField);
        await tester.pumpAndSettle();

        await tester.enterText(composerField, 'hello');
        await tester.pump();
        await tester.tap(find.bySemanticsIdentifier('dm_message_send_button'));
        await tester.pump();

        expect(tester.widget<TextField>(composerField).controller?.text, '');
        verifyComposerTyped(1);
        verify(
          () => mockBloc.add(any(that: isA<ConversationMessageSent>())),
        ).called(1);
      });

      testWidgets('putting a too-long message back adds nothing, but the next '
          'keystroke does', (
        tester,
      ) async {
        const draft = 'a message that is too long';
        final states = StreamController<ConversationState>();
        addTearDown(states.close);
        await tester.pumpWidget(
          buildSubject(
            state: const ConversationState(status: ConversationStatus.loaded),
            stateStream: states.stream,
          ),
        );
        await tester.pump();
        await tester.showKeyboard(composerField);
        await tester.pumpAndSettle();

        await tester.enterText(composerField, draft);
        await tester.pump();
        await tester.tap(find.bySemanticsIdentifier('dm_message_send_button'));
        await tester.pump();
        expect(tester.widget<TextField>(composerField).controller?.text, '');

        states.add(const ConversationState(sendStatus: SendStatus.tooLong));
        await tester.pump();

        expect(tester.widget<TextField>(composerField).controller?.text, draft);
        verifyComposerTyped(1);

        await tester.enterText(composerField, '$draft!');
        await tester.pump();

        // `verify` ignores calls an earlier `verify` already counted.
        verifyComposerTyped(1);
      });
    });

    // The typing slot above the composer (#11817): built only for a 1:1 that
    // is not a note to yourself, while typing is shared and the account is
    // not DM-restricted.
    group('typing indicator', () {
      final owner = testPubkeyFromSeed(41);
      final peer = testPubkeyFromSeed(42);
      final secondPeer = testPubkeyFromSeed(43);

      late _MockDmRepository dmRepository;
      late StreamController<int?> signals;

      setUp(() {
        mockAuthService = _MockAuthService(owner);
        when(
          () => mockAuthService.authenticationSource,
        ).thenReturn(AuthenticationSource.importedKeys);
        dmRepository = _MockDmRepository();
        // Broadcast: a rebuilt bloc listens again.
        signals = StreamController<int?>.broadcast();
        when(
          () => dmRepository.watchTypingSignals(
            peerPubkey: any(named: 'peerPubkey'),
          ),
        ).thenAnswer((_) => signals.stream);
        when(
          () => dmRepository.watchMessages(any()),
        ).thenAnswer((_) => Stream.value(const <DmMessage>[]));
      });

      // A group draws the member avatars, which ask the blocklist.
      setUp(stubNobodyHiddenFromDms);

      Widget buildTypingSubject({
        List<String>? counterparties,
        bool sharesTyping = true,
        bool restricted = false,
      }) {
        final peers = counterparties ?? [peer];
        return buildSubject(
          counterparty: peers.first,
          counterparties: peers,
          state: const ConversationState(status: ConversationStatus.loaded),
          extraOverrides: [
            dmRepositoryProvider.overrideWithValue(dmRepository),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.identityKnown(pubkey: owner),
              ),
            ),
            dmShareTypingProvider.overrideWith(
              () => _ShareTypingFlag(sharesTyping),
            ),
            _restrictedFlag.overrideWith(() => _Flag(restricted)),
            isDmRestrictedProvider.overrideWith(
              (ref) => ref.watch(_restrictedFlag),
            ),
          ],
        );
      }

      ProviderContainer containerOf(WidgetTester tester) =>
          ProviderScope.containerOf(
            tester.element(find.byType(ConversationView)),
          );

      final typingProvider = find.byType(
        BlocProvider<ConversationTypingBloc>,
      );

      void verifySignalsRead(int times) => verify(
        () => dmRepository.watchTypingSignals(peerPubkey: peer),
      ).called(times);

      void verifySignalsNeverRead() => verifyNever(
        () => dmRepository.watchTypingSignals(
          peerPubkey: any(named: 'peerPubkey'),
        ),
      );

      // The first pump delivers the signal through the bloc, which schedules
      // the frame the second pump draws.
      Future<void> deliverSignal(WidgetTester tester) async {
        signals.add(1700000000);
        await tester.pump();
        await tester.pump();
      }

      Future<void> pumpOneToOne(WidgetTester tester) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(buildTypingSubject());
        await tester.pump();
      }

      testWidgets('shows while the peer of a one-to-one is typing, for the '
          'indicator duration', (tester) async {
        await tester.pumpWidget(buildTypingSubject());
        await tester.pump();
        expect(find.text(l10n.dmConversationTyping), findsNothing);

        await deliverSignal(tester);
        expect(find.text(l10n.dmConversationTyping), findsOneWidget);

        await tester.pump(dmTypingIndicatorDuration);
        expect(find.text(l10n.dmConversationTyping), findsNothing);
        verifySignalsRead(1);
      });

      testWidgets(
        'releases the typing read while another page covers the chat',
        (
          tester,
        ) async {
          await pumpOneToOne(tester);
          expect(signals.hasListener, isTrue);

          final navigator = Navigator.of(
            tester.element(find.byType(ConversationView)),
          );
          navigator.push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const Scaffold(body: Text('Other page')),
            ),
          );
          await tester.pumpAndSettle();
          expect(signals.hasListener, isFalse);

          navigator.pop();
          await tester.pumpAndSettle();
          expect(signals.hasListener, isTrue);
          verifySignalsRead(2);
        },
      );

      // Opening a sheet makes the chat non-current, and pulling down the
      // notification shade turns tickers off app-wide (as AppLifecycleHandler
      // does on mobile `inactive`). Neither covers the chat with an opaque
      // page, so the listener and "Typing…" stay uninterrupted.
      testWidgets(
        'keeps one uninterrupted listener and indicator across a sheet plus '
        'inactive notification shade',
        (tester) async {
          var appTickersEnabled = true;
          late StateSetter setOuterState;
          await tester.pumpWidget(
            StatefulBuilder(
              builder: (_, setState) {
                setOuterState = setState;
                return TickerMode(
                  enabled: appTickersEnabled,
                  child: buildTypingSubject(),
                );
              },
            ),
          );
          await tester.pump();
          await deliverSignal(tester);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);

          unawaited(
            VineBottomSheet.show<void>(
              context: tester.element(find.byType(ConversationView)),
              scrollable: false,
              body: const Text('Sheet body'),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Sheet body'), findsOneWidget);

          // Simulate mobile `inactive` (notification shade): outer TickerMode
          // flips off while the sheet is open.
          setOuterState(() => appTickersEnabled = false);
          await tester.pump();
          expect(typingProvider, findsOneWidget);
          expect(signals.hasListener, isTrue);

          // Resume from notification shade and dismiss sheet within 30 s.
          setOuterState(() => appTickersEnabled = true);
          await tester.pump();
          Navigator.of(tester.element(find.text('Sheet body'))).pop();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));

          expect(find.text('Sheet body'), findsNothing);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);
          verifySignalsRead(1);

          await tester.pump(dmTypingIndicatorDuration);
        },
      );

      testWidgets('recreates the typing bloc when the peer changes', (
        tester,
      ) async {
        var peers = [peer];
        late StateSetter setPeers;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dmRepositoryProvider.overrideWithValue(dmRepository),
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.identityKnown(pubkey: owner),
                ),
              ),
              dmShareTypingProvider.overrideWith(() => _ShareTypingFlag(true)),
              isDmRestrictedProvider.overrideWithValue(false),
              authServiceProvider.overrideWithValue(mockAuthService),
            ],
            child: MaterialApp(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: StatefulBuilder(
                  builder: (_, setState) {
                    setPeers = setState;
                    return DmTypingIndicatorSlot(
                      conversationId: 'conv-1',
                      participantPubkeys: peers,
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        verifySignalsRead(1);

        setPeers(() => peers = [secondPeer]);
        await tester.pump();
        verify(
          () => dmRepository.watchTypingSignals(peerPubkey: secondPeer),
        ).called(1);
      });

      // A repository rebuilt for the same account and chat leaves the slot
      // mounted, so only its place in the key moves the read across.
      testWidgets('recreates the typing bloc when the repository is replaced', (
        tester,
      ) async {
        final replacement = _MockDmRepository();
        final replacementSignals = StreamController<int?>.broadcast();
        addTearDown(replacementSignals.close);
        when(
          () => replacement.watchTypingSignals(
            peerPubkey: any(named: 'peerPubkey'),
          ),
        ).thenAnswer((_) => replacementSignals.stream);
        when(
          () => replacement.watchMessages(any()),
        ).thenAnswer((_) => Stream.value(const <DmMessage>[]));
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              dmRepositoryProvider.overrideWith(
                (ref) => ref.watch(_replacedRepositoryFlag)
                    ? replacement
                    : dmRepository,
              ),
              nostrSessionProvider.overrideWith(
                () => FixedNostrSession(
                  NostrSessionReadiness.identityKnown(pubkey: owner),
                ),
              ),
              dmShareTypingProvider.overrideWith(() => _ShareTypingFlag(true)),
              isDmRestrictedProvider.overrideWithValue(false),
              authServiceProvider.overrideWithValue(mockAuthService),
            ],
            child: MaterialApp(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: DmTypingIndicatorSlot(
                  conversationId: 'conv-1',
                  participantPubkeys: [peer],
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(signals.hasListener, isTrue);

        ProviderScope.containerOf(
          tester.element(find.byType(DmTypingIndicatorSlot)),
        ).read(_replacedRepositoryFlag.notifier).set(value: true);
        await tester.pump();

        expect(signals.hasListener, isFalse);
        expect(replacementSignals.hasListener, isTrue);
      });

      // A ticker mute alone, with the chat current, is not a covering page.
      // Leaving the foreground closes the read in the repository instead.
      testWidgets('keeps the typing read under a ticker mute alone', (
        tester,
      ) async {
        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(
          TickerMode(enabled: false, child: buildTypingSubject()),
        );
        await tester.pump();
        expect(typingProvider, findsOneWidget);
        expect(signals.hasListener, isTrue);
        verifySignalsRead(1);
      });

      // The dots repeat while "Typing…" shows, so these pump fixed frames
      // instead of settling, and drain the indicator's timer at the end.
      testWidgets(
        'keeps the typing read and the indicator under a bottom sheet',
        (tester) async {
          await pumpOneToOne(tester);
          await deliverSignal(tester);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);

          unawaited(
            VineBottomSheet.show<void>(
              context: tester.element(find.byType(ConversationView)),
              scrollable: false,
              body: const Text('Sheet body'),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Sheet body'), findsOneWidget);
          expect(signals.hasListener, isTrue);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);

          Navigator.of(tester.element(find.text('Sheet body'))).pop();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Sheet body'), findsNothing);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);
          verifySignalsRead(1);

          await tester.pump(dmTypingIndicatorDuration);
        },
      );

      testWidgets(
        'keeps the typing read and the indicator under a dialog',
        (tester) async {
          await pumpOneToOne(tester);
          await deliverSignal(tester);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);

          unawaited(
            showDialog<void>(
              context: tester.element(find.byType(ConversationView)),
              builder: (_) => const Center(child: Text('Dialog body')),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Dialog body'), findsOneWidget);
          expect(signals.hasListener, isTrue);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);

          Navigator.of(tester.element(find.text('Dialog body'))).pop();
          await tester.pump();
          await tester.pump(const Duration(seconds: 1));
          expect(find.text('Dialog body'), findsNothing);
          expect(find.text(l10n.dmConversationTyping), findsOneWidget);
          verifySignalsRead(1);

          await tester.pump(dmTypingIndicatorDuration);
        },
      );

      testWidgets('takes no space until the peer types', (tester) async {
        final slot = find.byType(DmTypingIndicatorSlot);
        await tester.pumpWidget(buildTypingSubject());
        await tester.pump();
        expect(typingProvider, findsOneWidget);
        expect(tester.getSize(slot).height, equals(0));

        await deliverSignal(tester);
        expect(tester.getSize(slot).height, greaterThan(0));
        await tester.pump(dmTypingIndicatorDuration);
      });

      testWidgets('is not built for a group', (tester) async {
        await tester.pumpWidget(
          buildTypingSubject(counterparties: [peer, secondPeer]),
        );
        await tester.pump();
        expect(typingProvider, findsNothing);
        verifySignalsNeverRead();

        await pumpOneToOne(tester);
        expect(typingProvider, findsOneWidget);
        verifySignalsRead(1);
      });

      testWidgets('is not built for a note to yourself', (tester) async {
        await tester.pumpWidget(buildTypingSubject(counterparties: [owner]));
        await tester.pump();
        expect(typingProvider, findsNothing);
        verifySignalsNeverRead();

        await pumpOneToOne(tester);
        expect(typingProvider, findsOneWidget);
        verifySignalsRead(1);
      });

      testWidgets('is not built while typing is not shared', (tester) async {
        await tester.pumpWidget(buildTypingSubject(sharesTyping: false));
        await tester.pump();
        expect(typingProvider, findsNothing);
        verifySignalsNeverRead();

        (containerOf(tester).read(
          dmShareTypingProvider.notifier,
        ) as _ShareTypingFlag).set(value: true);
        await tester.pump();
        expect(typingProvider, findsOneWidget);
        verifySignalsRead(1);
      });

      testWidgets('is not built for a DM-restricted account', (tester) async {
        await tester.pumpWidget(buildTypingSubject(restricted: true));
        await tester.pump();
        expect(typingProvider, findsNothing);
        verifySignalsNeverRead();

        containerOf(tester).read(_restrictedFlag.notifier).set(value: false);
        await tester.pump();
        expect(typingProvider, findsOneWidget);
        verifySignalsRead(1);
      });

      for (final (source, built) in [
        (AuthenticationSource.importedKeys, true),
        (AuthenticationSource.automatic, true),
        (AuthenticationSource.divineOAuth, true),
        (AuthenticationSource.amber, false),
        (AuthenticationSource.bunker, false),
        (AuthenticationSource.nip07, false),
      ]) {
        testWidgets('is ${built ? '' : 'not '}built for an account signed in '
            'with ${source.name}', (tester) async {
          when(() => mockAuthService.authenticationSource).thenReturn(source);

          await tester.pumpWidget(buildTypingSubject());
          await tester.pump();

          expect(typingProvider, built ? findsOneWidget : findsNothing);
          if (built) {
            verifySignalsRead(1);
          } else {
            verifySignalsNeverRead();
          }
        });
      }

      testWidgets('builds a new typing bloc when the preference flips', (
        tester,
      ) async {
        await tester.pumpWidget(buildTypingSubject());
        await tester.pump();
        ConversationTypingBloc currentBloc() => tester
            .element(find.byType(DmTypingIndicator))
            .read<ConversationTypingBloc>();
        final first = currentBloc();
        final preference = containerOf(
          tester,
        ).read(dmShareTypingProvider.notifier) as _ShareTypingFlag;

        preference.set(value: false);
        await tester.pump();
        expect(typingProvider, findsNothing);
        expect(first.isClosed, isTrue);

        preference.set(value: true);
        await tester.pump();
        expect(currentBloc(), isNot(same(first)));
        verifySignalsRead(2);
      });
    });
  });
}
