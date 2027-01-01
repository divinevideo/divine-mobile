// ABOUTME: Tests for SeriesNotifyBellScope: when the series bell is offered,
// ABOUTME: what it reflects, what a tap publishes, and the failure message.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/widgets/series/series_episode_strip.dart';
import 'package:openvine/widgets/series/series_notify_bell_scope.dart';
import 'package:openvine/widgets/series/series_start_nudge.dart';
import 'package:people_lists_repository/people_lists_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockNotifySubscriptionsRepository extends Mock
    implements NotifySubscriptionsRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

final String _viewer = testPubkeyFromSeed(1);
final String _creator = testPubkeyFromSeed(2);
final String _coordinate = '30005:$_creator:road-trip';
const _gap = RelaysUnanswered(['wss://silent.example']);

CuratedList _series({String? pubkey, bool isPublic = true}) => CuratedList(
  id: 'road-trip',
  name: 'Road trip',
  pubkey: pubkey ?? _creator,
  videoEventIds: ['34236:${pubkey ?? _creator}:ep-1'],
  isPublic: isPublic,
  createdAt: DateTime.utc(2026, 12),
  updatedAt: DateTime.utc(2026, 12),
  preservedTags: const [
    ['series', 'true'],
  ],
);

void main() {
  group(SeriesNotifyBellScope, () {
    late _MockNotifySubscriptionsRepository repository;
    late _MockNostrClient client;
    late StreamController<Set<String>> seriesSubscriptions;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      repository = _MockNotifySubscriptionsRepository();
      client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(_viewer);
      when(
        () => repository.readSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) async => const {});
    });

    /// Lets a stream event reach the cubit, and its state the builder.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump();
    }

    /// Pumps the scope and returns the control its builder got last.
    Future<SeriesFollowControl? Function()> pumpScope(
      WidgetTester tester, {
      CuratedList? series,
      bool seriesPlayer = true,
      bool signedIn = true,
    }) async {
      // Made inside the test body, so its events run on the test's clock.
      seriesSubscriptions = StreamController<Set<String>>.broadcast();
      addTearDown(seriesSubscriptions.close);
      when(
        () => repository.watchSeriesSubscriptions(ownerPubkey: _viewer),
      ).thenAnswer((_) => seriesSubscriptions.stream);
      SeriesFollowControl? latest;
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(seriesPlayer),
            notifySubscriptionsRepositoryProvider.overrideWithValue(
              repository,
            ),
          ],
          nostrSession: signedIn
              ? NostrSessionReadiness.nostrReady(
                  pubkey: _viewer,
                  client: client,
                )
              : const NostrSessionReadiness.signedOut(),
          home: MockGoRouterProvider(
            goRouter: MockGoRouter(),
            child: Scaffold(
              body: SeriesNotifyBellScope(
                series: series,
                builder: (follow) {
                  latest = follow;
                  return const SizedBox.shrink();
                },
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      return () => latest;
    }

    group('renders', () {
      testWidgets("offers no bell on the viewer's own series", (tester) async {
        final control = await pumpScope(
          tester,
          series: _series(pubkey: _viewer),
        );

        expect(control(), isNull);
        verifyNever(
          () => repository.watchSeriesSubscriptions(
            ownerPubkey: any(named: 'ownerPubkey'),
          ),
        );
      });

      testWidgets('offers no bell on a private series', (tester) async {
        final control = await pumpScope(
          tester,
          series: _series(isPublic: false),
        );

        expect(control(), isNull);
      });

      testWidgets('offers no bell on a list that is not a series', (
        tester,
      ) async {
        final control = await pumpScope(tester);

        expect(control(), isNull);
      });

      testWidgets('offers no bell while series play elsewhere', (
        tester,
      ) async {
        final control = await pumpScope(
          tester,
          series: _series(),
          seriesPlayer: false,
        );

        expect(control(), isNull);
      });

      testWidgets('offers no bell without a signer', (tester) async {
        final control = await pumpScope(
          tester,
          series: _series(),
          signedIn: false,
        );

        expect(control(), isNull);
      });

      testWidgets('cannot be tapped until the notify list is read', (
        tester,
      ) async {
        final control = await pumpScope(tester, series: _series());

        expect(control(), isNotNull);
        expect(control()!.isFollowing, isFalse);
        expect(control()!.onToggle, isNull);
      });

      testWidgets('shows the series as followed once the list says so', (
        tester,
      ) async {
        final control = await pumpScope(tester, series: _series());

        seriesSubscriptions.add({_coordinate});
        await settle(tester);

        expect(control()!.isFollowing, isTrue);
        expect(control()!.onToggle, isNotNull);
      });
    });

    group('interactions', () {
      testWidgets("a tap subscribes to the series' coordinate", (
        tester,
      ) async {
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).thenAnswer(
          (_) async => const PeopleListPublishResult.submitted(eventId: 'e'),
        );
        final control = await pumpScope(tester, series: _series());
        seriesSubscriptions.add(const {});
        await settle(tester);

        control()!.onToggle!();
        await settle(tester);

        verify(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).called(1);
        expect(control()!.isFollowing, isTrue);
      });

      testWidgets('confirms the bell above the episode strip, and takes it '
          'back when the bell goes off', (tester) async {
        tester.view
          ..physicalSize = const Size(402, 874)
          ..devicePixelRatio = 1
          ..viewPadding = const FakeViewPadding(bottom: 34)
          ..padding = const FakeViewPadding(bottom: 34);
        addTearDown(tester.view.reset);
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).thenAnswer(
          (_) async => const PeopleListPublishResult.submitted(eventId: 'e'),
        );
        when(
          () => repository.unsubscribeFromSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).thenAnswer(
          (_) async => const PeopleListPublishResult.submitted(eventId: 'f'),
        );
        final control = await pumpScope(tester, series: _series());
        seriesSubscriptions.add(const {});
        await settle(tester);

        control()!.onToggle!();
        await tester.pumpAndSettle();

        final message = find.text(l10n.seriesNotifyBellSubscribed);
        expect(message, findsOneWidget);
        final toast = tester.getRect(find.byType(DivineSnackbarContainer));
        const stripTop = 874 - 34 - SeriesEpisodeStrip.contentHeight;
        expect(toast.bottom, stripTop - SeriesStartNudge.gap);
        expect(toast.left, SeriesStartNudge.sideMargin);
        expect(toast.right, 402 - SeriesStartNudge.sideMargin);

        control()!.onToggle!();
        await tester.pumpAndSettle();

        expect(message, findsNothing);
      });

      testWidgets('says so and reverts when the publish fails', (
        tester,
      ) async {
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).thenAnswer((_) async => const PeopleListPublishResult.failed());
        final control = await pumpScope(tester, series: _series());
        seriesSubscriptions.add(const {});
        await settle(tester);

        control()!.onToggle!();
        await settle(tester);

        expect(control()!.isFollowing, isFalse);
        expect(find.text(l10n.profileNotifyUpdateFailed), findsOneWidget);
        expect(find.text(l10n.seriesNotifyBellSubscribed), findsNothing);
        expect(find.byType(SnackBar), findsOneWidget);
      });

      testWidgets('names the relay that kept a change from being saved, above '
          'the episode strip', (tester) async {
        when(
          () => repository.subscribeToSeries(
            ownerPubkey: _viewer,
            seriesCoordinate: _coordinate,
          ),
        ).thenAnswer(
          (_) async => PeopleListPublishResult.failed(
            error: NotifySubscriptionsUnavailableException(_viewer, gap: _gap),
          ),
        );
        final control = await pumpScope(tester, series: _series());
        seriesSubscriptions.add(const {});
        await settle(tester);

        control()!.onToggle!();
        await tester.pumpAndSettle();

        expect(control()!.isFollowing, isFalse);
        expect(
          find.text(l10n.relaysUnansweredNothingChanged(1, 'silent.example')),
          findsOneWidget,
        );
        expect(
          tester.getRect(find.byType(DivineSnackbarContainer)).bottom,
          lessThanOrEqualTo(
            tester.getSize(find.byType(Scaffold)).height -
                SeriesEpisodeStrip.contentHeight,
          ),
        );
      });

      testWidgets('asks the relays again when the list could not be read, and '
          'names the silent one', (tester) async {
        final unreadable = NotifySubscriptionsUnavailableException(
          _viewer,
          gap: _gap,
        );
        when(
          () => repository.readSubscriptions(ownerPubkey: _viewer),
        ).thenAnswer((_) async => throw unreadable);
        final control = await pumpScope(tester, series: _series());
        await settle(tester);
        expect(control()!.isChecking, isFalse);
        expect(find.byType(SnackBar), findsNothing);
        final read = Completer<Set<String>>();
        when(
          () => repository.readSubscriptions(ownerPubkey: _viewer),
        ).thenAnswer((_) => read.future);

        control()!.onToggle!();
        await settle(tester);

        expect(control()!.isChecking, isTrue);
        expect(control()!.onToggle, isNull);

        read.completeError(unreadable);
        await tester.pumpAndSettle();

        expect(control()!.isChecking, isFalse);
        expect(control()!.onToggle, isNotNull);
        expect(
          find.text(l10n.relaysUnansweredNothingChanged(1, 'silent.example')),
          findsOneWidget,
        );
      });

      testWidgets('takes the message back when the next try loads the list', (
        tester,
      ) async {
        final namesTheRelay = find.text(
          l10n.relaysUnansweredNothingChanged(1, 'silent.example'),
        );
        when(
          () => repository.readSubscriptions(ownerPubkey: _viewer),
        ).thenAnswer(
          (_) async => throw NotifySubscriptionsUnavailableException(
            _viewer,
            gap: _gap,
          ),
        );
        final control = await pumpScope(tester, series: _series());
        await settle(tester);
        control()!.onToggle!();
        await tester.pumpAndSettle();
        expect(namesTheRelay, findsOneWidget);
        when(
          () => repository.readSubscriptions(ownerPubkey: _viewer),
        ).thenAnswer((_) async {
          seriesSubscriptions.add(const {});
          return const {};
        });

        control()!.onToggle!();
        await tester.pumpAndSettle();

        expect(control()!.isChecking, isFalse);
        expect(namesTheRelay, findsNothing);
      });
    });
  });
}
