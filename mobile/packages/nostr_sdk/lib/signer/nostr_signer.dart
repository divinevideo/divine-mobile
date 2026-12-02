import '../event.dart';
import 'signer_failure.dart';

/// Signs events and encrypts or decrypts for a Nostr identity.
///
/// The four encryption methods share one failure contract (#8713):
///
/// * A `null` result means this signer cannot perform the operation at all:
///   it holds no key, or its backend has no such method. Asking again gets
///   the same answer.
/// * An operation the signer attempted and could not complete throws. A
///   request the user or the signer declined throws
///   [SignerRequestRefusedException], so callers can tell a refusal from a
///   transport failure. A failure that is expected to clear on its own
///   carries [TransientSignerFailure]; [isUnreachableSignerFailure] says
///   whether the signer could not be reached at all.
///
/// Failures throw an [Exception]. An [Error] stays reserved for a broken
/// invariant, so an `on Exception` handler around a signer call sees every
/// expected failure.
abstract class NostrSigner {
  Future<String?> getPublicKey();

  Future<Event?> signEvent(Event event);

  Future<Map?> getRelays();

  /// NIP-04 encrypts [plaintext] for [pubkey].
  ///
  /// Returns `null` or throws as the class documentation describes.
  Future<String?> encrypt(String pubkey, String plaintext);

  /// NIP-04 decrypts [ciphertext] from [pubkey].
  ///
  /// Returns `null` or throws as the class documentation describes.
  Future<String?> decrypt(String pubkey, String ciphertext);

  /// NIP-44 encrypts [plaintext] for [pubkey].
  ///
  /// Returns `null` or throws as the class documentation describes.
  Future<String?> nip44Encrypt(String pubkey, String plaintext);

  /// NIP-44 decrypts [ciphertext] from [pubkey].
  ///
  /// Returns `null` or throws as the class documentation describes.
  Future<String?> nip44Decrypt(String pubkey, String ciphertext);

  void close();
}
