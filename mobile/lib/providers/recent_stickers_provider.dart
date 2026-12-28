// ABOUTME: Provides the shared persistence owner for the stickers the creator
// ABOUTME: used last in the video editor.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';

/// Shared persistence owner for the video editor's recent stickers.
final recentStickersRepositoryProvider = Provider<RecentStickersRepository>(
  (ref) => RecentStickersRepository(ref.watch(sharedPreferencesProvider)),
);
