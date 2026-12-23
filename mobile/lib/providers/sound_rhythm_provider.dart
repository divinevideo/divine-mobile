// ABOUTME: Riverpod provider for what reads where a sound hits and how fast
// ABOUTME: it beats, so a music loop can snap to the beat.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/providers/remote_audio_cache_provider.dart';
import 'package:openvine/services/video_editor/sound_rhythm_service.dart';

/// Reads the rhythm of the sounds the music loop timing screen opens.
final soundRhythmServiceProvider = Provider<SoundRhythmService>(
  (ref) => SoundRhythmService(
    remoteAudioCache: ref.watch(remoteAudioCacheProvider),
  ),
);
