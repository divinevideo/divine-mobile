part of 'video_editor_sticker_bloc.dart';

/// Which version of the stickers the picker shows.
enum VideoEditorStickerMode {
  /// The still images.
  still,

  /// The moving versions of the stickers that have one.
  animated,
}

/// State for video editor sticker bloc.
sealed class VideoEditorStickerState extends Equatable {
  const VideoEditorStickerState();

  @override
  List<Object?> get props => [];
}

/// Initial state before stickers are loaded.
class VideoEditorStickerInitial extends VideoEditorStickerState {
  const VideoEditorStickerInitial();
}

/// Stickers are being loaded.
class VideoEditorStickerLoading extends VideoEditorStickerState {
  const VideoEditorStickerLoading();
}

/// Stickers loaded successfully.
class VideoEditorStickerLoaded extends VideoEditorStickerState {
  const VideoEditorStickerLoaded({
    required this.stickers,
    required this.allStickers,
    this.recent = const [],
    this.searchQuery = '',
    this.mode = VideoEditorStickerMode.still,
  });

  /// The list of stickers to display, in the version [mode] shows: all of them
  /// in catalog order, or what [searchQuery] finds, the best match first.
  final List<StickerData> stickers;

  /// The full, unfiltered catalog backing search; [stickers] is derived from
  /// it whenever the query or the [mode] changes. A sticker that also comes
  /// animated carries its `animation` here in either mode.
  final List<StickerData> allStickers;

  /// Additional packs are previewable separately from Divine Originals.
  Map<StickerPackData, List<StickerData>> get supporterPacks => allStickers
      .where((s) => s.packData != StickerPackData.fallback)
      .groupListsBy((s) => s.packData);

  /// The stickers used last, newest first, in the version [mode] shows; empty
  /// where they are not kept.
  final List<StickerData> recent;

  /// The current search query, empty if no search is active.
  final String searchQuery;

  /// Which version of the stickers [stickers] holds.
  final VideoEditorStickerMode mode;

  /// Whether any sticker comes animated, and so whether there is a [mode] to
  /// choose.
  bool get offersAnimated =>
      allStickers.any((sticker) => sticker.animation != null);

  /// [stickers] by category, in the order of [StickerCategory.values], without
  /// the categories that have none.
  Map<StickerCategory, List<StickerData>> get sections => {
    for (final category in StickerCategory.values)
      if ([...stickers.where((sticker) => sticker.category == category)]
          case final inCategory when inCategory.isNotEmpty)
        category: inCategory,
  };

  bool get hasSearchQuery => searchQuery.isNotEmpty;

  bool get isEmpty => stickers.isEmpty;

  @override
  List<Object?> get props => [
    stickers,
    allStickers,
    recent,
    searchQuery,
    mode,
  ];
}

/// Error loading stickers.
class VideoEditorStickerError extends VideoEditorStickerState {
  const VideoEditorStickerError();
}
