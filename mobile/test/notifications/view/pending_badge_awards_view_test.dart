// ABOUTME: Widget tests for the inbox Badges tab — only undecided awards are
// ABOUTME: listed, and accepting one publishes through the repository.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart' show RelaysUnanswered;
import 'package:openvine/blocs/badges/badges_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/notifications/view/pending_badge_awards_view.dart';
import 'package:openvine/widgets/badges/awarded_badge_card.dart';

import '../../helpers/badge_fixtures.dart';
import '../../helpers/scroll.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

void main() {
  group(PendingBadgeAwardsView, () {
    late _MockBadgeRepository repository;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(badgeAwardFixture(isAccepted: false));
    });

    setUp(() {
      repository = _MockBadgeRepository();
    });

    void stubDashboard(List<BadgeAwardViewData> awarded) {
      when(repository.loadDashboard).thenAnswer(
        (_) async => BadgeDashboardData(
          awarded: awarded,
          issued: const [],
          created: const [],
        ),
      );
    }

    Widget buildSubject() {
      return testMaterialApp(
        home: BlocProvider(
          create: (_) {
            final cubit = BadgesCubit(repository: repository);
            unawaited(cubit.load());
            return cubit;
          },
          child: const PendingBadgeAwardsView(),
        ),
      );
    }

    testWidgets('lists an award that is waiting on a decision', (tester) async {
      stubDashboard([badgeAwardFixture(isAccepted: false)]);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Diviner of the Day'), findsOneWidget);
      expect(find.text(l10n.badgesActionAccept), findsOneWidget);
    });

    testWidgets('leaves an already-accepted award out of the queue', (
      tester,
    ) async {
      stubDashboard([
        badgeAwardFixture(isAccepted: true, name: 'Already Mine'),
        badgeAwardFixture(
          isAccepted: false,
          name: 'Still Waiting',
          dTag: 'weekly-diviner',
          seed: 2,
        ),
      ]);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text('Still Waiting'), findsOneWidget);
      expect(find.text('Already Mine'), findsNothing);
    });

    testWidgets('shows the empty message when nothing is waiting', (
      tester,
    ) async {
      stubDashboard([badgeAwardFixture(isAccepted: true)]);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.notificationsBadgesEmpty), findsOneWidget);
    });

    testWidgets('accepting an award publishes through the repository', (
      tester,
    ) async {
      final award = badgeAwardFixture(isAccepted: false);
      stubDashboard([award]);
      when(() => repository.acceptAward(any())).thenAnswer((_) async {});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();

      verify(() => repository.acceptAward(award)).called(1);
    });

    testWidgets('names the relay that kept an award from being accepted', (
      tester,
    ) async {
      stubDashboard([badgeAwardFixture(isAccepted: false)]);
      when(() => repository.acceptAward(any())).thenThrow(
        const BadgeWriteRefusedException(
          'unanswered',
          gap: RelaysUnanswered(['wss://relay.example.com']),
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();

      expect(
        find.text(l10n.relaysUnansweredNothingChanged(1, 'relay.example.com')),
        findsOneWidget,
      );
      expect(find.text(l10n.relaysManageAction), findsOneWidget);
      expect(find.text(l10n.badgesActionAccept), findsOneWidget);
    });

    testWidgets('keeps the reason and the award in view further down', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      stubDashboard([
        for (var seed = 1; seed <= 12; seed++)
          badgeAwardFixture(
            isAccepted: false,
            name: 'Badge $seed',
            dTag: 'badge-$seed',
            seed: seed,
          ),
      ]);
      when(() => repository.acceptAward(any())).thenThrow(
        const BadgeWriteRefusedException(
          'unanswered',
          gap: RelaysUnanswered(['wss://relay.example.com']),
        ),
      );
      final award = find.text('Badge 12');
      final accept = find.descendant(
        of: find.ancestor(of: award, matching: find.byType(AwardedBadgeCard)),
        matching: find.text(l10n.badgesActionAccept),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await scrollUntilTappable(tester, accept, 300);
      await tester.tap(accept);
      await tester.pumpAndSettle();

      expect(
        find
            .text(l10n.relaysUnansweredNothingChanged(1, 'relay.example.com'))
            .hitTestable(),
        findsOneWidget,
      );
      expect(award.hitTestable(), findsOneWidget);
    });

    testWidgets('refreshes when the reason is pulled down', (tester) async {
      stubDashboard([badgeAwardFixture(isAccepted: false)]);
      when(() => repository.acceptAward(any())).thenThrow(
        const BadgeWriteRefusedException('clock'),
      );
      final reason = find.text(l10n.badgesUpdateError);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();
      expect(reason, findsOneWidget);
      await tester.fling(reason, const Offset(0, 300), 1000);
      await tester.pumpAndSettle();

      expect(reason, findsNothing);
    });

    testWidgets('leaves room for the awards when the text is very large', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      tester.platformDispatcher.textScaleFactorTestValue = 3;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      stubDashboard([badgeAwardFixture(isAccepted: false)]);
      when(() => repository.acceptAward(any())).thenThrow(
        const BadgeWriteRefusedException(
          'unanswered',
          gap: RelaysUnanswered(['wss://one.example', 'wss://two.example']),
        ),
      );
      final accept = find.text(l10n.badgesActionAccept);
      final manageRelays = find.text(l10n.relaysManageAction);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await scrollUntilTappable(tester, accept, 100);
      await tester.tap(accept);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AwardedBadgeCard).hitTestable(), findsOneWidget);
      await scrollUntilTappable(
        tester,
        manageRelays,
        100,
        scrollable: find.ancestor(
          of: manageRelays,
          matching: find.byType(Scrollable),
        ),
      );
      expect(manageRelays.hitTestable(), findsOneWidget);
    });

    testWidgets('says so when an award could not be accepted', (tester) async {
      stubDashboard([badgeAwardFixture(isAccepted: false)]);
      when(
        () => repository.acceptAward(any()),
      ).thenThrow(Exception('publish failed'));

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.badgesActionAccept));
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgesUpdateError), findsOneWidget);
    });
  });
}
