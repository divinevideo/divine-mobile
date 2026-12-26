// ABOUTME: Keeps the audio of taken-down videos out of a creator's recap.

import 'dart:convert';

import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy;
import 'package:models/models.dart' show AudioEvent;
import 'package:nostr_sdk/nostr_sdk.dart' show AId, EventKind;
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:unified_logger/unified_logger.dart';

/// Checks recap audio against the server's current sound takedowns.
///
/// A creator who merely turned off reuse keeps their sound in recaps of videos
/// already made with it, so this reads
/// [AudioReusePolicy.audioReuseSuppressed] and never
/// [AudioReusePolicy.allowAudioReuse].
class YearInReviewSoundTakedowns {
  /// [loadSound] returns null only when the server says it has no such sound,
  /// because it was never there, was deleted or is hidden by moderation, and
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

  static const _logName = 'YearInReviewSoundTakedowns';

  final Future<AudioEvent?> Function(String) _loadSound;
  final Future<Map<String, AudioReusePolicy>> Function(Iterable<String>)
  _refreshPolicies;
  final Duration _timeout;

  /// Returns [clips] with every taken-down sound silenced, and each clip left
  /// audible carrying the videos its audio comes from.
  ///
  /// A clip whose sound or source cannot be checked is silenced too: no one can
  /// say whether it was taken down. Throws what either lookup throws, or a
  /// `TimeoutException` when a sound takes too long, so an outage stops the
  /// render instead of quietly muting clips.
  Future<List<YearInReviewRenderClip>> silence(
    List<YearInReviewRenderClip> clips,
  ) async {
    final traced = await Future.wait(clips.map(_trace));
    final reasons = await _takenDownReasons({
      for (final clip in traced)
        if (clip.includeAudio) ...clip.audioSources,
    });
    return List.unmodifiable([
      for (final clip in traced)
        switch (reasons.keys.where(clip.audioSources.contains).firstOrNull) {
          final address? => _silenceWithLog(
            clip,
            reason: reasons[address]!,
            target: address,
          ),
          null => clip,
        },
    ]);
  }

  /// The addresses in [audioSources] whose sound is taken down now, or that
  /// the policy lookup skips because they name no short video.
  ///
  /// Throws what the policy lookup throws.
  Future<Set<String>> takenDownAmong(Set<String> audioSources) async =>
      (await _takenDownReasons(audioSources)).keys.toSet();

  Future<Map<String, String>> _takenDownReasons(
    Set<String> audioSources,
  ) async {
    if (audioSources.isEmpty) return const {};
    final policies = await _refreshPolicies(audioSources);
    // Takedowns first, so a clip's log line names one ahead of a source that
    // could not be checked.
    return {
      for (final address in audioSources)
        if (policies[address]?.audioReuseSuppressed ?? false)
          address: 'taken_down',
      for (final address in audioSources)
        if (!policies.containsKey(address)) address: 'untraceable_source',
    };
  }

  Future<YearInReviewRenderClip> _trace(YearInReviewRenderClip clip) async {
    if (!clip.includeAudio) {
      // The page mutes a clip whose sound reference it cannot identify.
      return _silenceWithLog(
        clip,
        reason: 'unknown_sound',
        target: clip.audioSources.firstOrNull,
      );
    }
    if (clip.audioSources.isEmpty) {
      return _silenceWithLog(clip, reason: 'untraceable_clip');
    }
    final id = clip.soundEventId?.toLowerCase();
    if (id == null) return clip;
    final sound = await _loadSound(id).timeout(_timeout);
    if (sound == null) {
      return _silenceWithLog(
        clip,
        reason: 'sound_missing_or_hidden',
        target: id,
      );
    }
    final source = sound.sourceVideoReference;
    final hasSource = source != null && source.isNotEmpty;
    // A video's own sound always has an address, so one without is unknown.
    if (!hasSource && sound.isOriginalSound) {
      return _silenceWithLog(
        clip,
        reason: 'untraceable_original_sound',
        target: id,
      );
    }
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

  static YearInReviewRenderClip _silenceWithLog(
    YearInReviewRenderClip clip, {
    required String reason,
    String? target,
  }) {
    // Addresses can contain arbitrary d-tags from published events. Escape
    // line breaks without dropping any part of the target.
    final detail = target == null ? reason : '$reason (${jsonEncode(target)})';
    Log.info(
      'Muted recap clip ${clip.title} audio: $detail',
      name: _logName,
      category: LogCategory.video,
    );
    return clip.silenced();
  }
}

/// A sound heard in a finished recap has since been taken down.
final class YearInReviewSoundTakenDownException implements Exception {
  const YearInReviewSoundTakenDownException();

  @override
  String toString() => 'YearInReviewSoundTakenDownException';
}
