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
    this.searchQuery = '',
    this.mode = VideoEditorStickerMode.still,
  });

  /// The list of stickers to display (filtered if search is active), in the
  /// version [mode] shows.
  final List<StickerData> stickers;

  /// The full, unfiltered catalog backing search; [stickers] is derived from
  /// it whenever the query or the [mode] changes. A sticker that also comes
  /// animated carries its `animation` here in either mode.
  final List<StickerData> allStickers;

  /// The current search query, empty if no search is active.
  final String searchQuery;

  /// Which version of the stickers [stickers] holds.
  final VideoEditorStickerMode mode;

  /// Whether any sticker comes animated, and so whether there is a [mode] to
  /// choose.
  bool get offersAnimated =>
      allStickers.any((sticker) => sticker.animation != null);

  bool get hasSearchQuery => searchQuery.isNotEmpty;

  bool get isEmpty => stickers.isEmpty;

  @override
  List<Object?> get props => [stickers, allStickers, searchQuery, mode];
}

/// Error loading stickers.
class VideoEditorStickerError extends VideoEditorStickerState {
  const VideoEditorStickerError();
}
