// ABOUTME: Real provider bindings preserve policy through both hydration orders.
// ABOUTME: Old adult choices, unknown aliases and explicit resets survive restart.
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Client extends Mock implements NostrClient {}

class _Session extends NostrSession {
  _Session(this.initial);
  final NostrSessionReadiness initial;
  @override
  NostrSessionReadiness build() => initial;
}

final _signer = LocalNostrSigner('1'.padLeft(64, '0'));
late String _owner;

class _HydratedPolicy {
  _HydratedPolicy(this.container, this.filters, this.beforeIdentityAdult);
  final ProviderContainer container;
  final ContentFilterService filters;
  final ContentFilterPreference? beforeIdentityAdult;
  bool _closed = false;

  AccountPreferenceStore get store =>
      container.read(accountPreferenceStoreProvider);

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    await container.read(accountStateWriteBarrierProvider).stop(_owner);
    container.dispose();
    await pumpEventQueue();
  }
}

Future<_HydratedPolicy> _open(
  SharedPreferences prefs, {
  required bool identityFirst,
}) async {
  final client = _Client();
  when(() => client.signer).thenReturn(_signer);
  final age = AgeVerificationService(
    hasProtectedMinorClearance: () => true,
    preferences: prefs,
    currentPubkeyHex: () => _owner,
  );
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      nostrServiceProvider.overrideWithValue(client),
      ageVerificationServiceProvider.overrideWithValue(age),
      nostrSessionProvider.overrideWith(
        () => _Session(
          identityFirst
              ? NostrSessionReadiness.identityKnown(pubkey: _owner)
              : const NostrSessionReadiness.signedOut(),
        ),
      ),
    ],
  );
  ContentFilterService filters;
  ContentFilterPreference? beforeIdentityAdult;
  if (identityFirst) {
    container.listen(accountPreferenceSyncProvider, (_, _) {});
    await pumpEventQueue();
    filters = container.read(contentFilterServiceProvider);
    await filters.initialize();
  } else {
    filters = container.read(contentFilterServiceProvider);
    await filters.initialize();
    beforeIdentityAdult = filters.getPreference(ContentLabel.nudity);
    container
        .read(nostrSessionProvider.notifier)
        .update(
          NostrSessionReadiness.identityKnown(pubkey: _owner),
        );
    container.listen(accountPreferenceSyncProvider, (_, _) {});
  }
  await pumpEventQueue();
  return _HydratedPolicy(container, filters, beforeIdentityAdult);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    _owner = (await _signer.getPublicKey())!;
  });

  Future<SharedPreferences> source(String? raw, {int? oldAdult}) async {
    SharedPreferences.setMockInitialValues({
      'current_user_pubkey_hex': _owner,
      AccountPreferenceStore.projectionOwnerStorageKey: _owner,
      'adult_content_verified_$_owner': true,
      ContentFilterService.filterPrefsStorageKey: ?raw,
      ContentFilterService.legacyAdultContentPreferenceStorageKey: ?oldAdult,
      if (oldAdult == null) ContentFilterService.filterMigratedStorageKey: true,
    });
    return SharedPreferences.getInstance();
  }

  group('content policy provider hydration', () {
    for (final identityFirst in [false, true]) {
      for (final oldAdult in [0, 1, 2]) {
        for (final hasDocument in [false, true]) {
          test(
            'valid old preference $oldAdult survives identityFirst=$identityFirst document=$hasDocument',
            () async {
              final prefs = await source(
                hasDocument
                    ? jsonEncode({
                        'Flashing Lights': 'hide',
                        'future-category': {'version': 2},
                      })
                    : null,
                oldAdult: oldAdult,
              );
              final bound = await _open(prefs, identityFirst: identityFirst);
              addTearDown(bound.close);
              expect(bound.filters.hasLoadedPreferences, isTrue);
              expect(
                bound.filters.getPreference(ContentLabel.flashingLights),
                hasDocument
                    ? ContentFilterPreference.hide
                    : ContentFilterPreference.warn,
              );
              expect(
                bound.filters.getPreference(ContentLabel.nudity),
                ContentFilterPreference.values[oldAdult],
              );
              expect(
                bound.filters.getPreference(ContentLabel.porn),
                ContentFilterPreference.hide,
              );
            },
          );
        }
      }

      for (final reverse in [false, true]) {
        test(
          'unknown duplicate cannot seed its own recovery; identityFirst=$identityFirst reverse=$reverse',
          () async {
            final values = reverse
                ? {
                    'Flashing Lights': 'invalid',
                    'flashing-lights': 'hide',
                    'spoiler': 'hide',
                  }
                : {
                    'flashing-lights': 'hide',
                    'Flashing Lights': 'invalid',
                    'spoiler': 'hide',
                  };
            final prefs = await source(jsonEncode(values), oldAdult: 0);
            final first = await _open(prefs, identityFirst: identityFirst);
            addTearDown(first.close);
            expect(first.filters.hasLoadedPreferences, isFalse);
            expect(
              first.filters.getPreference(ContentLabel.flashingLights),
              ContentFilterPreference.hide,
            );
            expect(
              first.filters.getPreference(ContentLabel.spoiler),
              ContentFilterPreference.hide,
            );
            expect(
              first.filters.getPreference(ContentLabel.nudity),
              ContentFilterPreference.show,
            );
            await first.store.write('app_locale', 'fr');
            await pumpEventQueue();
            expect(first.filters.hasLoadedPreferences, isFalse);
            await first.close();
            final partial = await _open(prefs, identityFirst: !identityFirst);
            addTearDown(partial.close);
            expect(partial.filters.hasLoadedPreferences, isFalse);
            expect(
              partial.filters.getPreference(ContentLabel.flashingLights),
              ContentFilterPreference.hide,
            );
            expect(
              partial.filters.getPreference(ContentLabel.nudity),
              ContentFilterPreference.show,
            );
            await partial.filters.setPreference(
              ContentLabel.flashingLights,
              ContentFilterPreference.warn,
            );
            await pumpEventQueue();
            expect(partial.filters.hasLoadedPreferences, isTrue);
            expect(
              partial.filters.getPreference(ContentLabel.nudity),
              ContentFilterPreference.show,
            );
            await partial.close();
            final restarted = await _open(prefs, identityFirst: false);
            addTearDown(restarted.close);
            expect(restarted.beforeIdentityAdult, ContentFilterPreference.show);
            expect(restarted.filters.hasLoadedPreferences, isTrue);
            expect(
              restarted.filters.getPreference(ContentLabel.flashingLights),
              ContentFilterPreference.warn,
            );
            expect(
              restarted.filters.getPreference(ContentLabel.spoiler),
              ContentFilterPreference.hide,
            );
          },
        );
      }

      test(
        'partial/full recovery and restart cannot replay old Show; identityFirst=$identityFirst',
        () async {
          final prefs = await source('{"flashing-lights":"hide",', oldAdult: 0);
          final first = await _open(prefs, identityFirst: identityFirst);
          addTearDown(first.close);
          expect(first.filters.hasLoadedPreferences, isFalse);
          await first.filters.setPreference(
            ContentLabel.flashingLights,
            ContentFilterPreference.warn,
          );
          await pumpEventQueue();
          expect(first.filters.hasLoadedPreferences, isFalse);
          await first.close();
          final partial = await _open(prefs, identityFirst: !identityFirst);
          addTearDown(partial.close);
          expect(partial.filters.hasLoadedPreferences, isFalse);
          expect(
            partial.filters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.warn,
          );
          await partial.store.writeValues({
            for (final label in ContentLabel.values)
              'content_filter/${label.value}': null,
          });
          await pumpEventQueue();
          expect(partial.filters.hasLoadedPreferences, isTrue);
          expect(
            partial.filters.getPreference(ContentLabel.nudity),
            ContentFilterPreference.hide,
          );
          await partial.close();
          final restarted = await _open(prefs, identityFirst: false);
          addTearDown(restarted.close);
          expect(restarted.beforeIdentityAdult, ContentFilterPreference.hide);
          expect(restarted.filters.hasLoadedPreferences, isTrue);
          expect(
            restarted.filters.getPreference(ContentLabel.nudity),
            ContentFilterPreference.hide,
          );
        },
      );

      for (final last in ['show', 'hide']) {
        test(
          'last valid alias wins ($last); identityFirst=$identityFirst',
          () async {
            final prefs = await source(
              jsonEncode({'flashing-lights': 'warn', 'Flashing Lights': last}),
            );
            final bound = await _open(prefs, identityFirst: identityFirst);
            addTearDown(bound.close);
            expect(bound.filters.hasLoadedPreferences, isTrue);
            expect(
              bound.filters.getPreference(ContentLabel.flashingLights),
              last == 'show'
                  ? ContentFilterPreference.show
                  : ContentFilterPreference.hide,
            );
          },
        );
      }
    }
  });
}
