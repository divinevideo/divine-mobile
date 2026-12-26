// ABOUTME: Search field plus filtered user list for followers/following screens
// ABOUTME: Reads the query from FollowListSearchBloc and renders the matches

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/follow_list_search/follow_list_search_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/private_key_search_warning.dart';

/// Builds the row rendered for [pubkey] at [index] in a follow list.
typedef FollowListItemBuilder = Widget Function(
  BuildContext context,
  String pubkey,
  int index,
);

/// A pull-to-refresh user list with the design's search field pinned above it.
///
/// Expects an ambient [FollowListSearchBloc] and a non-empty [pubkeys]. The
/// screen keeps ownership of the list and of its own "nobody follows you yet"
/// empty state; this widget only narrows what is shown to the query matches.
class SearchableFollowList extends StatefulWidget {
  /// Creates the searchable list.
  const SearchableFollowList({
    required this.pubkeys,
    required this.itemBuilder,
    required this.onRefresh,
    this.isRefreshing = false,
    super.key,
  });

  /// The full, already blocklist-filtered list to render and search.
  final List<String> pubkeys;

  /// Builds one row of the list.
  final FollowListItemBuilder itemBuilder;

  /// Invoked when the user pulls to refresh.
  final Future<void> Function() onRefresh;

  /// Whether the screen is refreshing [pubkeys] in the background.
  ///
  /// Shown by the same bar as a running search, so the screen never has two
  /// progress bars at once.
  final bool isRefreshing;

  @override
  State<SearchableFollowList> createState() => _SearchableFollowListState();
}

class _SearchableFollowListState extends State<SearchableFollowList> {
  final _controller = TextEditingController();
  late List<String> _visiblePubkeys;
  late Map<String, int> _indexByPubkey;

  @override
  void initState() {
    super.initState();
    _setVisiblePubkeys(widget.pubkeys);
  }

  void _setVisiblePubkeys(List<String> pubkeys) {
    _visiblePubkeys = pubkeys;
    _indexByPubkey = {
      for (var i = 0; i < pubkeys.length; i++) pubkeys[i]: i,
    };
  }

  @override
  void didUpdateWidget(SearchableFollowList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // A refresh can add rows while a query is on screen. The BLoC resolves
    // names for the list it was handed with the query, so without this the new
    // rows could only ever match their generated fallback name.
    if (!listEquals(oldWidget.pubkeys, widget.pubkeys)) {
      _setVisiblePubkeys(
        context.read<FollowListSearchBloc>().state.visibleFrom(widget.pubkeys),
      );
      if (_controller.text.isNotEmpty) {
        _onQueryChanged(_controller.text);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onQueryChanged(String query) {
    context.read<FollowListSearchBloc>().add(
      FollowListSearchQueryChanged(query, widget.pubkeys),
    );
  }

  void _syncVisiblePubkeys(FollowListSearchState state) {
    final visible = state.visibleFrom(widget.pubkeys);
    if (listEquals(visible, _visiblePubkeys)) return;
    setState(() => _setVisiblePubkeys(visible));
  }

  /// Whether [state] puts the no-results copy on screen.
  ///
  /// Only a finished search may say so: while names or the API's answer are
  /// still loading, an empty list is not an answer yet.
  bool _showsNoMatches(FollowListSearchState state) =>
      state.isActive &&
      !state.isSearching &&
      state.visibleFrom(widget.pubkeys).isEmpty;

  void _announceNoMatches(FollowListSearchState state) {
    announceDetached(
      context,
      context.l10n.searchNoResultsFound(state.query),
      description: 'announce empty follow search',
      logName: 'SearchableFollowList',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const .symmetric(horizontal: 16),
          child: DivineSearchBar(
            controller: _controller,
            hintText: context.l10n.exploreSearchHint,
            onChanged: _onQueryChanged,
          ),
        ),
        ValueListenableBuilder(
          valueListenable: _controller,
          builder: (context, value, _) => PrivateKeySearchWarning(
            query: value.text,
            padding: const .fromLTRB(16, 12, 16, 0),
          ),
        ),
        Expanded(
          child: Stack(
            children: [
              BlocListener<FollowListSearchBloc, FollowListSearchState>(
                listenWhen: (previous, current) =>
                    !_showsNoMatches(previous) && _showsNoMatches(current),
                listener: (context, state) => _announceNoMatches(state),
                child: BlocConsumer<FollowListSearchBloc, FollowListSearchState>(
                  listener: (context, state) => _syncVisiblePubkeys(state),
                  builder: (context, state) {
                    return RefreshIndicator(
                      color: VineTheme.onPrimary,
                      backgroundColor: VineTheme.vineGreen,
                      onRefresh: widget.onRefresh,
                      // Wraps the empty cases too: a stale list is exactly when
                      // a user reaches for pull-to-refresh, and losing the
                      // gesture there would strand them until they clear the
                      // field.
                      child: _visiblePubkeys.isNotEmpty
                          ? ListView.builder(
                              itemCount: _visiblePubkeys.length,
                              // Keyed by pubkey so a row that moves keeps its
                              // element, and with it the profile it has loaded.
                              findChildIndexCallback: (key) =>
                                  key is ValueKey<String>
                                  ? _indexByPubkey[key.value]
                                  : null,
                              itemBuilder: (context, index) {
                                final pubkey = _visiblePubkeys[index];
                                return KeyedSubtree(
                                  key: ValueKey(pubkey),
                                  child: widget.itemBuilder(
                                    context,
                                    pubkey,
                                    index,
                                  ),
                                );
                              },
                            )
                          : _EmptyResults(
                              // The bar along the top already shows a running
                              // search.
                              child: state.isSearching
                                  ? null
                                  : Text(
                                      context.l10n.searchNoResultsFound(
                                        state.query,
                                      ),
                                      textAlign: TextAlign.center,
                                      style: VineTheme.bodyMediumFont(
                                        color: context.vineColors.secondaryText,
                                      ),
                                    ),
                            ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: _ListProgress(isRefreshing: widget.isRefreshing),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A thin bar along the top of the list while a search is still running or
/// the list is refreshing.
///
/// Drawn over the list rather than above it, so the rows do not shift when it
/// appears.
class _ListProgress extends StatelessWidget {
  const _ListProgress({required this.isRefreshing});

  final bool isRefreshing;

  @override
  Widget build(BuildContext context) {
    final isSearching = context.select(
      (FollowListSearchBloc bloc) =>
          bloc.state.isActive && bloc.state.isSearching,
    );
    if (!isSearching && !isRefreshing) return const SizedBox.shrink();
    return DivineLinearProgressIndicator(
      minHeight: 2,
      semanticsLabel: isSearching
          ? context.l10n.searchPeopleLoadingLabel
          : context.l10n.commonLoading,
    );
  }
}

/// Centers [child] in the space where results would be.
///
/// Holds the no-results copy once a search has finished, and nothing while it
/// is still running.
class _EmptyResults extends StatelessWidget {
  const _EmptyResults({this.child});

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    // Scrollable rather than a bare Center so the enclosing RefreshIndicator
    // still has a gesture to attach to when nothing matches.
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(padding: const EdgeInsets.all(24), child: child),
          ),
        ),
      ),
    );
  }
}
