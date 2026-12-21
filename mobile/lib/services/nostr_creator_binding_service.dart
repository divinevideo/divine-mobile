import 'dart:convert';

import 'package:bip340/bip340.dart' as schnorr;
import 'package:crypto/crypto.dart';
import 'package:meta/meta.dart';
import 'package:openvine/services/auth/nostr_identity.dart';

@immutable
class CreatorSocialHandle {
  const CreatorSocialHandle({required this.platform, required this.handle});

  final String platform;
  final String handle;

  Map<String, String> toJson() => {'platform': platform, 'handle': handle};
}

@immutable
class CreatorBindingClaims {
  const CreatorBindingClaims({
    this.nip05,
    this.website,
    this.socialHandles = const <CreatorSocialHandle>[],
  });

  final String? nip05;
  final String? website;
  final List<CreatorSocialHandle> socialHandles;

  Map<String, dynamic> toJson() {
    final sortedHandles = List<CreatorSocialHandle>.of(socialHandles)
      ..sort((left, right) {
        final platformCompare = left.platform.compareTo(right.platform);
        if (platformCompare != 0) {
          return platformCompare;
        }
        return left.handle.compareTo(right.handle);
      });

    return <String, dynamic>{
      if (nip05 != null) 'nip05': nip05,
      if (website != null) 'website': website,
      if (sortedHandles.isNotEmpty)
        'social_handles': sortedHandles
            .map((handle) => handle.toJson())
            .toList(growable: false),
    };
  }
}

@immutable
class CreatorBindingHardBinding {
  const CreatorBindingHardBinding({required this.alg, required this.value});

  final String alg;
  final String value;

  Map<String, String> toJson() => {'alg': alg, 'value': value};
}

@immutable
class NostrCreatorBindingAssertion {
  const NostrCreatorBindingAssertion({
    required this.assertionLabel,
    required this.payloadJson,
    required this.signature,
    required this.pubkey,
  });

  final String assertionLabel;
  final String payloadJson;
  final String signature;
  final String pubkey;
}

/// A creator binding for a manifest that is still being put together.
///
/// The binding signs the manifest's hard binding, which depends on the size
/// of everything in the manifest, the binding included. So the manifest is
/// laid out twice: once with [placeholder], to learn its hard binding, and
/// then with the assertion [sign] returns for it. That one has the same size,
/// which leaves the hard binding as it was.
class PendingCreatorBinding {
  const PendingCreatorBinding({
    required this.placeholder,
    required Future<NostrCreatorBindingAssertion?> Function(String digest) sign,
  }) : _sign = sign;

  /// The assertion with nothing signed yet, exactly as large as the real one.
  final NostrCreatorBindingAssertion placeholder;

  final Future<NostrCreatorBindingAssertion?> Function(String digest) _sign;

  /// The account the binding names.
  String get pubkey => placeholder.pubkey;

  /// Signs [hardBindingDigest], the digest `C2paHardBinding` gives for the
  /// manifest, or returns null when the account cannot sign it.
  Future<NostrCreatorBindingAssertion?> sign(String hardBindingDigest) =>
      _sign(hardBindingDigest);
}

/// Starts the creator binding of a C2PA manifest about to be signed, or
/// returns null when there is none to give.
typedef CreatorBindingSource = PendingCreatorBinding? Function();

class NostrCreatorBindingService {
  NostrCreatorBindingService({
    required NostrIdentity? identity,
    DateTime Function()? now,
  }) : _identity = identity,
       _now = now ?? DateTime.now;

  static const assertionLabel = 'video.divine.nostr.creator_binding';
  static const signatureAlgorithm = 'nostr.secp256k1';

  /// Algorithm of the digest in `hard_binding`.
  static const digestAlgorithm = 'sha256';

  /// Payload version whose `hard_binding` is the SHA-256 of the file the
  /// binding was made for, as [createAssertion] writes it for a published
  /// video.
  static const fileBindingVersion = 1;

  /// Payload version whose `hard_binding` is the digest of the hard binding
  /// of the C2PA manifest the assertion sits in, as [prepareManifestBinding]
  /// writes it.
  static const manifestBindingVersion = 2;

  static final RegExp _hex64 = RegExp(r'^[0-9a-f]{64}$');
  static final RegExp _hex128 = RegExp(r'^[0-9a-f]{128}$');

  /// Returns the pubkey that signed a creator binding for the manifest whose
  /// hard binding has the digest [hardBindingDigest], or null when
  /// [assertionData] is not one or its signature does not verify.
  ///
  /// A binding made for another manifest, such as one copied out of it, names
  /// another digest and is not one. Neither is a [fileBindingVersion] binding:
  /// it signs the hash of a file that no longer exists once it is signed, so
  /// nothing ties it to the manifest it sits in.
  ///
  /// The signed bytes are the payload without its `signature`, encoded in the
  /// field order [prepareManifestBinding] writes. That order is rebuilt here
  /// from the parsed values rather than taken from [assertionData], because a
  /// C2PA reader may hand the assertion back with its keys reordered. A payload
  /// with any field this version does not write is rejected.
  static String? verifiedSigner(
    Map<String, dynamic> assertionData, {
    required String hardBindingDigest,
  }) {
    try {
      if (assertionData['version'] != manifestBindingVersion) return null;
      final pubkey = assertionData['pubkey'];
      final signature = assertionData['signature'];
      if (pubkey is! String || !_hex64.hasMatch(pubkey)) return null;
      if (signature is! String || !_hex128.hasMatch(signature)) return null;
      if (assertionData['sig_alg'] != signatureAlgorithm) return null;

      const known = {
        'version',
        'pubkey',
        'sig_alg',
        'created_at',
        'claims',
        'referenced_assertions',
        'hard_binding',
        'signature',
      };
      if (assertionData.keys.any((key) => !known.contains(key))) return null;

      final claims = assertionData['claims'] as Map<String, dynamic>;
      final hardBinding = assertionData['hard_binding'] as Map<String, dynamic>;
      if (hardBinding['alg'] != digestAlgorithm ||
          hardBinding['value'] != hardBindingDigest) {
        return null;
      }
      final handles = claims['social_handles'] as List<dynamic>?;
      final unsignedPayload = <String, dynamic>{
        'version': assertionData['version'],
        'pubkey': pubkey,
        'sig_alg': signatureAlgorithm,
        'created_at': assertionData['created_at'],
        'claims': <String, dynamic>{
          if (claims['nip05'] != null) 'nip05': claims['nip05'],
          if (claims['website'] != null) 'website': claims['website'],
          if (handles != null)
            'social_handles': [
              for (final handle in handles.cast<Map<String, dynamic>>())
                {'platform': handle['platform'], 'handle': handle['handle']},
            ],
        },
        'referenced_assertions': assertionData['referenced_assertions'],
        'hard_binding': {
          'alg': hardBinding['alg'],
          'value': hardBinding['value'],
        },
      };
      final digest = sha256
          .convert(utf8.encode(jsonEncode(unsignedPayload)))
          .toString();
      return schnorr.verify(pubkey, digest, signature) ? pubkey : null;
    } on Object {
      // Anything malformed in an untrusted manifest is simply not a binding.
      return null;
    }
  }

  final NostrIdentity? _identity;
  final DateTime Function() _now;

  /// Builds a signed [fileBindingVersion] binding for the publish metadata of
  /// a posted video. It is never embedded in a manifest, and [verifiedSigner]
  /// rejects it; [prepareManifestBinding] makes the ones that are.
  ///
  /// Returns `null` when the active identity does not support canonical
  /// payload signing (e.g. Divine OAuth without a local key and without a
  /// backend `sign_canonical` RPC method, NIP-46 bunker, NIP-55 amber, NIP-07
  /// extension).
  /// Callers treat null as "skip the binding" and proceed without it.
  ///
  /// Throws [StateError] only when there is no authenticated identity at
  /// all, which indicates a programmer error in the calling flow.
  Future<NostrCreatorBindingAssertion?> createAssertion({
    required CreatorBindingClaims claims,
    required CreatorBindingHardBinding hardBinding,
    required List<String> referencedAssertions,
  }) async {
    final identity = _requireIdentity();
    return _sign(
      identity,
      _unsignedPayload(
        version: fileBindingVersion,
        pubkey: identity.pubkey,
        createdAt: _createdAt(),
        claims: claims,
        referencedAssertions: referencedAssertions,
        hardBinding: hardBinding,
      ),
    );
  }

  /// Starts a creator binding for a C2PA manifest about to be signed.
  ///
  /// The account, the claims and the time are fixed here, so switching
  /// accounts while the file is being signed does not change whom the
  /// binding names.
  ///
  /// Returns null when the active identity can never sign one (see
  /// [NostrIdentity.canSignCanonicalPayload]). Throws [StateError] when there
  /// is no authenticated identity.
  PendingCreatorBinding? prepareManifestBinding({
    required CreatorBindingClaims claims,
    required List<String> referencedAssertions,
  }) {
    final identity = _requireIdentity();
    if (!identity.canSignCanonicalPayload) return null;
    final createdAt = _createdAt();
    Map<String, dynamic> payloadFor(String digest) => _unsignedPayload(
      version: manifestBindingVersion,
      pubkey: identity.pubkey,
      createdAt: createdAt,
      claims: claims,
      referencedAssertions: referencedAssertions,
      hardBinding: CreatorBindingHardBinding(
        alg: digestAlgorithm,
        value: digest,
      ),
    );
    return PendingCreatorBinding(
      placeholder: _assertion(payloadFor('0' * 64), '0' * 128),
      sign: (digest) async {
        final assertion = await _sign(identity, payloadFor(digest));
        // Any other length would move the hard binding it was signed for.
        return assertion != null && _hex128.hasMatch(assertion.signature)
            ? assertion
            : null;
      },
    );
  }

  NostrIdentity _requireIdentity() =>
      _identity ??
      (throw StateError('No authenticated Nostr identity available'));

  String _createdAt() => _now().toUtc().toIso8601String();

  static Map<String, dynamic> _unsignedPayload({
    required int version,
    required String pubkey,
    required String createdAt,
    required CreatorBindingClaims claims,
    required List<String> referencedAssertions,
    required CreatorBindingHardBinding hardBinding,
  }) => <String, dynamic>{
    'version': version,
    'pubkey': pubkey,
    'sig_alg': signatureAlgorithm,
    'created_at': createdAt,
    'claims': claims.toJson(),
    'referenced_assertions': List<String>.of(referencedAssertions)..sort(),
    'hard_binding': hardBinding.toJson(),
  };

  static Future<NostrCreatorBindingAssertion?> _sign(
    NostrIdentity identity,
    Map<String, dynamic> unsignedPayload,
  ) async {
    final signature = await identity.signCanonicalPayload(
      utf8.encode(jsonEncode(unsignedPayload)),
    );
    // Identity can't produce a canonical signature (RPC-only without
    // backend support, or remote signers whose protocol lacks it). The caller
    // goes on without a binding.
    if (signature == null || signature.isEmpty) return null;
    return _assertion(unsignedPayload, signature);
  }

  static NostrCreatorBindingAssertion _assertion(
    Map<String, dynamic> unsignedPayload,
    String signature,
  ) => NostrCreatorBindingAssertion(
    assertionLabel: assertionLabel,
    payloadJson: jsonEncode(<String, dynamic>{
      ...unsignedPayload,
      'signature': signature,
    }),
    signature: signature,
    pubkey: unsignedPayload['pubkey'] as String,
  );
}
