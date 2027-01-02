// ABOUTME: Verifies that Explore selections are local to one account.
// ABOUTME: Repeated controller notifications must not repeat storage writes.

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/explore_tab_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

void main() {
  group(ExploreTabPreference, () {
    final viewer = testPubkeyFromSeed(307);

    test(
      'changing tabs preserves warmup progress and other accounts',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        await ClassicsWarmup.enroll(prefs, viewer);
        final warmup = ClassicsWarmup(prefs, viewer);
        addTearDown(warmup.close);
        await warmup.recordView('first');
        final preference = ExploreTabPreference(prefs, viewer);
        expect(preference.warmingUp, isTrue);
        expect(preference.selected, isNull);

        await preference.select('lists');
        await preference.select('popular');

        expect(ExploreTabPreference(prefs, viewer).selected, 'popular');
        expect(ClassicsWarmup.activeViews(prefs, viewer), ['first']);
        final other = ExploreTabPreference(prefs, testPubkeyFromSeed(308));
        expect(other.selected, isNull);
        expect(other.warmingUp, isFalse);
      },
    );

    test('skips a duplicate controller notification', () async {
      final prefs = createMockSharedPreferences();
      final key = ExploreTabPreference.storageKey(viewer);
      when(() => prefs.getString(key)).thenReturn('lists');

      await ExploreTabPreference(prefs, viewer).select('lists');

      verifyNever(() => prefs.setString(any(), any()));
    });
  });
}
