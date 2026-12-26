// ABOUTME: State for FollowListSearchBloc
// ABOUTME: Holds the active query, what each row shows, and the shown results

part of 'follow_list_search_bloc.dart';

/// Where the API's answer to the active query stands.
enum FollowListRemoteSearch {
  /// No answer is coming: no query, no list owner to ask about, or the API
  /// could not answer.
  none,

  /// The request is in flight.
  pending,

  /// The API searched the list, with or without matches.
  answered,
}

/// Which names the active query is still waiting for.
enum FollowListNameLookup {
  /// Nothing: every name has been asked for at least once.
  done,

  /// Names cached on this device are being read.
  cache,

  /// Names never asked for before are requested from the network once the
  /// API could not answer.
  network,
}

/// How well a row matches the query on this device, best first.
///
/// Matches the API did not report are listed in this order, and in list order
/// within one strength.
enum FollowListMatchStrength {
  /// The name starts with the query.
  namePrefix,

  /// A word of the name starts with the query.
  nameWordPrefix,

  /// The name contains the query.
  nameContains,

  /// The handle or the profile's `name` field contains the query.
  handle,

  /// The pubkey starts with the query, as when a hex key is pasted.
  pubkey,
}

/// What a list row shows for one account, lowercased for matching.
final class FollowListSearchTerm extends Equatable {
  /// Creates a term from already lowercased parts.
  const FollowListSearchTerm({required this.name, this.handle = ''});

  /// The term for [profile]: the name its row shows, then its handle and its
  /// `name` field.
  factory FollowListSearchTerm.fromProfile(UserProfile profile) {
    final name = profile.bestDisplayName.toLowerCase();
    final profileName = profile.name?.trim().toLowerCase() ?? '';
    return FollowListSearchTerm(
      name: name,
      handle: [
        profile.handle.toLowerCase(),
        if (profileName != name) profileName,
      ].where((part) => part.isNotEmpty).join(' '),
    );
  }

  /// The term for an account whose profile is unknown: its generated name,
  /// which is also what its row shows.
  factory FollowListSearchTerm.fallback(String pubkey) => FollowListSearchTerm(
    name: UserProfile.defaultDisplayNameFor(pubkey).toLowerCase(),
  );

  static final _wordSeparator = RegExp(r'[\s_.\-@]+');

  /// The display name, lowercased.
  final String name;

  /// The handle and the profile's `name` field, lowercased.
  final String handle;

  /// How well [needle] matches, or null when it does not.
  ///
  /// [needle] must already be lowercased.
  FollowListMatchStrength? strengthFor(String needle) {
    if (name.startsWith(needle)) return FollowListMatchStrength.namePrefix;
    if (name.split(_wordSeparator).any((word) => word.startsWith(needle))) {
      return FollowListMatchStrength.nameWordPrefix;
    }
    if (name.contains(needle)) return FollowListMatchStrength.nameContains;
    if (handle.contains(needle)) return FollowListMatchStrength.handle;
    return null;
  }

  @override
  List<Object?> get props => [name, handle];
}

/// State emitted by [FollowListSearchBloc].
final class FollowListSearchState extends Equatable {
  /// Creates an immutable state snapshot.
  const FollowListSearchState({
    this.query = '',
    this.candidatePubkeys = const [],
    this.searchTerms = const {},
    this.remoteMatches = const [],
    this.shownQuery = '',
    this.matchOrder = const [],
    this.lookedUpPubkeys = const {},
    this.nameLookup = FollowListNameLookup.done,
    this.remoteSearch = FollowListRemoteSearch.none,
  });

  /// Trimmed search query, or empty when no filter is active.
  ///
  /// Stays empty for inputs shorter than [minSearchQueryLength].
  final String query;

  /// The pubkeys the last query was dispatched against.
  ///
  /// Only used to decide which names still need resolving — the rendered
  /// list is always the one passed to [visibleFrom].
  final List<String> candidatePubkeys;

  /// What each row shows, per pubkey.
  ///
  /// Grows lazily while a query is active. Finds the matches the API did not
  /// report: list members it does not index, and every match when it cannot
  /// answer. A pubkey missing from the map matches on its generated fallback
  /// name, the same name its row shows.
  final Map<String, FollowListSearchTerm> searchTerms;

  /// Pubkeys the API reported as matching the active query, best match first.
  ///
  /// Shown first and in this order. Empty whenever the server-side search
  /// could not answer — not deployed, offline, or the account is not in the
  /// API's index.
  final List<String> remoteMatches;

  /// The query whose results are on screen, or empty while the whole list is.
  ///
  /// Lags behind [query] while a search runs: the screen keeps showing the
  /// last results until the new ones are ready, then switches once.
  final String shownQuery;

  /// The results for [shownQuery], in the order they are shown.
  ///
  /// The first results are ranked by [FollowListMatchStrength]. A match found
  /// later goes after the rows already on screen instead of between them, so
  /// nothing the user is looking at moves.
  final List<String> matchOrder;

  /// Pubkeys whose profile was already requested from the network.
  ///
  /// A name that did not come back is requested again on the next pass, but
  /// only a first request counts as [FollowListNameLookup.network]. Otherwise
  /// every keystroke would wait again on accounts that publish no profile.
  final Set<String> lookedUpPubkeys;

  /// Which names [query] is still waiting for.
  final FollowListNameLookup nameLookup;

  /// Where the API's answer to [query] stands.
  final FollowListRemoteSearch remoteSearch;

  /// Whether a query is currently filtering the list.
  bool get isActive => query.isNotEmpty;

  /// Whether the results for [query] could still change.
  ///
  /// The names cached on this device are always read first. Names from the
  /// network are only requested when the API did not answer.
  bool get isSearching =>
      remoteSearch == FollowListRemoteSearch.pending ||
      nameLookup == FollowListNameLookup.cache ||
      (nameLookup == FollowListNameLookup.network &&
          remoteSearch != FollowListRemoteSearch.answered);

  /// Whether [query] can be answered on screen: the names on this device are
  /// read and the API has answered or will not.
  bool get _resultsReady =>
      nameLookup != FollowListNameLookup.cache &&
      remoteSearch != FollowListRemoteSearch.pending;

  /// The rows to show out of [pubkeys].
  ///
  /// Returns [pubkeys] untouched when no query is active, so a list nobody is
  /// searching pays nothing for this call. While a search runs, returns the
  /// last results shown, or the whole list before the first ones.
  List<String> visibleFrom(List<String> pubkeys) {
    if (query.isEmpty) return pubkeys;
    if (!_resultsReady || shownQuery != query) {
      if (shownQuery.isEmpty) return pubkeys;
      final inList = pubkeys.toSet();
      return matchOrder.where(inList.contains).toList();
    }

    final ranked = _rankedMatches(pubkeys);
    final matching = ranked.toSet();
    final placed = matchOrder.where(matching.contains).toList();
    final shown = placed.toSet();
    return [...placed, ...ranked.where((pubkey) => !shown.contains(pubkey))];
  }

  /// The matches for [query] in [pubkeys]: the API's, in its order, then the
  /// ones only this device found, strongest first and in list order within
  /// one strength.
  List<String> _rankedMatches(List<String> pubkeys) {
    final inList = pubkeys.toSet();
    final remote = remoteMatches.where(inList.contains).toList();
    final reported = remote.toSet();
    final needle = query.toLowerCase();
    final local = <(FollowListMatchStrength, int, String)>[];
    for (var i = 0; i < pubkeys.length; i++) {
      final pubkey = pubkeys[i];
      if (reported.contains(pubkey)) continue;
      final strength = _strengthOf(pubkey, needle);
      if (strength != null) local.add((strength, i, pubkey));
    }
    local.sort((a, b) {
      final byStrength = a.$1.index.compareTo(b.$1.index);
      return byStrength != 0 ? byStrength : a.$2.compareTo(b.$2);
    });
    return [...remote, for (final (_, _, pubkey) in local) pubkey];
  }

  FollowListMatchStrength? _strengthOf(String pubkey, String needle) {
    final strength =
        (searchTerms[pubkey] ?? FollowListSearchTerm.fallback(pubkey))
            .strengthFor(needle);
    if (strength != null) return strength;
    // Pubkeys are lowercase hex, so the lowercased needle compares directly —
    // this lets a pasted hex key find its row.
    if (pubkey.startsWith(needle)) return FollowListMatchStrength.pubkey;
    return null;
  }

  /// Create a copy with updated values.
  FollowListSearchState copyWith({
    String? query,
    List<String>? candidatePubkeys,
    Map<String, FollowListSearchTerm>? searchTerms,
    List<String>? remoteMatches,
    String? shownQuery,
    List<String>? matchOrder,
    Set<String>? lookedUpPubkeys,
    FollowListNameLookup? nameLookup,
    FollowListRemoteSearch? remoteSearch,
  }) {
    return FollowListSearchState(
      query: query ?? this.query,
      candidatePubkeys: candidatePubkeys ?? this.candidatePubkeys,
      searchTerms: searchTerms ?? this.searchTerms,
      remoteMatches: remoteMatches ?? this.remoteMatches,
      shownQuery: shownQuery ?? this.shownQuery,
      matchOrder: matchOrder ?? this.matchOrder,
      lookedUpPubkeys: lookedUpPubkeys ?? this.lookedUpPubkeys,
      nameLookup: nameLookup ?? this.nameLookup,
      remoteSearch: remoteSearch ?? this.remoteSearch,
    );
  }

  @override
  List<Object?> get props => [
    query,
    candidatePubkeys,
    searchTerms,
    remoteMatches,
    shownQuery,
    matchOrder,
    lookedUpPubkeys,
    nameLookup,
    remoteSearch,
  ];
}
