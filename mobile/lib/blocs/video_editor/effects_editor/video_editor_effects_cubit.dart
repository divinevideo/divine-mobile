import 'dart:async';
import 'dart:math';

import 'package:collection/collection.dart' show DeepCollectionEquality;
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models/models.dart' show AudioEvent;
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/extensions/effect_shape_mask.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_center_path.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:openvine/models/video_editor/effect_sound_band.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/remote_look.dart';
import 'package:openvine/models/video_editor/transition_geometry.dart';
import 'package:openvine/services/video_editor/video_editor_beat_resolver.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show CustomVideoEffect, VideoEffect;
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

part 'video_editor_effects_state.dart';

/// Manages the video effects of the editor: the ones committed to the
/// editor history, and the selection while the effects editor is open.
///
/// The editor history stays the source of truth for the committed effects;
/// the UI mirrors it in with [syncApplied] and writes a confirmed selection
/// back to it. The editor either adds a new effect or edits one already on
/// the timeline, see [startEditing].
///
/// While an effect fires on the beat, the cubit also keeps the beats of the
/// video's music, from what [syncBeatSource] last said plays.
class VideoEditorEffectsCubit extends Cubit<VideoEditorEffectsState>
    with CloseGuardedEmit<VideoEditorEffectsState> {
  ///
  /// A new date stamp is written in [dateStampLayout], the creator's
  /// locale's, once [syncBeatSource] says which day the video was recorded on.
  ///
  /// [drawEmoji] draws the picture an emoji setting stores (see
  /// [EffectEmojiSetting]); without it, an emoji rain draws no emoji.
  VideoEditorEffectsCubit({
    String Function()? createId,
    int Function()? createSeed,
    VideoEditorBeatResolver? beatResolver,
    DateStampLayout dateStampLayout = DateStampLayout.yearMonthDayDashes,
    EmojiRasterizer? drawEmoji,
  }) : _createId = createId ?? _uniqueId,
       _createSeed = createSeed ?? _randomSeed,
       _beatResolver = beatResolver ?? VideoEditorBeatResolver(),
       _dateStampLayout = dateStampLayout,
       _drawEmoji = drawEmoji,
       super(const VideoEditorEffectsState());

  /// The intensity an effect other than an intro or outro starts at when it
  /// is first picked; see [startingIntensityOf].
  static const double defaultIntensity = 0.7;

  /// The intensity a newly picked effect of [type] starts at: an intro or
  /// outro's look's own (see [IntroOutroLook.startingIntensity]).
  static double startingIntensityOf(EditorEffectType type) =>
      type.introOutroLook?.startingIntensity ?? defaultIntensity;

  final String Function() _createId;
  final int Function() _createSeed;
  final VideoEditorBeatResolver _beatResolver;
  final DateStampLayout _dateStampLayout;
  final EmojiRasterizer? _drawEmoji;

  /// Counts the emoji picks, so a pick whose picture is still being drawn
  /// gives way to a later one.
  var _emojiPicks = 0;

  static const _uuid = Uuid();

  static final _random = Random();

  static String _uniqueId() => 'effect_${_uuid.v4()}';

  /// A seed other than the default arrangement's 0.
  static int _randomSeed() => 1 + _random.nextInt(9999);

  /// Mirrors the effects committed to the editor history, after an undo,
  /// redo, timeline edit or draft restore.
  void syncApplied(List<EditorVideoEffect> effects) {
    if (listEquals(effects, state.applied)) return;
    emit(state.copyWith(applied: List.unmodifiable(effects)));
    unawaited(_refreshBeats());
  }

  /// Mirrors what plays in the video, [sounds] over [clips], which the beats
  /// of effects on the beat come from, and the day and time its first clip
  /// was recorded at, which a new date stamp shows.
  ///
  /// The export stops at [maxOutputDuration]. The beats run through every
  /// clip, as the preview plays them, also past
  /// where the export stops, and fall where the export's do before it (see
  /// [VideoEditorBeatInput]). An outro is placed against where the export
  /// stops and closes there.
  void syncBeatSource({
    required List<AudioEvent> sounds,
    required List<DivineVideoClip> clips,
    Duration maxOutputDuration = VideoEditorConstants.maxDuration,
  }) {
    final timelineMap = TransitionTimelineMap.fromClips(
      clips,
      maxOutputDuration: maxOutputDuration,
    );
    final previewEnd = timelineMap.outputDuration;
    final exportEnd = timelineMap.loopPoint;
    final recordedAt = clips.firstOrNull?.recordedAt;
    emit(
      state.copyWith(
        dateStamp: recordedAt == null
            ? null
            : DateStampDefaults(
                day: dateStampDayOf(recordedAt.toLocal()),
                layout: _dateStampLayout,
                secondOfDay: dateStampSecondOf(recordedAt.toLocal()),
              ),
        beatInput: VideoEditorBeatInput(
          parts: beatSourceFor(
            sounds: sounds,
            clips: clips,
            videoEnd: previewEnd,
          ),
          videoEnd: previewEnd,
          exportParts: beatSourceFor(
            sounds: sounds,
            clips: clips,
            videoEnd: exportEnd,
          ),
          exportEnd: exportEnd,
        ),
        timelineEnd: timelineMap.outputToEditor(exportEnd),
      ),
    );
    unawaited(_refreshBeats());
  }

  /// Opens the editor to add a new effect, or on the committed effect with
  /// [effectId] to change it in place, keeping its window on the timeline
  /// while it stays the same kind of effect (see [confirm]).
  ///
  /// An unknown [effectId] adds a new effect. Pass [startedPlayback] when
  /// opening the editor started the video, so closing it can pause it again.
  ///
  /// It also has the picture of [EffectEmojiSetting.defaultEmoji] drawn, which
  /// a new emoji rain starts with.
  void startEditing({String? effectId, bool startedPlayback = false}) {
    final current = state.applied.where((e) => e.id == effectId).firstOrNull;
    emit(
      state.copyWith(
        isEditing: true,
        editingId: current?.id,
        clearEditingId: current == null,
        selectedType: current?.type,
        clearSelectedType: current == null,
        remoteLook: current?.remoteLook,
        clearRemoteLook: current?.remoteLook == null,
        intensity: current?.intensity ?? defaultIntensity,
        leftIntensities: const {},
        settingValues: current == null ? const {} : _storedSettingsOf(current),
        onBeat: current?.onBeat ?? false,
        soundBand: current?.soundBand,
        clearSoundBand: current?.soundBand == null,
        stopsFollowing: false,
        isSettingsOpen: false,
        isPickingFromPicture: false,
        startedPlayback: startedPlayback,
        switchedOff: const {},
      ),
    );
    unawaited(_refreshBeats());
    unawaited(_emojiPictureOf(EffectEmojiSetting.defaultEmoji));
  }

  /// Picks [type], for a look the app loads in the version [remoteLook]: the
  /// one the catalog offers, so picking the look of an edited effect again
  /// brings it up to date, as picking a loaded shader effect again does with
  /// the version [type] holds.
  ///
  /// Switching to another effect keeps the intensity the user dialed in,
  /// unless its intensity means something else: an intro or outro's changes
  /// the structure of its look, so it is kept only between the intro and the
  /// outro of the same look. Otherwise the new type gets the intensity its
  /// kind was left at earlier in this editor (see
  /// [VideoEditorEffectsState.leftIntensities]), or, as for the first pick,
  /// starts at [startingIntensityOf] it.
  ///
  /// Another effect starts with its own settings at their defaults and on the
  /// beat switched off: what the user set for one effect rarely suits the
  /// next. Picking the same effect again keeps them, and so does switching
  /// between the intro and the outro of the same look, which share their
  /// settings as they share their structure (the circle's shape, say). The
  /// part of the sound the effect follows stays, as it says what the video
  /// does rather than how one effect looks; one that cannot follow the sound
  /// ignores it. So does the object an edited effect's centre follows (see
  /// [VideoEditorEffectsState.selectionCenterPath]), and with it where the
  /// object was marked, which is where the centre stays should it stop
  /// following (see [stopFollowing]).
  void selectType(EditorEffectType type, {RemoteLook? remoteLook}) {
    final previous = state.selectedType;
    final look = type.introOutroLook;
    final sameLook = look != null && previous?.introOutroLook == look;
    final another = previous != null && previous != type && !sameLook;
    final EffectSettingValues settingValues = another
        ? _markedCenterFor(type)
        : state.settingValues;
    final onBeat = !another && state.onBeat;
    if (previous != null && previous.introOutroLook == look) {
      emit(
        state.copyWith(
          selectedType: type,
          remoteLook: remoteLook,
          clearRemoteLook: remoteLook == null,
          settingValues: settingValues,
          onBeat: onBeat,
        ),
      );
    } else {
      final left = {
        ...state.leftIntensities,
        if (previous != null) previous.introOutroLook: state.intensity,
      };
      emit(
        state.copyWith(
          selectedType: type,
          remoteLook: remoteLook,
          clearRemoteLook: remoteLook == null,
          intensity: left[look] ?? startingIntensityOf(type),
          leftIntensities: Map.unmodifiable(left),
          settingValues: settingValues,
          onBeat: onBeat,
        ),
      );
    }
    unawaited(_refreshBeats());
  }

  /// The `centerX` and `centerY` settings that put the centre where the
  /// object the edited effect follows was marked, for [type] to start with;
  /// empty when it follows nothing or [type] cannot follow it.
  EffectSettingValues _markedCenterFor(EditorEffectType type) {
    if (!type.canFollowObject || state.stopsFollowing) return const {};
    final edited = state.applied
        .where((e) => e.id == state.editingId)
        .firstOrNull;
    if (edited == null || edited.centerPath == null) return const {};
    final stored = _storedSettingsOf(edited);
    return Map.unmodifiable({
      for (final key in const [
        EffectSettingKeys.centerX,
        EffectSettingKeys.centerY,
      ])
        key: ?stored[key],
    });
  }

  /// Takes every committed effect of [type] off the video, or puts them back.
  ///
  /// The preview shows it right away; [confirm] removes them for good and
  /// [cancel] keeps them. Only while the editor adds a new effect (see
  /// [VideoEditorEffectsState.appliedTypes]).
  void toggleApplied(EditorEffectType type) {
    if (!state.isEditing || !state.appliedTypes.contains(type)) return;
    final switchedOff = {...state.switchedOff};
    if (!switchedOff.remove(type)) switchedOff.add(type);
    emit(state.copyWith(switchedOff: Set.unmodifiable(switchedOff)));
  }

  /// Makes the picked effect fire on the beat, or play all through its window.
  ///
  /// It only applies to an effect that [EditorEffectType.supportsOnBeat], and
  /// picking another effect switches it off again.
  void setOnBeat({required bool onBeat}) {
    emit(state.copyWith(onBeat: onBeat));
    unawaited(_refreshBeats());
  }

  /// Makes the picked effect grow and shrink with how loud [band] of the
  /// video's sound is, or, for `null`, keep its intensity.
  ///
  /// It only applies to an effect that [EditorEffectType.canFollowSound].
  void setSoundBand(EffectSoundBand? band) {
    emit(state.copyWith(soundBand: band, clearSoundBand: band == null));
  }

  /// Stops the centre of the edited effect following the object it was
  /// pinned to: it stays where its `centerX` and `centerY` settings put it,
  /// the object's place on the frame it was marked on. See
  /// [VideoEditorEffectsState.selectionCenterPath].
  void stopFollowing() {
    emit(state.copyWith(stopsFollowing: true));
  }

  /// Sets the intensity of the picked effect, clamped to 0..1.
  void setIntensity(double intensity) {
    emit(state.copyWith(intensity: intensity.clamp(0.0, 1.0)));
  }

  /// Sets the setting of the picked effect stored under [key] to [value],
  /// brought into its range; a key the picked effect has no setting for
  /// changes nothing.
  void setSetting(String key, Object value) {
    final type = state.selectedType;
    final setting = type == null ? null : effectSettingOf(type, key);
    if (setting == null) return;
    emit(
      state.copyWith(
        settingValues: Map.unmodifiable({
          ...state.settingValues,
          key: setting.read(value),
        }),
      ),
    );
  }

  /// Sets the emoji of the picked effect's [EffectEmojiSetting] under [key]
  /// to [emoji], with the picture drawn of it, once that is drawn; a key the
  /// picked effect has no emoji setting for changes nothing.
  ///
  /// A later pick, or picking another effect, wins over a pick whose picture
  /// is still being drawn.
  Future<void> pickEmoji(String key, String emoji) async {
    final type = state.selectedType;
    if (type == null || effectSettingOf(type, key) is! EffectEmojiSetting) {
      return;
    }
    final pick = ++_emojiPicks;
    final image = await _emojiPictureOf(emoji);
    if (isClosed || pick != _emojiPicks || state.selectedType != type) return;
    setSetting(key, EffectEmojiSetting.valueOf(emoji, image: image));
  }

  /// The picture of [emoji], drawn once and kept in
  /// [VideoEditorEffectsState.emojiImages]; `null` when it cannot be drawn.
  Future<String?> _emojiPictureOf(String emoji) async {
    final kept = state.emojiImages[emoji];
    final draw = _drawEmoji;
    if (kept != null || draw == null) return kept;
    final String? image;
    try {
      image = await draw(emoji);
    } on Exception catch (error, stackTrace) {
      Log.error(
        'Could not draw the emoji for the emoji rain',
        name: 'VideoEditorEffectsCubit',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
    if (image != null) {
      emitIfOpen(
        state.copyWith(
          emojiImages: Map.unmodifiable({...state.emojiImages, emoji: image}),
        ),
      );
    }
    return image;
  }

  /// Puts the settings of the picked effect in [group] back to their
  /// defaults. While its centre follows an object, where the centre sits
  /// stays: it is where the object was marked, and where the centre stays
  /// should it stop following (see [stopFollowing]).
  void resetSettings(EffectSettingGroup group) {
    final type = state.selectedType;
    if (type == null) return;
    final follows = state.selectionCenterPath != null;
    final keys = {
      for (final setting in effectSettingsOf(type))
        if (setting.group == group &&
            !(follows &&
                (setting.key == EffectSettingKeys.centerX ||
                    setting.key == EffectSettingKeys.centerY)))
          setting.key,
    };
    emit(
      state.copyWith(
        settingValues: Map.unmodifiable({
          for (final MapEntry(:key, :value) in state.settingValues.entries)
            if (!keys.contains(key)) key: value,
        }),
      ),
    );
  }

  /// Gives the picked effect another random arrangement, by a new seed for
  /// its [EffectShuffleSetting] under [key].
  void shuffle(String key) {
    final type = state.selectedType;
    if (type == null || effectSettingOf(type, key) is! EffectShuffleSetting) {
      return;
    }
    final current = state.selectedSettings[key];
    var seed = _createSeed();
    while (seed == current) {
      seed = _createSeed();
    }
    setSetting(key, seed);
  }

  /// Shows the settings of the picked effect in place of the effects picker,
  /// or the picker again.
  void setSettingsOpen({required bool open}) {
    emit(state.copyWith(isSettingsOpen: open));
  }

  /// Leaves the picked effect out of the preview while the Pick color sheet
  /// of a colour it looks for in the picture is open, so the sheet's
  /// eyedropper picks off the picture, and shows it again once the sheet
  /// [picking] no more; see [EffectColorSetting.picksFromPicture].
  ///
  /// The sheet can close after the editor did, so this is ignored once the
  /// cubit is closed.
  void setPickingFromPicture({required bool picking}) {
    emitIfOpen(state.copyWith(isPickingFromPicture: picking));
  }

  /// Closes the editor without changing the committed effects.
  void cancel() => emit(
    state.copyWith(
      isEditing: false,
      clearEditingId: true,
      isSettingsOpen: false,
      isPickingFromPicture: false,
      switchedOff: const {},
    ),
  );

  /// Closes the editor and returns the effects to commit to the history.
  ///
  /// A new effect is added over the whole video, an intro at the start of it
  /// and an outro at its end (see [defaultVideoEffectWindow]); an edited one
  /// keeps its place in the list, its fades where the new type can fade, and
  /// its window while it stays the same kind of effect, unless it is an intro
  /// or outro still where a new one of its look goes, which moves to where a
  /// new one of the picked look goes (see
  /// [VideoEditorEffectsState.keepsWindowOf]). An effect turned into
  /// an intro, an outro or one over the whole video is placed as a new one of
  /// that kind would be. A new effect with nothing picked adds nothing, and an
  /// edited one dialed down to no intensity is removed, except an intro or
  /// outro, whose intensity shapes its look. So are the effects switched off
  /// with [toggleApplied]. An effect that reads earlier
  /// frames replaces other such effects in its window (see
  /// [withoutExclusiveOverlaps]); `replaced` names the group whose effects it
  /// replaced, for the UI to explain.
  ///
  /// `used` is the effect this put on the video: a new effect's type, or the
  /// type an edited effect was switched to. It is `null` when nothing was
  /// added and no effect turned into another, as when only an effect's
  /// intensity or settings changed.
  ({
    List<EditorVideoEffect> effects,
    EditorEffectExclusiveGroup? replaced,
    EditorEffectType? used,
  })
  confirm() {
    final selection = state.selection;
    final picked =
        selection != null &&
            (selection.intensity > 0 || selection.type.isIntroOutro)
        ? selection
        : null;
    var effects = <EditorVideoEffect>[];
    String? committedId;
    EditorEffectType? used;
    for (final entry in state.applied) {
      if (state.switchedOff.contains(entry.type)) continue;
      if (entry.id != state.editingId) {
        effects.add(entry);
        continue;
      }
      committedId = entry.id;
      if (picked == null) continue;
      final settings = state.settingsFor(picked.type);
      if (entry.type == picked.type &&
          entry.intensity == picked.intensity &&
          entry.onBeat == picked.onBeat &&
          entry.soundBand == picked.soundBand &&
          entry.remoteLook == picked.remoteLook &&
          entry.type.remoteShader == picked.type.remoteShader &&
          entry.centerPath == state.selectionCenterPath &&
          const DeepCollectionEquality().equals(
            settings,
            effectSettingValuesOf(entry.type, _paramsOf(entry)),
          )) {
        effects.add(entry);
        continue;
      }
      if (entry.type != picked.type) used = picked.type;
      final keepsWindow = state.keepsWindowOf(entry, picked.type);
      effects.add(
        EditorVideoEffect.of(
              id: entry.id,
              type: picked.type,
              intensity: picked.intensity,
              startTime: keepsWindow ? entry.startTime : picked.startTime,
              endTime: keepsWindow ? entry.endTime : picked.endTime,
              onBeat: picked.onBeat,
              soundBand: picked.soundBand,
              settings: settings,
              remoteLook: picked.remoteLook,
            )
            .withFades(fadeIn: entry.fadeIn, fadeOut: entry.fadeOut)
            // A new window takes the mask and the centre's path as the
            // selection previewed them, their motion still on the frames
            // they were set on.
            .withShapeMask(keepsWindow ? entry.shapeMask : picked.shapeMask)
            .withCenterPath(
              keepsWindow ? state.selectionCenterPath : picked.centerPath,
            ),
      );
    }
    if (committedId == null && picked != null) {
      committedId = _createId();
      effects.add(picked.withId(committedId));
      used = picked.type;
    }

    final separated = picked == null || committedId == null
        ? null
        : withoutExclusiveOverlaps(
            effects,
            keepId: committedId,
            createId: _createId,
          );
    effects = separated ?? effects;

    emit(
      state.copyWith(
        isEditing: false,
        clearEditingId: true,
        isSettingsOpen: false,
        isPickingFromPicture: false,
        switchedOff: const {},
        applied: List.unmodifiable(effects),
      ),
    );
    return (
      effects: effects,
      replaced: separated == null ? null : picked?.type.exclusiveGroup,
      used: used,
    );
  }

  /// Closes the editor and returns the effects of [style], placed on this
  /// video (see [EffectStyle.placedOn]), to commit to the history in place of
  /// every committed effect.
  ///
  /// The picked effect, new or edited, is dropped, as [cancel] drops it.
  List<EditorVideoEffect> applyStyle(EffectStyle style) {
    final effects = List<EditorVideoEffect>.unmodifiable(
      style.placedOn(
        videoEnd: state.timelineEnd,
        createId: _createId,
        dateStamp: state.dateStamp,
      ),
    );
    emit(
      state.copyWith(
        isEditing: false,
        clearEditingId: true,
        isSettingsOpen: false,
        isPickingFromPicture: false,
        switchedOff: const {},
        applied: effects,
      ),
    );
    unawaited(_refreshBeats());
    return effects;
  }

  /// The settings [effect] stores, as its type reads them: a custom effect's
  /// in its params, a built-in one's in its [VideoEffect.params].
  static EffectSettingValues _storedSettingsOf(EditorVideoEffect effect) {
    final params = _paramsOf(effect);
    return Map.unmodifiable({
      for (final setting in effectSettingsOf(effect.type))
        if (params.containsKey(setting.key))
          setting.key: setting.read(params[setting.key]),
    });
  }

  static Map<String, Object?> _paramsOf(EditorVideoEffect effect) =>
      effect.custom?.params ?? effect.effect!.params;

  /// Finds the beats when an effect needs them: right away when their music
  /// has been read before, and otherwise once it has been.
  ///
  /// A later call that changes what plays wins: the beats are placed with
  /// whatever the state says plays once the music is read.
  Future<void> _refreshBeats() async {
    final input = state.beatInput;
    if (input == null || !state.needsBeats) return;
    if (input.parts.isEmpty) {
      emit(
        state.copyWith(
          beats: const [],
          beatStatus: VideoEditorBeatStatus.noSound,
        ),
      );
      return;
    }
    if (!_beatResolver.hasRead(input.partsToRead)) {
      emit(state.copyWith(beatStatus: VideoEditorBeatStatus.loading));
      try {
        await _beatResolver.read(input.partsToRead);
      } on Exception catch (error, stackTrace) {
        Log.error(
          'Could not read the beats of the music',
          name: 'VideoEditorEffectsCubit',
          category: LogCategory.video,
          error: error,
          stackTrace: stackTrace,
        );
        if (state.beatInput == input) {
          emitIfOpen(
            state.copyWith(
              beats: const [],
              beatStatus: VideoEditorBeatStatus.failed,
            ),
          );
        }
        return;
      }
    }
    final current = state.beatInput;
    if (current == null || !_beatResolver.hasRead(current.partsToRead)) {
      return;
    }
    emitIfOpen(
      state.copyWith(
        beats: [
          ..._beatResolver.beatsOnOutput(
            current.exportParts,
            videoEnd: current.exportEnd,
          ),
          for (final beat in _beatResolver.beatsOnOutput(
            current.parts,
            videoEnd: current.videoEnd,
          ))
            if (beat >= current.exportEnd) beat,
        ],
        beatStatus: VideoEditorBeatStatus.ready,
      ),
    );
  }
}
