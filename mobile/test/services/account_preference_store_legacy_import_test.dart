// ABOUTME: Legacy choices stay account-owned until import durably commits.
// ABOUTME: Journal writes and projections cannot turn unknown choices into defaults.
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
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

const _owner =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _other =
    '2222222222222222222222222222222222222222222222222222222222222222';

class _Client extends Mock implements NostrClient {}

class _RejectSnapshot extends InMemorySharedPreferencesStore {
  _RejectSnapshot(super.data) : super.withData();

  bool fail = true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (fail &&
        key ==
            'flutter.${AccountPreferenceStore.legacyImportStorageKey(_owner)}') {
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

class _RejectJournal extends InMemorySharedPreferencesStore {
  _RejectJournal(super.data) : super.withData();

  bool fail = true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (fail &&
        key == 'flutter.account_state_test-legacy-policy_${_owner}_state') {
      return false;
    }
    return super.setValue(valueType, key, value);
  }
}

class _RejectLocale extends InMemorySharedPreferencesStore {
  _RejectLocale(super.data) : super.withData();

  bool fail = true;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (fail && key == 'flutter.app_locale') return false;
    return super.setValue(valueType, key, value);
  }
}

class _Account {
  _Account(SharedPreferences preferences, String pubkey)
    : repository = AccountStateRepository(
        nostrClient: _Client(),
        sharedPreferences: preferences,
        pubkey: pubkey,
        signer: () => LocalNostrSigner('1'.padLeft(64, '0')),
        namespace: 'test-legacy-policy',
      ),
      store = AccountPreferenceStore(preferences) {
    filters = ContentFilterService(
      ageVerificationService: AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: preferences,
      ),
      accountPreferences: store,
    );
  }

  final AccountStateRepository repository;
  final AccountPreferenceStore store;
  late final ContentFilterService filters;
  bool _closed = false;

  Future<void> bind() async {
    await filters.initialize();
    await store.bind(repository);
    await pumpEventQueue();
  }

  Future<void> close() async {
    if (_closed) return;
    _closed = true;
    filters.dispose();
    store.dispose();
    await repository.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences preferences;

  Future<void> legacy(Object source, {bool needsAdultMigration = false}) async {
    SharedPreferences.setMockInitialValues({
      'current_user_pubkey_hex': _owner,
      AccountPreferenceStore.projectionOwnerStorageKey: _owner,
      if (!needsAdultMigration)
        ContentFilterService.filterMigratedStorageKey: true,
      if (needsAdultMigration)
        ContentFilterService.legacyAdultContentPreferenceStorageKey: 0,
      ContentFilterService.filterPrefsStorageKey: source,
    });
    preferences = await SharedPreferences.getInstance();
  }

  _Account account([String pubkey = _owner]) {
    final result = _Account(preferences, pubkey);
    addTearDown(result.close);
    return result;
  }

  group('owned legacy policy recovery', () {
    test(
      'failed quarantine persistence cannot authorize or overwrite policy',
      () async {
        const source = '{"flashing-lights":"hide",';
        await legacy(source);
        await preferences.setString('appearance_mode_preference', 'light');
        await preferences.setString('content_language', 'ja');
        await preferences.setStringList('subscribed_labeler_pubkeys', [_other]);
        final original = SharedPreferencesStorePlatform.instance;
        final backend = _RejectSnapshot(await original.getAll());
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = backend;
        preferences = await SharedPreferences.getInstance();
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        final bound = account();
        await expectLater(bound.bind(), throwsStateError);
        await bound.store.write('app_locale', 'fr');
        await pumpEventQueue();
        expect(preferences.getString('app_locale'), 'fr');
        expect(preferences.getString('appearance_mode_preference'), 'light');
        expect(preferences.getString('content_language'), 'ja');
        expect(preferences.getStringList('subscribed_labeler_pubkeys'), [
          _other,
        ]);
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(
          preferences.get(ContentFilterService.filterPrefsStorageKey),
          source,
        );
        expect(
          preferences.getBool(
            AccountPreferenceStore.migrationStorageKey(_owner),
          ),
          isNot(true),
        );
        backend.fail = false;
        await bound.store.bind(bound.repository);
        expect(bound.store.read('appearance_mode_preference'), 'light');
        expect(bound.store.read('content_language'), 'ja');
        expect(bound.store.read('app_locale'), 'fr');
        expect(bound.store.read('subscribed_labeler_pubkeys'), [_other]);
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(
          preferences.containsKey(
            AccountPreferenceStore.legacyImportStorageKey(_owner),
          ),
          isTrue,
        );
      },
    );

    test(
      'an unreadable quarantine survives unrelated writes and restart',
      () async {
        await legacy('{}');
        final key = AccountPreferenceStore.legacyImportStorageKey(_owner);
        await preferences.setString(key, 'unreadable snapshot');
        await preferences.setBool(
          AccountPreferenceStore.migrationStorageKey(_owner),
          true,
        );
        final first = account();
        await first.bind();
        await first.store.write('app_locale', 'fr');
        expect(preferences.getString('app_locale'), 'fr');
        await first.close();
        await preferences.setString('app_locale', 'de');
        final restarted = account();
        await restarted.bind();
        expect(preferences.getString('app_locale'), 'fr');
        expect(restarted.filters.hasLoadedPreferences, isFalse);
        expect(preferences.getString(key), 'unreadable snapshot');
      },
    );

    for (final policy in [
      (
        name: 'saved Hide',
        source: '{"flashing-lights":"hide"}',
        preference: ContentFilterPreference.hide,
      ),
      (
        name: 'ordinary settings only',
        source: '{}',
        preference: ContentFilterPreference.warn,
      ),
    ]) {
      for (final needsAdultMigration in [false, true]) {
        test(
          'readable legacy seed survives journal failure and identity cleanup '
          '(${policy.name}, adult migration: $needsAdultMigration)',
          () async {
            await legacy(
              policy.source,
              needsAdultMigration: needsAdultMigration,
            );
            await preferences.setString('appearance_mode_preference', 'light');
            await preferences.setString('app_locale', 'fr');
            final original = SharedPreferencesStorePlatform.instance;
            final backend = _RejectJournal(await original.getAll());
            SharedPreferences.resetStatic();
            SharedPreferencesStorePlatform.instance = backend;
            preferences = await SharedPreferences.getInstance();
            addTearDown(() {
              SharedPreferences.resetStatic();
              SharedPreferencesStorePlatform.instance = original;
            });
            final first = account();
            await expectLater(
              first.bind(),
              throwsA(isA<AccountStateException>()),
            );
            expect(first.filters.hasLoadedPreferences, isFalse);
            expect(first.repository.values, isEmpty);
            await first.close();

            final cleanup = UserDataCleanupService(preferences);
            await cleanup.clearUserSpecificData(
              isIdentityChange: true,
              userPubkey: _other,
            );
            expect(
              preferences.containsKey(
                ContentFilterService.filterPrefsStorageKey,
              ),
              isFalse,
            );
            await preferences.setString('current_user_pubkey_hex', _other);
            final other = account(_other);
            await other.bind();
            expect(other.store.read('content_filter/flashing-lights'), isNull);
            await other.close();
            await cleanup.clearUserSpecificData(
              isIdentityChange: true,
              userPubkey: _owner,
            );
            await preferences.setString('current_user_pubkey_hex', _owner);
            backend.fail = false;
            final returning = account();
            await returning.bind();

            expect(
              returning.filters.getPreference(ContentLabel.flashingLights),
              policy.preference,
            );
            expect(returning.filters.hasLoadedPreferences, isTrue);
            expect(returning.store.read('appearance_mode_preference'), 'light');
            expect(returning.store.read('app_locale'), 'fr');
            if (needsAdultMigration) {
              expect(returning.store.read('content_filter/nudity'), 'show');
            }
            expect(
              preferences.containsKey(
                AccountPreferenceStore.legacyImportStorageKey(_owner),
              ),
              isFalse,
            );
          },
        );
      }
    }

    test(
      'readable policy refuses readiness until its source snapshot saves',
      () async {
        const source = '{"flashing-lights":"hide"}';
        await legacy(source);
        final original = SharedPreferencesStorePlatform.instance;
        final backend = _RejectSnapshot(await original.getAll());
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = backend;
        preferences = await SharedPreferences.getInstance();
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        final bound = account();
        await expectLater(bound.bind(), throwsStateError);
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(bound.repository.values, isEmpty);
        expect(
          preferences.get(ContentFilterService.filterPrefsStorageKey),
          source,
        );
        await preferences.reload();
        backend.fail = false;
        await bound.store.bind(bound.repository);
        expect(bound.filters.hasLoadedPreferences, isTrue);
        expect(
          bound.filters.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.hide,
        );
      },
    );

    test(
      'an empty recovery record cannot certify missing legacy choices',
      () async {
        await legacy('{}');
        final snapshotKey = AccountPreferenceStore.legacyImportStorageKey(
          _owner,
        );
        final snapshot = jsonEncode({
          'version': 1,
          'values': <String, Object?>{},
          'categorySource': '{}',
          'adultPreference': null,
        });
        await preferences.setString(snapshotKey, snapshot);
        final bound = account();
        await bound.bind();
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(preferences.getString(snapshotKey), snapshot);
      },
    );

    for (final source in [
      '{"flashing-lights":"hide",',
      '{"content-warning":"invalid"}',
    ]) {
      for (final needsAdultMigration in [false, true]) {
        test(
          'unreadable policy allows independent settings projection and restart '
          '(source: $source, adult migration: $needsAdultMigration)',
          () async {
            await legacy(source, needsAdultMigration: needsAdultMigration);
            final first = account();
            await first.bind();
            final snapshotKey = AccountPreferenceStore.legacyImportStorageKey(
              _owner,
            );
            final snapshot = preferences.get(snapshotKey);
            final adult = preferences.get(
              ContentFilterService.legacyAdultContentPreferenceStorageKey,
            );
            final adultMigrated = preferences.get(
              ContentFilterService.filterMigratedStorageKey,
            );

            await first.store.writeValues({
              'appearance_mode_preference': 'light',
              'app_locale': 'fr',
              'content_language': 'ja',
              'notifications/likesEnabled': false,
            });
            await pumpEventQueue();
            expect(
              preferences.getString('appearance_mode_preference'),
              'light',
            );
            expect(preferences.getString('app_locale'), 'fr');
            expect(preferences.getString('content_language'), 'ja');
            expect(first.store.read('notifications/likesEnabled'), isFalse);
            expect(first.filters.hasLoadedPreferences, isFalse);
            expect(
              preferences.get(ContentFilterService.filterPrefsStorageKey),
              source,
            );
            expect(preferences.get(snapshotKey), snapshot);
            expect(
              preferences.get(
                ContentFilterService.legacyAdultContentPreferenceStorageKey,
              ),
              adult,
            );
            expect(
              preferences.get(ContentFilterService.filterMigratedStorageKey),
              adultMigrated,
            );
            expect(
              preferences.getBool(
                AccountPreferenceStore.migrationStorageKey(_owner),
              ),
              isNot(true),
            );
            await first.close();

            // A later account may have replaced the device-wide projection.
            // Rebinding this owner must restore its independent settings while
            // retaining the original unknown policy and recovery source.
            await preferences.setString('appearance_mode_preference', 'dark');
            await preferences.setString('app_locale', 'de');
            await preferences.setString('content_language', 'en');
            final restarted = account();
            await restarted.bind();
            expect(
              preferences.getString('appearance_mode_preference'),
              'light',
            );
            expect(preferences.getString('app_locale'), 'fr');
            expect(preferences.getString('content_language'), 'ja');
            expect(restarted.store.read('notifications/likesEnabled'), isFalse);
            expect(restarted.filters.hasLoadedPreferences, isFalse);
            expect(
              preferences.get(ContentFilterService.filterPrefsStorageKey),
              source,
            );
            expect(preferences.get(snapshotKey), snapshot);
          },
        );
      }
    }

    test(
      'failed independent projection keeps durable intent and unknown policy',
      () async {
        const source = '{"content-warning":"invalid"}';
        await legacy(source);
        final original = SharedPreferencesStorePlatform.instance;
        final backend = _RejectLocale(await original.getAll());
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = backend;
        preferences = await SharedPreferences.getInstance();
        addTearDown(() {
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = original;
        });
        final bound = account();
        await bound.bind();
        final snapshotKey = AccountPreferenceStore.legacyImportStorageKey(
          _owner,
        );
        final snapshot = preferences.get(snapshotKey);

        await expectLater(
          bound.store.write('app_locale', 'fr'),
          throwsStateError,
        );
        await pumpEventQueue();
        expect(bound.store.read('app_locale'), 'fr');
        expect((await backend.getAll())['flutter.app_locale'], isNull);
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(
          preferences.get(ContentFilterService.filterPrefsStorageKey),
          source,
        );
        expect(preferences.get(snapshotKey), snapshot);

        backend.fail = false;
        await bound.store.write('app_locale', 'fr');
        expect((await backend.getAll())['flutter.app_locale'], 'fr');
        expect(bound.filters.hasLoadedPreferences, isFalse);
        expect(
          preferences.get(ContentFilterService.filterPrefsStorageKey),
          source,
        );
        expect(preferences.get(snapshotKey), snapshot);
      },
    );

    for (final entry in <String, Object>{
      'malformed JSON': '{"flashing-lights":"hide",',
      'array': '[]',
      'null document': 'null',
      'stored non-string': true,
      'unknown known-category choice': '{"flashing-lights":"invalid"}',
      'non-string category choice': '{"flashing-lights":42}',
      'null category choice': '{"flashing-lights":null}',
    }.entries) {
      for (final needsAdultMigration in [false, true]) {
        test(
          '${entry.key} stays unready without overwriting its source '
          '(adult migration: $needsAdultMigration)',
          () async {
            await legacy(entry.value, needsAdultMigration: needsAdultMigration);
            final bound = account();
            await bound.bind();
            expect(bound.filters.hasLoadedPreferences, isFalse);
            expect(
              preferences.get(ContentFilterService.filterPrefsStorageKey),
              entry.value,
            );
            expect(
              preferences.getBool(
                AccountPreferenceStore.migrationStorageKey(_owner),
              ),
              isNot(true),
            );
          },
        );
      }
    }

    test('unrelated writes and restart preserve unknowns; valid choice recovers only its category', () async {
      final source = jsonEncode({
        'flashing-lights': 'invalid',
        'spoiler': 'hide',
      });
      await legacy(source);
      final first = account();
      await first.bind();
      await first.store.write('app_locale', 'fr');
      await pumpEventQueue();
      final sourceAfterWrite = preferences.get(
        ContentFilterService.filterPrefsStorageKey,
      );
      await first.close();
      final restarted = account();
      await restarted.bind();
      final readyBeforeRecovery = restarted.filters.hasLoadedPreferences;
      await restarted.filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.warn,
      );
      await pumpEventQueue();
      expect(sourceAfterWrite, source);
      expect(readyBeforeRecovery, isFalse);
      expect(restarted.filters.hasLoadedPreferences, isTrue);
      expect(
        restarted.filters.getPreference(ContentLabel.spoiler),
        ContentFilterPreference.hide,
      );
      expect(
        restarted.filters.getPreference(ContentLabel.flashingLights),
        ContentFilterPreference.warn,
      );
    });

    test('account projection and a migration marker cannot erase another owner unknown policy', () async {
      await legacy('{"flashing-lights":"hide",');
      final first = account();
      await first.bind();
      await first.close();
      await preferences.setBool(
        AccountPreferenceStore.migrationStorageKey(_owner),
        true,
      );
      await preferences.setString('current_user_pubkey_hex', _other);
      final other = account(_other);
      await other.bind();
      final otherReady = other.filters.hasLoadedPreferences;
      await other.close();
      await preferences.setString('current_user_pubkey_hex', _owner);
      final returning = account();
      await returning.bind();
      expect(otherReady, isTrue);
      expect(returning.filters.hasLoadedPreferences, isFalse);
    });

    test('a partial edit cannot recover an unreadable document; explicit full reset survives restart', () async {
      await legacy('{"flashing-lights":"hide",');
      final first = account();
      await first.bind();
      await first.filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.warn,
      );
      await pumpEventQueue();
      final afterPartialEdit = first.filters.hasLoadedPreferences;
      await first.store.writeValues({
        for (final label in ContentLabel.values)
          'content_filter/${label.value}': null,
      });
      await pumpEventQueue();
      final afterFullReset = first.filters.hasLoadedPreferences;
      await first.close();
      final restarted = account();
      await restarted.bind();
      expect(afterPartialEdit, isFalse);
      expect(afterFullReset, isTrue);
      expect(restarted.filters.hasLoadedPreferences, isTrue);
      expect(
        restarted.filters.getPreference(ContentLabel.flashingLights),
        ContentFilterPreference.warn,
      );
    });

    for (final needsAdultMigration in [false, true]) {
      test(
        'unknown future categories retain compatible migration behavior '
        '(adult migration: $needsAdultMigration)',
        () async {
          await legacy(
            jsonEncode({
              'future-category': 'future-choice',
              'flashing-lights': 'hide',
            }),
            needsAdultMigration: needsAdultMigration,
          );
          final bound = account();
          await bound.bind();
          expect(bound.filters.hasLoadedPreferences, isTrue);
          expect(
            bound.filters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.hide,
          );
        },
      );
    }

    test(
      'unowned device corruption does not become this account policy',
      () async {
        await legacy('{"flashing-lights":"hide",');
        await preferences.setString('current_user_pubkey_hex', _other);
        final other = account(_other);
        await other.bind();
        expect(other.filters.hasLoadedPreferences, isTrue);
        expect(
          other.filters.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.warn,
        );
      },
    );
  });
}
