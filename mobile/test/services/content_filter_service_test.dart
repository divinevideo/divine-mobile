import 'dart:convert';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

class _PreferenceNostrClient extends Mock implements NostrClient {}

void main() {
  group(ContentFilterService, () {
    late ContentFilterService service;
    late AgeVerificationService ageService;
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      ageService = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
        currentPubkeyHex: () => _testPubkey,
      );
      service = ContentFilterService(ageVerificationService: ageService);
    });

    group('initialization', () {
      test('initializes with default preferences', () async {
        await service.initialize();

        expect(service.isInitialized, isTrue);
        expect(
          service.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.getPreference(ContentLabel.violence),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.getPreference(ContentLabel.alcohol),
          equals(ContentFilterPreference.hide),
        );
      });

      test(
        'an unreadable bound journal cannot certify the projected defaults',
        () async {
          await preferences.setBool(
            ContentFilterService.filterMigratedStorageKey,
            true,
          );
          await preferences.setString(
            ContentFilterService.filterPrefsStorageKey,
            jsonEncode({'flashing-lights': 'hide'}),
          );
          const namespace = 'divine:test-filter-policy';
          const journal = 'account_state_${namespace}_${_testPubkey}_state';
          await preferences.setString(journal, '{unreadable');
          AccountStateRepository repository() => AccountStateRepository(
            nostrClient: _PreferenceNostrClient(),
            sharedPreferences: preferences,
            pubkey: _testPubkey,
            signer: () => LocalNostrSigner('1'.padLeft(64, '0')),
            namespace: namespace,
          );
          final damaged = repository();
          final store = AccountPreferenceStore(preferences);
          final boundFilters = ContentFilterService(
            ageVerificationService: ageService,
            accountPreferences: store,
          );
          addTearDown(() async {
            boundFilters.dispose();
            store.dispose();
            await damaged.close();
          });
          await store.bind(damaged);
          await boundFilters.initialize();
          // Rendering reads the bound account, whose unknown saved Hide has
          // fallen back to Warn, not the old device projection.
          expect(
            boundFilters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.warn,
          );
          expect(boundFilters.hasLoadedPreferences, isFalse);
          await damaged.setValue('app_locale', 'en');
          final reopened = repository();
          final reopenedStore = AccountPreferenceStore(preferences);
          final reopenedFilters = ContentFilterService(
            ageVerificationService: ageService,
            accountPreferences: reopenedStore,
          );
          addTearDown(() async {
            reopenedFilters.dispose();
            reopenedStore.dispose();
            await reopened.close();
          });
          await reopenedStore.bind(reopened);
          await reopenedFilters.initialize();
          expect(
            reopenedFilters.hasLoadedPreferences,
            isFalse,
            reason: 'quarantining unknown choices does not recover them',
          );
        },
      );

      test('a known empty bound account has loaded default policy', () async {
        final repository = AccountStateRepository(
          nostrClient: _PreferenceNostrClient(),
          sharedPreferences: preferences,
          pubkey: _testPubkey,
          signer: () => LocalNostrSigner('1'.padLeft(64, '0')),
          namespace: 'divine:test-filter-policy',
        );
        final store = AccountPreferenceStore(preferences);
        final filters = ContentFilterService(
          ageVerificationService: ageService,
          accountPreferences: store,
        );
        addTearDown(() async {
          filters.dispose();
          store.dispose();
          await repository.close();
        });
        await store.bind(repository);
        await filters.initialize();
        expect(filters.hasLoadedPreferences, isTrue);
        store.detach();
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isFalse);
        await store.bind(repository);
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isTrue);
      });

      test('only initializes once', () async {
        await service.initialize();
        await service.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.show,
        );
        await service.initialize(); // Should not reset

        expect(
          service.getPreference(ContentLabel.flashingLights),
          equals(ContentFilterPreference.show),
        );
      });

      test('keeps valid saved entries after an invalid one, without '
          'reporting the saved policy as loaded', () async {
        await preferences.setString(
          ContentFilterService.filterPrefsStorageKey,
          jsonEncode({'violence': 'bogus', 'spoiler': 'hide'}),
        );

        await service.initialize();

        expect(service.isInitialized, isTrue);
        expect(
          service.getPreference(ContentLabel.spoiler),
          equals(ContentFilterPreference.hide),
        );
        expect(service.hasLoadedPreferences, isFalse);
      });

      test('does not save over an unreadable entry, so the next load is '
          'still not reported as loaded', () async {
        await preferences.setBool(
          ContentFilterService.filterMigratedStorageKey,
          true,
        );
        final stored = jsonEncode({'spoiler': 'invalid', 'violence': 'show'});
        await preferences.setString(
          ContentFilterService.filterPrefsStorageKey,
          stored,
        );

        await service.initialize();

        expect(
          service.getPreference(ContentLabel.violence),
          equals(ContentFilterPreference.hide),
        );
        expect(
          preferences.getString(ContentFilterService.filterPrefsStorageKey),
          equals(stored),
        );
        final reloaded = ContentFilterService(
          ageVerificationService: ageService,
        );
        await reloaded.initialize();
        expect(reloaded.hasLoadedPreferences, isFalse);
      });
    });

    group('default preferences', () {
      test('adult categories default to hide', () async {
        await service.initialize();

        for (final label in ContentFilterService.adultCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should default to hide',
          );
        }
      });

      test('always-filtered categories default to hide', () async {
        await service.initialize();

        for (final label in ContentFilterService.alwaysFilteredCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should always filter out',
          );
        }
      });

      test('visible categories default to warn', () async {
        await service.initialize();
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);

        for (final label in [
          ContentLabel.alcohol,
          ContentLabel.tobacco,
          ContentLabel.gambling,
          ContentLabel.profanity,
          ContentLabel.flashingLights,
          ContentLabel.spoiler,
          ContentLabel.misleading,
        ]) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.warn),
            reason: '${label.displayName} should default to warn',
          );
        }
      });

      test(
        'Sensitive Content defaults to warn before age verification',
        () async {
          await service.initialize();

          expect(
            service.getPreference(ContentLabel.other),
            equals(ContentFilterPreference.warn),
          );
        },
      );

      test('adult categories default to hide even when age verified', () async {
        await service.initialize();
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);

        for (final label in ContentFilterService.adultCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason:
                '${label.displayName} should stay hidden until the user '
                'opts in via Content Filters',
          );
        }
      });
    });

    group('setPreference', () {
      test('updates preference for a category', () async {
        await service.initialize();

        await service.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.hide,
        );

        expect(
          service.getPreference(ContentLabel.flashingLights),
          equals(ContentFilterPreference.hide),
        );
      });

      test('cannot change always-filtered categories away from hide', () async {
        await service.initialize();

        await service.setPreference(
          ContentLabel.porn,
          ContentFilterPreference.show,
        );

        expect(
          service.getPreference(ContentLabel.porn),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.allPreferences[ContentLabel.porn],
          equals(ContentFilterPreference.hide),
        );
      });

      test('persists preference across instances', () async {
        await service.initialize();
        await service.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.warn,
        );

        // Create new instance
        final newService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await newService.initialize();

        expect(
          newService.getPreference(ContentLabel.flashingLights),
          equals(ContentFilterPreference.warn),
        );
      });
    });

    group('reloadFromStorage', () {
      test('restores defaults once the stored preferences are cleared, '
          'publishing unavailable then loaded policy', () async {
        await service.initialize();
        await service.setPreference(
          ContentLabel.spoiler,
          ContentFilterPreference.hide,
        );
        final readiness = <bool>[];
        final subscription = service.preferenceReadinessChanges.listen(
          readiness.add,
        );
        addTearDown(subscription.cancel);
        var notifications = 0;
        service.addListener(() => notifications++);

        await preferences.remove(ContentFilterService.filterPrefsStorageKey);
        await service.reloadFromStorage();

        expect(
          service.getPreference(ContentLabel.spoiler),
          equals(ContentFilterPreference.warn),
        );
        expect(readiness, [false, true]);
        expect(notifications, 1);
      });

      test(
        'publishes readiness even when stored preferences are unchanged',
        () async {
          final readiness = <bool>[];
          final subscription = service.preferenceReadinessChanges.listen(
            readiness.add,
          );
          addTearDown(subscription.cancel);
          var notifications = 0;
          service.addListener(() => notifications++);

          await service.reloadFromStorage();

          expect(
            service.getPreference(ContentLabel.spoiler),
            equals(ContentFilterPreference.warn),
          );
          expect(readiness, [true, false, true]);
          expect(notifications, 0);
        },
      );
    });

    group('age gate enforcement', () {
      test('adult categories locked to hide when not age verified', () async {
        await ageService.initialize();
        await service.initialize();

        // Not verified - should be locked
        expect(ageService.isAdultContentVerified, isFalse);
        expect(
          service.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.getPreference(ContentLabel.sexual),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.getPreference(ContentLabel.porn),
          equals(ContentFilterPreference.hide),
        );
      });

      test(
        'cannot set adult category to show without age verification',
        () async {
          await ageService.initialize();
          await service.initialize();

          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );

          // Should still be hide since not age verified
          expect(
            service.getPreference(ContentLabel.nudity),
            equals(ContentFilterPreference.hide),
          );
        },
      );

      test(
        'an unverified show choice does not take effect once the viewer '
        'verifies their age',
        () async {
          await ageService.initialize();
          await service.initialize();

          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );
          await ageService.setAdultContentVerified(true);

          expect(ageService.isAdultContentVerified, isTrue);
          expect(
            service.getPreference(ContentLabel.nudity),
            equals(ContentFilterPreference.hide),
          );
          final reloaded = ContentFilterService(
            ageVerificationService: ageService,
          );
          addTearDown(reloaded.dispose);
          await reloaded.initialize();
          expect(
            reloaded.getPreference(ContentLabel.nudity),
            equals(ContentFilterPreference.hide),
          );
        },
      );

      test('can set adult category to show when age verified', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );

        expect(
          service.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.show),
        );
      });

      test(
        'locks alcohol tobacco profanity and gambling when not age verified',
        () async {
          await ageService.initialize();
          await service.initialize();

          for (final label in [
            ContentLabel.alcohol,
            ContentLabel.tobacco,
            ContentLabel.profanity,
            ContentLabel.gambling,
          ]) {
            expect(
              service.getPreference(label),
              equals(ContentFilterPreference.hide),
              reason: '${label.displayName} should be hidden until verified',
            );

            await service.setPreference(label, ContentFilterPreference.show);

            expect(
              service.getPreference(label),
              equals(ContentFilterPreference.hide),
              reason: '${label.displayName} should reject unverified changes',
            );
          }
        },
      );

      test('visible non-adult categories not affected by age gate', () async {
        await ageService.initialize();
        await service.initialize();

        await service.setPreference(
          ContentLabel.flashingLights,
          ContentFilterPreference.show,
        );

        expect(
          service.getPreference(ContentLabel.flashingLights),
          equals(ContentFilterPreference.show),
        );
      });
    });

    group('getCreatorSelfLabelPreference', () {
      setUp(() async {
        await ageService.initialize();
        await service.initialize();
      });

      test('keeps ordinary creator labels behind a warning before adult '
          'self-attestation', () {
        expect(ageService.isAdultContentVerified, isFalse);

        for (final label in ContentFilterService.ageRestrictedCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '$label must hide for other viewers',
          );
          expect(
            service.getCreatorSelfLabelPreference(label, isOwner: true),
            equals(
              ContentFilterService.adultCategories.contains(label) ||
                      label == ContentLabel.drugs
                  ? ContentFilterPreference.hide
                  : ContentFilterPreference.warn,
            ),
            reason: '$label did not preserve the creator age boundary',
          );
        }
      });

      test(
        'adult attestation does not remove an ordinary creator video',
        () async {
          final before = {
            for (final label in ContentFilterService.ageRestrictedCategories)
              label: service.getCreatorSelfLabelPreference(
                label,
                isOwner: true,
              ),
          };
          expect(before[ContentLabel.profanity], ContentFilterPreference.warn);
          expect(before[ContentLabel.porn], ContentFilterPreference.hide);
          await ageService.setAdultContentVerified(true);
          await service.unlockAdultCategories();
          for (final label in ContentFilterService.ageRestrictedCategories) {
            final after = service.getCreatorSelfLabelPreference(
              label,
              isOwner: true,
            );
            if (before[label] != ContentFilterPreference.hide) {
              expect(
                after,
                isNot(ContentFilterPreference.hide),
                reason: '$label',
              );
            }
          }
          expect(
            service.getCreatorSelfLabelPreference(
              ContentLabel.porn,
              isOwner: true,
            ),
            ContentFilterPreference.hide,
          );
        },
      );

      test('keeps every age-restricted owner label hidden for a protected '
          'minor even with stored adult self-attestation', () async {
        SharedPreferences.setMockInitialValues({
          'adult_content_verified_$_testPubkey': true,
        });
        final minorAgeService = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: await SharedPreferences.getInstance(),
          currentPubkeyHex: () => _testPubkey,
          isProtectedMinor: () => true,
        );
        final minorFilter = ContentFilterService(
          ageVerificationService: minorAgeService,
        );
        await minorAgeService.initialize();
        await minorFilter.initialize();

        expect(minorAgeService.isAdultContentVerified, isFalse);
        for (final label in ContentFilterService.ageRestrictedCategories) {
          expect(
            minorFilter.getCreatorSelfLabelPreference(label, isOwner: true),
            ContentFilterPreference.hide,
            reason: '$label bypassed the protected-minor restriction',
          );
        }
      });

      test('adult owner choices remain hide, warn or show for every '
          'configurable age-restricted category', () async {
        await ageService.setAdultContentVerified(true);
        for (final label in ContentFilterService.ageRestrictedCategories) {
          if (ContentFilterService.alwaysFilteredCategories.contains(label)) {
            continue;
          }
          for (final preference in ContentFilterPreference.values) {
            await service.setPreference(label, preference);
            expect(
              service.getCreatorSelfLabelPreference(label, isOwner: true),
              preference,
              reason: '$label ignored the adult owner preference',
            );
          }
        }
      });

      test('keeps non-age-restricted owner self-labels behind a warning', () {
        expect(
          service.getCreatorSelfLabelPreference(
            ContentLabel.violence,
            isOwner: true,
          ),
          ContentFilterPreference.warn,
        );
      });

      test('drug use is hidden until an adult explicitly chooses a '
          'preference', () async {
        expect(
          service.getPreference(ContentLabel.drugs),
          ContentFilterPreference.hide,
        );
        await ageService.setAdultContentVerified(true);
        await service.unlockAdultCategories();
        expect(
          service.getPreference(ContentLabel.drugs),
          ContentFilterPreference.hide,
        );
        for (final preference in ContentFilterPreference.values) {
          await service.setPreference(ContentLabel.drugs, preference);
          expect(service.getPreference(ContentLabel.drugs), preference);
          expect(
            service.getCreatorSelfLabelPreference(
              ContentLabel.drugs,
              isOwner: true,
            ),
            preference,
          );
        }
        await ageService.setAdultContentVerified(false);
        expect(
          service.getPreference(ContentLabel.drugs),
          ContentFilterPreference.hide,
        );
      });

      test('keeps hiding the same labels for every other viewer', () {
        for (final label in [
          ContentLabel.nudity,
          ContentLabel.alcohol,
          ContentLabel.drugs,
        ]) {
          expect(
            service.getCreatorSelfLabelPreference(label, isOwner: false),
            equals(ContentFilterPreference.hide),
            reason: '$label stopped hiding for a non-owner',
          );
        }
      });

      test(
        'leaves show and warn preferences untouched for the owner',
        () async {
          await service.setPreference(
            ContentLabel.flashingLights,
            ContentFilterPreference.show,
          );

          expect(
            service.getCreatorSelfLabelPreference(
              ContentLabel.flashingLights,
              isOwner: true,
            ),
            equals(ContentFilterPreference.show),
          );
          expect(
            service.getCreatorSelfLabelPreference(
              ContentLabel.spoiler,
              isOwner: true,
            ),
            equals(ContentFilterPreference.warn),
          );
        },
      );
    });

    group('getPreferenceForLabels', () {
      test('treats labels that name no category as nudity (#1854)', () async {
        await service.initialize();

        final result = service.getPreferenceForLabels(['unknown-label']);
        expect(result, equals(ContentFilterPreference.hide));
      });

      test('lets a label it knows decide beside one it does not', () async {
        await service.initialize();

        final result = service.getPreferenceForLabels([
          'unknown-label',
          'flashing-lights',
        ]);
        expect(result, equals(ContentFilterPreference.warn));
      });

      test('returns show for empty list', () async {
        await service.initialize();

        final result = service.getPreferenceForLabels([]);
        expect(result, equals(ContentFilterPreference.show));
      });

      test('returns most restrictive preference', () async {
        await service.initialize();

        // flashing-lights=warn, misleading=warn -> should return warn
        final result = service.getPreferenceForLabels([
          'flashing-lights',
          'misleading',
        ]);
        expect(result, equals(ContentFilterPreference.warn));
      });

      test('returns hide when any label is hide', () async {
        await service.initialize();

        // alcohol=hide while unverified, nudity=hide -> should return hide
        final result = service.getPreferenceForLabels(['alcohol', 'nudity']);
        expect(result, equals(ContentFilterPreference.hide));
      });

      test(
        'always-filtered labels return hide regardless of stored value',
        () async {
          await service.initialize();

          await service.setPreference(
            ContentLabel.aiGenerated,
            ContentFilterPreference.warn,
          );

          final result = service.getPreferenceForLabels(['ai-generated']);
          expect(result, equals(ContentFilterPreference.hide));
        },
      );
    });

    group('lockAdultCategories', () {
      test('resets all age-restricted categories to hide', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        // Set adult categories to show (allowed when verified)
        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );
        await service.setPreference(
          ContentLabel.sexual,
          ContentFilterPreference.warn,
        );
        await service.setPreference(
          ContentLabel.alcohol,
          ContentFilterPreference.show,
        );
        await service.setPreference(
          ContentLabel.gambling,
          ContentFilterPreference.warn,
        );

        // Lock them back
        await service.lockAdultCategories();

        for (final label in ContentFilterService.ageRestrictedCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should be locked to hide',
          );
        }
      });
    });

    group('unlockAdultCategories', () {
      test('non-adult age-restricted categories default to warn after '
          'verification while adult categories stay hidden', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        for (final label in [
          ContentLabel.alcohol,
          ContentLabel.tobacco,
          ContentLabel.profanity,
          ContentLabel.gambling,
        ]) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.warn),
            reason: '${label.displayName} should default to warn',
          );
        }
        for (final label in ContentFilterService.adultCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should stay hidden',
          );
        }
      });

      test('promotes locked non-adult categories back to warn but leaves '
          'adult categories hidden', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.lockAdultCategories();
        await service.unlockAdultCategories();

        for (final label in [
          ContentLabel.alcohol,
          ContentLabel.tobacco,
          ContentLabel.profanity,
          ContentLabel.gambling,
        ]) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.warn),
            reason: '${label.displayName} should be promoted from hide to warn',
          );
        }
        for (final label in ContentFilterService.adultCategories) {
          expect(
            service.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} requires explicit opt-in',
          );
        }
      });

      test('does not overwrite an existing warn preference', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        // User had previously set nudity to warn
        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );

        await service.unlockAdultCategories();

        expect(
          service.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.warn),
        );
      });

      test('does not overwrite an existing show preference', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        // User had previously set sexual to show
        await service.setPreference(
          ContentLabel.sexual,
          ContentFilterPreference.show,
        );

        await service.unlockAdultCategories();

        expect(
          service.getPreference(ContentLabel.sexual),
          equals(ContentFilterPreference.show),
        );
      });

      test('only promotes hide categories, leaves others intact', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        // Explicitly set nudity to show, leave the others at hide
        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );

        await service.unlockAdultCategories();

        // nudity was already show — must not be changed
        expect(
          service.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.show),
        );
        // sexual is an adult category: unlock never promotes it, so it
        // stays hidden until the user opts in. Pornography remains locked
        // to hide because it is always filtered out.
        expect(
          service.getPreference(ContentLabel.sexual),
          equals(ContentFilterPreference.hide),
        );
        expect(
          service.getPreference(ContentLabel.porn),
          equals(ContentFilterPreference.hide),
        );
      });

      test('persists unlocked preferences across instances', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.unlockAdultCategories();

        final newAgeService = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => _testPubkey,
        );
        await newAgeService.initialize();
        final newService = ContentFilterService(
          ageVerificationService: newAgeService,
        );
        await newService.initialize();

        // age-verified so the gate is lifted; persisted warn should be visible
        await newAgeService.setAdultContentVerified(true);
        for (final label in [
          ContentLabel.alcohol,
          ContentLabel.tobacco,
          ContentLabel.profanity,
          ContentLabel.gambling,
        ]) {
          expect(
            newService.getPreference(label),
            equals(ContentFilterPreference.warn),
            reason: '${label.displayName} should survive restart',
          );
        }
        for (final label in ContentFilterService.adultCategories) {
          expect(
            newService.getPreference(label),
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should stay hidden after restart',
          );
        }
      });

      test('adultPlaybackPreference stays hide after unlock until the user '
          'opts in', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.unlockAdultCategories();

        expect(
          service.adultPlaybackPreference,
          equals(ContentFilterPreference.hide),
        );
      });

      test('adultPlaybackPreference is warn after an explicit per-category '
          'opt-in', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );
        await service.setPreference(
          ContentLabel.sexual,
          ContentFilterPreference.warn,
        );

        expect(
          service.adultPlaybackPreference,
          equals(ContentFilterPreference.warn),
        );
      });

      test('adultPlaybackPreference stays hide until every configurable adult '
          'category is opted in', () async {
        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        await service.initialize();

        await service.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.warn,
        );

        expect(
          service.adultPlaybackPreference,
          equals(ContentFilterPreference.hide),
        );
      });
    });

    group('adultPlaybackPreference', () {
      test('returns hide when adult categories are locked', () async {
        await ageService.initialize();
        await service.initialize();

        expect(
          service.adultPlaybackPreference,
          equals(ContentFilterPreference.hide),
        );
      });

      test(
        'returns show when configurable adult categories are set to show',
        () async {
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await service.initialize();

          for (final label in [ContentLabel.nudity, ContentLabel.sexual]) {
            await service.setPreference(label, ContentFilterPreference.show);
          }

          expect(
            service.adultPlaybackPreference,
            equals(ContentFilterPreference.show),
          );
        },
      );

      test(
        'returns warn when opted-in adult categories have mixed non-hide '
        'preferences',
        () async {
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await service.initialize();

          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );
          await service.setPreference(
            ContentLabel.sexual,
            ContentFilterPreference.warn,
          );
          await service.setPreference(
            ContentLabel.porn,
            ContentFilterPreference.hide,
          );

          expect(
            service.adultPlaybackPreference,
            equals(ContentFilterPreference.warn),
          );
        },
      );

      test(
        'returns hide when any configurable adult category remains hidden',
        () async {
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await service.initialize();

          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );

          expect(
            service.adultPlaybackPreference,
            equals(ContentFilterPreference.hide),
          );
        },
      );
    });

    group('allPreferences', () {
      test('returns unmodifiable map of all preferences', () async {
        await service.initialize();

        final prefs = service.allPreferences;

        // Should have entries for all labels except other
        expect(prefs.length, greaterThanOrEqualTo(17));
        expect(
          () => (prefs as Map)[ContentLabel.nudity] =
              ContentFilterPreference.show,
          throwsUnsupportedError,
        );
      });

      test('reports always-filtered categories as hide', () async {
        await service.initialize();

        for (final label in ContentFilterService.alwaysFilteredCategories) {
          expect(
            service.allPreferences[label],
            equals(ContentFilterPreference.hide),
            reason: '${label.displayName} should be stored as hide',
          );
        }
      });
    });

    group('adult media cache invalidation', () {
      test(
        'clears caches when passive adult thumbnail access is revoked',
        () async {
          var clearCount = 0;
          ageService = AgeVerificationService(
            hasProtectedMinorClearance: () => true,
            preferences: preferences,
            currentPubkeyHex: () => _testPubkey,
          );
          service = ContentFilterService(
            ageVerificationService: ageService,
            onAdultMediaAccessRevoked: () async {
              clearCount++;
            },
          );
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await service.initialize();
          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.show,
          );
          await service.setPreference(
            ContentLabel.sexual,
            ContentFilterPreference.show,
          );
          expect(service.adultPlaybackPreference, ContentFilterPreference.show);

          await service.setPreference(
            ContentLabel.nudity,
            ContentFilterPreference.warn,
          );

          expect(clearCount, equals(1));
        },
      );

      test(
        'does not clear caches for unrelated content-filter changes',
        () async {
          var clearCount = 0;
          service = ContentFilterService(
            ageVerificationService: ageService,
            onAdultMediaAccessRevoked: () async {
              clearCount++;
            },
          );
          await ageService.initialize();
          await ageService.setAdultContentVerified(true);
          await service.initialize();

          await service.setPreference(
            ContentLabel.flashingLights,
            ContentFilterPreference.show,
          );

          expect(clearCount, isZero);
        },
      );
    });

    group('migration from old preferences', () {
      test(
        'overwrites stale stored preferences for always-filtered categories',
        () async {
          SharedPreferences.setMockInitialValues({
            'content_filter_prefs':
                '{"violence":"warn","ai-generated":"show",'
                '"porn":"show"}',
          });

          final migrationService = ContentFilterService(
            ageVerificationService: ageService,
          );
          await migrationService.initialize();

          for (final label in [
            ContentLabel.violence,
            ContentLabel.aiGenerated,
            ContentLabel.porn,
          ]) {
            expect(
              migrationService.getPreference(label),
              equals(ContentFilterPreference.hide),
            );
            expect(
              migrationService.allPreferences[label],
              equals(ContentFilterPreference.hide),
            );
          }

          final prefs = await SharedPreferences.getInstance();
          final persisted = jsonDecode(
            prefs.getString('content_filter_prefs')!,
          ) as Map<String, dynamic>;
          expect(persisted['violence'], equals('hide'));
          expect(persisted['ai-generated'], equals('hide'));
          expect(persisted['porn'], equals('hide'));
        },
      );

      test('migrates alwaysShow to show for adult categories', () async {
        SharedPreferences.setMockInitialValues({
          // Legacy playback preference "alwaysShow" = index 0
          'adult_content_preference': 0,
        });

        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        final migrationService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await migrationService.initialize();

        // After migration, adult categories should be show
        // (but only visible when age-verified)
        expect(
          migrationService.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.show),
        );
      });

      test('persists migrated adult categories across restart', () async {
        SharedPreferences.setMockInitialValues({
          // Legacy playback preference "alwaysShow" = index 0
          'adult_content_preference': 0,
        });

        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        final migrationService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await migrationService.initialize();

        final restartedAgeService = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => _testPubkey,
        );
        await restartedAgeService.initialize();
        final restartedService = ContentFilterService(
          ageVerificationService: restartedAgeService,
        );
        await restartedService.initialize();

        for (final label in [ContentLabel.nudity, ContentLabel.sexual]) {
          expect(
            restartedService.getPreference(label),
            equals(ContentFilterPreference.show),
            reason: '${label.displayName} should survive restart',
          );
        }
        expect(
          restartedService.getPreference(ContentLabel.porn),
          equals(ContentFilterPreference.hide),
        );
      });

      test(
        'preserves existing adult category preferences during migration',
        () async {
          SharedPreferences.setMockInitialValues({
            // Legacy playback preference "alwaysShow" = index 0
            'adult_content_preference': 0,
            'content_filter_prefs':
                '{"nudity":"hide","sexual":"warn","violence":"hide"}',
          });

          await ageService.initialize();
          await ageService.setAdultContentVerified(true);

          final migrationService = ContentFilterService(
            ageVerificationService: ageService,
          );
          await migrationService.initialize();

          expect(
            migrationService.getPreference(ContentLabel.nudity),
            equals(ContentFilterPreference.hide),
          );
          expect(
            migrationService.getPreference(ContentLabel.sexual),
            equals(ContentFilterPreference.warn),
          );
          expect(
            migrationService.getPreference(ContentLabel.porn),
            equals(ContentFilterPreference.hide),
          );
          expect(
            migrationService.getPreference(ContentLabel.violence),
            equals(ContentFilterPreference.hide),
          );
        },
      );

      test('migrates askEachTime to warn for adult categories', () async {
        SharedPreferences.setMockInitialValues({
          // Legacy playback preference "askEachTime" = index 1
          'adult_content_preference': 1,
        });

        await ageService.initialize();
        await ageService.setAdultContentVerified(true);
        final migrationService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await migrationService.initialize();

        expect(
          migrationService.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.warn),
        );
      });

      test('migrates neverShow to hide for adult categories', () async {
        SharedPreferences.setMockInitialValues({
          // Legacy playback preference "neverShow" = index 2
          'adult_content_preference': 2,
        });

        final migrationService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await migrationService.initialize();

        expect(
          migrationService.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.hide),
        );
      });

      test('only migrates once', () async {
        SharedPreferences.setMockInitialValues({
          'adult_content_preference': 0, // alwaysShow
        });

        await ageService.initialize();
        await ageService.setAdultContentVerified(true);

        // First initialization migrates
        final firstService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await firstService.initialize();

        // Change preference after migration
        await firstService.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.hide,
        );

        // Second initialization should NOT re-migrate
        final secondService = ContentFilterService(
          ageVerificationService: ageService,
        );
        await secondService.initialize();

        expect(
          secondService.getPreference(ContentLabel.nudity),
          equals(ContentFilterPreference.hide),
        );
      });
    });

    group('blank warning labels', () {
      test('namesNoCategory ignores empty and whitespace-only values', () {
        expect(ContentLabel.namesNoCategory(const []), isFalse);
        expect(ContentLabel.namesNoCategory(const ['', '   ']), isFalse);
        expect(
          ContentLabel.namesNoCategory(const ['  ', 'custom-warning']),
          isTrue,
        );
        expect(ContentLabel.namesNoCategory(const ['  ', 'nudity']), isFalse);
      });

      test(
        'getPreferenceForLabels returns show for blank-only labels',
        () async {
          await service.initialize();

          expect(
            service.getPreferenceForLabels(const ['', '   ']),
            equals(ContentFilterPreference.show),
          );
        },
      );
    });
  });
}
