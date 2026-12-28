// ABOUTME: A group conversation's avatar: two members overlapping, or a 2x2
// ABOUTME: grid whose fourth tile counts the rest when there are more.

import 'package:count_formatter/count_formatter.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/models/moderation_presentation.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/user_avatar.dart';

/// A group conversation's avatar, built from its members' pictures.
///
/// Two members overlap on the diagonal, one a little larger than the other:
/// the first member, unless only the second has a picture, so a face rather
/// than a placeholder leads. Three or four members fill a 2x2 grid, three
/// leaving the last tile empty. With five or more, the first three show and
/// the fourth tile counts the rest ("+2" for five), so the grid still says
/// how big the room is.
///
/// [memberPubkeys] are the viewer's counterparties, in the order the room
/// names them; the viewer is not drawn. A tile shows its member's picture
/// only when a one-to-one row would: never for a vanished account or someone
/// the viewer hides. A moderation key gets the plain placeholder, not
/// Divine's brand mark: a room's members are whoever its author listed, so a
/// room is never pictured for the moderation account in it (#10151). A
/// withheld picture counts as none when choosing which of two members
/// leads.
///
/// The avatar is decorative: the row it sits in already names the room.
class GroupConversationAvatar extends StatelessWidget {
  const GroupConversationAvatar({
    required this.memberPubkeys,
    this.size = 40,
    super.key,
  });

  /// The members drawn, viewer excluded.
  final List<String> memberPubkeys;

  /// Side of the whole grid.
  final double size;

  /// Most member tiles the grid holds.
  static const maxTiles = 4;

  @override
  Widget build(BuildContext context) {
    if (memberPubkeys case [final first, final second]) {
      return ExcludeSemantics(
        child: _MemberPair(first: first, second: second, size: size),
      );
    }
    // Figma: a 40pt grid of 18pt tiles 4pt apart.
    final gap = size / 10;
    final tileSize = (size - gap) / 2;
    final slots = _slots();

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: Column(
          spacing: gap,
          children: [
            for (var row = 0; row < 2; row++)
              Row(
                spacing: gap,
                children: [
                  for (var column = 0; column < 2; column++)
                    SizedBox.square(
                      dimension: tileSize,
                      child: switch (slots[row * 2 + column]) {
                        _MemberSlot(:final pubkey) => _MemberTile(
                          pubkey: pubkey,
                          size: tileSize,
                        ),
                        _OverflowSlot(:final count) => _OverflowTile(
                          count: count,
                          size: tileSize,
                          gridSize: size,
                        ),
                        null => null,
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  /// What each tile shows, top-left to bottom-right.
  List<_Slot?> _slots() {
    final members = memberPubkeys;
    if (members.length > maxTiles) {
      return [
        for (final pubkey in members.take(maxTiles - 1)) _MemberSlot(pubkey),
        _OverflowSlot(members.length - (maxTiles - 1)),
      ];
    }
    return [
      for (final pubkey in members) _MemberSlot(pubkey),
      for (var i = members.length; i < maxTiles; i++) null,
    ];
  }
}

sealed class _Slot {
  const _Slot();
}

final class _MemberSlot extends _Slot {
  const _MemberSlot(this.pubkey);

  final String pubkey;
}

final class _OverflowSlot extends _Slot {
  const _OverflowSlot(this.count);

  final int count;
}

/// The picture a tile may show for [pubkey], and whether that answer is
/// final: a profile still loading has no picture yet but may have one.
///
/// A tile shows a member's picture only when a one-to-one row would: never
/// for a vanished account or someone the viewer hides, and never for a
/// moderation key (#10151).
({String? url, bool isSettled}) _memberPicture(WidgetRef ref, String pubkey) {
  // Rebuilds on any block, unblock or mute, so a member's face comes back
  // without a reload once they are unblocked.
  ref.watch(blocklistVersionProvider);
  final isHidden = ref
      .read(contentBlocklistRepositoryProvider)
      .shouldFilterFromDms(pubkey);
  final moderation = ref.watch(moderationPresentationResolverProvider)(pubkey);
  final isVanished = ref.watch(profileVanishedProvider(pubkey));
  if (isHidden || isVanished || moderation != ModerationPresentation.ordinary) {
    return (url: null, isSettled: true);
  }
  final profile = ref.watch(fetchUserProfileProvider(pubkey));
  final url = profile.asData?.value?.picture;
  return (
    url: url == null || url.isEmpty ? null : url,
    isSettled: profile.hasValue && !profile.isLoading,
  );
}

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.pubkey, required this.size});

  final String pubkey;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return _MemberAvatar(
      pubkey: pubkey,
      pictureUrl: _memberPicture(ref, pubkey).url,
      size: size,
    );
  }
}

/// Two members: the leading one larger at the top left, the other smaller
/// at the bottom right, overlapping it slightly.
class _MemberPair extends ConsumerWidget {
  const _MemberPair({
    required this.first,
    required this.second,
    required this.size,
  });

  final String first;
  final String second;
  final double size;

  /// Side of the leading member, as a share of [size].
  static const _leadingShare = 0.6;

  /// Side of the other member; with the leading one it overlaps by a tenth of
  /// [size] (4pt at 40).
  static const _trailingShare = 0.5;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firstPicture = _memberPicture(ref, first);
    final secondPicture = _memberPicture(ref, second);
    // Only once the first member is known to have no picture: while it loads
    // the order holds, so the pair does not swap back and forth.
    final secondLeads =
        firstPicture.isSettled &&
        firstPicture.url == null &&
        secondPicture.url != null;
    final (leading, leadingPicture, trailing, trailingPicture) = secondLeads
        ? (second, secondPicture.url, first, firstPicture.url)
        : (first, firstPicture.url, second, secondPicture.url);

    final trailingSize = size * _trailingShare;
    return SizedBox.square(
      dimension: size,
      child: Stack(
        children: [
          Positioned(
            left: 0,
            top: 0,
            child: _MemberAvatar(
              pubkey: leading,
              pictureUrl: leadingPicture,
              size: size * _leadingShare,
            ),
          ),
          Positioned(
            left: size - trailingSize,
            top: size - trailingSize,
            child: _MemberAvatar(
              pubkey: trailing,
              pictureUrl: trailingPicture,
              size: trailingSize,
            ),
          ),
        ],
      ),
    );
  }
}

class _MemberAvatar extends StatelessWidget {
  const _MemberAvatar({
    required this.pubkey,
    required this.pictureUrl,
    required this.size,
  });

  final String pubkey;
  final String? pictureUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    return _TileShadow(
      size: size,
      child: UserAvatar(
        imageUrl: pictureUrl,
        placeholderSeed: pubkey,
        size: size,
      ),
    );
  }
}

/// The fourth tile when the room has more members than tiles.
class _OverflowTile extends StatelessWidget {
  const _OverflowTile({
    required this.count,
    required this.size,
    required this.gridSize,
  });

  final int count;
  final double size;
  final double gridSize;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors.accentChipGreen;
    final style = VineTheme.labelTinyFont(color: colors.onContainer);
    // The label is drawn for the 40pt grid and grows with it, never with the
    // system text size: the tile is a fixed square.
    final scale = gridSize / 40;
    return _TileShadow(
      size: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.container,
          borderRadius: BorderRadius.circular(
            UserAvatar.cornerRadiusForSize(size),
          ),
        ),
        child: Center(
          child: MediaQuery.withNoTextScaling(
            child: Text(
              '+${CountFormatter.formatCompact(count)}',
              style: style.copyWith(fontSize: style.fontSize! * scale),
              maxLines: 1,
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
}

/// Figma's `effects/shadow-10` pair under each tile.
class _TileShadow extends StatelessWidget {
  const _TileShadow({required this.size, required this.child});

  final double size;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(
          UserAvatar.cornerRadiusForSize(size),
        ),
        boxShadow: VineTheme.buttonBoxShadows,
      ),
      child: child,
    );
  }
}
