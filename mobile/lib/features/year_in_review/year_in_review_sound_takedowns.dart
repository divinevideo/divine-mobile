// ABOUTME: Keeps the audio of taken-down videos out of a creator's recap.

import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy;
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:unified_logger/unified_logger.dart';

/// Checks recap audio against the server's current sound takedowns.
///
/// Only a takedown silences a clip. A creator who merely turned off reuse
/// keeps their sound in recaps of videos already made with it, so this reads
/// [AudioReusePolicy.audioReuseSuppressed] and never
/// [AudioReusePolicy.allowAudioReuse].
class YearInReviewSoundTakedowns {
  const YearInReviewSoundTakedowns({
    required Future<AudioEvent?> Function(String) loadSound,
    required Future<Map<String, AudioReusePolicy>> Function(Iterable<String>)
    refreshPolicies,
    Duration timeout = const Duration(seconds: 3),
  }) : _loadSound = loadSound,
       _refreshPolicies = refreshPolicies,
       _timeout = timeout;

  final Future<AudioEvent?> Function(String) _loadSound;
  final Future<Map<String, AudioReusePolicy>> Function(Iterable<String>)
  _refreshPolicies;
  final Duration _timeout;

  /// Returns [clips] with every taken-down sound silenced, and each clip left
  /// audible carrying the videos its audio comes from.
  ///
  /// A clip whose audio cannot be traced to its videos is silenced too: no one
  /// can say whether that sound was taken down. Throws what the policy lookup
  /// throws, so an outage stops the render instead of muting the whole recap.
  Future<List<YearInReviewRenderClip>> silence(
    List<YearInReviewRenderClip> clips,
  ) async {
    final traced = await Future.wait([
      for (final clip in clips)
        if (clip.includeAudio) _trace(clip) else Future.value(clip),
    ]);
    final takenDown = await takenDownAmong({
      for (final clip in traced)
        if (clip.includeAudio) ...clip.audioSources,
    });
    return List.unmodifiable([
      for (final clip in traced)
        if (clip.audioSources.any(takenDown.contains))
          clip.silenced()
        else
          clip,
    ]);
  }

  /// The video addresses in [audioSources] whose sound is taken down now, or
  /// that the server gave no answer for.
  ///
  /// Throws what the policy lookup throws.
  Future<Set<String>> takenDownAmong(Set<String> audioSources) async {
    if (audioSources.isEmpty) return const {};
    final policies = await _refreshPolicies(audioSources);
    return {
      for (final address in audioSources)
        if (policies[address]?.audioReuseSuppressed ?? true) address,
    };
  }

  Future<YearInReviewRenderClip> _trace(YearInReviewRenderClip clip) async {
    if (clip.audioSources.isEmpty) return clip.silenced();
    final id = clip.soundEventId?.toLowerCase();
    if (id == null) return clip;
    final AudioEvent? sound;
    try {
      sound = await _loadSound(id).timeout(_timeout);
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Recap sound source lookup failed for $id',
        name: 'YearInReviewSoundTakedowns',
        category: .video,
        error: error.runtimeType,
        stackTrace: stackTrace,
      );
      return clip.silenced();
    }
    if (sound == null || sound.attributionEventId?.toLowerCase() != id) {
      return clip.silenced();
    }
    final source = sound.sourceVideoReference;
    if (source == null || source.isEmpty) {
      // A standalone sound has no source video a takedown could name. A
      // video's own sound always should, so a missing address is unknown.
      return sound.isOriginalSound ? clip.silenced() : clip;
    }
    return clip.withAudioSources({...clip.audioSources, source});
  }
}
