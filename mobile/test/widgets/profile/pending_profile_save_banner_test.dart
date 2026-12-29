// ABOUTME: Widget tests for PendingProfileSaveBanner (#8389): it renders only
// ABOUTME: for a failed profile save, and Retry re-queues the kept edit.

import 'dart:async';

import 'package:db_client/db_client.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/pending_profile_save_banner.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  final pubkey = testPubkeyFromSeed(1);
  final l10n = lookupAppLocalizations(const Locale('en'));

  const silentRelays = UnansweredProfileRelays(['wss://silent.example']);

  PendingProfileSaveEntry entry(
    PendingProfileSaveStatus status, {
    UnansweredProfileRelays? unansweredRelays,
  }) => PendingProfileSaveEntry(
    userPubkey: pubkey,
    payloadJson: PendingProfileSave(
      pubkey: pubkey,
      displayName: 'After',
      unansweredRelays: unansweredRelays,
    ).encode(),
    claimConfirmed: true,
    status: status,
    queuedAt: DateTime.utc(2026, 12, 19),
  );

  group(PendingProfileSaveBanner, () {
    late _MockProfileRepository repository;
    late StreamController<PendingProfileSaveEntry?> slot;

    setUp(() {
      repository = _MockProfileRepository();
      slot = StreamController<PendingProfileSaveEntry?>.broadcast();
      when(
        () => repository.watchPendingSave(pubkey),
      ).thenAnswer((_) => slot.stream);
    });

    tearDown(() => slot.close());

    Future<void> pumpBanner(WidgetTester tester) async {
      await tester.pumpWidget(
        testMaterialApp(
          mockProfileRepository: repository,
          theme: VineTheme.theme,
          home: Column(children: [PendingProfileSaveBanner(pubkey: pubkey)]),
        ),
      );
      await tester.pump();
    }

    // The slot event reaches the cubit in one frame and its new state draws in
    // the next.
    Future<void> showSlot(
      WidgetTester tester,
      PendingProfileSaveStatus status, {
      UnansweredProfileRelays? unansweredRelays,
    }) async {
      slot.add(entry(status, unansweredRelays: unansweredRelays));
      await tester.pump();
      await tester.pump();
    }

    group('renders', () {
      testWidgets('nothing while the save is still queued', (tester) async {
        await pumpBanner(tester);
        await showSlot(tester, PendingProfileSaveStatus.pending);

        expect(find.text(l10n.profileSaveFailedTitle), findsNothing);
        expect(find.text(l10n.profileSaveRetryAction), findsNothing);
      });

      testWidgets('the headline, detail and Retry for a failed save', (
        tester,
      ) async {
        await pumpBanner(tester);
        await showSlot(tester, PendingProfileSaveStatus.failed);

        expect(find.text(l10n.profileSaveFailedTitle), findsOneWidget);
        expect(find.text(l10n.profileSaveFailedDetail), findsOneWidget);
        expect(find.text(l10n.profileSaveRetryAction), findsOneWidget);
        expect(find.text(l10n.relaysManageAction), findsNothing);
      });

      testWidgets('the relay that held the save back, with the relay list '
          'beside Retry', (tester) async {
        await pumpBanner(tester);
        await showSlot(
          tester,
          PendingProfileSaveStatus.failed,
          unansweredRelays: silentRelays,
        );

        expect(find.text(l10n.profileSaveFailedTitle), findsOneWidget);
        expect(
          find.text(l10n.profileRelaysUnanswered(1, 'silent.example')),
          findsOneWidget,
        );
        expect(find.text(l10n.profileSaveFailedDetail), findsNothing);
        expect(find.text(l10n.relaysManageAction), findsOneWidget);
        expect(find.text(l10n.profileSaveRetryAction), findsOneWidget);
      });

      testWidgets("only Retry when Divine's own relay held the save back", (
        tester,
      ) async {
        await pumpBanner(tester);
        await showSlot(
          tester,
          PendingProfileSaveStatus.failed,
          unansweredRelays: const UnansweredProfileRelays(
            ['wss://relay.divine.test'],
            includesDefaultRelay: true,
          ),
        );

        expect(find.text(l10n.profileDivineRelayUnanswered), findsOneWidget);
        expect(find.text(l10n.relaysManageAction), findsNothing);
        expect(find.text(l10n.profileSaveRetryAction), findsOneWidget);
      });
    });

    testWidgets('announces the failure without moving focus', (tester) async {
      final semantics = tester.ensureSemantics();
      try {
        await pumpBanner(tester);
        await showSlot(tester, PendingProfileSaveStatus.failed);

        final notice = tester.getSemantics(
          find.text(l10n.profileSaveFailedTitle),
        );
        expect(notice.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
        expect(notice.label, contains(l10n.profileSaveFailedTitle));
        expect(notice.label, contains(l10n.profileSaveFailedDetail));
      } finally {
        semantics.dispose();
      }
    });

    testWidgets('fits a narrow screen with large Dutch text', (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final dutch = lookupAppLocalizations(const Locale('nl'));
      final requeue = Completer<bool>();
      when(
        () => repository.retryFailedPendingSave(pubkey),
      ).thenAnswer((_) => requeue.future);
      await tester.pumpWidget(
        testMaterialApp(
          mockProfileRepository: repository,
          locale: const Locale('nl'),
          theme: VineTheme.theme,
          home: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(2),
              ),
              child: SingleChildScrollView(
                child: PendingProfileSaveBanner(pubkey: pubkey),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await showSlot(
        tester,
        PendingProfileSaveStatus.failed,
        unansweredRelays: silentRelays,
      );

      expect(tester.takeException(), isNull);
      expect(find.text(dutch.profileSaveFailedTitle), findsOneWidget);
      expect(find.text(dutch.relaysManageAction), findsOneWidget);
      expect(find.text(dutch.profileSaveRetryAction), findsOneWidget);
      await tester.ensureVisible(find.text(dutch.profileSaveRetryAction));
      await tester.tap(find.text(dutch.profileSaveRetryAction));
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text(dutch.profileSaveRetryingAction), findsOneWidget);
      slot.add(entry(PendingProfileSaveStatus.pending));
      requeue.complete(true);
      await tester.pumpAndSettle();
      expect(find.text(dutch.profileSaveFailedTitle), findsNothing);
    });

    group('interactions', () {
      testWidgets(
        'Retry re-queues the save once, shows Retrying, then hides',
        (tester) async {
          final requeue = Completer<bool>();
          when(
            () => repository.retryFailedPendingSave(pubkey),
          ).thenAnswer((_) => requeue.future);
          await pumpBanner(tester);
          await showSlot(tester, PendingProfileSaveStatus.failed);

          await tester.tap(find.text(l10n.profileSaveRetryAction));
          await tester.pump();
          expect(find.text(l10n.profileSaveRetryingAction), findsOneWidget);

          // A second tap while Retrying does not queue it again.
          await tester.tap(find.text(l10n.profileSaveRetryingAction));
          await tester.pump();
          verify(() => repository.retryFailedPendingSave(pubkey)).called(1);

          slot.add(entry(PendingProfileSaveStatus.pending));
          requeue.complete(true);
          await tester.pump();
          await tester.pump();

          expect(find.text(l10n.profileSaveFailedTitle), findsNothing);
        },
      );
    });
  });
}
