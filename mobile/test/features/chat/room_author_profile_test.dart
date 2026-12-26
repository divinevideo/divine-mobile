// ABOUTME: Exercises profile reads through the scoped Rooms relay connection.

import 'dart:async';
import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/chat/room_author_profile.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/services/auth/account_activation_coordinator.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../helpers/fake_web_socket_channel.dart';

class _FakeReceipt extends Fake implements AccountActivationReceipt {}

class _FakeAuthService extends Fake implements AuthService {
  _FakeAuthService({
    required this.currentPublicKeyHex,
    required this.committedAccountActivationReceipt,
  });

  final _activationChanges =
      StreamController<AccountActivationReceipt?>.broadcast();

  @override
  String? currentPublicKeyHex;

  @override
  AccountActivationReceipt? committedAccountActivationReceipt;

  @override
  Stream<AccountActivationReceipt?> get accountActivationChanges =>
      _activationChanges.stream;

  void switchAccount(String nextPubkey) {
    currentPublicKeyHex = nextPubkey;
    final receipt = _FakeReceipt();
    committedAccountActivationReceipt = receipt;
    _activationChanges.add(receipt);
  }

  Future<void> disposeFake() => _activationChanges.close();
}

class _SwitchableBlocklistRepository extends Fake
    implements ContentBlocklistRepository {
  _SwitchableBlocklistRepository(this._activeAccount);

  final _stateController = StreamController<ContentPolicyState>.broadcast();
  String? _activeAccount;

  @override
  Stream<ContentPolicyState> get stateStream => _stateController.stream;

  @override
  Set<String>? dmHiddenPubkeysForAccount(String ownerPubkey) =>
      ownerPubkey == _activeAccount ? const <String>{} : null;

  @override
  bool? isHiddenFromDmsForAccount(String accountPubkey, String pubkey) =>
      accountPubkey == _activeAccount ? false : null;

  void adoptAccount(String accountPubkey) {
    _activeAccount = accountPubkey;
    _stateController.add(ContentPolicyState.empty());
  }

  Future<void> close() => _stateController.close();
}

class _RoomChannelFactory extends FakeWebSocketChannelFactory {
  final urls = <Uri>[];

  @override
  WebSocketChannel create(Uri uri) {
    urls.add(uri);
    return super.create(uri);
  }
}

class _RelayUnavailable implements Exception {}

class _ConnectingChannelFactory implements WebSocketChannelFactory {
  final handshake = Completer<void>();
  final created = Completer<FakeWebSocketChannel>();

  @override
  WebSocketChannel create(Uri uri) {
    final channel = FakeWebSocketChannel(readyFuture: handshake.future);
    created.complete(channel);
    return channel;
  }
}

void main() {
  group('roomAuthorNameProvider', () {
    test('a block during a relay lookup suppresses the pending name', () async {
      const author =
          '3333333333333333333333333333333333333333333333333333333333333333';
      final started = Completer<void>();
      final pending = Completer<String?>();
      var blocked = false;
      final container = ProviderContainer.test(
        overrides: [
          isAppInForegroundProvider.overrideWithValue(true),
          hiddenAuthorFilterProvider.overrideWith((ref) {
            final hidden = blocked;
            return (_) => hidden;
          }),
          profileVanishedProvider(author).overrideWith((ref) => false),
          vanishedProfilePubkeysProvider.overrideWith(
            (ref) => Stream.value({}),
          ),
          fetchUserProfileProvider(author).overrideWith((ref) async => null),
          roomAuthorProfileReadProvider.overrideWithValue((_) {
            started.complete();
            return pending.future;
          }),
        ],
      );
      final provider = roomAuthorNameProvider(author);
      container.listen(provider, (_, _) {});
      await started.future;

      blocked = true;
      container.invalidate(hiddenAuthorFilterProvider);
      expect(await container.read(provider.future), isNull);
      pending.complete('Room author');
      await pumpEventQueue();
      expect(container.read(provider).asData?.value, isNull);
    });

    test(
      'waits for the deletion ledger before reading the room relay',
      () async {
        const author =
            '3333333333333333333333333333333333333333333333333333333333333333';
        final vanished = StreamController<Set<String>>();
        addTearDown(vanished.close);
        final reads = <String>[];
        final container = ProviderContainer.test(
          overrides: [
            isAppInForegroundProvider.overrideWithValue(true),
            hiddenAuthorFilterProvider.overrideWithValue((_) => false),
            vanishedProfilePubkeysProvider.overrideWith(
              (ref) => vanished.stream,
            ),
            fetchUserProfileProvider(author).overrideWith((ref) async => null),
            roomAuthorProfileReadProvider.overrideWithValue((pubkey) async {
              reads.add(pubkey);
              return 'Room author';
            }),
          ],
        );
        final provider = roomAuthorNameProvider(author);
        container.listen(provider, (_, _) {});
        await pumpEventQueue();
        expect(reads, isEmpty);

        vanished.add({author});
        expect(await container.read(provider.future), isNull);
        expect(reads, isEmpty);
      },
    );

    test('refreshes the watched name when the app resumes', () async {
      const author =
          '3333333333333333333333333333333333333333333333333333333333333333';
      var available = false;
      final container = ProviderContainer.test(
        overrides: [
          hiddenAuthorFilterProvider.overrideWithValue((_) => false),
          vanishedProfilePubkeysProvider.overrideWith(
            (ref) => Stream.value({}),
          ),
          fetchUserProfileProvider(author).overrideWith((ref) async => null),
          roomAuthorProfileReadProvider.overrideWithValue((_) async {
            if (!available) throw _RelayUnavailable();
            return 'Room author';
          }),
        ],
      );
      final provider = roomAuthorNameProvider(author);
      final lifecycle = container.read(appForegroundProvider.notifier);
      lifecycle.setForeground(true);
      container.listen(provider, (_, _) {});
      await expectLater(
        container.read(provider.future),
        throwsA(isA<_RelayUnavailable>()),
      );

      lifecycle.setForeground(false);
      await container.pump();
      available = true;
      lifecycle.setForeground(true);
      await container.pump();
      expect(await container.read(provider.future), 'Room author');
      lifecycle.setForeground(false);
      await container.pump();
      expect(await container.read(provider.future), 'Room author');
    });
    test(
      'keeps a normal cached name for a hidden author without hitting the relay',
      () async {
        const author =
            '3333333333333333333333333333333333333333333333333333333333333333';
        var relayReads = 0;
        final container = ProviderContainer.test(
          overrides: [
            hiddenAuthorFilterProvider.overrideWithValue((_) => true),
            vanishedProfilePubkeysProvider.overrideWith(
              (ref) => Stream.value({}),
            ),
            profileVanishedProvider(author).overrideWith((ref) => false),
            fetchUserProfileProvider(author).overrideWith(
              (ref) async => UserProfile(
                pubkey: author,
                displayName: 'Cached author',
                rawData: const {},
                createdAt: DateTime(2026),
                eventId: '7' * 64,
              ),
            ),
            roomAuthorProfileReadProvider.overrideWithValue((_) async {
              relayReads++;
              return 'Room author';
            }),
          ],
        );

        expect(
          await container.read(roomAuthorNameProvider(author).future),
          'Cached author',
        );
        expect(relayReads, 0);
      },
    );

    test(
      'recovers room author names after an account switch once the new '
      'account blocklist is adopted',
      () async {
        const accountA =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const accountB =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        final privateKey = generatePrivateKey();
        final author = getPublicKey(privateKey);
        final profile = Event(
          author,
          0,
          const [],
          '{"name":"Switched Discord User"}',
        )..sign(privateKey);
        final authService = _FakeAuthService(
          currentPublicKeyHex: accountA,
          committedAccountActivationReceipt: _FakeReceipt(),
        );
        addTearDown(authService.disposeFake);
        final blocklists = _SwitchableBlocklistRepository(accountA);
        addTearDown(blocklists.close);
        final factory = _RoomChannelFactory();
        final container = ProviderContainer.test(
          overrides: [
            roomAuthorRelayProvider.overrideWithValue('wss://rooms.example'),
            roomAuthorChannelFactoryProvider.overrideWithValue(factory),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(authService),
            contentBlocklistRepositoryProvider.overrideWithValue(blocklists),
            hiddenAuthorFilterProvider.overrideWithValue((_) => false),
            isAppInForegroundProvider.overrideWithValue(true),
            profileVanishedProvider(author).overrideWith((ref) => false),
            vanishedProfilePubkeysProvider.overrideWith(
              (ref) => Stream.value({}),
            ),
            fetchUserProfileProvider(author).overrideWith((ref) async => null),
          ],
        );

        // Prime account A readiness while AuthState remains authenticated.
        expect(container.read(roomAuthorProfileReadProvider), isNotNull);

        // Switch to account B before the blocklist repository adopts it.
        authService.switchAccount(accountB);
        await pumpEventQueue();
        expect(container.read(roomAuthorProfileReadProvider), isNull);

        final provider = roomAuthorNameProvider(author);
        container.listen(provider, (_, _) {});
        expect(await container.read(provider.future), isNull);
        expect(factory.urls, isEmpty);

        // Adopting account B emits on stateStream and unlocks the reader.
        blocklists.adoptAccount(accountB);
        await pumpEventQueue();
        expect(container.read(roomAuthorProfileReadProvider), isNotNull);

        final channel = await factory.firstChannel;
        await pumpEventQueue();
        final request = channel.sentFrames
            .map((frame) => jsonDecode(frame as String) as List<dynamic>)
            .where((frame) => frame.first == 'REQ')
            .single;
        channel
          ..simulateMessage(jsonEncode(['EVENT', request[1], profile.toJson()]))
          ..simulateMessage(jsonEncode(['EOSE', request[1]]));

        expect(await container.read(provider.future), 'Switched Discord User');
      },
    );

    test(
      'retries an unblocked author instead of caching null during a '
      'concurrent DM-hide commit while still denying the blocked author',
      () async {
        const account =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        const blockedAuthor =
            '4444444444444444444444444444444444444444444444444444444444444444';
        final privateKey = generatePrivateKey();
        final unblockedAuthor = getPublicKey(privateKey);
        final profile = Event(
          unblockedAuthor,
          0,
          const [],
          '{"name":"Visible Discord User"}',
        )..sign(privateKey);

        SharedPreferences.setMockInitialValues({
          'blocklist_active_pubkey': account,
        });
        final prefs = await SharedPreferences.getInstance();
        final dmHideCommit = Completer<void>();
        final blocklists = ContentBlocklistRepository(
          prefs: prefs,
          onDmPeersHidden: (owner, peers, through, known) =>
              dmHideCommit.future,
        );
        addTearDown(blocklists.dispose);
        final authService = _FakeAuthService(
          currentPublicKeyHex: account,
          committedAccountActivationReceipt: _FakeReceipt(),
        );
        addTearDown(authService.disposeFake);
        final factory = _RoomChannelFactory();
        final container = ProviderContainer.test(
          overrides: [
            roomAuthorRelayProvider.overrideWithValue('wss://rooms.example'),
            roomAuthorChannelFactoryProvider.overrideWithValue(factory),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            authServiceProvider.overrideWithValue(authService),
            contentBlocklistRepositoryProvider.overrideWithValue(blocklists),
            hiddenAuthorFilterProvider.overrideWithValue((_) => false),
            isAppInForegroundProvider.overrideWithValue(true),
            profileVanishedProvider(
              unblockedAuthor,
            ).overrideWith((ref) => false),
            vanishedProfilePubkeysProvider.overrideWith(
              (ref) => Stream.value({}),
            ),
            fetchUserProfileProvider(
              unblockedAuthor,
            ).overrideWith((ref) async => null),
          ],
        );

        container.listen(roomAuthorProfileReadProvider, (_, _) {});
        container.listen(vanishedProfilePubkeysProvider, (_, _) {});
        await container.read(vanishedProfilePubkeysProvider.future);
        final read = container.read(roomAuthorProfileReadProvider)!;
        // Start blocking another user so _dmHideWrites holds readiness open.
        final blockFuture = blocklists.blockUsers(
          const [blockedAuthor],
          ourPubkey: account,
        );
        expect(
          blocklists.isHiddenFromDmsForAccount(account, unblockedAuthor),
          isNull,
        );
        expect(
          blocklists.isHiddenFromDmsForAccount(account, blockedAuthor),
          isTrue,
        );

        // Blocked author resolves to null without hitting the relay.
        expect(await read(blockedAuthor), isNull);
        // Unblocked author signals incomplete rather than permanent null.
        await expectLater(read(unblockedAuthor), throwsA(isA<Exception>()));
        expect(factory.urls, isEmpty);

        // Once the DM-hide write commits, reading unblockedAuthor succeeds.
        dmHideCommit.complete();
        await blockFuture;

        final readFuture = read(unblockedAuthor);
        final channel = await factory.firstChannel;
        await pumpEventQueue();
        final request = channel.sentFrames
            .map((frame) => jsonDecode(frame as String) as List<dynamic>)
            .where((frame) => frame.first == 'REQ')
            .single;
        channel
          ..simulateMessage(jsonEncode(['EVENT', request[1], profile.toJson()]))
          ..simulateMessage(jsonEncode(['EOSE', request[1]]));

        expect(await readFuture, 'Visible Discord User');
      },
    );

    test(
      'falls back to the room relay when the primary profile lookup throws',
      () async {
        const author =
            '5555555555555555555555555555555555555555555555555555555555555555';
        final container = ProviderContainer.test(
          retry: (_, _) => null,
          overrides: [
            isAppInForegroundProvider.overrideWithValue(true),
            hiddenAuthorFilterProvider.overrideWithValue((_) => false),
            profileVanishedProvider(author).overrideWith((ref) => false),
            vanishedProfilePubkeysProvider.overrideWith(
              (ref) => Stream.value({}),
            ),
            fetchUserProfileProvider(author).overrideWith(
              (ref) => Future<UserProfile?>.error(
                Exception('cache read failed'),
              ),
            ),
            roomAuthorProfileReadProvider.overrideWithValue(
              (_) async => 'Discord Fallback Name',
            ),
          ],
        );

        final provider = roomAuthorNameProvider(author);
        container.listen(provider, (_, _) {});
        expect(await container.read(provider.future), 'Discord Fallback Name');
      },
    );
  });

  group('RoomAuthorProfileReader.read', () {
    test('checks updated read policy at the socket write', () async {
      final factory = _ConnectingChannelFactory();
      final reader = RoomAuthorProfileReader(
        'wss://rooms.example',
        channelFactory: factory,
      );
      addTearDown(reader.close);
      var allowed = true;
      final read = reader.read('3' * 64, canRead: () => allowed);
      final channel = await factory.created.future;
      await pumpEventQueue();

      allowed = false;
      factory.handshake.complete();
      expect(await read, isNull);
      final requests = channel.sentFrames
          .map((frame) => jsonDecode(frame as String) as List<dynamic>)
          .where((frame) => frame.first == 'REQ');
      expect(requests, isEmpty);
    });

    test('cancels a handshaking read and lets another owner try', () async {
      final factory = _ConnectingChannelFactory();
      final reader = RoomAuthorProfileReader(
        'wss://rooms.example',
        channelFactory: factory,
      );
      addTearDown(reader.close);
      final privateKey = generatePrivateKey();
      final author = getPublicKey(privateKey);
      final profile = Event(
        author,
        0,
        const [],
        '{"name":"Room author"}',
      )..sign(privateKey);
      final owner = ReadScope();
      final cancelled = owner.run(() => reader.read(author));
      final channel = await factory.created.future;
      await pumpEventQueue();
      owner.end();
      final nextRead = reader.read(author);
      expect(nextRead, isNot(same(cancelled)));
      expect(await cancelled, isNull);

      factory.handshake.complete();
      await pumpEventQueue();
      final request = channel.sentFrames
          .map((frame) => jsonDecode(frame as String) as List<dynamic>)
          .where((frame) => frame.first == 'REQ')
          .single;
      channel.simulateMessage(jsonEncode(['EVENT', request[1], profile]));
      channel.simulateMessage(jsonEncode(['EOSE', request[1]]));
      expect(await nextRead, 'Room author');
    });

    test(
      'a cancelled author never reaches the relay from the query queue',
      () async {
        const queued =
            'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff';
        final factory = _RoomChannelFactory();
        final reader = RoomAuthorProfileReader(
          'wss://rooms.example',
          channelFactory: factory,
        );
        addTearDown(reader.close);
        final active = [
          for (var index = 0; index < NostrClient.maxConcurrentQueries; index++)
            reader.read(index.toRadixString(16).padLeft(64, '0')),
        ];
        List<(FakeWebSocketChannel, List<dynamic>)> frames() => [
          for (final channel in factory.createdChannels)
            for (final frame in channel.sentFrames.map(
              (frame) => jsonDecode(frame as String) as List<dynamic>,
            ))
              if (frame.first == 'REQ') (channel, frame),
        ];
        await factory.firstChannel;
        await pumpEventQueue();
        expect(frames(), hasLength(NostrClient.maxConcurrentQueries));
        final cancelled = reader.read(queued);
        reader.cancelWhere((author) => author == queued);

        for (final (channel, request) in frames()) {
          channel.simulateMessage(jsonEncode(['EOSE', request[1]]));
        }
        await Future.wait(active);
        expect(await cancelled, isNull);
        expect(frames(), hasLength(NostrClient.maxConcurrentQueries));
      },
    );

    test(
      'shares pending and resolved profiles on the configured relay',
      () async {
        const url = 'wss://rooms.example';
        final factory = _RoomChannelFactory();
        final reader = RoomAuthorProfileReader(url, channelFactory: factory);
        addTearDown(reader.close);
        final privateKey = generatePrivateKey();
        final author = getPublicKey(privateKey);
        final profile = Event(
          author,
          0,
          const [],
          '{"name":"Room author","display_name":" "}',
        )..sign(privateKey);
        final read = reader.read(author);
        final channel = await factory.firstChannel;
        await pumpEventQueue();
        expect(reader.read(author), same(read));
        expect(factory.urls.map((uri) => uri.host), ['rooms.example']);
        final requests = channel.sentFrames
            .map((frame) => jsonDecode(frame as String) as List<dynamic>)
            .where((frame) => frame.first == 'REQ');
        final request = requests.single;
        expect(request[2], {
          'kinds': [0],
          'authors': [author],
          'limit': 1,
        });
        channel
          ..simulateMessage(jsonEncode(['EVENT', request[1], profile.toJson()]))
          ..simulateMessage(jsonEncode(['EOSE', request[1]]));

        expect(await read, 'Room author');
        expect(reader.read(author), same(read));
      },
    );
  });
}
