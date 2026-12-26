import 'package:meta/meta.dart';

/// The body that records who invited a new account, sent at sign-up.
@immutable
class QuestReferral {
  /// Creates a referral.
  ///
  /// Throws an [ArgumentError] unless [inviterPubkeyHex] is 64 lowercase hex
  /// characters.
  QuestReferral({required this.inviterPubkeyHex}) {
    if (!_hex64.hasMatch(inviterPubkeyHex)) {
      throw ArgumentError.value(
        inviterPubkeyHex,
        'inviterPubkeyHex',
        'must be 64 lowercase hex characters',
      );
    }
  }

  /// The inviter's public key, as full lowercase hex.
  final String inviterPubkeyHex;

  /// The request body.
  Map<String, Object> toJson() => {'inviterPubkey': inviterPubkeyHex};
}

final _hex64 = RegExp(r'^[0-9a-f]{64}$');
