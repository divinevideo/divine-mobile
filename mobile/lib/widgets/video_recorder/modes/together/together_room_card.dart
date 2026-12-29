// ABOUTME: One of your rooms in the camera's Together tab: a picture of its
// ABOUTME: layout with who is in, how far it is, and Join on an invite

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/collab_room/bloc/collab_rooms_cubit.dart';
import 'package:openvine/collab_room/collab_room_layout.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_split_frame.dart';

/// A room in the Together tab. Tapping it calls [onOpen]; an invite stands
/// out and can be accepted right here.
class TogetherRoomCard extends StatelessWidget {
  /// Creates the card of [room].
  const TogetherRoomCard({
    required this.room,
    required this.onOpen,
    super.key,
  });

  static const double _radius = 20;

  /// The room shown.
  final CollabRoom room;

  /// Opens the room.
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isInvite = room.awaitsMyAnswer;
    return Material(
      color: colors.surfaceContainer,
      clipBehavior: .antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: .circular(_radius),
        side: isInvite
            ? BorderSide(color: colors.accentPositive, width: 1.5)
            : BorderSide(color: colors.outlineMuted),
      ),
      child: Row(
        children: [
          Expanded(
            child: MergeSemantics(
              child: Semantics(
                button: true,
                child: InkWell(
                  onTap: onOpen,
                  child: Padding(
                    padding: const .all(10),
                    child: Row(
                      spacing: 12,
                      children: [
                        ExcludeSemantics(child: _RoomPicture(room: room)),
                        Expanded(child: _RoomText(room: room)),
                        if (!isInvite)
                          DivineIcon(
                            icon: .caretRight,
                            color: colors.secondaryText,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (isInvite)
            Padding(
              padding: const .directional(end: 10),
              child: _JoinButton(room: room),
            ),
        ],
      ),
    );
  }
}

class _JoinButton extends StatelessWidget {
  const _JoinButton({required this.room});

  final CollabRoom room;

  @override
  Widget build(BuildContext context) {
    final (:isBusy, :isJoiningThis) = context.select((CollabRoomsCubit cubit) {
      final isBusy = cubit.state.joinStatus == .joining;
      return (
        isBusy: isBusy,
        isJoiningThis: isBusy && cubit.state.joiningRoomId == room.id,
      );
    });
    return DivineButton(
      label: context.l10n.collabRoomJoinButton,
      size: .small,
      isLoading: isJoiningThis,
      onPressed: isBusy
          ? null
          : () => context.read<CollabRoomsCubit>().join(room),
    );
  }
}

class _RoomText extends ConsumerWidget {
  const _RoomText({required this.room});

  final CollabRoom room;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final number = NumberFormat.decimalPattern(l10n.localeName);
    final hostName = room.isAuthor
        ? null
        : ref.watch(
            userProfileReactiveProvider(
              room.authorPubkey,
            ).select((profile) => profile.value?.bestDisplayName),
          );
    final title = room.isAuthor
        ? l10n.collabRoomTileHosting
        : hostName == null
        ? l10n.collabRoomTileGuest
        : l10n.collabRoomTileOwner(hostName);
    final status = switch (room.phase) {
      _ when room.awaitsMyAnswer => l10n.collabRoomTileInvited,
      CollabRoomPhase.recording => l10n.collabRoomTilePartsIn(
        number.format(room.partsInCount),
        number.format(room.participants.length),
      ),
      _ when !room.isAuthor => l10n.collabRoomPhaseWaitingForHost,
      _ when room.participants.length >= collabRoomMinParticipants =>
        l10n.collabRoomPhaseReady,
      _ => l10n.collabRoomPhaseLobby,
    };
    return Column(
      crossAxisAlignment: .start,
      spacing: 2,
      children: [
        Text(
          title,
          maxLines: 1,
          overflow: .ellipsis,
          style: VineTheme.titleSmallFont(color: colors.primaryText),
        ),
        Text(
          status,
          style: VineTheme.bodySmallFont(
            color: room.awaitsMyAnswer
                ? colors.accentPositive
                : colors.secondaryText,
          ),
        ),
      ],
    );
  }
}

/// The room's video in small: its layout, with everyone's profile picture in
/// their cell. Someone who still has to join or film is faded.
class _RoomPicture extends StatelessWidget {
  const _RoomPicture({required this.room});

  static const Size _box = Size(40, 64);

  /// Wider than in the video, where such a small frame would show none.
  static const double _gap = 0.05;

  final CollabRoom room;

  @override
  Widget build(BuildContext context) {
    final seats = room.previewSeats;
    final layout = room.previewLayout;
    return SizedBox.fromSize(
      size: _box,
      child: Center(
        child: AspectRatio(
          aspectRatio: room.frameAspectRatio.value,
          child: ClipRRect(
            borderRadius: .circular(8),
            child: layout == null
                ? _Seat(room: room, member: seats.firstOrNull)
                : TogetherSplitFrame(
                    preset: layout,
                    gap: _gap,
                    gapColor: room.borderColor,
                    cellBuilder: (index) =>
                        _Seat(room: room, member: seats[index]),
                  ),
          ),
        ),
      ),
    );
  }
}

class _Seat extends ConsumerWidget {
  const _Seat({required this.room, required this.member});

  static const double _fadedOpacity = 0.35;

  final CollabRoom room;

  /// Who sits here, or `null` for a room that lists nobody.
  final CollabRoomMember? member;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final member = this.member;
    if (member == null) {
      return const ColoredBox(color: VineTheme.primaryDarkGreen);
    }
    final profile = ref.watch(userProfileReactiveProvider(member.pubkey)).value;
    return ColoredBox(
      color: VineTheme.primaryDarkGreen,
      child: Opacity(
        opacity: room.isSeatReady(member) ? 1 : _fadedOpacity,
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Fills the cell like a clip would, its border just outside.
            final side =
                math.max(constraints.maxWidth, constraints.maxHeight) + 2;
            return OverflowBox(
              minWidth: 0,
              minHeight: 0,
              maxWidth: side,
              maxHeight: side,
              child: UserAvatar(
                imageUrl: profile?.picture,
                name: profile?.bestDisplayName,
                placeholderSeed: member.pubkey,
                size: side,
                cornerRadius: 0,
              ),
            );
          },
        ),
      ),
    );
  }
}
