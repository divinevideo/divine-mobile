// ABOUTME: Tests for one series row on Explore's Series tab: its markers, its
// ABOUTME: covers, and what screen readers and keyboards reach in it.

import 'dart:async';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../../helpers/test_helpers.dart';
import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _HideAllCovers extends Notifier<bool> {
  @override
  bool build() => false;

  void hideAll() => state = true;
}

final _hideAllCoversProvider = NotifierProvider<_HideAllCovers, bool>(
  _HideAllCovers.new,
);

final String _author = testPubkeyFromSeed(3);
final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

DiscoveredSeries _series() => DiscoveredSeries(
  list: CuratedList(
    id: 'night-markets',
    name: 'Night markets',
    description: 'Six nights, six markets.',
    pubkey: _author,
    videoEventIds: const [],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
  episodeCount: 2,
  episodes: const [
    DiscoveredSeriesEpisode(number: 1, videoId: 'e1', title: 'Market one'),
    DiscoveredSeriesEpisode(number: 2, videoId: 'e2'),
  ],
);

void main() {
  group(SeriesDiscoveryRow, () {
    Widget buildRow({
      VoidCallback? onOpenSeries,
      ValueChanged<DiscoveredSeriesEpisode>? onOpenEpisode,
    }) => testMaterialApp(
      theme: VineTheme.theme,
      additionalOverrides: [
        userProfileReactiveProvider.overrideWith(
          (ref, pubkey) => Stream.value(null),
        ),
      ],
      home: Scaffold(
        body: SeriesDiscoveryRow(
          series: _series(),
          watchedVideoIds: const {'e1'},
          nextEpisodeNumber: 2,
          onOpenSeries: onOpenSeries ?? () {},
          onOpenEpisode: onOpenEpisode ?? (_) {},
        ),
      ),
    );

    Finder inCover(String videoId, bool Function(Widget) matches) =>
        find.descendant(
          of: find.byKey(ValueKey(videoId)),
          matching: find.byWidgetPredicate(matches),
        );

    group('renders', () {
      testWidgets('a full bar on a watched episode only', (tester) async {
        await tester.pumpWidget(buildRow());

        bool isBar(Widget widget) =>
            widget is ColoredBox && widget.color == VineTheme.vineGreen;
        expect(inCover('e1', isBar), findsOneWidget);
        expect(inCover('e2', isBar), findsNothing);
      });

      testWidgets('a play pill on the next episode only', (tester) async {
        await tester.pumpWidget(buildRow());

        bool isPlay(Widget widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.playFill;
        expect(inCover('e2', isPlay), findsOneWidget);
        expect(inCover('e1', isPlay), findsNothing);
      });

      testWidgets('the creator line with the episode count', (tester) async {
        await tester.pumpWidget(buildRow());

        expect(
          find.textContaining(_l10n.seriesSheetEpisodeCount(2, '2')),
          findsOneWidget,
        );
      });
    });

    group('covers', () {
      const indexUrl = 'https://example.com/index-preview.jpg';
      late _MockVideosRepository videos;

      setUp(() {
        videos = _MockVideosRepository();
        debugImageCacheOverride = createMockMediaCacheManager();
        addTearDown(() => debugImageCacheOverride = null);
      });

      DiscoveredSeries seriesWith(List<DiscoveredSeriesEpisode> episodes) =>
          DiscoveredSeries(
            list: _series().list,
            episodeCount: episodes.length,
            episodes: episodes,
          );

      String coverUrlOf(String videoId) => 'https://example.com/$videoId.jpg';

      VideoEvent metadataFor(String videoId, {String? pubkey}) =>
          TestHelpers.createVideoEvent(
            id: videoId,
            pubkey: pubkey ?? _author,
            thumbnailUrl: coverUrlOf(videoId),
          );

      Future<List<VideoEvent>> readMetadata(List<String> videoIds) =>
          videos.getVideosForList(
            videoIds,
            includeFeedShape: false,
            onContentFiltered: any(named: 'onContentFiltered'),
          );

      bool Function(Widget) coverImage([String? url]) =>
          (widget) =>
              widget is VineCachedImage &&
              (url == null || widget.imageUrl == url);

      Widget buildCoveredRow(
        DiscoveredSeries series, {
        Future<void>? policyLoaded,
        ValueListenable<bool>? shown,
        ValueListenable<DiscoveredSeries>? refreshed,
        VideosRepository? repository,
      }) {
        final row = ValueListenableBuilder<DiscoveredSeries>(
          valueListenable: refreshed ?? ValueNotifier(series),
          builder: (context, series, _) => SeriesDiscoveryRow(
            series: series,
            watchedVideoIds: const {},
            nextEpisodeNumber: null,
            onOpenSeries: () {},
            onOpenEpisode: (_) {},
          ),
        );
        return testMaterialApp(
          theme: VineTheme.theme,
          additionalOverrides: [
            userProfileReactiveProvider.overrideWith(
              (ref, pubkey) => Stream.value(null),
            ),
            videosRepositoryProvider.overrideWithValue(repository ?? videos),
            curatedListThumbnailFilterProvider.overrideWith((ref) {
              final hideAll = ref.watch(_hideAllCoversProvider);
              return (video) => hideAll;
            }),
            curatedListThumbnailPolicyInitializedProvider.overrideWith(
              (ref) => policyLoaded ?? Future<void>.value(),
            ),
          ],
          home: Scaffold(
            body: shown == null
                ? row
                : ValueListenableBuilder<bool>(
                    valueListenable: shown,
                    builder: (context, isShown, _) =>
                        isShown ? row : const SizedBox.shrink(),
                  ),
          ),
        );
      }

      const firstEpisode = DiscoveredSeriesEpisode(
        number: 1,
        videoId: 'e1',
        title: 'Market one',
        thumbnailUrl: indexUrl,
      );

      testWidgets('withholds the cover and title when only the index has its '
          'moderation label', (tester) async {
        final id = 'a' * 64;
        const title = 'Market one';
        final url = coverUrlOf(id);
        final api = _MockFunnelcakeApiClient();
        final client = MockNostrClient();
        when(() => api.isAvailable).thenReturn(true);
        when(() => api.getVideosByIds([id])).thenAnswer(
          (_) async => [
            VideoStats(
              id: id,
              pubkey: _author,
              createdAt: DateTime.utc(2026),
              kind: 34236,
              dTag: 'market',
              title: title,
              thumbnail: url,
              videoUrl: 'https://example.com/video.mp4',
              reactions: 0,
              comments: 0,
              reposts: 0,
              engagementScore: 0,
              moderationLabels: const ['nudity'],
            ),
          ],
        );
        when(() => client.queryEvents(any())).thenAnswer(
          (_) async => [
            Event.fromJson(
              TestHelpers.createMockNostrEvent(
                id: id,
                kind: 34236,
                pubkey: _author,
                tags: [
                  ['d', 'market'],
                  ['url', 'https://example.com/video.mp4'],
                  ['thumb', url],
                ],
              ),
            ),
          ],
        );
        final repository = VideosRepository(
          nostrClient: client,
          funnelcakeApiClient: api,
          visibilityPolicy: VideoVisibilityPolicy(
            resolveLabels: (video) => (
              hide: video.moderationLabels.contains('nudity'),
              warnLabels: const [],
            ),
          ),
        );
        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith([
              DiscoveredSeriesEpisode(
                number: 1,
                videoId: id,
                title: title,
                thumbnailUrl: url,
              ),
            ]),
            repository: repository,
          ),
        );
        await tester.pump();

        expect(inCover(id, coverImage()), findsNothing);
        expect(find.text(title), findsNothing);
        expect(
          find.text(_l10n.videoSeriesEpisodeBadgeSemanticLabel('1')),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(find.byKey(ValueKey(id))).label,
          isNot(contains(title)),
        );
        verify(() => api.getVideosByIds([id])).called(1);
        verifyNever(() => client.queryEvents(any()));
      });

      testWidgets('show no cover for an episode posted by someone other '
          'than the series creator', (tester) async {
        when(() => readMetadata(['e1', 'e2'])).thenAnswer(
          (_) async => [
            metadataFor('e1'),
            metadataFor('e2', pubkey: testPubkeyFromSeed(4)),
          ],
        );

        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith(const [
              DiscoveredSeriesEpisode(
                number: 1,
                videoId: 'e1',
                thumbnailUrl: indexUrl,
              ),
              DiscoveredSeriesEpisode(
                number: 2,
                videoId: 'e2',
                thumbnailUrl: indexUrl,
              ),
            ]),
          ),
        );
        await tester.pump();

        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);
        expect(inCover('e2', coverImage()), findsNothing);
      });

      testWidgets('show "Episode N" in place of the title of an episode '
          'posted by someone other than the series creator', (tester) async {
        when(() => readMetadata(['e1', 'e2'])).thenAnswer(
          (_) async => [
            metadataFor('e1'),
            metadataFor('e2', pubkey: testPubkeyFromSeed(4)),
          ],
        );
        final handle = tester.ensureSemantics();

        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith(const [
              firstEpisode,
              DiscoveredSeriesEpisode(
                number: 2,
                videoId: 'e2',
                title: 'Not by the creator',
                thumbnailUrl: indexUrl,
              ),
            ]),
          ),
        );
        expect(find.text('Not by the creator'), findsOneWidget);

        await tester.pump();

        expect(find.text('Market one'), findsOneWidget);
        expect(find.text('Not by the creator'), findsNothing);
        expect(
          find.text(_l10n.videoSeriesEpisodeBadgeSemanticLabel('2')),
          findsOneWidget,
        );
        expect(
          tester.getSemantics(find.byKey(const ValueKey('e2'))).label,
          isNot(contains('Not by the creator')),
        );
        handle.dispose();
      });

      testWidgets('show no cover, not even the index preview, when the '
          'episode metadata cannot be read', (tester) async {
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => throw Exception('relays unreachable'));

        await tester.pumpWidget(
          buildCoveredRow(seriesWith(const [firstEpisode])),
        );
        // Past Riverpod's automatic retries, which end after about 38 s.
        await tester.pump(const Duration(minutes: 1));
        await tester.pump();

        expect(find.text('Market one'), findsOneWidget);
        expect(inCover('e1', coverImage()), findsNothing);
        expect(tester.takeException(), isNull);
      });

      testWidgets('keeps the title when an episode is missing from the read', (
        tester,
      ) async {
        when(() => readMetadata(['e1'])).thenAnswer((_) async => const []);

        await tester.pumpWidget(
          buildCoveredRow(seriesWith(const [firstEpisode])),
        );
        await tester.pump();

        expect(find.text(firstEpisode.title), findsOneWidget);
        expect(inCover('e1', coverImage()), findsNothing);
      });

      testWidgets('read episode metadata only once the thumbnail policy '
          'has loaded', (tester) async {
        final policyLoaded = Completer<void>();
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => [metadataFor('e1')]);

        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith(const [firstEpisode]),
            policyLoaded: policyLoaded.future,
          ),
        );
        await tester.pump();
        verifyNever(() => readMetadata(['e1']));

        policyLoaded.complete();
        await tester.pump();
        await tester.pump();

        verify(() => readMetadata(['e1'])).called(1);
        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);
      });

      testWidgets('read no episode metadata for a row that is gone before '
          'the thumbnail policy loads', (tester) async {
        final policyLoaded = Completer<void>();
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);

        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith(const [firstEpisode]),
            policyLoaded: policyLoaded.future,
            shown: shown,
          ),
        );
        shown.value = false;
        await tester.pump();
        policyLoaded.complete();
        await tester.pump();

        verifyNever(() => readMetadata(['e1']));
      });

      testWidgets('show at once, without another read, when the row comes '
          'back', (tester) async {
        final shown = ValueNotifier(true);
        addTearDown(shown.dispose);
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => [metadataFor('e1')]);

        await tester.pumpWidget(
          buildCoveredRow(seriesWith(const [firstEpisode]), shown: shown),
        );
        await tester.pump();
        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);

        shown.value = false;
        await tester.pump();
        expect(find.byType(SeriesDiscoveryRow), findsNothing);
        shown.value = true;
        await tester.pump();

        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);
        verify(() => readMetadata(['e1'])).called(1);
      });

      testWidgets('stay when a refresh brings the same series again', (
        tester,
      ) async {
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => [metadataFor('e1')]);

        final series = ValueNotifier(seriesWith([firstEpisode]));
        addTearDown(series.dispose);
        await tester.pumpWidget(
          buildCoveredRow(series.value, refreshed: series),
        );
        await tester.pump();
        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);

        // Each answer of the index brings its own list of episodes.
        series.value = DiscoveredSeries(
          list: series.value.list.copyWith(description: 'Seven nights.'),
          episodeCount: 1,
          episodes: const [firstEpisode],
        );
        await tester.pump();

        expect(find.text('Seven nights.'), findsOneWidget);
        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);
        verify(() => readMetadata(['e1'])).called(1);
      });

      testWidgets('are read again, and hidden, once the thumbnail policy '
          'hides them', (tester) async {
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => [metadataFor('e1')]);

        await tester.pumpWidget(
          buildCoveredRow(seriesWith(const [firstEpisode])),
        );
        await tester.pump();
        expect(inCover('e1', coverImage(coverUrlOf('e1'))), findsOneWidget);

        ProviderScope.containerOf(
          tester.element(find.byType(SeriesDiscoveryRow)),
        ).read(_hideAllCoversProvider.notifier).hideAll();
        await tester.pump();
        await tester.pump();

        expect(inCover('e1', coverImage()), findsNothing);
        expect(find.text('Market one'), findsNothing);
        verify(() => readMetadata(['e1'])).called(2);
      });

      testWidgets('read metadata only for episodes the index has a cover '
          'for', (tester) async {
        when(
          () => readMetadata(['e1']),
        ).thenAnswer((_) async => [metadataFor('e1')]);

        await tester.pumpWidget(
          buildCoveredRow(
            seriesWith(const [
              firstEpisode,
              DiscoveredSeriesEpisode(number: 2, videoId: 'e2'),
            ]),
          ),
        );
        await tester.pump();

        verify(() => readMetadata(['e1'])).called(1);
      });
    });

    group('semantics', () {
      testWidgets('the header is one button named by its series', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await tester.pumpWidget(buildRow());
        await tester.pump();

        final header = tester.getSemantics(find.text('Night markets'));

        expect(header.label, contains('Night markets'));
        expect(header.label, contains('Six nights, six markets.'));
        expect(header.flagsCollection.isButton, isTrue);
        expect(
          header.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
        handle.dispose();
      });
    });

    group('keyboard', () {
      testWidgets('Tab reaches the header, then each episode, and Enter '
          'opens them', (tester) async {
        FocusManager.instance.highlightStrategy =
            FocusHighlightStrategy.alwaysTraditional;
        addTearDown(
          () => FocusManager.instance.highlightStrategy =
              FocusHighlightStrategy.automatic,
        );
        var openedSeries = 0;
        final openedEpisodes = <int>[];
        await tester.pumpWidget(
          buildRow(
            onOpenSeries: () => openedSeries++,
            onOpenEpisode: (episode) => openedEpisodes.add(episode.number),
          ),
        );

        for (var stop = 0; stop < 3; stop++) {
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        }
        await tester.pump();

        expect(openedSeries, 1);
        expect(openedEpisodes, [1, 2]);
      });
    });
  });
}
