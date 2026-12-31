import 'package:collection/collection.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart'
    show LocalizedText, StickerCategory, StickerData, StickerPackData;
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';
import 'package:openvine/repositories/sticker_repository.dart';
import 'package:openvine/utils/local_search.dart';
import 'package:unified_logger/unified_logger.dart';

part 'video_editor_sticker_event.dart';
part 'video_editor_sticker_state.dart';

/// BLoC for managing sticker selection in the video editor.
///
/// Handles:
/// - Loading stickers from the repository
/// - Finding stickers by a search query, typos forgiven
/// - Keeping the stickers used last
/// - Switching between the still and the animated stickers
class VideoEditorStickerBloc
    extends Bloc<VideoEditorStickerEvent, VideoEditorStickerState> {
  VideoEditorStickerBloc({
    required this.stickerRepository,
    required this.onPrecacheStickers,
    this.recentStickersRepository,
  }) : super(const VideoEditorStickerInitial()) {
    on<VideoEditorStickerLoad>(_onLoad);
    on<VideoEditorStickerPickerOpened>(_onPickerOpened);
    on<VideoEditorStickerUsed>(_onUsed);
    on<VideoEditorStickerSearch>(_onSearch);
    on<VideoEditorStickerModeChanged>(_onModeChanged);
  }

  /// Maximum number of stickers to precache on initial load.
  static const maxPrecacheCount = 18;

  /// Loads the sticker catalog from bundled assets.
  final StickerRepository stickerRepository;

  /// Keeps the stickers used last, or `null` for a picker without them.
  final RecentStickersRepository? recentStickersRepository;

  /// Called after stickers are loaded for precaching.
  final Function(List<StickerData> stickers) onPrecacheStickers;

  Future<void> _onLoad(
    VideoEditorStickerLoad event,
    Emitter<VideoEditorStickerState> emit,
  ) async {
    emit(const VideoEditorStickerLoading());

    try {
      final stickers = await stickerRepository.loadStickers(event.localeCode);

      Log.debug(
        '🌟 Loaded ${stickers.length} stickers',
        name: 'VideoEditorStickerBloc',
        category: LogCategory.video,
      );

      final loaded = _loaded(stickers);
      emit(loaded);
      onPrecacheStickers(
        {...loaded.recent, ...loaded.stickers}.take(maxPrecacheCount).toList(),
      );
    } catch (e, stackTrace) {
      // Matrix-YES: every failure path here is a build/asset invariant —
      // missing bundled asset (FlutterError), corrupt JSON (FormatException),
      // or shape-mismatch cast (TypeError). Bundled assets ship inside the
      // IPA/APK so runtime PlatformException is essentially impossible.
      addError(Reportable(e, context: '_onLoad'), stackTrace);
      Log.error(
        '🌟 Failed to load stickers: $e',
        name: 'VideoEditorStickerBloc',
        category: LogCategory.video,
      );
      emit(const VideoEditorStickerError());
    }
  }

  void _onPickerOpened(
    VideoEditorStickerPickerOpened event,
    Emitter<VideoEditorStickerState> emit,
  ) {
    final currentState = state;
    if (currentState is! VideoEditorStickerLoaded) return;

    emit(_loaded(currentState.allStickers, mode: currentState.mode));
  }

  Future<void> _onUsed(
    VideoEditorStickerUsed event,
    Emitter<VideoEditorStickerState> emit,
  ) async {
    if (event.sticker.packData != StickerPackData.fallback) return;
    final assetPath = event.sticker.assetPath;
    if (assetPath == null) return;
    try {
      await recentStickersRepository?.remember(assetPath);
    } on Exception catch (e, stackTrace) {
      // The sticker is on the video all the same; it is only not offered
      // first the next time.
      addError(e, stackTrace);
    }
  }

  void _onSearch(
    VideoEditorStickerSearch event,
    Emitter<VideoEditorStickerState> emit,
  ) {
    final currentState = state;
    if (currentState is! VideoEditorStickerLoaded) return;

    emit(
      _loaded(
        currentState.allStickers,
        query: event.query.trim().toLowerCase(),
        mode: currentState.mode,
      ),
    );
  }

  void _onModeChanged(
    VideoEditorStickerModeChanged event,
    Emitter<VideoEditorStickerState> emit,
  ) {
    final currentState = state;
    if (currentState is! VideoEditorStickerLoaded) return;

    emit(
      _loaded(
        currentState.allStickers,
        query: currentState.searchQuery,
        mode: event.mode,
      ),
    );
  }

  /// The stickers of [allStickers] that [query] finds, in the version [mode]
  /// shows, and those used last.
  VideoEditorStickerLoaded _loaded(
    List<StickerData> allStickers, {
    String query = '',
    VideoEditorStickerMode mode = VideoEditorStickerMode.still,
  }) {
    // Keep pack previews separate from every free selection path, including
    // search and a recent sticker remembered before membership expired.
    final originals = allStickers
        .where((s) => s.packData == StickerPackData.fallback)
        .toList();
    return VideoEditorStickerLoaded(
      stickers: [
        for (final sticker
            in query.isEmpty ? originals : _find(query, originals))
          ?_inMode(sticker, mode),
      ],
      allStickers: allStickers,
      recent: [
        for (final assetPath
            in recentStickersRepository?.assetPaths ?? const <String>[])
          for (final sticker in originals)
            if (sticker.assetPath == assetPath) ?_inMode(sticker, mode),
      ],
      searchQuery: query,
      mode: mode,
    );
  }

  /// [sticker] in the version [mode] shows, or `null` when it has none.
  StickerData? _inMode(StickerData sticker, VideoEditorStickerMode mode) =>
      switch (mode) {
        VideoEditorStickerMode.still => sticker.still,
        VideoEditorStickerMode.animated =>
          sticker.animation == null ? null : sticker,
      };

  /// The stickers [query] finds by the name they have in the app's language,
  /// or, ranked lower, by their English one and their tags.
  List<StickerData> _find(String query, List<StickerData> stickers) =>
      rankLocalSearch(query, [
        for (final sticker in stickers)
          LocalSearchEntry(
            item: sticker,
            name: sticker.description.values.entries
                .firstWhere(
                  (name) => name.key != LocalizedText.fallbackLocaleCode,
                  orElse: () => MapEntry(
                    LocalizedText.fallbackLocaleCode,
                    sticker.description.fallback,
                  ),
                )
                .value,
            keywords: [sticker.description.fallback, ...sticker.tags],
          ),
      ], nearMissesAsFallback: true);
}
