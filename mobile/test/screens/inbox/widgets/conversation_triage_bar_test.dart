// ABOUTME: Per-person triage controls exercise real message storage.
// ABOUTME: Read/dismiss preserve messages and never accept the request.

import 'package:db_client/db_client.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/screens/inbox/widgets/conversation_triage_bar.dart';

import '../../../helpers/test_provider_overrides.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final owner = 'a' * 64;
  final peer = 'b' * 64;
  final id = 'c' * 64;
  late AppDatabase database;
  late DmRepository repository;
  var protectPeer = false;

  setUp(() async {
    protectPeer = false;
    database = AppDatabase.test(NativeDatabase.memory());
    repository = DmRepository(
      nostrClient: createMockNostrService(),
      directMessagesDao: database.directMessagesDao,
      conversationsDao: database.conversationsDao,
      userPubkey: owner,
      removalPolicy: (key) => protectPeer && key == peer,
    );
    await database.conversationsDao.upsertConversation(
      id: id,
      participantPubkeys: '["$owner","$peer"]',
      isGroup: false,
      createdAt: 100,
      lastMessageTimestamp: 101,
      ownerPubkey: owner,
      isRead: false,
    );
    await database.directMessagesDao.insertMessage(
      id: 'd' * 64,
      conversationId: id,
      senderPubkey: peer,
      content: 'Keep this message',
      createdAt: 101,
      giftWrapId: 'e' * 64,
      ownerPubkey: owner,
    );
    // Match the page's resolved-repository boundary before widget fake async.
    await repository.getConversations();
  });

  tearDown(() async {
    await repository.stopListening();
    await database.close();
  });

  Widget subject({
    bool isRead = false,
    bool isMinor = false,
    VoidCallback? onMarkedRead,
  }) => testMaterialApp(
    mockAuthService: createMockAuthService(currentPublicKeyHex: owner),
    additionalOverrides: [
      dmRepositoryProvider.overrideWithValue(repository),
      isDmRestrictedProvider.overrideWithValue(isMinor),
    ],
    home: Scaffold(
      body: ConversationTriageBar(
        conversationId: id,
        participantPubkeys: [peer],
        isRead: isRead,
        onMarkedRead: onMarkedRead,
      ),
    ),
  );

  group('renders and interactions', () {
    for (final (name, isRead, isMinor, canDismiss) in [
      ('an unread notice', false, false, false),
      ('a read notice', true, false, true),
      ("a protected minor's read notice", true, true, false),
    ]) {
      testWidgets(
        '$name ${canDismiss ? 'can' : 'cannot'} be dismissed (#12038)',
        (tester) async {
          protectPeer = true;
          await tester.pumpWidget(subject(isRead: isRead, isMinor: isMinor));

          expect(find.text(l10n.inboxThreadMarkRead), findsOneWidget);
          expect(
            find.text(l10n.inboxRequestDismiss),
            canDismiss ? findsOneWidget : findsNothing,
          );
        },
      );
    }

    testWidgets('centers both buttons when they wrap onto two lines', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(260, 600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(subject());

      final l10n = lookupAppLocalizations(const Locale('en'));
      final markRead = find.widgetWithText(
        DivineButton,
        l10n.inboxThreadMarkRead,
      );
      final dismiss = find.widgetWithText(
        DivineButton,
        l10n.inboxRequestDismiss,
      );
      expect(
        tester.getTopLeft(dismiss).dy,
        greaterThan(tester.getBottomLeft(markRead).dy),
        reason: 'the buttons must not fit side by side at this width',
      );
      const screenCenter = 130.0;
      expect(
        tester.getCenter(markRead).dx,
        moreOrLessEquals(screenCenter, epsilon: 0.01),
      );
      expect(
        tester.getCenter(dismiss).dx,
        moreOrLessEquals(screenCenter, epsilon: 0.01),
      );
    });

    testWidgets('dismiss keeps history and returns to the inbox', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/thread',
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('Inbox')),
            routes: [
              GoRoute(
                path: 'thread',
                builder: (_, _) => Scaffold(
                  body: ConversationTriageBar(
                    conversationId: id,
                    participantPubkeys: [peer],
                  ),
                ),
              ),
            ],
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          mockAuthService: createMockAuthService(currentPublicKeyHex: owner),
          additionalOverrides: [
            dmRepositoryProvider.overrideWithValue(repository),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dismiss'));
      await tester.runAsync(
        () => database.conversationsDao.getConversation(id, ownerPubkey: owner),
      );
      await tester.pumpAndSettle();
      expect(find.text('Inbox'), findsOneWidget);
      final row = await tester.runAsync(() => repository.getConversation(id));
      expect(row!.isDismissed, isTrue);
      expect(row.isRead, isTrue);
      expect(row.currentUserHasSent, isFalse);
      expect(
        await tester.runAsync(() => repository.getMessages(id)),
        hasLength(1),
      );
    });

    testWidgets('stays open and says so when an unread notice arrived before '
        'the tap on Dismiss (#12038)', (tester) async {
      protectPeer = true;
      await tester.pumpWidget(subject(isRead: true));

      await tester.tap(find.text(l10n.inboxRequestDismiss));
      await tester.runAsync(
        () => database.conversationsDao.getConversation(id, ownerPubkey: owner),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(ConversationTriageBar), findsOneWidget);
      expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);
    });

    testWidgets('does not report success when the conversation disappeared', (
      tester,
    ) async {
      var markedRead = 0;
      await database.conversationsDao.deleteConversation(id);
      await tester.pumpWidget(subject(onMarkedRead: () => markedRead++));
      await tester.runAsync(() async {
        await tester.tap(find.text(l10n.inboxThreadMarkRead));
        await database.conversationsDao.getConversation(id, ownerPubkey: owner);
      });
      await tester.pumpAndSettle();
      expect(find.text(l10n.inboxThreadMarkedRead), findsNothing);
      expect(find.byType(SnackBar), findsOneWidget);
      expect(markedRead, isZero);
    });

    testWidgets('mark as read affects only this thread without accepting it', (
      tester,
    ) async {
      var markedRead = 0;
      await tester.pumpWidget(subject(onMarkedRead: () => markedRead++));
      await tester.tap(find.text('Mark as read'));
      await tester.runAsync(() async {
        // The Drift write runs on the native executor outside fake async.
        await database.conversationsDao.getConversation(id, ownerPubkey: owner);
      });
      await tester.pumpAndSettle();
      final row = await tester.runAsync(() => repository.getConversation(id));
      expect(row!.isRead, isTrue);
      expect(row.currentUserHasSent, isFalse);
      expect(row.isDismissed, isFalse);
      expect(
        await tester.runAsync(() => repository.getMessages(id)),
        hasLength(1),
      );
      expect(find.text('Marked as read'), findsOneWidget);
      expect(markedRead, equals(1));
    });
  });
}
