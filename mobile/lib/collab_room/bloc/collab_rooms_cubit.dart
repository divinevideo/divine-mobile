// ABOUTME: Lists the account's open collaborative rooms and starts new ones,
// ABOUTME: for the camera's Together tab

import 'dart:async';

import 'package:bloc/bloc.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/collab_room/collab_room_service.dart';

/// How creating a room is going.
enum CollabRoomsCreateStatus {
  /// Nothing being created.
  idle,

  /// Sending the invites.
  creating,

  /// The room is in [CollabRoomsState.createdRoomId].
  created,

  /// No invite could be sent.
  failed,
}

/// How joining a room from the list is going.
enum CollabRoomsJoinStatus {
  /// Nothing being joined.
  idle,

  /// Sending the answer to [CollabRoomsState.joiningRoomId].
  joining,

  /// The account is in [CollabRoomsState.joiningRoomId].
  joined,

  /// The answer could not be sent.
  failed,
}

/// State of [CollabRoomsCubit].
class CollabRoomsState extends Equatable {
  /// Creates a state.
  const CollabRoomsState({
    this.rooms = const [],
    this.createStatus = CollabRoomsCreateStatus.idle,
    this.createdRoomId,
    this.joinStatus = CollabRoomsJoinStatus.idle,
    this.joiningRoomId,
  });

  /// The open rooms the account is still in: the ones waiting for its answer
  /// first, each group newest first.
  final List<CollabRoom> rooms;

  /// How creating a room is going.
  final CollabRoomsCreateStatus createStatus;

  /// The room just created, once [createStatus] is created.
  final String? createdRoomId;

  /// How joining a room is going.
  final CollabRoomsJoinStatus joinStatus;

  /// The room [joinStatus] is about, once one was tapped.
  final String? joiningRoomId;

  /// Returns a copy with the given fields replaced.
  CollabRoomsState copyWith({
    List<CollabRoom>? rooms,
    CollabRoomsCreateStatus? createStatus,
    String? createdRoomId,
    CollabRoomsJoinStatus? joinStatus,
    String? joiningRoomId,
  }) => CollabRoomsState(
    rooms: rooms ?? this.rooms,
    createStatus: createStatus ?? this.createStatus,
    createdRoomId: createdRoomId ?? this.createdRoomId,
    joinStatus: joinStatus ?? this.joinStatus,
    joiningRoomId: joiningRoomId ?? this.joiningRoomId,
  );

  @override
  List<Object?> get props => [
    rooms,
    createStatus,
    createdRoomId,
    joinStatus,
    joiningRoomId,
  ];
}

/// Lists the account's open rooms, joins them and creates new ones.
class CollabRoomsCubit extends Cubit<CollabRoomsState>
    with CloseGuardedEmit<CollabRoomsState> {
  /// Creates a cubit and starts watching the account's rooms.
  CollabRoomsCubit({required CollabRoomService service})
    : _service = service,
      super(const CollabRoomsState()) {
    _subscription = _service.watchRooms().listen(
      (rooms) => emitIfOpen(state.copyWith(rooms: _listed(rooms))),
      onError: addError,
    );
  }

  final CollabRoomService _service;
  late final StreamSubscription<List<CollabRoom>> _subscription;

  static bool _isOpenForMe(CollabRoom room) =>
      room.phase.isOpen &&
      (room.isAuthor || (room.me?.status.isActive ?? false));

  static List<CollabRoom> _listed(List<CollabRoom> rooms) {
    final open = rooms.where(_isOpenForMe).toList();
    return [
      ...open.where((room) => room.awaitsMyAnswer),
      ...open.where((room) => !room.awaitsMyAnswer),
    ];
  }

  /// Joins [room], as an invitee.
  Future<void> join(CollabRoom room) async {
    if (!room.awaitsMyAnswer || state.joinStatus == .joining) return;
    emitIfOpen(state.copyWith(joinStatus: .joining, joiningRoomId: room.id));
    try {
      await _service.join(room);
      emitIfOpen(state.copyWith(joinStatus: .joined));
    } on Exception catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(joinStatus: .failed));
    }
  }

  /// Creates a room with [invitees].
  Future<void> create(List<String> invitees) async {
    if (invitees.isEmpty || state.createStatus == .creating) return;
    emitIfOpen(state.copyWith(createStatus: .creating));
    try {
      final roomId = await _service.createRoom(invitees);
      emitIfOpen(
        state.copyWith(createStatus: .created, createdRoomId: roomId),
      );
    } on CollabRoomException catch (error, stackTrace) {
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(createStatus: .failed));
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
