// ABOUTME: Exercises profile reads through the scoped Rooms relay connection.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/chat/room_author_profile.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../helpers/fake_web_socket_channel.dart';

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
