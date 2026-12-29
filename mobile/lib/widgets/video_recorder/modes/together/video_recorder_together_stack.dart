// ABOUTME: The camera's Together tab: start a room with up to three friends,
// ABOUTME: or go back into a room you are already in

import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/collab_room/bloc/collab_rooms_cubit.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/router/routes/collab_room_routes.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/user_picker_sheet.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_room_card.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_sample_fan.dart';
import 'package:openvine/widgets/video_recorder/modes/together/together_top_bar.dart';
import 'package:unified_logger/unified_logger.dart';

/// The Together tab: shows what the mode makes, invites friends into a new
/// room, and lists the rooms the account is still in.
class VideoRecorderTogetherStack extends ConsumerWidget {
  /// Creates the Together tab.
  const VideoRecorderTogetherStack({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(collabRoomServiceProvider);
    return BlocProvider(
      key: ValueKey(service),
      create: (_) => CollabRoomsCubit(service: service),
      child: const _TogetherView(),
    );
  }
}

void _openRoom(BuildContext context, String roomId) => runDetached(
  CollabRoomRouteData(roomId: roomId).push<void>(context),
  'open the collab room',
  logName: 'VideoRecorderTogetherStack',
  category: LogCategory.video,
);

class _TogetherView extends StatelessWidget {
  const _TogetherView();

  /// Keeps lines and buttons readable on tablets and desktops.
  static const double _maxWidth = 480;

  static const double _sidePadding = 20;

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CollabRoomsCubit, CollabRoomsState>(
          listenWhen: (previous, current) =>
              previous.createStatus != current.createStatus,
          listener: (context, state) => switch (state.createStatus) {
            .created => _openRoom(context, state.createdRoomId!),
            .failed => _showSnackBar(
              context,
              context.l10n.collabRoomCreateFailed,
            ),
            .idle || .creating => null,
          },
        ),
        BlocListener<CollabRoomsCubit, CollabRoomsState>(
          listenWhen: (previous, current) =>
              previous.joinStatus != current.joinStatus,
          listener: (context, state) => switch (state.joinStatus) {
            // Whoever opened the room in the meantime is already there.
            .joined when ModalRoute.isCurrentOf(context) == false => null,
            .joined => _openRoom(context, state.joiningRoomId!),
            .failed => _showSnackBar(
              context,
              context.l10n.collabRoomActionFailed,
            ),
            .idle || .joining => null,
          },
        ),
      ],
      child: const SafeArea(
        bottom: false,
        child: Column(
          children: [
            TogetherTopBar(),
            Expanded(
              child: _Centered(maxWidth: _maxWidth, child: _Overview()),
            ),
            _Centered(
              maxWidth: _maxWidth,
              child: Padding(
                // The mode hint pops up over the space below the button.
                padding: .fromLTRB(_sidePadding, 12, _sidePadding, 8),
                child: _InviteButton(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static void _showSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.maxWidth, required this.child});

  final double maxWidth;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: .topCenter,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}

/// The sample videos over the headline and the rooms. Fills the space it
/// gets, and scrolls once the rooms or a large font need more.
class _Overview extends StatelessWidget {
  const _Overview();

  /// The fan's share of the height, alone and above a list of rooms.
  static const double _fanShare = 0.6;
  static const double _fanShareWithRooms = 0.4;

  static const double _minFanHeight = 120;
  static const double _maxFanHeight = 360;
  static const double _maxFanHeightWithRooms = 208;

  @override
  Widget build(BuildContext context) {
    final hasRooms = context.select(
      (CollabRoomsCubit cubit) => cubit.state.rooms.isNotEmpty,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        final fanHeight = math.min(
          (size.width - 2 * _TogetherView._sidePadding) /
              TogetherSampleFan.widthFactor,
          (size.height * (hasRooms ? _fanShareWithRooms : _fanShare)).clamp(
            _minFanHeight,
            hasRooms ? _maxFanHeightWithRooms : _maxFanHeight,
          ),
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: size.height),
            child: Column(
              // The fan floats in the middle of the space over the text.
              mainAxisAlignment: .spaceBetween,
              children: [
                const SizedBox.shrink(),
                Padding(
                  padding: const .symmetric(vertical: 16),
                  child: TogetherSampleFan(height: fanHeight),
                ),
                _Details(hasRooms: hasRooms),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.hasRooms});

  final bool hasRooms;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Padding(
      padding: const .symmetric(horizontal: _TogetherView._sidePadding),
      child: Column(
        children: [
          Text(
            l10n.collabRoomLobbyTitle,
            textAlign: .center,
            style: hasRooms
                ? VineTheme.titleLargeFont(color: colors.primaryText)
                : VineTheme.headlineSmallFont(color: colors.primaryText),
          ),
          const SizedBox(height: 8),
          Text(
            // The rooms need the space, and whoever is in one knows the mode.
            hasRooms ? l10n.collabRoomLobbyBodyShort : l10n.collabRoomLobbyBody,
            textAlign: .center,
            style: VineTheme.bodyMediumFont(color: colors.secondaryText),
          ),
          SizedBox(height: hasRooms ? 20 : 12),
          const _RoomList(),
        ],
      ),
    );
  }
}

class _RoomList extends StatelessWidget {
  const _RoomList();

  @override
  Widget build(BuildContext context) {
    final rooms = context.select((CollabRoomsCubit cubit) => cubit.state.rooms);
    return Column(
      spacing: 8,
      children: [
        for (final room in rooms)
          TogetherRoomCard(
            key: ValueKey(room.id),
            room: room,
            onOpen: () => _openRoom(context, room.id),
          ),
      ],
    );
  }
}

class _InviteButton extends ConsumerWidget {
  const _InviteButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final creating = context.select(
      (CollabRoomsCubit cubit) => cubit.state.createStatus == .creating,
    );
    return DivineButton(
      label: context.l10n.collabRoomLobbyInvite,
      leadingIcon: DivineIconName.userPlus,
      expanded: true,
      isLoading: creating,
      onPressed: creating ? null : () => _invite(context, ref),
    );
  }

  Future<void> _invite(BuildContext context, WidgetRef ref) async {
    final cubit = context.read<CollabRoomsCubit>();
    final picked = await showUserPickerSheet(
      context,
      filterMode: UserPickerFilterMode.mutualFollowsOnly,
      title: context.l10n.collabRoomInvitePickerTitle,
      maxCount: collabRoomMaxParticipants - 1,
      excludeViewerPubkey: ref.read(authServiceProvider).currentPublicKeyHex,
    );
    if (picked == null || picked.isEmpty) return;
    await cubit.create([for (final profile in picked) profile.pubkey]);
  }
}
