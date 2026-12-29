// ABOUTME: A sign-in without a private key must leave the account's saved key
// ABOUTME: alone. Drives real key storage over a simulated secure storage.

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/nostr_sdk.dart'
    show NostrRemoteSigner, NostrRemoteSignerInfo, generatePrivateKey;
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/background_activity_manager.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/shared_channel_override.dart';
import '../../test_setup.dart';

class _MockRelayDiscoveryService extends Mock
    implements RelayDiscoveryService {}

class _MockNostrRemoteSigner extends Mock implements NostrRemoteSigner {}

void main() {
  setupTestEnvironment();

  group('an account whose key is saved while another account is active', () {
    const channel = MethodChannel(
      'plugins.it_nomads.com/flutter_secure_storage',
    );
    late Map<String, String> native;
    late Set<String> failingReads;
    late _MockNostrRemoteSigner remoteSigner;
    late AuthService auth;
    late String npub;
    late String pubkey;

    Future<SecureKeyStorage> openStorage() async {
      final storage = SecureKeyStorage(securityConfig: SecurityConfig.desktop);
      await storage.initialize();
      return storage;
    }

    Future<String?> savedPubkey() async {
      final storage = await openStorage();
      addTearDown(storage.dispose);
      return (await storage.getIdentityKeyContainer(npub))?.publicKeyHex;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      native = {};
      failingReads = {};
      overrideSharedChannel(channel, (call) async {
        final args = call.arguments as Map<dynamic, dynamic>? ?? {};
        final key = args['key'] as String?;
        switch (call.method) {
          case 'read':
            if (failingReads.contains(key)) {
              throw PlatformException(code: 'fixture_read_failed');
            }
            return native[key];
          case 'write':
            native[key!] = args['value'] as String;
          case 'delete':
            native.remove(key);
          case 'readAll':
            return Map<String, String>.of(native);
          case 'containsKey':
            return native.containsKey(key);
        }
        return null;
      });
      final discovery = _MockRelayDiscoveryService();
      when(() => discovery.discoverRelays(any())).thenAnswer(
        (_) async => RelayDiscoveryResult.failure('No network in auth tests'),
      );
      when(() => discovery.clearCache(any())).thenAnswer((_) async {});
      remoteSigner = _MockNostrRemoteSigner();
      auth = AuthService(
        relayDiscoveryService: discovery,
        profileCheckIndexerUrl: 'unsupported://profile.invalid',
        backgroundActivityManager: BackgroundActivityManager(),
        userDataCleanupService: UserDataCleanupService(
          await SharedPreferences.getInstance(),
        ),
        keyStorage: await openStorage(),
        flutterSecureStorage: const FlutterSecureStorage(),
        remoteSignerFactory: (_, _) => remoteSigner,
      );
      addTearDown(auth.dispose);

      final privateKey = generatePrivateKey();
      final keys = SecureKeyContainer.fromPrivateKeyHex(privateKey);
      npub = keys.npub;
      pubkey = keys.publicKeyHex;
      keys.dispose();
      expect((await auth.importFromHex(privateKey)).success, isTrue);
      expect((await auth.importFromHex(generatePrivateKey())).success, isTrue);
      expect(await savedPubkey(), pubkey);
    });

    test('keeps that key when it signs in with a remote signer', () async {
      final url = 'bunker://$pubkey?relay=wss://relay.example.com';
      when(
        () => remoteSigner.info,
      ).thenReturn(NostrRemoteSignerInfo.parseBunkerUrl(url));
      when(remoteSigner.connect).thenAnswer((_) async => 'ack');
      when(remoteSigner.pullPubkey).thenAnswer((_) async => pubkey);

      final result = await auth.connectWithBunker(url);

      expect(result.success, isTrue);
      expect(auth.currentPublicKeyHex, pubkey);
      expect(await savedPubkey(), pubkey);
    });

    test('keeps that key when a Divine sign-in cannot read it', () async {
      failingReads.add('saved_identity_$npub');

      await auth.signInWithDivineOAuth(
        KeycastSession(
          bunkerUrl: 'https://keycast.example.com',
          accessToken: 'fixture-access-token',
          expiresAt: DateTime.now().add(const Duration(days: 1)),
          userPubkey: pubkey,
        ),
      );

      expect(auth.currentPublicKeyHex, pubkey);
      // Proves that the read failed: a readable key could be copied.
      expect(auth.canExportLocalNsec, isFalse);
      failingReads.clear();
      expect(await savedPubkey(), pubkey);
    });
  });
}
