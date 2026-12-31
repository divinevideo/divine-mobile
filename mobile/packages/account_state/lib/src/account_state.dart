import 'package:account_state/src/account_state_exception.dart';

/// One account's durable state, kept per field and synced between its devices.
///
/// `AccountStateRepository` implements this. Repositories that keep choices in
/// account state depend on this interface instead of on that repository.
abstract interface class AccountState {
  /// Hex public key of the account this state belongs to.
  String get pubkey;

  /// Every known field and its value.
  Map<String, Object?> get values;

  /// Emits [values] after each change, from this device or another.
  Stream<Map<String, Object?>> get changes;

  /// The value stored under [key], or null when it is absent or null.
  Object? value(String key);

  /// Whether a value is stored under [key], null included.
  bool contains(String key);

  /// Stores [value] under [key] on this device. After [start] it also syncs.
  ///
  /// Throws an [AccountStateException] when it cannot be stored, and a
  /// [StateError] after [close].
  Future<void> setValue(String key, Object? value);

  /// Imports the fields of [values] that are absent. Any later choice wins
  /// over an imported one.
  ///
  /// Throws an [AccountStateException] when they cannot be stored, and a
  /// [StateError] after [close].
  Future<void> seed(Map<String, Object?> values);

  /// Starts listening for changes from other devices.
  ///
  /// Throws a [StateError] after [close].
  Future<void> start();

  /// Merges this device's state with the relays' and publishes pending changes.
  ///
  /// [beforeMerge] runs while the relays are read, and [onReconciled] once the
  /// merged state is available, before it is published. Does nothing after
  /// [close].
  ///
  /// Throws an [AccountStateException] when the relays cannot be read in full,
  /// the signer cannot be used or no relay stores the result, and a
  /// [FormatException] for stored state it does not understand.
  Future<void> synchronize({
    Future<void> Function()? beforeMerge,
    void Function()? onReconciled,
  });

  /// Stops syncing and waits for writes that have already started.
  Future<void> close();
}
