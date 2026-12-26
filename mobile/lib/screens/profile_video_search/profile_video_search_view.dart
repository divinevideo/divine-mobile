// ABOUTME: Search field and results grid for the videos of one profile.
// ABOUTME: Results are captioned with their titles, which they are found by.

import 'package:divine_ui/divine_ui.dart';
import 'package:feed_repository/feed_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/blocs/profile_video_search/profile_video_search_bloc.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/search_results/widgets/search_section_empty_state.dart';
import 'package:openvine/screens/search_results/widgets/search_section_error_state.dart';
import 'package:openvine/screens/search_results/widgets/search_section_initial_state.dart';
import 'package:openvine/screens/search_results/widgets/videos_section.dart';
import 'package:openvine/ui/adaptive_grid.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/safe_sliver_masonry_grid.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/semantics_announcement.dart';
import 'package:openvine/widgets/private_key_search_warning.dart';
import 'package:openvine/widgets/video_tile_transition/video_tile_origin.dart';
import 'package:rxdart/rxdart.dart';

const _logName = 'ProfileVideoSearchView';

/// Columns of the results grid on a phone, as in the main search.
const _compactColumns = 2;

/// Gap between the results' tiles, and around them.
const double _gridSpacing = 4;

/// The search screen below its bloc, which `ProfileVideoSearchPage` provides.
class ProfileVideoSearchView extends ConsumerWidget {
  /// Creates a [ProfileVideoSearchView].
  const ProfileVideoSearchView({
    required this.pubkey,
    required this.controller,
    super.key,
  });

  /// Whose videos are searched.
  final String pubkey;

  /// The text in the search field.
  final TextEditingController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen<int>(blocklistVersionProvider, (_, _) {
      context.read<ProfileVideoSearchBloc>().add(
        const ProfileVideoSearchVisibilityChanged(),
      );
    });
    return BlocListener<ProfileVideoSearchBloc, ProfileVideoSearchState>(
      listenWhen: (previous, current) =>
          current.hasNoMatches &&
          (!previous.hasNoMatches || previous.query != current.query),
      listener: (context, state) => announceDetached(
        context,
        context.l10n.searchNoResultsFound(state.query),
        description: 'announce empty profile video search',
        logName: _logName,
      ),
      child: Scaffold(
        backgroundColor: context.vineColors.surface,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              _SearchBar(controller: controller),
              ValueListenableBuilder(
                valueListenable: controller,
                builder: (context, value, _) => PrivateKeySearchWarning(
                  query: value.text,
                  padding: const .fromLTRB(16, 0, 16, 12),
                ),
              ),
              Expanded(
                child: Stack(
                  children: [
                    CustomScrollView(
                      keyboardDismissBehavior: .onDrag,
                      slivers: [
                        _Results(pubkey: pubkey),
                        const SliverBottomSafeArea(),
                      ],
                    ),
                    const Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      child: _MoreLoadingBar(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The back button and the search field, which takes the keyboard on opening.
class _SearchBar extends StatefulWidget {
  const _SearchBar({required this.controller});

  final TextEditingController controller;

  @override
  State<_SearchBar> createState() => _SearchBarState();
}

class _SearchBarState extends State<_SearchBar> {
  final _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focusNode.requestFocus();
    });
  }

  @override
  void dispose() {
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        spacing: 8,
        children: [
          DivineIconButton(
            icon: DivineIconName.caretLeft,
            type: DivineIconButtonType.secondary,
            size: DivineIconButtonSize.small,
            onPressed: context.safePop,
            semanticLabel: context.l10n.commonBack,
            semanticIdentifier: SemanticIds.searchBackButton,
          ),
          Expanded(
            child: DivineSearchBar(
              controller: widget.controller,
              focusNode: _focusNode,
              hintText: context.l10n.profileVideoSearchLabel,
              semanticIdentifier: SemanticIds.searchField,
              onChanged: (query) => context.read<ProfileVideoSearchBloc>().add(
                ProfileVideoSearchQueryChanged(query),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin bar over the results while more of them can still arrive.
class _MoreLoadingBar extends StatelessWidget {
  const _MoreLoadingBar();

  @override
  Widget build(BuildContext context) {
    final isShown = context.select(
      (ProfileVideoSearchBloc bloc) =>
          bloc.state.status == ProfileVideoSearchStatus.loading &&
          bloc.state.results.isNotEmpty,
    );
    if (!isShown) return const SizedBox.shrink();
    return DivineLinearProgressIndicator(
      minHeight: 2,
      semanticsLabel: context.l10n.searchVideosLoadingLabel,
    );
  }
}

/// What the search shows below its field, as one sliver.
class _Results extends StatelessWidget {
  const _Results({required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context) {
    final (status, query, videos) = context.select(
      (ProfileVideoSearchBloc bloc) =>
          (bloc.state.status, bloc.state.query, bloc.state.results),
    );
    if (query.isEmpty) return _Idle(pubkey: pubkey);
    return SliverMainAxisGroup(
      slivers: [
        if (videos.isNotEmpty) _ResultsGrid(videos: videos),
        switch (status) {
          ProfileVideoSearchStatus.loading when videos.isEmpty =>
            const _Loading(),
          ProfileVideoSearchStatus.success when videos.isEmpty =>
            SearchSectionEmptyState(query: query),
          // Below matches too: the videos that did not load may hold more.
          ProfileVideoSearchStatus.failure => SearchSectionErrorState(
            onRetry: () => context.read<ProfileVideoSearchBloc>().add(
              const ProfileVideoSearchStarted(),
            ),
          ),
          _ => const SliverToBoxAdapter(child: SizedBox.shrink()),
        },
      ],
    );
  }
}

/// Says whose videos are searched and what they are found by.
class _Idle extends ConsumerWidget {
  const _Idle({required this.pubkey});

  final String pubkey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOwnProfile = ref.watch(
      nostrSessionProvider.select(
        (session) => session.signedInPubkey == pubkey,
      ),
    );
    final name = ref
        .watch(userProfileReactiveProvider(pubkey))
        .value
        ?.bestDisplayName;
    final l10n = context.l10n;
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      sliver: SearchSectionInitialState(
        title: isOwnProfile
            ? l10n.profileVideoSearchOwnTitle
            : name == null
            ? l10n.profileVideoSearchLabel
            : l10n.profileVideoSearchTitle(name),
        subtitle: l10n.profileVideoSearchSubtitle,
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Center(
      child: DivineCircularProgressIndicator(
        color: VineTheme.vineGreen,
        semanticsLabel: context.l10n.searchVideosLoadingLabel,
      ),
    ),
  );
}

class _ResultsGrid extends StatelessWidget {
  const _ResultsGrid({required this.videos});

  final List<VideoEvent> videos;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.all(_gridSpacing),
      sliver: SafeSliverMasonryGrid(
        gridDelegate: AdaptiveMasonryColumns(
          layout: context.adaptiveLayout,
          compactColumns: _compactColumns,
        ),
        mainAxisSpacing: _gridSpacing,
        crossAxisSpacing: _gridSpacing,
        delegate: SliverChildBuilderDelegate(
          (context, index) => SearchVideoTile(
            video: videos[index],
            index: index,
            caption: _TileTitle(video: videos[index]),
            onTap: (captureOrigin) => runDetached(
              _openVideo(context, index, captureOrigin()),
              'open profile video search result',
              logName: _logName,
              category: LogCategory.ui,
            ),
          ),
          childCount: videos.length,
        ),
      ),
    );
  }

  Future<void> _openVideo(
    BuildContext context,
    int index,
    VideoTileOrigin? origin,
  ) async {
    final bloc = context.read<ProfileVideoSearchBloc>();
    await PooledFullscreenVideoFeedRouteData(
      video: videos[index].id,
      $extra: PooledFullscreenVideoFeedArgs(
        source: SearchViewSource(bloc.state.query),
        feedRepository: StreamFeedRepository(
          videos: bloc.stream.map((state) => state.results).startWith(videos),
        ),
        initialIndex: index,
        initialVideoId: videos[index].id,
        tileOrigin: origin,
        trafficSource: ViewTrafficSource.search,
      ),
    ).push<void>(context);
    // The player can delete the viewer's own video.
    bloc.addIfOpen(const ProfileVideoSearchVisibilityChanged());
  }
}

/// The title a result was found by, or its caption when it has none.
class _TileTitle extends StatelessWidget {
  const _TileTitle({required this.video});

  final VideoEvent video;

  @override
  Widget build(BuildContext context) {
    final title = (video.displayTitle ?? '').trim();
    return Text(
      title.isEmpty ? video.displayContent.trim() : title,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
    );
  }
}
