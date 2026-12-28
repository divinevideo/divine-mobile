// ABOUTME: The read marker fits what NIP-44 encrypts twice, keeping the
// ABOUTME: conversations read last.

import 'dart:convert';

import 'package:dm_repository/src/dm_read_marker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:nostr_sdk/nip46/nostr_remote_request.dart';
import 'package:nostr_sdk/nip59/gift_wrap_util.dart';
import 'package:nostr_sdk/nostr.dart';
import 'package:nostr_sdk/signer/local_nostr_signer.dart';

// The marker carries tuples without looking into them, so any hex does.
String _tuple(int n) => '${'a' * 64},${n.toRadixString(16).padLeft(64, '0')}';

Map<String, dynamic> _read(String content) =>
    (jsonDecode(content) as Map<String, dynamic>)['read']
        as Map<String, dynamic>;

void main() {
  group(DmReadMarker, () {
    test('carries every conversation that fits, in order', () {
      final cursors = {for (var i = 0; i < 50; i++) _tuple(i): 1700000000 + i};

      final content = DmReadMarker.encode(cursors)!;

      expect(jsonDecode(content), {'v': 1, 'read': cursors});
      expect(_read(content).keys, orderedEquals(cursors.keys));
    });

    test('keeps the last conversations when they do not all fit', () {
      final cursors = {
        for (var i = 0; i < 5000; i++) _tuple(i): 1700000000 + i,
      };

      expect(cursors, hasLength(5000));

      final kept = _read(DmReadMarker.encode(cursors)!);

      expect(kept.length, inInclusiveRange(150, 4999));
      expect(
        kept.keys,
        orderedEquals(cursors.keys.skip(cursors.length - kept.length)),
      );
    });

    String roomOf(int people) => [
      for (var i = 0; i < people; i++) i.toRadixString(16).padLeft(64, '0'),
    ].join(',');

    test('a room that fits only alone keeps no smaller one out', () {
      final room = roomOf(431);
      final others = {for (var i = 0; i < 50; i++) _tuple(i): 1700000000 + i};

      expect(_read(DmReadMarker.encode({room: 1700000050})!), {
        room: 1700000050,
      });
      expect(
        _read(
          DmReadMarker.encode({
            ...others,
            room: 1700000050,
            _tuple(51): 1700000051,
          })!,
        ),
        {...others, _tuple(51): 1700000051},
      );
    });

    group('with a room of too many people to fit any marker', () {
      final room = roomOf(450);

      test('carries the other conversations', () {
        final content = DmReadMarker.encode({
          _tuple(1): 1700000001,
          room: 1700000002,
          _tuple(2): 1700000003,
          '$room,${'f' * 64}': 1700000004,
        });

        expect(_read(content!), {
          _tuple(1): 1700000001,
          _tuple(2): 1700000003,
        });
      });

      test('is null when there is nothing else', () {
        expect(DmReadMarker.encode({room: 1700000002}), isNull);
      });
    });

    test('is null without conversations', () {
      expect(DmReadMarker.encode(const {}), isNull);
    });

    test(
      'a full marker can be wrapped, and opened by a remote signer',
      () async {
        final key = '5' * 64;
        final owner = getPublicKey(key);
        final nostr = Nostr(
          LocalNostrSigner(key),
          [],
          (url) => throw StateError('no relay is used'),
        );
        await nostr.refreshPublicKey();
        final content = DmReadMarker.encode({
          for (var i = 0; i < 5000; i++) _tuple(i): 1700000000 + i,
        })!;

        final wrap = await GiftWrapUtil.getGiftWrapEvent(
          nostr,
          Event(owner, EventKind.appSpecificData, const [
            ['d', 'divine/dm-read/v1'],
          ], content),
          owner,
        );

        expect(wrap, isNotNull);
        final request = NostrRemoteRequest('nip44_decrypt', [
          wrap!.pubkey,
          wrap.content,
        ]);
        expect(
          await request.encrypt(LocalNostrSigner(key), owner),
          isNotNull,
        );
      },
    );
  });
}
