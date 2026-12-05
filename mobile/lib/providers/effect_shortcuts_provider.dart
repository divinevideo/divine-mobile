// ABOUTME: Provides the shared persistence owner for video editor effect
// ABOUTME: shortcuts (favorites and recent effects) across editor screens.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/effect_shortcuts_repository.dart';

/// Shared persistence owner for favorite and recently used video effects.
///
/// Every [VideoEditorScreen] reads from this provider so overlapping editors
/// serialize writes to [EffectShortcutsRepository.favoritesKey] and
/// [EffectShortcutsRepository.recentKey] through a single repository.
final effectShortcutsRepositoryProvider = Provider<EffectShortcutsRepository>(
  (ref) => EffectShortcutsRepository(ref.watch(sharedPreferencesProvider)),
);
