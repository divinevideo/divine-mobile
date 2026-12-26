// ABOUTME: Downloads the full-size file of every animated sticker the editor
// ABOUTME: canvas shows, and tells which ones are here and which ones failed.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/utils/animated_sticker.dart';

/// Which animated stickers of the canvas have their full-size file.
class AnimatedStickersState extends Equatable {
  const AnimatedStickersState({
    this.keptPaths = const {},
    this.downloading = const {},
    this.failed = const {},
  });

  /// Where the file of each sticker is, for those that have theirs.
  final Map<StickerData, String> keptPaths;

  /// The stickers whose file is on its way.
  final Set<StickerData> downloading;

  /// The stickers whose last download failed.
  final Set<StickerData> failed;

  @override
  List<Object> get props => [keptPaths, downloading, failed];
}

/// Keeps the file of each animated sticker as soon as it is on the canvas, so
/// a failed download shows in the editor and the export finds them all here.
class AnimatedStickersCubit extends Cubit<AnimatedStickersState>
    with CloseGuardedEmit<AnimatedStickersState> {
  AnimatedStickersCubit() : super(const AnimatedStickersState());

  /// Downloads the file of [sticker] unless it is here or on its way.
  ///
  /// Does nothing for a sticker that holds still, and in a build that does not
  /// know where to download the moving ones.
  Future<void> keep(StickerData sticker) async {
    if (animatedStickerUrl(sticker) == null ||
        state.keptPaths.containsKey(sticker) ||
        state.downloading.contains(sticker)) {
      return;
    }
    emit(
      AnimatedStickersState(
        keptPaths: state.keptPaths,
        downloading: {...state.downloading, sticker},
        failed: state.failed.difference({sticker}),
      ),
    );
    try {
      final file = await keepAnimatedSticker(sticker);
      emitIfOpen(
        AnimatedStickersState(
          keptPaths: {...state.keptPaths, sticker: file.path},
          downloading: state.downloading.difference({sticker}),
          failed: state.failed,
        ),
      );
    } catch (error, stackTrace) {
      if (isClosed) return;
      addError(error, stackTrace);
      emitIfOpen(
        AnimatedStickersState(
          keptPaths: state.keptPaths,
          downloading: state.downloading.difference({sticker}),
          failed: {...state.failed, sticker},
        ),
      );
    }
  }

  /// Downloads again every file that failed.
  Future<void> retryFailed() => Future.wait(state.failed.map(keep));
}
