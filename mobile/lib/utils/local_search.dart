// ABOUTME: Ranks a small catalog of named items against a query typed into a
// ABOUTME: search on the device: whole and partial matches, then near misses.

import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:openvine/utils/levenshtein.dart';
import 'package:openvine/utils/search_text_normalization.dart';

/// An [item] a local search can find: by the localized [name] it is shown
/// with, or, ranked lower, by [keywords] such as the name of its category.
class LocalSearchEntry<T> extends Equatable {
  LocalSearchEntry({
    required this.item,
    required this.name,
    this.keywords = const [],
  });

  final T item;
  final String name;
  final List<String> keywords;

  /// [name] and [keywords] as a query is matched against them, kept because
  /// the same entries are searched again for every query typed.
  late final String _normalizedName = normalizeSearchText(name);
  late final String _normalizedKeywords = normalizeSearchText(
    keywords.join(' '),
  );

  @override
  List<Object?> get props => [item, name, keywords];
}

/// The items of [entries] that [query] finds, the best match first; none
/// for a query with nothing to search by.
///
/// Case, accents and extra spaces do not matter. An entry is found when it
/// holds every word of the query, or holds a near miss of each: a word, or
/// the start of one, within [maxTypoDistanceFor] edits of it, so a word can
/// be cut short and misspelled at once. The matches rank:
///
/// 1. the name is the query;
/// 2. the name starts with the query;
/// 3. every word of the query starts a word of the name;
/// 4. the name holds every word of the query;
/// 5. the name holds a near miss of every word, the nearest first;
/// 6. the name and keywords hold every word of the query;
/// 7. they hold a near miss of every word, the nearest first.
///
/// Equal matches keep the order of [entries].
///
/// With [nearMissesAsFallback], near misses are returned only when no entry
/// holds every word. Among hundreds of sentences a common word is a near miss
/// of so many others that they would bury the matches.
List<T> rankLocalSearch<T>(
  String query,
  Iterable<LocalSearchEntry<T>> entries, {
  bool nearMissesAsFallback = false,
}) {
  final normalized = normalizeSearchText(query);
  if (normalized.isEmpty) return const [];
  if (nearMissesAsFallback) {
    final whole = _rank(normalized, entries, nearMisses: false);
    if (whole.isNotEmpty) return whole;
  }
  return _rank(normalized, entries, nearMisses: true);
}

List<T> _rank<T>(
  String normalized,
  Iterable<LocalSearchEntry<T>> entries, {
  required bool nearMisses,
}) {
  final words = normalized.split(' ');
  final matches = <({T item, int rank, int distance, int order})>[];
  for (final (order, entry) in entries.indexed) {
    final match = _match(
      normalized,
      words,
      name: entry._normalizedName,
      keywords: entry._normalizedKeywords,
      nearMisses: nearMisses,
    );
    if (match == null) continue;
    matches.add((
      item: entry.item,
      rank: match.rank,
      distance: match.distance,
      order: order,
    ));
  }
  matches.sort((a, b) {
    if (a.rank != b.rank) return a.rank.compareTo(b.rank);
    if (a.distance != b.distance) return a.distance.compareTo(b.distance);
    return a.order.compareTo(b.order);
  });
  return [for (final match in matches) match.item];
}

({int rank, int distance})? _match(
  String query,
  List<String> words, {
  required String name,
  required String keywords,
  required bool nearMisses,
}) {
  if (name == query) return (rank: 0, distance: 0);
  if (name.startsWith(query)) return (rank: 1, distance: 0);
  final nameWords = name.split(' ');
  if (words.every(
    (word) => nameWords.any((nameWord) => nameWord.startsWith(word)),
  )) {
    return (rank: 2, distance: 0);
  }
  if (words.every(name.contains)) return (rank: 3, distance: 0);
  if (nearMisses) {
    if (_typosToHoldAll(words, nameWords) case final typos?) {
      return (rank: 4, distance: typos);
    }
  }
  if (keywords.isEmpty) return null;
  final everything = '$name $keywords';
  if (words.every(everything.contains)) return (rank: 5, distance: 0);
  if (!nearMisses) return null;
  if (_typosToHoldAll(words, everything.split(' ')) case final typos?) {
    return (rank: 6, distance: typos);
  }
  return null;
}

/// The typos, in all, between [words] and the [targets] nearest to each, or
/// null when a word is too far from every target. A word a target holds has
/// none.
int? _typosToHoldAll(List<String> words, List<String> targets) {
  var total = 0;
  for (final word in words) {
    final typos = _typosToNearest(word, targets);
    if (typos == null) return null;
    total += typos;
  }
  return total;
}

int? _typosToNearest(String word, List<String> targets) {
  if (targets.any((target) => target.contains(word))) return 0;
  final allowed = maxTypoDistanceFor(word.length);
  if (allowed == 0) return null;
  int? nearest;
  for (final target in targets) {
    // The whole target, or a start of it the word could be cut short from:
    // one at most as many edits longer or shorter than the word.
    final shortest = max(1, word.length - allowed);
    final longest = min(target.length, word.length + allowed);
    for (var length = shortest; length <= longest; length++) {
      final typos = levenshteinDistance(word, target.substring(0, length));
      if (typos <= allowed && (nearest == null || typos < nearest)) {
        nearest = typos;
      }
    }
  }
  return nearest;
}
