// ABOUTME: Tests that a failed strict read is sorted by what the user can do
// ABOUTME: about it, and that relay addresses leave without their secrets.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_client/nostr_client.dart';

const _divine = 'wss://relay.divine.video';
const _userRelay = 'wss://relay.example.com';

void main() {
  group(RelayGap, () {
    group('of', () {
      RelayGap? gapOf(CurrentVersionFailed read) =>
          RelayGap.of(read, defaultRelayUrl: _divine);

      test('is $NoRelayAnswered when nothing was asked', () {
        expect(
          gapOf(const CurrentVersionFailed(noRelay: true)),
          equals(const NoRelayAnswered()),
        );
      });

      test('is $NoRelayAnswered when every relay stayed silent, although '
          "Divine's own is one of them", () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              unansweredRelays: [_divine, _userRelay],
            ),
          ),
          equals(const NoRelayAnswered()),
        );
      });

      test('names the relays that did not answer', () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              answeredRelays: [_divine],
              unansweredRelays: [_userRelay, 'wss://other.example.com'],
            ),
          ),
          equals(
            const RelaysUnanswered([_userRelay, 'wss://other.example.com']),
          ),
        );
      });

      test('names a relay that answered but withheld events', () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              answeredRelays: [_divine, _userRelay],
              incompleteRelays: [_userRelay],
            ),
          ),
          equals(const RelaysUnanswered([_userRelay])),
        );
      });

      test("is $DefaultRelayUnanswered when Divine's own relay is among the "
          'silent ones, however it is spelled', () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              answeredRelays: ['wss://other.example.com'],
              unansweredRelays: [_userRelay, 'wss://RELAY.divine.video/'],
            ),
          ),
          equals(const DefaultRelayUnanswered()),
        );
      });

      test('leaves out a login, query and fragment, which can hold a secret, '
          'and names each relay once', () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              answeredRelays: [_divine],
              unansweredRelays: [
                'wss://user:password@relay.example.com:7777/path?token=a#b',
                'wss://relay.example.com:7777/path',
              ],
            ),
          ),
          equals(
            const RelaysUnanswered(['wss://relay.example.com:7777/path']),
          ),
        );
      });

      test('is null when every relay answered and time ran out after that', () {
        expect(
          gapOf(
            const CurrentVersionFailed(
              noRelay: false,
              answeredRelays: [_divine, _userRelay],
            ),
          ),
          isNull,
        );
      });
    });
  });
}
