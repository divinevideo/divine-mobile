// ABOUTME: Widget tests for ConversationPage, verifying BLoC setup and
// ABOUTME: route constants. Ensures ConversationPage provides ConversationBloc
// ABOUTME: to ConversationView via BlocProvider.

import 'dart:async';
import 'dart:io';

import 'package:analytics/analytics.dart';
import 'package:db_client/db_client.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/conversation/conversation_bloc.dart';
import 'package:openvine/blocs/dm/minor_dm_approval.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/navigator_keys.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/conversation/conversation_view.dart';
import 'package:openvine/screens/inbox/conversation/widgets/widgets.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/dm_video_send_service.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;

import '../../../helpers/test_provider_overrides.dart';

class _MockDmRepository extends Mock implements DmRepository {}

class _MockAuthService extends Mock implements AuthService {}

class _MockDmVideoSendService extends Mock implements DmVideoSendService {}

/// Pushes [page] when tapped, so a test can leave and re-enter it.
class _ConversationOpener extends StatelessWidget {
  const _ConversationOpener({required this.page});

  final Widget page;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => page)),
    child: const SizedBox.expand(),
  );
}

/// The real service arms a 30s periodic timer in its constructor, which
/// would still be pending when the tree is torn down.
class _MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

/// A bottom-nav shell built like the app's, with the real messaging routes
/// beside it, so a thread opened with go() replaces the shell (#9602).
GoRouter _shellRouterWithThreads() => GoRouter(
  navigatorKey: NavigatorKeys.root,
  initialLocation: '/home',
  routes: [
    StatefulShellRoute.indexedStack(
      pageBuilder: (context, state, shell) =>
          NoTransitionPage<void>(key: state.pageKey, child: shell),
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(path: '/home', builder: (_, _) => const SizedBox.shrink()),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: InboxPage.path,
              builder: (_, _) => const Scaffold(body: Text('inbox')),
            ),
          ],
        ),
      ],
    ),
    ...messagingRoutes(),
  ],
);

void main() {
  const testPubkey =
      'aabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccddaabbccdd';
  const otherPubkey =
      '1122334455667788112233445566778811223344556677881122334455667788';
  const testConversationId =
      'ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00';

  group(ConversationPage, () {
    late _MockDmRepository mockDmRepository;
    late _MockAuthService mockAuthService;

    void stubSignInType() => when(
      () => mockAuthService.authenticationSource,
    ).thenReturn(AuthenticationSource.importedKeys);

    setUp(() {
      mockDmRepository = _MockDmRepository();
      mockAuthService = _MockAuthService();

      when(
        () => mockDmRepository.backfillHistoryIfNeeded(),
      ).thenAnswer((_) async {});
      when(
        () => mockDmRepository.markConversationAsRead(any()),
      ).thenAnswer((_) async => true);
      when(
        () => mockDmRepository.watchMessages(any()),
      ).thenAnswer((_) => Stream.value(const []));
      when(
        () => mockDmRepository.watchOutgoing(any()),
      ).thenAnswer((_) => Stream.value(const <OutgoingDm>[]));
      // Consumed by DmRestoreStatusCubit, which qualifies the empty state.
      when(() => mockDmRepository.isRecoveringHistory).thenReturn(false);
      when(() => mockDmRepository.hasAttemptedHistoryRecovery).thenReturn(true);
      when(
        () => mockDmRepository.hasCompletedHistoryRecoveryBefore,
      ).thenReturn(true);
      when(
        () => mockDmRepository.historyRecoveryStream,
      ).thenAnswer((_) => const Stream<bool>.empty());

      when(() => mockAuthService.currentPublicKeyHex).thenReturn(testPubkey);
      when(() => mockAuthService.isAuthenticated).thenReturn(true);
      when(() => mockAuthService.authState).thenReturn(AuthState.authenticated);
      when(
        () => mockAuthService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
    });

    test('has correct route constants', () {
      expect(ConversationPage.routeName, equals('conversation'));
      expect(ConversationPage.pathPattern, equals('/inbox/conversation/:id'));
      expect(
        ConversationPage.pathForId('abc'),
        equals('/inbox/conversation/abc'),
      );
    });

    group('allParticipantsApprovedForMinor (#176 route-guard predicate)', () {
      test('empty participant list fails closed, not vacuously approved', () {
        // `[].every(...)` is vacuously true; a protected minor must NOT be let
        // into a degenerate zero-counterparty thread. Must fail closed.
        expect(allParticipantsApprovedForMinor(const [], (_) => true), isFalse);
      });

      test('every counterparty approved -> allowed', () {
        expect(
          allParticipantsApprovedForMinor(const ['a', 'b'], (_) => true),
          isTrue,
        );
      });

      test('any non-approved counterparty -> blocked', () {
        expect(
          allParticipantsApprovedForMinor(const ['a', 'b'], (p) => p == 'a'),
          isFalse,
        );
      });
    });

    group('30 Days of Divine reports', () {
      const secondPeer =
          'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
      const queued = NIP17SendResult.failure(
        'Awaiting relay confirmation',
        retryablePending: true,
      );
      late List<QuestAppAction> reported;

      setUp(stubSignInType);

      setUp(() {
        reported = [];
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(
          () => mockDmRepository.watchRefiledFrom(any()),
        ).thenAnswer((_) => const Stream<Set<String>>.empty());
      });

      /// Sends the first message of a new group, leaves the page before the
      /// message is queued, then lets the queue accept it.
      Future<void> leaveDuringSend(
        WidgetTester tester, {
        required VoidCallback beforeAccepted,
      }) async {
        final accepted = Completer<List<NIP17SendResult>>();
        when(
          () => mockDmRepository.sendGroupMessage(
            backgroundDelivery: true,
            recipientPubkeys: any(named: 'recipientPubkeys'),
            content: any(named: 'content'),
          ),
        ).thenAnswer((_) => accepted.future);
        await tester.pumpWidget(
          testMaterialApp(
            home: const _ConversationOpener(
              page: ConversationPage(
                conversationId: testConversationId,
                participantPubkeys: [otherPubkey, secondPeer],
              ),
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              reportQuestActionProvider.overrideWithValue(reported.add),
              for (final peer in [otherPubkey, secondPeer])
                fetchUserProfileProvider(
                  peer,
                ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.tap(find.byType(_ConversationOpener));
        await tester.pumpAndSettle();
        tester
            .element(find.byType(ConversationView))
            .read<ConversationBloc>()
            .add(
              const ConversationMessageSent(
                recipientPubkeys: [otherPubkey, secondPeer],
                content: 'Hello',
              ),
            );
        await tester.pump();

        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.byType(ConversationView), findsNothing);
        expect(reported, isEmpty);

        beforeAccepted();
        accepted.complete(const [queued, queued]);
        await tester.pump();
      }

      testWidgets('credits a send that is queued after leaving the page', (
        tester,
      ) async {
        await leaveDuringSend(tester, beforeAccepted: () {});

        expect(
          reported,
          equals([QuestAppAction.messageSent, QuestAppAction.groupChatCreated]),
        );
      });

      testWidgets('credits nothing once another account is active', (
        tester,
      ) async {
        await leaveDuringSend(
          tester,
          beforeAccepted: () => when(
            () => mockAuthService.currentPublicKeyHex,
          ).thenReturn(otherPubkey),
        );

        verify(
          () => mockDmRepository.sendGroupMessage(
            backgroundDelivery: true,
            recipientPubkeys: const [otherPubkey, secondPeer],
            content: 'Hello',
          ),
        ).called(1);
        expect(reported, isEmpty);
      });
    });

    group('renders', () {
      setUp(stubSignInType);

      // Only these tests pump the page and build a ConversationBloc, which
      // holds its loading state while the repository owner is unknown
      // (#8187). Declared here rather than in the shared setUp so the
      // dependency sits beside the tests that have it.
      setUp(() {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(
          () => mockDmRepository.watchRefiledFrom(any()),
        ).thenAnswer((_) => const Stream<Set<String>>.empty());
      });

      testWidgets('renders $ConversationView', (tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [otherPubkey],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.pump();

        expect(find.byType(ConversationView), findsOneWidget);
      });

      testWidgets('reports the load time once the messages arrive', (
        tester,
      ) async {
        final messages = StreamController<List<DmMessage>>();
        addTearDown(messages.close);
        when(
          () => mockDmRepository.watchMessages(any()),
        ).thenAnswer((_) => messages.stream);
        final history = PageLoadHistory();
        final analytics = ScreenAnalyticsService(
          history: history,
          sink: const NoOpAnalyticsEventSink(),
        )..startScreenLoad(ConversationPage.routeName);
        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [otherPubkey],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              screenAnalyticsServiceProvider.overrideWithValue(analytics),
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.pump();
        expect(history.records, isEmpty);

        messages.add(const []);
        await tester.pump();
        await tester.pump();

        expect(history.records.single.dataLoadedMs, isNotNull);
      });

      testWidgets('a send keeps running and shows again after the page is '
          'popped and re-pushed', (tester) async {
        registerFallbackValue(File('/tmp/fallback.mp4'));
        registerFallbackValue((DmVideoSendPhase _) {});
        registerFallbackValue((double _) {});
        registerFallbackValue((int _) {});
        final l10n = lookupAppLocalizations(const Locale('en'));
        const uploaded = DmVideoUpload(
          fileUrl: 'https://media.example/clip',
          fileMetadata: DmFileMetadata(
            fileType: 'video/mp4',
            encryptionAlgorithm: 'aes-gcm',
            decryptionKey: 'key',
            decryptionNonce: 'nonce',
            fileHash: 'hash',
          ),
        );
        registerFallbackValue(uploaded);
        final sendService = _MockDmVideoSendService();
        final upload = Completer<DmVideoUpload>();
        void Function(DmVideoSendPhase)? onPhase;
        void Function(double)? onUploadProgress;
        when(
          () => sendService.uploadVideo(
            videoFile: any(named: 'videoFile'),
            mimeType: any(named: 'mimeType'),
            onPhase: any(named: 'onPhase'),
            onUploadProgress: any(named: 'onUploadProgress'),
            cancellation: any(named: 'cancellation'),
          ),
        ).thenAnswer((invocation) {
          onPhase =
              invocation.namedArguments[#onPhase]
                  as void Function(DmVideoSendPhase)?;
          onUploadProgress =
              invocation.namedArguments[#onUploadProgress]
                  as void Function(double)?;
          return upload.future;
        });
        when(
          () => sendService.publishVideo(
            recipientPubkey: any(named: 'recipientPubkey'),
            uploaded: any(named: 'uploaded'),
            extraTags: any(named: 'extraTags'),
            createdAt: any(named: 'createdAt'),
            onRumorCreatedAt: any(named: 'onRumorCreatedAt'),
            onPhase: any(named: 'onPhase'),
            cancellation: any(named: 'cancellation'),
          ),
        ).thenAnswer(
          (_) async => NIP17SendResult.success(
            rumorEventId: 'rumor-1',
            messageEventId: 'wrap-1',
            recipientPubkey: otherPubkey,
          ),
        );
        final outbox = VideoDmOutbox(
          sendService: () => sendService,
          readFrame: (_) async => null,
        );
        addTearDown(outbox.dispose);
        outbox.sendVideo(
          conversationId: testConversationId,
          recipientPubkeys: [otherPubkey],
          file: File('/tmp/clip.mp4'),
        );
        onPhase!(DmVideoSendPhase.uploading);
        onUploadProgress!(0.5);

        await tester.pumpWidget(
          testMaterialApp(
            home: const _ConversationOpener(
              page: ConversationPage(
                conversationId: testConversationId,
                participantPubkeys: [otherPubkey],
              ),
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              videoDmOutboxProvider.overrideWithValue(outbox),
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
          ),
        );

        await tester.tap(find.byType(_ConversationOpener));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('50%')),
          findsOneWidget,
        );

        tester.state<NavigatorState>(find.byType(Navigator).first).pop();
        await tester.pumpAndSettle();
        expect(find.byType(ConversationView), findsNothing);

        await tester.tap(find.byType(_ConversationOpener));
        await tester.pumpAndSettle();
        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('50%')),
          findsOneWidget,
        );

        upload.complete(uploaded);
        await tester.pumpAndSettle();
        // Sent while its row has not arrived: the bubble stays, without its
        // upload status.
        expect(
          find.bySemanticsLabel(l10n.dmPendingVideoSemantics('50%')),
          findsNothing,
        );
        expect(find.byType(PendingVideoBubble), findsOneWidget);
      });

      // Those three actions are for message requests. Opening a chat already
      // marks it read, and the inbox's long-press menu offers the other two.
      testWidgets('shows no Mark as read, Dismiss or Remove row in a chat', (
        tester,
      ) async {
        // Answered so a returning row fails on the labels below, not on an
        // unanswered mock call that turns the row into an error widget.
        when(
          () => mockDmRepository.isRemovalProtectedParticipants(any()),
        ).thenReturn(false);
        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [otherPubkey],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(ConversationView), findsOneWidget);
        expect(find.text(l10n.inboxThreadMarkRead), findsNothing);
        expect(find.text(l10n.inboxRequestDismiss), findsNothing);
        expect(find.text(l10n.inboxRemoveConfirmConfirm), findsNothing);
      });

      testWidgets('resolves the counterparty from the conversation row when '
          'the route carried no extra (deep link / browser refresh)', (
        tester,
      ) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(
          () => mockDmRepository.getConversation(testConversationId),
        ).thenAnswer(
          (_) async => DmConversation(
            id: testConversationId,
            participantPubkeys: const [testPubkey, otherPubkey],
            isGroup: false,
            createdAt: 1700000000,
          ),
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        // Without this the thread renders with no identity in its header and
        // an unaddressable send bar (#3335).
        final view = tester.widget<ConversationView>(
          find.byType(ConversationView),
        );
        expect(view.participantPubkeys, equals([otherPubkey]));
      });

      // #8677. `getConversation` can throw (a Drift read failure) or resolve
      // to `null` (no stored row yet) when the route carries no extra. Either
      // way `ConversationParticipantsCubit` falls back to an empty
      // participant list, and the resolver now fails that thread closed
      // instead of rendering a composer that addresses nobody.
      testWidgets('renders the unresolved notice and no composer when the '
          'conversation row read throws', (tester) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(
          () => mockDmRepository.getConversation(testConversationId),
        ).thenThrow(Exception('drift read failed'));

        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmUnresolvedThreadTitle), findsOneWidget);
      });

      testWidgets('renders the unresolved notice and no composer when the '
          'conversation row is missing', (tester) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(
          () => mockDmRepository.getConversation(testConversationId),
        ).thenAnswer((_) async => null);

        await tester.pumpWidget(
          testMaterialApp(
            home: const ConversationPage(
              conversationId: testConversationId,
              participantPubkeys: [],
            ),
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(false),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(MessageInputBar), findsNothing);
        expect(find.text(l10n.dmUnresolvedThreadTitle), findsOneWidget);
      });

      testWidgets('a DM-restricted user deep-linking without extras is '
          'bounced to the inbox and never reads the thread (#176)', (
        tester,
      ) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        final router = GoRouter(
          initialLocation: ConversationPage.pathForId(testConversationId),
          routes: [
            GoRoute(
              path: ConversationPage.pathPattern,
              builder: (_, _) => const ConversationPage(
                conversationId: testConversationId,
                participantPubkeys: [],
              ),
            ),
            GoRoute(
              path: InboxPage.path,
              builder: (_, _) => const Scaffold(body: Text('inbox')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          testProviderScope(
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(true),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(ConversationView), findsNothing);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals(InboxPage.path),
        );
        // Resolving counterparties is itself a read of conversation data the
        // restricted user may not access, so the gate precedes the fallback.
        verifyNever(() => mockDmRepository.getConversation(any()));
      });

      testWidgets('a DM-restricted user sent into a thread with go() from a '
          'tab lands on one inbox (#9602)', (tester) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        final router = _shellRouterWithThreads();
        addTearDown(router.dispose);
        await tester.pumpWidget(
          testProviderScope(
            mockAuthService: mockAuthService,
            additionalOverrides: [
              isDmRestrictedProvider.overrideWithValue(true),
              dmRepositoryProvider.overrideWithValue(mockDmRepository),
            ],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        expect(find.byType(StatefulNavigationShell), findsOneWidget);

        router.go(ConversationPage.pathForId(testConversationId));
        // The thread is denied in its first frame and bounces after it, while
        // it is still arriving over the leaving shell.
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(); // Build the inbox after the end-of-frame redirect.

        expect(tester.takeException(), isNull);
        expect(find.byType(StatefulNavigationShell), findsOneWidget);
        expect(find.text('inbox'), findsOneWidget);
        expect(find.byType(ConversationPage), findsNothing);
      });

      testWidgets('ejects an already-open thread when the DM restriction '
          'flips mid-session (#176)', (tester) async {
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        final restrictedFlag = StateProvider<bool>((ref) => false);
        final router = GoRouter(
          initialLocation: ConversationPage.pathForId(testConversationId),
          routes: [
            GoRoute(
              path: ConversationPage.pathPattern,
              builder: (_, _) => const ConversationPage(
                conversationId: testConversationId,
                participantPubkeys: [otherPubkey],
              ),
            ),
            GoRoute(
              path: InboxPage.path,
              builder: (_, _) => const Scaffold(body: Text('inbox')),
            ),
          ],
        );
        addTearDown(router.dispose);
        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(mockAuthService: mockAuthService),
            // testProviderScope adds this one on top of the standard set; a
            // hand-rolled container has to mirror it or the real
            // VideoEventService builds its own ConnectionStatusService.
            videoEventServiceProvider.overrideWithValue(
              createMockVideoEventService(),
            ),
            connectionStatusServiceProvider.overrideWithValue(
              _MockConnectionStatusService(),
            ),
            isDmRestrictedProvider.overrideWith(
              (ref) => ref.watch(restrictedFlag),
            ),
            dmRepositoryProvider.overrideWithValue(mockDmRepository),
            fetchUserProfileProvider(
              otherPubkey,
            ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(ConversationView), findsOneWidget);

        // The restriction resolves asynchronously and can land after the
        // thread is on screen; it must not survive the flip.
        container.read(restrictedFlag.notifier).state = true;
        // Discrete pumps rather than pumpAndSettle: the mounted DM machinery
        // arms a periodic timer that settling would leave pending at teardown.
        await tester.pump();
        await tester.pump();

        expect(find.byType(ConversationView), findsNothing);
        expect(
          router.routeInformationProvider.value.uri.toString(),
          equals(InboxPage.path),
        );
      });

      // Device evidence (2026-09-28): go_router 18.0.1 keys a declarative
      // page by the route PATTERN, not the matched id (`match.dart:231`
      // `pageKey: ValueKey<String>(newMatchedPath)` — the same mechanism
      // documented on `branchPage` in `router/routes/shell.dart`), so two
      // consecutive `go()`s to different conversation ids reuse this exact
      // element. `push`/`pushReplacement` get unique page keys, so only an
      // in-place `go()` reproduces this — modelled here with a
      // ValueListenableBuilder rebuilding the SAME ConversationPage element
      // with a new id, independent of go_router itself.
      testWidgets(
        'shows the new conversation, not the previous one, after an '
        'in-place id change reuses this element',
        (tester) async {
          when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
          const conversationIdB =
              'bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00bb00';
          const otherPubkeyB =
              '9988776655443322998877665544332299887766554433229988776655443322';
          const messageInA = DmMessage(
            id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
            conversationId: testConversationId,
            senderPubkey: otherPubkey,
            content: 'Message in thread A',
            createdAt: 1700000000,
            giftWrapId: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaab',
          );
          const messageInB = DmMessage(
            id: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
            conversationId: conversationIdB,
            senderPubkey: otherPubkeyB,
            content: 'Message in thread B',
            createdAt: 1700000001,
            giftWrapId: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbc',
          );

          when(
            () => mockDmRepository.getConversation(testConversationId),
          ).thenAnswer(
            (_) async => DmConversation(
              id: testConversationId,
              participantPubkeys: const [testPubkey, otherPubkey],
              isGroup: false,
              createdAt: 1700000000,
            ),
          );
          when(
            () => mockDmRepository.getConversation(conversationIdB),
          ).thenAnswer(
            (_) async => DmConversation(
              id: conversationIdB,
              participantPubkeys: const [testPubkey, otherPubkeyB],
              isGroup: false,
              createdAt: 1700000001,
            ),
          );
          when(
            () => mockDmRepository.watchMessages(testConversationId),
          ).thenAnswer((_) => Stream.value([messageInA]));
          when(
            () => mockDmRepository.watchMessages(conversationIdB),
          ).thenAnswer((_) => Stream.value([messageInB]));

          final conversationId = ValueNotifier<String>(testConversationId);
          addTearDown(conversationId.dispose);

          await tester.pumpWidget(
            testMaterialApp(
              // The SAME ConversationPage element is rebuilt with a new
              // conversationId, exactly like go_router reusing a
              // pattern-keyed page across two different matched ids.
              home: ValueListenableBuilder<String>(
                valueListenable: conversationId,
                builder: (context, id, _) => ConversationPage(
                  conversationId: id,
                  participantPubkeys: const [],
                ),
              ),
              mockAuthService: mockAuthService,
              additionalOverrides: [
                isDmRestrictedProvider.overrideWithValue(false),
                dmRepositoryProvider.overrideWithValue(mockDmRepository),
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
                fetchUserProfileProvider(
                  otherPubkeyB,
                ).overrideWith((ref) async => null),
              ],
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .widget<ConversationView>(find.byType(ConversationView))
                .participantPubkeys,
            equals([otherPubkey]),
          );
          expect(find.text('Message in thread A'), findsOneWidget);

          conversationId.value = conversationIdB;
          await tester.pump();
          await tester.pump();
          await tester.pump();

          expect(
            tester
                .widget<ConversationView>(find.byType(ConversationView))
                .participantPubkeys,
            equals([otherPubkeyB]),
            reason:
                "the reused element must resolve the NEW id's participants, "
                'not keep showing the previous conversation',
          );
          expect(find.text('Message in thread B'), findsOneWidget);
          expect(find.text('Message in thread A'), findsNothing);
          verify(
            () => mockDmRepository.getConversation(conversationIdB),
          ).called(1);
        },
      );
    });
    group('when the conversation on screen is taken apart', () {
      setUp(stubSignInType);

      const movedToId =
          '00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff';
      late StreamController<Set<String>> refiled;

      setUp(() {
        refiled = StreamController<Set<String>>.broadcast();
        when(() => mockDmRepository.userPubkey).thenReturn(testPubkey);
        when(() => mockDmRepository.watchRefiledFrom(any())).thenAnswer(
          (invocation) =>
              invocation.positionalArguments.single == testConversationId
              ? refiled.stream
              : const Stream<Set<String>>.empty(),
        );
      });

      tearDown(() => refiled.close());

      Future<GoRouter> pumpThread(WidgetTester tester) async {
        final router = GoRouter(
          initialLocation: ConversationPage.pathForId(testConversationId),
          routes: [
            GoRoute(
              path: ConversationPage.pathPattern,
              builder: (_, state) => ConversationPage(
                conversationId: state.pathParameters['id']!,
                participantPubkeys: const [otherPubkey],
              ),
            ),
            GoRoute(
              path: InboxPage.path,
              builder: (_, _) => const Scaffold(body: Text('inbox')),
            ),
            GoRoute(
              path: '/cover',
              builder: (_, _) => const Scaffold(body: Text('cover')),
            ),
          ],
        );
        addTearDown(router.dispose);
        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(mockAuthService: mockAuthService),
            videoEventServiceProvider.overrideWithValue(
              createMockVideoEventService(),
            ),
            connectionStatusServiceProvider.overrideWithValue(
              _MockConnectionStatusService(),
            ),
            dmRepositoryProvider.overrideWithValue(mockDmRepository),
            fetchUserProfileProvider(
              otherPubkey,
            ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.pump();
        return router;
      }

      // The router resolves a new location asynchronously, then animates.
      Future<void> settleRoute(WidgetTester tester) async {
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
      }

      String? conversationOnScreen(WidgetTester tester) => tester
          .widgetList<ConversationPage>(find.byType(ConversationPage))
          .map((page) => page.conversationId)
          .singleOrNull;

      testWidgets('opens the conversation its messages were moved to', (
        tester,
      ) async {
        await pumpThread(tester);
        expect(conversationOnScreen(tester), equals(testConversationId));

        refiled.add({movedToId});
        // Discrete pumps: the mounted DM machinery arms a periodic timer
        // that pumpAndSettle would leave pending at teardown.
        await tester.pump();
        await tester.pump();

        expect(conversationOnScreen(tester), equals(movedToId));
      });

      testWidgets('goes back to the inbox when they were moved to more than '
          'one conversation', (tester) async {
        await pumpThread(tester);

        refiled.add({movedToId, testPubkey});
        // The page leaves after the frame that saw the move, and the router
        // resolves the new location before the transition starts.
        await tester.pump();
        await tester.pump();
        // Long enough for the outgoing page to finish its route transition.
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(ConversationPage), findsNothing);
        expect(find.text('inbox'), findsOneWidget);
      });

      testWidgets('a thread opened with go() from a tab and moved to more '
          'than one conversation lands on one inbox (#9602)', (tester) async {
        final router = _shellRouterWithThreads();
        addTearDown(router.dispose);
        final container = ProviderContainer(
          overrides: [
            ...getStandardTestOverrides(mockAuthService: mockAuthService),
            videoEventServiceProvider.overrideWithValue(
              createMockVideoEventService(),
            ),
            connectionStatusServiceProvider.overrideWithValue(
              _MockConnectionStatusService(),
            ),
            dmRepositoryProvider.overrideWithValue(mockDmRepository),
            fetchUserProfileProvider(
              otherPubkey,
            ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        router.go(
          ConversationPage.pathForId(testConversationId),
          extra: const [otherPubkey],
        );
        // The router resolves the new location, then builds the thread; no
        // time passes, so it is still arriving over the leaving shell.
        await tester.pump();
        await tester.pump();
        expect(conversationOnScreen(tester), equals(testConversationId));
        refiled.add({movedToId, testPubkey});
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump(); // Build the inbox after the end-of-frame redirect.

        expect(tester.takeException(), isNull);
        expect(find.byType(StatefulNavigationShell), findsOneWidget);
        expect(find.text('inbox'), findsOneWidget);
        expect(find.byType(ConversationPage), findsNothing);
      });

      testWidgets('waits for a screen opened over it to close before '
          'following', (tester) async {
        final router = await pumpThread(tester);
        String topLocation() =>
            router.routerDelegate.currentConfiguration.last.matchedLocation;
        unawaited(router.push<void>('/cover'));
        await settleRoute(tester);
        expect(topLocation(), equals('/cover'));
        expect(find.text('cover'), findsOneWidget);

        refiled.add({movedToId});
        await settleRoute(tester);

        expect(topLocation(), equals('/cover'));
        expect(find.text('cover'), findsOneWidget);
        expect(
          router.routerDelegate.currentConfiguration.matches,
          hasLength(2),
        );

        router.pop();
        await settleRoute(tester);

        expect(find.text('cover'), findsNothing);
        expect(conversationOnScreen(tester), equals(movedToId));
        expect(
          topLocation(),
          equals(ConversationPage.pathForId(movedToId)),
        );
        expect(router.canPop(), isFalse);
      });
    });
  });
}
