// ABOUTME: Resolves a Divine username link (/u/:username) to an npub via NIP-05.
// ABOUTME: Tracks generation to discard obsolete lookup results and guards post-close emits.

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/utils/divine_profile_url.dart';
import 'package:openvine/utils/divine_username_profile_lookup.dart';

sealed class UsernameProfileState extends Equatable {
  const UsernameProfileState();

  @override
  List<Object?> get props => const [];
}

final class UsernameProfileLoading extends UsernameProfileState {
  const UsernameProfileLoading();
}

final class UsernameProfileReady extends UsernameProfileState {
  const UsernameProfileReady(this.npub);

  final String npub;

  @override
  List<Object?> get props => [npub];
}

final class UsernameProfileFailed extends UsernameProfileState {
  const UsernameProfileFailed();
}

/// Resolves a routable Divine username (`_@<username>.divine.video`) to its
/// canonical `npub` before navigating to the profile screen.
class UsernameProfileCubit extends Cubit<UsernameProfileState>
    with CloseGuardedEmit<UsernameProfileState> {
  UsernameProfileCubit({DivineNip05PubkeyLookup? lookupNip05Pubkey})
    : _lookupNip05Pubkey = lookupNip05Pubkey,
      super(const UsernameProfileLoading());

  final DivineNip05PubkeyLookup? _lookupNip05Pubkey;
  int _generation = 0;

  Future<void> resolve(String username) async {
    if (isClosed) return;
    final generation = ++_generation;
    emitIfOpen(const UsernameProfileLoading());

    final normalized = validateRoutableDivineUsername(username);
    if (normalized == null) {
      if (generation == _generation) {
        emitIfOpen(const UsernameProfileFailed());
      }
      return;
    }

    final npub = await resolveDivineUsernameNpub(
      normalized,
      lookupNip05Pubkey: _lookupNip05Pubkey,
    );
    if (generation != _generation) return;
    emitIfOpen(
      npub == null ? const UsernameProfileFailed() : UsernameProfileReady(npub),
    );
  }
}
