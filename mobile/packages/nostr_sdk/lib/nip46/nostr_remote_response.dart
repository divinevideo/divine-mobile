import 'dart:convert';

import '../signer/nostr_signer.dart';
import '../utils/string_util.dart';

class NostrRemoteResponse {
  String id;

  String result;

  String? error;

  NostrRemoteResponse(this.id, this.result, {this.error});

  /// Whether this is a NIP-46 auth challenge: [result] is the literal
  /// `auth_url` marker and [error] carries the URL the user must visit to
  /// authenticate out-of-band. The signer answers later on the same request
  /// id. An `auth_url` marker without a URL is malformed and not a challenge.
  bool get isAuthChallenge =>
      result == 'auth_url' && error != null && error!.isNotEmpty;

  static Future<NostrRemoteResponse?> decrypt(
    String ciphertext,
    NostrSigner signer,
    String pubkey,
  ) async {
    var plaintext = await signer.nip44Decrypt(pubkey, ciphertext);
    if (StringUtil.isNotBlank(plaintext)) {
      final Object? jsonMap;
      try {
        jsonMap = jsonDecode(plaintext!);
      } on FormatException {
        // A parser exception includes its source, which may carry a pairing
        // credential. Treat malformed JSON as an invalid response.
        return null;
      }
      if (jsonMap is! Map<String, dynamic>) return null;

      var id = jsonMap["id"];
      var result = jsonMap["result"];
      var error = jsonMap["error"];

      // NIP-46: the `error` field's "presence indicates an error with the
      // request", so an error reply without a `result` is still a reply,
      // even when the error is empty. An empty error beside a result is
      // read as absent, since some bunkers send one with every success.
      final hasError =
          error is String && (error.isNotEmpty || result is! String);
      if (id is String && (result is String || hasError)) {
        return NostrRemoteResponse(
          id,
          result is String ? result : '',
          error: hasError ? error : null,
        );
      }
    }

    return null;
  }

  Future<String?> encrypt(NostrSigner signer, String pubkey) async {
    Map<String, dynamic> jsonMap = {};
    jsonMap["id"] = id;
    jsonMap["result"] = result;
    if (StringUtil.isNotBlank(error)) {
      jsonMap["error"] = error;
    }

    var jsonStr = jsonEncode(jsonMap);
    return await signer.nip44Encrypt(pubkey, jsonStr);
  }

  @override
  String toString() {
    return "$id $result $error";
  }
}
