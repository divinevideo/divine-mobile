// ABOUTME: Widget tests for ProfileBadgeAwardScreen — awarding one of the
// ABOUTME: viewer's badges to the person whose profile menu opened it.

import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/routes/settings_routes.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/screens/badges/badges_screen.dart';
import 'package:openvine/screens/badges/profile_badge_award_screen.dart';

import '../../helpers/badge_fixtures.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

final String _issuer = badgeTestPubkey(1);

void main() {
  group(ProfileBadgeAwardScreen, () {
    late _MockBadgeRepository repository;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(const BadgeCoordinate(pubkey: '', identifier: ''));
    });

    setUp(() {
      repository = _MockBadgeRepository();
      when(
        () => repository.loadCoordinatesAwardedTo(any()),
      ).thenAnswer((_) async => const {});
    });

    /// Pumps the screen behind a real [GoRouter], reached through its typed
    /// route the way the profile menu opens it.
    Widget buildSubject({String npub = syntheticTestNpub}) {
      final router = GoRouter(
        initialLocation: '/badges/award-to/$npub',
        routes: [
          GoRoute(
            path: '/badges',
            builder: (_, _) => const Scaffold(body: Text('badge dashboard')),
            routes: [
              GoRoute(
                path: 'award-to/:npub',
                builder: (context, state) => ProfileBadgeAwardRouteData(
                  npub: state.pathParameters['npub']!,
                ).build(context, state),
              ),
            ],
          ),
          GoRoute(
            path: BadgeEditorScreen.createPath,
            builder: (_, _) => const Scaffold(body: Text('badge editor')),
          ),
        ],
      );
      addTearDown(router.dispose);

      return testProviderScope(
        additionalOverrides: [
          badgeRepositoryProvider.overrideWithValue(repository),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    group('renders', () {
      testWidgets(
        'marks the badges the person already holds and offers the rest',
        (tester) async {
          when(() => repository.loadCreatedBadges()).thenAnswer(
            (_) async => [
              _created('Scene Stealer', recipients: {syntheticTestPubkey}),
              _created('Night Owl'),
            ],
          );
          when(
            () => repository.loadCoordinatesAwardedTo(syntheticTestPubkey),
          ).thenAnswer(
            (_) async => {_created('Scene Stealer').coordinate},
          );

          await tester.pumpWidget(buildSubject());
          await tester.pumpAndSettle();

          expect(find.text('Scene Stealer'), findsOneWidget);
          expect(find.text('Night Owl'), findsOneWidget);
          expect(
            find.text(l10n.badgeAwardToProfileAwarded),
            findsOneWidget,
          );
          expect(find.text(l10n.badgeAwardToProfileAction), findsOneWidget);
        },
      );

      testWidgets('offers to make a badge when the viewer has none', (
        tester,
      ) async {
        when(
          () => repository.loadCreatedBadges(),
        ).thenAnswer((_) async => const []);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        expect(find.text(l10n.badgesCreatedEmptyTitle), findsOneWidget);
        expect(find.text(l10n.badgeAwardToProfileAction), findsNothing);
      });

      testWidgets('falls back to the badge dashboard for an invalid npub', (
        tester,
      ) async {
        when(() => repository.loadDashboard()).thenAnswer(
          (_) async =>
              const BadgeDashboardData(awarded: [], issued: [], created: []),
        );

        await tester.pumpWidget(buildSubject(npub: syntheticMisspelledNpub));
        await tester.pumpAndSettle();

        expect(find.byType(ProfileBadgeAwardScreen), findsNothing);
        expect(find.byType(BadgesScreen), findsOneWidget);
        verifyNever(() => repository.loadCreatedBadges());
      });
    });

    group('interactions', () {
      testWidgets('awards the tapped badge to the profile owner', (
        tester,
      ) async {
        final badge = _created('Night Owl');
        when(
          () => repository.loadCreatedBadges(),
        ).thenAnswer((_) async => [badge]);
        when(
          () => repository.awardBadge(
            coordinate: any(named: 'coordinate'),
            recipientPubkeys: any(named: 'recipientPubkeys'),
          ),
        ).thenAnswer((_) async => _award(badge.coordinate));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgesCreatedAwardSummary(0)), findsOneWidget);

        await tester.tap(find.text(l10n.badgeAwardToProfileAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.badgesCreatedAwardSummary(1)), findsOneWidget);
        expect(find.text(l10n.badgesCreatedAwardSummary(0)), findsNothing);
        verify(
          () => repository.awardBadge(
            coordinate: BadgeCoordinate.parse(badge.coordinate)!,
            recipientPubkeys: [syntheticTestPubkey],
          ),
        ).called(1);
        expect(find.text(l10n.badgeAwardToProfileSuccess), findsOneWidget);
        expect(find.text(l10n.badgeAwardToProfileAwarded), findsOneWidget);
        expect(find.text(l10n.badgeAwardToProfileAction), findsNothing);
      });

      testWidgets('reports a failed award and keeps the badge awardable', (
        tester,
      ) async {
        when(
          () => repository.loadCreatedBadges(),
        ).thenAnswer((_) async => [_created('Night Owl')]);
        when(
          () => repository.awardBadge(
            coordinate: any(named: 'coordinate'),
            recipientPubkeys: any(named: 'recipientPubkeys'),
          ),
        ).thenThrow(Exception('no relay accepted'));

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.badgeAwardToProfileAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.badgeDetailActionError), findsOneWidget);
        expect(find.text(l10n.badgeAwardToProfileAction), findsOneWidget);
      });

      testWidgets('retries a failed load', (tester) async {
        var calls = 0;
        when(() => repository.loadCreatedBadges()).thenAnswer((_) async {
          calls++;
          if (calls == 1) throw Exception('relays unreachable');
          return [_created('Night Owl')];
        });

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgesLoadError), findsOneWidget);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pumpAndSettle();

        expect(find.text('Night Owl'), findsOneWidget);
      });

      testWidgets('opens the badge editor from the empty state', (
        tester,
      ) async {
        when(
          () => repository.loadCreatedBadges(),
        ).thenAnswer((_) async => const []);

        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.badgesCreateAction));
        await tester.pumpAndSettle();

        expect(find.text('badge editor'), findsOneWidget);
      });
    });
  });
}

CreatedBadgeViewData _created(
  String name, {
  Set<String> recipients = const {},
}) {
  final dTag = name.toLowerCase().replaceAll(' ', '-');
  return CreatedBadgeViewData(
    definition: Nip58BadgeDefinition(
      event: badgeTestEvent(
        id: badgeTestEventId(dTag.length),
        pubkey: _issuer,
        kind: EventKind.badgeDefinition,
      ),
      coordinate: '30009:$_issuer:$dTag',
      dTag: dTag,
      name: name,
    ),
    awardCount: recipients.length,
    recipientPubkeys: recipients,
  );
}

Nip58BadgeAward _award(String coordinate) {
  return Nip58BadgeAward(
    event: badgeTestEvent(
      id: badgeTestEventId(42),
      pubkey: _issuer,
      kind: EventKind.badgeAward,
      tags: [
        ['a', coordinate],
        ['p', syntheticTestPubkey],
      ],
    ),
    definitionCoordinate: coordinate,
    recipientPubkeys: [syntheticTestPubkey],
  );
}
