// ABOUTME: Resolves a Divine username link (/u/:username) to an npub via NIP-05.
// ABOUTME: Tracks generation to discard obsolete lookup results and guards post-close emits.

import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:nostr_sdk/nip05/nip05_validor.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/utils/divine_profile_url.dart';
import 'package:openvine/utils/external_link_launcher.dart'
    show DivineNip05PubkeyLookup;
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/utils/public_identifier_normalizer.dart';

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
    : _lookupNip05Pubkey = lookupNip05Pubkey ?? Nip05Validor.getPubkey,
      super(const UsernameProfileLoading());

  final DivineNip05PubkeyLookup _lookupNip05Pubkey;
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

    try {
      final rawPubkey = await _lookupNip05Pubkey('_@$normalized.divine.video');
      if (isClosed || generation != _generation) return;
      if (rawPubkey == null || rawPubkey.isEmpty) {
        emitIfOpen(const UsernameProfileFailed());
        return;
      }
      final parsed = normalizePublicIdentifier(rawPubkey);
      if (parsed == null) {
        emitIfOpen(const UsernameProfileFailed());
        return;
      }
      emitIfOpen(
        UsernameProfileReady(NostrKeyUtils.encodePubKey(parsed.hexPubkey)),
      );
    } on Object {
      if (!isClosed && generation == _generation) {
        emitIfOpen(const UsernameProfileFailed());
      }
    }
  }
}
