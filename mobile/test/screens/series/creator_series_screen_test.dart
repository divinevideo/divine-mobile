// ABOUTME: Tests for CreatorSeriesScreen: loading, a failed read and its retry,
// ABOUTME: no series, and the grid of every series by the creator.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/series/creator_series_screen.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/widgets/series/series_shelf_card.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockSeenVideosService extends Mock implements SeenVideosService {}

final String _creator = testPubkeyFromSeed(1);

CuratedList _series(String id) => CuratedList(
  id: id,
  name: 'Series $id',
  pubkey: _creator,
  videoEventIds: ['34236:$_creator:$id-1', '34236:$_creator:$id-2'],
  createdAt: DateTime.utc(2026, 11, 30),
  updatedAt: DateTime.utc(2026, 11, 30),
  preservedTags: const [
    ['series', 'true'],
  ],
);

void main() {
  group(CreatorSeriesScreen, () {
    late _MockCuratedListRepository curatedListRepository;
    late _MockVideosRepository videosRepository;
    late _MockSeenVideosService seenVideos;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUp(() {
      curatedListRepository = _MockCuratedListRepository();
      videosRepository = _MockVideosRepository();
      seenVideos = _MockSeenVideosService();
      when(() => seenVideos.lastSeenAt(any())).thenReturn(null);
      when(
        () => videosRepository.getVideosForList(any(), includeFeedShape: false),
      ).thenAnswer((_) async => const []);
    });

    Future<void> pumpScreen(
      WidgetTester tester, {
      bool flagEnabled = true,
    }) async {
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(flagEnabled),
            curatedListRepositoryProvider.overrideWithValue(
              curatedListRepository,
            ),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            seenVideosServiceProvider.overrideWithValue(seenVideos),
          ],
          home: CreatorSeriesScreen(creatorPubkey: _creator),
        ),
      );
      await tester.pump();
    }

    group('renders', () {
      testWidgets('a progress indicator while the series are read', (
        tester,
      ) async {
        final read = Completer<List<CuratedList>>();
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) => read.future);

        await pumpScreen(tester);

        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        expect(find.byType(SeriesShelfCard), findsNothing);

        read.complete(const []);
        await tester.pump();
      });

      testWidgets('every series by the creator, three to a row', (
        tester,
      ) async {
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer(
          (_) async => [for (var i = 0; i < 5; i++) _series('s$i')],
        );

        await pumpScreen(tester);

        expect(find.text(l10n.seriesShelfTitle), findsOneWidget);
        expect(find.byType(SeriesShelfCard), findsNWidgets(5));
        expect(
          tester.getTopLeft(find.text('Series s3')).dy,
          greaterThan(tester.getTopLeft(find.text('Series s2')).dy),
        );
        expect(
          tester.getTopLeft(find.text('Series s2')).dy,
          equals(tester.getTopLeft(find.text('Series s0')).dy),
        );
      });

      testWidgets('a message when the creator has no series', (tester) async {
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) async => const []);

        await pumpScreen(tester);

        expect(find.text(l10n.seriesShelfEmpty), findsOneWidget);
      });

      testWidgets('does not read series when seriesPlayer flag is off', (
        tester,
      ) async {
        await pumpScreen(tester, flagEnabled: false);

        expect(find.text(l10n.seriesShelfEmpty), findsOneWidget);
        verifyNever(() => curatedListRepository.fetchPublicSeriesBy(any()));
      });
    });

    group('interactions', () {
      testWidgets('reads the series again after a failed read', (
        tester,
      ) async {
        var reads = 0;
        when(
          () => curatedListRepository.fetchPublicSeriesBy(_creator),
        ).thenAnswer((_) async {
          reads++;
          if (reads == 1) {
            throw const PublicCuratedListReadUnavailableException();
          }
          return [_series('story')];
        });

        await pumpScreen(tester);
        expect(find.text(l10n.commonSomethingWentWrong), findsOneWidget);

        await tester.tap(find.text(l10n.commonRetry));
        await tester.pump();
        await tester.pump();

        expect(reads, equals(2));
        expect(find.text(l10n.commonSomethingWentWrong), findsNothing);
        expect(find.byType(SeriesShelfCard), findsOneWidget);
      });
    });
  });
}
