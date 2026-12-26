// ABOUTME: Tests for rankLocalSearch: which entries a typed query finds, by
// ABOUTME: name, keyword or near miss, and in which order.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/utils/local_search.dart';

LocalSearchEntry<String> _entry(
  String name, {
  List<String> keywords = const [],
}) => LocalSearchEntry(item: name, name: name, keywords: keywords);

void main() {
  group('rankLocalSearch', () {
    test('finds nothing for a query with nothing to search by', () {
      final entries = [_entry('Glitch')];
      expect(rankLocalSearch('', entries), isEmpty);
      expect(rankLocalSearch('   ', entries), isEmpty);
    });

    test('ranks the exact name, then names starting with the query, then '
        'names with a word starting with it, then names holding it', () {
      final entries = [
        _entry('Heartbeat'),
        _entry('Pop Art'),
        _entry('Art Deco'),
        _entry('Art'),
      ];
      expect(rankLocalSearch('art', entries), [
        'Art',
        'Art Deco',
        'Pop Art',
        'Heartbeat',
      ]);
    });

    test('finds a name holding every word of the query, in any order', () {
      final entries = [_entry('RGB Split'), _entry('Split Screen')];
      expect(rankLocalSearch('split rgb', entries), ['RGB Split']);
    });

    test('ignores case, accents and extra spaces', () {
      final entries = [_entry('Körnung'), _entry('Café Crème')];
      expect(rankLocalSearch('KORNUNG', entries), ['Körnung']);
      expect(rankLocalSearch('  cafe   creme ', entries), ['Café Crème']);
    });

    test('finds a name with a typo in it, after the names that hold the '
        'query', () {
      final entries = [_entry('Glitch In'), _entry('Glow'), _entry('Glitch')];
      expect(rankLocalSearch('glich', entries), ['Glitch In', 'Glitch']);
    });

    test('finds a name cut short and misspelled at once', () {
      final entries = [_entry('Kaleidoscope')];
      expect(rankLocalSearch('kalied', entries), ['Kaleidoscope']);
    });

    test('ranks the nearer of two near misses first', () {
      final entries = [_entry('Vintge'), _entry('Vintage')];
      // One typo from "vintage", two from "vintge".
      expect(rankLocalSearch('vintaeg', entries), ['Vintage', 'Vintge']);
    });

    test('forgives no typo in a word shorter than four characters, which '
        'is more likely still being typed', () {
      final entries = [_entry('Glitch'), _entry('Glow')];
      expect(rankLocalSearch('gli', entries), ['Glitch']);
      expect(rankLocalSearch('glo', entries), ['Glow']);
    });

    test('finds nothing too far from every name', () {
      final entries = [_entry('Glow'), _entry('Glitch')];
      expect(rankLocalSearch('blur', entries), isEmpty);
    });

    test('finds an entry by its keywords after every name match', () {
      final entries = [
        _entry('Tape', keywords: ['Retro']),
        _entry('Retro Glow', keywords: ['Light']),
      ];
      expect(rankLocalSearch('retro', entries), ['Retro Glow', 'Tape']);
    });

    test('finds an entry by a near miss of its keywords, last', () {
      final entries = [
        _entry('Tape', keywords: ['Vintage']),
        _entry('Vintage Fade'),
      ];
      expect(rankLocalSearch('vintge', entries), ['Vintage Fade', 'Tape']);
    });

    test('keeps the order of the entries between equal matches', () {
      final entries = [_entry('Glow B'), _entry('Glow A')];
      expect(rankLocalSearch('glow', entries), ['Glow B', 'Glow A']);
    });

    test('keeps near misses out while an entry holds the query, when they '
        'are only a fallback', () {
      final entries = [_entry('Loose change'), _entry('Two loops')];
      expect(rankLocalSearch('loops', entries), [
        'Two loops',
        'Loose change',
      ]);
      expect(
        rankLocalSearch('loops', entries, nearMissesAsFallback: true),
        ['Two loops'],
      );
    });

    test('still finds near misses as a fallback when no entry holds the '
        'query', () {
      final entries = [_entry('Loose change'), _entry('Leather Chairs')];
      expect(
        rankLocalSearch('lether chairs', entries, nearMissesAsFallback: true),
        ['Leather Chairs'],
      );
    });

    test('counts a match by keyword as holding the query, when near misses '
        'are only a fallback', () {
      final entries = [
        _entry('Glich'),
        _entry('Tape', keywords: ['Glitch']),
      ];
      expect(
        rankLocalSearch('glitch', entries, nearMissesAsFallback: true),
        ['Tape'],
      );
    });
  });
}
