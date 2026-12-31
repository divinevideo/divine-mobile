part of 'video_editor_sticker_bloc.dart';

/// Base event for video editor sticker actions.
sealed class VideoEditorStickerEvent extends Equatable {
  const VideoEditorStickerEvent();

  @override
  List<Object?> get props => [];
}

/// Load stickers from assets, resolving descriptions for [localeCode].
class VideoEditorStickerLoad extends VideoEditorStickerEvent {
  const VideoEditorStickerLoad(this.localeCode);

  /// BCP-47 language code of the active locale (e.g. `en`, `de`).
  final String localeCode;

  @override
  List<Object?> get props => [localeCode];
}

/// The picker is opening: forget the last search and read the stickers used
/// last again.
class VideoEditorStickerPickerOpened extends VideoEditorStickerEvent {
  const VideoEditorStickerPickerOpened();
}

/// [sticker] was put on the video.
///
/// It is among the recent stickers from the next
/// [VideoEditorStickerPickerOpened] on, so the picker does not rearrange
/// itself while it closes. A supporter pack sticker never becomes a recent one.
class VideoEditorStickerUsed extends VideoEditorStickerEvent {
  const VideoEditorStickerUsed(this.sticker);

  final StickerData sticker;

  @override
  List<Object?> get props => [sticker];
}

/// Show the stickers of [mode]: the still ones or the animated ones.
class VideoEditorStickerModeChanged extends VideoEditorStickerEvent {
  const VideoEditorStickerModeChanged(this.mode);

  final VideoEditorStickerMode mode;

  @override
  List<Object?> get props => [mode];
}

/// Search/filter stickers by query.
class VideoEditorStickerSearch extends VideoEditorStickerEvent {
  const VideoEditorStickerSearch(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}
