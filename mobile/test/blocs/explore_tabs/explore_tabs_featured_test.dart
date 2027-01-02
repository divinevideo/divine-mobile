// ABOUTME: Tests for placing the server-configured featured tab in the
// ABOUTME: Explore tab order without shifting the user's selected tab.

import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:openvine/blocs/explore_tabs/explore_tabs_cubit.dart';

FeaturedTabConfig _featured() {
  return const FeaturedTabConfig(
    id: 'ft_a1b2c3d4',
    slug: 'featured-slug',
    label: {'default': 'Featured'},
    startsAt: null,
    endsAt: null,
    enabled: true,
    hasContent: true,
  );
}

void main() {
  group('ExploreTabsState featured tab', () {
    test('omits the tab entirely when none is configured', () {
      const state = ExploreTabsState();

      expect(state.tabNames, isNot(contains(exploreFeaturedTabName)));
    });

    test('puts Featured between Popular and Latest with no optional feeds', () {
      final state = ExploreTabsState(featuredTab: _featured());
      expect(state.tabNames.take(3), ['popular', 'featured', 'latest']);
    });

    test('a reserved campaign slot holds its position when it resolves', () {
      const state = ExploreTabsState(
        forYouAvailable: true,
        reserveFeaturedSlot: true,
      );
      expect(state.tabNames.take(4), [
        'for_you',
        'popular',
        'featured',
        'latest',
      ]);
      expect(state.copyWith(featuredTab: _featured()).tabNames, state.tabNames);
    });

    test('orders discovery feeds first with all optional tabs enabled', () {
      final state = ExploreTabsState(
        classicsAvailable: true,
        newCreatorsAvailable: true,
        forYouAvailable: true,
        appsAvailable: true,
        seriesAvailable: true,
        challengesAvailable: true,
        featuredTab: _featured(),
      );
      expect(state.tabNames, [
        'classics',
        'for_you',
        'popular',
        'featured',
        'latest',
        'categories',
        'lists',
        'series',
        'badges',
        'new',
        'apps',
        'challenges',
      ]);
    });

    test('counts the featured tab in the controller length', () {
      const without = ExploreTabsState();
      final with_ = ExploreTabsState(featuredTab: _featured());

      expect(with_.tabCount, equals(without.tabCount + 1));
    });

    test('keeps name lookup stable when the tab is added', () {
      const before = ExploreTabsState();
      final after = ExploreTabsState(
        featuredTab: _featured(),
      );

      // The user sitting on Lists must still resolve to Lists, not to the
      // tab that inherited its old index.
      final selected = before.nameForIndex(
        before.indexForName(exploreListsTabName),
      );
      expect(
        after.nameForIndex(after.indexForName(selected)),
        equals(exploreListsTabName),
      );
    });

    test('keeps name lookup stable when the tab is removed', () {
      final before = ExploreTabsState(
        featuredTab: _featured(),
      );
      const after = ExploreTabsState();

      final selected = before.nameForIndex(
        before.indexForName(exploreListsTabName),
      );
      expect(
        after.nameForIndex(after.indexForName(selected)),
        equals(exploreListsTabName),
      );
    });

    test('tracks the banner anchors past an inserted featured tab', () {
      final state = ExploreTabsState(
        featuredTab: _featured(),
      );

      expect(
        state.tabNames[state.indexForName(exploreLatestTabName)],
        equals(exploreLatestTabName),
      );
      expect(
        state.tabNames[state.indexForName(explorePopularTabName)],
        equals(explorePopularTabName),
      );
    });

    test('clearing the configuration removes the tab', () {
      final state = ExploreTabsState(featuredTab: _featured());

      expect(
        state.copyWith(clearFeaturedTab: true).tabNames,
        isNot(contains(exploreFeaturedTabName)),
      );
    });

    test('preserves the featured tab when another field changes', () {
      final state = ExploreTabsState(featuredTab: _featured());

      expect(
        state.copyWith(classicsAvailable: true).featuredTab,
        equals(state.featuredTab),
      );
    });
  });
}
