// ABOUTME: BLoC for fetching and managing video categories from Funnelcake API
// ABOUTME: Handles loading categories list and videos within a selected category

import 'package:categories_repository/categories_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart';

part 'categories_event.dart';
part 'categories_state.dart';

/// BLoC for video categories.
///
/// Fetches the category list via [CategoriesRepository.watchCategoriesCached]
/// so cached categories render immediately across app starts while a live
/// refresh runs in the background. Also manages loading videos for a selected
/// category with pagination.
class CategoriesBloc extends Bloc<CategoriesEvent, CategoriesState> {
  CategoriesBloc({
    required CategoriesRepository categoriesRepository,
    ContentBlocklistRepository? contentBlocklistRepository,
    this.currentUserPubkey,
  }) : _categoriesRepository = categoriesRepository,
       _blocklistRepository = contentBlocklistRepository,
       super(const CategoriesState()) {
    on<CategoriesLoadRequested>(_onLoadRequested);
    on<CategorySelected>(_onCategorySelected);
    on<CategoryVideosLoadMore>(_onLoadMore);
    on<CategoryVideosSortChanged>(_onSortChanged);
    on<CategoryDeselected>(_onDeselected);
    on<CategoriesBlocklistChanged>(_onBlocklistChanged);
    on<CategoriesContentPreferencesChanged>(_onContentPreferencesChanged);
  }

  final CategoriesRepository _categoriesRepository;
  final ContentBlocklistRepository? _blocklistRepository;
  final String? currentUserPubkey;

  static const _maxRecommendationPagesPerLoad = 3;
  int _selectionVersion = 0;

  Future<void> _onLoadRequested(
    CategoriesLoadRequested event,
    Emitter<CategoriesState> emit,
  ) async {
    if (state.categoriesStatus == CategoriesStatus.loading ||
        state.isRefreshing) {
      return;
    }

    if (state.categories.isEmpty) {
      emit(state.copyWith(categoriesStatus: CategoriesStatus.loading));
    } else {
      emit(state.copyWith(isRefreshing: true));
    }

    // The cache stream surfaces every failure through [onError], so all error
    // handling lives there rather than in an outer try/catch.
    await emit.forEach<CacheResult<List<VideoCategory>>>(
      _categoriesRepository.watchCategoriesCached(),
      onData: (result) => state.copyWith(
        categoriesStatus: CategoriesStatus.loaded,
        categories: result.data,
        isRefreshing: result.isStale,
      ),
      onError: (error, stackTrace) {
        addError(error, stackTrace);
        return state.copyWith(
          categoriesStatus: state.categories.isEmpty
              ? CategoriesStatus.error
              : CategoriesStatus.loaded,
          isRefreshing: false,
        );
      },
    );
  }

  Future<void> _onCategorySelected(
    CategorySelected event,
    Emitter<CategoriesState> emit,
  ) async {
    final version = ++_selectionVersion;
    final keepVideos =
        state.selectedCategory == event.category &&
        state.videosStatus == CategoriesVideosStatus.loaded;
    emit(
      state.copyWith(
        selectedCategory: event.category,
        videosStatus: keepVideos
            ? CategoriesVideosStatus.loaded
            : CategoriesVideosStatus.loading,
        videos: keepVideos ? state.videos : const [],
        hasMoreVideos: !keepVideos || state.hasMoreVideos,
        isLoadingMore: false,
        isRefreshingVideos: keepVideos,
        clearRecommendationCursor: !keepVideos,
      ),
    );
    await _loadVideosForSelection(
      emit: emit,
      category: event.category,
      sortOrder: state.sortOrder,
      version: version,
    );
  }

  Future<void> _onLoadMore(
    CategoryVideosLoadMore event,
    Emitter<CategoriesState> emit,
  ) async {
    if (state.selectedCategory == null ||
        !state.hasMoreVideos ||
        state.isLoadingMore ||
        state.isRefreshingVideos ||
        state.videosStatus != CategoriesVideosStatus.loaded) {
      return;
    }

    final version = _selectionVersion;
    final category = state.selectedCategory!;
    final sortOrder = state.sortOrder;
    emit(state.copyWith(isLoadingMore: true));

    try {
      final isRanked = sortOrder == 'forYou';
      final page = isRanked
          ? await _loadRecommendedVideos(
              category,
              cursor: state.recommendationCursor,
              existingVideos: state.videos,
              isCurrent: () => version == _selectionVersion && !emit.isDone,
            )
          : await _categoriesRepository.getVideosForCategory(
              category: category.name,
              before: state.videos.lastOrNull?.createdAt,
              sort: _apiSortFor(sortOrder),
              platform: _platformFor(sortOrder),
            );

      if (version != _selectionVersion || emit.isDone) return;

      // Deduplicate
      final existingIds = state.videos.map((v) => v.id).toSet();
      final uniqueNew = _filterCurrentBlocks(page.videos)
          .where((v) => !existingIds.contains(v.id))
          .toList();

      emit(
        state.copyWith(
          videos: [...state.videos, ...uniqueNew],
          hasMoreVideos: page.hasMore,
          isLoadingMore: false,
          recommendationCursor: isRanked ? page.nextCursor : null,
          clearRecommendationCursor: isRanked && page.nextCursor == null,
        ),
      );
    } catch (error, stackTrace) {
      if (version != _selectionVersion || emit.isDone) return;
      addError(error, stackTrace);
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onSortChanged(
    CategoryVideosSortChanged event,
    Emitter<CategoriesState> emit,
  ) async {
    if (state.selectedCategory == null || state.sortOrder == event.sort) {
      return;
    }

    final version = ++_selectionVersion;
    final category = state.selectedCategory!;
    emit(
      state.copyWith(
        sortOrder: event.sort,
        videosStatus: CategoriesVideosStatus.loading,
        videos: const [],
        hasMoreVideos: true,
        isLoadingMore: false,
        isRefreshingVideos: false,
        clearRecommendationCursor: true,
      ),
    );
    await _loadVideosForSelection(
      emit: emit,
      category: category,
      sortOrder: event.sort,
      version: version,
    );
  }

  void _onDeselected(CategoryDeselected event, Emitter<CategoriesState> emit) {
    ++_selectionVersion;
    emit(
      state.copyWith(
        isLoadingMore: false,
        isRefreshingVideos: false,
        hasMoreVideos: false,
        clearSelectedCategory: true,
        videosStatus: CategoriesVideosStatus.initial,
        videos: const [],
        clearRecommendationCursor: true,
      ),
    );
  }

  Future<void> _loadVideosForSelection({
    required Emitter<CategoriesState> emit,
    required VideoCategory category,
    required String sortOrder,
    required int version,
  }) async {
    try {
      if (sortOrder == 'forYou') {
        final page = await _loadRecommendedVideos(
          category,
          isCurrent: () => version == _selectionVersion && !emit.isDone,
        );
        if (version != _selectionVersion || emit.isDone) return;
        final ranked = page.videos.isNotEmpty;
        final videos = ranked
            ? page.videos
            : (await _categoriesRepository.getVideosForCategory(
                category: category.name,
              )).videos;
        if (version != _selectionVersion || emit.isDone) return;
        emit(
          state.copyWith(
            videosStatus: CategoriesVideosStatus.loaded,
            videos: _filterCurrentBlocks(videos),
            hasMoreVideos: page.hasMore,
            isRefreshingVideos: false,
            recommendationCursor: page.nextCursor,
            clearRecommendationCursor: page.nextCursor == null,
          ),
        );
        return;
      }

      await for (final result
          in _categoriesRepository.watchVideosForCategoryCached(
            category: category.name,
            sort: _apiSortFor(sortOrder),
            platform: _platformFor(sortOrder),
            viewerPubkey: currentUserPubkey,
          )) {
        if (version != _selectionVersion || emit.isDone) return;
        if (result.isStale &&
            state.videosStatus == CategoriesVideosStatus.loaded) {
          // A manual refresh may already show several pages. Keep those pages
          // and their cursor metadata until the live first page arrives.
          emit(
            state.copyWith(
              videos: _filterCurrentBlocks(state.videos),
              isRefreshingVideos: true,
            ),
          );
          continue;
        }
        final videos = _filterCurrentBlocks(result.data.videos);
        // An empty snapshot has nothing to show; showing it would claim the
        // category is empty, and a failed refresh would leave that claim up.
        if (result.isStale && videos.isEmpty) continue;
        emit(
          state.copyWith(
            videosStatus: CategoriesVideosStatus.loaded,
            videos: videos,
            hasMoreVideos: result.data.hasMore,
            isRefreshingVideos: result.isStale,
          ),
        );
      }
    } catch (error, stackTrace) {
      if (version != _selectionVersion || emit.isDone) return;
      addError(error, stackTrace);
      emit(
        state.copyWith(
          videosStatus: state.videosStatus == CategoriesVideosStatus.loaded
              ? CategoriesVideosStatus.loaded
              : CategoriesVideosStatus.error,
          isRefreshingVideos: false,
        ),
      );
    }
  }

  List<VideoEvent> _filterCurrentBlocks(List<VideoEvent> videos) {
    return _blocklistRepository?.filterContent<VideoEvent>(
          videos,
          (video) => video.pubkey,
        ) ??
        videos;
  }

  Future<CategoryVideosPage> _loadRecommendedVideos(
    VideoCategory category, {
    required bool Function() isCurrent,
    String? cursor,
    List<VideoEvent> existingVideos = const [],
  }) async {
    const exhausted = CategoryVideosPage(videos: [], hasMore: false);
    final pubkey = currentUserPubkey;
    if (pubkey == null || pubkey.isEmpty) return exhausted;

    final existingKeys = existingVideos
        .map((video) => video.feedDedupKey)
        .toSet();
    var nextCursor = cursor;
    final requestedCursors = <String?>{};
    // A skipped page cannot advance the player and trigger another load.
    // Follow a few cursors now and leave further pages for the next swipe.
    for (var i = 0; i < _maxRecommendationPagesPerLoad; i++) {
      requestedCursors.add(nextCursor);
      final page = await _categoriesRepository.getRecommendedVideos(
        pubkey: pubkey,
        category: category.name,
        cursor: nextCursor,
      );
      if (!isCurrent()) return exhausted;
      final videos = _filterCurrentBlocks(page.videos)
          .where((video) => !existingKeys.contains(video.feedDedupKey))
          .toList();
      nextCursor = page.nextCursor;
      final hasMore =
          page.hasMore &&
          nextCursor != null &&
          nextCursor.isNotEmpty &&
          !requestedCursors.contains(nextCursor);
      if (videos.isNotEmpty || !hasMore) {
        return CategoryVideosPage(
          videos: videos,
          hasMore: hasMore,
          nextCursor: hasMore ? nextCursor : null,
        );
      }
    }
    return CategoryVideosPage(
      videos: const [],
      hasMore: true,
      nextCursor: nextCursor,
    );
  }

  void _onBlocklistChanged(
    CategoriesBlocklistChanged event,
    Emitter<CategoriesState> emit,
  ) {
    final pubkey = event.blockedPubkey;
    if (pubkey != null) {
      final filtered = state.videos.where((v) => v.pubkey != pubkey).toList();
      if (filtered.length != state.videos.length) {
        emit(state.copyWith(videos: filtered));
      }
      return;
    }

    final service = _blocklistRepository;
    if (service == null) return;

    final filtered = service.filterContent<VideoEvent>(
      state.videos,
      (video) => video.pubkey,
    );
    if (filtered.length != state.videos.length) {
      emit(state.copyWith(videos: filtered));
    }
  }

  /// Drops what the new preferences hide right away, so it goes even when the
  /// reload fails, then reloads for what they now allow.
  Future<void> _onContentPreferencesChanged(
    CategoriesContentPreferencesChanged event,
    Emitter<CategoriesState> emit,
  ) async {
    final category = state.selectedCategory;
    if (category == null) return;
    emit(
      state.copyWith(
        videos: _categoriesRepository.applyViewerFilters(state.videos),
      ),
    );
    await _onCategorySelected(CategorySelected(category), emit);
  }

  String _apiSortFor(String sortOrder) {
    return sortOrder == 'classic' ? 'loops' : sortOrder;
  }

  String? _platformFor(String sortOrder) {
    return sortOrder == 'classic' ? 'vine' : null;
  }
}
