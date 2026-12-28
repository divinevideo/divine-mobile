// ABOUTME: Published-video imports exposed to the share and information sheets.
// ABOUTME: The same title policy applies to the suggestion and the saved clip.

import 'package:characters/characters.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/subtitle_service.dart';
import 'package:text_sanitizer/text_sanitizer.dart';

/// Clip library operations for a published video, including archived Vines.
///
/// The caller checks the creator's remix consent before importing or reusing
/// a clip. The repository checks the source and its camera proof.
abstract interface class PublishedClipRepository {
  /// Saves [video] to the local library under the chosen title.
  Future<VideoClipImportResult> importToLibrary(
    models.VideoEvent video, {
    String? libraryTitle,
  });

  /// Finds a reusable clip, including an archived copy, if one exists.
  Future<DivineVideoClip?> findImportedClipOf(models.VideoEvent video);

  /// Restores a previously imported clip for a remix.
  Future<DivineVideoClip?> unarchiveImportedClip(DivineVideoClip clip);

  /// Suggests the title also used when an import has no explicit title.
  static String defaultLibraryTitleFor(
    models.VideoEvent video, {
    String? libraryTitle,
    DateTime? fallbackTime,
  }) {
    final explicit = _normalizedTitle(libraryTitle);
    if (explicit != null) return explicit;

    final title = _normalizedTitle(video.displayTitle);
    if (title != null) return title;

    final description = _normalizedTitle(video.displayContent);
    if (description != null) return description;

    final subtitle = _subtitleTitle(video.textTrackContent);
    if (subtitle != null) return subtitle;

    return _fallbackTitle(fallbackTime ?? DateTime.now());
  }

  static String? _subtitleTitle(String? textTrackContent) {
    if (textTrackContent == null || textTrackContent.trim().isEmpty) {
      return null;
    }
    final cues = SubtitleService.parseVtt(textTrackContent);
    for (final cue in cues) {
      final text = _normalizedTitle(cue.text);
      if (text != null) return text;
    }
    return null;
  }

  /// Caps an imported clip title, counting grapheme clusters rather than
  /// UTF-16 code units.
  ///
  /// Cutting by code unit splits a surrogate pair whenever the limit lands
  /// mid-emoji, leaving a lone surrogate that later throws
  /// `Invalid argument(s): string is not well-formed UTF-16` out of the text
  /// renderer — i.e. it makes us the source of the malformed text rather than
  /// the relay. Grapheme-cluster truncation also keeps combining marks
  /// attached to their base character.
  ///
  /// The incoming value is sanitized as well, because `_subtitleTitle` feeds
  /// this from `VideoEvent.textTrackContent` — the one source here that no
  /// model-level display boundary covers, since `SubtitleService.parseVtt`
  /// carries a relay-served cue through verbatim.
  static String? _normalizedTitle(String? value) {
    final trimmed = sanitizeUtf16OrNull(
      value,
    )?.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    final graphemes = trimmed.characters;
    if (graphemes.length <= 80) return trimmed;
    return '${graphemes.take(77).toString().trimRight()}...';
  }

  static String _fallbackTitle(DateTime time) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final local = time.toLocal();
    final month = months[local.month - 1];
    final hour12 = local.hour % 12 == 0 ? 12 : local.hour % 12;
    final minute = local.minute.toString().padLeft(2, '0');
    final marker = local.hour >= 12 ? 'PM' : 'AM';
    return 'Clip $month ${local.day}, $hour12:$minute $marker';
  }
}

sealed class VideoClipImportResult {
  const VideoClipImportResult();
}

final class VideoClipImportSuccess extends VideoClipImportResult {
  const VideoClipImportSuccess(this.clip, {this.alreadyInLibrary = false});

  final DivineVideoClip clip;

  /// Whether [clip] was in the library already, so nothing was added.
  final bool alreadyInLibrary;
}

final class VideoClipImportFailure extends VideoClipImportResult {
  const VideoClipImportFailure(this.reason);

  final VideoClipImportFailureReason reason;
}

enum VideoClipImportFailureReason {
  missingVideoUrl,
  unsupportedPlatform,
  downloadFailed,
  copyFailed,

  /// The copied file could not be probed for a duration, so it cannot be
  /// placed on a timeline.
  unreadableVideo,

  /// It could not be determined whether the received file is an already
  /// published post, so it is not known whom to credit.
  sourceLookupFailed,

  /// The received file is not the file of a published Vine post, so nothing
  /// shows where it came from.
  notArchivedVine,

  /// Nothing shows that the published video was shot with the Divine camera:
  /// its file fails the C2PA check and is not an archived Vine.
  noCameraProof,

  /// Whether the published video was shot with the Divine camera could not be
  /// checked, so the import fails closed.
  cameraProofUnknown,

  /// The footage's credited creator does not let others use it as a clip,
  /// either this post or any video of theirs.
  remixBlocked,

  /// Whether the footage's credited creator lets others use it as a clip could
  /// not be read, so the import fails closed.
  remixConsentUnknown,
  saveFailed,
}
