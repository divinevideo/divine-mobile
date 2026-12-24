/// How an update started inside the app ended.
enum InAppUpdateOutcome {
  /// The store took the update over. The app restarts once it is installed.
  accepted,

  /// The user closed the store's update screen.
  canceled,

  /// The store has no update this install can take inside the app, or could
  /// not be asked.
  unavailable,

  /// The store's update screen could not open, or the update it ran failed.
  failed,
}

/// Thrown when the store cannot say whether it has an update.
class InAppUpdaterException implements Exception {
  /// Creates an [InAppUpdaterException] with the given [message].
  const InAppUpdaterException(this.message);

  /// What went wrong.
  final String message;

  @override
  String toString() => 'InAppUpdaterException: $message';
}

/// Updates the app from inside it, through the store that installed it.
abstract interface class InAppUpdater {
  /// Whether the store has a newer version for this install.
  ///
  /// Throws [InAppUpdaterException] when the store cannot be asked.
  Future<bool> isUpdateAvailable();

  /// The version code of the newer version the store has for this install, or
  /// null when it has none.
  ///
  /// Throws [InAppUpdaterException] when the store cannot be asked.
  Future<int?> availableVersionCode();

  /// Opens the store's full-screen update, which installs the update and
  /// restarts the app.
  ///
  /// Reports every failure as an [InAppUpdateOutcome] rather than throwing:
  /// the caller opens the store link on [InAppUpdateOutcome.unavailable] and
  /// [InAppUpdateOutcome.failed].
  Future<InAppUpdateOutcome> startImmediateUpdate();
}

/// Opens [uri] outside the app and returns whether it opened.
typedef StoreLinkOpener = Future<bool> Function(Uri uri);
