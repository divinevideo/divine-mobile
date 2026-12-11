// ABOUTME: Tests the shared restore policy for persisted email verification
// ABOUTME: Pins the pre-read gate to the per-record rule it lets startup skip

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:openvine/utils/pending_verification_restore_policy.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  group('mayRestorePendingEmailVerification', () {
    final currentPubkey = testPubkeyFromSeed(1);
    final otherPubkey = testPubkeyFromSeed(2);

    PendingVerification pendingOwnedBy(String? owner) => PendingVerification(
      deviceCode: 'device-code',
      verifier: 'verifier',
      email: 'user@example.com',
      createdAt: DateTime.now(),
      ownerPublicKeyHex: owner,
    );

    final candidates = [
      pendingOwnedBy(null),
      pendingOwnedBy(currentPubkey),
      pendingOwnedBy(otherPubkey),
    ];

    for (final authState in AuthState.values) {
      for (final isAnonymous in [true, false]) {
        for (final publicKey in [null, currentPubkey]) {
          test(
            'matches whether any record is restorable for $authState, '
            'anonymous: $isAnonymous, public key: ${publicKey != null}',
            () {
              final anyRestorable = candidates.any(
                (pending) => canRestorePendingEmailVerification(
                  pending: pending,
                  authState: authState,
                  isAnonymous: isAnonymous,
                  currentPublicKeyHex: publicKey,
                ),
              );

              expect(
                mayRestorePendingEmailVerification(
                  authState: authState,
                  isAnonymous: isAnonymous,
                  currentPublicKeyHex: publicKey,
                ),
                equals(anyRestorable),
              );
            },
          );
        }
      }
    }
  });
}
