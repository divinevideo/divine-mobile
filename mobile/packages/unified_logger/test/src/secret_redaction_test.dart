// ABOUTME: Tests for the Nostr private-key patterns and redactNostrPrivateKeys
// ABOUTME: that the log sink and the export sanitizer share (#10385).

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:unified_logger/unified_logger.dart';

void main() {
  group('redactNostrPrivateKeys', () {
    // NIP-19's published test vectors; they control no real account.
    const nsec =
        'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
    const npub =
        'npub10elfcs4fr0l0r8af98jlmgdh9c8tcxjvz9qkw038js35mp4dma8qzvjptg';
    const hex =
        '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e';

    test('removes private keys and keeps every other word as written', () {
      final ncryptsec = 'ncryptsec1${'p' * 40}';

      expect(
        redactNostrPrivateKeys(
          'mail someone@example.com, api_key=abc, $nsec and $ncryptsec',
        ),
        'mail someone@example.com, api_key=abc, [REDACTED] and [REDACTED]',
      );
    });

    test('redacts an uppercase key, which bech32 also accepts', () {
      expect(
        redactNostrPrivateKeys('key ${nsec.toUpperCase()} here'),
        'key [REDACTED] here',
      );
      expect(
        redactNostrPrivateKeys('key NCRYPTSEC1QGQEYAFQWZ here'),
        'key [REDACTED] here',
      );
    });

    // The 52 data characters already hold the whole key; the last six are
    // checksum, so a paste cut short is still the secret.
    test('redacts an nsec missing its checksum', () {
      expect(
        redactNostrPrivateKeys('opened /profile/${nsec.substring(0, 57)}'),
        'opened /profile/[REDACTED]',
      );
    });

    // A cut further in still leaves only a few bits to guess, and the same
    // logs carry the account's pubkey to check guesses against.
    for (final kept in const [51, 40]) {
      test('redacts an nsec cut to $kept data characters', () {
        expect(
          redactNostrPrivateKeys(
            'opened /profile/${nsec.substring(0, 5 + kept)}',
          ),
          'opened /profile/[REDACTED]',
        );
      });
    }

    test('leaves public ids whole', () {
      expect(
        redactNostrPrivateKeys('author $npub ($hex)'),
        'author $npub ($hex)',
      );
    });

    test('returns text with no key unchanged', () {
      const text = 'Router redirect: location=/home/0';

      expect(redactNostrPrivateKeys(text), same(text));
    });
  });

  group('redactDmPushTickets', () {
    final ticket = 'ab' * 32;
    final pubkey = 'cd' * 32;

    test('removes a ticket in rumor JSON and keeps the other tags', () {
      final json = '[["p","$pubkey"],["dm_push_ticket","$ticket"]]';

      final redacted = redactDmPushTickets(json);

      expect(redacted, isNot(contains(ticket)));
      expect(redacted, contains(pubkey));
      expect(redacted, contains('"dm_push_ticket","[REDACTED]"'));
    });

    test('removes a ticket escaped inside a database error parameter', () {
      final parameters =
          r'parameters: x, [[\"dm_push_ticket\",\"' + ticket + r'\"]]';

      expect(redactDmPushTickets(parameters), isNot(contains(ticket)));
    });

    test('removes a ticket whose JSON was escaped twice', () {
      // A rumor JSON string inside a JSON-encoded error inside a quoted
      // database parameter: the separator grows to `\\\",\\\"`.
      final twice = jsonEncode(
        jsonEncode(
          jsonEncode([
            ['dm_push_ticket', ticket],
          ]),
        ),
      );
      expect(twice, contains(ticket));

      expect(redactDmPushTickets(twice), isNot(contains(ticket)));
    });

    test("removes a ticket in a Dart list's toString", () {
      final tags = [
        ['p', pubkey],
        ['dm_push_ticket', ticket],
      ];

      final redacted = redactDmPushTickets('$tags');

      expect(redacted, isNot(contains(ticket)));
      expect(redacted, contains(pubkey));
    });

    test('leaves a 64-hex value without the tag whole', () {
      final text = 'event $ticket from $pubkey';

      expect(redactDmPushTickets(text), same(text));
    });

    test('removes the ticket from a DM alert request body and keeps its '
        'wrap id', () {
      final wrapId = 'ef' * 32;
      final body = '{"wrapId":"$wrapId","ticket":"$ticket"}';

      expect(
        redactDmPushTickets(body),
        '{"wrapId":"$wrapId","ticket":"[REDACTED]"}',
      );
    });

    test("removes the ticket from a signing request's notify object, spaced "
        'or escaped', () {
      final plain = jsonEncode({
        'notify': {
          'url': 'https://relay.example/api/dm/notify',
          'ticket': ticket,
        },
      });
      final spaced = '{"notify": {"url": "x", "ticket" : "$ticket"}}';
      final once = jsonEncode(plain);
      final twice = jsonEncode(once);
      expect(once, contains(r'\"ticket\":\"'));

      for (final text in [plain, spaced, once, twice]) {
        expect(text, contains(ticket));
        expect(
          redactDmPushTickets(text),
          isNot(contains(ticket)),
          reason: text,
        );
      }
    });

    test("removes the ticket from a database row's and companion's "
        'toString, and keeps the other fields', () {
      final peer = 'd' * 64;
      final row =
          'DmPushTicketRow(ownerPubkey: ${'a' * 64}, peerPubkey: $peer, '
          'direction: issued, ticket: $ticket, notifyUrl: null)';
      final companion =
          'DmPushTicketEntriesCompanion(peerPubkey: Value($peer), '
          'ticket: Value($ticket))';

      expect(redactDmPushTickets(row), isNot(contains(ticket)));
      expect(redactDmPushTickets(row), contains(peer));
      expect(redactDmPushTickets(companion), isNot(contains(ticket)));
      expect(redactDmPushTickets(companion), contains('Value($peer)'));
    });

    test('leaves an event id under another key whole, even beside the word '
        'ticket', () {
      final eventId = '0f' * 32;
      final text = '{"kind":"ticket","id":"$eventId"}';

      expect(redactDmPushTickets(text), text);
    });
  });

  group('redactNip46PairingUrls', () {
    const pubkey =
        '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e';
    const secret = 'deadbeefcafebabe';

    test('redacts nostrconnect:// and bunker:// URIs with secrets', () {
      const nostrConnect =
          'nostrconnect://$pubkey?relay=wss%3A%2F%2Frelay.nsec.app&secret=$secret';
      const bunker =
          'bunker://$pubkey?relay=wss%3A%2F%2Frelay.nsec.app&secret=$secret';

      final redactedConnect = redactNip46PairingUrls('URL: $nostrConnect');
      final redactedBunker = redactNip46PairingUrls('URL: $bunker');

      expect(redactedConnect, equals('URL: [REDACTED]'));
      expect(redactedBunker, equals('URL: [REDACTED]'));
    });

    test('stops at quotes and brackets around embedded NIP-46 URIs', () {
      const json = '{"url":"nostrconnect://$pubkey?secret=$secret","ok":true}';

      expect(
        redactNip46PairingUrls(json),
        equals('{"url":"[REDACTED]","ok":true}'),
      );
    });

    test('preserves bare scheme prose without authority or query', () {
      const prose = 'Initiating nostrconnect:// session...';
      const backticked = 'Invalid `bunker://` URI';

      expect(redactNip46PairingUrls(prose), equals(prose));
      expect(redactNip46PairingUrls(backticked), equals(backticked));
    });

    test('redacts URI components containing apostrophes and parentheses', () {
      final label = Uri.encodeComponent("Signer's App (Beta)");
      const token = "part'one)part-two";
      final uri = 'bunker://$pubkey?name=$label&secret=$token';

      expect(redactLogSecrets('URL: $uri'), 'URL: [REDACTED]');
    });

    test('redacts malformed unquoted URLs to the end of the line', () {
      const withSpace = 'bunker://$pubkey?name=A B&secret=$secret';
      const withQuote = 'bunker://$pubkey?name=A"B&secret=$secret';
      for (final uri in [withSpace, withQuote]) {
        expect(
          redactLogSecrets('URL: $uri\nNext diagnostic'),
          'URL: [REDACTED]\nNext diagnostic',
        );
      }
    });

    test('redacts JSON-quoted URLs with whitespace and escaped quotes', () {
      final json = jsonEncode({
        'url': 'bunker://$pubkey?name=A "B"&secret=$secret',
        'ok': true,
      });
      expect(redactLogSecrets(json), '{"url":"[REDACTED]","ok":true}');
    });

    test('redacts a pasted URI containing unencoded braces', () {
      const uri = 'bunker://$pubkey?name=App{Beta}&secret=$secret';

      expect(redactLogSecrets('URL: $uri'), 'URL: [REDACTED]');
    });

    test('redacts URIs containing IPv6 zone identifiers', () {
      const uri = 'bunker://$pubkey?relay=wss://[fe80::1%25en0]&secret=$secret';

      expect(redactLogSecrets('URL: $uri'), 'URL: [REDACTED]');
    });

    test('redacts NIP-46 URIs containing unencoded IPv6 relay literals', () {
      const ipv6Uri =
          'nostrconnect://$pubkey?relay=ws://[::1]:8080&secret=$secret';

      final redacted = redactNip46PairingUrls('URL: $ipv6Uri');

      expect(redacted, equals('URL: [REDACTED]'));
      expect(redacted, isNot(contains(secret)));
      expect(redacted, isNot(contains('secret=')));
    });
  });

  group('redactLogSecrets', () {
    test('removes private keys, NIP-46 pairing URLs, and push tickets', () {
      const nsec =
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
      const pairingUrl =
          'nostrconnect://7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e'
          '?relay=wss%3A%2F%2Frelay.example.com&secret=topsecret123';
      final ticket = '12' * 32;

      final redacted = redactLogSecrets(
        '$nsec $pairingUrl ["dm_push_ticket","$ticket"]',
      );

      expect(redacted, isNot(contains('nsec1')));
      expect(redacted, isNot(contains('topsecret123')));
      expect(redacted, isNot(contains('secret=')));
      expect(redacted, isNot(contains('nostrconnect://')));
      expect(redacted, isNot(contains(ticket)));
    });

    test(
      'redacts full NIP-46 URIs that carry an nsec before secret= without '
      'leaving secret= behind',
      () {
        const nsec =
            'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';
        const bunkerWithNsec =
            'bunker://'
            '7e7e9c42a91bfef19fa929e5fda1b72e0ebc1a4c1141673e2794234d86addf4e'
            '?relay=wss%3A%2F%2Frelay.example.com'
            '&nsec=$nsec&secret=topsecret123';
        const connectWithNsecHost =
            'nostrconnect://$nsec?relay=wss://r.example&secret=topsecret456';

        final redactedBunker = redactLogSecrets('Failed: $bunkerWithNsec');
        final redactedConnect = redactLogSecrets('URL: $connectWithNsecHost');

        expect(redactedBunker, equals('Failed: [REDACTED]'));
        expect(redactedBunker, isNot(contains('topsecret123')));
        expect(redactedBunker, isNot(contains('secret=')));
        expect(redactedBunker, isNot(contains('nsec1')));

        expect(redactedConnect, equals('URL: [REDACTED]'));
        expect(redactedConnect, isNot(contains('topsecret456')));
        expect(redactedConnect, isNot(contains('secret=')));
        expect(redactedConnect, isNot(contains('nsec1')));
      },
    );

    group('with a database error', () {
      // The layout package:sqlite3's SqliteException.toString writes: the
      // header, the causing statement, then every bound value (#12017).
      const header =
          'SqliteException(13): while executing, database or disk is full, '
          'database or disk is full (code 13)';
      const statement =
          '\n  Causing statement: INSERT INTO "direct_messages" '
          '("sender_pubkey", "content") VALUES (?, ?)';
      const redactedValues = ', parameters: [REDACTED]';
      final sender = 'ab' * 32;

      test('keeps the header and statement and removes the values', () {
        final redacted = redactLogSecrets(
          '$header$statement, parameters: $sender, see you at noon',
        );

        expect(redacted, '$header$statement$redactedValues');
      });

      test('removes a value that runs over several lines', () {
        final redacted = redactLogSecrets(
          '$header$statement, parameters: $sender, first line\nsecond line\n'
          'For context: third line',
        );

        expect(redacted, '$header$statement$redactedValues');
      });

      test('keeps the text logged before the error', () {
        final redacted = redactLogSecrets(
          'Failed to persist sent message locally: '
          '$header$statement, parameters: $sender, see you at noon',
        );

        expect(
          redacted,
          'Failed to persist sent message locally: '
          '$header$statement$redactedValues',
        );
      });

      test('leaves redacted text as it is', () {
        final once = redactLogSecrets('$header$statement, parameters: x');

        expect(redactLogSecrets(once), once);
      });

      test('leaves a statement without bound values whole', () {
        // DatabaseCorruptionEvent already drops the values (#9163).
        const corruption =
            'SqliteException(26): file is not a database\n'
            '  Causing statement: PRAGMA user_version;';

        expect(redactLogSecrets(corruption), corruption);
      });

      test('leaves a statement named in prose whole', () {
        const prose = 'Causing statement: none recorded, parameters: none';

        expect(redactLogSecrets(prose), prose);
      });
    });
  });
}
