// ABOUTME: One series on a creator's profile shelf: its cover with the episode
// ABOUTME: count and the viewer's progress, then its title and a line of detail.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/series/series_tap_target.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

/// A series on a creator's profile: its cover, how many episodes it has and
/// how far the viewer got, then its [title] and [meta].
///
/// As wide as its parent allows, with the cover in the design's portrait
/// shape; the profile shelf gives it [shelfWidth].
class SeriesShelfCard extends StatelessWidget {
  /// Creates a [SeriesShelfCard].
  const SeriesShelfCard({
    required this.title,
    required this.meta,
    required this.episodeCountLabel,
    this.imageUrl,
    this.coverEpisode,
    this.withholdCover = false,
    this.progress,
    this.onTap,
    super.key,
  });

  /// The card's width on the profile shelf.
  static const shelfWidth = 120.0;

  /// The cover's width over its height.
  static const double coverAspectRatio = 120 / 168;

  /// The series' title.
  final String title;

  /// The line under the title: how far the viewer got, or how many episodes
  /// the series has.
  final String meta;

  /// How many episodes the series has, already formatted, for the badge on
  /// the cover.
  final String episodeCountLabel;

  /// The series' own cover image.
  final String? imageUrl;

  /// The episode whose thumbnail covers a series without
  /// [imageUrl]; with neither, the cover is a plain placeholder.
  final VideoEvent? coverEpisode;

  /// Whether the viewer's policy withholds both [imageUrl] and the fallback
  /// thumbnail. A caller can also withhold both while [coverEpisode] is
  /// unavailable, since a creator's cover can show what the warning hides.
  final bool withholdCover;

  /// How far along the series the viewer is, from 0 to 1, or null to leave
  /// the progress bar out.
  final double? progress;

  /// Called when the card is tapped.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final progress = this.progress;
    return Semantics(
      button: true,
      label: '$title, $meta',
      excludeSemantics: true,
      onTap: onTap,
      child: SeriesTapTarget(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            AspectRatio(
              aspectRatio: coverAspectRatio,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    _Cover(
                      imageUrl: imageUrl,
                      coverEpisode: coverEpisode,
                      withholdCover: withholdCover,
                    ),
                    PositionedDirectional(
                      start: 6,
                      bottom: 10,
                      child: _EpisodeCountBadge(label: episodeCountLabel),
                    ),
                    if (progress != null)
                      PositionedDirectional(
                        start: 0,
                        end: 0,
                        bottom: 0,
                        child: _ProgressBar(filled: progress),
                      ),
                  ],
                ),
              ),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.titleSmallFont(color: colors.onSurface),
            ),
            Text(
              meta,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: VineTheme.bodySmallFont(color: colors.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _Cover extends StatelessWidget {
  const _Cover({
    required this.imageUrl,
    required this.coverEpisode,
    required this.withholdCover,
  });

  final String? imageUrl;
  final VideoEvent? coverEpisode;
  final bool withholdCover;

  @override
  Widget build(BuildContext context) {
    final coverEpisode = this.coverEpisode;
    final plain = ColoredBox(color: context.vineColors.surfaceContainer);
    if (withholdCover) return plain;
    final placeholder = coverEpisode == null
        ? plain
        // Its thumbnail, or its blurhash while there is none.
        : VideoThumbnailWidget(video: coverEpisode);
    final imageUrl = this.imageUrl;
    final media = imageUrl == null || imageUrl.isEmpty
        ? placeholder
        : LayoutBuilder(
            builder: (context, constraints) => VineCachedImage(
              imageUrl: imageUrl,
              // Decoded at its drawn size, not the uploaded image's: a creator's
              // cover can be many times larger than the card.
              memCacheWidth: constraints.hasBoundedWidth
                  ? (constraints.maxWidth *
                            MediaQuery.devicePixelRatioOf(context))
                        .ceil()
                  : null,
              placeholder: (_, _) => placeholder,
              errorWidget: (_, _, _) => placeholder,
            ),
          );
    if (coverEpisode == null) return media;
    return CommunityWarningPreview(
      video: coverEpisode,
      placeholder: plain,
      child: media,
    );
  }
}

/// The episode count over the cover, which is fixed media chrome: white on a
/// scrim in either appearance, and the same size at any text scale.
class _EpisodeCountBadge extends StatelessWidget {
  const _EpisodeCountBadge({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VineTheme.scrim65,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(6, 4, 8, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              const DivineIcon(
                icon: DivineIconName.listNumbers,
                size: 14,
                color: VineTheme.whiteText,
              ),
              Text(
                label,
                style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.filled});

  final double filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 4,
      child: ColoredBox(
        color: context.vineColors.outlineMuted,
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: filled,
          heightFactor: 1,
          child: const ColoredBox(color: VineTheme.vineGreen),
        ),
      ),
    );
  }
}
