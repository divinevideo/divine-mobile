import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/series_start_nudge_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group(SeriesStartNudgeStore, () {
    late SharedPreferences preferences;
    final owner = testPubkeyFromSeed(1);
    final other = testPubkeyFromSeed(2);

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    group('wasShown', () {
      test('is false for a series never nudged', () {
        final store = SeriesStartNudgeStore(preferences, owner: owner);

        expect(store.wasShown('series-a'), isFalse);
      });

      test('is true once the series is marked', () async {
        final store = SeriesStartNudgeStore(preferences, owner: owner);

        await store.markShown('series-a');

        expect(store.wasShown('series-a'), isTrue);
        expect(store.wasShown('series-b'), isFalse);
      });

      test("does not see another account's nudges", () async {
        await SeriesStartNudgeStore(
          preferences,
          owner: other,
        ).markShown('series-a');

        expect(
          SeriesStartNudgeStore(preferences, owner: owner).wasShown('series-a'),
          isFalse,
        );
      });
    });

    group('markShown', () {
      test('keeps each series once, most recent last', () async {
        final store = SeriesStartNudgeStore(preferences, owner: owner);

        await store.markShown('series-a');
        await store.markShown('series-b');
        await store.markShown('series-a');

        expect(
          preferences.getStringList(SeriesStartNudgeStore.storageKey(owner)),
          ['series-b', 'series-a'],
        );
      });

      test('forgets the oldest series past the cap', () async {
        await preferences.setStringList(
          SeriesStartNudgeStore.storageKey(owner),
          [for (var i = 0; i < SeriesStartNudgeStore.maxEntries; i++) 's$i'],
        );
        final store = SeriesStartNudgeStore(preferences, owner: owner);

        await store.markShown('newest');

        final kept = preferences.getStringList(
          SeriesStartNudgeStore.storageKey(owner),
        );
        expect(kept, hasLength(SeriesStartNudgeStore.maxEntries));
        expect(store.wasShown('s0'), isFalse);
        expect(store.wasShown('s1'), isTrue);
        expect(kept!.last, 'newest');
      });
    });
  });
}
