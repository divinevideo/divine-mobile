// ABOUTME: Optional cipher key for containers without a device database override.

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The 64-hex (raw 32-byte) cipher key for the local database, or `null`
/// when the database should open unencrypted.
///
/// The database provider uses this only when creating its own connection.
/// Production supplies the device's already-configured database instead.
final dbCipherKeyProvider = Provider<String?>((ref) => null);
