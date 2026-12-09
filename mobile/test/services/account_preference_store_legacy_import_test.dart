// ABOUTME: Legacy policy corruption stays account-owned until explicit recovery.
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
      ageVerificationService: AgeVerificationService(preferences: preferences),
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

  group('unreadable owned legacy policy', () {
    test(
      'failed quarantine persistence cannot authorize or overwrite policy',
      () async {
        const source = '{"flashing-lights":"hide",';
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
        await bound.store.write('app_locale', 'fr');
        await pumpEventQueue();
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
        await first.close();
        final restarted = account();
        await restarted.bind();
        expect(restarted.filters.hasLoadedPreferences, isFalse);
        expect(preferences.getString(key), 'unreadable snapshot');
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
