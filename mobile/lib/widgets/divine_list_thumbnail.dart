// ABOUTME: The list thumbnail card used everywhere a list is shown in a
// ABOUTME: gallery: the Explore Lists tab, profile My Lists and search.
// ABOUTME: Two media variants (video fan, people collage) share one card.

import 'package:count_formatter/count_formatter.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/community_warning_preview.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/thumbnail_color_clouds.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/vanished_account_identity.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Number of portrait card slots in the video fan.
const _fanSlotCount = 5;

/// Width of every seam and outline painted over the media.
const _seamWidth = 2.0;

/// Corner radius of the media block and each fan slot.
const _mediaRadius = 16.0;

/// Media block aspect ratio (from Figma 177:120, shared by both variants
/// so equal-width cards come out equal-height).
const double _mediaAspectRatio = 177 / 120;

/// Portrait fan slot aspect ratio (width:height, from Figma 177:236).
const double _fanSlotAspectRatio = 177 / 236;

/// Fraction of the collage width taken by the large left tile.
///
/// From Figma: the right column starts at 66.1% of the media width.
const _largeTileFraction = 0.661;

/// One list rendered as a gallery thumbnail card: media block on top, then
/// a fixed-height title/description footer.
///
/// Every surface that shows a list card instantiates this widget, so its
/// appearance — media box, seams, badge, footer metrics — changes in one
/// place. The two variants differ only in the media block:
///
/// * [DivineListThumbnail.videos] fans out up to five video thumbnails with
///   a play-count badge.
/// * [DivineListThumbnail.people] collages up to three member avatars with
///   a member-count badge.
class DivineListThumbnail extends StatelessWidget {
  /// Card for a curated video list (kind 30005).
  ///
  /// [thumbnailsPending] says the list's thumbnails are still being
  /// resolved: fan slots that could still fill shimmer instead of drawing
  /// their placeholder. Slots beyond the list's video count never fill and
  /// stay flat either way.
  ///
  /// [videoCount] is for a [curatedList] that does not hold its video
  /// references, such as a search index summary; it defaults to the
  /// references the list holds.
  DivineListThumbnail.videos({
    required CuratedList curatedList,
    required this.onTap,
    this.thumbnailsPending = false,
    int? videoCount,
    super.key,
  }) : name = curatedList.name,
       description = curatedList.description,
       isPrivate = !curatedList.isPublic,
       _count = videoCount ?? curatedList.videoEventIds.length,
       _kind = _ListKind.videos,
       _memberPubkeys = const [],
       _resolveDescriptionMentions = true,
       _media = DivineListMedia.videos(
         placeholderSeed: curatedList.id,
         thumbnailUrls: curatedList.thumbnailUrls,
         thumbnailVideos: curatedList.thumbnailVideos,
         videoCount: videoCount ?? curatedList.videoEventIds.length,
         pending: thumbnailsPending,
       );

  /// Card for a people list (kind 30000).
  ///
  /// Public search keeps [showMemberIdentities] false and does not resolve
  /// member identities in its preview.
  ///
  /// [memberCount] is for a [userList] that holds a preview of its members,
  /// such as a search index result; it defaults to the members the list
  /// holds.
  DivineListThumbnail.people({
    required UserList userList,
    required this.onTap,
    bool showMemberIdentities = true,
    int? memberCount,
    super.key,
  }) : name = userList.name,
       description = userList.description,
       isPrivate = false,
       thumbnailsPending = false,
       _count = memberCount ?? userList.pubkeys.length,
       _kind = _ListKind.people,
       _memberPubkeys = showMemberIdentities ? userList.pubkeys : const [],
       _resolveDescriptionMentions = showMemberIdentities,
       _media = DivineListMedia.people(
         memberPubkeys: userList.pubkeys,
         showMemberIdentities: showMemberIdentities,
         memberCount: memberCount,
       );

  final String name;
  final String? description;

  /// A list with encrypted video membership. The lock distinguishes its
  /// visibility; its title, description and tags may still be published.
  final bool isPrivate;
  final VoidCallback onTap;

  /// Whether a video list's thumbnails are still resolving; see [videos].
  final bool thumbnailsPending;
  final int _count;
  final _ListKind _kind;

  /// A people list's members, so a card without a description can name
  /// them in the footer instead of leaving the box blank.
  final List<String> _memberPubkeys;
  final bool _resolveDescriptionMentions;
  final Widget _media;

  /// One spoken sentence for the whole card: the name, its visibility when
  /// private, and the count the badge shows.
  ///
  /// The subtree is excluded so a screen reader does not read the title
  /// twice with a bare count in between — the badge and the footer are
  /// both decorative once this label carries their content. The description
  /// travels as the hint, so the card's text is still heard.
  String _semanticLabel(AppLocalizations l10n) => l10n.listCardSemanticLabel(
    name,
    isPrivate ? 'private' : 'public',
    switch (_kind) {
      _ListKind.videos => l10n.listVideoCount(_count),
      _ListKind.people => l10n.listMemberCount(_count),
    },
  );

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: _semanticLabel(context.l10n),
      hint: switch (description) {
        final text? when text.trim().isNotEmpty => text,
        _ => null,
      },
      // Without this the card is announced as text: the tap action is
      // exposed by the GestureDetector, but the role is not, so it never
      // shows up in a screen reader's button rotor.
      button: true,
      container: true,
      // Excluding the subtree also drops the GestureDetector's tap action,
      // so the node has to expose it itself or assistive tech cannot
      // activate the card.
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        // Skeleton bones and an empty description box do not hit-test, so
        // the card claims taps across its whole area.
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _media,
            const SizedBox(height: 8),
            _Footer(
              title: name,
              description: description,
              isPrivate: isPrivate,
              memberPubkeys: _memberPubkeys,
              resolveDescriptionMentions: _resolveDescriptionMentions,
            ),
          ],
        ),
      ),
    );
  }
}

enum _ListKind { videos, people }

/// A list card's media block on its own: the video fan or the people
/// collage, at whatever width its parent gives it, 177:120.
///
/// The card renders it above its footer; the list pickers render it small
/// at the start of a row, without the count badge, since the row's own
/// line carries the count.
class DivineListMedia extends StatelessWidget {
  /// The fan of up to five video thumbnails.
  ///
  /// A video with no picture, or whose picture fails to load, shows soft
  /// colour clouds. [placeholderSeed] picks their colours; pass the list's id
  /// so the list keeps them on every surface.
  ///
  /// [pending] says the thumbnails are still being resolved, so empty slots
  /// a video could still fill shimmer instead of drawing that placeholder.
  ///
  /// A slot with a [thumbnailVideos] entry shows its picture only once that
  /// video passes its community-warning check.
  const DivineListMedia.videos({
    required String placeholderSeed,
    required List<String> thumbnailUrls,
    required int videoCount,
    List<VideoEvent> thumbnailVideos = const [],
    bool pending = false,
    this.showCount = true,
    super.key,
  }) : _placeholderSeed = placeholderSeed,
       _thumbnailUrls = thumbnailUrls,
       _thumbnailVideos = thumbnailVideos,
       _count = videoCount,
       _pending = pending,
       _memberPubkeys = const [],
       _kind = _ListKind.videos;

  /// The collage of up to three member avatars.
  ///
  /// Set [showMemberIdentities] false for public previews that keep identities
  /// unresolved while preserving the actual member count. [memberCount] is
  /// for [memberPubkeys] that preview only some members.
  const DivineListMedia.people({
    required List<String> memberPubkeys,
    bool showMemberIdentities = true,
    int? memberCount,
    this.showCount = true,
    super.key,
  }) : _placeholderSeed = '',
       _thumbnailUrls = const [],
       _thumbnailVideos = const [],
       _count = memberCount ?? memberPubkeys.length,
       _pending = false,
       _memberPubkeys = showMemberIdentities ? memberPubkeys : const [],
       _kind = _ListKind.people;

  /// Whether the count badge sits in the bottom-left corner.
  final bool showCount;

  final String _placeholderSeed;
  final List<String> _thumbnailUrls;
  final List<VideoEvent> _thumbnailVideos;
  final int _count;
  final bool _pending;
  final List<String> _memberPubkeys;
  final _ListKind _kind;

  @override
  Widget build(BuildContext context) {
    return switch (_kind) {
      _ListKind.videos => _VideoFanMedia(
        placeholderSeed: _placeholderSeed,
        thumbnailUrls: _thumbnailUrls,
        thumbnailVideos: _thumbnailVideos,
        videoCount: _count,
        pending: _pending,
        showCount: showCount,
      ),
      _ListKind.people => _PeopleCollageMedia(
        memberPubkeys: _memberPubkeys,
        memberCount: _count,
        showCount: showCount,
      ),
    };
  }
}

/// Overlapping portrait cards arranged left-to-right.
///
/// Renders [_fanSlotCount] cards where the leftmost card has the highest
/// z-index. Cards that stand for a video show its thumbnail over soft colour
/// clouds; the rest are flat.
class _VideoFanMedia extends StatelessWidget {
  const _VideoFanMedia({
    required this.placeholderSeed,
    required this.thumbnailUrls,
    required this.thumbnailVideos,
    required this.videoCount,
    required this.pending,
    required this.showCount,
  });

  final String placeholderSeed;
  final List<String> thumbnailUrls;
  final List<VideoEvent> thumbnailVideos;
  final int videoCount;
  final bool showCount;

  /// The resolver has not returned yet: empty slots that a video could
  /// still fill shimmer as bones.
  final bool pending;

  /// The slot's thumbnail, or null when its video has none: the badges tab
  /// passes an empty URL to keep such a video's place in the fan.
  String? _urlAt(int index) {
    final url = index < thumbnailUrls.length ? thumbnailUrls[index] : '';
    return url.isEmpty ? null : url;
  }

  @override
  Widget build(BuildContext context) {
    return ListSkeletonizer(
      enabled: pending,
      child: _FanFrame(
        slotBuilder: (index) {
          final video = index < thumbnailVideos.length
              ? thumbnailVideos[index]
              : null;
          final url = video?.effectiveThumbnailUrl ?? _urlAt(index);
          if (pending && url == null && index < videoCount) {
            return const _FanSlotBone();
          }
          // ThumbnailColorClouds sums the seed's code units, so the index
          // puts neighbouring slots on different palettes.
          final seed = url != null || index < videoCount
              ? '$placeholderSeed-$index'
              : null;
          final slot = _FanSlot(imageUrl: url, placeholderSeed: seed);
          return Skeleton.keep(
            child: video == null
                ? slot
                : CommunityWarningPreview(
                    video: video,
                    placeholder: _FanSlot(
                      imageUrl: null,
                      placeholderSeed: seed,
                    ),
                    child: slot,
                  ),
          );
        },
        badge: showCount
            ? _CountBadge(icon: DivineIconName.play, count: videoCount)
            : null,
      ),
    );
  }
}

/// The fan's geometry, shared by the card and its loading silhouette.
///
/// [_fanSlotCount] portrait slots step across the media box edge to edge,
/// index 0 on top, with an optional [badge] in the bottom-left corner.
class _FanFrame extends StatelessWidget {
  const _FanFrame({required this.slotBuilder, this.badge});

  final Widget Function(int index) slotBuilder;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: _mediaAspectRatio,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(_mediaRadius),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final totalWidth = constraints.maxWidth;
            final cardHeight = constraints.maxHeight;
            final cardWidth = cardHeight * _fanSlotAspectRatio;
            final step = (totalWidth - cardWidth) / (_fanSlotCount - 1);

            return Stack(
              children: [
                // Cards in reverse order so index 0 is on top.
                for (int i = _fanSlotCount - 1; i >= 0; i--)
                  Positioned(
                    left: i * step,
                    top: 0,
                    width: cardWidth,
                    height: cardHeight,
                    child: slotBuilder(i),
                  ),
                if (badge case final badge?)
                  Positioned(
                    left: 8,
                    bottom: 9,
                    child: Skeleton.keep(child: badge),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A single portrait fan card with a border.
///
/// With a [placeholderSeed] the slot stands for a video: the colour clouds it
/// picks show until [imageUrl] loads, and stay when there is no picture or it
/// fails. Without one the slot is past the list's last video and stays flat.
class _FanSlot extends StatelessWidget {
  const _FanSlot({required this.imageUrl, required this.placeholderSeed});

  final String? imageUrl;
  final String? placeholderSeed;

  @override
  Widget build(BuildContext context) {
    // Foreground border, or the full-bleed picture and colour clouds paint
    // over it and only the flat slots show their seams.
    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        border: Border.all(
          width: _seamWidth,
          color: context.vineColors.surface,
        ),
        borderRadius: BorderRadius.circular(_mediaRadius),
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(_mediaRadius),
          color: context.vineColors.containerLow,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(_mediaRadius),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (placeholderSeed case final seed?)
                ThumbnailColorClouds(seed: seed),
              if (imageUrl case final url?)
                PassiveAuthThumbnailImage(
                  url: url,
                  alignment: Alignment.center,
                  logName: 'DivineListThumbnail',
                  logPrefix: 'List thumbnail',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One large tile left, two stacked tiles right, badge bottom-left.
///
/// Each filled slot watches its member's profile here: a tile whose
/// profile is still loading shimmers as a bone, the same way a video
/// card's pending fan slots do, and settles into a picture or the accent
/// placeholder once the profile is known.
class _PeopleCollageMedia extends ConsumerWidget {
  const _PeopleCollageMedia({
    required this.memberPubkeys,
    required this.memberCount,
    required this.showCount,
  });

  final List<String> memberPubkeys;
  final int memberCount;
  final bool showCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pubkeys = _visibleMemberPubkeys(ref, memberPubkeys).take(3).toList();
    final vanished = [
      for (final pubkey in pubkeys) ref.watch(profileVanishedProvider(pubkey)),
    ];
    final profiles = [
      for (var slot = 0; slot < 3; slot++)
        if (slot < pubkeys.length && !vanished[slot])
          ref.watch(userProfileReactiveProvider(pubkeys[slot]))
        else
          null,
    ];
    final pending = profiles.any((profile) => profile?.isLoading ?? false);
    return ListSkeletonizer(
      enabled: pending,
      child: _CollageFrame(
        tileBuilder: (slot, seams) {
          final profile = profiles[slot];
          if (profile != null && profile.isLoading) {
            return _TileBone(slot: slot, seams: seams);
          }
          return Skeleton.keep(
            child: _MemberTile(
              pubkey: slot < pubkeys.length ? pubkeys[slot] : null,
              pictureUrl: vanishedAccountPictureUrl(
                isVanished: slot < vanished.length && vanished[slot],
                pictureUrl: switch (profile) {
                  AsyncData(isLoading: false, :final value) => value?.picture,
                  _ => null,
                },
              ),
              slot: slot,
              seams: seams,
            ),
          );
        },
        badge: showCount
            ? _CountBadge(icon: DivineIconName.users, count: memberCount)
            : null,
      ),
    );
  }
}

/// The collage's geometry, shared by the card and its loading silhouette.
///
/// Seam structure from Figma: the large tile (slot 0) carries the vertical
/// seam (right 2), the two small tiles (slots 1 and 2) split the horizontal
/// seam (bottom 1 / top 1), and the whole collage wears a 2px outline. The
/// outline is kept out of skeletonization so a silhouette still reads as
/// three tiles.
class _CollageFrame extends StatelessWidget {
  const _CollageFrame({required this.tileBuilder, this.badge});

  final Widget Function(int slot, Border seams) tileBuilder;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final seam = BorderSide(
      width: _seamWidth,
      color: context.vineColors.surface,
    );
    final halfSeam = seam.copyWith(width: _seamWidth / 2);

    return AspectRatio(
      aspectRatio: _mediaAspectRatio,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_mediaRadius),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: (_largeTileFraction * 1000).round(),
                      child: tileBuilder(0, Border(right: seam)),
                    ),
                    Expanded(
                      flex: ((1 - _largeTileFraction) * 1000).round(),
                      child: Column(
                        children: [
                          Expanded(
                            child: tileBuilder(1, Border(bottom: halfSeam)),
                          ),
                          Expanded(
                            child: tileBuilder(2, Border(top: halfSeam)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (badge case final badge?)
                  Positioned(
                    left: 8,
                    bottom: 9,
                    child: Skeleton.keep(child: badge),
                  ),
              ],
            ),
          ),
          Skeleton.keep(
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.fromBorderSide(seam),
                borderRadius: BorderRadius.circular(_mediaRadius),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// One collage tile: the member's profile picture, or an accent placeholder
/// with a generic avatar glyph when the profile has none (or no member fills
/// this slot).
class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.pubkey,
    required this.pictureUrl,
    required this.slot,
    required this.seams,
  });

  final String? pubkey;

  /// The member's resolved profile picture, if any.
  final String? pictureUrl;

  /// Position in the collage; seeds the placeholder tone of an empty slot.
  final int slot;

  /// This tile's share of the collage seams, painted over the image.
  final Border seams;

  @override
  Widget build(BuildContext context) {
    // Same seed rule as UserAvatar, so a member keeps one accent across
    // every surface; the ink comes from the same palette so the glyph
    // reads on every fill rather than washing out on lime.
    final colors = userAvatarPlaceholderColors(
      userAvatarToneForSeed(pubkey ?? 'slot-$slot'),
    );
    final tile = switch (pictureUrl) {
      final url? when url.isNotEmpty => LayoutBuilder(
        builder: (context, constraints) => UserAvatar(
          imageUrl: url,
          placeholderSeed: pubkey,
          size: constraints.biggest.longestSide,
          cornerRadius: 0,
        ),
      ),
      _ => ColoredBox(
        color: colors.base,
        child: Center(
          child: DivineIcon(
            icon: DivineIconName.user,
            color: colors.figure,
            size: 28,
          ),
        ),
      ),
    };

    return DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(border: seams),
      child: tile,
    );
  }
}

/// Scrim badge overlaid on the media: an icon plus a compact count.
///
/// Fixed media chrome by design: the scrim and white ink sit on user imagery
/// in both appearances, and the badge must not scale with system text size
/// or it overflows its fixed corner.
class _CountBadge extends StatelessWidget {
  const _CountBadge({required this.icon, required this.count});

  final DivineIconName icon;
  final int count;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withNoTextScaling(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: VineTheme.backgroundColor.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 4,
            children: [
              DivineIcon(icon: icon, color: VineTheme.primaryText, size: 16),
              Text(
                CountFormatter.formatCompact(count),
                style: VineTheme.labelMediumFont(color: VineTheme.whiteText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The line box a [style] produces at the current text scale, independent
/// of content: emoji and fallback-font glyphs can stretch a line past the
/// style's declared height, and a content-dependent line silently breaks
/// the gallery's equal-height row contract.
double _scaledLineHeight(BuildContext context, TextStyle style) =>
    style.height! * MediaQuery.textScalerOf(context).scale(style.fontSize!);

/// Title and description block under the media.
///
/// Both variants share this structure so equal-width cards come out
/// equal-height and a two-column gallery reads as rows.
class _Footer extends StatelessWidget {
  const _Footer({
    required this.title,
    required this.description,
    required this.isPrivate,
    required this.memberPubkeys,
    required this.resolveDescriptionMentions,
  });

  final String title;
  final String? description;
  final bool isPrivate;
  final List<String> memberPubkeys;
  final bool resolveDescriptionMentions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _Title(title: title, isPrivate: isPrivate),
        switch (description) {
          final text? when text.trim().isNotEmpty => _Description(
            description: text,
            resolveMentions: resolveDescriptionMentions,
          ),
          _ when memberPubkeys.isNotEmpty => _MemberNames(
            pubkeys: memberPubkeys.take(_memberNameCount).toList(),
          ),
          _ => const _Description(description: null),
        },
      ],
    );
  }
}

/// How many members a description-less people card names. Enough to
/// overflow the two-line box at card width; the rest end in an ellipsis.
const _memberNameCount = 6;

Iterable<String> _visibleMemberPubkeys(WidgetRef ref, List<String> pubkeys) {
  if (pubkeys.isEmpty) return const [];
  ref.watch(blocklistVersionProvider);
  final blocklist = ref.watch(contentBlocklistRepositoryProvider);
  return pubkeys.where((pubkey) => !blocklist.shouldFilterFromFeeds(pubkey));
}

/// The first members' names, in the description's box and style, for a
/// people list that has no description of its own.
///
/// Names arrive as their profiles resolve, so the line fills in rather
/// than waiting for the slowest fetch; a member without a profile is
/// named the way the rest of the app names them.
class _MemberNames extends ConsumerWidget {
  const _MemberNames({required this.pubkeys});

  final List<String> pubkeys;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final names = [
      for (final pubkey in _visibleMemberPubkeys(ref, pubkeys))
        if (ref.watch(profileVanishedProvider(pubkey)))
          vanishedAccountName(context, isVanished: true, fallbackName: '')
        else
          switch (ref.watch(userProfileReactiveProvider(pubkey))) {
            AsyncData(isLoading: false, :final value) =>
              value?.bestDisplayName ??
                  UserProfile.defaultDisplayNameFor(pubkey),
            AsyncError() => UserProfile.defaultDisplayNameFor(pubkey),
            _ => null,
          },
    ].nonNulls.toList();
    final style = VineTheme.bodySmallFont(
      color: context.vineColors.secondaryText,
    );
    return _DescriptionBox(
      style: style,
      child: names.isEmpty
          ? null
          : Text(
              names.join(context.l10n.listMemberNamesSeparator),
              style: style,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
    );
  }
}

/// Single-line list title in a fixed one-line box, with a lock trailing it
/// when the list is private.
class _Title extends StatelessWidget {
  const _Title({required this.title, required this.isPrivate});

  final String title;
  final bool isPrivate;

  @override
  Widget build(BuildContext context) {
    final style = VineTheme.titleSmallFont(
      color: context.vineColors.primaryText,
    );
    return SizedBox(
      height: _scaledLineHeight(context, style),
      width: double.infinity,
      child: Row(
        spacing: 4,
        children: [
          Expanded(
            child: Text(
              title,
              style: style,
              strutStyle: StrutStyle.fromTextStyle(
                style,
                forceStrutHeight: true,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (isPrivate)
            DivineIcon(
              icon: DivineIconName.lockSimple,
              size: 16,
              color: context.vineColors.secondaryText,
            ),
        ],
      ),
    );
  }
}

/// List description in a fixed two-line box.
///
/// The box keeps its two-line height whether the text overflows (trimmed
/// with an ellipsis), fits on one line, or is absent — that reserved space
/// is what keeps gallery rows level.
class _Description extends StatelessWidget {
  const _Description({required this.description, this.resolveMentions = true});

  final String? description;
  final bool resolveMentions;

  @override
  Widget build(BuildContext context) {
    final style = VineTheme.bodySmallFont(
      color: context.vineColors.secondaryText,
    );
    return _DescriptionBox(
      style: style,
      child: switch (description) {
        final text? when text.isNotEmpty => ClipRect(
          child: resolveMentions
              ? _PlainLinkText(text: text, style: style)
              : Text(
                  text,
                  style: style,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
        _ => null,
      },
    );
  }
}

/// The footer's two-line box, sized from [style] whatever it holds.
class _DescriptionBox extends StatelessWidget {
  const _DescriptionBox({required this.style, required this.child});

  final TextStyle style;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _scaledLineHeight(context, style) * 2,
      width: double.infinity,
      child: child,
    );
  }
}

/// Descriptions that allow identity resolution render mentions as names in
/// the description's neutral style. The whole card is the tap target, so the
/// text ignores pointers rather than opening links it does not look like.
/// Public people previews use passive text so mentions cannot fetch profiles.
class _PlainLinkText extends StatelessWidget {
  const _PlainLinkText({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LinkifiedText(
        text: text,
        style: style,
        linkStyle: style,
        mentionStyle: style,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// The skeleton every list-card placeholder renders under.
///
/// The shimmer is in the flat fan slot's own fill so a bone and a flat slot
/// read as the same surface, sweeping left to right so a tall fan slot, a
/// wide collage tile and a whole loading column all show the sweep at the
/// same angle, with the highlight spread across the whole sweep rather than
/// a narrow band. Only the leaves the silhouettes mark are bones; the seams
/// and outlines between them keep painting so the structure shows.
class ListSkeletonizer extends StatelessWidget {
  const ListSkeletonizer({
    required this.child,
    this.enabled = true,
    this.switchDuration,
    super.key,
  });

  final Widget child;

  /// Whether the bones paint; `false` shows [child] as it is.
  final bool enabled;

  /// How long the bones and the loaded content cross-fade when [enabled]
  /// changes; null switches at once, and so does reduced motion.
  ///
  /// The cross-fade runs only when this same instance flips [enabled], so a
  /// caller that wants it keeps one skeletonizer around both states.
  final Duration? switchDuration;

  @override
  Widget build(BuildContext context) {
    final switchDuration = this.switchDuration;
    return Skeletonizer(
      enabled: enabled,
      ignoreContainers: true,
      enableSwitchAnimation: switchDuration != null,
      switchAnimationConfig: SwitchAnimationConfig(
        duration:
            switchDuration == null || MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : switchDuration,
      ),
      effect: vineSkeletonEffectOf(
        context,
        baseColor: context.vineColors.containerLow,
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        stops: const [0, 0.5, 1],
      ),
      child: child,
    );
  }
}

/// The video fan of [DivineListMedia.videos] as bones, for a card that puts
/// its own footer under the same fan.
///
/// Paints as bones under an enclosing [ListSkeletonizer].
class DivineListFanSkeleton extends StatelessWidget {
  const DivineListFanSkeleton({super.key});

  @override
  Widget build(BuildContext context) =>
      _FanFrame(slotBuilder: (_) => const _FanSlotBone());
}

/// The card's silhouette while its list is still on its way.
///
/// Same media geometry, gap and footer boxes as [DivineListThumbnail], so
/// a gallery column keeps its rows when the placeholders give way to cards,
/// and the same structure inside the media box: the five-slot fan for a
/// video list, the three-tile collage for a people list. Paints as bones
/// under an enclosing [Skeletonizer] with `ignoreContainers` on; the
/// caller owns the shimmer effect and the semantics label for the column.
class DivineListThumbnailSkeleton extends StatelessWidget {
  /// Silhouette of a video list card: the thumbnail fan.
  const DivineListThumbnailSkeleton.videos({super.key})
    : _kind = _ListKind.videos;

  /// Silhouette of a people list card: the avatar collage.
  const DivineListThumbnailSkeleton.people({super.key})
    : _kind = _ListKind.people;

  final _ListKind _kind;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    // The styles only size the bones; the colours match what the real
    // footer paints so the metrics come from the same styles.
    final titleLine = _scaledLineHeight(
      context,
      VineTheme.titleSmallFont(color: colors.primaryText),
    );
    final descriptionLine = _scaledLineHeight(
      context,
      VineTheme.bodySmallFont(color: colors.secondaryText),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        switch (_kind) {
          _ListKind.videos => const DivineListFanSkeleton(),
          _ListKind.people => _CollageFrame(
            tileBuilder: (slot, seams) => _TileBone(slot: slot, seams: seams),
          ),
        },
        const SizedBox(height: 8),
        _TextBone(lineHeight: titleLine, widthFactor: 0.6),
        _TextBone(lineHeight: descriptionLine, widthFactor: 0.9),
        _TextBone(lineHeight: descriptionLine, widthFactor: 0.7),
      ],
    );
  }
}

/// A fan slot as a bone: the shimmer fills the card shape, the seam stays
/// painted so neighbouring slots read as separate cards.
class _FanSlotBone extends StatelessWidget {
  const _FanSlotBone();

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Stack(
      fit: StackFit.expand,
      children: [
        Skeleton.leaf(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: colors.containerLow,
              borderRadius: BorderRadius.circular(_mediaRadius),
            ),
          ),
        ),
        Skeleton.keep(
          child: DecoratedBox(
            decoration: BoxDecoration(
              border: Border.all(width: _seamWidth, color: colors.surface),
              borderRadius: BorderRadius.circular(_mediaRadius),
            ),
          ),
        ),
      ],
    );
  }
}

/// A collage tile as a bone, with its share of the seams kept painted.
///
/// The card's tiles are square and the frame's clip rounds the collage; a
/// bone is painted by the skeletonizer outside that clip, so each tile
/// rounds the outer corner it owns itself and nothing shows past the
/// outline.
class _TileBone extends StatelessWidget {
  const _TileBone({required this.slot, required this.seams});

  final int slot;
  final Border seams;

  @override
  Widget build(BuildContext context) {
    const corner = Radius.circular(_mediaRadius);
    final corners = switch (slot) {
      0 => const BorderRadius.horizontal(left: corner),
      1 => const BorderRadius.only(topRight: corner),
      _ => const BorderRadius.only(bottomRight: corner),
    };
    return Stack(
      fit: StackFit.expand,
      children: [
        Skeleton.leaf(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: context.vineColors.containerLow,
              borderRadius: corners,
            ),
          ),
        ),
        Skeleton.keep(
          child: DecoratedBox(decoration: BoxDecoration(border: seams)),
        ),
      ],
    );
  }
}

/// One text line's box with a bone inside it, so the placeholder footer is
/// exactly as tall as the real one.
class _TextBone extends StatelessWidget {
  const _TextBone({required this.lineHeight, required this.widthFactor});

  final double lineHeight;
  final double widthFactor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: lineHeight,
      width: double.infinity,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: FractionallySizedBox(
          alignment: AlignmentDirectional.centerStart,
          widthFactor: widthFactor,
          child: Skeleton.leaf(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: context.vineColors.containerLow,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
