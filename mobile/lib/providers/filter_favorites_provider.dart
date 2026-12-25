// ABOUTME: Provides the shared persistence owner for the video editor's
// ABOUTME: favorite filters across editor screens.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/filter_favorites_repository.dart';

/// Shared persistence owner for the favorite filters of the video editor.
final filterFavoritesRepositoryProvider = Provider<FilterFavoritesRepository>(
  (ref) => FilterFavoritesRepository(ref.watch(sharedPreferencesProvider)),
);
