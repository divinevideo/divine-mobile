// ABOUTME: Lightweight Library state that cannot retain editor histories.
// ABOUTME: Full drafts are loaded separately when an action needs their content.

import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';

class DraftSummary extends Equatable {
  const DraftSummary({
    required this.id,
    required this.title,
    required this.lastModified,
    required this.publishStatus,
    required this.clipCount,
    this.coverThumbnailPath,
    this.seriesName,
    this.sourceDraftId,
    this.hasUnresolvedSeriesPart = false,
    this.hasPostTime = false,
    bool canAddToSeries = true,
  }) : _canAddToSeries = canAddToSeries;

  factory DraftSummary.fromDraft(DivineVideoDraft draft) => DraftSummary(
    id: draft.id,
    sourceDraftId: draft.sourceDraftId,
    title: draft.title,
    lastModified: draft.lastModified,
    publishStatus: draft.publishStatus,
    clipCount: draft.clips.length,
    canAddToSeries:
        draft.maxOutputDuration == null &&
        draft.seriesSelection == null &&
        draft.videoReplyContext == null &&
        draft.collabRoomId == null &&
        draft.sourceDraftId == null &&
        draft.publishedVideoEvent == null,
    hasPostTime: draft.scheduledAt != null,
    seriesName: switch (draft.seriesSelection) {
      ExistingVideoSeries(:final name) => name,
      NewVideoSeries(:final name) => name,
      null => null,
    },
    coverThumbnailPath: draft.coverThumbnailPath,
  );

  final String id;
  final String? sourceDraftId;
  final String title;
  final DateTime lastModified;
  final PublishStatus publishStatus;
  final int clipCount;
  final String? coverThumbnailPath;
  final String? seriesName;

  /// Editing could replace the exact file used by an unconfirmed episode.
  final bool hasUnresolvedSeriesPart;

  /// Whether the draft is to go out at a set time.
  final bool hasPostTime;
  final bool _canAddToSeries;

  /// Internal upload rows are retained only for a retry of their parent.
  bool get isSeriesPart => isSeriesPartDraftId(id, sourceDraftId);

  bool get canAddToSeries =>
      _canAddToSeries &&
      seriesName == null &&
      id != VideoEditorConstants.autoSaveId &&
      clipCount > 0 &&
      publishStatus == PublishStatus.draft;

  /// A Home reminder must open an ordinary editable draft, without a
  /// scheduled post, an active series upload or a special editor context.
  bool get canResumeFromReminder =>
      canAddToSeries && !hasUnresolvedSeriesPart && !hasPostTime;

  bool get isLocalOnly => publishStatus == PublishStatus.localOnly;

  bool get canPost =>
      clipCount > 0 && !isLocalOnly && publishStatus != PublishStatus.published;

  @override
  List<Object?> get props => [
    id,
    sourceDraftId,
    title,
    lastModified,
    publishStatus,
    clipCount,
    coverThumbnailPath,
    seriesName,
    hasUnresolvedSeriesPart,
    hasPostTime,
    canAddToSeries,
  ];
}
