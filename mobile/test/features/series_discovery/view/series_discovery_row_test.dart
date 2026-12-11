// ABOUTME: Tests for one series row on Explore's Series tab: what screen
// ABOUTME: readers get from its header and episode covers.

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_row.dart';
import 'package:openvine/providers/user_profile_providers.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

final String _author = testPubkeyFromSeed(3);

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
