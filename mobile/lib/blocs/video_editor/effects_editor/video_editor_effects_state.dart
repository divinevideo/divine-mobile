part of 'video_editor_effects_cubit.dart';

/// Where the beats for effects on the beat stand.
enum VideoEditorBeatStatus {
  /// No effect fires on the beat, so the beats were not looked for.
  idle,

  /// The beats are being read from the music.
  loading,

  /// The beats are read; [VideoEditorEffectsState.beats] is empty when the
  /// music has no steady beat.
  ready,

  /// Nothing plays that could give a beat: no music, and every clip muted.
  noSound,

  /// The music could not be read.
  failed,
}

/// What the beats of the video come from, and how they land on it.
///
/// Up to [exportEnd] the beats are read from [exportParts], as the export
/// reads them, so they fall where the export's do; past it, from [parts].
/// While the clips end before the export would stop, both are the same.
class VideoEditorBeatInput extends Equatable {
  const VideoEditorBeatInput({
    required this.parts,
    required this.videoEnd,
    required this.exportParts,
    required this.exportEnd,
  });

  /// The stretches of music, or of the clips' own sound, the beats are read
  /// from through every clip.
  final List<BeatSourcePart> parts;

  /// Where the clips end, as the preview plays them: the beats are read up to
  /// here, also past where the exported video ends.
  final Duration videoEnd;

  /// The stretches the export reads the beats from.
  final List<BeatSourcePart> exportParts;

  /// Where the exported video ends and loops.
  final Duration exportEnd;

  /// Every stretch the beats are read from, the export's first, each once.
  List<BeatSourcePart> get partsToRead => [
    ...{...exportParts, ...parts},
  ];

  @override
  List<Object?> get props => [parts, videoEnd, exportParts, exportEnd];
}

/// State of the video effects (glitch, VHS, old film, …) in the editor.
class VideoEditorEffectsState extends Equatable {
  const VideoEditorEffectsState({
    this.applied = const [],
    this.isEditing = false,
    this.editingId,
    this.selectedType,
    this.remoteLook,
    this.intensity = VideoEditorEffectsCubit.defaultIntensity,
    this.leftIntensities = const {},
    this.settingValues = const {},
    this.onBeat = false,
    this.soundBand,
    this.stopsFollowing = false,
    this.isSettingsOpen = false,
    this.isPickingFromPicture = false,
    this.startedPlayback = false,
    this.switchedOff = const {},
    this.beatInput,
    this.beats = const [],
    this.beatStatus = VideoEditorBeatStatus.idle,
    this.timelineEnd,
    this.dateStamp,
    this.emojiImages = const {},
  });

  /// The effects committed to the editor history, in the order they combine,
  /// which the preview shows and the export renders.
  final List<EditorVideoEffect> applied;

  /// Whether the effects editor is open.
  final bool isEditing;

  /// The committed effect the open editor changes, or `null` when it adds a
  /// new one.
  final String? editingId;

  /// The effect picked in the open editor, or `null` for none.
  final EditorEffectType? selectedType;

  /// Which version of its look [selectedType] shows, when it is one the app
  /// loads (see [EditorEffectType.isRemoteLook]); `null` for any other.
  final RemoteLook? remoteLook;

  /// The intensity of [selectedType], from 0 to 1.
  final double intensity;

  /// The intensity each kind of effect was left at in the open editor when
  /// another kind was picked, so coming back to it restores it: an intro or
  /// outro's by its look, whose structure it sets, and the other effects'
  /// under `null`, whose strength it sets.
  final Map<IntroOutroLook?, double> leftIntensities;

  /// The settings of the picked effect the user set, by param name; every
  /// other one stays at its default (see [selectedSettings] and
  /// [effectSettingsOf]).
  final EffectSettingValues settingValues;

  /// Whether the picked effect fires on the beat; only applies when
  /// [selectedType] [EditorEffectType.supportsOnBeat].
  final bool onBeat;

  /// The part of the video's sound the picked effect follows, or `null` for
  /// none; only applies when [selectedType]
  /// [EditorEffectType.canFollowSound].
  final EffectSoundBand? soundBand;

  /// Whether the user stopped the centre of the edited effect following the
  /// object it was pinned to, so it stays where its `centerX` and `centerY`
  /// settings put it; see [selectionCenterPath].
  final bool stopsFollowing;

  /// Whether the settings of the picked effect show in place of the effects
  /// picker.
  final bool isSettingsOpen;

  /// Whether the Pick color sheet of a colour the picked effect looks for in
  /// the picture is open, so the preview leaves the picked effect out and the
  /// sheet's eyedropper takes the colour off the picture; see
  /// [EffectColorSetting.picksFromPicture].
  final bool isPickingFromPicture;

  /// Whether opening the editor started the video, which closing it should
  /// then pause again.
  final bool startedPlayback;

  /// The kinds of committed effects the open editor took off the video, which
  /// confirming then removes; see [appliedTypes].
  final Set<EditorEffectType> switchedOff;

  /// The kinds of effects on the video that the open editor can switch off,
  /// each once: none while it changes a committed effect.
  List<EditorEffectType> get appliedTypes => editingId != null
      ? const []
      : {for (final effect in applied) effect.type}.toList();

  /// What the beats come from, or `null` before the editor said.
  final VideoEditorBeatInput? beatInput;

  /// The beats of the video's music on the exported video's time, in order,
  /// through every clip as the preview plays them; before where the export
  /// stops, the export's own (see [VideoEditorBeatInput]).
  final List<Duration> beats;

  /// Where finding [beats] stands.
  final VideoEditorBeatStatus beatStatus;

  /// Where the exported video ends and loops, on the editor timeline, which
  /// an outro is placed against; `null` before the editor said.
  final Duration? timelineEnd;

  /// Whether the picked effect fires on the beat.
  bool get selectionOnBeat =>
      onBeat && selectedType != null && selectedType!.supportsOnBeat;

  /// The part of the video's sound the picked effect follows, or `null`.
  EffectSoundBand? get selectionSoundBand =>
      selectedType?.canFollowSound ?? false ? soundBand : null;

  /// The path the centre of the picked effect follows an object along, or
  /// `null` when it stays put: the edited effect's (see
  /// [EditorVideoEffect.centerPath]), with its times from the edited
  /// effect's start, while the picked type's centre can follow one (see
  /// [EditorEffectType.canFollowObject]) and the user has not
  /// [stopsFollowing]. Like the part of the sound an effect follows, it says
  /// what the video does rather than how one effect looks, so it stays when
  /// another effect is picked.
  EffectCenterPath? get selectionCenterPath {
    final type = selectedType;
    if (type == null || !type.canFollowObject || stopsFollowing) return null;
    return applied.where((e) => e.id == editingId).firstOrNull?.centerPath;
  }

  /// Every setting of the picked effect, the user's or its default; empty
  /// when nothing is picked.
  EffectSettingValues get selectedSettings {
    final type = selectedType;
    return type == null ? const {} : settingsFor(type);
  }

  /// Whether the picked effect has settings beyond its intensity: it can fire
  /// on the beat or follow the sound, or [effectSettingsOf] lists some.
  bool get hasSettings {
    final type = selectedType;
    return type != null &&
        (type.supportsOnBeat ||
            type.canFollowSound ||
            effectSettingsOf(type).isNotEmpty);
  }

  /// Whether the settings of the picked effect show; see [isSettingsOpen].
  bool get showsSettings => isSettingsOpen && hasSettings;

  /// The effect the open editor would commit, or `null` for none.
  ///
  /// It lies over the whole video, except for an intro or an outro, which
  /// only plays out right over its own window: that is the edited effect's
  /// while it was an intro or an outro of the same kind (see
  /// [keepsWindowOf]), and otherwise where a new one goes (see
  /// [defaultVideoEffectWindow]).
  EditorVideoEffect? get selection {
    final type = selectedType;
    if (type == null) return null;
    final window = _selectionWindow(type);
    // An edited effect keeps the shape it is limited to, and the path its
    // centre follows, their motion on the frames they were set on wherever
    // the preview places the selection.
    final edited = applied.where((e) => e.id == editingId).firstOrNull;
    final shift =
        (edited?.startTime ?? Duration.zero) -
        (window.startTime ?? Duration.zero);
    final mask = edited?.shapeMask?.shiftedBy(shift);
    return EditorVideoEffect.of(
      id: editingId ?? _pickedId,
      type: type,
      intensity: intensity,
      startTime: window.startTime,
      endTime: window.endTime,
      onBeat: selectionOnBeat,
      soundBand: selectionSoundBand,
      settings: settingsFor(type),
      remoteLook: remoteLook,
    ).withShapeMask(mask).withCenterPath(selectionCenterPath?.shiftedBy(shift));
  }

  ({Duration? startTime, Duration? endTime}) _selectionWindow(
    EditorEffectType type,
  ) {
    if (!type.isIntroOutro) return (startTime: null, endTime: null);
    final edited = applied.where((e) => e.id == editingId).firstOrNull;
    if (edited != null && keepsWindowOf(edited, type)) {
      return (startTime: edited.startTime, endTime: edited.endTime);
    }
    return defaultVideoEffectWindow(type, timelineEnd: timelineEnd);
  }

  /// Whether the edited effect [edited] keeps its window when it turns into
  /// [type]: while it stays an intro, an outro or an effect over the whole
  /// video. An intro or outro still on the window a new one of its look gets
  /// takes the window a new [type] gets instead, so a fade turned into the
  /// countdown counts over the countdown's second and a half, and back.
  bool keepsWindowOf(EditorVideoEffect edited, EditorEffectType type) {
    if (edited.type.placement != type.placement) return false;
    if (!type.isIntroOutro) return true;
    final untouched = defaultVideoEffectWindow(
      edited.type,
      timelineEnd: timelineEnd,
    );
    return edited.startTime != untouched.startTime ||
        edited.endTime != untouched.endTime;
  }

  /// Where the preview jumps to when an intro or outro is picked, so it
  /// shows right away, or `null` for an effect over the whole video.
  ///
  /// A [playing] video jumps to the start of an intro, and a second before an
  /// outro, so the outro is seen closing over the video. A paused one jumps
  /// to the middle of its window, the one frame that shows what it does.
  Duration? introOutroPreviewPosition({required bool playing}) {
    final picked = isEditing ? selection : null;
    if (picked == null || !picked.type.isIntroOutro) return null;
    final start = picked.startTime ?? Duration.zero;
    if (!playing) {
      final end = picked.endTime ?? timelineEnd ?? start;
      return end > start ? start + (end - start) ~/ 2 : start;
    }
    if (picked.type.placement == EditorEffectPlacement.opening) return start;
    final leadIn = start - introOutroEffectDuration;
    return leadIn.isNegative ? Duration.zero : leadIn;
  }

  /// What a new date stamp shows: the day and time of day the video's first
  /// clip was recorded at, the day written the way the creator's locale
  /// writes dates; `null` before the editor said, when a new one has no day
  /// and a new security cam's clock starts at midnight.
  final DateStampDefaults? dateStamp;

  /// The committed effects as a style to save, to put on another video,
  /// without the [switchedOff] ones; see [EffectStyle.of].
  EffectStyle get appliedStyle => EffectStyle.of(
    [
      for (final entry in applied)
        if (!switchedOff.contains(entry.type)) entry,
    ],
    videoEnd: timelineEnd,
    dateStamp: dateStamp,
  );

  /// The settings a picked effect of [type] stores next to its intensity:
  /// the user's for the picked type, and otherwise what a new one starts at
  /// (see [effectSettingStartsOf]).
  EffectSettingValues settingsFor(EditorEffectType type) =>
      effectSettingValuesOf(
        type,
        type == selectedType ? settingValues : const {},
        dateStamp: dateStamp,
        emojiImages: emojiImages,
      );

  /// The pictures drawn of emoji in this editor, by emoji, which a new emoji
  /// setting takes its picture from; see [EffectEmojiSetting].
  final Map<String, String> emojiImages;

  /// Whether any effect, committed or picked, fires on the beat, so the beats
  /// are needed.
  bool get needsBeats =>
      applied.any((entry) => entry.onBeat) || (isEditing && selectionOnBeat);

  /// Whether any effect, committed or picked, follows the sound, so how loud
  /// the video is needs reading.
  bool get needsSoundLevels =>
      applied.any((entry) => entry.soundBand != null) ||
      (isEditing && selectionSoundBand != null);

  /// What the preview shows, on the editor timeline.
  ///
  /// While editing, the selection takes the edited effect's place, or joins
  /// the others as a new one. It shows over the whole video, so the pick is
  /// visible wherever the playhead is. While [isPickingFromPicture], the
  /// selection shows nowhere.
  ///
  /// Only built-in effects: `VideoEffectPreview` cannot show a custom one,
  /// which [previewCustomEffects] hands to the native player instead.
  List<EditorVideoEffect> get previewEffects {
    final selection = isEditing ? this.selection : null;
    final picked = selection?.effect == null || isPickingFromPicture
        ? null
        : selection;
    final effects = <EditorVideoEffect>[];
    var edited = false;
    for (final entry in applied) {
      if (switchedOff.contains(entry.type)) continue;
      if (isEditing && entry.id == editingId) {
        edited = true;
        if (picked != null) effects.add(picked);
      } else if (entry.effect != null) {
        effects.add(entry);
      }
    }
    if (!edited && picked != null) effects.add(picked);
    return effects;
  }

  /// The effects Divine renders itself that the preview shows, placed like
  /// [previewEffects], except a picked intro or outro, which shows over its
  /// own window (see [selection]): the native player draws these. A pick that
  /// reads earlier frames hides the others that do, which confirming replaces
  /// where they overlap anyway (see [EditorEffectType.exclusiveGroup]). While
  /// [isPickingFromPicture], neither the selection nor any committed effect
  /// of its type shows, so another colour splash cannot grey the colour the
  /// eyedropper is after.
  List<CustomVideoEffect> get previewCustomEffects {
    final selection = isEditing ? this.selection : null;
    final picked = isPickingFromPicture ? null : selection?.custom;
    final hidden = selection?.type.exclusiveGroup;
    final pickingType = isPickingFromPicture ? selection?.type : null;
    final effects = <CustomVideoEffect>[];
    var edited = false;
    for (final entry in applied) {
      if (switchedOff.contains(entry.type)) continue;
      if (isEditing && entry.id == editingId) {
        edited = true;
        if (picked != null) effects.add(picked);
      } else if (entry.custom case final custom?
          when (hidden == null || entry.type.exclusiveGroup != hidden) &&
              entry.type != pickingType) {
        effects.add(custom);
      }
    }
    if (!edited && picked != null) effects.add(picked);
    return effects;
  }

  /// The id the preview gives a new effect while it is picked.
  static const _pickedId = 'picked';

  VideoEditorEffectsState copyWith({
    List<EditorVideoEffect>? applied,
    bool? isEditing,
    String? editingId,
    bool clearEditingId = false,
    EditorEffectType? selectedType,
    bool clearSelectedType = false,
    RemoteLook? remoteLook,
    bool clearRemoteLook = false,
    double? intensity,
    Map<IntroOutroLook?, double>? leftIntensities,
    EffectSettingValues? settingValues,
    bool? onBeat,
    EffectSoundBand? soundBand,
    bool clearSoundBand = false,
    bool? stopsFollowing,
    bool? isSettingsOpen,
    bool? isPickingFromPicture,
    bool? startedPlayback,
    Set<EditorEffectType>? switchedOff,
    VideoEditorBeatInput? beatInput,
    List<Duration>? beats,
    VideoEditorBeatStatus? beatStatus,
    Duration? timelineEnd,
    DateStampDefaults? dateStamp,
    Map<String, String>? emojiImages,
  }) {
    return VideoEditorEffectsState(
      applied: applied ?? this.applied,
      isEditing: isEditing ?? this.isEditing,
      editingId: clearEditingId ? null : (editingId ?? this.editingId),
      selectedType: clearSelectedType
          ? null
          : (selectedType ?? this.selectedType),
      remoteLook: clearRemoteLook ? null : (remoteLook ?? this.remoteLook),
      intensity: intensity ?? this.intensity,
      leftIntensities: leftIntensities ?? this.leftIntensities,
      settingValues: settingValues ?? this.settingValues,
      onBeat: onBeat ?? this.onBeat,
      soundBand: clearSoundBand ? null : (soundBand ?? this.soundBand),
      stopsFollowing: stopsFollowing ?? this.stopsFollowing,
      isSettingsOpen: isSettingsOpen ?? this.isSettingsOpen,
      isPickingFromPicture: isPickingFromPicture ?? this.isPickingFromPicture,
      startedPlayback: startedPlayback ?? this.startedPlayback,
      switchedOff: switchedOff ?? this.switchedOff,
      beatInput: beatInput ?? this.beatInput,
      beats: beats ?? this.beats,
      beatStatus: beatStatus ?? this.beatStatus,
      timelineEnd: timelineEnd ?? this.timelineEnd,
      dateStamp: dateStamp ?? this.dateStamp,
      emojiImages: emojiImages ?? this.emojiImages,
    );
  }

  @override
  List<Object?> get props => [
    applied,
    isEditing,
    editingId,
    selectedType,
    // Types are the same whatever version of a loaded shader effect they are.
    selectedType?.remoteShader,
    remoteLook,
    intensity,
    leftIntensities,
    settingValues,
    onBeat,
    soundBand,
    stopsFollowing,
    isSettingsOpen,
    isPickingFromPicture,
    startedPlayback,
    switchedOff,
    beatInput,
    beats,
    beatStatus,
    timelineEnd,
    dateStamp,
    emojiImages,
  ];
}
