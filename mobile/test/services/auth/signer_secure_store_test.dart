// ABOUTME: Characterization tests for SignerSecureStore — the client-tier
// ABOUTME: collaborator extracted from AuthService (#4741, PR4).
//
// The store owns secure-storage persistence for external-signer credentials
// (NIP-46 bunker, NIP-55 Amber, Divine/Keycast OAuth) plus the per-account
// archive used when switching accounts. These tests run it against the shared
// channel-backed in-memory secure storage so the KeycastSession static calls it
// makes internally hit the same backing map.

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show NostrRemoteSignerInfo;
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:openvine/services/auth/signer_secure_store.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/test_pubkeys.dart';
import '../support/auth_service_test_harness.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

const _pubkeyA =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _pubkeyB =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _signerPubkey =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

NostrRemoteSignerInfo _bunkerInfo({String? userPubkey}) =>
    NostrRemoteSignerInfo(
      remoteSignerPubkey: _signerPubkey,
      relays: const ['wss://relay.example.com'],
      optionalSecret: 'secret123',
      nsec: 'nsec1examplevalueforroundtrip',
      userPubkey: userPubkey,
    );

KeycastSession _oauthSession(
  String userPubkey, {
  required String refresh,
  DateTime? expiresAt,
  String? grantType,
}) => KeycastSession(
  bunkerUrl: 'https://keycast.example.invalid',
  accessToken: 'synthetic-access',
  expiresAt: expiresAt,
  userPubkey: userPubkey,
  refreshToken: refresh,
  authorizationHandle: 'handle-of-$refresh',
  grantType: grantType,
);

const _sessionWithoutTokens = KeycastSession(
  bunkerUrl: 'https://keycast.example.invalid',
  accessToken: 'synthetic-access',
  userPubkey: _pubkeyA,
);

/// An archived session cut off in the middle, as a damaged entry would be.
const _damagedArchive =
    '{"access_token":"synthetic-access","refresh_token":"synthetic-refresh"';

/// Storage over [stored] that silently loses the writes to [lostWrites] and
/// the deletions of [lostDeletes].
///
/// Reading an entry in [unreadable] fails until it is replaced or deleted, as
/// on Android once a value can no longer be decrypted. Each entry of
/// [failingReads] makes one read of that key fail.
_MockSecureStorage _storageOver(
  Map<String, String> stored, {
  Set<String> lostWrites = const {},
  Set<String> lostDeletes = const {},
  Set<String> unreadable = const {},
  List<String> failingReads = const [],
}) {
  final damaged = {...unreadable};
  final failing = [...failingReads];
  final storage = _MockSecureStorage();
  when(() => storage.read(key: any(named: 'key'))).thenAnswer((call) async {
    final key = call.namedArguments[#key] as String;
    if (damaged.contains(key) || failing.remove(key)) {
      throw PlatformException(code: 'Exception encountered', message: 'read');
    }
    return stored[key];
  });
  when(
    () => storage.write(
      key: any(named: 'key'),
      value: any(named: 'value'),
    ),
  ).thenAnswer((call) async {
    final key = call.namedArguments[#key] as String;
    if (lostWrites.contains(key)) return;
    damaged.remove(key);
    stored[key] = call.namedArguments[#value] as String;
  });
  when(() => storage.delete(key: any(named: 'key'))).thenAnswer((call) async {
    final key = call.namedArguments[#key] as String;
    if (lostDeletes.contains(key)) return;
    damaged.remove(key);
    stored.remove(key);
  });
  return storage;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(SignerSecureStore, () {
    late AuthServiceChannelMocks mocks;
    late SignerSecureStore store;

    setUp(() {
      mocks = AuthServiceChannelMocks.install();
      store = SignerSecureStore(const FlutterSecureStorage());
    });

    tearDown(AuthServiceChannelMocks.remove);

    group('saveKeycastSession', () {
      test("files another account's session before replacing it", () async {
        await store.saveKeycastSession(
          _oauthSession(_pubkeyB, refresh: 'refresh-b'),
          ensureCurrent: () {},
        );
        final foreign = mocks.secureStorage['keycast_session']!;

        await store.saveKeycastSession(
          _oauthSession(_pubkeyA, refresh: 'refresh-a'),
          ensureCurrent: () {},
        );

        expect(mocks.secureStorage['keycast_session_$_pubkeyB'], foreign);
        expect(
          (await KeycastSession.load(const FlutterSecureStorage()))?.userPubkey,
          equals(_pubkeyA),
        );
        expect(mocks.secureStorage['keycast_refresh_token'], 'refresh-a');
      });

      test("replaces the same account's session without filing it", () async {
        for (final refresh in ['refresh-old', 'refresh-new']) {
          await store.saveKeycastSession(
            _oauthSession(_pubkeyA, refresh: refresh),
            ensureCurrent: () {},
          );
        }

        expect(mocks.secureStorage['keycast_refresh_token'], 'refresh-new');
        expect(
          mocks.secureStorage.containsKey('keycast_session_$_pubkeyA'),
          isFalse,
        );
      });

      group('over a refreshed session', () {
        final earlier = DateTime.utc(2999);
        final later = earlier.add(const Duration(seconds: 1));

        Future<String?> tokenLeftBySaving(
          KeycastSession session, {
          required KeycastSession over,
        }) async {
          for (final saved in [over, session]) {
            await store.saveKeycastSession(saved, ensureCurrent: () {});
          }
          final kept = await KeycastSession.load(const FlutterSecureStorage());
          // KeycastOAuth reads the standalone slot, so both must agree.
          expect(
            mocks.secureStorage['keycast_refresh_token'],
            equals(kept?.refreshToken),
          );
          return kept?.refreshToken;
        }

        test('keeps the later refresh when an earlier one is saved', () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(
              _pubkeyA,
              refresh: 'spent',
              expiresAt: earlier,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            over: _oauthSession(
              _pubkeyA,
              refresh: 'usable',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
          );

          expect(kept, equals('usable'));
        });

        test('gives the kept refresh its own token back when the standalone '
            'slot still holds the spent one', () async {
          await store.saveKeycastSession(
            _oauthSession(
              _pubkeyA,
              refresh: 'usable',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            ensureCurrent: () {},
          );
          mocks.secureStorage['keycast_refresh_token'] = 'spent';

          await store.saveKeycastSession(
            _oauthSession(
              _pubkeyA,
              refresh: 'spent',
              expiresAt: earlier,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            ensureCurrent: () {},
          );

          expect(mocks.secureStorage['keycast_refresh_token'], 'usable');
        });

        test("replaces another account's later refresh", () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(
              _pubkeyA,
              refresh: 'refresh-a',
              expiresAt: earlier,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            over: _oauthSession(
              _pubkeyB,
              refresh: 'refresh-b',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
          );

          expect(kept, equals('refresh-a'));
        });

        test('replaces an earlier refresh with a later one', () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(
              _pubkeyA,
              refresh: 'usable',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            over: _oauthSession(
              _pubkeyA,
              refresh: 'spent',
              expiresAt: earlier,
              grantType: KeycastSession.refreshTokenGrant,
            ),
          );

          expect(kept, equals('usable'));
        });

        test('keeps it when the sign-in being saved has expired', () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(
              _pubkeyA,
              refresh: 'spent',
              expiresAt: DateTime.utc(2000),
              grantType: KeycastSession.authorizationCodeGrant,
            ),
            over: _oauthSession(
              _pubkeyA,
              refresh: 'usable',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
          );

          expect(kept, equals('usable'));
        });

        test('replaces it with a new sign-in that expires sooner', () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(_pubkeyA, refresh: 'signed-in', expiresAt: earlier),
            over: _oauthSession(
              _pubkeyA,
              refresh: 'refreshed',
              expiresAt: later,
              grantType: KeycastSession.refreshTokenGrant,
            ),
          );

          expect(kept, equals('signed-in'));
        });

        test('replaces a sign-in that expires later', () async {
          final kept = await tokenLeftBySaving(
            _oauthSession(
              _pubkeyA,
              refresh: 'refreshed',
              expiresAt: earlier,
              grantType: KeycastSession.refreshTokenGrant,
            ),
            over: _oauthSession(
              _pubkeyA,
              refresh: 'signed-in',
              expiresAt: later,
              grantType: KeycastSession.authorizationCodeGrant,
            ),
          );

          expect(kept, equals('refreshed'));
        });
      });

      test("leaves another account's session in the slots when its own write "
          'does not land', () async {
        final foreign = _oauthSession(_pubkeyB, refresh: 'refresh-b');
        final slots = {
          'keycast_session': jsonEncode(foreign.toJson()),
          'keycast_refresh_token': 'refresh-b',
          'keycast_auth_handle': 'handle-of-refresh-b',
        };
        final stored = {...slots};

        await expectLater(
          SignerSecureStore(
            _storageOver(stored, lostWrites: {'keycast_session'}),
          ).saveKeycastSession(
            _oauthSession(_pubkeyA, refresh: 'refresh-a'),
            ensureCurrent: () {},
          ),
          throwsA(isA<AccountStorageException>()),
        );

        expect(stored, {
          ...slots,
          'keycast_session_$_pubkeyB': slots['keycast_session'],
        });
      });

      for (final slot in [
        'keycast_session',
        'keycast_refresh_token',
        'keycast_auth_handle',
      ]) {
        test('replaces a login whose $slot can no longer be read', () async {
          final foreign = _oauthSession(_pubkeyB, refresh: 'refresh-b');
          final own = _oauthSession(_pubkeyA, refresh: 'refresh-a');
          final stored = {
            'keycast_session': jsonEncode(foreign.toJson()),
            'keycast_refresh_token': 'refresh-b',
            'keycast_auth_handle': 'handle-of-refresh-b',
          };

          await SignerSecureStore(
            _storageOver(stored, unreadable: {slot}),
          ).saveKeycastSession(own, ensureCurrent: () {});

          expect(stored, {
            // A session holds its own tokens, so it is kept without the others.
            if (slot != 'keycast_session')
              'keycast_session_$_pubkeyB': jsonEncode(foreign.toJson()),
            'keycast_session': jsonEncode(own.toJson()),
            'keycast_refresh_token': 'refresh-a',
            'keycast_auth_handle': 'handle-of-refresh-a',
          });
        });
      }

      test('writes nothing when a newer sign-in took over during a failed '
          'read', () async {
        // The only slot read here, so that no later read notices the takeover.
        const slot = 'keycast_session';
        final stored = {slot: 'undecryptable'};
        final storage = _storageOver(stored);
        var readFailed = false;
        when(() => storage.read(key: slot)).thenAnswer((_) async {
          readFailed = true;
          throw PlatformException(code: 'Exception encountered');
        });

        await expectLater(
          SignerSecureStore(storage).saveKeycastSession(
            _oauthSession(_pubkeyA, refresh: 'refresh-a'),
            ensureCurrent: () {
              if (readFailed) throw const AccountActivationRetiredException();
            },
          ),
          throwsA(isA<AccountActivationRetiredException>()),
        );

        expect(stored, {slot: 'undecryptable'});
      });

      test('writes no further token once a newer sign-in took over', () async {
        final stored = <String, String>{};

        await expectLater(
          SignerSecureStore(_storageOver(stored)).saveKeycastSession(
            _oauthSession(_pubkeyA, refresh: 'refresh-a'),
            ensureCurrent: () {
              if (stored.containsKey('keycast_refresh_token')) {
                throw const AccountActivationRetiredException();
              }
            },
          ),
          throwsA(isA<AccountActivationRetiredException>()),
        );

        expect(stored.containsKey('keycast_auth_handle'), isFalse);
      });
    });

    group('bunker (NIP-46)', () {
      test("saveBunker files another account's login before replacing "
          'it', () async {
        await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyB));
        final foreign = mocks.secureStorage['bunker_info']!;

        await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyA));

        expect(mocks.secureStorage['bunker_info_$_pubkeyB'], foreign);
        expect((await store.loadBunker())?.userPubkey, equals(_pubkeyA));
      });

      test("saveBunker leaves another account's login in the slot when its own "
          'write does not land', () async {
        final foreign = _bunkerInfo(userPubkey: _pubkeyB).toString();
        final stored = {'bunker_info': foreign};

        await expectLater(
          SignerSecureStore(
            _storageOver(stored, lostWrites: {'bunker_info'}),
          ).saveBunker(_bunkerInfo(userPubkey: _pubkeyA), ensureCurrent: () {}),
          throwsA(isA<AccountStorageException>()),
        );

        expect(stored, {
          'bunker_info': foreign,
          'bunker_info_$_pubkeyB': foreign,
        });
      });

      test('saveBunker replaces a login that can no longer be read', () async {
        final own = _bunkerInfo(userPubkey: _pubkeyA);
        final stored = {
          'bunker_info': _bunkerInfo(userPubkey: _pubkeyB).toString(),
        };

        await SignerSecureStore(
          _storageOver(stored, unreadable: {'bunker_info'}),
        ).saveBunker(own, ensureCurrent: () {});

        expect(stored, {'bunker_info': own.toString()});
      });

      test(
        'saveBunker then loadBunker round-trips signer pubkey and relays',
        () async {
          await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyA));

          final loaded = await store.loadBunker();

          expect(loaded, isNotNull);
          expect(loaded!.remoteSignerPubkey, equals(_signerPubkey));
          expect(loaded.relays, equals(const ['wss://relay.example.com']));
          expect(loaded.userPubkey, equals(_pubkeyA));
        },
      );

      test('loadBunker returns null when nothing is stored', () async {
        expect(await store.loadBunker(), isNull);
      });

      test('clearBunker removes the stored bunker info', () async {
        await store.saveBunker(_bunkerInfo());
        expect(mocks.secureStorage['bunker_info'], isNotNull);

        await store.clearBunker();

        expect(mocks.secureStorage.containsKey('bunker_info'), isFalse);
        expect(await store.loadBunker(), isNull);
      });

      test('null storage no-ops on save/load/clear', () async {
        final nullStore = SignerSecureStore(null);

        await nullStore.saveBunker(_bunkerInfo());
        expect(await nullStore.loadBunker(), isNull);
        await nullStore.clearBunker();

        expect(mocks.secureStorage, isEmpty);
      });

      test('clearBunker swallows a storage delete failure', () async {
        // AuthService calls _clearBunkerInfo() unguarded on both the normal
        // and the post-key-deletion sign-out paths (#3588). Those callers rely
        // on this method absorbing and logging a keychain failure itself; if it
        // ever started throwing, a destructive sign-out would abort partway and
        // strand the session authenticated-in-memory with no keys on disk.
        final throwingStorage = _MockSecureStorage();
        when(
          () => throwingStorage.delete(key: any(named: 'key')),
        ).thenThrow(Exception('keychain unavailable'));

        await expectLater(
          SignerSecureStore(throwingStorage).clearBunker(),
          completes,
        );
      });
    });

    group('amber (NIP-55)', () {
      test("saveAmber files another account's login before replacing "
          'it', () async {
        await store.saveAmber(_pubkeyB, 'com.example.signer');

        await store.saveAmber(_pubkeyA, null, ensureCurrent: () {});

        expect(mocks.secureStorage, {
          'amber_pubkey': _pubkeyA,
          'amber_pubkey_$_pubkeyB': _pubkeyB,
          'amber_package_$_pubkeyB': 'com.example.signer',
        });
      });

      test('saveAmber replaces a login that can no longer be read', () async {
        final stored = {'amber_pubkey': _pubkeyB};

        await SignerSecureStore(
          _storageOver(stored, unreadable: {'amber_pubkey'}),
        ).saveAmber(_pubkeyA, 'com.example.signer', ensureCurrent: () {});

        expect(stored, {
          'amber_pubkey': _pubkeyA,
          'amber_package': 'com.example.signer',
        });
      });

      test('saveAmber keeps the original owner if an old package cannot be '
          'cleared before assigning a new owner', () async {
        final stored = {
          'amber_pubkey': _pubkeyB,
          'amber_package': 'com.example.signer',
        };

        await expectLater(
          SignerSecureStore(
            _storageOver(stored, lostDeletes: {'amber_package'}),
          ).saveAmber(_pubkeyA, null, ensureCurrent: () {}),
          throwsA(isA<AccountStorageException>()),
        );

        expect(stored['amber_pubkey'], _pubkeyB);
        expect(stored['amber_package_$_pubkeyB'], 'com.example.signer');
      });

      test('saveAmber then loadAmber round-trips pubkey and package', () async {
        await store.saveAmber(_pubkeyA, 'com.example.signer');

        final loaded = await store.loadAmber();

        expect(loaded, isNotNull);
        expect(loaded!.pubkey, equals(_pubkeyA));
        expect(loaded.package, equals('com.example.signer'));
      });

      test('saveAmber with null package stores only the pubkey', () async {
        await store.saveAmber(_pubkeyA, null);

        final loaded = await store.loadAmber();

        expect(loaded!.pubkey, equals(_pubkeyA));
        expect(loaded.package, isNull);
      });

      test(
        'saveAmber without a package removes the previous signer package',
        () async {
          await store.saveAmber(_pubkeyB, 'com.example.signer');
          await store.saveAmber(_pubkeyA, null);

          expect(await store.loadAmber(), (pubkey: _pubkeyA, package: null));
          expect(
            mocks.secureStorage['amber_package_$_pubkeyB'],
            'com.example.signer',
          );
        },
      );

      test('loadAmber returns null when nothing is stored', () async {
        expect(await store.loadAmber(), isNull);
      });

      test('clearAmber removes pubkey and package', () async {
        await store.saveAmber(_pubkeyA, 'com.example.signer');

        await store.clearAmber();

        expect(mocks.secureStorage.containsKey('amber_pubkey'), isFalse);
        expect(mocks.secureStorage.containsKey('amber_package'), isFalse);
        expect(await store.loadAmber(), isNull);
      });

      test('null storage no-ops on save/load/clear', () async {
        final nullStore = SignerSecureStore(null);

        await nullStore.saveAmber(_pubkeyA, 'com.example.signer');
        expect(await nullStore.loadAmber(), isNull);
        await nullStore.clearAmber();

        expect(mocks.secureStorage, isEmpty);
      });

      test('clearAmber swallows a storage delete failure', () async {
        // Same contract as clearBunker: AuthService clears Amber info
        // unguarded on the sign-out paths (#3588), so a keychain failure must
        // be absorbed and logged here rather than aborting the sign-out.
        final throwingStorage = _MockSecureStorage();
        when(
          () => throwingStorage.delete(key: any(named: 'key')),
        ).thenThrow(Exception('keychain unavailable'));

        await expectLater(
          SignerSecureStore(throwingStorage).clearAmber(),
          completes,
        );
      });

      test(
        'clearAmber keeps the owner after an ineffective package deletion',
        () async {
          final stored = {
            'amber_pubkey': _pubkeyA,
            'amber_package': 'com.example.signer',
          };

          await SignerSecureStore(
            _storageOver(stored, lostDeletes: {'amber_package'}),
          ).clearAmber();

          expect(stored['amber_pubkey'], _pubkeyA);
        },
      );

      test('clearAmber keeps the owner while the package cannot be '
          'deleted', () async {
        final stored = {
          'amber_pubkey': _pubkeyA,
          'amber_package': 'com.example.signer',
        };
        final storage = _storageOver(stored);
        when(
          () => storage.delete(key: 'amber_package'),
        ).thenThrow(Exception('keychain unavailable'));

        await SignerSecureStore(storage).clearAmber();

        expect(stored, contains('amber_pubkey'));
      });
    });

    group("signing in over another account's login", () {
      for (final (kind, slots, copy, signIn) in [
        (
          'Divine',
          {
            'keycast_session': jsonEncode(
              _oauthSession(_pubkeyB, refresh: 'refresh-b').toJson(),
            ),
            'keycast_refresh_token': 'refresh-b',
            'keycast_auth_handle': 'handle-of-refresh-b',
          },
          'keycast_session_$_pubkeyB',
          (SignerSecureStore store) => store.saveKeycastSession(
            _oauthSession(_pubkeyA, refresh: 'refresh-a'),
            ensureCurrent: () {},
          ),
        ),
        (
          'bunker',
          {'bunker_info': _bunkerInfo(userPubkey: _pubkeyB).toString()},
          'bunker_info_$_pubkeyB',
          (SignerSecureStore store) => store.saveBunker(
            _bunkerInfo(userPubkey: _pubkeyA),
            ensureCurrent: () {},
          ),
        ),
        (
          'Amber',
          {'amber_pubkey': _pubkeyB, 'amber_package': 'com.example.signer'},
          'amber_pubkey_$_pubkeyB',
          (SignerSecureStore store) =>
              store.saveAmber(_pubkeyA, null, ensureCurrent: () {}),
        ),
      ]) {
        test(
          'fails and keeps the $kind login whose copy did not land',
          () async {
            final stored = {...slots};

            await expectLater(
              signIn(
                SignerSecureStore(_storageOver(stored, lostWrites: {copy})),
              ),
              throwsA(isA<AccountStorageException>()),
            );

            expect(stored, slots);
          },
        );

        test('keeps the $kind login when its first read fails', () async {
          final stored = {...slots};

          await signIn(
            SignerSecureStore(
              _storageOver(stored, failingReads: [slots.keys.first]),
            ),
          );

          expect(stored[copy], slots.values.first);
        });
      }
    });

    group('clearKeycastSessionAndTokens', () {
      test('deletes the session, refresh token, and auth handle', () async {
        mocks.secureStorage['keycast_session'] = '{"bunker_url":"bunker://x"}';
        mocks.secureStorage['keycast_refresh_token'] = 'refresh-tok';
        mocks.secureStorage['keycast_auth_handle'] = 'handle';

        await store.clearKeycastSessionAndTokens();

        expect(mocks.secureStorage.containsKey('keycast_session'), isFalse);
        expect(
          mocks.secureStorage.containsKey('keycast_refresh_token'),
          isFalse,
        );
        expect(mocks.secureStorage.containsKey('keycast_auth_handle'), isFalse);
      });

      test('completes without throwing when nothing is stored', () async {
        await expectLater(store.clearKeycastSessionAndTokens(), completes);
      });

      for (final slot in ['keycast_refresh_token', 'keycast_auth_handle']) {
        test('keeps only the session, which names the owner, beside a $slot '
            'that cannot be deleted', () async {
          final stored = {
            'keycast_session': '{"bunker_url":"bunker://x"}',
            'keycast_refresh_token': 'refresh-tok',
            'keycast_auth_handle': 'handle',
          };
          final storage = _storageOver(stored);
          when(
            () => storage.delete(key: slot),
          ).thenAnswer((_) async => throw Exception('boom'));

          await expectLater(
            SignerSecureStore(storage).clearKeycastSessionAndTokens(),
            throwsException,
          );

          expect(stored.keys, unorderedEquals(['keycast_session', slot]));
        });
      }

      test(
        'rethrows the first delete error after attempting all deletes',
        () async {
          final throwingStorage = _MockSecureStorage();
          when(
            () => throwingStorage.delete(key: any(named: 'key')),
          ).thenAnswer((_) async {});
          when(
            () => throwingStorage.delete(key: 'keycast_session'),
          ).thenThrow(Exception('boom'));
          when(
            () => throwingStorage.read(key: any(named: 'key')),
          ).thenAnswer((_) async => null);
          final throwingStore = SignerSecureStore(throwingStorage);

          await expectLater(
            throwingStore.clearKeycastSessionAndTokens(),
            throwsA(isA<Exception>()),
          );
          // The standalone token/handle deletes still ran despite the failure.
          verify(
            () => throwingStorage.delete(key: 'keycast_refresh_token'),
          ).called(1);
          verify(
            () => throwingStorage.delete(key: 'keycast_auth_handle'),
          ).called(1);
        },
      );
    });

    group('discardForeignKeycastSession', () {
      for (final token in ['keycast_refresh_token', 'keycast_auth_handle']) {
        test('keeps the session, which names the owner, while the $token '
            'stays despite its deletion', () async {
          final session = _oauthSession(_pubkeyB, refresh: 'refresh-b');
          final raw = jsonEncode(session.toJson());
          final stored = {
            'keycast_session': raw,
            'keycast_refresh_token': session.refreshToken!,
            'keycast_auth_handle': session.authorizationHandle!,
          };

          await SignerSecureStore(
            _storageOver(stored, lostDeletes: {token}),
          ).discardForeignKeycastSession(_pubkeyA);

          expect(stored['keycast_session'], raw);
        });
      }
    });

    group('archive', () {
      test('archives active amber info under per-account keys', () async {
        await store.saveAmber(_pubkeyA, 'com.example.signer');

        await store.archive(_pubkeyA, AuthenticationSource.amber);

        expect(
          mocks.secureStorage['amber_pubkey_$_pubkeyA'],
          equals(_pubkeyA),
        );
        expect(
          mocks.secureStorage['amber_package_$_pubkeyA'],
          equals('com.example.signer'),
        );
      });

      test('archives active bunker info under per-account keys', () async {
        await store.saveBunker(_bunkerInfo());
        final activeBunker = mocks.secureStorage['bunker_info'];

        await store.archive(_pubkeyA, AuthenticationSource.bunker);

        expect(
          mocks.secureStorage['bunker_info_$_pubkeyA'],
          equals(activeBunker),
        );
      });

      test(
        'archives OAuth session when its userPubkey matches the account',
        () async {
          const session = KeycastSession(
            bunkerUrl: 'bunker://x',
            userPubkey: _pubkeyA,
          );
          await session.save(const FlutterSecureStorage());

          await store.archive(_pubkeyA, AuthenticationSource.divineOAuth);

          expect(
            mocks.secureStorage.containsKey('keycast_session_$_pubkeyA'),
            isTrue,
          );
        },
      );

      test(
        'refuses a switch when its own OAuth archive write did not land',
        () async {
          final raw = jsonEncode(
            _oauthSession(_pubkeyA, refresh: 'refresh-a').toJson(),
          );
          final stored = {'keycast_session': raw};

          await expectLater(
            SignerSecureStore(
              _storageOver(stored, lostWrites: {'keycast_session_$_pubkeyA'}),
            ).archive(
              _pubkeyA,
              AuthenticationSource.divineOAuth,
              throwOnFailure: true,
            ),
            throwsA(isA<AccountStorageException>()),
          );

          expect(stored, {'keycast_session': raw});
        },
      );

      test("files another account's OAuth session under its owner", () async {
        await store.saveKeycastSession(
          _oauthSession(_pubkeyB, refresh: 'refresh-b'),
          ensureCurrent: () {},
        );
        final foreign = mocks.secureStorage['keycast_session']!;

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage, {'keycast_session_$_pubkeyB': foreign});
      });

      test("files another account's bunker login under its owner", () async {
        await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyB));
        final foreign = mocks.secureStorage['bunker_info']!;

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage, {'bunker_info_$_pubkeyB': foreign});
      });

      test("files another account's Amber login under its owner", () async {
        await store.saveAmber(_pubkeyB, 'com.example.signer');

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage, {
          'amber_pubkey_$_pubkeyB': _pubkeyB,
          'amber_package_$_pubkeyB': 'com.example.signer',
        });
      });

      test("never files another account's unverifiable Amber login under this "
          'one', () async {
        const unverifiable = {'amber_pubkey': _pubkeyB, 'amber_package': ''};
        mocks.secureStorage.addAll(unverifiable);

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage, unverifiable);
      });

      test("never files another account's unverifiable bunker login under "
          'this one', () async {
        const unverifiable =
            'bunker://$_signerPubkey?relay=ws%3A%2F%2Frelay.example.com'
            '&userPubkey=$_pubkeyB';
        mocks.secureStorage['bunker_info'] = unverifiable;

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage, {'bunker_info': unverifiable});
      });

      test('never files a bunker login that names nobody under an account that '
          'signs in another way', () async {
        await store.saveBunker(_bunkerInfo());
        final ownerless = mocks.secureStorage['bunker_info'];

        await store.archive(_pubkeyA, AuthenticationSource.divineOAuth);

        expect(mocks.secureStorage, {'bunker_info': ownerless});
      });

      test("never files another account's bunker login under a bunker account "
          'when it could not be read at first', () async {
        final login = {
          'bunker_info': _bunkerInfo(userPubkey: _pubkeyB).toString(),
        };
        final stored = {...login};

        await SignerSecureStore(
          _storageOver(stored, failingReads: ['bunker_info', 'bunker_info']),
        ).archive(_pubkeyA, AuthenticationSource.bunker);

        expect(stored, login);
      });

      test('archives a bunker login that names an account signing in another '
          'way', () async {
        await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyA));
        final own = mocks.secureStorage['bunker_info'];

        await store.archive(_pubkeyA, AuthenticationSource.importedKeys);

        expect(mocks.secureStorage['bunker_info_$_pubkeyA'], own);
      });

      test(
        'skips OAuth archive when the session pubkey is null (legacy)',
        () async {
          const session = KeycastSession(bunkerUrl: 'bunker://x');
          await session.save(const FlutterSecureStorage());

          await store.archive(_pubkeyA, AuthenticationSource.divineOAuth);

          expect(
            mocks.secureStorage.containsKey('keycast_session_$_pubkeyA'),
            isFalse,
          );
        },
      );

      test('null storage no-ops', () async {
        await SignerSecureStore(
          null,
        ).archive(_pubkeyA, AuthenticationSource.amber);
        expect(mocks.secureStorage, isEmpty);
      });

      group('when the archive write fails', () {
        late SignerSecureStore throwingStore;

        setUp(() {
          final throwingStorage = _MockSecureStorage();
          when(
            () => throwingStorage.read(key: any(named: 'key')),
          ).thenAnswer((_) async => null);
          when(
            () => throwingStorage.read(key: 'bunker_info'),
          ).thenAnswer((_) async => 'bunker://a');
          when(
            () => throwingStorage.write(
              key: any(named: 'key'),
              value: any(named: 'value'),
            ),
          ).thenThrow(Exception('keychain unavailable'));
          throwingStore = SignerSecureStore(throwingStorage);
        });

        test('rethrows for a caller that depends on it landing', () async {
          // The in-place account switch does: the incoming sign-in overwrites
          // the shared slots this copies from, so carrying on past a failed
          // write destroys the leaving account's session for a log line.
          await expectLater(
            throwingStore.archive(
              _pubkeyA,
              AuthenticationSource.bunker,
              throwOnFailure: true,
            ),
            throwsA(isA<Exception>()),
          );
        });

        test('swallows it by default', () async {
          await expectLater(
            throwingStore.archive(_pubkeyA, AuthenticationSource.bunker),
            completes,
          );
        });
      });
    });

    group('restoreActiveKeys', () {
      test('restores archived amber to the active keys', () async {
        mocks.secureStorage['amber_pubkey_$_pubkeyA'] = _pubkeyA;
        mocks.secureStorage['amber_package_$_pubkeyA'] = 'com.example.signer';

        await store.restoreActiveKeys(_pubkeyA, AuthenticationSource.amber);

        expect(mocks.secureStorage['amber_pubkey'], equals(_pubkeyA));
        expect(
          mocks.secureStorage['amber_package'],
          equals('com.example.signer'),
        );
      });

      test('restores archived bunker to the active key', () async {
        await store.saveBunker(_bunkerInfo());
        final archived = mocks.secureStorage['bunker_info']!;
        mocks.secureStorage['bunker_info_$_pubkeyA'] = archived;
        await store.clearBunker();

        await store.restoreActiveKeys(_pubkeyA, AuthenticationSource.bunker);

        expect(mocks.secureStorage['bunker_info'], equals(archived));
      });

      for (final (description, owner, unreadable) in [
        ('names nobody', null, <String>{}),
        ('can no longer be read', _pubkeyA, {'bunker_info'}),
      ]) {
        test('replaces a shared bunker login that $description', () async {
          final archived = _bunkerInfo(userPubkey: _pubkeyA).toString();
          final stored = {
            'bunker_info': NostrRemoteSignerInfo(
              remoteSignerPubkey: _pubkeyB,
              relays: const ['wss://relay.example.com'],
              userPubkey: owner,
            ).toString(),
            'bunker_info_$_pubkeyA': archived,
          };

          await SignerSecureStore(
            _storageOver(stored, unreadable: unreadable),
          ).restoreActiveKeys(_pubkeyA, AuthenticationSource.bunker);

          expect(stored, {
            'bunker_info': archived,
            'bunker_info_$_pubkeyA': archived,
          });
        });
      }

      // An earlier version archived whatever the shared slots held.
      for (final (source, login) in [
        (
          AuthenticationSource.bunker,
          {'bunker_info': _bunkerInfo(userPubkey: _pubkeyB).toString()},
        ),
        (
          AuthenticationSource.amber,
          {'amber_pubkey': _pubkeyB, 'amber_package': 'com.example.signer'},
        ),
      ]) {
        test("does not restore another account's ${source.name} login from "
            "this account's archive", () async {
          final archived = {
            for (final MapEntry(:key, :value) in login.entries)
              '${key}_$_pubkeyA': value,
          };
          mocks.secureStorage.addAll(archived);

          await store.restoreActiveKeys(_pubkeyA, source);

          expect(mocks.secureStorage, archived);
        });
      }

      test(
        'restores a matching OAuth session and its standalone tokens',
        () async {
          const session = KeycastSession(
            bunkerUrl: 'bunker://x',
            userPubkey: _pubkeyA,
            refreshToken: 'refresh-tok',
            authorizationHandle: 'handle',
          );
          mocks.secureStorage['keycast_session_$_pubkeyA'] = jsonEncode(
            session.toJson(),
          );

          await store.restoreActiveKeys(
            _pubkeyA,
            AuthenticationSource.divineOAuth,
          );

          final restored = await KeycastSession.load(
            const FlutterSecureStorage(),
          );
          expect(restored?.userPubkey, equals(_pubkeyA));
          expect(
            mocks.secureStorage['keycast_refresh_token'],
            equals('refresh-tok'),
          );
          expect(mocks.secureStorage['keycast_auth_handle'], equals('handle'));
        },
      );

      for (final (description, refreshSlot) in [
        ('', 'newer-refresh'),
        (
          " and gives it back its token when another login's is there",
          'refresh-of-another-login',
        ),
      ]) {
        test('keeps a shared session of this account, which is newer than the '
            'archived one$description', () async {
          final archived = jsonEncode(
            _oauthSession(_pubkeyA, refresh: 'older-refresh').toJson(),
          );
          final session = _oauthSession(_pubkeyA, refresh: 'newer-refresh');
          final shared = jsonEncode(session.toJson());
          mocks.secureStorage.addAll({
            'keycast_session_$_pubkeyA': archived,
            'keycast_session': shared,
            'keycast_refresh_token': refreshSlot,
            'keycast_auth_handle': session.authorizationHandle!,
          });

          await store.restoreActiveKeys(
            _pubkeyA,
            AuthenticationSource.divineOAuth,
          );

          expect(mocks.secureStorage, {
            'keycast_session_$_pubkeyA': archived,
            'keycast_session': shared,
            'keycast_refresh_token': 'newer-refresh',
            'keycast_auth_handle': session.authorizationHandle,
          });
        });
      }

      for (final (description, shared, unreadable) in [
        (
          'names nobody',
          jsonEncode(const KeycastSession(bunkerUrl: 'bunker://x').toJson()),
          <String>{},
        ),
        ('is damaged', _damagedArchive, <String>{}),
        (
          'can no longer be read',
          jsonEncode(_oauthSession(_pubkeyA, refresh: 'unreadable').toJson()),
          {'keycast_session'},
        ),
      ]) {
        test('replaces a shared session that $description', () async {
          final session = _oauthSession(_pubkeyA, refresh: 'archived-refresh');
          final archived = jsonEncode(session.toJson());
          final stored = {
            'keycast_session_$_pubkeyA': archived,
            'keycast_session': shared,
          };

          await SignerSecureStore(
            _storageOver(stored, unreadable: unreadable),
          ).restoreActiveKeys(_pubkeyA, AuthenticationSource.divineOAuth);

          expect(stored, {
            'keycast_session_$_pubkeyA': archived,
            'keycast_session': archived,
            'keycast_refresh_token': 'archived-refresh',
            'keycast_auth_handle': session.authorizationHandle,
          });
        });
      }

      test("clears another login's tokens when the restored session has "
          'none', () async {
        final session = jsonEncode(_sessionWithoutTokens.toJson());
        mocks.secureStorage.addAll({
          'keycast_session_$_pubkeyA': session,
          'keycast_refresh_token': 'refresh-of-another-login',
          'keycast_auth_handle': 'handle-of-another-login',
        });

        await store.restoreActiveKeys(
          _pubkeyA,
          AuthenticationSource.divineOAuth,
        );

        expect(mocks.secureStorage, {
          'keycast_session_$_pubkeyA': session,
          'keycast_session': session,
        });
      });

      test("refuses to restore a session when another login's token cannot be "
          'cleared', () async {
        await expectLater(
          SignerSecureStore(
            _storageOver(
              {
                'keycast_session_$_pubkeyA': jsonEncode(
                  _sessionWithoutTokens.toJson(),
                ),
                'keycast_refresh_token': 'refresh-of-another-login',
              },
              lostDeletes: {'keycast_refresh_token'},
            ),
          ).restoreActiveKeys(_pubkeyA, AuthenticationSource.divineOAuth),
          throwsA(isA<AccountStorageException>()),
        );
      });

      test(
        'deletes a corrupt OAuth archive (null userPubkey) on restore',
        () async {
          const session = KeycastSession(bunkerUrl: 'bunker://x');
          mocks.secureStorage['keycast_session_$_pubkeyA'] = jsonEncode(
            session.toJson(),
          );

          await store.restoreActiveKeys(
            _pubkeyA,
            AuthenticationSource.divineOAuth,
          );

          expect(
            mocks.secureStorage.containsKey('keycast_session_$_pubkeyA'),
            isFalse,
          );
          expect(
            await KeycastSession.load(const FlutterSecureStorage()),
            isNull,
          );
        },
      );

      test(
        'refuses a damaged OAuth archive without quoting its tokens',
        () async {
          mocks.secureStorage['keycast_session_$_pubkeyA'] = _damagedArchive;

          await expectLater(
            store.restoreActiveKeys(_pubkeyA, AuthenticationSource.divineOAuth),
            throwsA(
              isA<FormatException>().having(
                (error) => error.toString(),
                'text',
                isNot(contains('synthetic')),
              ),
            ),
          );

          expect(mocks.secureStorage, {
            'keycast_session_$_pubkeyA': _damagedArchive,
          });
        },
      );

      test('local key-based sources clear stale global signer keys', () async {
        await store.saveBunker(_bunkerInfo());
        await store.saveAmber(_pubkeyA, 'com.example.signer');
        await const KeycastSession(
          bunkerUrl: 'bunker://x',
          userPubkey: _pubkeyB,
          refreshToken: 'target-refresh',
          authorizationHandle: 'target-handle',
        ).save(const FlutterSecureStorage());
        final archivedSession = mocks.secureStorage['keycast_session']!;
        mocks.secureStorage['keycast_session_$_pubkeyB'] = archivedSession;
        mocks.secureStorage['keycast_refresh_token'] = 'target-refresh';
        mocks.secureStorage['keycast_auth_handle'] = 'target-handle';

        await store.restoreActiveKeys(_pubkeyA, AuthenticationSource.nip07);

        expect(mocks.secureStorage.containsKey('bunker_info'), isFalse);
        expect(mocks.secureStorage.containsKey('amber_pubkey'), isFalse);
        expect(mocks.secureStorage.containsKey('keycast_session'), isFalse);
        expect(
          mocks.secureStorage.containsKey('keycast_refresh_token'),
          isFalse,
        );
        expect(mocks.secureStorage.containsKey('keycast_auth_handle'), isFalse);
        expect(
          mocks.secureStorage['keycast_session_$_pubkeyB'],
          archivedSession,
        );
      });

      for (final source in [
        AuthenticationSource.importedKeys,
        AuthenticationSource.amber,
        AuthenticationSource.bunker,
        AuthenticationSource.divineOAuth,
      ]) {
        test("files another account's logins before restoring an account "
            'signed in with ${source.name}', () async {
          await store.saveBunker(_bunkerInfo(userPubkey: _pubkeyB));
          await store.saveKeycastSession(
            _oauthSession(_pubkeyB, refresh: 'refresh-b'),
            ensureCurrent: () {},
          );
          await store.saveAmber(_pubkeyB, 'com.example.signer');
          final bunker = mocks.secureStorage['bunker_info']!;
          final session = mocks.secureStorage['keycast_session']!;

          await store.restoreActiveKeys(_pubkeyA, source);

          expect(mocks.secureStorage, {
            'bunker_info_$_pubkeyB': bunker,
            'keycast_session_$_pubkeyB': session,
            'amber_pubkey_$_pubkeyB': _pubkeyB,
            'amber_package_$_pubkeyB': 'com.example.signer',
          });
        });
      }

      for (final slot in ['keycast_session', 'bunker_info']) {
        test(
          'local restore clears a $slot that can no longer be read',
          () async {
            final stored = {slot: 'undecryptable'};

            await SignerSecureStore(
              _storageOver(stored, unreadable: {slot}),
            ).restoreActiveKeys(_pubkeyA, AuthenticationSource.importedKeys);

            expect(stored, isEmpty);
          },
        );
      }

      test(
        'local restore refuses an unacknowledged OAuth token deletion',
        () async {
          final slots = {
            'keycast_session': jsonEncode(
              _oauthSession(_pubkeyA, refresh: 'target-refresh').toJson(),
            ),
            'keycast_refresh_token': 'target-refresh',
          };
          final stored = {...slots};

          await expectLater(
            SignerSecureStore(
              _storageOver(stored, lostDeletes: {'keycast_refresh_token'}),
            ).restoreActiveKeys(_pubkeyA, AuthenticationSource.importedKeys),
            throwsA(isA<AccountStorageException>()),
          );

          // The session still says whose token this is.
          expect(stored, slots);
        },
      );

      test('null storage no-ops', () async {
        await SignerSecureStore(
          null,
        ).restoreActiveKeys(_pubkeyA, AuthenticationSource.amber);
        expect(mocks.secureStorage, isEmpty);
      });
    });

    group('returnForeignLogins', () {
      String sessionOf(String? owner, {String refresh = 'new-refresh'}) =>
          jsonEncode(
            KeycastSession(
              bunkerUrl: 'https://keycast.example.invalid',
              accessToken: 'synthetic-access',
              userPubkey: owner,
              refreshToken: refresh,
              authorizationHandle: 'handle',
            ).toJson(),
          );

      Map<String, String> sharedSession(
        String? owner, {
        String refresh = 'new-refresh',
        String handle = 'handle',
      }) => {
        'keycast_session': sessionOf(owner),
        'keycast_refresh_token': refresh,
        'keycast_auth_handle': handle,
      };

      Map<String, String> sharedBunker(
        List<String> owners, {
        String signer = _signerPubkey,
        String relay = 'wss://relay.example.com',
      }) => {
        'bunker_info': Uri(
          scheme: 'bunker',
          host: signer,
          queryParameters: {'relay': relay, 'userPubkey': owners},
        ).toString(),
      };

      Map<String, String> sharedAmber(
        String owner, {
        String package = 'com.example.signer',
      }) => {'amber_pubkey': owner, 'amber_package': package};

      Map<String, String> archived(String owner, Map<String, String> slots) => {
        for (final MapEntry(:key, :value) in slots.entries)
          '${key}_$owner': value,
      };

      test("moves another account's session into its archive and clears the "
          'shared slots', () async {
        mocks.secureStorage.addAll({
          ...sharedSession(_pubkeyB),
          // An older copy, whose refresh token has been spent since.
          'keycast_session_$_pubkeyB': sessionOf(
            _pubkeyB,
            refresh: 'spent-refresh',
          ),
        });

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, {
          'keycast_session_$_pubkeyB': sessionOf(_pubkeyB),
        });
      });

      test("moves another account's bunker login into its archive and clears "
          'the shared slot', () async {
        final login = sharedBunker([_pubkeyB]);
        mocks.secureStorage.addAll({
          ...login,
          'bunker_info_$_pubkeyB': sharedBunker([
            _pubkeyB,
          ], relay: 'wss://older.example.com')['bunker_info']!,
        });

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, {
          'bunker_info_$_pubkeyB': login['bunker_info'],
        });
      });

      test("moves another account's bunker login that names it in "
          'capitals', () async {
        final login = sharedBunker([_pubkeyB.toUpperCase()]);
        mocks.secureStorage.addAll(login);

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, {
          'bunker_info_$_pubkeyB': login['bunker_info'],
        });
      });

      test("moves another account's Amber login into its archive and clears "
          'the shared slots', () async {
        mocks.secureStorage.addAll(sharedAmber(_pubkeyB));

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, {
          'amber_pubkey_$_pubkeyB': _pubkeyB,
          'amber_package_$_pubkeyB': 'com.example.signer',
        });
      });

      // An earlier version archived whatever the shared slots held.
      for (final (kind, copy, own, strangers, nobodys) in [
        (
          'bunker',
          sharedBunker([_pubkeyB]),
          sharedBunker([_pubkeyB], relay: 'wss://newer.example.com'),
          sharedBunker([syntheticTestPubkey]),
          sharedBunker([]),
        ),
        (
          'Amber',
          sharedAmber(_pubkeyB),
          sharedAmber(_pubkeyB, package: 'com.example.newer'),
          sharedAmber(syntheticTestPubkey),
          sharedAmber('not-a-pubkey'),
        ),
      ]) {
        test("moves another account's $kind login out of this account's "
            'archive', () async {
          mocks.secureStorage.addAll(archived(_pubkeyA, copy));

          await store.returnForeignLogins(activeOwner: _pubkeyA);

          expect(mocks.secureStorage, archived(_pubkeyB, copy));
        });

        test("takes this account's $kind login out of another known account's "
            'archive', () async {
          mocks.secureStorage.addAll(archived(_pubkeyA, copy));

          await store.returnForeignLogins(
            activeOwner: _pubkeyB,
            knownAccounts: [_pubkeyA, _pubkeyB],
          );

          expect(mocks.secureStorage, archived(_pubkeyB, copy));
        });

        test("deletes this account's $kind login from another known account's "
            'archive when its own names nobody', () async {
          final own = archived(_pubkeyB, nobodys);
          mocks.secureStorage.addAll({...archived(_pubkeyA, copy), ...own});

          await store.returnForeignLogins(
            activeOwner: _pubkeyB,
            knownAccounts: [_pubkeyA, _pubkeyB],
          );

          expect(mocks.secureStorage, own);
        });

        test("leaves another known account's archive alone when its $kind "
            "login is not this account's", () async {
          final logins = {
            ...archived(_pubkeyA, strangers),
            ...archived(syntheticTestPubkey, strangers),
            ...archived(syntheticOtherTestPubkey, nobodys),
          };
          mocks.secureStorage.addAll(logins);

          await store.returnForeignLogins(
            activeOwner: _pubkeyB,
            knownAccounts: [
              _pubkeyA,
              syntheticTestPubkey,
              syntheticOtherTestPubkey,
            ],
          );

          expect(mocks.secureStorage, logins);
        });

        test("searches on after a known account's $kind login that cannot be "
            'read', () async {
          final unreadable = archived(syntheticTestPubkey, strangers);
          final stored = {...unreadable, ...archived(_pubkeyA, copy)};

          await expectLater(
            SignerSecureStore(
              _storageOver(stored, unreadable: unreadable.keys.toSet()),
            ).returnForeignLogins(
              activeOwner: _pubkeyB,
              knownAccounts: [syntheticTestPubkey, _pubkeyA],
            ),
            throwsA(isA<AccountStorageException>()),
          );

          expect(stored, {...unreadable, ...archived(_pubkeyB, copy)});
        });

        test("moves a stranger's $kind login out of the archive another "
            "account's is filed in", () async {
          mocks.secureStorage.addAll({
            ...copy,
            ...archived(_pubkeyB, strangers),
          });

          await store.returnForeignLogins(activeOwner: _pubkeyA);

          expect(mocks.secureStorage, {
            ...archived(_pubkeyB, copy),
            ...archived(syntheticTestPubkey, strangers),
          });
        });

        for (final activeOwner in [_pubkeyA, _pubkeyB]) {
          for (final unreadableDestination in [false, true]) {
            test('refuses to archive $kind for $activeOwner while the '
                'misplaced occupant cannot be moved (unreadable: '
                '$unreadableDestination)', () async {
              final occupant = archived(_pubkeyB, strangers);
              final blocked = archived(syntheticTestPubkey, nobodys);
              final logins = {...copy, ...occupant, ...blocked};
              final stored = {...logins};
              final subject = SignerSecureStore(
                _storageOver(
                  stored,
                  unreadable: unreadableDestination
                      ? occupant.keys.toSet()
                      : {},
                ),
              );

              await expectLater(
                subject.archive(
                  activeOwner,
                  AuthenticationSource.importedKeys,
                  throwOnFailure: true,
                ),
                throwsA(isA<AccountStorageException>()),
              );

              expect(stored, logins);
            });
          }
        }

        test('refuses to overwrite an unowned $kind archive', () async {
          final logins = {...copy, ...archived(_pubkeyB, nobodys)};
          mocks.secureStorage.addAll(logins);

          await expectLater(
            store.returnForeignLogins(activeOwner: _pubkeyA),
            throwsA(isA<AccountStorageException>()),
          );

          expect(mocks.secureStorage, logins);
        });

        test("drops the copy of another account's $kind login when that "
            'account has its own', () async {
          mocks.secureStorage.addAll({
            ...archived(_pubkeyA, copy),
            ...archived(_pubkeyB, own),
          });

          await store.returnForeignLogins(activeOwner: _pubkeyA);

          expect(mocks.secureStorage, archived(_pubkeyB, own));
        });

        for (final (description, occupant) in [
          ("a stranger's", strangers),
          ('one that names nobody', nobodys),
        ]) {
          test("keeps the copy of another account's $kind login while that "
              "account's archive holds $description", () async {
            final logins = {
              ...archived(_pubkeyA, copy),
              ...archived(_pubkeyB, occupant),
            };
            mocks.secureStorage.addAll(logins);

            await store.returnForeignLogins(activeOwner: _pubkeyA);

            expect(mocks.secureStorage, logins);
          });
        }
      }

      for (final slot in ['amber_pubkey', 'amber_package']) {
        test('cannot remove an account with an unreadable $slot in another '
            "known account's archive", () async {
          final stored = archived(_pubkeyA, sharedAmber(_pubkeyB));
          final subject = SignerSecureStore(
            _storageOver(stored, unreadable: {'${slot}_$_pubkeyA'}),
          );

          await expectLater(
            subject.clearAccount(_pubkeyB, knownAccounts: [_pubkeyA]),
            throwsA(isA<AccountStorageException>()),
          );

          expect(stored, archived(_pubkeyA, sharedAmber(_pubkeyB)));
        });
      }

      test('moves an Amber login with its own package, not one left in its '
          "account's archive", () async {
        final login = sharedAmber(_pubkeyB);
        mocks.secureStorage.addAll({
          ...archived(_pubkeyA, login),
          'amber_package_$_pubkeyB': 'com.example.left',
        });

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, archived(_pubkeyB, login));
      });

      test(
        'removes an orphaned package before assigning its archive an owner',
        () async {
          final login = {'amber_pubkey': _pubkeyB};
          final stored = {
            ...archived(_pubkeyA, login),
            'amber_package_$_pubkeyB': 'com.example.left',
          };

          await SignerSecureStore(_storageOver(stored)).returnForeignLogins(
            activeOwner: _pubkeyA,
          );

          expect(stored, archived(_pubkeyB, login));
        },
      );

      for (final activeOwner in [_pubkeyA, _pubkeyB]) {
        for (final login in [
          sharedAmber(_pubkeyB),
          {'amber_pubkey': _pubkeyB},
        ]) {
          test('archives $login for $activeOwner over a package left without '
              'its account', () async {
            mocks.secureStorage.addAll({
              ...login,
              'amber_package_$_pubkeyB': 'com.example.left',
            });

            await store.archive(
              activeOwner,
              AuthenticationSource.amber,
              throwOnFailure: true,
            );

            expect(mocks.secureStorage, {
              // The active account's own login also stays in the shared slots.
              if (activeOwner == _pubkeyB) ...login,
              ...archived(_pubkeyB, login),
            });
          });
        }
      }

      test('completes an archived Amber login whose move was cut '
          'short', () async {
        final login = sharedAmber(_pubkeyB);
        mocks.secureStorage.addAll({
          ...archived(_pubkeyA, login),
          'amber_pubkey_$_pubkeyB': _pubkeyB,
        });

        await store.returnForeignLogins(activeOwner: _pubkeyA);

        expect(mocks.secureStorage, archived(_pubkeyB, login));
      });

      for (final (description, slots) in [
        ("the active account's own session", sharedSession(_pubkeyA)),
        ('a session that names no owner', sharedSession(null)),
        ('a session with a malformed owner', sharedSession('not-a-pubkey')),
        (
          "a session with another session's refresh token",
          sharedSession(_pubkeyB, refresh: 'other-refresh'),
        ),
        (
          "a session with another session's handle",
          sharedSession(_pubkeyB, handle: 'other-handle'),
        ),
        ('an unreadable session', {'keycast_session': '{unreadable'}),
        ("the active account's own bunker login", sharedBunker([_pubkeyA])),
        ('a bunker login that names no owner', sharedBunker([])),
        (
          'a bunker login that names two owners',
          sharedBunker([_pubkeyB, _pubkeyA]),
        ),
        (
          'a bunker login with a malformed owner',
          sharedBunker(['not-a-pubkey']),
        ),
        (
          'a bunker login with a malformed signer key',
          sharedBunker([_pubkeyB], signer: 'not-a-pubkey'),
        ),
        (
          'a bunker login with an insecure relay',
          sharedBunker([_pubkeyB], relay: 'ws://relay.example.com'),
        ),
        ('an unreadable bunker login', {'bunker_info': '{unreadable'}),
        ("the active account's own Amber login", sharedAmber(_pubkeyA)),
        ('an Amber login with a malformed owner', sharedAmber('not-a-pubkey')),
        (
          'an Amber login with an empty package',
          sharedAmber(_pubkeyB, package: ''),
        ),
        ('an Amber package without an owner', {'amber_package': 'example'}),
      ]) {
        test('leaves $description in place, shared or archived', () async {
          final logins = {...slots, ...archived(_pubkeyA, slots)};
          mocks.secureStorage.addAll(logins);

          await store.returnForeignLogins(activeOwner: _pubkeyA);

          expect(mocks.secureStorage, logins);
        });
      }

      for (final slot in ['keycast_refresh_token', 'keycast_auth_handle']) {
        test("copies another account's session but clears nothing while its "
            '$slot cannot be read', () async {
          final slots = sharedSession(_pubkeyB);
          final stored = {...slots};

          await SignerSecureStore(
            _storageOver(stored, unreadable: {slot}),
          ).returnForeignLogins(activeOwner: _pubkeyA);

          expect(stored, {
            ...slots,
            'keycast_session_$_pubkeyB': slots['keycast_session'],
          });
        });
      }

      for (final (unreadable, slots) in [
        (
          'keycast_refresh_token',
          sharedSession(_pubkeyB, handle: 'other-handle'),
        ),
        (
          'keycast_auth_handle',
          sharedSession(_pubkeyB, refresh: 'other-refresh'),
        ),
      ]) {
        test("keeps another account's saved session when the shared one comes "
            "with another session's token and its $unreadable cannot be "
            'read', () async {
          final logins = {
            ...slots,
            'keycast_session_$_pubkeyB': sessionOf(_pubkeyB, refresh: 'saved'),
          };
          final stored = {...logins};

          await SignerSecureStore(
            _storageOver(stored, unreadable: {unreadable}),
          ).returnForeignLogins(activeOwner: _pubkeyA);

          expect(stored, logins);
        });
      }

      for (final (moment, tookOver, left) in [
        (
          'after the copy',
          (Map<String, String> stored) =>
              stored.containsKey('keycast_session_$_pubkeyB'),
          {'keycast_session', 'keycast_refresh_token', 'keycast_auth_handle'},
        ),
        (
          'after the first slot',
          (Map<String, String> stored) =>
              !stored.containsKey('keycast_refresh_token'),
          {'keycast_session', 'keycast_auth_handle'},
        ),
      ]) {
        test('clears no further slot when a newer sign-in took over '
            '$moment', () async {
          final stored = sharedSession(_pubkeyB);

          await expectLater(
            SignerSecureStore(_storageOver(stored)).returnForeignLogins(
              activeOwner: _pubkeyA,
              ensureCurrent: () {
                if (tookOver(stored)) {
                  throw const AccountActivationRetiredException();
                }
              },
            ),
            throwsA(isA<AccountActivationRetiredException>()),
          );

          expect(stored.keys, {...left, 'keycast_session_$_pubkeyB'});
        });
      }

      final session = sharedSession(_pubkeyB);
      final bunker = sharedBunker([_pubkeyB]);
      final amber = sharedAmber(_pubkeyB);
      for (final (login, slots, archive) in [
        (
          'shared session',
          session,
          {'keycast_session_$_pubkeyB': session['keycast_session']!},
        ),
        ('shared bunker login', bunker, archived(_pubkeyB, bunker)),
        ('shared Amber login', amber, archived(_pubkeyB, amber)),
        (
          "bunker login in this account's archive",
          archived(_pubkeyA, bunker),
          archived(_pubkeyB, bunker),
        ),
        (
          "Amber login in this account's archive",
          archived(_pubkeyA, amber),
          archived(_pubkeyB, amber),
        ),
      ]) {
        final MapEntry(key: ownerSlot, value: ownerValue) = slots.entries.first;

        test('keeps the $login while its copy did not land', () async {
          final stored = {...slots};

          await expectLater(
            SignerSecureStore(
              _storageOver(stored, lostWrites: {archive.keys.first}),
            ).returnForeignLogins(activeOwner: _pubkeyA),
            throwsA(isA<AccountStorageException>()),
          );

          expect(stored, slots);
        });

        test('refuses while the $login could not be deleted, and files it on '
            'the next try', () async {
          final stored = {...slots};
          final lostDeletes = {ownerSlot};
          final store = SignerSecureStore(
            _storageOver(stored, lostDeletes: lostDeletes),
          );

          await expectLater(
            store.returnForeignLogins(activeOwner: _pubkeyA),
            throwsA(isA<AccountStorageException>()),
          );
          // What names the owner goes last, so the next try can still file it.
          expect(stored, {ownerSlot: ownerValue, ...archive});

          lostDeletes.clear();
          await store.returnForeignLogins(activeOwner: _pubkeyA);
          expect(stored, archive);
        });
      }

      for (final (kind, copy) in [('bunker', bunker), ('Amber', amber)]) {
        test("leaves another account's $kind login in this account's archive "
            "while that account's own cannot be read", () async {
          final logins = {
            ...archived(_pubkeyA, copy),
            ...archived(_pubkeyB, copy),
          };
          final stored = {...logins};

          await SignerSecureStore(
            _storageOver(
              stored,
              unreadable: archived(_pubkeyB, copy).keys.toSet(),
            ),
          ).returnForeignLogins(activeOwner: _pubkeyA);

          expect(stored, logins);
        });
      }
    });

    group('clearArchive', () {
      test('deletes all per-account archived signer keys', () async {
        mocks.secureStorage['amber_pubkey_$_pubkeyA'] = _pubkeyA;
        mocks.secureStorage['amber_package_$_pubkeyA'] = 'com.example.signer';
        mocks.secureStorage['bunker_info_$_pubkeyA'] = 'bunker://x';
        mocks.secureStorage['keycast_session_$_pubkeyA'] = '{}';

        await store.clearArchive(_pubkeyA);

        expect(
          mocks.secureStorage.containsKey('amber_pubkey_$_pubkeyA'),
          isFalse,
        );
        expect(
          mocks.secureStorage.containsKey('amber_package_$_pubkeyA'),
          isFalse,
        );
        expect(
          mocks.secureStorage.containsKey('bunker_info_$_pubkeyA'),
          isFalse,
        );
        expect(
          mocks.secureStorage.containsKey('keycast_session_$_pubkeyA'),
          isFalse,
        );
      });

      test(
        'clearArchive keeps the owner after an ineffective package deletion',
        () async {
          final stored = {
            'amber_pubkey_$_pubkeyA': _pubkeyA,
            'amber_package_$_pubkeyA': 'com.example.signer',
          };

          await SignerSecureStore(
            _storageOver(stored, lostDeletes: {'amber_package_$_pubkeyA'}),
          ).clearArchive(_pubkeyA);

          expect(stored['amber_pubkey_$_pubkeyA'], _pubkeyA);
        },
      );

      test('keeps the Amber owner while the package cannot be '
          'deleted', () async {
        final stored = {
          'amber_pubkey_$_pubkeyA': _pubkeyA,
          'amber_package_$_pubkeyA': 'com.example.signer',
        };
        final storage = _storageOver(stored);
        when(
          () => storage.delete(key: 'amber_package_$_pubkeyA'),
        ).thenThrow(Exception('keychain unavailable'));

        await SignerSecureStore(storage).clearArchive(_pubkeyA);

        expect(stored, contains('amber_pubkey_$_pubkeyA'));
      });

      test('null storage no-ops', () async {
        await SignerSecureStore(null).clearArchive(_pubkeyA);
        expect(mocks.secureStorage, isEmpty);
      });
    });

    group('hasArchive', () {
      test('amber: true when archived, false when absent', () async {
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.amber),
          isFalse,
        );

        mocks.secureStorage['amber_pubkey_$_pubkeyA'] = _pubkeyA;

        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.amber),
          isTrue,
        );
      });

      test('bunker: true when archived, false when absent', () async {
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.bunker),
          isFalse,
        );

        mocks.secureStorage['bunker_info_$_pubkeyA'] = 'bunker://x';

        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.bunker),
          isTrue,
        );
      });

      test(
        'divineOAuth: true only when the archived session pubkey matches',
        () async {
          const matching = KeycastSession(
            bunkerUrl: 'bunker://x',
            userPubkey: _pubkeyA,
          );
          mocks.secureStorage['keycast_session_$_pubkeyA'] = jsonEncode(
            matching.toJson(),
          );

          expect(
            await store.hasArchive(_pubkeyA, AuthenticationSource.divineOAuth),
            isTrue,
          );

          const mismatched = KeycastSession(
            bunkerUrl: 'bunker://x',
            userPubkey: _pubkeyB,
          );
          mocks.secureStorage['keycast_session_$_pubkeyA'] = jsonEncode(
            mismatched.toJson(),
          );

          expect(
            await store.hasArchive(_pubkeyA, AuthenticationSource.divineOAuth),
            isFalse,
          );
        },
      );

      test(
        'divineOAuth: a damaged archive is logged without its tokens',
        () async {
          await LogCaptureService().clearAllLogs();
          addTearDown(LogCaptureService().clearAllLogs);
          mocks.secureStorage['keycast_session_$_pubkeyA'] = _damagedArchive;

          expect(
            await store.hasArchive(_pubkeyA, AuthenticationSource.divineOAuth),
            isFalse,
          );

          final logged = LogCaptureService()
              .getRecentLogs()
              .map((entry) => entry.message)
              .where((message) => message.contains('hasArchive'));
          expect(logged, hasLength(1));
          expect(logged.single, isNot(contains('synthetic')));
        },
      );

      test('local key-based sources always return false', () async {
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.nip07),
          isFalse,
        );
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.importedKeys),
          isFalse,
        );
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.none),
          isFalse,
        );
        expect(
          await store.hasArchive(_pubkeyA, AuthenticationSource.automatic),
          isFalse,
        );
      });

      test('null storage returns false', () async {
        expect(
          await SignerSecureStore(
            null,
          ).hasArchive(_pubkeyA, AuthenticationSource.amber),
          isFalse,
        );
      });
    });
  });
}
