// ABOUTME: Holds the name typed on the Rename group screen and sends it to the
// ABOUTME: group as a NIP-17 subject, through DmRepository.renameGroup.

import 'package:bloc/bloc.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:equatable/equatable.dart';
import 'package:models/models.dart' show NIP17SendResult;
import 'package:openvine/blocs/close_guard.dart';
import 'package:unified_logger/unified_logger.dart';

/// Where the Rename group screen is.
enum RenameGroupStatus {
  /// Reading the group's current name.
  loading,

  /// The name can be edited and saved.
  editing,

  /// The new name is being sent.
  saving,

  /// The new name was sent, or queued to be sent.
  saved,

  /// The new name could not be sent. The typed name is kept.
  failed,
}

/// The Rename group screen's state.
class RenameGroupState extends Equatable {
  const RenameGroupState({
    this.status = RenameGroupStatus.loading,
    this.name = '',
    this.currentName = '',
  });

  final RenameGroupStatus status;

  /// The name as typed.
  final String name;

  /// The group's name when the screen opened; empty for an unnamed group.
  final String currentName;

  /// Whether Save does anything: a name that is not blank, not too long, and
  /// not the group's name already.
  bool get canSave {
    final trimmed = name.trim();
    return (status == RenameGroupStatus.editing ||
            status == RenameGroupStatus.failed) &&
        trimmed.isNotEmpty &&
        dmGroupSubjectLength(trimmed) <= maxDmGroupSubjectLength &&
        trimmed != currentName.trim();
  }

  RenameGroupState copyWith({
    RenameGroupStatus? status,
    String? name,
    String? currentName,
  }) => RenameGroupState(
    status: status ?? this.status,
    name: name ?? this.name,
    currentName: currentName ?? this.currentName,
  );

  @override
  List<Object?> get props => [status, name, currentName];
}

/// Renames a group conversation.
///
/// NIP-17 has no way to remove a name, so a group can only be given a new
/// one: a blank name cannot be saved.
class RenameGroupCubit extends Cubit<RenameGroupState>
    with CloseGuardedEmit<RenameGroupState> {
  RenameGroupCubit({
    required DmRepository dmRepository,
    required String conversationId,
    String? currentName,
  }) : _dmRepository = dmRepository,
       _conversationId = conversationId,
       super(
         currentName == null
             ? const RenameGroupState()
             : RenameGroupState(
                 status: RenameGroupStatus.editing,
                 name: currentName,
                 currentName: currentName,
               ),
       );

  final DmRepository _dmRepository;
  final String _conversationId;

  /// Reads the group's current name when the screen was opened without it,
  /// as from a link.
  Future<void> load() async {
    if (state.status != RenameGroupStatus.loading) return;
    String? subject;
    try {
      subject = (await _dmRepository.getConversation(_conversationId))?.subject;
    } catch (error, stackTrace) {
      // The name is only a starting point to edit; without it the field starts
      // empty and the group can still be renamed.
      addError(error, stackTrace);
    }
    final name = subject?.trim() ?? '';
    emitIfOpen(
      state.copyWith(
        status: RenameGroupStatus.editing,
        name: name,
        currentName: name,
      ),
    );
  }

  void nameChanged(String name) {
    if (state.status == RenameGroupStatus.saving) return;
    emit(state.copyWith(name: name));
  }

  /// Sends the typed name to [recipientPubkeys], the group's other members.
  ///
  /// Fails without sending when they are fewer than two: that is a
  /// one-to-one, or no conversation the screen could resolve.
  Future<void> save(List<String> recipientPubkeys) async {
    if (!state.canSave) return;
    if (recipientPubkeys.length < 2) {
      Log.warning(
        'Group rename refused, too few members: '
        '${recipientPubkeys.length} besides the sender',
        name: 'RenameGroupCubit',
        category: LogCategory.ui,
      );
      emit(state.copyWith(status: RenameGroupStatus.failed));
      return;
    }
    emit(state.copyWith(status: RenameGroupStatus.saving));
    try {
      final results = await _dmRepository.renameGroup(
        recipientPubkeys: recipientPubkeys,
        subject: state.name,
        backgroundDelivery: true,
      );
      final sent = _isSent(results);
      if (!sent) {
        // A refusal comes back as results, not an error, so this is the only
        // record of why the rename failed.
        Log.warning(
          'Group rename reached no member: '
          '${results.map((result) => result.error).toSet().join('; ')}',
          name: 'RenameGroupCubit',
          category: LogCategory.ui,
        );
      }
      emitIfOpen(
        state.copyWith(
          status: sent ? RenameGroupStatus.saved : RenameGroupStatus.failed,
        ),
      );
    } catch (error, stackTrace) {
      // Logged; a StateError, as from an uninitialized repository, is reported.
      addError(error, stackTrace);
      emitIfOpen(state.copyWith(status: RenameGroupStatus.failed));
    }
  }

  /// Delivered to someone, or queued for every member: the queue sends it on
  /// its own, as with any group message.
  static bool _isSent(List<NIP17SendResult> results) {
    if (results.any((result) => result.success)) return true;
    return results.isNotEmpty &&
        results.every((result) => result.retryablePending);
  }
}
