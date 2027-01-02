// ABOUTME: Tests for UserDataCleanupService identity change detection and cleanup
// ABOUTME: Validates that user-specific data is cleared when switching accounts

import 'dart:async';
import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:creator_sync/creator_sync.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:nostr_client/nostr_client.dart'
    show SharedPreferencesRelayStorage;
import 'package:notification_repository/notification_repository.dart';
import 'package:openvine/blocs/email_confirmation/email_confirmation_cubit.dart';
import 'package:openvine/features/confirmation/confirmation_access_providers.dart';
import 'package:openvine/features/hashtag_follows/data/shared_preferences_hashtag_subscription_store.dart';
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/models/known_account.dart';
import 'package:openvine/models/minor_account_review_status.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:openvine/repositories/email_confirmation_repository.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:openvine/services/account_label_service.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/account_state_write_barrier.dart';
import 'package:openvine/services/audio_sharing_preference_service.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth/pending_account_cleanup.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/creator_sync/prefs_sync_state_store.dart';
import 'package:openvine/services/curated_lists/curated_list_session_coordinator.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:openvine/services/dm_video_blur_preference_service.dart';
import 'package:openvine/services/explore_tab_preference.dart';
import 'package:openvine/services/language_preference_service.dart';
import 'package:openvine/services/messages_preference_service.dart';
import 'package:openvine/services/minor_account_review_status_store.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/seen_videos_service.dart';
import 'package:openvine/services/series_start_nudge_store.dart';
import 'package:openvine/services/share_recents_store.dart';
import 'package:openvine/services/sound_library_service.dart';
import 'package:openvine/services/stats_visibility_preferences.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/services/video_provenance_filter_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockSyncIndexClient extends Mock implements SyncIndexClient {}

class _HeldEmailCacheWrite extends InMemorySharedPreferencesStore {
  _HeldEmailCacheWrite(this.key) : super.withData({});

  final String key;
  final dispatched = Completer<void>();
  final release = Completer<void>();

  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (this.key == key) {
      dispatched.complete();
      await release.future;
    }
    return super.setValue(type, key, value);
  }
}

/// The repository that writes the per-account email confirmation cache. It
/// never reaches Keycast in these tests: only its preference cache is used.
EmailConfirmationRepository _emailConfirmations(SharedPreferences prefs) =>
    EmailConfirmationRepository(
      oauthClient: KeycastOAuth(
        config: const OAuthConfig(
          serverUrl: 'https://login.divine.video',
          clientId: 'c',
          redirectUri: 'divine://cb',
        ),
      ),
      readAccessToken: (_) async => null,
      preferences: prefs,
    );

const _restrictedReviewStatus = MinorAccountReviewStatus(
  restrictionStatus: AccountRestrictionStatus.restrictedMinorReview,
);

/// A [LocalSoundStore] that is always empty, standing in for a device whose
/// saved-sounds bucket has already been wiped by cleanup.
class _EmptyLocalSoundStore implements LocalSoundStore {
  @override
  Future<Map<String, Map<String, dynamic>>> readAll() async => {};

  @override
  Future<void> upsert(String id, Map<String, dynamic> body) async {}

  @override
  Future<void> remove(String id) async {}
}

void main() {
  group('UserDataCleanupService', () {
    late SharedPreferences prefs;
    late UserDataCleanupService service;

    setUpAll(() {
      registerFallbackValue(const SyncItemRef(SyncItemKind.sound, 'x'));
      registerFallbackValue(SyncIndexEntry.tombstone());
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      service = UserDataCleanupService(prefs);
    });

    test(
      'account removal clears only its own people suggestion dismissals',
      () async {
        final removed = 'a' * 64;
        final kept = 'b' * 64;
        await prefs.setStringList('find_people_dismissed_v1:$removed', [
          'c' * 64,
        ]);
        await prefs.setStringList('find_people_dismissed_v1:$kept', ['d' * 64]);
        await service.deleteAccountData(
          removed,
          userNpub: NostrKeyUtils.encodePubKey(removed),
          preserveActiveSession: true,
        );
        expect(prefs.containsKey('find_people_dismissed_v1:$removed'), isFalse);
        expect(prefs.getStringList('find_people_dismissed_v1:$kept'), [
          'd' * 64,
        ]);
      },
    );

    group('account blocklist recovery state', () {
      for (final action in [
        'delete',
        'sign-out-delete',
        'switch',
        'sign-out',
      ]) {
        test('$action scopes blocklist recovery state to its owner', () async {
          final owner = testPubkeyFromSeed(401);
          final other = testPubkeyFromSeed(402);
          final bases = [
            'blocked_users_list',
            'muted_users_list',
            'pending_blocks',
            'pending_unblocks',
            'blocklist_sync_state',
            'block_list_migrated_to_mute_list',
            'block_list_retired',
          ];
          for (final base in bases) {
            await prefs.setString('$base.$owner', 'owner-state');
            await prefs.setString('$base.$other', 'other-state');
          }
          if (action == 'delete') {
            await service.deleteAccountData(
              owner,
              userNpub: NostrKeyUtils.encodePubKey(owner),
              preserveActiveSession: true,
            );
          } else {
            await service.clearUserSpecificData(
              userPubkey: owner,
              deleteUserData: action == 'sign-out-delete',
              isIdentityChange: action == 'switch',
            );
          }
          for (final base in bases) {
            expect(
              prefs.containsKey('$base.$owner'),
              action == 'switch' || action == 'sign-out',
            );
            expect(prefs.getString('$base.$other'), 'other-state');
          }
        });
      }
    });

    group('For You creator choices', () {
      test(
        'account deletion clears only its own remembered preferences',
        () async {
          final removed = testPubkeyFromSeed(301);
          final kept = testPubkeyFromSeed(302);
          await prefs.setStringList(
            ForYouCreatorPreferences.storageKey(removed),
            [
              'creator-a',
            ],
          );
          await prefs.setStringList(ForYouCreatorPreferences.storageKey(kept), [
            'creator-b',
          ]);

          await service.deleteAccountData(
            removed,
            userNpub: NostrKeyUtils.encodePubKey(removed),
            preserveActiveSession: true,
          );

          expect(
            prefs.containsKey(ForYouCreatorPreferences.storageKey(removed)),
            isFalse,
          );
          expect(
            prefs.getStringList(ForYouCreatorPreferences.storageKey(kept)),
            [
              'creator-b',
            ],
          );
        },
      );

      test(
        'a sign-out that deletes the data clears only its own preferences',
        () async {
          final signedOut = testPubkeyFromSeed(304);
          final kept = testPubkeyFromSeed(305);
          await prefs.setStringList(
            ForYouCreatorPreferences.storageKey(signedOut),
            [
              'creator-a',
            ],
          );
          await prefs.setStringList(ForYouCreatorPreferences.storageKey(kept), [
            'creator-b',
          ]);

          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: signedOut,
          );

          expect(
            prefs.containsKey(ForYouCreatorPreferences.storageKey(signedOut)),
            isFalse,
          );
          expect(
            prefs.getStringList(ForYouCreatorPreferences.storageKey(kept)),
            [
              'creator-b',
            ],
          );
        },
      );

      test("an account switch keeps every account's preferences", () async {
        final owner = testPubkeyFromSeed(303);
        await prefs.setStringList(ForYouCreatorPreferences.storageKey(owner), [
          'creator-a',
        ]);

        await service.clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: owner,
        );

        expect(
          prefs.getStringList(ForYouCreatorPreferences.storageKey(owner)),
          [
            'creator-a',
          ],
        );
      });
    });

    group('series start nudges', () {
      test('account removal clears only its own remembered nudges', () async {
        final removed = testPubkeyFromSeed(301);
        final kept = testPubkeyFromSeed(302);
        await prefs.setStringList(SeriesStartNudgeStore.storageKey(removed), [
          'series-a',
        ]);
        await prefs.setStringList(SeriesStartNudgeStore.storageKey(kept), [
          'series-b',
        ]);

        await service.deleteAccountData(
          removed,
          userNpub: NostrKeyUtils.encodePubKey(removed),
          preserveActiveSession: true,
        );

        expect(
          prefs.containsKey(SeriesStartNudgeStore.storageKey(removed)),
          isFalse,
        );
        expect(prefs.getStringList(SeriesStartNudgeStore.storageKey(kept)), [
          'series-b',
        ]);
      });

      test(
        'a sign-out that deletes the data clears only its own nudges',
        () async {
          final signedOut = testPubkeyFromSeed(304);
          final kept = testPubkeyFromSeed(305);
          await prefs.setStringList(
            SeriesStartNudgeStore.storageKey(signedOut),
            [
              'series-a',
            ],
          );
          await prefs.setStringList(SeriesStartNudgeStore.storageKey(kept), [
            'series-b',
          ]);

          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: signedOut,
          );

          expect(
            prefs.containsKey(SeriesStartNudgeStore.storageKey(signedOut)),
            isFalse,
          );
          expect(prefs.getStringList(SeriesStartNudgeStore.storageKey(kept)), [
            'series-b',
          ]);
        },
      );

      test("an account switch keeps every account's nudges", () async {
        final owner = testPubkeyFromSeed(303);
        await prefs.setStringList(SeriesStartNudgeStore.storageKey(owner), [
          'series-a',
        ]);

        await service.clearUserSpecificData(isIdentityChange: true);

        expect(prefs.getStringList(SeriesStartNudgeStore.storageKey(owner)), [
          'series-a',
        ]);
      });
    });

    group('Explore tab choice', () {
      for (final removing in [false, true]) {
        test(
          'clears only the owner on ${removing ? 'account removal' : 'destructive sign-out'}',
          () async {
            final owner = testPubkeyFromSeed(307);
            final choice = ExploreTabPreference(prefs, owner);
            final other = ExploreTabPreference(prefs, testPubkeyFromSeed(308));
            await choice.select('lists');
            await other.select('popular');

            await service.clearUserSpecificData(isIdentityChange: true);
            expect(choice.selected, 'lists');
            if (removing) {
              await service.deleteAccountData(
                owner,
                userNpub: NostrKeyUtils.encodePubKey(owner),
                preserveActiveSession: true,
              );
            } else {
              await service.clearUserSpecificData(
                deleteUserData: true,
                userPubkey: owner,
              );
            }
            expect(choice.selected, isNull);
            expect(other.selected, 'popular');
          },
        );
      }
    });

    group('badge claimant rules', () {
      for (final removing in [false, true]) {
        test(
          'clears the right rule history on ${removing ? 'account removal' : 'destructive sign-out'}',
          () async {
            final owner = testPubkeyFromSeed(307);
            final other = testPubkeyFromSeed(308);
            await prefs.setString(
              BadgeClaimantRules.storageKey(owner),
              'rules',
            );
            await prefs.setString(BadgeClaimantRules.storageKey(other), 'kept');
            await service.clearUserSpecificData(isIdentityChange: true);
            expect(
              prefs.getString(BadgeClaimantRules.storageKey(owner)),
              'rules',
            );
            if (removing) {
              await service.deleteAccountData(
                owner,
                userNpub: NostrKeyUtils.encodePubKey(owner),
                preserveActiveSession: true,
              );
            } else {
              await service.clearUserSpecificData(
                deleteUserData: true,
                userPubkey: owner,
              );
            }
            expect(
              prefs.containsKey(BadgeClaimantRules.storageKey(owner)),
              isFalse,
            );
            expect(
              prefs.getString(BadgeClaimantRules.storageKey(other)),
              'kept',
            );
          },
        );
      }
    });

    group('unbound account projections', () {
      final choices = <String, Object>{
        'content_filter/spoiler': 'hide',
        'notifications/likesEnabled': false,
        'trusted_labeler/${testPubkeyFromSeed(209)}': true,
      };

      for (final entry in choices.entries) {
        test('detects an orphaned ${entry.key} projection', () async {
          final store = AccountPreferenceStore(prefs);
          addTearDown(store.dispose);
          await store.write(entry.key, entry.value);

          expect(service.shouldClearDataForUser('2' * 64), isTrue);
          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isTrue,
          );
        });
      }

      test(
        'identity cleanup removes every unbound projection family',
        () async {
          final store = AccountPreferenceStore(prefs);
          addTearDown(store.dispose);
          await store.writeValues(choices);
          await prefs.setBool('analytics_enabled', false);
          await prefs.setString(
            AccountPreferenceStore.projectionOwnerStorageKey,
            testPubkeyFromSeed(208),
          );

          await service.clearUserSpecificData(isIdentityChange: true);

          for (final key in choices.keys) {
            expect(prefs.containsKey(key), isFalse, reason: key);
          }
          expect(prefs.getBool('analytics_enabled'), isFalse);
          expect(
            prefs.getString(AccountPreferenceStore.projectionOwnerStorageKey),
            testPubkeyFromSeed(208),
          );
          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isFalse,
          );
        },
      );

      for (final preserveActiveSession in [false, true]) {
        test(
          'account removal ${preserveActiveSession ? 'preserves active' : 'clears departing'} '
          'unbound projections',
          () async {
            final store = AccountPreferenceStore(prefs);
            addTearDown(store.dispose);
            await store.writeValues(choices);

            await service.deleteAccountData(
              '2' * 64,
              userNpub: NostrKeyUtils.encodePubKey('2' * 64),
              preserveActiveSession: preserveActiveSession,
            );

            for (final entry in choices.entries) {
              expect(
                prefs.get(entry.key),
                preserveActiveSession ? entry.value : isNull,
                reason: entry.key,
              );
            }
          },
        );
      }
    });

    group('shouldClearDataForUser', () {
      test('returns false when same user is logging in', () async {
        const pubkey = 'abc123def456';
        await prefs.setString('current_user_pubkey_hex', pubkey);

        expect(service.shouldClearDataForUser(pubkey), isFalse);
      });

      test('returns true when different user was stored', () async {
        const oldPubkey = 'old_user_pubkey';
        const newPubkey = 'new_user_pubkey';
        await prefs.setString('current_user_pubkey_hex', oldPubkey);

        expect(service.shouldClearDataForUser(newPubkey), isTrue);
      });

      test('returns false on fresh install with no data', () {
        const pubkey = 'brand_new_user';

        expect(service.shouldClearDataForUser(pubkey), isFalse);
      });

      test(
        'returns true when orphaned user data exists without stored pubkey',
        () async {
          // No pubkey stored, but user-specific data exists
          await prefs.setStringList('curated_lists', ['list1', 'list2']);

          expect(service.shouldClearDataForUser('any_pubkey'), isTrue);
        },
      );

      test(
        'returns true when any user-specific key exists without pubkey',
        () async {
          // Test with a different user-specific key
          await prefs.setString('seen_video_ids', 'video1,video2');

          expect(service.shouldClearDataForUser('any_pubkey'), isTrue);
        },
      );

      test('keeps preserved legacy drafts for same-user re-login', () async {
        const pubkey = 'same_user_pubkey';
        await prefs.setString('vine_drafts', '[{"id":"draft1"}]');
        await service.markOwnerScopedLegacyDataForUser(pubkey);

        expect(service.shouldClearDataForUser(pubkey), isFalse);
      });

      test('clears preserved legacy drafts for a different user', () async {
        await prefs.setString('vine_drafts', '[{"id":"draft1"}]');
        await service.markOwnerScopedLegacyDataForUser('old_user_pubkey');

        expect(service.shouldClearDataForUser('new_user_pubkey'), isTrue);
      });

      test('does not take saved relays for data of another account', () async {
        await prefs.setStringList(SharedPreferencesRelayStorage.defaultKey, [
          'wss://relay.example',
        ]);

        expect(service.shouldClearDataForUser('any_pubkey'), isFalse);
      });

      test('clears unmarked legacy drafts as orphaned data', () async {
        await prefs.setString('vine_drafts', '[{"id":"draft1"}]');

        expect(service.shouldClearDataForUser('any_pubkey'), isTrue);
      });
    });

    group('account preferences after live services reset', () {
      test(
        'accepts an empty account state and preserves device preferences',
        () async {
          await prefs.setBool('analytics_enabled', true);

          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isFalse,
          );
          expect(prefs.getBool('analytics_enabled'), isTrue);
        },
      );

      test('accepts only the completed empty filter migration state', () async {
        await prefs.setBool(
          ContentFilterService.filterMigratedStorageKey,
          true,
        );

        expect(
          UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
          isFalse,
        );
        expect(
          prefs.get(ContentFilterService.filterMigratedStorageKey),
          isTrue,
        );
        // The terminal exception must not disable the incoming-account sweep.
        expect(service.shouldClearDataForUser('4' * 64), isTrue);
      });

      for (final marker in <({String name, Object value})>[
        (name: 'incomplete', value: false),
        (name: 'string', value: 'true'),
        (name: 'integer', value: 1),
        (name: 'list', value: <String>['true']),
      ]) {
        test('rejects a ${marker.name} filter migration marker', () async {
          SharedPreferences.setMockInitialValues({
            ContentFilterService.filterMigratedStorageKey: marker.value,
          });
          prefs = await SharedPreferences.getInstance();

          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isTrue,
          );
          expect(
            prefs.get(ContentFilterService.filterMigratedStorageKey),
            marker.value,
          );
        });
      }

      for (final payload in ['{}', 'unreadable filter settings']) {
        test('rejects retained filter settings: $payload', () async {
          await prefs.setBool(
            ContentFilterService.filterMigratedStorageKey,
            true,
          );
          await prefs.setString(
            ContentFilterService.filterPrefsStorageKey,
            payload,
          );

          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isTrue,
          );
          expect(
            prefs.getString(ContentFilterService.filterPrefsStorageKey),
            payload,
          );
        });
      }

      test(
        'rejects a retained legacy adult setting with a completed marker',
        () async {
          await prefs.setBool(
            ContentFilterService.filterMigratedStorageKey,
            true,
          );
          await prefs.setInt(
            ContentFilterService.legacyAdultContentPreferenceStorageKey,
            0,
          );

          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isTrue,
          );
          expect(
            prefs.getInt(
              ContentFilterService.legacyAdultContentPreferenceStorageKey,
            ),
            0,
          );
        },
      );

      test(
        'rejects other retained account preferences with an empty filter',
        () async {
          await prefs.setBool(
            ContentFilterService.filterMigratedStorageKey,
            true,
          );
          await prefs.setString(LanguagePreferenceService.prefsKey, 'es');

          expect(
            UserDataCleanupService.hasRetainedUserSpecificDataAfterReset(prefs),
            isTrue,
          );
          expect(prefs.getString(LanguagePreferenceService.prefsKey), 'es');
        },
      );
    });

    group('clearUserSpecificData', () {
      const verificationPubkey =
          'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';

      test(
        'forgets unreadable legacy policy without logging its account key',
        () async {
          final logs = LogCaptureService();
          await logs.clearAllLogs();
          final key = AccountPreferenceStore.legacyImportStorageKey(
            verificationPubkey,
          );
          await prefs.setString(key, 'unreadable legacy source');
          await service.clearUserSpecificData(
            userPubkey: verificationPubkey,
            forgetAccount: true,
          );
          expect(prefs.containsKey(key), isFalse);
          final messages = logs.getRecentLogs().map((entry) => entry.message);
          expect(messages, contains(startsWith('Cleared keys: ')));
          expect(messages, isNot(contains(contains(key))));
        },
      );

      test(
        'forgets the invite record without logging its account key',
        () async {
          final logs = LogCaptureService();
          await logs.clearAllLogs();
          const key = 'creator_highlight_invite_$verificationPubkey';
          await prefs.setString(key, '2026-11-20');

          await service.clearUserSpecificData(
            userPubkey: verificationPubkey,
            forgetAccount: true,
          );

          expect(prefs.containsKey(key), isFalse);
          final messages = logs.getRecentLogs().map((entry) => entry.message);
          expect(messages, contains(startsWith('Cleared keys: ')));
          expect(messages, isNot(contains(contains(key))));
        },
      );

      test('destructive delete purges only that account verification', () async {
        const otherPubkey =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
        await prefs.setBool('adult_content_verified_$verificationPubkey', true);
        await prefs.setBool('adult_content_verified_$otherPubkey', true);

        await service.clearUserSpecificData(
          deleteUserData: true,
          userPubkey: verificationPubkey,
        );

        expect(
          prefs.containsKey('adult_content_verified_$verificationPubkey'),
          isFalse,
        );
        expect(prefs.getBool('adult_content_verified_$otherPubkey'), isTrue);
      });

      test(
        'destructive sign-out purges only that account following cache',
        () async {
          const otherPubkey =
              'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
          await prefs.setString(
            'following_list_$verificationPubkey',
            '["followed"]',
          );
          await prefs.setBool(
            'following_prefetch_complete_$verificationPubkey',
            true,
          );
          await prefs.setString('following_list_$otherPubkey', '["other"]');
          await prefs.setBool('following_prefetch_complete_$otherPubkey', true);

          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: verificationPubkey,
          );

          expect(
            prefs.containsKey('following_list_$verificationPubkey'),
            isFalse,
          );
          expect(
            prefs.containsKey(
              'following_prefetch_complete_$verificationPubkey',
            ),
            isFalse,
          );
          expect(prefs.getString('following_list_$otherPubkey'), '["other"]');
          expect(
            prefs.getBool('following_prefetch_complete_$otherPubkey'),
            isTrue,
          );
        },
      );

      test('account switch preserves scoped verification', () async {
        await prefs.setBool('adult_content_verified_$verificationPubkey', true);

        await service.clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: verificationPubkey,
        );

        expect(
          prefs.getBool('adult_content_verified_$verificationPubkey'),
          isTrue,
        );
      });

      group('minor-account review status', () {
        const otherPubkey =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

        late MinorAccountReviewStatusStore store;

        setUp(() async {
          store = MinorAccountReviewStatusStore(prefs: prefs);
          await store.remember(verificationPubkey, _restrictedReviewStatus);
          await store.remember(otherPubkey, _restrictedReviewStatus);
        });

        test('destructive sign-out forgets only that account', () async {
          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: verificationPubkey,
          );

          expect(store.lastKnownRestrictedFor(verificationPubkey), isNull);
          expect(store.lastKnownRestrictedFor(otherPubkey), isTrue);
        });

        test('account switch keeps it', () async {
          await service.clearUserSpecificData(
            isIdentityChange: true,
            userPubkey: verificationPubkey,
          );

          expect(store.lastKnownRestrictedFor(verificationPubkey), isTrue);
        });
      });

      // The cache holds the account's email address, so it must not outlive
      // the account on this device.
      group('email confirmation cache', () {
        const otherPubkey =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

        late EmailConfirmationRepository confirmations;

        setUp(() async {
          confirmations = _emailConfirmations(prefs);
          await confirmations.remember(
            verificationPubkey,
            const EmailConfirmation.unconfirmed('leaving@example.com'),
          );
          await confirmations.remember(
            otherPubkey,
            const EmailConfirmation.unconfirmed('staying@example.com'),
          );
        });

        test('destructive sign-out forgets only that account', () async {
          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: verificationPubkey,
          );

          expect(
            confirmations.remembered(verificationPubkey),
            equals(const EmailConfirmation.unknown()),
          );
          expect(
            confirmations.remembered(otherPubkey),
            equals(const EmailConfirmation.unconfirmed('staying@example.com')),
          );
        });

        test('removing the account from the device forgets it', () async {
          await service.clearUserSpecificData(
            userPubkey: verificationPubkey,
            forgetAccount: true,
          );

          expect(
            confirmations.remembered(verificationPubkey),
            equals(const EmailConfirmation.unknown()),
          );
          expect(
            confirmations.remembered(otherPubkey),
            equals(const EmailConfirmation.unconfirmed('staying@example.com')),
          );
        });

        test('logs the cleared cache without its account key', () async {
          final logs = LogCaptureService();
          await logs.clearAllLogs();

          await service.clearUserSpecificData(
            userPubkey: verificationPubkey,
            forgetAccount: true,
          );

          final messages = logs.getRecentLogs().map((entry) => entry.message);
          expect(
            messages,
            contains(contains(EmailConfirmationRepository.storagePrefix)),
          );
          expect(
            messages,
            isNot(
              contains(
                contains(
                  EmailConfirmationRepository.storageKey(verificationPubkey),
                ),
              ),
            ),
          );
        });

        test('account switch keeps it', () async {
          await service.clearUserSpecificData(
            isIdentityChange: true,
            userPubkey: verificationPubkey,
          );

          expect(
            confirmations.remembered(verificationPubkey),
            equals(const EmailConfirmation.unconfirmed('leaving@example.com')),
          );
        });

        for (final (label, cleanup)
            in <(String, Future<int> Function(UserDataCleanupService))>[
              (
                'forgetting the current account',
                (service) => service.clearUserSpecificData(
                  userPubkey: verificationPubkey,
                  forgetAccount: true,
                ),
              ),
              (
                'deleting an account separately',
                (service) => service.deleteAccountData(
                  verificationPubkey,
                  userNpub: NostrKeyUtils.encodePubKey(verificationPubkey),
                  preserveActiveSession: true,
                ),
              ),
            ]) {
          test('$label drops a status reply still in flight', () async {
            final accountWrites = AccountStateWriteBarrier();
            final cleanupService = UserDataCleanupService(
              prefs,
              onAccountStateWritesStop: accountWrites.stop,
            );
            final requested = Completer<void>();
            final reply = Completer<http.Response>();
            final repository = EmailConfirmationRepository(
              oauthClient: KeycastOAuth(
                config: const OAuthConfig(
                  serverUrl: 'https://login.divine.video',
                  clientId: 'c',
                  redirectUri: 'divine://cb',
                ),
                httpClient: MockClient((request) {
                  requested.complete();
                  return reply.future;
                }),
              ),
              readAccessToken: (_) async => 'test-token',
              preferences: prefs,
              accountWrites: accountWrites,
            );
            final cubit = EmailConfirmationCubit(
              repository: repository,
              accountWrites: accountWrites,
            );
            addTearDown(cubit.close);

            final loading = cubit.loadFor(verificationPubkey);
            await requested.future;
            await cleanup(cleanupService);
            expect(
              repository.remembered(verificationPubkey),
              const EmailConfirmation.unknown(),
            );

            reply.complete(
              http.Response(
                jsonEncode({
                  'email': 'leaving@example.com',
                  'email_verified': false,
                  'public_key': verificationPubkey,
                  'verified_minor': false,
                }),
                200,
              ),
            );
            await loading;
            await prefs.reload();

            expect(cubit.state.email, isNull);
            expect(
              prefs.containsKey(
                EmailConfirmationRepository.storageKey(verificationPubkey),
              ),
              isFalse,
            );
            expect(
              repository.remembered(otherPubkey),
              const EmailConfirmation.unconfirmed('staying@example.com'),
            );
          });
        }

        test('forgets a cache write already dispatched to disk', () async {
          final key = EmailConfirmationRepository.storageKey(
            verificationPubkey,
          );
          final originalPlatform = SharedPreferencesStorePlatform.instance;
          final platform = _HeldEmailCacheWrite('flutter.$key');
          SharedPreferences.setMockInitialValues({});
          SharedPreferencesStorePlatform.instance = platform;
          addTearDown(() {
            if (!platform.release.isCompleted) platform.release.complete();
            SharedPreferences.setMockInitialValues({});
            SharedPreferencesStorePlatform.instance = originalPlatform;
          });
          final preferences = await SharedPreferences.getInstance();
          final accountWrites = AccountStateWriteBarrier();
          final cleanupReachedBarrier = Completer<void>();
          final cleanupService = UserDataCleanupService(
            preferences,
            onAccountStateWritesStop: (owner) {
              cleanupReachedBarrier.complete();
              return accountWrites.stop(owner);
            },
          );
          final repository = EmailConfirmationRepository(
            oauthClient: KeycastOAuth(
              config: const OAuthConfig(
                serverUrl: 'https://login.divine.video',
                clientId: 'c',
                redirectUri: 'divine://cb',
              ),
            ),
            readAccessToken: (_) async => null,
            preferences: preferences,
            accountWrites: accountWrites,
          );

          final write = repository.remember(
            verificationPubkey,
            const EmailConfirmation.unconfirmed('leaving@example.com'),
          );
          await platform.dispatched.future;
          var erased = false;
          final cleanup = cleanupService
              .clearUserSpecificData(
                userPubkey: verificationPubkey,
                forgetAccount: true,
              )
              .then((_) => erased = true);
          await cleanupReachedBarrier.future;
          await pumpEventQueue();
          expect(erased, isFalse);

          platform.release.complete();
          await write;
          await cleanup;
          await preferences.reload();
          expect(preferences.containsKey(key), isFalse);
        });
      });

      test('clears all user-specific keys from SharedPreferences', () async {
        // Set up some user-specific data
        await prefs.setString('curated_lists', '[]');
        await prefs.setStringList('subscribed_list_ids', ['sub1']);
        await prefs.setString('seen_video_ids', 'video1');
        await prefs.setBool('age_verified_16_plus', true);

        // Also set some device/app settings that should NOT be cleared
        await prefs.setString('relay_url', 'wss://relay.example.com');
        await prefs.setBool('analytics_enabled', false);

        await service.clearUserSpecificData();

        // User-specific data should be gone
        expect(prefs.containsKey('curated_lists'), isFalse);
        expect(prefs.containsKey('subscribed_list_ids'), isFalse);
        expect(prefs.containsKey('seen_video_ids'), isFalse);
        expect(prefs.containsKey('age_verified_16_plus'), isFalse);

        // Device/app settings should remain
        expect(prefs.getString('relay_url'), 'wss://relay.example.com');
        expect(prefs.getBool('analytics_enabled'), isFalse);
      });

      test('clears bookmark-related keys', () async {
        await prefs.setString('global_bookmarks', 'bookmark_data');
        await prefs.setInt('global_bookmarks_revision', 3);
        await prefs.setString('global_bookmarks_video_addresses', '{}');

        await service.clearUserSpecificData();

        expect(prefs.containsKey('global_bookmarks'), isFalse);
        expect(prefs.containsKey('global_bookmarks_revision'), isFalse);
        expect(prefs.containsKey('global_bookmarks_video_addresses'), isFalse);
      });

      // Each entry is a key a live service writes that the account-switch
      // sweep did not name. They are grouped because the failure is one
      // defect, not eight: the sweep list was never linked to the code that
      // writes these keys, so a key added later was never added here.
      final unsweptUserKeys = <String, String>{
        'account self-labels applied to new uploads':
            AccountLabelService.accountLabelStorageKey,
        'per-category content filter choices':
            ContentFilterService.filterPrefsStorageKey,
        'the content-filter migration flag guarding those choices':
            ContentFilterService.filterMigratedStorageKey,
        'the legacy adult-content preference used by that migration':
            ContentFilterService.legacyAdultContentPreferenceStorageKey,
        'the seen-videos migration flag guarding watch history':
            SeenVideosService.seenVideosMigratedStorageKey,
        'declared content language published on videos':
            LanguagePreferenceService.prefsKey,
        'the unscoped custom sound library':
            SoundLibraryService.customSoundsStorageKey,
        'whether this account audio is reusable by others':
            AudioSharingPreferenceService.prefsKey,
        'the Divine-hosted-only feed filter':
            DivineHostFilterService.showDivineHostedOnlyStorageKey,
        'the verified-only feed filter':
            VideoProvenanceFilterService.showVerifiedOnlyStorageKey,
      };

      for (final entry in unsweptUserKeys.entries) {
        test('identity change clears ${entry.key}', () async {
          await prefs.setString(entry.value, 'value_from_departing_account');

          await service.clearUserSpecificData(isIdentityChange: true);

          expect(
            prefs.containsKey(entry.value),
            isFalse,
            reason:
                'the incoming account must not inherit "${entry.value}" '
                'from the account that just signed out',
          );
        });
      }

      // Not a live key: the DM mute toggle that wrote it was withdrawn
      // (#7379). The literal is the name earlier builds stored under, so a
      // changed constant cannot silently stop clearing those installs.
      test(
        'identity change clears the set left by the withdrawn DM mute toggle',
        () async {
          await prefs.setString(
            'muted_conversations',
            '["conversation_id_from_departing_account"]',
          );

          await service.clearUserSpecificData(isIdentityChange: true);

          expect(prefs.containsKey('muted_conversations'), isFalse);
        },
      );

      test(
        'clears the labelers the departing account chose to trust',
        () async {
          await prefs.setStringList(
            ModerationLabelService.subscribedLabelersStorageKey,
            ['labeler_chosen_by_departing_account'],
          );

          await service.clearUserSpecificData(isIdentityChange: true);

          expect(
            prefs.getStringList(
              ModerationLabelService.subscribedLabelersStorageKey,
            ),
            isNull,
            reason:
                'the incoming account must not inherit moderation '
                'subscriptions chosen by the previous account (#6985)',
          );
        },
      );

      test('clears the departing account follow-as-labeler choice', () async {
        await prefs.setBool(
          ModerationLabelService.followingModerationEnabledStorageKey,
          true,
        );

        await service.clearUserSpecificData(isIdentityChange: true);

        expect(
          prefs.getBool(
            ModerationLabelService.followingModerationEnabledStorageKey,
          ),
          isNull,
          reason:
              'the incoming account must not inherit the choice to '
              'trust followed accounts as labelers (#6985)',
        );
      });

      test(
        'keeps the simulated Confirmation requirement across an identity '
        'change',
        () async {
          // A developer setting about the verifier, the same for every account.
          await prefs.setBool(confirmationRequirementSimulatedKey, true);

          await service.clearUserSpecificData(isIdentityChange: true);

          expect(prefs.getBool(confirmationRequirementSimulatedKey), isTrue);
        },
      );

      test(
        'clears the outgoing account stats projection on an identity change',
        () async {
          await prefs.setBool(
            StatsVisibilityPreferences.showTotalLoopsKey,
            false,
          );
          await prefs.setBool(
            StatsVisibilityPreferences.showVideoLoopsKey,
            true,
          );
          await prefs.setBool(
            StatsVisibilityPreferences.showPublishedDateKey,
            true,
          );
          // Positive control: the same sweep does clear an account-scoped key.
          await prefs.setBool(
            ModerationLabelService.followingModerationEnabledStorageKey,
            true,
          );

          await service.clearUserSpecificData(isIdentityChange: true);

          expect(
            prefs.containsKey(
              ModerationLabelService.followingModerationEnabledStorageKey,
            ),
            isFalse,
          );
          expect(
            prefs.getBool(StatsVisibilityPreferences.showTotalLoopsKey),
            isNull,
          );
          expect(
            prefs.getBool(StatsVisibilityPreferences.showVideoLoopsKey),
            isNull,
          );
          expect(
            prefs.getBool(StatsVisibilityPreferences.showPublishedDateKey),
            isNull,
          );
        },
      );

      test(
        'preserves legacy drafts on same-user non-destructive cleanup',
        () async {
          await prefs.setString('vine_drafts', '{"drafts": []}');

          await service.clearUserSpecificData();

          expect(prefs.containsKey('vine_drafts'), isTrue);
        },
      );

      test('clears legacy drafts on destructive cleanup', () async {
        await prefs.setString('vine_drafts', '{"drafts": []}');
        await service.markOwnerScopedLegacyDataForUser('abc123');

        await service.clearUserSpecificData(deleteUserData: true);

        expect(prefs.containsKey('vine_drafts'), isFalse);
        expect(
          prefs.containsKey(UserDataCleanupService.legacyDraftOwnerKey),
          isFalse,
        );
      });

      test('clears legacy drafts on identity change', () async {
        await prefs.setString('vine_drafts', '{"drafts": []}');
        await service.markOwnerScopedLegacyDataForUser('abc123');

        await service.clearUserSpecificData(isIdentityChange: true);

        expect(prefs.containsKey('vine_drafts'), isFalse);
        expect(
          prefs.containsKey(UserDataCleanupService.legacyDraftOwnerKey),
          isFalse,
        );
      });

      test(
        'clears the saved-sounds bucket on destructive account delete',
        () async {
          final pubkey = testPubkeyFromSeed(207);
          final bucketKey = SavedSoundsService.accountStorageKey(pubkey);
          await prefs.setString(bucketKey, '[{"id":"sound1"}]');

          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: pubkey,
          );

          expect(prefs.containsKey(bucketKey), isFalse);
        },
      );

      test('keeps the saved-sounds bucket on a plain account switch', () async {
        final pubkey = testPubkeyFromSeed(207);
        final bucketKey = SavedSoundsService.accountStorageKey(pubkey);
        await prefs.setString(bucketKey, '[{"id":"sound1"}]');

        await service.clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: pubkey,
        );

        // A switch (not a delete) preserves the library for switching back.
        expect(prefs.containsKey(bucketKey), isTrue);
      });

      test('clears the creator-sync cursor alongside the saved-sounds bucket '
          'on destructive account delete', () async {
        final pubkey = testPubkeyFromSeed(207);
        final cursorKey = PrefsSyncStateStore.appliedStorageKey(
          SyncItemKind.sound,
          pubkey,
        );
        await prefs.setString(
          cursorKey,
          '{"divine:sync:sound:s1":'
          '{"createdAt":1000,"bodyHash":"h"}}',
        );

        await service.clearUserSpecificData(
          deleteUserData: true,
          userPubkey: pubkey,
        );

        expect(prefs.containsKey(cursorKey), isFalse);
      });

      test('keeps the creator-sync cursor on a plain account switch', () async {
        final pubkey = testPubkeyFromSeed(207);
        final cursorKey = PrefsSyncStateStore.appliedStorageKey(
          SyncItemKind.sound,
          pubkey,
        );
        await prefs.setString(
          cursorKey,
          '{"divine:sync:sound:s1":'
          '{"createdAt":1000,"bodyHash":"h"}}',
        );

        await service.clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: pubkey,
        );

        expect(prefs.containsKey(cursorKey), isTrue);
      });

      test('does not let a reconcile after destructive cleanup mistake a '
          'wiped local cache for a mass delete', () async {
        final pubkey = testPubkeyFromSeed(207);
        // This device had already fully synced a 3-sound library before
        // the destructive cleanup below wipes its saved-sounds bucket.
        await PrefsSyncStateStore(prefs, pubkeyHex: pubkey).writeApplied(
          SyncItemKind.sound,
          {
            for (final id in ['s1', 's2', 's3'])
              'divine:sync:sound:$id': SyncItemState(
                createdAt: 1000,
                bodyHash: syncBodyHash({'label': id}),
              ),
          },
        );

        await service.clearUserSpecificData(
          deleteUserData: true,
          userPubkey: pubkey,
        );

        final index = _MockSyncIndexClient();
        when(
          () => index.fetch(SyncItemKind.sound, since: any(named: 'since')),
        ).thenAnswer((_) async => []);
        final repository = SoundSyncRepository(
          index: index,
          state: PrefsSyncStateStore(prefs, pubkeyHex: pubkey),
          local: _EmptyLocalSoundStore(),
        );

        await repository.reconcile();

        verifyNever(
          () => index.publish(
            any(),
            any(),
            latestKnownRemote: any(named: 'latestKnownRemote'),
          ),
        );
      });

      test('marks legacy draft owner only when legacy drafts exist', () async {
        await service.markOwnerScopedLegacyDataForUser('abc123');
        expect(
          prefs.containsKey(UserDataCleanupService.legacyDraftOwnerKey),
          isFalse,
        );

        await prefs.setString('vine_drafts', '{"drafts": []}');
        await service.markOwnerScopedLegacyDataForUser('abc123');

        expect(
          prefs.getString(UserDataCleanupService.legacyDraftOwnerKey),
          equals('abc123'),
        );
      });

      test('returns count of cleared keys', () async {
        // Set up some user-specific data
        await prefs.setString('curated_lists', '[]');
        await prefs.setString('seen_video_ids', 'video1');
        await prefs.setBool('age_verified_16_plus', true);

        final clearedCount = await service.clearUserSpecificData();

        expect(clearedCount, equals(3));
      });

      test('returns zero when no data to clear', () async {
        final clearedCount = await service.clearUserSpecificData();

        expect(clearedCount, equals(0));
      });

      test('accepts reason parameter for tracking', () async {
        await prefs.setString('curated_lists', '[]');

        // Should complete without error with various reasons
        final count1 = await service.clearUserSpecificData(
          reason: 'explicit_logout',
        );
        expect(count1, equals(1));

        // Reset data
        await prefs.setString('curated_lists', '[]');

        final count2 = await service.clearUserSpecificData(
          reason: 'identity_change',
        );
        expect(count2, equals(1));
      });

      test(
        'does NOT clear dynamic prefix keys without isIdentityChange',
        () async {
          // Set up dynamic pubkey-keyed caches
          await prefs.setString(
            'following_list_abc123',
            '["pubkey1","pubkey2"]',
          );
          await prefs.setString('relay_discovery_npub1abc', 'relay_data');
          // Also set a static user-specific key
          await prefs.setString('curated_lists', '[]');

          // Default isIdentityChange=false (same-user logout)
          await service.clearUserSpecificData(reason: 'explicit_logout');

          // Static keys should be cleared
          expect(prefs.containsKey('curated_lists'), isFalse);

          // Dynamic prefix keys should be PRESERVED
          expect(prefs.containsKey('following_list_abc123'), isTrue);
          expect(prefs.containsKey('relay_discovery_npub1abc'), isTrue);
        },
      );

      test('preserves every account-scoped cache on identity change', () async {
        for (final account in ['abc123', 'def456']) {
          await prefs.setString(
            'following_list_$account',
            '["pubkey1","pubkey2"]',
          );
          await prefs.setBool('following_prefetch_complete_$account', true);
          await prefs.setString('relay_discovery_npub1$account', 'relay_data');
        }
        // DM sync cursors are cleared by DmSyncState for the leaving pubkey,
        // not by preference cleanup.
        await prefs.setInt('dm.newestSyncedAt.abc123', 1700000000);
        await prefs.setInt('dm.oldestSyncedAt.abc123', 1699000000);

        await service.clearUserSpecificData(
          reason: 'identity_change',
          isIdentityChange: true,
        );

        for (final account in ['abc123', 'def456']) {
          expect(prefs.containsKey('following_list_$account'), isTrue);
          expect(
            prefs.containsKey('following_prefetch_complete_$account'),
            isTrue,
          );
          expect(prefs.containsKey('relay_discovery_npub1$account'), isTrue);
        }
        expect(prefs.containsKey('dm.newestSyncedAt.abc123'), isTrue);
        expect(prefs.containsKey('dm.oldestSyncedAt.abc123'), isTrue);
      });

      test(
        'does not include scoped cache keys in identity-change count',
        () async {
          await prefs.setString('curated_lists', '[]');
          await prefs.setString('vine_drafts', '{"drafts": []}');
          await prefs.setString('following_list_abc123', '["pubkey1"]');
          await prefs.setString('relay_discovery_npub1abc', 'data');

          final count = await service.clearUserSpecificData(
            reason: 'identity_change',
            isIdentityChange: true,
          );

          // 1 static + 1 owner-scoped legacy key.
          expect(count, equals(2));
          expect(prefs.containsKey('following_list_abc123'), isTrue);
          expect(prefs.containsKey('relay_discovery_npub1abc'), isTrue);
        },
      );

      test(
        'preserves scoped and unrelated caches on identity change',
        () async {
          await prefs.setString('some_other_cache_abc', 'data');
          await prefs.setString('following_list_abc123', '["pubkey1"]');

          await service.clearUserSpecificData(
            reason: 'identity_change',
            isIdentityChange: true,
          );

          expect(prefs.containsKey('some_other_cache_abc'), isTrue);
          expect(prefs.containsKey('following_list_abc123'), isTrue);
        },
      );

      test(
        'passes userPubkey and deleteUserData to onDatabaseCleanup',
        () async {
          String? receivedPubkey;
          var receivedDeleteUserData = false;
          service.onDatabaseCleanup =
              ({
                String? userPubkey,
                bool deleteUserData = false,
                bool preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                receivedPubkey = userPubkey;
                receivedDeleteUserData = deleteUserData;
              };

          await service.clearUserSpecificData(
            reason: 'explicit_logout',
            userPubkey: 'abc123',
            deleteUserData: true,
          );

          expect(receivedPubkey, equals('abc123'));
          expect(receivedDeleteUserData, isTrue);
        },
      );

      test(
        'passes deleteUserData=false by default to onDatabaseCleanup',
        () async {
          var receivedDeleteUserData = true;
          service.onDatabaseCleanup =
              ({
                String? userPubkey,
                bool deleteUserData = false,
                bool preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                receivedDeleteUserData = deleteUserData;
              };

          await service.clearUserSpecificData(reason: 'explicit_logout');

          expect(receivedDeleteUserData, isFalse);
        },
      );

      test(
        'does not throw database cleanup failure on non-destructive cleanup',
        () async {
          service.onDatabaseCleanup =
              ({
                String? userPubkey,
                bool deleteUserData = false,
                bool preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                throw StateError('cleanup failed');
              };

          await expectLater(service.clearUserSpecificData(), completes);
        },
      );

      test('throws database cleanup failure on destructive cleanup', () async {
        service.onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              throw StateError('cleanup failed');
            };

        await expectLater(
          service.clearUserSpecificData(deleteUserData: true),
          throwsA(isA<UserDataCleanupException>()),
        );
      });

      test('throws database cleanup failure on identity change', () async {
        service.onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              throw StateError('cleanup failed');
            };

        await expectLater(
          service.clearUserSpecificData(isIdentityChange: true),
          throwsA(isA<UserDataCleanupException>()),
        );
      });

      test('logs only the type of an unexpected cleanup failure', () async {
        await LogCaptureService().clearAllLogs();
        const privateContents = 'private cleanup cause sentinel';
        service.onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              throw StateError(privateContents);
            };

        await expectLater(
          service.clearUserSpecificData(isIdentityChange: true),
          throwsA(isA<UserDataCleanupException>()),
        );

        final messages = LogCaptureService()
            .getRecentLogs()
            .map((entry) => entry.message)
            .toList();
        expect(
          messages,
          contains('Account data cleanup failed (StateError)'),
        );
        expect(messages.join('\n'), isNot(contains(privateContents)));
      });

      test('preserves an existing typed required cleanup failure', () async {
        const privateContents = 'private cleanup cause sentinel';
        const cause = FormatException('Invalid cached row', privateContents);
        const failure = UserDataCleanupException(
          'Required cleanup blocked',
          cause,
        );
        service.onDatabaseCleanup =
            ({
              String? userPubkey,
              bool deleteUserData = false,
              bool preserveActiveSession = false,
              bool forgetAccount = false,
            }) async {
              throw failure;
            };

        await expectLater(
          service.clearUserSpecificData(isIdentityChange: true),
          throwsA(same(failure)),
        );
        expect(failure.cause, same(cause));
        expect(failure.toString(), 'Required cleanup blocked');
        expect(failure.toString(), isNot(contains(privateContents)));
      });

      test('claimLegacyRows calls onClaimLegacyRows callback', () async {
        String? receivedPubkey;
        service.onClaimLegacyRows = (String pubkey) async {
          receivedPubkey = pubkey;
        };

        await service.claimLegacyRows('abc123');

        expect(receivedPubkey, equals('abc123'));
      });

      test('claimLegacyRows is safe when callback not set', () async {
        // Should not throw
        await service.claimLegacyRows('abc123');
      });
    });

    group('deleteAccountData', () {
      test(
        'a refused local write drain preserves journals before erasure',
        () async {
          final owner = 'a' * 64;
          final key = 'account_state_divine/preferences/v1_${owner}_state';
          await prefs.setString(key, 'retained');
          const failure = UserDataCleanupException('local write drain failed');
          final cleanup = UserDataCleanupService(
            prefs,
            onAccountStateWritesStop: (_) async {
              throw failure;
            },
          );
          var databaseErased = false;
          cleanup.onDatabaseCleanup =
              ({
                String? userPubkey,
                bool deleteUserData = false,
                bool preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                databaseErased = true;
              };
          await expectLater(
            cleanup.clearUserSpecificData(
              userPubkey: owner,
              forgetAccount: true,
            ),
            throwsA(same(failure)),
          );
          expect(prefs.getString(key), 'retained');
          expect(databaseErased, isFalse);
        },
      );

      for (final forget in [false, true]) {
        test(
          'removes sync journals only when their account is '
          '${forget ? 'forgotten' : 'deleted'}',
          () async {
            final deletedPubkey = 'a' * 64;
            final otherPubkey = testPubkeyFromSeed(206);
            final deletedKeys = [
              'account_state_divine/preferences/v1_${deletedPubkey}_state',
              'account_state_divine/preferences/v1_$deletedPubkey',
              'badge_dismissal_event_${deletedPubkey}_state',
              'badge_dismissal_event_$deletedPubkey',
              'dismissed_badge_coordinates_$deletedPubkey',
              'dismissed_badge_awards_$deletedPubkey',
              'creator_highlight_presented_$deletedPubkey',
              'creator_highlight_invite_$deletedPubkey',
              'creator_week_milestones_$deletedPubkey',
              ...DmSyncState.readStateStorageKeys(deletedPubkey),
              ContentBlocklistRepository.moderationJournalKey(deletedPubkey),
              NotificationRepository.readStateStorageKey(deletedPubkey),
              NotificationPreferencesService.ticketsPublishedStorageKey(
                deletedPubkey,
              ),
              AccountPreferenceStore.legacyImportStorageKey(deletedPubkey),
            ];
            final otherKey =
                'account_state_divine/preferences/v1_${otherPubkey}_state';
            final otherJournal =
                ContentBlocklistRepository.moderationJournalKey(otherPubkey);
            final otherLegacyImport =
                AccountPreferenceStore.legacyImportStorageKey(otherPubkey);
            final savedSoundsKey = SavedSoundsService.accountStorageKey(
              deletedPubkey,
            );
            await prefs.setString(savedSoundsKey, '[]');
            for (final key in [
              ...deletedKeys,
              otherKey,
              otherJournal,
              otherLegacyImport,
            ]) {
              await prefs.setString(key, '{}');
            }
            await prefs.setBool(
              AccountPreferenceStore.migrationStorageKey(deletedPubkey),
              true,
            );
            await prefs.setBool(
              AccountPreferenceStore.migrationStorageKey(otherPubkey),
              true,
            );
            await prefs.setBool(
              AccountPreferenceStore.notificationMigrationStorageKey(
                deletedPubkey,
              ),
              true,
            );
            await prefs.setString(
              AccountPreferenceStore.projectionOwnerStorageKey,
              deletedPubkey,
            );
            await service.clearUserSpecificData(
              isIdentityChange: true,
              userPubkey: deletedPubkey,
            );
            for (final key in [
              ...deletedKeys,
              otherKey,
              otherJournal,
              otherLegacyImport,
            ]) {
              expect(prefs.containsKey(key), isTrue);
            }
            if (forget) {
              await service.clearUserSpecificData(
                userPubkey: deletedPubkey,
                forgetAccount: true,
              );
            } else {
              await service.deleteAccountData(
                deletedPubkey,
                userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
                preserveActiveSession: true,
              );
            }
            for (final key in deletedKeys) {
              expect(prefs.containsKey(key), isFalse, reason: key);
            }
            expect(prefs.containsKey(otherKey), isTrue);
            expect(prefs.containsKey(otherJournal), isTrue);
            expect(prefs.containsKey(otherLegacyImport), isTrue);
            expect(prefs.containsKey(savedSoundsKey), forget);
            expect(
              prefs.containsKey(
                AccountPreferenceStore.notificationMigrationStorageKey(
                  deletedPubkey,
                ),
              ),
              isFalse,
            );
            expect(
              prefs.containsKey(
                AccountPreferenceStore.migrationStorageKey(deletedPubkey),
              ),
              isFalse,
            );
            expect(
              prefs.getBool(
                AccountPreferenceStore.migrationStorageKey(otherPubkey),
              ),
              isTrue,
            );
            expect(
              prefs.containsKey(
                AccountPreferenceStore.projectionOwnerStorageKey,
              ),
              isFalse,
            );
          },
        );
      }

      test('removes only the deleted account hashtag follows', () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        final deletedStore = SharedPreferencesHashtagSubscriptionStore(
          prefs: prefs,
          pubkey: deletedPubkey,
        );
        final otherStore = SharedPreferencesHashtagSubscriptionStore(
          prefs: prefs,
          pubkey: otherPubkey,
        );
        await deletedStore.write('["one"]');
        await otherStore.write('["two"]');
        await service.clearUserSpecificData(
          isIdentityChange: true,
          userPubkey: deletedPubkey,
        );
        expect(await deletedStore.read(), '["one"]');
        expect(await otherStore.read(), '["two"]');
        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );
        expect(await deletedStore.read(), isNull);
        expect(await otherStore.read(), '["two"]');
      });

      test(
        'destructive session cleanup removes only that account follows',
        () async {
          final deletedPubkey = 'a' * 64;
          final otherPubkey = testPubkeyFromSeed(206);
          final deletedStore = SharedPreferencesHashtagSubscriptionStore(
            prefs: prefs,
            pubkey: deletedPubkey,
          );
          final otherStore = SharedPreferencesHashtagSubscriptionStore(
            prefs: prefs,
            pubkey: otherPubkey,
          );
          await deletedStore.write('["one"]');
          await otherStore.write('["two"]');
          await service.clearUserSpecificData(
            deleteUserData: true,
            userPubkey: deletedPubkey,
          );
          expect(await deletedStore.read(), isNull);
          expect(await otherStore.read(), '["two"]');
        },
      );

      test(
        'a queued inactive retry cannot broaden changed cleanup intent',
        () async {
          final removed = 'a' * 64;
          final active = testPubkeyFromSeed(206);
          await prefs.setString('current_user_pubkey_hex', active);
          await prefs.setString('vine_drafts', 'active drafts');
          await PendingAccountCleanup(
            userPubkey: removed,
            isIdentityChange: false,
            deleteUserData: true,
            preserveActiveSession: true,
          ).record(prefs);
          final gate = Completer<int>();
          final held = CuratedListSessionCoordinator.forPreferences(
            prefs,
          ).writes.runExclusive(() => gate.future);
          final pending = service.clearUserSpecificData(
            userPubkey: removed,
            deleteUserData: true,
          );
          final failsClosed = expectLater(
            pending,
            throwsA(isA<UserDataCleanupException>()),
          );
          await PendingAccountCleanup(
            userPubkey: active,
            isIdentityChange: false,
            deleteUserData: true,
          ).record(prefs);
          gate.complete(0);
          await held;
          await failsClosed;
          expect(prefs.getString('vine_drafts'), 'active drafts');
          expect(PendingAccountCleanup.read(prefs)!.userPubkey, active);
        },
      );

      test(
        'resuming inactive removal preserves the active account scope',
        () async {
          final removed = 'a' * 64;
          final active = testPubkeyFromSeed(206);
          await prefs.setString('current_user_pubkey_hex', active);
          await prefs.setString('vine_drafts', '{"drafts": ["active"]}');
          await service.markOwnerScopedLegacyDataForUser(active);
          var failDatabase = true;
          final scopes = <bool>[];
          service.onDatabaseCleanup =
              ({
                userPubkey,
                deleteUserData = false,
                preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                scopes.add(preserveActiveSession);
                if (failDatabase) throw StateError('database unavailable');
              };
          await expectLater(
            service.deleteAccountData(
              removed,
              userNpub: NostrKeyUtils.encodePubKey(removed),
              preserveActiveSession: true,
            ),
            throwsStateError,
          );
          final storedIntent = prefs.getString(
            PendingAccountCleanup.storageKey,
          )!;
          expect(storedIntent, contains('"version":2'));
          expect(
            PendingAccountCleanup.read(prefs)!.preserveActiveSession,
            isTrue,
          );
          failDatabase = false;
          await service.clearUserSpecificData(
            userPubkey: removed,
            deleteUserData: true,
          );
          expect(scopes, [true, true]);
          expect(prefs.getString('current_user_pubkey_hex'), active);
          expect(prefs.getString('vine_drafts'), '{"drafts": ["active"]}');
          expect(prefs.containsKey(PendingAccountCleanup.storageKey), isFalse);
        },
      );

      test(
        'deletes owner-scoped data without clearing shared preferences',
        () async {
          final deletedPubkey = 'a' * 64;
          final otherPubkey = testPubkeyFromSeed(206);
          final deletedNpub = NostrKeyUtils.encodePubKey(deletedPubkey);
          await prefs.setStringList('global_bookmarks', ['other-bookmark']);
          await prefs.setString('vine_drafts', '{"drafts": []}');
          await service.markOwnerScopedLegacyDataForUser(deletedPubkey);
          await prefs.setString(
            SavedSoundsService.accountStorageKey(deletedPubkey),
            '[{"id":"deleted-sound"}]',
          );
          await prefs.setString(
            SavedSoundsService.accountStorageKey(otherPubkey),
            '[{"id":"other-sound"}]',
          );
          await prefs.setString('following_list_$deletedPubkey', '[]');
          await prefs.setBool(
            'following_prefetch_complete_$deletedPubkey',
            true,
          );
          await prefs.setString('relay_discovery_$deletedNpub', '{}');
          final otherNpub = NostrKeyUtils.encodePubKey(otherPubkey);
          await prefs.setString('following_list_$otherPubkey', '["other"]');
          await prefs.setBool('following_prefetch_complete_$otherPubkey', true);
          await prefs.setString('relay_discovery_$otherNpub', '{"other":true}');

          await service.deleteAccountData(
            deletedPubkey,
            userNpub: deletedNpub,
            preserveActiveSession: true,
          );

          expect(prefs.getStringList('global_bookmarks'), ['other-bookmark']);
          expect(prefs.containsKey('vine_drafts'), isFalse);
          expect(
            prefs.containsKey(
              SavedSoundsService.accountStorageKey(deletedPubkey),
            ),
            isFalse,
          );
          expect(
            prefs.containsKey(
              SavedSoundsService.accountStorageKey(otherPubkey),
            ),
            isTrue,
          );
          expect(prefs.containsKey('following_list_$deletedPubkey'), isFalse);
          expect(
            prefs.containsKey('following_prefetch_complete_$deletedPubkey'),
            isFalse,
          );
          expect(prefs.containsKey('relay_discovery_$deletedNpub'), isFalse);
          expect(prefs.getString('following_list_$otherPubkey'), '["other"]');
          expect(
            prefs.getBool('following_prefetch_complete_$otherPubkey'),
            isTrue,
          );
          expect(
            prefs.getString('relay_discovery_$otherNpub'),
            '{"other":true}',
          );
        },
      );

      test("forgets only that account's minor-account review status", () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        final store = MinorAccountReviewStatusStore(prefs: prefs);
        await store.remember(deletedPubkey, _restrictedReviewStatus);
        await store.remember(otherPubkey, _restrictedReviewStatus);

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );

        expect(store.lastKnownRestrictedFor(deletedPubkey), isNull);
        expect(store.lastKnownRestrictedFor(otherPubkey), isTrue);
      });

      test("forgets only that account's email confirmation cache", () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = 'b' * 64;
        final confirmations = _emailConfirmations(prefs);
        await confirmations.remember(
          deletedPubkey,
          const EmailConfirmation.unconfirmed('deleted@example.com'),
        );
        await confirmations.remember(
          otherPubkey,
          const EmailConfirmation.unconfirmed('other@example.com'),
        );

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );

        expect(
          confirmations.remembered(deletedPubkey),
          equals(const EmailConfirmation.unknown()),
        );
        expect(
          confirmations.remembered(otherPubkey),
          equals(const EmailConfirmation.unconfirmed('other@example.com')),
        );
      });

      test("forgets only that account's Messages section choice", () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        final preference = MessagesPreferenceService(prefs);
        await preference.selectRooms(deletedPubkey, selected: true);
        await preference.selectRooms(otherPubkey, selected: true);

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );

        expect(preference.roomsSelected(deletedPubkey), isFalse);
        expect(preference.roomsSelected(otherPubkey), isTrue);
      });

      test("forgets only that account's video preview blur choice", () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        await DmVideoBlurPreferenceService(
          prefs,
          account: deletedPubkey,
        ).setBlurVideoPreviews(true);
        await DmVideoBlurPreferenceService(
          prefs,
          account: otherPubkey,
        ).setBlurVideoPreviews(true);

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );

        expect(
          DmVideoBlurPreferenceService(
            prefs,
            account: deletedPubkey,
          ).blurVideoPreviews,
          isFalse,
        );
        expect(
          DmVideoBlurPreferenceService(
            prefs,
            account: otherPubkey,
          ).blurVideoPreviews,
          isTrue,
        );
      });

      test("forgets only that account's typing indicator choice", () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        await DmTypingPreferenceService(
          prefs,
          account: deletedPubkey,
        ).setSharesTyping(true);
        await DmTypingPreferenceService(
          prefs,
          account: otherPubkey,
        ).setSharesTyping(true);

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: NostrKeyUtils.encodePubKey(deletedPubkey),
          preserveActiveSession: true,
        );

        expect(
          DmTypingPreferenceService.isShared(prefs, deletedPubkey),
          isFalse,
        );
        expect(DmTypingPreferenceService.isShared(prefs, otherPubkey), isTrue);
      });

      test('deletes device-wide user data when no session is active', () async {
        final deletedPubkey = 'a' * 64;
        final deletedNpub = NostrKeyUtils.encodePubKey(deletedPubkey);
        await prefs.setStringList('global_bookmarks', ['bookmark']);
        await prefs.setString('content_reports_history', '[]');
        await prefs.setString('vine_drafts', '{"drafts": []}');

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: deletedNpub,
          preserveActiveSession: false,
        );

        expect(prefs.containsKey('global_bookmarks'), isFalse);
        expect(prefs.containsKey('content_reports_history'), isFalse);
        expect(prefs.containsKey('vine_drafts'), isFalse);
      });

      test('preserves legacy drafts owned by another account', () async {
        final deletedPubkey = 'a' * 64;
        final otherPubkey = testPubkeyFromSeed(206);
        final deletedNpub = NostrKeyUtils.encodePubKey(deletedPubkey);
        await prefs.setString('vine_drafts', '{"drafts": []}');
        await service.markOwnerScopedLegacyDataForUser(otherPubkey);

        await service.deleteAccountData(
          deletedPubkey,
          userNpub: deletedNpub,
          preserveActiveSession: false,
        );

        expect(prefs.containsKey('vine_drafts'), isTrue);
        expect(
          prefs.getString(UserDataCleanupService.legacyDraftOwnerKey),
          otherPubkey,
        );
      });

      test('propagates database cleanup failures', () async {
        final deletedPubkey = 'a' * 64;
        final deletedNpub = NostrKeyUtils.encodePubKey(deletedPubkey);
        var preservedActiveSession = false;
        service.onDatabaseCleanup =
            ({
              userPubkey,
              deleteUserData = false,
              preserveActiveSession = false,
              forgetAccount = false,
            }) async {
              preservedActiveSession = preserveActiveSession;
              throw StateError('database unavailable');
            };

        await expectLater(
          service.deleteAccountData(
            deletedPubkey,
            userNpub: deletedNpub,
            preserveActiveSession: true,
          ),
          throwsA(isA<StateError>()),
        );
        expect(preservedActiveSession, isTrue);
      });

      for (final forget in [false, true]) {
        test(
          '${forget ? 'forgetting' : 'deleting'} an account clears its share '
          "recents and keeps another account's",
          () async {
            final removed = testPubkeyFromSeed(201);
            final kept = testPubkeyFromSeed(202);
            final recipient = testPubkeyFromSeed(203);
            final recents = ShareRecentsStore(
              prefs,
              loadProfiles: (keys) async => [
                for (final key in keys)
                  UserProfile(
                    pubkey: key,
                    rawData: const {},
                    createdAt: DateTime.utc(2026),
                    eventId: 'e' * 64,
                    displayName: 'Recipient',
                  ),
              ],
            );
            final cleanup = UserDataCleanupService(
              prefs,
              shareRecents: recents,
            );
            await recents.recordQueued(removed, [recipient]);
            await recents.recordQueued(kept, [recipient]);
            expect(recents.snapshot(removed).map((u) => u.pubkey), [recipient]);
            expect(
              prefs.containsKey(ShareRecentsStore.storageKey(removed)),
              isTrue,
            );

            if (forget) {
              await cleanup.clearUserSpecificData(
                userPubkey: removed,
                forgetAccount: true,
              );
            } else {
              await cleanup.deleteAccountData(
                removed,
                userNpub: NostrKeyUtils.encodePubKey(removed),
                preserveActiveSession: true,
              );
            }

            expect(
              prefs.containsKey(ShareRecentsStore.storageKey(removed)),
              isFalse,
            );
            expect(recents.snapshot(removed), isEmpty);
            expect(
              prefs.containsKey(ShareRecentsStore.storageKey(kept)),
              isTrue,
            );
            expect(recents.snapshot(kept).map((u) => u.pubkey), [recipient]);
          },
        );
      }
    });

    group('userSpecificKeys', () {
      // Asserting membership by literal is what let this list rot: the
      // previous version of this test pinned three keys no code had written
      // for months, so deleting them turned the suite red. Assert instead
      // that the list is composed from the constants the writing services
      // own, which is a property a renamed key cannot satisfy silently.
      test('is composed from the constants the writing services own', () {
        const keys = UserDataCleanupService.userSpecificKeys;

        expect(
          keys,
          containsAll(<String>[
            ModerationLabelService.subscribedLabelersStorageKey,
            ModerationLabelService.followingModerationEnabledStorageKey,
            AccountLabelService.accountLabelStorageKey,
            ContentFilterService.filterPrefsStorageKey,
            ContentFilterService.filterMigratedStorageKey,
            LanguagePreferenceService.prefsKey,
            AudioSharingPreferenceService.prefsKey,
            DivineHostFilterService.showDivineHostedOnlyStorageKey,
            VideoProvenanceFilterService.showVerifiedOnlyStorageKey,
            SoundLibraryService.customSoundsStorageKey,
          ]),
        );
      });

      test('does not reintroduce the writer-less keys removed in #8314', () {
        // Every entry below is a literal whose owning service has no
        // constant to reference yet. They are the remaining conversion work;
        // a key that reaches this list without a writer is the #8314 defect.
        // `muted_conversations` is the one deliberate exception: its writer
        // was withdrawn, and installs that used it still hold the value.
        expect(
          UserDataCleanupService.userSpecificKeys,
          isNot(
            anyElement(
              isIn(<String>[
                'user_lists',
                'bookmark_sets',
                'bookmark_published_hashes',
                'bookmark_pending_changes',
                'muted_items',
                'content_moderation_local_mutes',
                'content_moderation_subscribed_lists',
                'subscribed_labelers',
                'label_cache',
                'trusted_reporters',
                'report_cache',
              ]),
            ),
          ),
          reason:
              'these keys had no writer when they were removed; '
              'reintroducing one would be a silent no-op again',
        );
      });

      test('does NOT contain device/app settings', () {
        const keys = UserDataCleanupService.userSpecificKeys;

        // These should NOT be in the cleanup list
        expect(keys, isNot(contains('relay_url')));
        expect(keys, isNot(contains('analytics_enabled')));
        expect(keys, isNot(contains('current_user_pubkey_hex')));
      });
    });

    group('ownerScopedLegacyKeys', () {
      test('contains legacy draft storage', () {
        const keys = UserDataCleanupService.ownerScopedLegacyKeys;

        expect(keys, contains('vine_drafts'));
      });
    });

    group('identityChangePrefixes', () {
      test('contains only account-scoped cache categories', () {
        const prefixes = UserDataCleanupService.identityChangePrefixes;

        expect(prefixes, contains('following_list_'));
        expect(prefixes, contains('relay_discovery_'));
        expect(prefixes, isNot(contains('dm.newestSyncedAt.')));
        expect(prefixes, isNot(contains('dm.oldestSyncedAt.')));
      });

      test('does NOT contain non-dynamic prefixes', () {
        const prefixes = UserDataCleanupService.identityChangePrefixes;

        // Static keys should not be in prefix list
        expect(prefixes, isNot(contains('curated_lists')));
        expect(prefixes, isNot(contains('seen_video_ids')));
      });
    });

    group('retryUnfinishedSignOutCleanup (#8587)', () {
      final departing = 'a' * 64;
      final incoming = testPubkeyFromSeed(206);
      late bool databaseFails;
      late int sharedStoreCleanups;
      late List<String> retriedOwners;
      late int retryFailuresLeft;

      setUp(() {
        databaseFails = false;
        sharedStoreCleanups = 0;
        retriedOwners = [];
        retryFailuresLeft = 0;
        service
          ..onDatabaseCleanup =
              ({
                String? userPubkey,
                bool deleteUserData = false,
                bool preserveActiveSession = false,
                bool forgetAccount = false,
              }) async {
                if (databaseFails) throw StateError('database is locked');
              }
          ..onSharedStoresCleanup = () async {
            sharedStoreCleanups++;
          }
          ..onDepartedAccountDmCleanup = (owner) async {
            if (retryFailuresLeft > 0) {
              retryFailuresLeft--;
              throw StateError('database is locked');
            }
            retriedOwners.add(owner);
          };
      });

      Future<void> failedSignOut() async {
        databaseFails = true;
        await service.clearUserSpecificData(
          reason: 'explicit_logout',
          userPubkey: departing,
        );
        databaseFails = false;
      }

      test('a failed sign-out still clears the shared stores', () async {
        await failedSignOut();

        expect(sharedStoreCleanups, 1);
      });

      test('a completed sign-out leaves nothing to clear or retry', () async {
        await service.clearUserSpecificData(
          reason: 'explicit_logout',
          userPubkey: departing,
        );
        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );

        expect(sharedStoreCleanups, 0);
        expect(retriedOwners, isEmpty);
      });

      test("another account's sign-in deletes the departed account's DM "
          'rows', () async {
        await failedSignOut();

        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );

        expect(retriedOwners, [departing]);
      });

      test('a finished retry is not repeated', () async {
        await failedSignOut();
        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );
        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );

        expect(retriedOwners, [departing]);
      });

      test('a retry that fails again does not throw and is kept', () async {
        await failedSignOut();
        retryFailuresLeft = 1;

        await expectLater(
          service.retryUnfinishedSignOutCleanup(incomingPubkey: incoming),
          completes,
        );
        expect(retriedOwners, isEmpty);

        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );
        expect(retriedOwners, [departing]);
      });

      test('the departed account signing back in keeps its own rows and '
          'the retry', () async {
        await failedSignOut();

        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: departing,
        );
        expect(retriedOwners, isEmpty);

        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );
        expect(retriedOwners, [departing]);
      });

      test('an unreadable record does not throw and is replaced', () async {
        await prefs.setString(
          UserDataCleanupService.unfinishedSignOutCleanupKey,
          'not a list',
        );

        await expectLater(
          service.retryUnfinishedSignOutCleanup(incomingPubkey: incoming),
          completes,
        );
        expect(retriedOwners, isEmpty);

        await failedSignOut();
        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );
        expect(retriedOwners, [departing]);
      });

      test('a failed account switch is left to its pending cleanup', () async {
        databaseFails = true;
        await expectLater(
          service.clearUserSpecificData(
            reason: 'identity_change',
            isIdentityChange: true,
            userPubkey: departing,
          ),
          throwsA(isA<UserDataCleanupException>()),
        );
        expect(prefs.containsKey(PendingAccountCleanup.storageKey), isTrue);

        await service.retryUnfinishedSignOutCleanup(
          incomingPubkey: incoming,
        );

        expect(retriedOwners, isEmpty);
        expect(sharedStoreCleanups, 0);
      });
    });

    group('sweepRowsOfUnknownAccounts (#10276)', () {
      const knownPubkey =
          'a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1';
      const activePubkey =
          'c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3';

      late List<Set<String>> sweeps;

      setUp(() {
        sweeps = [];
        service.onConversationSweep = (keep) async {
          sweeps.add(keep);
          return 0;
        };
      });

      Future<void> rememberAccounts(List<String> pubkeys) => prefs.setString(
        kKnownAccountsKey,
        jsonEncode([
          for (final pubkey in pubkeys)
            KnownAccount(
              pubkeyHex: pubkey,
              authSource: AuthenticationSource.importedKeys,
              addedAt: DateTime.utc(2026),
              lastUsedAt: DateTime.utc(2026),
            ).toJson(),
        ]),
      );

      test(
        'keeps known and active share recents and forgets a removed owner',
        () async {
          final unknown = testPubkeyFromSeed(204);
          final recents = ShareRecentsStore(
            prefs,
            loadProfiles: (_) async => [],
          );
          final cleanup = UserDataCleanupService(prefs, shareRecents: recents);
          await rememberAccounts([knownPubkey]);
          await prefs.setString('current_user_pubkey_hex', activePubkey);
          for (final owner in [knownPubkey, activePubkey, unknown]) {
            await recents.recordQueued(owner, [testPubkeyFromSeed(205)]);
          }
          await cleanup.sweepRowsOfUnknownAccounts();
          expect(
            prefs.containsKey(ShareRecentsStore.storageKey(unknown)),
            isFalse,
          );
          expect(
            prefs.containsKey(ShareRecentsStore.storageKey(knownPubkey)),
            isTrue,
          );
          expect(
            prefs.containsKey(ShareRecentsStore.storageKey(activePubkey)),
            isTrue,
          );
        },
      );

      test('keeps the known accounts and the active one', () async {
        await rememberAccounts([knownPubkey]);
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(sweeps, [
          {knownPubkey, activePubkey},
        ]);
      });

      test('an emptied registry keeps only the active account', () async {
        await prefs.setString(kKnownAccountsKey, '');
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(sweeps, [
          {activePubkey},
        ]);
      });

      test('skips the sweep when the registry was never written', () async {
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(sweeps, isEmpty);
      });

      test('skips the sweep when the registry cannot be read', () async {
        await prefs.setString(kKnownAccountsKey, 'not json');

        await service.sweepRowsOfUnknownAccounts();

        expect(sweeps, isEmpty);
      });

      test('sweeps kept direct messages with the same accounts kept '
          '(#9772)', () async {
        final messageSweeps = <Set<String>>[];
        service
          ..onConversationSweep = null
          ..onDirectMessageSweep = (keep) async {
            messageSweeps.add(keep);
            return 0;
          };
        await rememberAccounts([knownPubkey]);
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(messageSweeps, [
          {knownPubkey, activePubkey},
        ]);
      });

      test('sweeps queued views with the same accounts kept', () async {
        final viewSweeps = <Set<String>>[];
        service.onQueuedViewSweep = (keep) async {
          viewSweeps.add(keep);
          return 0;
        };
        await rememberAccounts([knownPubkey]);
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(viewSweeps, [
          {knownPubkey, activePubkey},
        ]);
      });

      test(
        'sweeps kept video DMs with the same accounts kept, even as the only '
        'sweep wired',
        () async {
          final videoSweeps = <Set<String>>[];
          service
            ..onConversationSweep = null
            ..onKeptDmVideoSweep = (keep) async {
              videoSweeps.add(keep);
              return 0;
            };
          await rememberAccounts([knownPubkey]);
          await prefs.setString('current_user_pubkey_hex', activePubkey);

          await service.sweepRowsOfUnknownAccounts();

          expect(videoSweeps, [
            {knownPubkey, activePubkey},
          ]);
        },
      );

      test(
        'sweeps DM push tickets with the same accounts kept, even as the only '
        'sweep wired',
        () async {
          final ticketSweeps = <Set<String>>[];
          service
            ..onConversationSweep = null
            ..onDmPushTicketSweep = (keep) async {
              ticketSweeps.add(keep);
              return 0;
            };
          await rememberAccounts([knownPubkey]);
          await prefs.setString('current_user_pubkey_hex', activePubkey);

          await service.sweepRowsOfUnknownAccounts();

          expect(ticketSweeps, [
            {knownPubkey, activePubkey},
          ]);
        },
      );

      test('sweeps profile visits with the same accounts kept', () async {
        final visitSweeps = <Set<String>>[];
        service
          ..onConversationSweep = null
          ..onProfileVisitSweep = (keep) async {
            visitSweeps.add(keep);
            return 0;
          };
        await rememberAccounts([knownPubkey]);
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(visitSweeps, [
          {knownPubkey, activePubkey},
        ]);
      });

      test('removes the DM push-ticket flags of accounts the device no '
          'longer knows, keeping known and active ones', () async {
        const unknownPubkey =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
        String flag(String pubkey) =>
            NotificationPreferencesService.ticketsPublishedStorageKey(pubkey);
        // What the publisher stores now, and the bare flag an earlier build
        // stored: the sweep removes either.
        final stored = NotificationPreferencesService.encodeTicketDelivery((
          at: DateTime(2026, 12, 7),
          state: 'fingerprint',
        ));
        for (final owner in [knownPubkey, activePubkey, unknownPubkey]) {
          await prefs.setString(
            ContentBlocklistRepository.moderationJournalKey(owner),
            '{}',
          );
        }
        await prefs.setBool(flag(knownPubkey), true);
        await prefs.setString(flag(activePubkey), stored);
        await prefs.setString(flag(unknownPubkey), stored);
        await rememberAccounts([knownPubkey]);
        await prefs.setString('current_user_pubkey_hex', activePubkey);

        await service.sweepRowsOfUnknownAccounts();

        expect(prefs.containsKey(flag(knownPubkey)), isTrue);
        expect(prefs.containsKey(flag(activePubkey)), isTrue);
        expect(prefs.containsKey(flag(unknownPubkey)), isFalse);
        expect(
          prefs.containsKey(
            ContentBlocklistRepository.moderationJournalKey(unknownPubkey),
          ),
          isFalse,
        );
        expect(
          prefs.containsKey(
            ContentBlocklistRepository.moderationJournalKey(knownPubkey),
          ),
          isTrue,
        );
        expect(
          prefs.containsKey(
            ContentBlocklistRepository.moderationJournalKey(activePubkey),
          ),
          isTrue,
        );
      });

      test('a failing conversation sweep still sweeps queued views', () async {
        final viewSweeps = <Set<String>>[];
        service.onConversationSweep = (_) async =>
            throw StateError('database unavailable');
        service.onQueuedViewSweep = (keep) async {
          viewSweeps.add(keep);
          return 0;
        };
        await rememberAccounts([knownPubkey]);

        await service.sweepRowsOfUnknownAccounts();

        expect(viewSweeps, [
          {knownPubkey},
        ]);
      });

      test('a failing sweep does not fail the account cleanup', () async {
        await rememberAccounts([knownPubkey]);
        service.onConversationSweep = (_) async =>
            throw StateError('database unavailable');

        await expectLater(
          service.clearUserSpecificData(
            reason: 'explicit_logout',
            userPubkey: knownPubkey,
          ),
          completes,
        );
      });

      test('every account cleanup ends with a sweep', () async {
        await rememberAccounts([knownPubkey]);

        await service.clearUserSpecificData(
          reason: 'explicit_logout',
          userPubkey: knownPubkey,
        );
        await service.deleteAccountData(
          knownPubkey,
          userNpub: 'npub1unused',
          preserveActiveSession: false,
        );

        expect(sweeps, hasLength(2));
      });
    });
  });

  group('$UserDataCleanupException.diagnostic', () {
    test('names the account storage check that refused', () {
      const error = UserDataCleanupException(
        'Could not establish the account safely',
        AccountStorageException(
          'Account activation evidence requires recovery',
        ),
      );

      expect(
        error.diagnostic,
        'Could not establish the account safely '
        '(Account activation evidence requires recovery)',
      );
    });

    test('names only the type of any other cause', () {
      const error = UserDataCleanupException(
        'Required cleanup blocked',
        FormatException('Invalid cached row', 'private cleanup cause sentinel'),
      );

      expect(error.diagnostic, 'Required cleanup blocked (FormatException)');
    });

    test('is the message when nothing caused it', () {
      const error = UserDataCleanupException('Could not clear account cache');

      expect(error.diagnostic, 'Could not clear account cache');
    });
  });
}
