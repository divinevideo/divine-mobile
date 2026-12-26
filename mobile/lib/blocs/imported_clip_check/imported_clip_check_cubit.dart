// ABOUTME: Cubit that checks library clips imported before the camera proof
// ABOUTME: was asked for, when the user picks them to make something with.

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/video_clip_import_service.dart';

/// Whether picked clips are being checked.
enum ImportedClipCheckStatus { idle, checking }

/// How an [ImportedClipCheckCubit.check] ended.
class ImportedClipCheckOutcome extends Equatable {
  /// Creates an [ImportedClipCheckOutcome].
  const ImportedClipCheckOutcome({
    required this.clips,
    this.withoutProof = const [],
    this.unchecked = const [],
  });

  /// The clips to use, in the order given. One that now plays the file its
  /// post was uploaded with replaces the clip that was picked.
  final List<DivineVideoClip> clips;

  /// The picked clips nothing shows were shot with the Divine camera.
  final List<DivineVideoClip> withoutProof;

  /// The picked clips that could not be checked right now.
  final List<DivineVideoClip> unchecked;

  /// Whether every picked clip may be used.
  bool get isAllowed => withoutProof.isEmpty && unchecked.isEmpty;

  @override
  List<Object?> get props => [clips, withoutProof, unchecked];
}

/// Checks picked library clips with [VideoClipImportService.checkImportedClip].
class ImportedClipCheckCubit extends Cubit<ImportedClipCheckStatus>
    with CloseGuardedEmit<ImportedClipCheckStatus> {
  /// Creates an [ImportedClipCheckCubit]. [importService] is asked for only
  /// when a clip has to be checked, which most picks never need.
  ImportedClipCheckCubit({
    required VideoClipImportService Function() importService,
  }) : _importService = importService,
       super(ImportedClipCheckStatus.idle);

  final VideoClipImportService Function() _importService;

  /// Whether [clip] has to be checked before it is used.
  static bool needsCheck(DivineVideoClip clip) =>
      VideoClipImportService.needsCheck(clip);

  /// Checks those of [clips] that need it.
  ///
  /// Returns null when a check is already running.
  Future<ImportedClipCheckOutcome?> check(List<DivineVideoClip> clips) async {
    if (state == ImportedClipCheckStatus.checking) return null;
    emit(ImportedClipCheckStatus.checking);

    try {
      final service = _importService();
      final results = await Future.wait([
        for (final clip in clips) _check(service, clip),
      ]);
      return ImportedClipCheckOutcome(
        clips: [
          for (final (_, result) in results)
            if (result case VideoClipImportSuccess(:final clip)) clip,
        ],
        withoutProof: [
          for (final (clip, result) in results)
            if (result case VideoClipImportFailure(
              reason: VideoClipImportFailureReason.noCameraProof,
            ))
              clip,
        ],
        unchecked: [
          for (final (clip, result) in results)
            if (result
                case VideoClipImportFailure(
                  :final reason,
                )
                when reason != VideoClipImportFailureReason.noCameraProof)
              clip,
        ],
      );
    } finally {
      emitIfOpen(ImportedClipCheckStatus.idle);
    }
  }

  Future<(DivineVideoClip, VideoClipImportResult)> _check(
    VideoClipImportService service,
    DivineVideoClip clip,
  ) async {
    try {
      return (clip, await service.checkImportedClip(clip));
    } catch (error, stackTrace) {
      if (!isClosed) addError(error, stackTrace);
      return (
        clip,
        const VideoClipImportFailure(
          VideoClipImportFailureReason.cameraProofUnknown,
        ),
      );
    }
  }
}
