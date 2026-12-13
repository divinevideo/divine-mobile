// ABOUTME: AES-256-GCM encrypted atomic file WalletLocalStore outside db_client.
// ABOUTME: Stores one random 32-byte key per account in FlutterSecureStorage.

import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path_provider/path_provider.dart';
import 'package:wallet_repository/wallet_repository.dart';

/// Encrypted atomic-write [WalletLocalStore] storing per-account Cashu WAL
/// state in `<appSupport>/wallet/<accountPubkey>.enc`, encrypted with a
/// per-account 32-byte AES-256-GCM key held in [FlutterSecureStorage].
///
/// Lives completely outside `db_client` so iOS/macOS builds never inherit
/// Drift schema migrations or wallet tables.
class SecureWalletLocalStore implements WalletLocalStore {
  /// Creates a [SecureWalletLocalStore].
  SecureWalletLocalStore({
    required FlutterSecureStorage secureStorage,
    Future<Directory> Function()? directoryProvider,
  }) : _secureStorage = secureStorage,
       _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  final FlutterSecureStorage _secureStorage;
  final Future<Directory> Function() _directoryProvider;
  final Random _random = Random.secure();

  static const _keyPrefix = 'divine_cashu_wal_key_v1_';

  /// Directory under the app support directory that holds the wallet files.
  ///
  /// Android backups must leave it out: its key stays in the Keystore, so a
  /// restored copy could never be read.
  static const directoryName = 'wallet';

  String _storageKey(String accountPubkey) =>
      '$_keyPrefix${accountPubkey.toLowerCase()}';

  Future<File> _blobFile(
    String accountPubkey, {
    required bool createDirectory,
  }) async {
    final base = await _directoryProvider();
    final dir = Directory('${base.path}/$directoryName');
    if (createDirectory && !dir.existsSync()) {
      await dir.create(recursive: true);
    }
    return File('${dir.path}/${accountPubkey.toLowerCase()}.enc');
  }

  Future<Uint8List?> _readKey(String accountPubkey) async {
    final encoded = await _secureStorage.read(key: _storageKey(accountPubkey));
    if (encoded == null || encoded.isEmpty) return null;
    try {
      final bytes = base64Decode(encoded);
      return bytes.length == 32 ? Uint8List.fromList(bytes) : null;
    } on FormatException {
      return null;
    }
  }

  Future<Uint8List> _readOrCreateKey(
    String accountPubkey, {
    required bool hasExistingWallet,
  }) async {
    final existing = await _readKey(accountPubkey);
    if (existing != null) return existing;
    if (hasExistingWallet) {
      throw StateError(
        'The encryption key for the saved wallet is unavailable',
      );
    }
    final fresh = Uint8List.fromList(
      List<int>.generate(32, (_) => _random.nextInt(256)),
    );
    await _secureStorage.write(
      key: _storageKey(accountPubkey),
      value: base64Encode(fresh),
    );
    return fresh;
  }

  /// Returns whether an encrypted wallet file currently exists on disk for
  /// [accountPubkey], without attempting to read or decrypt it.
  Future<bool> hasLocalWallet(String accountPubkey) async {
    final base = await _directoryProvider();
    final file = File(
      '${base.path}/$directoryName/${accountPubkey.toLowerCase()}.enc',
    );
    return file.existsSync();
  }

  @override
  Future<WalletLocalState?> read(String accountPubkey) async {
    final file = await _blobFile(accountPubkey, createDirectory: false);
    if (!file.existsSync()) return null;
    final key = await _readKey(accountPubkey);
    if (key == null) {
      throw StateError(
        'The encryption key for the saved wallet is unavailable',
      );
    }
    final bytes = await file.readAsBytes();
    final plaintext = decryptWalletBlob(key32: key, blob: bytes);
    return WalletLocalState.fromJsonString(plaintext);
  }

  @override
  Future<void> write(WalletLocalState state) async {
    final file = await _blobFile(state.accountPubkey, createDirectory: true);
    final key = await _readOrCreateKey(
      state.accountPubkey,
      hasExistingWallet: file.existsSync(),
    );
    final encrypted = encryptWalletBlob(
      key32: key,
      plaintext: state.toJsonString(),
    );
    final tmpFile = File('${file.path}.tmp');
    await tmpFile.writeAsBytes(encrypted, flush: true);
    await tmpFile.rename(file.path);
  }

  @override
  Future<void> delete(String accountPubkey) async {
    final file = await _blobFile(accountPubkey, createDirectory: false);
    if (file.existsSync()) {
      await file.delete();
    }
    final tmpFile = File('${file.path}.tmp');
    if (tmpFile.existsSync()) {
      await tmpFile.delete();
    }
    await _secureStorage.delete(key: _storageKey(accountPubkey));
  }
}
