// ABOUTME: Dependencies for finding sounds that fit the video being edited.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';

/// The device's image classifier, which labels a video's frames without
/// sending them anywhere.
final frameLabelerProvider = Provider<FrameLabeler>((ref) => FrameLabeler());
