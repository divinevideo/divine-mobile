// ABOUTME: Tests for the pure typing-signal module (#11817): the marker
// ABOUTME: builder's exclusions and every rejection of the rumor validator.

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/client_utils/keys.dart';

final String _owner = getPublicKey('1' * 64);
final String _peer = getPublicKey('2' * 64);
final String _other = getPublicKey('3' * 64);
final String _official = getPublicKey('4' * 64);

const _now = 1700000000;

DmTypingPolicy _policy({
  bool shares = true,
  bool restricted = false,
  Set<String> official = const {},
}) => DmTypingPolicy(
  sharesTyping: (_) => shares,
  isOfficialAccount: official.contains,
  isRestricted: () => restricted,
);

Map<String, dynamic> _rumor({
  Object? kind = dmTypingRumorKind,
  Object? pubkey,
  Object? tags,
  Object? createdAt = _now,
}) => <String, dynamic>{
  'kind': kind,
  'pubkey': pubkey ?? _peer,
  'tags':
      tags ??
      [
        ['p', _owner],
      ],
  'created_at': createdAt,
  'content': '',
};

TypingSignalRejection? _reject(
  Map<String, dynamic> rumor, {
  int? lastAcceptedAtSeconds,
}) => rejectTypingRumor(
  rumorJson: rumor,
  ownerPubkey: _owner,
  peerPubkey: _peer,
  nowSeconds: _now,
  lastAcceptedAtSeconds: lastAcceptedAtSeconds,
);

void main() {
  group('constants', () {
    test('match the typing signal format', () {
      expect(dmSignalsTagName, equals('signals'));
      expect(dmSignalsTypingValue, equals('typing'));
      expect(dmTypingRumorKind, equals(23311));
      expect(dmTypingMaxAge, equals(const Duration(seconds: 60)));
      expect(dmTypingMaxFutureSkew, equals(const Duration(seconds: 60)));
      expect(dmTypingIndicatorDuration, equals(const Duration(seconds: 30)));
    });
  });

  group('DmTypingPolicy.off', () {
    test('never shares typing, restricts nobody and flags no official', () {
      expect(DmTypingPolicy.off.sharesTyping(_owner), isFalse);
      expect(DmTypingPolicy.off.isOfficialAccount(_peer), isFalse);
      expect(DmTypingPolicy.off.isRestricted(), isFalse);
    });

    test('adds no marker even for an ordinary recipient', () {
      expect(
        dmSignalsMarkerTags(
          policy: DmTypingPolicy.off,
          ownerPubkey: _owner,
          recipientPubkeys: [_peer],
        ),
        isEmpty,
      );
    });
  });

  group('dmSignalsMarkerTags', () {
    List<List<String>> build(
      DmTypingPolicy policy,
      Iterable<String> recipients,
    ) => dmSignalsMarkerTags(
      policy: policy,
      ownerPubkey: _owner,
      recipientPubkeys: recipients,
    );

    const marker = [
      ['signals', 'typing'],
    ];

    test('adds the marker when sharing is on for an ordinary recipient', () {
      expect(build(_policy(), [_peer]), equals(marker));
    });

    test('adds the marker for a group of ordinary recipients', () {
      expect(build(_policy(), [_peer, _other]), equals(marker));
    });

    test('adds no marker when the preference is off', () {
      expect(build(_policy(shares: false), [_peer]), isEmpty);
      expect(build(_policy(), [_peer]), equals(marker));
    });

    test('adds no marker for a restricted account', () {
      expect(build(_policy(restricted: true), [_peer]), isEmpty);
      expect(build(_policy(), [_peer]), equals(marker));
    });

    test('adds no marker when the only recipient is official', () {
      final policy = _policy(official: {_official});
      expect(build(policy, [_official]), isEmpty);
      expect(build(policy, [_peer]), equals(marker));
    });

    test('adds no marker when any recipient of a group is official', () {
      final policy = _policy(official: {_official});
      expect(build(policy, [_peer, _official]), isEmpty);
      expect(build(policy, [_peer, _other]), equals(marker));
    });

    test('adds no marker for a note to self', () {
      expect(build(_policy(), [_owner]), isEmpty);
      expect(build(_policy(), [_owner, _peer]), equals(marker));
    });

    test('adds no marker without recipients', () {
      expect(build(_policy(), const []), isEmpty);
    });

    test('asks the preference about the owner', () {
      String? asked;
      final policy = DmTypingPolicy(
        sharesTyping: (pubkey) {
          asked = pubkey;
          return true;
        },
        isOfficialAccount: (_) => false,
        isRestricted: () => false,
      );

      build(policy, [_peer]);

      expect(asked, equals(_owner));
    });
  });

  group('rejectTypingRumor', () {
    test('accepts a well-formed signal', () {
      expect(_reject(_rumor()), isNull);
    });

    test('rejects a wrong rumor kind', () {
      expect(
        _reject(_rumor(kind: 14)),
        equals(TypingSignalRejection.wrongRumorKind),
      );
      expect(
        _reject(_rumor(kind: '23311')),
        equals(TypingSignalRejection.wrongRumorKind),
      );
      expect(_reject(_rumor()), isNull);
    });

    test('rejects a rumor not authored by the peer', () {
      expect(
        _reject(_rumor(pubkey: _other)),
        equals(TypingSignalRejection.notFromPeer),
      );
      expect(
        _reject(_rumor(pubkey: 7)),
        equals(TypingSignalRejection.notFromPeer),
      );
      expect(_reject(_rumor(pubkey: _peer)), isNull);
    });

    group('recipients', () {
      test('rejects a p tag naming someone else', () {
        expect(
          _reject(
            _rumor(
              tags: [
                ['p', _other],
              ],
            ),
          ),
          equals(TypingSignalRejection.wrongRecipients),
        );
      });

      test('rejects no p tag', () {
        expect(
          _reject(_rumor(tags: <List<String>>[])),
          equals(TypingSignalRejection.wrongRecipients),
        );
      });

      test('rejects more than one p tag even when one names the owner', () {
        expect(
          _reject(
            _rumor(
              tags: [
                ['p', _owner],
                ['p', _other],
              ],
            ),
          ),
          equals(TypingSignalRejection.wrongRecipients),
        );
      });

      test('rejects a p tag with no value', () {
        expect(
          _reject(
            _rumor(
              tags: [
                ['p'],
              ],
            ),
          ),
          equals(TypingSignalRejection.wrongRecipients),
        );
      });

      test('rejects tags that are not a list', () {
        expect(
          _reject(_rumor(tags: 'p')),
          equals(TypingSignalRejection.wrongRecipients),
        );
      });

      test('ignores non-p tags and malformed tag entries', () {
        expect(
          _reject(
            _rumor(
              tags: [
                ['p', _owner],
                ['expiration', '1700000600'],
                <String>[],
                'junk',
              ],
            ),
          ),
          isNull,
        );
      });
    });

    group('age', () {
      test('accepts a signal 50 seconds old', () {
        expect(_reject(_rumor(createdAt: _now - 50)), isNull);
      });

      test('rejects a signal 90 seconds old', () {
        expect(
          _reject(_rumor(createdAt: _now - 90)),
          equals(TypingSignalRejection.tooOld),
        );
      });

      test('accepts exactly the maximum age', () {
        expect(
          _reject(_rumor(createdAt: _now - dmTypingMaxAge.inSeconds)),
          isNull,
        );
      });

      test('rejects one second past the maximum age', () {
        expect(
          _reject(_rumor(createdAt: _now - dmTypingMaxAge.inSeconds - 1)),
          equals(TypingSignalRejection.tooOld),
        );
      });

      test('rejects a missing created_at', () {
        expect(
          _reject(_rumor(createdAt: null)),
          equals(TypingSignalRejection.tooOld),
        );
      });

      test('rejects a created_at that is not an int', () {
        expect(
          _reject(_rumor(createdAt: '1700000000')),
          equals(TypingSignalRejection.tooOld),
        );
      });

      test('accepts exactly the maximum future skew', () {
        expect(
          _reject(_rumor(createdAt: _now + dmTypingMaxFutureSkew.inSeconds)),
          isNull,
        );
      });

      test('rejects one second past the maximum future skew', () {
        expect(
          _reject(
            _rumor(createdAt: _now + dmTypingMaxFutureSkew.inSeconds + 1),
          ),
          equals(TypingSignalRejection.fromTheFuture),
        );
      });
    });

    group('ordering', () {
      test('accepts a signal newer than the last accepted one', () {
        expect(_reject(_rumor(), lastAcceptedAtSeconds: _now - 1), isNull);
      });

      test('rejects a signal equal to the last accepted one', () {
        expect(
          _reject(_rumor(), lastAcceptedAtSeconds: _now),
          equals(TypingSignalRejection.notNewer),
        );
      });

      test('rejects a signal older than the last accepted one', () {
        expect(
          _reject(_rumor(createdAt: _now - 5), lastAcceptedAtSeconds: _now),
          equals(TypingSignalRejection.notNewer),
        );
      });
    });
  });
}
