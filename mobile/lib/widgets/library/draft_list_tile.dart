// ABOUTME: A Library draft row shared by draft actions and pickers.
// ABOUTME: Shows the current series choice without decoding the composition.

import 'package:divine_ui/divine_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/draft_summary.dart';
import 'package:openvine/widgets/library/draft_status_badge.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';
import 'package:openvine/widgets/video_clip/video_clip_hero.dart';

String _formatDraftSubtitle(BuildContext context, DateTime lastModified) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final date = DateFormat.yMMMEd(locale).format(lastModified);
  final time = MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(lastModified),
    alwaysUse24HourFormat: MediaQuery.of(context).alwaysUse24HourFormat,
  );
  return '$date $time';
}

/// List tile widget displaying a single draft.
class DraftListTile extends StatelessWidget {
  /// Creates a draft list tile.
  const DraftListTile({
    required this.draft,
    this.onTap,
    this.onOpenMore,
    this.trailing,
    this.showSeries = false,
    this.enableShrink = false,
    super.key,
  });

  /// The draft to display.
  final DraftSummary draft;

  /// Callback when the tile is tapped.
  final VoidCallback? onTap;

  /// Callback when more options button is tapped.
  final VoidCallback? onOpenMore;

  /// Whether the standalone Library can show the saved series choice.
  final bool showSeries;

  /// Selection indicator used in the draft picker.
  final Widget? trailing;

  /// Whether to enable compact mode for bottom sheet usage.
  final bool enableShrink;

  static const double _placeholderIconSize = 16;

  @override
  Widget build(BuildContext context) {
    final thumbnailPath = draft.coverThumbnailPath;
    final date = _formatDraftSubtitle(context, draft.lastModified);
    final series = showSeries ? draft.seriesName : null;
    final isAutosaveDraft = draft.id == VideoEditorConstants.autoSaveId;

    return ListTile(
      onTap: onTap,
      minTileHeight: enableShrink ? null : 72,
      contentPadding: EdgeInsetsDirectional.fromSTEB(
        enableShrink ? 0 : 16,
        0,
        10,
        0,
      ),
      leading: Container(
        width: 40,
        height: 40,
        decoration: ShapeDecoration(
          color: context.vineColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        foregroundDecoration: ShapeDecoration(
          shape: RoundedRectangleBorder(
            side: BorderSide(color: context.vineColors.disabled),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: thumbnailPath != null
              ? ClipThumbnailImage(
                  path: thumbnailPath,
                  fit: BoxFit.cover,
                  placeholder: VideoClipThumbnailPlaceholder(
                    seed: draft.id,
                    icon: DivineIconName.filmSlate,
                    iconSize: _placeholderIconSize,
                  ),
                )
              : VideoClipThumbnailPlaceholder(
                  seed: draft.id,
                  icon: DivineIconName.filmSlate,
                  iconSize: _placeholderIconSize,
                ),
        ),
      ),
      title: Row(
        children: [
          Flexible(
            child: Text(
              draft.title.isEmpty ? context.l10n.draftUntitled : draft.title,
              style: VineTheme.titleSmallFont(
                color: context.vineColors.primaryText,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isAutosaveDraft) ...[
            const SizedBox(width: 8),
            DraftStatusBadge(label: context.l10n.libraryDraftInProgressBadge),
          ],
        ],
      ),
      subtitle: Text(
        draft.isLocalOnly
            ? '${context.l10n.videoAudienceOnlyMe} · $date'
            : series == null
            ? date
            : '$series · $date',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: VineTheme.bodySmallFont(color: context.vineColors.primaryText),
      ),
      trailing: onOpenMore == null
          ? trailing
          : DivineIconButton(
              onPressed: onOpenMore,
              icon: DivineIconName.dotsThreeVertical,
              type: DivineIconButtonType.ghostSecondary,
              size: DivineIconButtonSize.small,
              semanticLabel: context.l10n.videoActionMoreOptions,
            ),
    );
  }
}
