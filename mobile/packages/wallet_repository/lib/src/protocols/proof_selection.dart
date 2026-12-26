// ABOUTME: Coin selection, power-of-2 splitting, and BDHKE helpers.
// ABOUTME: Computes NUT-02 input fees and unblinds with NUT-12 DLEQ retention.

import 'package:cashu_client/cashu_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:wallet_repository/src/storage/wallet_local_store.dart';

/// Computes the NUT-02 aggregate input fee (`ceil(sum(input_fee_ppk) / 1000)`)
/// for [proofs] without 64-bit overflow.
int computeInputFee(
  List<CashuProof> proofs,
  Map<String, int> inputFeePpkByKeysetId,
) {
  var totalPpk = BigInt.zero;
  for (final proof in proofs) {
    final feePpk = inputFeePpkByKeysetId[proof.id.toLowerCase()] ?? 0;
    if (feePpk > 0) {
      totalPpk += BigInt.from(feePpk);
    }
  }
  if (totalPpk == BigInt.zero) return 0;
  return ((totalPpk + BigInt.from(999)) ~/ BigInt.from(1000)).toInt();
}

/// Splits positive [amount] into power-of-2 denominations (ascending order),
/// matching standard Cashu output splitting.
List<int> splitAmountIntoPowersOfTwo(int amount) {
  if (amount <= 0) return const <int>[];
  final parts = <int>[];
  var bit = 1;
  var remaining = amount;
  while (remaining > 0) {
    if ((remaining & 1) == 1) {
      parts.add(bit);
    }
    remaining >>= 1;
    bit <<= 1;
  }
  return List<int>.unmodifiable(parts);
}

/// Selects a subset of [available] proofs covering [targetAmount] plus NUT-02
/// input fees (`ceil(sum(input_fee_ppk) / 1000)`).
///
/// Returns `null` if [available] cannot cover `targetAmount + fee`.
({List<CashuProof> selected, int inputTotal, int fee})? selectProofsForAmount({
  required List<CashuProof> available,
  required int targetAmount,
  required Map<String, int> inputFeePpkByKeysetId,
}) {
  if (targetAmount <= 0 || available.isEmpty) return null;
  final sorted = List<CashuProof>.from(available)
    ..sort((a, b) => b.amount.compareTo(a.amount));
  final chosen = <CashuProof>[];
  var total = 0;

  for (final proof in sorted) {
    chosen.add(proof);
    total += proof.amount;
    final fee = computeInputFee(chosen, inputFeePpkByKeysetId);
    if (total >= targetAmount + fee) {
      return (
        selected: List<CashuProof>.unmodifiable(chosen),
        inputTotal: total,
        fee: fee,
      );
    }
  }
  return null;
}

/// Creates blinded outputs for [amounts] on [keysetId], optionally P2PK-locked
/// to [lockPubkeyHex].
///
/// Returns both the wire [BlindedMessage]s and the WAL [PendingBlindedOutput]s
/// carrying secrets and blinding factors `r` for NUT-09 recovery.
({List<BlindedMessage> messages, List<PendingBlindedOutput> pending})
createBlindedOutputs({
  required List<int> amounts,
  required String keysetId,
  String? lockPubkeyHex,
}) {
  final messages = <BlindedMessage>[];
  final pending = <PendingBlindedOutput>[];
  final isLocked = lockPubkeyHex != null;
  for (final amount in amounts) {
    final secret = isLocked ? createP2pkSecret(lockPubkeyHex) : randomHex(32);
    final blinded = blindMessage(
      secret: secret,
      amount: amount,
      keysetId: keysetId,
    );
    messages.add(blinded.message);
    pending.add(
      PendingBlindedOutput(
        amount: amount,
        keysetId: keysetId,
        b_: blinded.message.b_,
        secret: blinded.secret,
        blindingFactorHex: blinded.blindingFactorHex,
        isRecipientLocked: isLocked,
      ),
    );
  }
  return (
    messages: List<BlindedMessage>.unmodifiable(messages),
    pending: List<PendingBlindedOutput>.unmodifiable(pending),
  );
}

/// Unblinds [signatures] against [pendingOutputs] and [keysetsById], retaining
/// blinding factor `r` on every NUT-12 DLEQ proof.
List<CashuProof> unblindPendingOutputs({
  required List<PendingBlindedOutput> pendingOutputs,
  required List<BlindSignature> signatures,
  required Map<String, CashuKeysetKeys> keysetsById,
}) {
  if (pendingOutputs.length != signatures.length) {
    throw const CashuException(
      'Mint returned mismatched blind signature count',
    );
  }
  final proofs = <CashuProof>[];
  for (var i = 0; i < signatures.length; i++) {
    final out = pendingOutputs[i];
    final sig = signatures[i];
    final keyset = keysetsById[sig.id.toLowerCase()];
    if (keyset == null) {
      throw CashuException('Missing mint keyset keys for ${sig.id}');
    }
    final mintPubkey = keyset.keys[sig.amount];
    if (mintPubkey == null) {
      throw CashuException(
        'Missing mint pubkey for keyset ${sig.id} amount ${sig.amount}',
      );
    }
    proofs.add(
      unblindSignature(
        signature: sig,
        output: out.toBlindedOutput(),
        mintPublicKeyHex: mintPubkey,
      ),
    );
  }
  return List<CashuProof>.unmodifiable(proofs);
}

/// Returns the NIP-01 winning replaceable event between [a] and [b]:
/// newest `created_at`, then lowest lexical `id`.
Event pickNewerReplaceableEvent(Event a, Event b) {
  if (a.createdAt != b.createdAt) {
    return a.createdAt > b.createdAt ? a : b;
  }
  return a.id.compareTo(b.id) < 0 ? a : b;
}
