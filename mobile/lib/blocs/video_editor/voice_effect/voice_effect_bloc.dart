// ABOUTME: Bloc behind the voice-effect sheet of a timeline sound: loops an
// ABOUTME: audition of every setting and bakes the kept one into its audio.

import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart'
    show AudioEvent, AudioSourceKind, VoiceEffect;
import 'package:openvine/blocs/video_editor/voice_effect/voice_effect_preset.dart';
import 'package:openvine/extensions/audio_event_speed.dart';
import 'package:openvine/services/video_editor/voice_effect_service.dart';
import 'package:openvine/utils/audio_mime_type.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';

part 'voice_effect_event.dart';
part 'voice_effect_state.dart';

/// Lets the creator hear and pick a voice effect and noise reduction for one
/// timeline sound, [VoiceEffectState.track] — a voice-over, an imported or
/// extracted track, or a bundled, published or provider sound — and bakes the
/// pick into its audio once they confirm. A preset that also slows the sound
/// picks its speed with it, which is heard in the audition and handed over
/// with the result.
///
/// Every setting is looped over the stretch of the sound the track plays on
/// the timeline, so it is heard before it is kept. Any setting but the sound
/// as it came and the one the track already plays is rendered first, and a
/// newer setting cancels the rendering of an older one.
///
/// The baked track lands in [VoiceEffectState.result] under a new id:
/// timeline waveforms and the preview's audio are keyed by track id, and
/// [AudioEvent] equality ignores the file, so a track whose file changed in
/// place would keep showing and playing the old one.
class VoiceEffectBloc extends Bloc<VoiceEffectEvent, VoiceEffectState> {
  /// Creates the bloc for [track], starting from its current setting.
  ///
  /// The bloc owns [player] and disposes it on close. [clock] stamps the
  /// baked track's id.
  VoiceEffectBloc({
    required AudioEvent track,
    required VoiceEffectService service,
    required AudioClipPlayer player,
    DateTime Function()? clock,
  }) : _service = service,
       _player = player,
       _clock = clock ?? DateTime.now,
       super(
         VoiceEffectState(
           track: track,
           preset: VoiceEffectPreset.closestTo(
             track.voiceEffect,
             playbackSpeed: track.playbackSpeed,
           ),
           effect: track.voiceEffect,
           noiseReduction: track.noiseReduction,
           playbackSpeed: track.playbackSpeed,
         ),
       ) {
    on<VoiceEffectSettingsChanged>(
      _onSettingsChanged,
      transformer: restartable(),
    );
    on<VoiceEffectApplyRequested>(
      _onApplyRequested,
      transformer: droppable(),
    );
    // The clipped source loops by hand: ClippingAudioSource with
    // LoopMode.one is unreliable (see AudioTimingCubit).
    _loopSubscription = _player.completionStream.listen(
      (_) => runDetached(
        _restartAudition(),
        'restart voice-effect audition',
        logName: _logName,
        category: LogCategory.video,
      ),
    );
  }

  final VoiceEffectService _service;
  final AudioClipPlayer _player;
  final DateTime Function() _clock;
  late final StreamSubscription<void> _loopSubscription;

  static const _logName = 'VoiceEffectBloc';

  /// Matches the suffix an earlier pick left on a track id, so repeated
  /// changes replace it instead of growing the id each time.
  static final _effectIdSuffix = RegExp(r'_fx\d+$');

  Future<void> _onSettingsChanged(
    VoiceEffectSettingsChanged event,
    Emitter<VoiceEffectState> emit,
  ) async {
    if (_isFinishing) return;
    final preset = event.preset;
    final (:shown, :effect) = _settingAfter(event);
    final noiseReduction = event.noiseReduction ?? state.noiseReduction;
    final playbackSpeed = preset == null
        ? state.playbackSpeed
        : preset.playbackSpeed ?? state.speedWithoutPreset;
    final track = state.track;
    final source = track.originalSource;
    final isAuditioned = event.audition && source != null;
    emit(
      state.copyWith(
        preset: shown,
        effect: effect,
        noiseReduction: noiseReduction,
        playbackSpeed: playbackSpeed,
        status: VoiceEffectStatus.editing,
        audition: isAuditioned
            ? VoiceEffectAudition.preparing
            : VoiceEffectAudition.none,
      ),
    );
    if (!isAuditioned) return;

    // Scoped above the try so the generic Exception catch below can still
    // discard a rendered audition that the player failed to open — otherwise
    // the WAV lingers in temp until bloc.close() clears the directory.
    AudioSourceConfig? audition;
    var rendered = false;
    try {
      // What the track already plays, and the sound as it came, need no
      // rendering; they loop over the stretch the track plays.
      if (effect == track.voiceEffect &&
          noiseReduction == track.noiseReduction) {
        audition = _stretchOf(track.resolvedSource ?? source);
      } else if (effect.isNone && !noiseReduction) {
        audition = _stretchOf(source);
      } else {
        // Rendered from that stretch only, so it loops whole.
        audition = AudioSourceConfig.file(
          await _service.renderAudition(
            source: source,
            effect: effect,
            noiseReduction: noiseReduction,
            start: track.startOffset,
            length: _stretchLength,
          ),
        );
        rendered = true;
      }
      // A newer setting, the creator confirming, or the sheet closing has
      // overtaken this one while it rendered.
      if (emit.isDone || _isFinishing) {
        if (rendered) await _service.discardAudition(audition.uri);
        return;
      }
      final started = await _loop(audition, isCancelled: () => emit.isDone);
      if (!started || emit.isDone || _isFinishing) {
        if (rendered) await _service.discardAudition(audition.uri);
        return;
      }
      final previous = state.auditionPath;
      emit(
        state.copyWith(
          audition: VoiceEffectAudition.playing,
          auditionPath: audition.uri,
        ),
      );
      if (previous != null && previous != audition.uri) {
        await _service.discardAudition(previous);
      }
    } on VoiceEffectException catch (e, stackTrace) {
      // Expected failure (decode / file IO), so not reportable.
      addError(e, stackTrace);
      emit(
        state.copyWith(
          status: VoiceEffectStatus.failure,
          audition: VoiceEffectAudition.none,
        ),
      );
    } on Exception catch (e, stackTrace) {
      // The player could not open the audition; the setting can still be
      // kept, it just cannot be heard here.
      if (rendered && audition != null) {
        await _service.discardAudition(audition.uri);
      }
      Log.warning(
        'Failed to play voice-effect audition: $e',
        name: _logName,
        category: LogCategory.video,
      );
      addError(e, stackTrace);
      emit(state.copyWith(audition: VoiceEffectAudition.none));
    }
  }

  /// The setting [event] asks for, and the preset to show for it: the one it
  /// picks, else the one shown now for as long as that still says what the
  /// setting sounds like.
  ({VoiceEffectPreset shown, VoiceEffect effect}) _settingAfter(
    VoiceEffectSettingsChanged event,
  ) {
    final shown = state.preset;
    if (event.preset case final preset?) {
      return (shown: preset, effect: preset.effectAt(event.strength));
    }
    if (event.strength case final strength?) {
      return (
        shown: shown,
        effect: shown.withStrength(state.effect, strength),
      );
    }
    final effect = event.effect;
    if (effect == null || shown.describes(effect)) {
      return (shown: shown, effect: effect ?? state.effect);
    }
    return (
      shown: VoiceEffectPreset.closestTo(
        effect,
        playbackSpeed: state.playbackSpeed,
      ),
      effect: effect,
    );
  }

  Future<void> _onApplyRequested(
    VoiceEffectApplyRequested event,
    Emitter<VoiceEffectState> emit,
  ) async {
    if (_isFinishing) return;
    final track = state.track;
    final source = track.originalSource;
    // The status changes before the audition stops, so one that finishes
    // rendering meanwhile sees it and discards itself instead of playing on.
    if (!state.hasChanges || source == null) {
      emit(state.copyWith(status: VoiceEffectStatus.done));
      await _stopAudition();
      return;
    }

    // An unsettled pick still has the previous clip's path. Only resume a
    // clip that was already playing for the current setting.
    final resumeAudition = state.audition == VoiceEffectAudition.playing;
    emit(
      state.copyWith(
        status: VoiceEffectStatus.applying,
        audition: VoiceEffectAudition.none,
      ),
    );
    await _stopAudition();
    try {
      final baseId = track.id.replaceFirst(_effectIdSuffix, '');
      final id = '${baseId}_fx${_clock().microsecondsSinceEpoch}';
      final AudioEvent result;
      if (state.effect.isNone && !state.noiseReduction) {
        // A track that plays its sound itself only changes speed: slowed +
        // reverb picked, then its effect slid back to nothing.
        result =
            (track.playsProcessedCopy ? _unprocessed(track, source) : track)
                .copyWith(id: id, playbackSpeed: _resultSpeed);
      } else {
        final processed = await _service.process(
          source: source,
          effect: state.effect,
          noiseReduction: state.noiseReduction,
        );
        result = track.copyWith(
          id: id,
          url: processed.path,
          mimeType: processed.mimeType,
          // processed.path always ends in .wav today so audioMimeTypeForPath
          // returns audio/wav here, but keep the clear flag paired with the
          // mime for symmetry with [_unprocessed] and the overlay's
          // _changeVoice — a future decoder that returns null would otherwise
          // silently carry the previous (non-wav) mime over.
          clearMimeType: processed.mimeType == null,
          voiceEffect: state.effect,
          noiseReduction: state.noiseReduction,
          playbackSpeed: _resultSpeed,
          // A track already playing a copy keeps the sound it came from.
          originalUrl: track.playsProcessedCopy ? null : track.url,
          originalMimeType: track.playsProcessedCopy ? null : track.mimeType,
        );
      }
      emit(state.copyWith(status: VoiceEffectStatus.done, result: result));
    } on VoiceEffectException catch (e, stackTrace) {
      // Expected failure (decode / file IO), so not reportable: the sheet
      // stays open on a failure status and the creator can try again.
      addError(e, stackTrace);
      emit(
        state.copyWith(
          status: VoiceEffectStatus.failure,
          audition: resumeAudition
              ? VoiceEffectAudition.playing
              : VoiceEffectAudition.none,
        ),
      );
      if (!resumeAudition) return;
      runDetached(
        _restartAudition(),
        'resume voice-effect audition after a failed save',
        logName: _logName,
        category: LogCategory.video,
      );
    }
  }

  /// The speed to hand over with the result: `null` keeps the track's speed
  /// ramp, which a speed would replace.
  double? get _resultSpeed => state.keepsSpeedRamp ? null : state.playbackSpeed;

  /// [track] playing the sound it was processed from, [source], again.
  ///
  /// Must only be called on a track that plays a processed copy — a track
  /// with no [AudioEvent.originalUrl] has no source to revert to, and the
  /// `url: track.originalUrl` assignment below would silently keep the
  /// processed file instead.
  static AudioEvent _unprocessed(AudioEvent track, VoiceEffectSource source) {
    assert(
      track.originalUrl != null,
      'A track reverting to its source must have an originalUrl; '
      'invariant: voiceEffect != none || noiseReduction => originalUrl != null',
    );
    // Copies made before the MIME type was kept were all of takes, whose
    // file name still tells it. audioMimeTypeForPath returns null for an
    // unknown extension on its own, so the asset/network cases need no
    // additional guard here.
    final mimeType =
        track.originalMimeType ?? audioMimeTypeForPath(source.path);
    return track.copyWith(
      url: track.originalUrl,
      mimeType: mimeType,
      clearMimeType: mimeType == null,
      voiceEffect: VoiceEffect.none,
      noiseReduction: false,
      clearOriginalUrl: true,
      clearOriginalMimeType: true,
    );
  }

  /// How much of its sound the track plays on the timeline, which at a speed
  /// other than 1 is more or less than its timeline length, or `null` to the
  /// end of the sound.
  Duration? get _stretchLength {
    final track = state.track;
    final end = track.endTime;
    return end == null || end <= track.startTime
        ? null
        : track.sourceSpanOf(end - track.startTime);
  }

  /// [source], clipped to the stretch of it the track plays.
  AudioSourceConfig _stretchOf(VoiceEffectSource source) {
    final start = state.track.startOffset;
    final length = _stretchLength;
    final end = length == null ? null : start + length;
    return switch (source.kind) {
      AudioSourceKind.asset => AudioSourceConfig.asset(
        source.path,
        start: start,
        end: end,
      ),
      AudioSourceKind.file => AudioSourceConfig.file(
        source.path,
        start: start,
        end: end,
      ),
      AudioSourceKind.network => AudioSourceConfig.network(
        source.path,
        start: start,
        end: end,
      ),
    };
  }

  /// Loops [audition], at the speed the sound plays at with the pick, or
  /// along the track's speed ramp.
  Future<bool> _loop(
    AudioSourceConfig audition, {
    required bool Function() isCancelled,
  }) async {
    await _player.setClip(audition);
    // Set every time, since an earlier audition may have played at another
    // speed. The audition is the stretch the track plays, so its positions
    // are the ramp's.
    if (state.keepsSpeedRamp) {
      await _player.setSpeedCurve(state.track.speedAtSourceOffset);
    } else {
      await _player.setSpeed(state.playbackSpeed);
    }
    if (isCancelled() || isClosed || _isFinishing) return false;
    // play completes when playback stops, not when it starts. Keep the
    // audition in state immediately so switching settings can reclaim it.
    runDetached(
      _player.play(),
      'play voice-effect audition',
      logName: _logName,
      category: LogCategory.video,
    );
    return true;
  }

  /// Whether the creator confirmed, after which no setting is taken or heard.
  bool get _isFinishing =>
      state.isApplying || state.status == VoiceEffectStatus.done;

  Future<void> _restartAudition() async {
    if (isClosed || _isFinishing || state.auditionPath == null) return;
    await _player.seek(Duration.zero);
    if (isClosed || _isFinishing) return;
    await _player.play();
  }

  Future<void> _stopAudition() async {
    try {
      await _player.stop();
    } on Exception catch (e) {
      Log.warning(
        'Failed to stop voice-effect audition: $e',
        name: _logName,
        category: LogCategory.video,
      );
    }
  }

  @override
  Future<void> close() async {
    // Each cleanup step runs even when an earlier one throws, so the audition
    // directory does not keep growing across sessions when the player can't
    // dispose cleanly (e.g. called while a native prepare is in flight).
    try {
      await _loopSubscription.cancel();
    } finally {
      try {
        // Closed before the player, so an audition still rendering finds its
        // handler done and discards itself, instead of playing on the
        // released player or landing after the auditions were cleared.
        await super.close();
      } finally {
        try {
          await _player.dispose();
        } finally {
          await _service.clearAuditions();
        }
      }
    }
  }
}
