// ABOUTME: A group conversation's avatar: its members' pictures in a 2x2
// ABOUTME: grid, with the fourth tile counting the rest when there are more.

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
/// Up to four members fill a 2x2 grid. With five or more, the first three
/// show and the fourth tile counts the rest ("+2" for five), so the grid
/// still says how big the room is. Two members sit on the diagonal and three
/// leave the last tile empty, so no picture stretches to fill a gap.
///
/// [memberPubkeys] are the viewer's counterparties, in the order the room
/// names them; the viewer is not drawn. A tile shows its member's picture
/// only when a one-to-one row would: never for a vanished account or someone
/// the viewer hides. A moderation key gets the plain placeholder, not
/// Divine's wordmark: a room's members are whoever its author listed, so a
/// room is never pictured for the moderation account in it (#10151).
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
    final tiles = [for (final pubkey in members) _MemberSlot(pubkey)];
    return switch (tiles) {
      [final first, final second] => [first, null, null, second],
      _ => [...tiles, for (var i = tiles.length; i < maxTiles; i++) null],
    };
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

class _MemberTile extends ConsumerWidget {
  const _MemberTile({required this.pubkey, required this.size});

  final String pubkey;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuilds on any block, unblock or mute, so a member's face comes back
    // without a reload once they are unblocked.
    ref.watch(blocklistVersionProvider);
    final isHidden = ref
        .read(contentBlocklistRepositoryProvider)
        .shouldFilterFromDms(pubkey);
    final moderation = ref.watch(moderationPresentationResolverProvider)(
      pubkey,
    );
    final isVanished = ref.watch(profileVanishedProvider(pubkey));
    final picture = ref
        .watch(fetchUserProfileProvider(pubkey))
        .maybeWhen(data: (profile) => profile?.picture, orElse: () => null);

    final showsPicture =
        !isVanished &&
        !isHidden &&
        moderation == ModerationPresentation.ordinary;
    return _TileShadow(
      size: size,
      child: UserAvatar(
        imageUrl: showsPicture ? picture : null,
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
