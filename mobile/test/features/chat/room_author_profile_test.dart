// ABOUTME: Exercises profile reads through the scoped Rooms relay connection.

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/chat/room_author_profile.dart';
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

void main() {
  group('RoomAuthorProfileReader.read', () {
    test(
      'shares pending and resolved profiles on the configured relay',
      () async {
        const url = 'wss://rooms.example';
        final factory = _RoomChannelFactory();
        final reader = RoomAuthorProfileReader(url, channelFactory: factory);
        addTearDown(reader.close);
        final privateKey = generatePrivateKey();
        final author = getPublicKey(privateKey);
        final profile = Event(author, 0, const [], '{"name":"Room author"}')
          ..sign(privateKey);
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

        expect((await read)?.name, 'Room author');
        expect(reader.read(author), same(read));
      },
    );
  });
}
