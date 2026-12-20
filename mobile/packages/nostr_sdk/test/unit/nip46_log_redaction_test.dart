// ABOUTME: Unit tests for redactNip46UrlForLogs ensuring NIP-46 pairing secrets,
// ABOUTME: nsec values, and full pairing URIs are never emitted to logs.

import 'package:bech32/bech32.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

void main() {
  // NIP-19 published test vectors; control no real account.
  const validHexPubkey =
      '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e';
  const validNpub =
      'npub10elfcs4fr0l0r8af98jlmgdh9c8tcxjvz9qkw038js35mp4dma8qzvjptg';
  const sampleNsec =
      'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
  const sampleSecret = 'deadbeef12345678';

  group('redactNip46UrlForLogs', () {
    test(
      'summarizes nostrconnect:// URLs without emitting secret or full URI',
      () {
        final url =
            'nostrconnect://$validHexPubkey'
            '?relay=${Uri.encodeComponent('wss://relay.nsec.app')}'
            '&relay=${Uri.encodeComponent('wss://relay.damus.io')}'
            '&secret=$sampleSecret'
            '&name=Divine'
            '&url=${Uri.encodeComponent('https://divine.video')}'
            '&perms=${Uri.encodeComponent('sign_event:1,nip44_encrypt')}'
            '&callback=${Uri.encodeComponent('divine://nostrconnect')}';

        final redacted = redactNip46UrlForLogs(url);

        expect(
          redacted,
          equals(
            'scheme=nostrconnect, '
            'clientPubkey=$validNpub ($validHexPubkey), '
            'relays=2, hasCallback=true, hasPerms=true',
          ),
        );
        expect(redacted, isNot(contains('secret=')));
        expect(redacted, isNot(contains(sampleSecret)));
        expect(redacted, isNot(contains('nostrconnect://')));
        expect(redacted.toLowerCase(), isNot(contains('nsec')));
      },
    );

    test('marks absent callback and perms as false on nostrconnect://', () {
      const url =
          'nostrconnect://$validHexPubkey'
          '?relay=wss%3A%2F%2Frelay.example.com'
          '&secret=$sampleSecret';

      final redacted = redactNip46UrlForLogs(url);

      expect(
        redacted,
        equals(
          'scheme=nostrconnect, '
          'clientPubkey=$validNpub ($validHexPubkey), '
          'relays=1, hasCallback=false, hasPerms=false',
        ),
      );
      expect(redacted, isNot(contains('secret=')));
      expect(redacted, isNot(contains(sampleSecret)));
    });

    test(
      'summarizes bunker:// URLs without emitting secret, nsec, or full URI',
      () {
        const url =
            'bunker://$validHexPubkey'
            '?relay=wss%3A%2F%2Frelay.example.com'
            '&secret=$sampleSecret'
            '&nsec=$sampleNsec';

        final redacted = redactNip46UrlForLogs(url);

        expect(
          redacted,
          equals(
            'scheme=bunker, '
            'remoteSignerPubkey=$validNpub ($validHexPubkey), '
            'relays=1',
          ),
        );
        expect(redacted, isNot(contains('secret=')));
        expect(redacted, isNot(contains(sampleSecret)));
        expect(redacted, isNot(contains('bunker://')));
        expect(redacted.toLowerCase(), isNot(contains('nsec')));
      },
    );

    test('renders npub host via pubkeyForLogs (both encodings)', () {
      const url =
          'nostrconnect://$validNpub'
          '?relay=wss%3A%2F%2Frelay.example.com'
          '&secret=$sampleSecret';

      final redacted = redactNip46UrlForLogs(url);

      expect(redacted, contains('clientPubkey=$validNpub ($validHexPubkey)'));
      expect(redacted, isNot(contains(sampleSecret)));
    });

    test('redacts nsec, ncryptsec, malformed npub, or non-pubkey hosts', () {
      const nsecUrl =
          'nostrconnect://$sampleNsec?relay=wss://r.example&secret=$sampleSecret';
      final ncryptsecUrl =
          'bunker://ncryptsec1${'q' * 40}?relay=wss://r.example&secret=$sampleSecret';
      const arbitraryHostUrl =
          'nostrconnect://some-secret-host?relay=wss://r.example&secret=$sampleSecret';
      const fakeNpubPrefixUrl =
          'nostrconnect://npub-arbitrary-secret?relay=wss://r.example&secret=$sampleSecret';
      const badChecksumNpubUrl =
          'bunker://npub1invalidchecksum00000000000000000000000000000000000000000'
          '?relay=wss://r.example&secret=$sampleSecret';

      for (final input in [
        nsecUrl,
        ncryptsecUrl,
        arbitraryHostUrl,
        fakeNpubPrefixUrl,
        badChecksumNpubUrl,
      ]) {
        final redacted = redactNip46UrlForLogs(input);
        expect(redacted, contains('<redacted>'));
        expect(redacted, isNot(contains(sampleNsec)));
        expect(redacted.toLowerCase(), isNot(contains('nsec')));
        expect(redacted.toLowerCase(), isNot(contains('ncryptsec')));
        expect(redacted, isNot(contains('some-secret-host')));
        expect(redacted, isNot(contains('npub-arbitrary-secret')));
        expect(redacted, isNot(contains('npub1invalidchecksum')));
        expect(redacted, isNot(contains(sampleSecret)));
        expect(redacted, isNot(contains('secret=')));
      }
    });

    test('rejects a valid Bech32 payload with a non-npub HRP', () {
      final data = Bech32Decoder().convert(validNpub).data;
      final host = Bech32Encoder().convert(Bech32('npub1other', data));

      expect(
        redactNip46UrlForLogs('bunker://$host?secret=$sampleSecret'),
        contains('remoteSignerPubkey=<redacted>'),
      );
    });

    test('drops userinfo and fragment from NIP-46 URLs', () {
      const url =
          'nostrconnect://user:$sampleSecret@$validHexPubkey'
          '?relay=wss%3A%2F%2Frelay.example.com'
          '&secret=$sampleSecret#fragment-secret';

      final redacted = redactNip46UrlForLogs(url);

      expect(redacted, isNot(contains('user')));
      expect(redacted, isNot(contains(sampleSecret)));
      expect(redacted, isNot(contains('fragment-secret')));
      expect(redacted, contains('clientPubkey=$validNpub ($validHexPubkey)'));
    });

    test('handles null, empty, non-NIP-46, and malformed inputs safely', () {
      expect(redactNip46UrlForLogs(null), equals('<null>'));
      expect(redactNip46UrlForLogs(''), equals('<empty>'));
      expect(redactNip46UrlForLogs('   '), equals('<empty>'));

      const unsafeInputs = [
        'https://example.com/?secret=$sampleSecret',
        sampleNsec,
        'secret=$sampleSecret',
        'nostrconnect://$validHexPubkey?secret=%C3%28$sampleSecret',
        '://not-a-valid-uri?secret=$sampleSecret',
      ];
      for (final input in unsafeInputs) {
        final redacted = redactNip46UrlForLogs(input);
        expect(redacted, equals(redactedNip46UrlPlaceholder));
        expect(redacted, isNot(contains(sampleSecret)));
        expect(redacted, isNot(contains(sampleNsec)));
        expect(redacted, isNot(contains('secret=')));
      }
    });

    test('works with NostrRemoteSignerInfo.toNostrConnectUrl output', () {
      final info = NostrRemoteSignerInfo.generateNostrConnectUrl(
        relays: ['wss://relay.example.com', 'wss://relay2.example.com'],
        appName: 'Divine',
        appUrl: 'https://divine.video',
      );
      final url = info.toNostrConnectUrl(callback: 'divine://nostrconnect');

      // Pairing URL itself must still carry secret= for QR/copy/share.
      expect(url, startsWith('nostrconnect://'));
      expect(url, contains('secret=${info.optionalSecret}'));

      // Diagnostic log output must redact the pairing URL and secret.
      final redacted = redactNip46UrlForLogs(url);
      expect(redacted, contains('scheme=nostrconnect'));
      expect(redacted, contains('relays=2'));
      expect(redacted, contains('hasCallback=true'));
      expect(redacted, contains('hasPerms=true'));
      expect(
        redacted,
        contains('clientPubkey=${pubkeyForLogs(info.clientPubkey)}'),
      );
      expect(redacted, isNot(contains('secret=')));
      expect(redacted, isNot(contains(info.optionalSecret!)));
      expect(redacted, isNot(contains('nostrconnect://')));
      expect(redacted, isNot(contains(info.nsec!)));
      expect(redacted.toLowerCase(), isNot(contains('nsec')));
    });
  });
}
