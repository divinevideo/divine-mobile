// ABOUTME: Builds the signed creator binding that ties a C2PA manifest to the
// ABOUTME: Nostr account signed in when a recording, edit or post is signed.

import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart' as crypto;
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// Creates the creator bindings of the signed-in account.
///
/// The binding is how a clip's history names the people who recorded and
/// edited it: every signing step embeds the current account's binding in its
/// own manifest, and `ClipProvenanceVerifier` credits each account whose
/// binding was made for the manifest it sits in (#9893, #9981). [prepare]
/// starts that one. [create] makes the other kind, for the metadata of a
/// published video, which names the file instead.
class C2paCreatorBindingFactory {
  /// Creates a factory that reads the signed-in account at call time.
  ///
  /// [bindingService] and [nip05] are read per call, so an account switch
  /// between two recordings binds each to the right account.
  C2paCreatorBindingFactory({
    required NostrCreatorBindingService Function() bindingService,
    required String? Function() nip05,
    Future<String> Function(String filePath)? sha256OfFile,
    Duration timeout = defaultTimeout,
  }) : _bindingService = bindingService,
       _nip05 = nip05,
       _sha256OfFile = sha256OfFile ?? _sha256,
       _timeout = timeout;

  /// How long a remote signer may take before the file is signed without a
  /// binding. Recording and editing must not wait on an unreachable signer.
  static const defaultTimeout = Duration(seconds: 15);

  /// Labels of the other assertions the binding names. Only the labels are
  /// signed, not what those assertions say.
  static const referencedAssertions = <String>[
    'c2pa.actions.v2',
    'cawg.training-mining',
  ];

  final NostrCreatorBindingService Function() _bindingService;
  final String? Function() _nip05;
  final Future<String> Function(String filePath) _sha256OfFile;
  final Duration _timeout;

  /// Starts the binding for a manifest about to be signed, or returns null
  /// when there is none to give.
  ///
  /// Null covers a signed-out session and an identity that cannot sign a
  /// canonical payload (NIP-46, NIP-55 and NIP-07 signers). Signing it later
  /// gives null when the signer does not answer within the timeout, or fails.
  /// The file is then signed without a binding rather than not at all.
  PendingCreatorBinding? prepare() {
    try {
      final pending = _bindingService().prepareManifestBinding(
        claims: CreatorBindingClaims(nip05: _nip05()),
        referencedAssertions: referencedAssertions,
      );
      if (pending == null) return null;
      return PendingCreatorBinding(
        placeholder: pending.placeholder,
        sign: (digest) => _orNull(() => pending.sign(digest).timeout(_timeout)),
      );
    } on Object catch (error) {
      _logSkipped(error);
      return null;
    }
  }

  /// Returns the binding for the published file at [filePath], or null when
  /// there is none to give.
  ///
  /// Null covers a signed-out session, an identity that cannot sign a
  /// canonical payload (NIP-46, NIP-55 and NIP-07 signers), a signer that does
  /// not answer within the timeout, and any failure while hashing or signing.
  Future<NostrCreatorBindingAssertion?> create(String filePath) =>
      _orNull(() async {
        // Hashing a rendered episode can outlive the signed-in session.
        // Resolve the signer and its claims together before the first await.
        final signer = _bindingService();
        final claims = CreatorBindingClaims(nip05: _nip05());
        final hash = await _sha256OfFile(filePath);
        return signer
            .createAssertion(
              claims: claims,
              hardBinding: CreatorBindingHardBinding(
                alg: 'sha256',
                value: hash,
              ),
              referencedAssertions: referencedAssertions,
            )
            .timeout(_timeout);
      });

  /// A [prepare] that only ever binds [pubkey]'s account.
  ///
  /// [prepare] reads the account at call time, so a session replaced in the
  /// same container would bind the new identity. Late signing on one
  /// account's behalf uses this instead: a binding for anyone else throws
  /// [CreatorBindingAccountChangedException], which leaves the file
  /// unsigned rather than credited to the wrong account. No binding at all
  /// still signs, as with [prepare].
  CreatorBindingSource boundTo(String pubkey) => () {
    final binding = prepare();
    if (binding != null && !pubkeysEqual(binding.pubkey, pubkey)) {
      throw const CreatorBindingAccountChangedException();
    }
    return binding;
  };

  static Future<NostrCreatorBindingAssertion?> _orNull(
    Future<NostrCreatorBindingAssertion?> Function() make,
  ) async {
    try {
      return await make();
    } on Object catch (error) {
      _logSkipped(error);
      return null;
    }
  }

  static void _logSkipped(Object error) => Log.warning(
    'Signing without a creator binding: $error',
    name: 'C2paCreatorBindingFactory',
    category: LogCategory.video,
  );

  // Hashing a whole video is tens of MB of pure-Dart SHA-256; on the UI
  // isolate it drops frames right as the recorder returns to preview.
  static Future<String> _sha256(String filePath) => Isolate.run(() async {
    final digest = await File(
      filePath,
    ).openRead().transform(crypto.sha256).first;
    return digest.toString();
  });
}

/// Thrown by a factory from [C2paCreatorBindingFactory.boundTo] when the
/// account signed in is no longer the one it was bound to.
class CreatorBindingAccountChangedException implements Exception {
  /// Creates a [CreatorBindingAccountChangedException].
  const CreatorBindingAccountChangedException();

  @override
  String toString() =>
      'CreatorBindingAccountChangedException: the signed-in account changed';
}
