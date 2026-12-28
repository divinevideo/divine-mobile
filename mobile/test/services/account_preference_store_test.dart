import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/audio_sharing/audio_sharing_cubit.dart';
import 'package:openvine/blocs/content_filters/content_filters_cubit.dart';
import 'package:openvine/blocs/language_setting/language_setting_cubit.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/models/appearance_mode.dart';
import 'package:openvine/features/appearance/repositories/appearance_repository.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/audio_sharing_preference_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/feed_aspect_ratio_preference_service.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/locale_preference_service.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/services/subtitle_language_preference_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'support/fake_account_state.dart';

const _accountA =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _accountB =
    '2222222222222222222222222222222222222222222222222222222222222222';

/// Holds the device write of [heldKey] until [release] completes.
class _HeldDeviceWrite extends InMemorySharedPreferencesStore {
  _HeldDeviceWrite(this.heldKey) : super.empty();

  final String heldKey;
  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key == 'flutter.$heldKey' && !entered.isCompleted) {
      entered.complete();
      await release.future;
    }
    return super.setValue(valueType, key, value);
  }
}

class _ControlledProjection extends InMemorySharedPreferencesStore {
  _ControlledProjection() : super.empty();

  bool fail = false;
  Completer<void>? pending;
  final entered = Completer<void>();

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    if (key == 'flutter.${AccountPreferenceStore.projectionOwnerStorageKey}') {
      if (fail) return false;
      final gate = pending;
      if (gate != null) {
        if (!entered.isCompleted) entered.complete();
        await gate.future;
      }
    }
    return super.setValue(valueType, key, value);
  }
}

class _HeldLegacySeed extends FakeAccountState {
  _HeldLegacySeed(super.pubkey);

  final entered = Completer<void>();
  final release = Completer<void>();
  bool fail = false;

  @override
  Future<void> seed(Map<String, Object?> values) async {
    if (!entered.isCompleted) entered.complete();
    await release.future;
    if (fail) throw StateError('Seed journal write failed');
    await super.seed(values);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences preferences;
  late AccountPreferenceStore store;
  late FakeAccountState repository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    store = AccountPreferenceStore(preferences);
    repository = FakeAccountState(_accountA);
    await store.bind(repository);
  });
  tearDown(() async {
    store.dispose();
    await repository.close();
  });

  group('content filter projection notifications', () {
    for (final mode in ['legacy', 'unbound port', 'bound port']) {
      test(
        '$mode applies a local choice and notifies once per effective change',
        () async {
          final unbound = AccountPreferenceStore(preferences);
          final filters = ContentFilterService(
            ageVerificationService: AgeVerificationService(
              hasProtectedMinorClearance: () => true,
              preferences: preferences,
            ),
            accountPreferences: mode == 'legacy'
                ? null
                : mode == 'unbound port'
                ? unbound
                : store,
          );
          await filters.initialize();
          var notifications = 0;
          filters.addListener(() => notifications++);
          await filters.setPreference(
            ContentLabel.flashingLights,
            ContentFilterPreference.hide,
          );
          await pumpEventQueue();
          expect(
            filters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.hide,
          );
          expect(notifications, 1);
          await filters.setPreference(
            ContentLabel.flashingLights,
            ContentFilterPreference.hide,
          );
          await pumpEventQueue();
          expect(notifications, 1);
          filters.dispose();
          unbound.dispose();
        },
      );
    }
    test('remote changes and resets refresh once without echo or unrelated notifications', () async {
      final filters = ContentFilterService(
        ageVerificationService: AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
        ),
        accountPreferences: store,
      );
      await filters.initialize();
      var notifications = 0;
      filters.addListener(() => notifications++);
      repository.receive({'content_filter/flashing-lights': 'hide'});
      await pumpEventQueue();
      expect(
        filters.getPreference(ContentLabel.flashingLights),
        ContentFilterPreference.hide,
      );
      expect(notifications, 1);
      repository.receive({
        'content_filter/flashing-lights': 'hide',
        'app_locale': 'es',
      });
      await pumpEventQueue();
      expect(notifications, 1);
      repository.receive({'content_filter/flashing-lights': null});
      await pumpEventQueue();
      expect(
        filters.getPreference(ContentLabel.flashingLights),
        ContentFilterPreference.warn,
      );
      expect(notifications, 2);
      expect(repository.localWrites, 0);
      filters.dispose();
    });
    test('a held category write cannot affect an incoming account', () async {
      final filters = ContentFilterService(
        ageVerificationService: AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
        ),
        accountPreferences: store,
      );
      await filters.initialize();
      final gate = Completer<void>();
      repository.pendingWrite = gate;
      final mutation = filters.setPreference(
        ContentLabel.flashingLights,
        ContentFilterPreference.hide,
      );
      final cancelled = expectLater(mutation, throwsStateError);
      final incoming = FakeAccountState(_accountB);
      await store.bind(incoming);
      gate.complete();
      await cancelled;
      expect(incoming.values, isEmpty);
      expect(
        filters.getPreference(ContentLabel.flashingLights),
        ContentFilterPreference.warn,
      );
      filters.dispose();
      await incoming.close();
    });
  });

  group('committed bound changes', () {
    for (final held in [false, true]) {
      test(
        'health and policy notify while projection is ${held ? 'held' : 'failing'}',
        () async {
          final originalBackend = SharedPreferencesStorePlatform.instance;
          SharedPreferences.setMockInitialValues({});
          final backend = _ControlledProjection();
          SharedPreferencesStorePlatform.instance = backend;
          final device = await SharedPreferences.getInstance();
          final bound = AccountPreferenceStore(device);
          final account = FakeAccountState(_accountB);
          await bound.bind(account);
          final filters = ContentFilterService(
            ageVerificationService: AgeVerificationService(
              hasProtectedMinorClearance: () => true,
              preferences: device,
            ),
            accountPreferences: bound,
          );
          await filters.initialize();
          await pumpEventQueue();
          final readiness = <bool>[];
          final subscription = filters.preferenceReadinessChanges.listen(
            readiness.add,
          );
          var notifications = 0;
          filters.addListener(() => notifications++);
          addTearDown(() async {
            backend.pending?.complete();
            await pumpEventQueue();
            await subscription.cancel();
            filters.dispose();
            bound.dispose();
            await account.close();
            SharedPreferences.resetStatic();
            SharedPreferencesStorePlatform.instance = originalBackend;
          });
          backend.fail = !held;
          if (held) backend.pending = Completer<void>();

          // Invalid data resolves to the same Warn default, so only health
          // changes. Consumers must still stop displaying ready media.
          account.receive({'content_filter/flashing-lights': 'unreadable'});
          await pumpEventQueue();
          if (held) expect(backend.entered.isCompleted, isTrue);
          expect(filters.hasLoadedPreferences, isFalse);
          expect(readiness, [false]);
          expect(notifications, 0);

          account.receive({'content_filter/flashing-lights': 'warn'});
          await pumpEventQueue();
          expect(filters.hasLoadedPreferences, isTrue);
          expect(readiness, [false, true]);
          account.receive({'content_filter/flashing-lights': 'hide'});
          await pumpEventQueue();
          expect(
            filters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.hide,
          );
          expect(notifications, 1);
          expect(account.localWrites, 0);

          if (held) {
            backend.pending!.complete();
            backend.pending = null;
          } else {
            backend.fail = false;
            account.receive({'app_locale': 'fr'});
          }
          await pumpEventQueue();
          expect(
            jsonDecode(
              device.getString(ContentFilterService.filterPrefsStorageKey)!,
            ),
            {'flashing-lights': 'hide'},
          );
          expect(readiness, [false, true]);
          expect(notifications, 1);
        },
      );
    }

    test('local notifications follow journal durability even when projection fails', () async {
      final originalBackend = SharedPreferencesStorePlatform.instance;
      SharedPreferences.setMockInitialValues({});
      final backend = _ControlledProjection();
      SharedPreferencesStorePlatform.instance = backend;
      final device = await SharedPreferences.getInstance();
      final bound = AccountPreferenceStore(device);
      final account = FakeAccountState(_accountB);
      await bound.bind(account);
      await pumpEventQueue();
      var notifications = 0;
      final subscription = bound.changes.listen((_) => notifications++);
      addTearDown(() async {
        await subscription.cancel();
        bound.dispose();
        await account.close();
        SharedPreferences.resetStatic();
        SharedPreferencesStorePlatform.instance = originalBackend;
      });
      backend.fail = true;
      final gate = account.pendingWrite = Completer<void>();
      final mutation = bound.write('content_filter/spoiler', 'hide');
      final failedProjection = expectLater(mutation, throwsStateError);
      await pumpEventQueue();
      expect(bound.read('content_filter/spoiler'), isNull);
      expect(notifications, 0);
      gate.complete();
      await failedProjection;
      await pumpEventQueue();
      expect(bound.read('content_filter/spoiler'), 'hide');
      expect(notifications, 1);
    });
  });

  group('hasLoadedPreferences', () {
    test(
      'filter readiness follows bound values independently of projection health',
      () async {
        final age = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => _accountA,
        );
        final filters = ContentFilterService(
          ageVerificationService: age,
          accountPreferences: store,
        );
        addTearDown(filters.dispose);
        await store.bind(repository);
        await preferences.setString(
          ContentFilterService.filterPrefsStorageKey,
          '{invalid-projection',
        );
        await filters.initialize();
        expect(filters.hasLoadedPreferences, isTrue);
        final readiness = <bool>[];
        final subscription = filters.preferenceReadinessChanges.listen(
          readiness.add,
        );
        addTearDown(subscription.cancel);
        repository.receive({'content_filter/flashing-lights': 'invalid'});
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isFalse);
        repository.receive({'content_filter/flashing-lights': 'warn'});
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isTrue);
        final labelerKey = 'trusted_labeler/${'b' * 64}';
        repository.receive({labelerKey: 'invalid'});
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isFalse);
        repository.receive({labelerKey: null});
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isTrue);
        store.dispose();
        await pumpEventQueue();
        expect(filters.hasLoadedPreferences, isFalse);
        expect(readiness, [false, true, false, true, false]);
      },
    );
  });

  group('account preference projection', () {
    test('untouched defaults are never seeded or published', () async {
      final host = DivineHostFilterService(
        preferences,
        accountPreferences: store,
      );
      final stats = StatsVisibilityPreferences(
        preferences,
        accountPreferences: store,
      );
      expect(host.showDivineHostedOnly, isTrue);
      expect(stats.showTotalLoops, isTrue);
      expect(repository.values, isEmpty);
      expect(repository.localWrites, 0);
      host.dispose();
      stats.dispose();
    });

    test(
      'remote choices and explicit resets refresh services and open Cubits without echo',
      () async {
        final language = LanguagePreferenceService(accountPreferences: store);
        final subtitles = SubtitleLanguagePreferenceService(
          accountPreferences: store,
        );
        final audio = AudioSharingPreferenceService(
          preferences,
          accountPreferences: store,
        );
        final host = DivineHostFilterService(
          preferences,
          accountPreferences: store,
        );
        final provenance = VideoProvenanceFilterService(
          preferences,
          accountPreferences: store,
        );
        final shape = FeedAspectRatioPreferenceService(
          preferences,
          accountPreferences: store,
        );
        final stats = StatsVisibilityPreferences(
          preferences,
          accountPreferences: store,
        );
        final locale = LocaleCubit(
          localePreferenceService: LocalePreferenceService(
            sharedPreferences: preferences,
            accountPreferences: store,
          ),
        );
        final appearance = AppearanceCubit(
          AppearanceRepository(preferences, accountPreferences: store),
        );
        final languageCubit = LanguageSettingCubit(service: language);
        final audioCubit = AudioSharingCubit(service: audio)..load();
        await languageCubit.load();
        await subtitles.initialize();
        repository.receive({
          'content_language': 'es',
          'subtitle_target_language': 'de',
          'subtitle_keep_original_languages': ['ja'],
          'audio_sharing_enabled': true,
          'show_divine_hosted_only': false,
          'show_verified_only': true,
          'feed_aspect_ratio_preference': 'squareOnly',
          'stats_show_video_loops': true,
          'app_locale': 'fr',
          'appearance_mode_preference': 'light',
        });
        await pumpEventQueue();
        expect(languageCubit.state.currentCode, 'es');
        expect(subtitles.targetLanguage, 'de');
        expect(subtitles.keepOriginalLanguages, {'ja'});
        expect(audioCubit.state.isEnabled, isTrue);
        expect(host.showDivineHostedOnly, isFalse);
        expect(provenance.showVerifiedOnly, isTrue);
        expect(shape.preference, FeedAspectRatioPreference.squareOnly);
        expect(stats.showVideoLoops, isTrue);
        expect(locale.state.locale?.languageCode, 'fr');
        expect(appearance.state, AppearanceMode.light);
        expect(repository.localWrites, 0);

        repository.receive({
          for (final key in repository.values.keys) key: null,
        });
        await pumpEventQueue();
        expect(language.declaredContentLanguage, isNull);
        expect(subtitles.targetLanguage, isNull);
        expect(subtitles.keepOriginalLanguages, isEmpty);
        expect(audioCubit.state.isEnabled, isFalse);
        expect(host.showDivineHostedOnly, isTrue);
        expect(provenance.showVerifiedOnly, isFalse);
        expect(shape.preference, FeedAspectRatioPreference.squareAndPortrait);
        expect(stats.showVideoLoops, isFalse);
        expect(locale.state.locale, isNull);
        expect(appearance.state, defaultAppearanceMode);
        expect(repository.localWrites, 0);

        await locale.close();
        await appearance.close();
        await languageCubit.close();
        await audioCubit.close();
        language.dispose();
        subtitles.dispose();
        audio.dispose();
        host.dispose();
        provenance.dispose();
        shape.dispose();
        stats.dispose();
      },
    );

    test('clearing an already-unset language is a durable reset', () async {
      final language = LanguagePreferenceService(accountPreferences: store);
      await language.clearContentLanguage();
      expect(repository.contains('content_language'), isTrue);
      expect(repository.value('content_language'), isNull);
      expect(repository.localWrites, 1);
      language.dispose();
    });

    test(
      'account switch isolates values and rejects outgoing asynchronous completion',
      () async {
        repository.pendingWrite = Completer<void>();
        final oldWrite = store.write('content_language', 'es');
        final rejected = expectLater(oldWrite, throwsStateError);
        final second = FakeAccountState(_accountB, {'content_language': 'ja'});
        await store.bind(second);
        repository.pendingWrite!.complete();
        await rejected;
        expect(store.read('content_language'), 'ja');
        expect(preferences.getString('content_language'), 'ja');
        expect(second.localWrites, 0);
        repository.receive({'content_language': 'de'});
        await pumpEventQueue();
        expect(store.read('content_language'), 'ja');
        await second.close();
      },
    );

    test(
      'remote category settings cannot bypass protected-minor and local age gates',
      () async {
        var protectedMinor = true;
        final age = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => _accountA,
          isProtectedMinor: () => protectedMinor,
        );
        final filters = ContentFilterService(
          ageVerificationService: age,
          accountPreferences: store,
        );
        final cubit = ContentFiltersCubit(
          contentFilterService: filters,
          ageVerificationService: age,
        );
        await cubit.load();
        repository.receive({
          'content_filter/nudity': 'show',
          'content_filter/flashing-lights': 'hide',
        });
        await pumpEventQueue();
        expect(
          filters.getPreference(ContentLabel.nudity),
          ContentFilterPreference.hide,
        );
        expect(
          cubit.state.preferences[ContentLabel.nudity],
          ContentFilterPreference.hide,
        );
        protectedMinor = false;
        expect(
          filters.getPreference(ContentLabel.nudity),
          ContentFilterPreference.hide,
        );
        await filters.setPreference(
          ContentLabel.nudity,
          ContentFilterPreference.show,
        );
        expect(repository.localWrites, 0);
        await cubit.close();
        filters.dispose();
      },
    );

    test(
      'synced category settings cannot show an always-filtered category, even '
      'to a verified adult',
      () async {
        final age = AgeVerificationService(
          hasProtectedMinorClearance: () => true,
          preferences: preferences,
          currentPubkeyHex: () => _accountA,
        );
        expect(await age.setAdultContentVerified(true), isTrue);
        final filters = ContentFilterService(
          ageVerificationService: age,
          accountPreferences: store,
        );
        repository.receive({
          for (final label in ContentFilterService.alwaysFilteredCategories)
            'content_filter/${label.value}': 'show',
          'content_filter/flashing-lights': 'show',
        });
        await pumpEventQueue();

        // The synced store does hold the show values, so a hide here comes
        // from the always-filtered rule rather than a missing entry.
        expect(store.read('content_filter/porn'), 'show');
        expect(
          filters.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.show,
        );
        for (final label in ContentFilterService.alwaysFilteredCategories) {
          expect(
            filters.getPreference(label),
            ContentFilterPreference.hide,
            reason: '${label.value} must stay hidden',
          );
        }
        filters.dispose();
      },
    );

    test(
      'only explicit legacy fields with proven matching owner seed absent entries',
      () async {
        await preferences.setString('current_user_pubkey_hex', _accountB);
        await preferences.setString('content_language', 'es');
        // Projection is proven to belong to A, so B cannot inherit it even if the
        // account activation marker has already advanced.
        final second = FakeAccountState(_accountB);
        await store.bind(second);
        expect(second.values, isEmpty);
        await preferences.remove(
          AccountPreferenceStore.projectionOwnerStorageKey,
        );
        final third = FakeAccountState(_accountB, {'app_locale': 'fr'});
        await preferences.setString('content_language', 'ja');
        await preferences.setString('app_locale', 'es');
        await store.bind(third);
        expect(third.value('content_language'), 'ja');
        expect(third.value('app_locale'), 'fr');
        expect(third.values.keys, isNot(contains('content_filter/nudity')));
        await second.close();
        await third.close();
      },
    );

    test('legacy category migration imports deviations and never materialized defaults', () async {
      await preferences.remove(
        AccountPreferenceStore.projectionOwnerStorageKey,
      );
      await preferences.setString('current_user_pubkey_hex', _accountB);
      await preferences.setString(
        'content_filter_prefs',
        jsonEncode({
          ContentLabel.nudity.value: 'hide',
          ContentLabel.flashingLights.value: 'show',
        }),
      );
      final second = FakeAccountState(_accountB);
      await store.bind(second);
      expect(second.values, {
        'content_filter/${ContentLabel.flashingLights.value}': 'show',
      });
      await second.close();
    });

    test('unregistered device and permission fields are refused', () async {
      await expectLater(
        store.write('age_verified', true),
        throwsArgumentError,
      );
      await expectLater(
        store.write('adult_content_verified', 'yes'),
        throwsArgumentError,
      );
      await expectLater(
        store.write('preferred_audio_device', 'device'),
        throwsArgumentError,
      );
      await expectLater(
        store.write('appearance_mode_preference', 'invalid'),
        throwsArgumentError,
      );
      expect(repository.localWrites, 0);
    });

    test('disposed adapter ignores late account events', () async {
      final detached = AccountPreferenceStore(preferences);
      await detached.bind(repository);
      var notifications = 0;
      detached.changes.listen((_) => notifications++);
      detached.dispose();
      repository.receive({'app_locale': 'fr'});
      await pumpEventQueue();
      expect(notifications, 0);
    });
  });

  group('bind', () {
    test(
      'failed legacy seed stays pending across rebind and a fresh store',
      () async {
        await preferences.setString('current_user_pubkey_hex', _accountB);
        await preferences.setString(
          AccountPreferenceStore.projectionOwnerStorageKey,
          _accountB,
        );
        await preferences.setString(
          'content_filter_prefs',
          jsonEncode({'flashing-lights': 'hide'}),
        );
        final bound = AccountPreferenceStore(preferences);
        final restarted = AccountPreferenceStore(preferences);
        addTearDown(bound.dispose);
        addTearDown(restarted.dispose);

        Future<void> attempt(
          AccountPreferenceStore target, {
          required bool fail,
        }) async {
          final account = _HeldLegacySeed(_accountB)..fail = fail;
          addTearDown(account.close);
          final binding = target.bind(account);
          final completion = fail
              ? expectLater(binding, throwsStateError)
              : binding;
          await account.entered.future;
          final pendingReadiness = target.hasLoadedPreferences;
          account.release.complete();
          await completion;
          expect(pendingReadiness, isFalse);
          expect(target.hasLoadedPreferences, !fail);
          expect(
            preferences.getBool(
              AccountPreferenceStore.migrationStorageKey(_accountB),
            ),
            fail ? isNot(true) : isTrue,
          );
        }

        await attempt(bound, fail: true);
        await attempt(bound, fail: true);
        bound.dispose();
        await attempt(restarted, fail: false);
        expect(restarted.read('content_filter/flashing-lights'), 'hide');
      },
    );

    test('a stale seed cannot certify a newer eligible binding', () async {
      await preferences.setString('current_user_pubkey_hex', _accountB);
      await preferences.setString(
        AccountPreferenceStore.projectionOwnerStorageKey,
        _accountB,
      );
      final bound = AccountPreferenceStore(preferences);
      final outgoing = _HeldLegacySeed(_accountB);
      final incoming = _HeldLegacySeed(_accountB);
      addTearDown(() async {
        bound.dispose();
        await outgoing.close();
        await incoming.close();
      });
      final first = bound.bind(outgoing);
      await outgoing.entered.future;
      final second = bound.bind(incoming);
      await incoming.entered.future;
      outgoing.release.complete();
      await first;
      final afterStaleSeed = bound.hasLoadedPreferences;
      incoming.release.complete();
      await second;
      expect(afterStaleSeed, isFalse);
      expect(bound.hasLoadedPreferences, isTrue);
    });

    for (final fails in [false, true]) {
      test('eligible legacy Hide remains unready until seed succeeds '
          '(fails: $fails)', () async {
        await preferences.setString('current_user_pubkey_hex', _accountB);
        await preferences.setString(
          AccountPreferenceStore.projectionOwnerStorageKey,
          _accountB,
        );
        await preferences.setString(
          'content_filter_prefs',
          jsonEncode({'flashing-lights': 'hide'}),
        );
        final bound = AccountPreferenceStore(preferences)..detach();
        final account = _HeldLegacySeed(_accountB)..fail = fails;
        final filters = ContentFilterService(
          ageVerificationService: AgeVerificationService(
            hasProtectedMinorClearance: () => true,
            preferences: preferences,
          ),
          accountPreferences: bound,
        );
        addTearDown(() async {
          filters.dispose();
          bound.dispose();
          await account.close();
        });
        await filters.initialize();
        final readiness = <bool>[];
        final subscription = filters.preferenceReadinessChanges.listen(
          readiness.add,
        );
        addTearDown(subscription.cancel);
        final binding = bound.bind(account);
        final completion = fails
            ? expectLater(binding, throwsStateError)
            : binding;
        await account.entered.future;
        await pumpEventQueue();
        final duringSeed = filters.hasLoadedPreferences;
        account.release.complete();
        await completion;
        await pumpEventQueue();

        expect(duringSeed, isFalse);
        expect(filters.hasLoadedPreferences, !fails);
        expect(
          preferences.getBool(
            AccountPreferenceStore.migrationStorageKey(_accountB),
          ),
          fails ? isNot(true) : isTrue,
        );
        if (!fails) {
          expect(
            filters.getPreference(ContentLabel.flashingLights),
            ContentFilterPreference.hide,
          );
          expect(readiness, [true]);
        } else {
          expect(readiness, isEmpty);
        }
      });
    }

    test(
      'tells listeners about the account values before projecting them',
      () async {
        final originalBackend = SharedPreferencesStorePlatform.instance;
        SharedPreferences.setMockInitialValues({});
        final backend = _HeldDeviceWrite(
          AccountPreferenceStore.notificationMigrationStorageKey(_accountB),
        );
        SharedPreferencesStorePlatform.instance = backend;
        final devicePreferences = await SharedPreferences.getInstance();
        final signedOut = AccountPreferenceStore(devicePreferences)..detach();
        final filters = ContentFilterService(
          ageVerificationService: AgeVerificationService(
            hasProtectedMinorClearance: () => true,
            preferences: devicePreferences,
          ),
          accountPreferences: signedOut,
        );
        final account = FakeAccountState(_accountB, {
          'content_filter/flashing-lights': 'show',
        });
        Future<void>? binding;
        addTearDown(() async {
          if (!backend.release.isCompleted) backend.release.complete();
          await binding;
          filters.dispose();
          signedOut.dispose();
          await account.close();
          SharedPreferences.resetStatic();
          SharedPreferencesStorePlatform.instance = originalBackend;
        });
        await filters.initialize();
        await pumpEventQueue();
        expect(
          filters.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.warn,
        );
        var notifications = 0;
        filters.addListener(() => notifications++);

        binding = signedOut.bind(account);
        await backend.entered.future;
        await pumpEventQueue();

        expect(
          filters.getPreference(ContentLabel.flashingLights),
          ContentFilterPreference.show,
        );
        expect(notifications, 1);

        backend.release.complete();
        await binding;
        await pumpEventQueue();
        expect(notifications, 1);
      },
    );
  });

  group('importPublishedNotifications', () {
    const likes = 'notifications/likesEnabled';
    const follows = 'notifications/followsEnabled';

    test('waits for the account read', () async {
      repository.hasReadAccount = false;
      await store.bind(repository);
      expect(store.needsPublishedNotificationImport, isFalse);

      repository.answer({'stats_show_video_loops': false});

      expect(store.needsPublishedNotificationImport, isTrue);
    });

    test('is not needed by an account that holds a notification choice, even '
        'a reset one', () async {
      repository.hasReadAccount = false;
      await store.bind(repository);

      repository.answer({likes: null});

      expect(store.needsPublishedNotificationImport, isFalse);
    });

    test('is needed despite a choice only this device holds', () async {
      repository.data[follows] = false;

      await store.bind(repository);

      expect(store.needsPublishedNotificationImport, isTrue);
    });

    test('adds older choices beside newer ones, sends them to the account and '
        'runs once', () async {
      repository.data[follows] = true;
      await store.bind(repository);
      final needed = <bool>[];
      final changes = store.changes.listen(
        (_) => needed.add(store.needsPublishedNotificationImport),
      );
      addTearDown(changes.cancel);

      await store.importPublishedNotifications({likes: false, follows: false});

      await pumpEventQueue();
      expect(store.read(likes), isFalse);
      expect(store.read(follows), isTrue);
      expect(repository.synchronizations, equals(1));
      expect(needed.last, isFalse);
      final nextLaunch = AccountPreferenceStore(preferences);
      addTearDown(nextLaunch.dispose);
      await nextLaunch.bind(
        FakeAccountState(_accountA)..answer(repository.values),
      );
      expect(nextLaunch.needsPublishedNotificationImport, isFalse);
    });

    test('with nothing to add runs once too', () async {
      await store.bind(repository);
      expect(store.needsPublishedNotificationImport, isTrue);

      await store.importPublishedNotifications(const {});

      expect(store.needsPublishedNotificationImport, isFalse);
      expect(repository.synchronizations, equals(1));
    });

    group('after this device changed a choice', () {
      Future<AccountPreferenceStore> launchHolding(Set<String> keys) async {
        final launched = AccountPreferenceStore(preferences);
        addTearDown(launched.dispose);
        final synced = FakeAccountState(_accountA)
          ..answer({
            ...repository.values,
            for (final key in keys) key: false,
          });
        await launched.bind(synced);
        return launched;
      }

      test('is still needed at the next launch', () async {
        await store.bind(repository);
        await store.write(follows, false);

        final next = await launchHolding({follows});

        expect(next.needsPublishedNotificationImport, isTrue);
      });

      test('is still needed when the first read already returns it', () async {
        repository.hasReadAccount = false;
        await store.bind(repository);
        await store.write(follows, false);

        repository.answer({follows: false});

        expect(store.needsPublishedNotificationImport, isTrue);
      });

      test('is still needed when the old storage held that choice', () async {
        await preferences.remove(
          AccountPreferenceStore.notificationMigrationStorageKey(_accountA),
        );
        await preferences.setString('current_user_pubkey_hex', _accountA);
        await store.bind(repository);
        await store.seedLegacyNotificationPreferences({follows: false});
        expect(repository.value(follows), isFalse);

        final next = await launchHolding({follows});

        expect(next.needsPublishedNotificationImport, isTrue);
      });

      test('is not needed once the account holds another one', () async {
        await store.bind(repository);
        await store.write(follows, false);

        final next = await launchHolding({follows, likes});

        expect(next.needsPublishedNotificationImport, isFalse);
      });

      test('is not needed when the account held that one before', () async {
        repository
          ..hasReadAccount = false
          ..data[follows] = true;
        await store.bind(repository);
        await store.write(follows, false);

        repository.answer({follows: false});

        expect(store.needsPublishedNotificationImport, isFalse);
      });

      test('does not run a second time', () async {
        await store.bind(repository);
        await store.importPublishedNotifications(const {});
        await store.write(follows, false);

        final next = await launchHolding({follows});

        expect(next.needsPublishedNotificationImport, isFalse);
      });
    });

    test('does not start another sync once the account is gone', () async {
      await store.bind(repository);
      final seeding = repository.pendingWrite = Completer<void>();
      final import = store.importPublishedNotifications({likes: false});
      store.detach();
      seeding.complete();

      await import;

      expect(store.needsPublishedNotificationImport, isFalse);
      expect(repository.synchronizations, isZero);
    });
  });

  // The outgoing account's store stays bound while its container outlives a
  // switch; it must stop writing the device keys the next account owns.
  group('account switch (#8313)', () {
    test(
      'a suspended store keeps account changes out of the device keys',
      () async {
        repository.receive({'app_locale': 'de'});
        await pumpEventQueue();
        expect(preferences.getString('app_locale'), 'de');

        await store.suspendProjection();
        var notifications = 0;
        final subscription = store.changes.listen((_) => notifications++);
        addTearDown(subscription.cancel);
        repository.receive({'app_locale': 'fr'});
        await pumpEventQueue();

        expect(preferences.getString('app_locale'), 'de');
        expect(store.read('app_locale'), 'fr');
        expect(notifications, 1);
      },
    );

    test('resuming projects the values held while suspended', () async {
      await store.suspendProjection();
      repository.receive({'app_locale': 'fr'});
      await pumpEventQueue();
      expect(preferences.getString('app_locale'), isNull);

      store.resumeProjection();
      await pumpEventQueue();

      expect(preferences.getString('app_locale'), 'fr');
    });
  });
}
