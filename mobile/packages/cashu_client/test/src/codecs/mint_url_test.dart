// ABOUTME: Unit tests for all 20 rows of Vector 8 (mint URL normalization).

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';

void main() {
  group('Vector 8 — Mint URL normalization table (all 20 rows)', () {
    final validCases = <(String input, String expected)>[
      ('https://mint-1.example.com', 'https://mint-1.example.com'),
      ('https://Mint-1.Example.com/', 'https://mint-1.example.com'),
      ('HTTPS://MINT-1.EXAMPLE.COM///', 'https://mint-1.example.com'),
      (' https://mint-1.example.com ', 'https://mint-1.example.com'),
      ('https://mint-1.example.com:443', 'https://mint-1.example.com'),
      ('https://mint-1.example.com:8443/', 'https://mint-1.example.com:8443'),
      (
        'https://mint-1.example.com/Bitcoin/',
        'https://mint-1.example.com/Bitcoin',
      ),
      ('https://mint-1.example.com/a//b/', 'https://mint-1.example.com/a//b'),
      ('https://bücher.example/', 'https://xn--bcher-kva.example'),
      ('https://mint-1.example.com./', 'https://mint-1.example.com.'),
    ];

    for (final (input, expected) in validCases) {
      test('normalizes "$input" -> "$expected"', () {
        expect(normalizeMintUrl(input), equals(expected));
      });
    }

    final rejectedAlways = <String>[
      'https://mint-1.example.com/?a=1',
      'https://mint-1.example.com/Bitcoin#frag',
      'https://user:pw@mint-1.example.com',
      'mint-1.example.com',
      'wss://mint-1.example.com',
      'http://mint-1.example.com',
      'https://mint-1.example.com/a%20b',
      'https://mint-1.example.com/50%',
      'https://mint-1.example.com/café',
      'https://mint-1.example.com/?',
      '',
      'https://',
      'https://mint-1..example.com',
      'https://mint-1.example.com:99999',
    ];

    for (final input in rejectedAlways) {
      test('rejects "$input" in both production and local modes', () {
        expect(
          () => normalizeMintUrl(input),
          throwsA(isA<InvalidMintUrlException>()),
        );
        expect(
          () => normalizeMintUrl(input, allowInsecureLocalhost: true),
          throwsA(isA<InvalidMintUrlException>()),
        );
      });
    }

    test(
      'http://localhost and http://127.0.0.1 accepted only in local mode',
      () {
        expect(
          () => normalizeMintUrl('http://localhost:3338/'),
          throwsA(isA<InvalidMintUrlException>()),
        );
        expect(
          () => normalizeMintUrl('http://127.0.0.1:3338'),
          throwsA(isA<InvalidMintUrlException>()),
        );

        expect(
          normalizeMintUrl(
            'http://localhost:3338/',
            allowInsecureLocalhost: true,
          ),
          equals('http://localhost:3338'),
        );
        expect(
          normalizeMintUrl(
            'http://127.0.0.1:3338',
            allowInsecureLocalhost: true,
          ),
          equals('http://127.0.0.1:3338'),
        );
      },
    );
  });
  group('Paths that Dart would rewrite', () {
    for (final path in ['/tenant/../other', '/tenant/.', '/tenant{a}']) {
      test('rejects $path', () {
        expect(
          () => normalizeMintUrl('https://mint-1.example.com$path'),
          throwsA(isA<InvalidMintUrlException>()),
        );
      });
    }
  });
}
