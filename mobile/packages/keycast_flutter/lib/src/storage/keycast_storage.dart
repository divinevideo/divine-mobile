// ABOUTME: Abstract storage interface for Keycast credentials
// ABOUTME: Async interface compatible with FlutterSecureStorage

/// Abstract storage interface for persisting Keycast credentials
/// Async interface compatible with FlutterSecureStorage
abstract class KeycastStorage {
  /// Read a value from storage
  Future<String?> read(String key);

  /// Write a value to storage
  Future<void> write(String key, String value);

  /// Delete a value from storage
  Future<void> delete(String key);
}

/// In-memory storage implementation for testing or temporary use
class MemoryKeycastStorage implements KeycastStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async {
    return _data[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

/// Optional compound-credential coordination for a shared device backend.
/// Custom and in-memory adapters retain their existing storage contract.
abstract interface class TransactionalKeycastStorage implements KeycastStorage {
  Future<T> runCredentialTransaction<T>(Future<T> Function() operation);

  Future<T> runRefreshCredentialTransaction<T>(
    String? ownerPubkey,
    Future<T> Function() operation,
  );
}

/// Uses the backend's transaction when it supplies one.
Future<T> runKeycastCredentialTransaction<T>(
  KeycastStorage storage,
  Future<T> Function() operation,
) => storage is TransactionalKeycastStorage
    ? storage.runCredentialTransaction(operation)
    : operation();

/// Refresh admission can be paused while an outgoing account is archived and
/// the incoming account is activated, without holding the native storage lock.
Future<T> runKeycastRefreshTransaction<T>(
  KeycastStorage storage,
  String? ownerPubkey,
  Future<T> Function() operation,
) => storage is TransactionalKeycastStorage
    ? storage.runRefreshCredentialTransaction(ownerPubkey, operation)
    : operation();
