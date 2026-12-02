import 'dart:typed_data';

import 'package:pointycastle/export.dart';
import '../client_utils/keys.dart' as keys;
import '../event.dart';
import '../nip04/nip04.dart';
import '../nip44/nip44_v2.dart';
import '../relay/native_schnorr_sign.dart';
import 'nostr_signer.dart';

class LocalNostrSigner implements NostrSigner {
  final String _privateKey;

  late String _publicKey;

  ECDHBasicAgreement? _agreement;
  bool _nativeSignerDisabled = false;

  LocalNostrSigner(this._privateKey) {
    _publicKey = keys.getPublicKey(_privateKey);
  }

  @override
  Future<String?> decrypt(pubkey, ciphertext) async {
    var agreement = getAgreement();
    return NIP04.decrypt(ciphertext, agreement, pubkey);
  }

  @override
  Future<String?> encrypt(pubkey, plaintext) async {
    var agreement = getAgreement();
    return NIP04.encrypt(plaintext, agreement, pubkey);
  }

  @override
  Future<String?> getPublicKey() async {
    return _publicKey;
  }

  @override
  Future<Map?> getRelays() async {
    return null;
  }

  @override
  Future<Event?> signEvent(Event event) async {
    if (!_nativeSignerDisabled && keys.keyIsValid(_privateKey)) {
      final nativeSign = resolveNativeSchnorrSigner();
      if (nativeSign != null) {
        try {
          event.sig = await nativeSign(
            privateKey: _privateKey,
            message: event.id,
            auxRand: keys.getRandomHexString(),
          );
          return event;
        } on Object catch (_) {
          _nativeSignerDisabled = true;
        }
      }
    }
    event.sign(_privateKey);
    return event;
  }

  ECDHBasicAgreement getAgreement() {
    _agreement ??= NIP04.getAgreement(_privateKey);
    return _agreement!;
  }

  /// Throws [FormatException] when [pubkey] is not a 64-digit point on the
  /// curve.
  @override
  Future<String?> nip44Decrypt(pubkey, ciphertext) async {
    var sealKey = _conversationKey(pubkey);
    return await NIP44V2.decrypt(ciphertext, sealKey);
  }

  /// Throws [FormatException] when [pubkey] is not a 64-digit point on the
  /// curve.
  @override
  Future<String?> nip44Encrypt(pubkey, plaintext) async {
    var conversationKey = _conversationKey(pubkey);
    return await NIP44V2.encrypt(plaintext, conversationKey);
  }

  /// The NIP-44 conversation key with [pubkey], validated first: the curve
  /// library reports an off-curve key as an `ArgumentError`, which reads as a
  /// bug, but a peer key is untrusted input.
  Uint8List _conversationKey(String pubkey) {
    // getPubkey pads a short key, but shareSecret needs exactly 32 bytes.
    if (pubkey.length != 64) {
      throw const FormatException('Public key must be 64 hex digits');
    }
    NIP04.getPubkey(pubkey);
    return NIP44V2.shareSecret(_privateKey, pubkey);
  }

  @override
  void close() {}
}
