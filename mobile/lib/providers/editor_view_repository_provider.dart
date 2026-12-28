// ABOUTME: Provides the shared persistence owner for how the video editor was
// ABOUTME: last used.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/repositories/editor_view_repository.dart';

/// Shared persistence owner for how the video editor was last used.
final editorViewRepositoryProvider = Provider<EditorViewRepository>(
  (ref) => EditorViewRepository(ref.watch(sharedPreferencesProvider)),
);
