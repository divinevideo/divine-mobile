// ABOUTME: Tests for ProfileNotifyBellButton: what it says when the relays
// ABOUTME: kept a change from being saved, and how it asks them again.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/notify_bell/notify_bell_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/profile_notify_bell_button.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

final String _viewer = testPubkeyFromSeed(1);
final String _creator = testPubkeyFromSeed(2);
const _gap = RelaysUnanswered(['wss://silent.example']);

void main() {
  group(ProfileNotifyBellButton, () {
    late _MockNotifySubscriptionsRepository repository;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final namesTheRelay = find.text(
      l10n.relaysUnansweredNothingChanged(1, 'silent.example'),
    );

    setUp(() => repository = _MockNotifySubscriptionsRepository());

    void stubReads(Future<Set<String>> Function() read) => when(
      () => repository.readSubscriptions(ownerPubkey: _viewer),
    ).thenAnswer((_) => read());

    Future<Set<String>> silent() async =>
        throw NotifySubscriptionsUnavailableException(_viewer, gap: _gap);

    Future<StreamController<Set<String>>> pumpBell(WidgetTester tester) async {
      // Made inside the test body, so its events run on the test's clock.
      final subscriptions = StreamController<Set<String>>.broadcast();
      addTearDown(subscriptions.close);
      when(
        () => repository.watchSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) => subscriptions.stream);
      when(
        () => repository.reconcile(ownerPubkey: _viewer),
      ).thenAnswer((_) async => const PeopleListPublishResult.noop());
      final cubit = NotifyBellCubit(
        repository: repository,
        viewerPubkey: _viewer,
        creatorPubkey: _creator,
      );
      addTearDown(cubit.close);
      await tester.pumpWidget(
        testMaterialApp(
          home: MockGoRouterProvider(
            goRouter: MockGoRouter(),
            child: BlocProvider.value(
              value: cubit,
              child: const Scaffold(body: ProfileNotifyBellButton()),
            ),
          ),
        ),
      );
      await cubit.load();
      await tester.pump();
      return subscriptions;
    }

    testWidgets('names the relay when a change was not saved', (tester) async {
      stubReads(() async => const {});
      when(
        () => repository.subscribe(
          ownerPubkey: _viewer,
          creatorPubkey: _creator,
        ),
      ).thenAnswer(
        (_) async => PeopleListPublishResult.failed(
          error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
        ),
      );
      final subscriptions = await pumpBell(tester);
      subscriptions.add(const {});
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();

      expect(namesTheRelay, findsOneWidget);
      expect(find.text(l10n.relaysManageAction), findsOneWidget);
      expect(find.text(l10n.profileNotifyUpdateFailed), findsNothing);
    });

    testWidgets('keeps its own message when no relay is to blame', (
      tester,
    ) async {
      stubReads(() async => const {});
      when(
        () => repository.subscribe(
          ownerPubkey: _viewer,
          creatorPubkey: _creator,
        ),
      ).thenAnswer((_) async => const PeopleListPublishResult.failed());
      final subscriptions = await pumpBell(tester);
      subscriptions.add(const {});
      await tester.pumpAndSettle();

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileNotifyUpdateFailed), findsOneWidget);
    });

    testWidgets('says nothing until it is tapped when the list could not be '
        'read', (tester) async {
      stubReads(silent);
      await pumpBell(tester);
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('shows that a tap asks the relays again, then names the '
        'silent one', (tester) async {
      stubReads(silent);
      await pumpBell(tester);
      final read = Completer<Set<String>>();
      stubReads(() => read.future);

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pump();

      expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);

      read.completeError(
        NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
      );
      await tester.pumpAndSettle();

      expect(find.byType(DivineCircularProgressIndicator), findsNothing);
      expect(find.bySemanticsLabel(l10n.profileNotifyBellOff), findsOneWidget);
      expect(namesTheRelay, findsOneWidget);
    });

    testWidgets('says so when the list still cannot be read and no relay is '
        'to blame', (tester) async {
      stubReads(
        () async => throw NotifySubscriptionsUnavailableException(_viewer),
      );
      await pumpBell(tester);

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.profileNotifyUpdateFailed), findsOneWidget);
    });

    testWidgets('takes the message back when the next try is saved', (
      tester,
    ) async {
      stubReads(() async => const {});
      final results = [
        PeopleListPublishResult.failed(
          error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
        ),
        const PeopleListPublishResult.noop(),
      ];
      when(
        () => repository.subscribe(
          ownerPubkey: _viewer,
          creatorPubkey: _creator,
        ),
      ).thenAnswer((_) async => results.removeAt(0));
      final subscriptions = await pumpBell(tester);
      subscriptions.add(const {});
      await tester.pumpAndSettle();
      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();
      expect(namesTheRelay, findsOneWidget);

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(l10n.profileNotifyBellOn), findsOneWidget);
      expect(namesTheRelay, findsNothing);
    });

    group('when a second quick tap is refused as well', () {
      late Completer<PeopleListPublishResult> first;
      late Completer<PeopleListPublishResult> second;
      final silentRelay = PeopleListPublishResult.failed(
        error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
      );

      Future<void> tapTwice(WidgetTester tester) async {
        first = Completer();
        second = Completer();
        when(
          () => repository.subscribe(
            ownerPubkey: _viewer,
            creatorPubkey: _creator,
          ),
        ).thenAnswer((_) => first.future);
        when(
          () => repository.unsubscribe(
            ownerPubkey: _viewer,
            creatorPubkey: _creator,
          ),
        ).thenAnswer((_) => second.future);
        stubReads(() async => const {});
        final subscriptions = await pumpBell(tester);
        subscriptions.add(const {});
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ProfileNotifyBellButton));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(ProfileNotifyBellButton));
        await tester.pumpAndSettle();
      }

      testWidgets('names the relay that only the second was refused for', (
        tester,
      ) async {
        await tapTwice(tester);
        first.complete(const PeopleListPublishResult.failed());
        await tester.pumpAndSettle();
        expect(find.text(l10n.profileNotifyUpdateFailed), findsOneWidget);

        second.complete(silentRelay);
        await tester.pumpAndSettle();

        expect(namesTheRelay, findsOneWidget);
        expect(find.text(l10n.profileNotifyUpdateFailed), findsNothing);
      });

      testWidgets('names the same relay only once', (tester) async {
        await tapTwice(tester);
        first.complete(silentRelay);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 10));
        expect(namesTheRelay, findsOneWidget);

        second.complete(silentRelay);
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();

        expect(namesTheRelay, findsNothing);
      });
    });

    testWidgets('takes the message back when the next try loads the list', (
      tester,
    ) async {
      stubReads(silent);
      final subscriptions = await pumpBell(tester);
      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();
      expect(namesTheRelay, findsOneWidget);
      stubReads(() async {
        subscriptions.add({_creator});
        return {_creator};
      });

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pumpAndSettle();

      expect(find.bySemanticsLabel(l10n.profileNotifyBellOn), findsOneWidget);
      expect(namesTheRelay, findsNothing);
    });

    testWidgets('keeps its size while it asks the relays again, also with '
        'large text', (tester) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      stubReads(silent);
      await pumpBell(tester);
      final bell = tester.getSize(find.byType(ProfileNotifyBellButton));
      stubReads(() => Completer<Set<String>>().future);

      await tester.tap(find.byType(ProfileNotifyBellButton));
      await tester.pump();

      expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(ProfileNotifyBellButton)), bell);
    });
  });
}
