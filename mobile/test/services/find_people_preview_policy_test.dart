// ABOUTME: Applies viewer preferences to every preview warning source.
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/find_people_preview_policy.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('evaluateFindPeoplePreviewLabels', () {
    late AgeVerificationService age;
    late ContentFilterService filters;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      age = AgeVerificationService(
        preferences: await SharedPreferences.getInstance(),
        currentPubkeyHex: () => '11' * 32,
      );
      await age.initialize();
      await age.setAdultContentVerified(true);
      filters = ContentFilterService(ageVerificationService: age);
      await filters.initialize();
    });
    tearDown(() => filters.dispose());
    test('applies every category preference to creator, trusted and server warnings', () async {
      for (final label in ContentLabel.values) {
        for (final preference in ContentFilterPreference.values) {
          await filters.setPreference(label, preference);
          final stored = filters.getPreference(label);
          final effective =
              label == ContentLabel.other &&
                  stored == ContentFilterPreference.show
              ? ContentFilterPreference.warn
              : stored;
          for (final source in ['creator', 'trusted', 'server']) {
            final result = evaluateFindPeoplePreviewLabels(
              creatorLabels: source == 'creator' ? [label.value] : [],
              trustedLabels: source == 'trusted' ? [label.value] : [],
              moderationLabels: source == 'server' ? [label.value] : [],
              filters: filters,
              isOwner: false,
            );
            expect(
              result.preference,
              effective,
              reason: '${label.value}/$source/${preference.name}',
            );
            if (effective == ContentFilterPreference.warn) {
              expect(result.warnLabels, contains(label.value));
            }
          }
        }
      }
    });
    test('bare warnings require a cover even when Other is Show', () async {
      await filters.setPreference(
        ContentLabel.other,
        ContentFilterPreference.show,
      );
      final result = evaluateFindPeoplePreviewLabels(
        creatorLabels: ['content-warning'],
        trustedLabels: [],
        moderationLabels: [],
        filters: filters,
        isOwner: false,
      );
      expect(result.preference, ContentFilterPreference.warn);
    });
    test('unknown warnings remain at least warn even when generic warnings are shown', () async {
      await filters.setPreference(
        ContentLabel.other,
        ContentFilterPreference.show,
      );
      final result = evaluateFindPeoplePreviewLabels(
        creatorLabels: ['new-warning'],
        trustedLabels: [],
        moderationLabels: [],
        filters: filters,
        isOwner: false,
      );
      expect(result.preference, ContentFilterPreference.warn);
      expect(result.warnLabels, ['content-warning']);
    });
    test('adult markers retain the age gate', () async {
      await age.setAdultContentVerified(false);
      final result = evaluateFindPeoplePreviewLabels(
        creatorLabels: ['adult'],
        trustedLabels: [],
        moderationLabels: [],
        filters: filters,
        isOwner: false,
      );
      expect(result.preference, ContentFilterPreference.hide);
    });
    test('hide dominates warn across independent sources', () async {
      await filters.setPreference(
        ContentLabel.profanity,
        ContentFilterPreference.warn,
      );
      await filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.hide,
      );
      final result = evaluateFindPeoplePreviewLabels(
        creatorLabels: ['profanity'],
        trustedLabels: ['flashing-lights'],
        moderationLabels: [],
        filters: filters,
        isOwner: false,
      );
      expect(result.preference, ContentFilterPreference.hide);
    });
    test(
      'age revocation is effective without writing category preferences',
      () async {
        await filters.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        final allowed = evaluateFindPeoplePreviewLabels(
          creatorLabels: ['nudity'],
          trustedLabels: [],
          moderationLabels: [],
          filters: filters,
          isOwner: false,
        );
        expect(allowed.preference, ContentFilterPreference.warn);
        await age.setAdultContentVerified(false);
        final revoked = evaluateFindPeoplePreviewLabels(
          creatorLabels: ['nudity'],
          trustedLabels: [],
          moderationLabels: [],
          filters: filters,
          isOwner: false,
        );
        expect(revoked.preference, ContentFilterPreference.hide);
      },
    );
  });
}
