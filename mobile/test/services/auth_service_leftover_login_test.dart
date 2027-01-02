// ABOUTME: Accounts on a device that still stores the login of another account.
// ABOUTME: An iOS reinstall or a switch from an Amber account left it there.

import 'dart:convert';

import 'package:cache_sync/cache_sync.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart'
    show SharedPreferencesRelayStorage;
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show Nip19, NostrRemoteSigner, NostrRemoteSignerInfo;
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/shared_channel_override.dart';
import '../helpers/test_pubkeys.dart';
import '../test_setup.dart';

class _MockDiscovery extends Mock implements RelayDiscoveryService {}

class _MockRemoteSigner extends Mock implements NostrRemoteSigner {}

FlutterSecureStorage _keychainStorage(KeychainAccessibility accessibility) =>
    FlutterSecureStorage(
      iOptions: IOSOptions(accessibility: accessibility),
      mOptions: MacOsOptions(accessibility: accessibility),
    );

void main() {
  setupTestEnvironment();

  group('AuthService with a login another account left behind', () {
    const relay = 'wss://relay.example.invalid';
    final keptOwner = testPubkeyFromSeed(7);
    final remoteSigner = testPubkeyFromSeed(9);
    final importedKey = '3' * 64;
    final storedKey = '4' * 64;
    final divineLogin = KeycastSession(
      bunkerUrl: 'https://keycast.example.invalid',
      accessToken: 'new-access',
      userPubkey: testPubkeyFromSeed(8),
      refreshToken: 'new-refresh',
      authorizationHandle: 'new-handle',
    );

    late SharedPreferences prefs;
    late SecureKeyStorage storage;
    late SqliteCacheStore cache;
    late _MockDiscovery discovery;
    late Map<String, String> keychain;

    /// Keychain entries whose writes silently do not land.
    late Set<String> lostWrites;

    /// Entries that fail every read until they are replaced or deleted.
    late Set<String> unreadable;

    /// Entries that cannot be deleted.
    late Set<String> undeletable;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      cache = SqliteCacheStore(NativeDatabase.memory());
      await CacheSync.init(dao: cache.dao);
      keychain = {};
      lostWrites = {};
      unreadable = {};
      undeletable = {};
      final legacyKeychain = <String, String>{};
      overrideSharedChannel(
        const MethodChannel('plugins.it_nomads.com/flutter_secure_storage'),
        (call) async {
          final args = call.arguments as Map<dynamic, dynamic>? ?? {};
          final options = args['options'] as Map<dynamic, dynamic>? ?? {};
          final slots = options['accessibility'] == 'first_unlock_this_device'
              ? legacyKeychain
              : keychain;
          final key = args['key'] as String?;
          switch (call.method) {
            case 'read':
              if (unreadable.contains(key)) {
                throw PlatformException(code: 'Exception encountered');
              }
              return slots[key];
            case 'write':
              if (lostWrites.contains(key)) return null;
              unreadable.remove(key);
              slots[key!] = args['value'] as String;
            case 'delete':
              if (undeletable.contains(key)) {
                throw PlatformException(code: 'Exception encountered');
              }
              unreadable.remove(key);
              slots.remove(key);
            case 'readAll':
              return Map<String, String>.of(slots);
            case 'containsKey':
              return slots.containsKey(key);
            case 'getCapabilities':
              return {'basicSecureStorage': true};
          }
          return null;
        },
      );
      storage = SecureKeyStorage(
        securityConfig: SecurityConfig.desktop,
        platformStorage: PlatformSecureStorage.forPlatform(
          TargetPlatform.iOS,
          fallbackStorage: _keychainStorage(KeychainAccessibility.first_unlock),
          legacyStorage: _keychainStorage(
            KeychainAccessibility.first_unlock_this_device,
          ),
        ),
      );
      await storage.initialize();
      discovery = _MockDiscovery();
      when(() => discovery.discoverRelays(any())).thenAnswer(
        (_) async => RelayDiscoveryResult.failure('No network in this test'),
      );
      when(() => discovery.clearCache(any())).thenAnswer((_) async {});
    });

    tearDown(() => cache.close());

    AuthService service({RemoteSignerFactory? remoteSignerFactory}) {
      final cleanup = UserDataCleanupService(prefs)
        ..onDatabaseCleanup = ({
          String? userPubkey,
          bool deleteUserData = false,
          bool preserveActiveSession = false,
          bool forgetAccount = false,
        }) async {};
      final auth = AuthService(
        userDataCleanupService: cleanup,
        backgroundActivityManager: BackgroundActivityManager(),
        keyStorage: storage,
        flutterSecureStorage: const FlutterSecureStorage(),
        remoteSignerFactory: remoteSignerFactory,
        relayDiscoveryService: discovery,
        profileCheckIndexerUrl: 'unsupported://profile.invalid',
      );
      addTearDown(auth.dispose);
      return auth;
    }

    /// Deletes the app and installs it again: the Keychain stays.
    Future<void> reinstall() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
    }

    /// The first launch after the reinstall: empty preferences, kept Keychain.
    Future<AuthService> firstLaunch({
      RemoteSignerFactory? remoteSignerFactory,
    }) async {
      final auth = service(remoteSignerFactory: remoteSignerFactory);
      await auth.initialize();
      expect(auth.authState, AuthState.unauthenticated);
      // The sign-in screen asks for these before anyone picks anything.
      await auth.getKnownAccounts();
      return auth;
    }

    Future<AuthService> importedAccount() async {
      final auth = await firstLaunch();
      expect((await auth.importFromHex(importedKey)).success, isTrue);
      return auth;
    }

    Future<AuthService> bunkerAccount() async {
      final signer = _MockRemoteSigner();
      when(signer.connect).thenAnswer((_) async => 'ack');
      when(signer.pullPubkey).thenAnswer((_) async => testPubkeyFromSeed(5));
      when(signer.close).thenReturn(null);
      final auth = await firstLaunch(
        remoteSignerFactory: (_, info) {
          when(() => signer.info).thenReturn(info);
          return signer;
        },
      );
      final url = Uri(
        scheme: 'bunker',
        host: remoteSigner,
        queryParameters: {'relay': relay},
      ).toString();
      expect((await auth.connectWithBunker(url)).success, isTrue);
      return auth;
    }

    Future<AuthService> divineAccount() async {
      final auth = await firstLaunch();
      await auth.signInWithDivineOAuth(divineLogin);
      expect(auth.currentPublicKeyHex, divineLogin.userPubkey);
      return auth;
    }

    /// Stores a local key the way the previous install did; returns its owner.
    Future<String> keepLocalKey() async {
      final owner = (await storage.importFromHex(storedKey)).publicKeyHex;
      storage.clearCache();
      return owner;
    }

    String keepDivineLogin() {
      final raw = jsonEncode(
        KeycastSession(
          bunkerUrl: 'https://keycast.example.invalid',
          accessToken: 'kept-access',
          userPubkey: keptOwner,
          refreshToken: 'kept-refresh',
          authorizationHandle: 'kept-handle',
        ).toJson(),
      );
      keychain.addAll({
        'keycast_session': raw,
        'keycast_refresh_token': 'kept-refresh',
        'keycast_auth_handle': 'kept-handle',
      });
      return raw;
    }

    String bunkerLoginOf(
      String owner, {
      String? clientKey,
      String relayUrl = relay,
    }) => NostrRemoteSignerInfo(
      remoteSignerPubkey: remoteSigner,
      relays: [relayUrl],
      userPubkey: owner,
      nsec: clientKey,
    ).toString();

    String keepBunkerLoginOf(String owner, {String relayUrl = relay}) =>
        keychain['bunker_info'] = bunkerLoginOf(owner, relayUrl: relayUrl);

    /// Every login the device still stores, by Keychain entry.
    Map<String, String> storedLogins() => {
      for (final MapEntry(:key, :value) in keychain.entries)
        if (key.startsWith(RegExp('keycast_|bunker_info|amber_'))) key: value,
    };

    final keptLogins = {
      'Divine': (keep: keepDivineLogin, archive: 'keycast_session_$keptOwner'),
      'bunker': (
        keep: () => keepBunkerLoginOf(keptOwner),
        archive: 'bunker_info_$keptOwner',
      ),
    };

    group('signOut', () {
      final signOuts = <String, Future<void> Function(AuthService)>{
        'signing out': (auth) => auth.signOut(),
        'removing the account': (auth) =>
            auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true),
        'deleting the account data': (auth) =>
            auth.signOut(deleteKeys: true, deleteLocalUserData: true),
      };
      for (final MapEntry(key: login, value: (:keep, :archive))
          in keptLogins.entries) {
        for (final MapEntry(key: action, value: signOut) in signOuts.entries) {
          test('$action files a kept $login login under its owner', () async {
            final raw = keep();
            final auth = await importedAccount();

            await signOut(auth);

            expect(auth.authState, AuthState.unauthenticated);
            expect(storedLogins(), {archive: raw});
          });
        }
      }

      test('files a kept Amber login over a package that an interrupted '
          'clean-up left behind', () async {
        keychain.addAll({
          'amber_pubkey': keptOwner,
          'amber_package': 'com.example.signer',
          'amber_package_$keptOwner': 'com.example.left',
        });
        final auth = await importedAccount();

        await auth.signOut();

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins(), {
          'amber_pubkey_$keptOwner': keptOwner,
          'amber_package_$keptOwner': 'com.example.signer',
        });
      });

      test('refuses while a kept Divine login cannot be read '
          'completely', () async {
        final raw = keepDivineLogin();
        final auth = await importedAccount();
        unreadable.add('keycast_refresh_token');

        await expectLater(auth.signOut(), throwsA(isA<PlatformException>()));

        expect(auth.authState, AuthState.authenticated);
        expect(storedLogins()['keycast_session'], raw);
      });

      test('a bunker account files a kept Divine login', () async {
        final raw = keepDivineLogin();
        final auth = await bunkerAccount();

        await auth.signOut();

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins()['keycast_session_$keptOwner'], raw);
        expect(storedLogins()['keycast_session'], isNull);
      });

      test('a Divine account files a kept bunker login', () async {
        final raw = keepBunkerLoginOf(keptOwner);
        final auth = await divineAccount();

        await auth.signOut();

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins()['bunker_info_$keptOwner'], raw);
        expect(storedLogins()['bunker_info'], isNull);
      });

      for (final token in ['keycast_refresh_token', 'keycast_auth_handle']) {
        test('files a Divine login whose own sign-out could not delete the '
            '$token', () async {
          final divine = await divineAccount();
          undeletable.add(token);
          await expectLater(divine.signOut(), throwsException);
          await divine.dispose();
          undeletable.clear();
          await reinstall();
          final auth = await importedAccount();

          await auth.signOut();

          expect(auth.authState, AuthState.unauthenticated);
          expect(storedLogins(), {
            'keycast_session_${divineLogin.userPubkey}': jsonEncode(
              divineLogin.toJson(),
            ),
          });
        });
      }

      test('files a kept bunker login that is their own', () async {
        final own = getPublicKey(importedKey);
        final raw = keepBunkerLoginOf(own);
        final auth = await importedAccount();

        await auth.signOut();

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins(), {'bunker_info_$own': raw});
      });

      test('removing the account deletes a kept bunker login that is their '
          'own', () async {
        keepBunkerLoginOf(getPublicKey(importedKey));
        final auth = await importedAccount();

        await auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins(), isEmpty);
      });

      test('removing the account deletes its logins that another account '
          'holds', () async {
        final bunker = await bunkerAccount();
        final other = bunker.currentPublicKeyHex!;
        await bunker.signOut();
        final auth = await divineAccount();
        final own = auth.currentPublicKeyHex!;
        keychain.addAll({
          'bunker_info_$other': bunkerLoginOf(own),
          'amber_pubkey_$other': own,
          'amber_package_$other': 'com.example.signer',
        });

        await auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins(), isEmpty);
      });

      test('removing a bunker account deletes its login that another account '
          'holds, even if that names it in capitals', () async {
        final other = await divineAccount();
        final holder = other.currentPublicKeyHex!;
        await other.signOut();
        await other.dispose();
        final connected = await bunkerAccount();
        final own = connected.currentPublicKeyHex!;
        await connected.dispose();
        final kept = storedLogins()..remove('bunker_info');
        final used = bunkerLoginOf(
          own.toUpperCase(),
          clientKey: 'synthetic-client-key',
        );
        keychain.addAll({
          'bunker_info': used,
          'bunker_info_$own': used,
          'bunker_info_$holder': used,
        });
        final signer = _MockRemoteSigner();
        when(
          () => signer.connect(sendConnectRequest: false),
        ).thenAnswer((_) async => null);
        when(signer.close).thenReturn(null);
        final auth = service(
          remoteSignerFactory: (_, info) {
            when(() => signer.info).thenReturn(info);
            return signer;
          },
        );
        await auth.initialize();
        expect(auth.currentPublicKeyHex, own);

        await auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        expect(auth.authState, AuthState.unauthenticated);
        expect(storedLogins(), kept);
      });

      test('removing the account is refused until its login in another '
          'archive can be read', () async {
        final bunker = await bunkerAccount();
        final other = bunker.currentPublicKeyHex!;
        await bunker.signOut();
        final auth = await divineAccount();
        final owner = auth.currentPublicKeyHex!;
        keychain.addAll({
          'amber_pubkey_$other': owner,
          'amber_package_$other': 'com.example.signer',
        });
        unreadable.add('amber_package_$other');

        await expectLater(
          auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true),
          throwsException,
        );

        expect(auth.currentPublicKeyHex, owner);
        expect(auth.committedAccountOwnerPubkey, owner);
        expect(keychain['amber_pubkey_$other'], owner);
        unreadable.clear();

        await auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true);

        expect(auth.authState, AuthState.unauthenticated);
        expect(keychain['amber_pubkey_$other'], isNull);
        expect(keychain['amber_package_$other'], isNull);
      });

      test('removing the account is refused while another account cannot let '
          'go of its login', () async {
        final bunker = await bunkerAccount();
        final other = bunker.currentPublicKeyHex!;
        await bunker.signOut();
        final auth = await divineAccount();
        final copy = bunkerLoginOf(auth.currentPublicKeyHex!);
        keychain['bunker_info_$other'] = copy;
        final logins = storedLogins();
        undeletable.add('bunker_info_$other');

        await expectLater(
          auth.signOut(deleteKeys: true, abortOnKeyDeletionFailure: true),
          throwsA(isA<PlatformException>()),
        );

        expect(auth.authState, AuthState.authenticated);
        expect(storedLogins(), {
          ...logins,
          'bunker_info_${auth.currentPublicKeyHex}': copy,
        });
      });
    });

    group('sign-in', () {
      for (final MapEntry(key: login, value: (:keep, :archive))
          in keptLogins.entries) {
        test(
          'continuing with a stored key files a kept $login login',
          () async {
            final owner = await keepLocalKey();
            final raw = keep();
            final auth = await firstLaunch();
            final account = (await auth.getKnownAccounts()).single;

            await auth.signInForAccount(account.pubkeyHex, account.authSource);

            expect(auth.currentPublicKeyHex, owner);
            expect(storedLogins(), {archive: raw});
          },
        );
      }

      test('continuing with a bunker account keeps its newer login, not the '
          'one that was filed before', () async {
        final owner = testPubkeyFromSeed(5);
        final older = keepBunkerLoginOf(owner);
        await (await importedAccount()).signOut(deleteKeys: true);
        await (await bunkerAccount()).dispose();
        final newer = storedLogins()['bunker_info'];
        expect(newer, allOf(isNotNull, isNot(older)));
        final signer = _MockRemoteSigner();
        when(signer.close).thenReturn(null);
        when(
          () => signer.connect(sendConnectRequest: false),
        ).thenThrow(Exception('No network in this test'));
        final auth = await firstLaunch(remoteSignerFactory: (_, _) => signer);
        when(
          () => signer.connect(sendConnectRequest: false),
        ).thenAnswer((_) async => null);

        await auth.signInForAccount(owner, AuthenticationSource.bunker);

        expect(auth.currentPublicKeyHex, owner);
        expect(storedLogins(), {
          'bunker_info': newer,
          'bunker_info_$owner': older,
        });
      });

      test("continuing with an account whose archive holds another one's "
          'older login leaves that one its newer login', () async {
        final owner = testPubkeyFromSeed(5);
        final signedOut = await bunkerAccount();
        await signedOut.signOut();
        await signedOut.dispose();
        final older = bunkerLoginOf(owner);
        final newer = storedLogins()['bunker_info_$owner'];
        expect(newer, allOf(isNotNull, isNot(older)));
        keychain['bunker_info_$keptOwner'] = older;
        final signer = _MockRemoteSigner();
        when(signer.close).thenReturn(null);
        when(
          () => signer.connect(sendConnectRequest: false),
        ).thenAnswer((_) async => null);
        final auth = await firstLaunch(remoteSignerFactory: (_, _) => signer);
        await expectLater(
          auth.signInForAccount(keptOwner, AuthenticationSource.bunker),
          throwsException,
        );

        await auth.signInForAccount(owner, AuthenticationSource.bunker);

        expect(auth.currentPublicKeyHex, owner);
        expect(storedLogins(), {
          'bunker_info': newer,
          'bunker_info_$owner': newer,
          'bunker_info_$keptOwner': older,
        });
      });

      test('continuing with a Divine account keeps its newer login, not the '
          'one that was filed before', () async {
        final owner = divineLogin.userPubkey!;
        final older = jsonEncode(divineLogin.toJson());
        final signedOut = await divineAccount();
        await signedOut.signOut();
        await signedOut.dispose();
        expect(storedLogins(), {'keycast_session_$owner': older});
        final newer = jsonEncode(
          divineLogin.copyWith(refreshToken: 'newer-refresh').toJson(),
        );
        keychain.addAll({
          'keycast_session': newer,
          'keycast_refresh_token': 'newer-refresh',
          'keycast_auth_handle': 'new-handle',
        });
        // On a locked iPhone every login reads back as missing.
        final hidden = {...keychain};
        keychain.clear();
        final auth = await firstLaunch();
        keychain.addAll(hidden);

        await auth.signInForAccount(owner, AuthenticationSource.divineOAuth);

        expect(auth.currentPublicKeyHex, owner);
        expect(storedLogins(), {
          'keycast_session': newer,
          'keycast_refresh_token': 'newer-refresh',
          'keycast_auth_handle': 'new-handle',
          'keycast_session_$owner': older,
        });
      });

      test('signing in to Divine files a kept Divine login', () async {
        final raw = keepDivineLogin();

        await divineAccount();

        expect(storedLogins()['keycast_session_$keptOwner'], raw);
        expect(storedLogins()['keycast_refresh_token'], 'new-refresh');
      });

      test('connecting a bunker files a kept bunker login', () async {
        final raw = keepBunkerLoginOf(keptOwner);

        await bunkerAccount();

        expect(storedLogins()['bunker_info_$keptOwner'], raw);
        expect(
          storedLogins()['bunker_info'],
          allOf(isNotNull, isNot(raw)),
        );
      });

      test('signing in to Divine works over a kept login that can no longer '
          'be read', () async {
        keepDivineLogin();
        unreadable.add('keycast_session');

        await divineAccount();

        expect(storedLogins()['keycast_refresh_token'], 'new-refresh');
      });

      test('connecting a bunker works over a kept login that can no longer '
          'be read', () async {
        final raw = keepBunkerLoginOf(keptOwner);
        unreadable.add('bunker_info');

        await bunkerAccount();

        expect(
          storedLogins()['bunker_info'],
          allOf(isNotNull, isNot(raw)),
        );
      });

      test('continuing with a stored key works over a kept login that can no '
          'longer be read', () async {
        final owner = await keepLocalKey();
        keepDivineLogin();
        unreadable.add('keycast_session');
        final auth = await firstLaunch();
        final account = (await auth.getKnownAccounts()).single;

        await auth.signInForAccount(account.pubkeyHex, account.authSource);

        expect(auth.currentPublicKeyHex, owner);
        expect(storedLogins(), isEmpty);
      });
    });

    group('initialize', () {
      /// Restarts a Divine account that also has its key on this device.
      Future<AuthService> restartDivineAccount({String? lastUsed}) async {
        final owner = await keepLocalKey();
        await prefs.setString(
          'authentication_source',
          AuthenticationSource.divineOAuth.code,
        );
        await prefs.setString(
          'last_used_npub',
          Nip19.encodePubKey(lastUsed ?? owner),
        );
        final auth = service();

        await auth.initialize();

        expect(auth.currentPublicKeyHex, owner);
        return auth;
      }

      for (final (description, lastUsed) in [
        ('it was used last', null),
        ('another account was used last', testPubkeyFromSeed(6)),
      ]) {
        test('restarting a Divine account files a kept Divine login when '
            '$description', () async {
          final raw = keepDivineLogin();

          await restartDivineAccount(lastUsed: lastUsed);

          expect(storedLogins(), {'keycast_session_$keptOwner': raw});
        });
      }

      test('restarting a Divine account leaves a kept Divine login in place '
          'when it cannot be filed', () async {
        final raw = keepDivineLogin();
        lostWrites.add('keycast_session_$keptOwner');

        await restartDivineAccount();

        expect(storedLogins()['keycast_session'], raw);
      });

      for (final token in ['keycast_refresh_token', 'keycast_auth_handle']) {
        test('a Divine account restarts and signs out when the $token of a '
            'kept Divine login could not be deleted', () async {
          final raw = keepDivineLogin();
          undeletable.add(token);
          final auth = await restartDivineAccount();

          undeletable.clear();
          await auth.signOut();

          expect(auth.authState, AuthState.unauthenticated);
          expect(storedLogins(), {'keycast_session_$keptOwner': raw});
        });
      }

      test('restarting a Divine account clears a session that names nobody '
          'while a kept bunker login cannot be filed', () async {
        keychain['keycast_session'] = jsonEncode(
          const KeycastSession(
            bunkerUrl: 'https://keycast.example.invalid',
            accessToken: 'ownerless-access',
          ).toJson(),
        );
        final bunkerLogin = keepBunkerLoginOf(keptOwner);
        lostWrites.add('bunker_info_$keptOwner');

        await restartDivineAccount();

        expect(storedLogins(), {'bunker_info': bunkerLogin});
      });
    });

    group('account switch', () {
      /// The auth steps of `swapAccount`, in its order.
      Future<AuthService> switchAccount(
        AuthService outgoing,
        String target,
        AuthenticationSource source,
      ) async {
        final authority = outgoing.captureAccountRollbackAuthority(
          hostIsCurrent: () => true,
        );
        await outgoing.archiveCurrentSignerInfo();
        authority
          ..ensureCurrent()
          ..retireForSwitch();
        final incoming = service();
        await incoming.prepareAccountSwitchActivation(
          prefs,
          ownerPubkey: target,
          outgoingHostIsCurrent: () => true,
        );
        await incoming.initializeForAccountSwitch();
        await incoming.signInForAccount(target, source, claimLegacyRows: false);
        await incoming.commitAccountSwitchActivation(hostIsCurrent: () => true);
        expect(incoming.currentPublicKeyHex, target);
        return incoming;
      }

      for (final MapEntry(key: login, value: (:keep, :archive))
          in keptLogins.entries) {
        test('files a kept $login login under its owner only', () async {
          final target = await keepLocalKey();
          final raw = keep();

          await switchAccount(
            await importedAccount(),
            target,
            AuthenticationSource.automatic,
          );

          expect(storedLogins(), {archive: raw});
        });
      }

      test('drops the relays saved for the account being left', () async {
        const relayKeys = [
          SharedPreferencesRelayStorage.defaultKey,
          SharedPreferencesRelayStorage.defaultRemovedRelaysKey,
        ];
        final target = await keepLocalKey();
        final outgoing = await importedAccount();
        for (final key in relayKeys) {
          await prefs.setStringList(key, ['wss://private.example']);
        }

        await switchAccount(outgoing, target, AuthenticationSource.automatic);

        expect(relayKeys.where(prefs.containsKey), isEmpty);
      });

      test('files a kept Divine login when a token beside it can no longer be '
          'read', () async {
        final target = await keepLocalKey();
        final raw = keepDivineLogin();
        final outgoing = await importedAccount();
        unreadable.add('keycast_refresh_token');

        await switchAccount(outgoing, target, AuthenticationSource.automatic);

        expect(storedLogins(), {'keycast_session_$keptOwner': raw});
      });

      test('a bunker account keeps its login when that names it in '
          'capitals', () async {
        final target = await keepLocalKey();
        final outgoing = await bunkerAccount();
        final owner = outgoing.currentPublicKeyHex!;
        final raw = keepBunkerLoginOf(owner.toUpperCase());

        await switchAccount(outgoing, target, AuthenticationSource.automatic);

        expect(storedLogins(), {'bunker_info_$owner': raw});
      });

      test('a bunker account keeps its login when that names two '
          'owners', () async {
        final target = await keepLocalKey();
        final outgoing = await bunkerAccount();
        final owner = outgoing.currentPublicKeyHex!;
        final raw = '${keepBunkerLoginOf(owner)}&userPubkey=$keptOwner';
        keychain['bunker_info'] = raw;

        await switchAccount(outgoing, target, AuthenticationSource.automatic);

        expect(storedLogins(), {'bunker_info_$owner': raw});
      });

      test('a Divine account signs out after a switch away and back over a '
          'bunker login with an unencrypted relay', () async {
        final other = await keepLocalKey();
        keepBunkerLoginOf(keptOwner, relayUrl: 'ws://relay.example.invalid');

        final divine = await switchAccount(
          await switchAccount(
            await divineAccount(),
            other,
            AuthenticationSource.automatic,
          ),
          divineLogin.userPubkey!,
          AuthenticationSource.divineOAuth,
        );
        await divine.signOut();

        expect(divine.authState, AuthState.unauthenticated);
        expect(storedLogins(), {
          'keycast_session_${divineLogin.userPubkey}': jsonEncode(
            divineLogin.toJson(),
          ),
        });
      });

      test('a Divine account signs out after a switch from an Amber '
          'account', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        const signerChannel = MethodChannel('nostrmoPlugin');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              ..setMockMethodCallHandler(signerChannel, (_) async => true);
        addTearDown(
          () => messenger.setMockMethodCallHandler(signerChannel, null),
        );
        final target = divineLogin.userPubkey!;
        final archivedDivineLogin = jsonEncode(divineLogin.toJson());
        keychain.addAll({
          'amber_pubkey': keptOwner,
          'amber_package': 'com.example.signer',
          'keycast_session_$target': archivedDivineLogin,
        });
        await prefs.setString(
          'authentication_source',
          AuthenticationSource.amber.code,
        );
        final amber = service();
        await amber.initialize();
        expect(amber.currentPublicKeyHex, keptOwner);

        final divine = await switchAccount(
          amber,
          target,
          AuthenticationSource.divineOAuth,
        );
        await divine.signOut();

        expect(divine.authState, AuthState.unauthenticated);
        expect(storedLogins(), {
          'amber_pubkey_$keptOwner': keptOwner,
          'amber_package_$keptOwner': 'com.example.signer',
          'keycast_session_$target': archivedDivineLogin,
        });
      });
    });
  });
}
