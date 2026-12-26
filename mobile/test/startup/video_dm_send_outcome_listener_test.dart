// ABOUTME: Tests that video DM send outcomes show a snackbar anywhere in the app
// ABOUTME: Covers the copy mapping and resubscribing when the outbox is replaced

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/routes/messaging_routes.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:openvine/startup/video_dm_send_outcome_listener.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart' show LogCaptureService;

import '../helpers/test_pubkeys.dart';

class _MockProfileReader extends Mock implements ProfileReader {}

class _MockDmRepository extends Mock implements DmRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _FakeOutbox extends Fake implements VideoDmOutbox {
  final controller = StreamController<VideoDmSendOutcome>.broadcast();

  @override
  Stream<VideoDmSendOutcome> get outcomes => controller.stream;
}

VideoDmSendOutcome _outcome(
  VideoDmOutcomeStatus status, {
  int sent = 0,
  int total = 1,
  String conversationId = 'chat',
  bool isDraft = false,
}) => VideoDmSendOutcome(
  conversationId: conversationId,
  recipientPubkeys: ['1' * 64],
  status: status,
  sentCount: sent,
  total: total,
  isDraft: isDraft,
);

void main() {
  late _FakeOutbox outbox;
  late AppLocalizations l10n;

  setUp(() {
    outbox = _FakeOutbox();
    l10n = lookupAppLocalizations(const Locale('en'));
  });

  tearDown(() => outbox.controller.close());

  /// The text shown for [outcome] in [chat], whose name the listener isolates
  /// from the surrounding bidi context.
  String inChat(String chat, String outcome) =>
      l10n.dmVideoOutcomeInChat('\u2068$chat\u2069', outcome);

  Future<void> pumpApp(
    WidgetTester tester,
    StateProvider<VideoDmOutbox> p, {
    Future<String> Function(BuildContext, VideoDmSendOutcome)? resolveChatName,
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          videoDmOutboxProvider.overrideWith((ref) => ref.watch(p)),
        ],
        child: VideoDmSendOutcomeListener(
          resolveChatName: resolveChatName ?? (_, _) async => 'Test chat',
          child: MaterialApp(
            navigatorKey: NavigatorKeys.root,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: SizedBox()),
          ),
        ),
      ),
    );
  }

  group(VideoDmSendOutcomeListener, () {
    final cases = <String, (VideoDmSendOutcome, String Function())>{
      'sent': (
        _outcome(VideoDmOutcomeStatus.sent, sent: 1),
        () => l10n.dmVideoSent,
      ),
      'partial': (
        _outcome(VideoDmOutcomeStatus.failed, sent: 1, total: 3),
        () => l10n.dmClipsPartlySent(1, 3),
      ),
      'tooLarge': (
        _outcome(VideoDmOutcomeStatus.tooLarge),
        () => l10n.dmVideoTooLarge('$videoDmMaxMegabytes'),
      ),
      'clipNotVerified': (
        _outcome(VideoDmOutcomeStatus.clipNotVerified),
        () => l10n.dmClipNotVerifiedOutcome,
      ),
      'failed': (
        _outcome(VideoDmOutcomeStatus.failed),
        () => l10n.dmVideoSendFailed,
      ),
      'connectionLost': (
        _outcome(VideoDmOutcomeStatus.connectionLost),
        () => l10n.dmVideoSendConnectionLost,
      ),
      'draft connectionLost': (
        _outcome(VideoDmOutcomeStatus.connectionLost, isDraft: true),
        () => l10n.dmDraftSendConnectionLost,
      ),
      'serverError': (
        _outcome(VideoDmOutcomeStatus.serverError),
        () => l10n.dmVideoSendServerError,
      ),
      'draft serverError': (
        _outcome(VideoDmOutcomeStatus.serverError, isDraft: true),
        () => l10n.dmDraftSendServerError,
      ),
    };

    for (final entry in cases.entries) {
      testWidgets('shows the ${entry.key} message', (tester) async {
        final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
        await pumpApp(tester, provider);

        outbox.controller.add(entry.value.$1);
        await tester.pump();
        await tester.pump();

        expect(
          find.text(inChat('Test chat', entry.value.$2())),
          findsOneWidget,
        );
      });
    }

    testWidgets('queues behind another screen snackbar', (tester) async {
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(tester, provider);
      final messenger = ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.commonRetry)));
      await tester.pumpAndSettle();
      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      final outcome = inChat(
        'Test chat',
        l10n.dmVideoSendFailed,
      );
      expect(find.text(l10n.commonRetry), findsOneWidget);
      expect(find.text(outcome), findsNothing);

      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(find.text(outcome), findsOneWidget);
    });

    testWidgets('announces the visible chat outcome once without a snackbar', (
      tester,
    ) async {
      final router = GoRouter(
        navigatorKey: NavigatorKeys.root,
        initialLocation: const ConversationRouteData(id: 'chat').location,
        routes: [
          GoRoute(
            path: ConversationPage.pathPattern,
            builder: (_, _) => const Scaffold(body: SizedBox()),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoDmOutboxProvider.overrideWithValue(outbox)],
          child: VideoDmSendOutcomeListener(
            resolveChatName: (_, _) async => 'Test chat',
            child: MaterialApp.router(
              routerConfig: router,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      await tester.pump();
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      expect(
        tester.takeAnnouncements().single.message,
        inChat('Test chat', l10n.dmVideoSendFailed),
      );
      // A different chat still reports the result while this one is visible.
      outbox.controller.add(
        _outcome(VideoDmOutcomeStatus.sent, sent: 1, conversationId: 'other'),
      );
      await tester.pump();
      await tester.pump();
      expect(
        find.text(inChat('Test chat', l10n.dmVideoSent)),
        findsOneWidget,
      );
    });

    testWidgets('preserves queued outcomes in order', (tester) async {
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(tester, provider);
      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      outbox.controller.add(_outcome(VideoDmOutcomeStatus.sent, sent: 1));
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
      expect(
        find.text(
          inChat('Test chat', l10n.dmVideoSendFailed),
        ),
        findsOneWidget,
      );
      final messenger = ScaffoldMessenger.of(
        tester.element(find.byType(Scaffold)),
      );
      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
      expect(
        find.text(inChat('Test chat', l10n.dmVideoSent)),
        findsOneWidget,
      );
    });

    testWidgets(
      'names the chat using the cached profile and honors a vanished peer',
      (tester) async {
        final recipient = '1' * 64;
        final profiles = _MockProfileReader();
        when(() => profiles.getCachedProfile(pubkey: recipient)).thenAnswer(
          (_) async => UserProfile(
            pubkey: recipient,
            displayName: 'Camera friend',
            rawData: const {'display_name': 'Camera friend'},
            eventId: '2' * 64,
            createdAt: DateTime(2026),
          ),
        );
        final vanished = StateProvider<bool>((_) => false);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoDmOutboxProvider.overrideWithValue(outbox),
              profileReadRepositoryProvider.overrideWithValue(profiles),
              profileVanishedSnapshotProvider(recipient)
                  .overrideWith((ref) async => ref.watch(vanished)),
              moderationPresentationProvider(recipient)
                  .overrideWithValue(ModerationPresentation.ordinary),
            ],
            child: VideoDmSendOutcomeListener(
              child: MaterialApp(
                navigatorKey: NavigatorKeys.root,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(body: SizedBox()),
              ),
            ),
          ),
        );
        outbox.controller.add(_outcome(VideoDmOutcomeStatus.sent, sent: 1));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(
          find.text(
            inChat('Camera friend', l10n.dmVideoSent),
          ),
          findsOneWidget,
        );
        final context = tester.element(find.byType(Scaffold));
        ScaffoldMessenger.of(context).removeCurrentSnackBar();
        ProviderScope.containerOf(context).read(vanished.notifier).state = true;
        outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
        await tester.pump();
        await tester.pumpAndSettle();
        expect(
          find.text(
            inChat(
              l10n.profileDeletedAccountName,
              l10n.dmVideoSendFailed,
            ),
          ),
          findsOneWidget,
        );
        expect(find.textContaining(recipient), findsNothing);
      },
    );

    group('names a group', () {
      final first = testPubkeyFromSeed(1);
      final second = testPubkeyFromSeed(2);
      late _MockDmRepository dmRepository;
      late _MockContentBlocklistRepository blocklist;

      UserProfile profileOf(String pubkey, String name) => UserProfile(
        pubkey: pubkey,
        displayName: name,
        rawData: {'display_name': name},
        eventId: '2' * 64,
        createdAt: DateTime(2026),
      );

      Future<void> pumpGroup(
        WidgetTester tester, {
        String? subject,
        List<String>? members,
      }) async {
        final recipients = members ?? [first, second];
        final profiles = _MockProfileReader();
        when(
          () => profiles.getCachedProfile(pubkey: first),
        ).thenAnswer((_) async => profileOf(first, 'Camera friend'));
        when(
          () => profiles.getCachedProfile(pubkey: second),
        ).thenAnswer((_) async => profileOf(second, 'Skater'));
        dmRepository = _MockDmRepository();
        blocklist = _MockContentBlocklistRepository();
        when(() => blocklist.shouldFilterFromDms(any())).thenReturn(false);
        when(() => dmRepository.getConversation('group')).thenAnswer(
          (_) async => DmConversation(
            id: 'group',
            participantPubkeys: recipients,
            isGroup: true,
            createdAt: 1700000000,
            subject: subject,
          ),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videoDmOutboxProvider.overrideWithValue(outbox),
              dmRepositoryProvider.overrideWithValue(dmRepository),
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
              profileReadRepositoryProvider.overrideWithValue(profiles),
              for (final pubkey in [first, second]) ...[
                profileVanishedSnapshotProvider(
                  pubkey,
                ).overrideWith((ref) async => false),
                moderationPresentationProvider(
                  pubkey,
                ).overrideWithValue(ModerationPresentation.ordinary),
              ],
            ],
            child: VideoDmSendOutcomeListener(
              child: MaterialApp(
                navigatorKey: NavigatorKeys.root,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: const Scaffold(body: SizedBox()),
              ),
            ),
          ),
        );
        outbox.controller.add(
          VideoDmSendOutcome(
            conversationId: 'group',
            recipientPubkeys: recipients,
            status: VideoDmOutcomeStatus.sent,
            sentCount: 1,
            total: 1,
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();
      }

      testWidgets('by its subject', (tester) async {
        await pumpGroup(tester, subject: 'Ski trip');

        expect(find.text(inChat('Ski trip', l10n.dmVideoSent)), findsOneWidget);
      });

      testWidgets('by its members when it has no subject, never by Divine '
          'Moderation', (tester) async {
        await pumpGroup(tester, members: [kModerationPubkeyHex, first, second]);

        expect(
          find.text(
            inChat(
              'Camera friend${l10n.inboxGroupMemberNamesSeparator}Skater',
              l10n.dmVideoSent,
            ),
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('names the chat by its generated name when the lookup fails', (
      tester,
    ) async {
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(
        tester,
        provider,
        resolveChatName: (_, _) async =>
            throw Exception('profile store closed'),
      );

      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      await tester.pump();
      await tester.pump();

      expect(
        find.text(
          inChat(
            UserProfile.defaultDisplayNameFor('1' * 64),
            l10n.dmVideoSendFailed,
          ),
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'drops an outcome whose chat name arrives after the outbox is replaced',
      (tester) async {
        final replacement = _FakeOutbox();
        addTearDown(replacement.controller.close);
        final name = Completer<String>();
        var lookups = 0;
        final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
        await pumpApp(
          tester,
          provider,
          resolveChatName: (_, _) {
            lookups++;
            return name.future;
          },
        );

        outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
        await tester.pump();
        expect(lookups, 1);
        ProviderScope.containerOf(
          tester.element(find.byType(Scaffold)),
        ).read(provider.notifier).state = replacement;
        await tester.pump();
        name.complete('Test chat');
        await tester.pump();
        await tester.pump();

        expect(find.byType(SnackBar), findsNothing);
        expect(tester.takeAnnouncements(), isEmpty);
      },
    );

    testWidgets('isolates bidi controls in the chat name', (tester) async {
      const name = 'evil\u202Ename';
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(tester, provider, resolveChatName: (_, _) async => name);

      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      await tester.pump();
      await tester.pump();

      const isolated = '\u2068$name\u2069';
      expect(find.textContaining(isolated), findsOneWidget);
      expect(tester.takeAnnouncements().single.message, contains(isolated));
    });

    testWidgets('logs a result it has no messenger to show on', (
      tester,
    ) async {
      await LogCaptureService().clearAllLogs();
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            videoDmOutboxProvider.overrideWith((ref) => ref.watch(provider)),
          ],
          child: const VideoDmSendOutcomeListener(child: SizedBox()),
        ),
      );

      outbox.controller.add(
        _outcome(VideoDmOutcomeStatus.failed, sent: 1, total: 3),
      );
      await tester.pump();

      expect(
        [
          for (final entry in LogCaptureService().getRecentLogs())
            entry.message,
        ],
        contains(
          'Video DM send outcome failed (1 of 3 sent) not shown: '
          'no root messenger',
        ),
      );
    });

    testWidgets('announces the result to screen readers', (tester) async {
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(tester, provider);

      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      await tester.pump();
      await tester.pump();

      expect(
        tester.takeAnnouncements().single.message,
        equals(inChat('Test chat', l10n.dmVideoSendFailed)),
      );
    });

    testWidgets('survives the outbox being replaced', (tester) async {
      final replacement = _FakeOutbox();
      addTearDown(replacement.controller.close);
      final provider = StateProvider<VideoDmOutbox>((ref) => outbox);
      await pumpApp(tester, provider);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(Scaffold)),
      );
      container.read(provider.notifier).state = replacement;
      await tester.pump();

      outbox.controller.add(_outcome(VideoDmOutcomeStatus.failed));
      // Two pumps, as for a shown result: the first only delivers the event.
      await tester.pump();
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.takeAnnouncements(), isEmpty);

      replacement.controller.add(_outcome(VideoDmOutcomeStatus.sent, sent: 1));
      await tester.pump();
      await tester.pump();
      expect(
        find.text(inChat('Test chat', l10n.dmVideoSent)),
        findsOneWidget,
      );
    });
  });
}
