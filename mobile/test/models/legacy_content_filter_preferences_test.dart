// ABOUTME: Alias and unknown-state rules shared by all legacy policy readers.
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/legacy_content_filter_preferences.dart';

void main() {
  group(LegacyContentFilterPreferences, () {
    test('only integer old preference values map to adult choices', () {
      expect(
        LegacyContentFilterPreferences.adultPreference(0),
        ContentFilterPreference.show,
      );
      expect(
        LegacyContentFilterPreferences.adultPreference(1),
        ContentFilterPreference.warn,
      );
      expect(
        LegacyContentFilterPreferences.adultPreference(2),
        ContentFilterPreference.hide,
      );
      for (final invalid in [null, '0', 0.0, -1, 3]) {
        expect(LegacyContentFilterPreferences.adultPreference(invalid), isNull);
      }
    });
    for (final label in ContentLabel.values) {
      for (final key in {
        label.value,
        label.value.replaceAll('-', '_'),
        ' ${label.value.toUpperCase().replaceAll('-', ' ')} ',
      }) {
        test('recognizes $key as ${label.value}', () {
          final policy = LegacyContentFilterPreferences.decode(
            jsonEncode({key: 'hide'}),
          );
          expect(policy.choices, {label: ContentFilterPreference.hide});
          expect(policy.isReadable, isTrue);
          for (final invalid in [null, 42, true, 'invalid']) {
            final unreadable = LegacyContentFilterPreferences.decode(
              jsonEncode({key: invalid}),
            );
            expect(unreadable.unknown, {label});
            expect(unreadable.choices, isEmpty);
          }
        });
      }
    }

    test('recognizes named protocol aliases', () {
      for (final entry in {
        'sexual-content': ContentLabel.sexual,
        'pornography': ContentLabel.porn,
        'explicit': ContentLabel.porn,
        'graphic-violence': ContentLabel.graphicMedia,
        'gore': ContentLabel.graphicMedia,
        'nsfw': ContentLabel.nudity,
        'offensive': ContentLabel.hate,
        'hate-speech': ContentLabel.hate,
        'recreational-drug': ContentLabel.drugs,
        'weapon': ContentLabel.violence,
        'weapons': ContentLabel.violence,
        'medical': ContentLabel.other,
      }.entries) {
        final policy = LegacyContentFilterPreferences.decode(
          jsonEncode({entry.key: 'hide'}),
        );
        expect(policy.choices, {entry.value: ContentFilterPreference.hide});
      }
    });

    for (final reverse in [false, true]) {
      test('valid duplicates use the last choice (reverse: $reverse)', () {
        final policy = LegacyContentFilterPreferences.decode(
          jsonEncode(
            reverse
                ? {'Flashing Lights': 'hide', 'flashing-lights': 'show'}
                : {'flashing-lights': 'show', 'Flashing Lights': 'hide'},
          ),
        );
        expect(
          policy.choices[ContentLabel.flashingLights],
          reverse ? ContentFilterPreference.show : ContentFilterPreference.hide,
        );
        expect(policy.isReadable, isTrue);
      });

      test('an invalid duplicate remains unknown (reverse: $reverse)', () {
        final policy = LegacyContentFilterPreferences.decode(
          jsonEncode(
            reverse
                ? {'Flashing Lights': 'invalid', 'flashing-lights': 'hide'}
                : {'flashing-lights': 'hide', 'Flashing Lights': 'invalid'},
          ),
        );
        expect(
          policy.choices[ContentLabel.flashingLights],
          ContentFilterPreference.hide,
        );
        expect(policy.unknown, {ContentLabel.flashingLights});
      });
    }

    test('future keys are ignored without dropping known choices', () {
      final policy = LegacyContentFilterPreferences.decode(
        jsonEncode({
          'future-category': {'version': 2},
          'Flashing Lights': 'hide',
        }),
      );
      expect(policy.choices, {
        ContentLabel.flashingLights: ContentFilterPreference.hide,
      });
      expect(policy.isReadable, isTrue);
    });

    test('older adult defaults never resolve unknown saved categories', () {
      final broken = LegacyContentFilterPreferences.decode('{broken')
          .withAdultPreference(ContentFilterPreference.show);
      expect(broken.choices, isEmpty);
      expect(broken.unknown, ContentLabel.values.toSet());
      final partial = LegacyContentFilterPreferences.decode(
        '{"Flashing Lights":42,"nsfw":"hide"}',
      ).withAdultPreference(ContentFilterPreference.show);
      expect(partial.unknown, {ContentLabel.flashingLights});
      expect(
        partial.choices[ContentLabel.nudity],
        ContentFilterPreference.hide,
      );
      expect(
        partial.choices[ContentLabel.sexual],
        ContentFilterPreference.show,
      );
    });
  });
}
