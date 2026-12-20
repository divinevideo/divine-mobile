// ABOUTME: Keeps the audio of taken-down videos out of a creator's recap.

import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy;
import 'package:models/models.dart' show AudioEvent;
import 'package:nostr_sdk/nostr_sdk.dart' show AId, EventKind;
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';

/// Checks recap audio against the server's current sound takedowns.
///
/// A creator who merely turned off reuse keeps their sound in recaps of videos
/// already made with it, so this reads
/// [AudioReusePolicy.audioReuseSuppressed] and never
/// [AudioReusePolicy.allowAudioReuse].
class YearInReviewSoundTakedowns {
  /// [loadSound] returns null only for a sound that is known not to exist, and
  /// throws when it could not find out. For a video that was edited since its
  /// sound was used, it returns the newest version's sound, under another id.
  const YearInReviewSoundTakedowns({
    required Future<AudioEvent?> Function(String) loadSound,
    required Future<Map<String, AudioReusePolicy>> Function(Iterable<String>)
    refreshPolicies,
    Duration timeout = const Duration(seconds: 15),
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
  /// A clip whose sound no longer exists is silenced too: no one can say
  /// whether it was taken down. Throws what either lookup throws, so an outage
  /// stops the render instead of quietly muting clips.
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

  /// The addresses in [audioSources] whose sound is taken down now, or that
  /// the server gave no answer for.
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
    final sound = await _loadSound(id).timeout(_timeout);
    if (sound == null) return clip.silenced();
    final source = sound.sourceVideoReference;
    final hasSource = source != null && source.isNotEmpty;
    // A video's own sound always has an address, so one without is unknown.
    if (!hasSource && sound.isOriginalSound) return clip.silenced();
    return clip.withAudioSources({
      ...clip.audioSources,
      if (hasSource) source,
      // A takedown can also name a creator, and a standalone sound has no
      // source video to find that through. The server answers for the creator
      // of an address even when no video has it.
      AId(
        kind: EventKind.videoVertical,
        pubkey: sound.pubkey,
        dTag: id,
      ).toAString(),
    });
  }
}

/// A sound heard in a finished recap has since been taken down.
final class YearInReviewSoundTakenDownException implements Exception {
  const YearInReviewSoundTakenDownException();

  @override
  String toString() => 'YearInReviewSoundTakenDownException';
}
