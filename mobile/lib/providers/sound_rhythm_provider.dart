// ABOUTME: Riverpod provider for what reads where a sound hits and how fast
// ABOUTME: it beats, so a music loop can snap to the beat.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';

/// Reads the rhythm of the sounds the music loop timing screen opens. One for
/// the app, so a network sound opened again is not downloaded again.
final soundRhythmServiceProvider = Provider<SoundRhythmService>(
  (_) => SoundRhythmService(),
);
