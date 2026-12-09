// ABOUTME: Keeps the Windows DPAPI map coherent across cooperating app processes
// ABOUTME: Installs before secure I/O and shares its lease with recovery transactions

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage_platform_interface/flutter_secure_storage_platform_interface.dart';
import 'package:openvine/services/file_storage_transaction.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

class WindowsSecureStorage {
  /// The pinned plugin's encrypted map and its cooperating-runner lease are
  /// durable account/device state, never disposable application caches.
  static const lockFileName = 'divine_secure_storage.lock';
  static const List<String> durableFileNames = [
    'flutter_secure_storage.dat',
    lockFileName,
  ];
  static FileStorageTransaction? _transaction;

  static FileStorageTransaction? get transaction => _transaction;

  /// The pinned Windows plugin loads and rewrites one DPAPI map per call.
  /// Wrap the platform singleton, rather than individual FlutterSecureStorage
  /// objects, so existing constant instances and package clients participate.
  /// This is a cooperating-current-runner boundary, not a lock honored by older
  /// app binaries or arbitrary clients of the plugin's file.
  static Future<void> initialize() async {
    if (kIsWeb || !Platform.isWindows || _transaction != null) return;
    final directory = await getApplicationSupportDirectory();
    final transaction = FileStorageTransaction(
      File(path.join(directory.path, lockFileName)),
    );
    FlutterSecureStoragePlatform.instance = SerializedSecureStoragePlatform(
      FlutterSecureStoragePlatform.instance,
      transaction,
    );
    _transaction = transaction;
  }
}

/// Retains the plugin's existing encryption, options and migration behavior.
/// Reads also acquire the lease because the plugin can migrate on read.
class SerializedSecureStoragePlatform extends FlutterSecureStoragePlatform {
  SerializedSecureStoragePlatform(this.delegate, this.transaction);

  final FlutterSecureStoragePlatform delegate;
  final FileStorageTransaction transaction;

  @override
  Future<void> write({
    required String key,
    required String value,
    required Map<String, String> options,
  }) => transaction.runPlatformOperation(
    () => delegate.write(key: key, value: value, options: options),
  );

  @override
  Future<String?> read({
    required String key,
    required Map<String, String> options,
  }) => transaction.runPlatformOperation(
    () => delegate.read(key: key, options: options),
  );

  @override
  Future<bool> containsKey({
    required String key,
    required Map<String, String> options,
  }) => transaction.runPlatformOperation(
    () => delegate.containsKey(key: key, options: options),
  );

  @override
  Future<void> delete({
    required String key,
    required Map<String, String> options,
  }) => transaction.runPlatformOperation(
    () => delegate.delete(key: key, options: options),
  );

  @override
  Future<Map<String, String>> readAll({required Map<String, String> options}) =>
      transaction.runPlatformOperation(
        () => delegate.readAll(options: options),
      );

  @override
  Future<void> deleteAll({required Map<String, String> options}) => transaction
      .runPlatformOperation(() => delegate.deleteAll(options: options));
}
