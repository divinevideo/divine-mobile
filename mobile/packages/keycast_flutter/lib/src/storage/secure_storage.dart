// ABOUTME: FlutterSecureStorage implementation of KeycastStorage
// ABOUTME: Provides secure credential storage on iOS/Android

import 'dart:async';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:keycast_flutter/src/models/exceptions.dart';
import 'package:keycast_flutter/src/storage/credential_transaction.dart';
import 'package:keycast_flutter/src/storage/keycast_storage.dart';

/// KeycastStorage implementation using FlutterSecureStorage
/// Provides secure credential storage on iOS/Android
class SecureKeycastStorage implements TransactionalKeycastStorage {
  SecureKeycastStorage([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;

  // FlutterSecureStorage objects and account containers all address the same
  // device slots. An adapter- or client-local lock cannot protect those slots.
  static final _credentials = CredentialTransaction();
  static final _refreshPauses = <String, _RefreshPause>{};

  /// Drains a refresh already in flight and pauses new requests for the
  /// outgoing owner. This lease must be resumed in the switch's finally block.
  /// It holds no native/activation lock while the switch activates its target.
  static Future<KeycastRefreshPause> pauseRefreshFor(String ownerPubkey) =>
      withCredentialTransaction(() async {
        final pause = _refreshPauses.putIfAbsent(
          ownerPubkey,
          _RefreshPause.new,
        );
        pause.users++;
        return KeycastRefreshPause._(
          () => withCredentialTransaction(() async {
            pause.users--;
            if (pause.users == 0) {
              _refreshPauses.remove(ownerPubkey);
              pause.resumed.complete();
            }
          }),
        );
      });

  @override
  Future<T> runRefreshCredentialTransaction<T>(
    String? ownerPubkey,
    Future<T> Function() operation,
  ) async {
    final nested = _credentials.isHeldByCurrentContext;
    while (true) {
      Future<void>? waiting;
      final result = await withCredentialTransaction<T?>(() async {
        final pauses = ownerPubkey == null
            ? _refreshPauses.values
            : [_refreshPauses[ownerPubkey]].whereType<_RefreshPause>();
        if (pauses.isNotEmpty) {
          if (nested) {
            throw OAuthNetworkException(
              'Refresh is paused during account switch',
            );
          }
          waiting = Future.wait(pauses.map((pause) => pause.resumed.future));
          return null;
        }
        return operation();
      });
      final paused = waiting;
      if (paused == null) return result as T;
      // Never wait for switch/activation while owning the native transaction.
      await paused;
    }
  }

  /// Serializes compound native credential operations. Refresh holds this
  /// through its existing bounded HTTP request, so a switch or sign-out can
  /// wait up to that request's timeout before preserving/clearing its result.
  static Future<T> withCredentialTransaction<T>(
    Future<T> Function() operation,
  ) => _credentials.run(operation);

  @override
  Future<T> runCredentialTransaction<T>(Future<T> Function() operation) =>
      withCredentialTransaction(operation);

  @override
  Future<String?> read(String key) async {
    return _storage.read(key: key);
  }

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) async {
    await _storage.delete(key: key);
  }
}

/// Outgoing refresh admission, independent of any individual OAuth client.
class KeycastRefreshPause {
  KeycastRefreshPause._(this._resume);
  final Future<void> Function() _resume;
  Future<void>? _resuming;

  Future<void> resume() => _resuming ??= _resume();
}

class _RefreshPause {
  int users = 0;
  final resumed = Completer<void>();
}
