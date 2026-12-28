// ABOUTME: A combination of video effects lifted off one video as a look, and
// ABOUTME: placed on another video of any length (#11695).

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';
import 'package:openvine/models/video_editor/effect_settings_catalog.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;

/// The effects of a video, each with its intensity, settings, on-beat choice,
/// sound band, fades and window, kept to put on another video.
///
/// Its windows are on the timeline of the video it was saved from, which ends
/// at [videoEnd]; [placedOn] moves them onto another one. A shape mask and the
/// path a centre follows an object along are not part of the look: each
/// belongs to one video's picture, so the style leaves them out. Neither is
/// the day or time of day a date stamp shows when it was the day or time that
/// video was recorded: the style shows the other video's there.
@immutable
class EffectStyle extends Equatable {
  /// Creates a style of [effects], saved from a video whose timeline ends at
  /// [videoEnd].
  const EffectStyle({required this.effects, this.videoEnd});

  /// The style of [effects], on a video whose timeline ends at [videoEnd] and
  /// that was recorded on [dateStamp]'s day, at its time of day.
  ///
  /// Each effect loses its shape mask and the path its centre follows, and a
  /// date stamp showing that day, or that time of day, forgets it, so it
  /// shows the day and time of the video the style is put on.
  factory EffectStyle.of(
    List<EditorVideoEffect> effects, {
    Duration? videoEnd,
    DateStampDefaults? dateStamp,
  }) => EffectStyle(
    effects: List.unmodifiable([
      for (final effect in effects)
        _withoutRecording(
          effect.withShapeMask(null).withCenterPath(null),
          dateStamp,
        ),
    ]),
    videoEnd: videoEnd,
  );

  /// The format [toJson] writes.
  static const int version = 1;

  static const _versionKey = 'version';
  static const _videoEndKey = 'videoEndUs';
  static const _effectsKey = 'effects';

  /// The effects, in the order they are combined.
  final List<EditorVideoEffect> effects;

  /// Where the timeline of the video the style was saved from ends, or `null`
  /// when that was not known.
  final Duration? videoEnd;

  /// Whether the style has no effect to put on a video.
  bool get isEmpty => effects.isEmpty;

  /// The style as JSON, for [fromJson].
  Map<String, Object?> toJson() => {
    _versionKey: version,
    if (videoEnd case final end?) _videoEndKey: end.inMicroseconds,
    _effectsKey: [for (final effect in effects) effect.toMap()],
  };

  /// Reads a style written by [toJson], or `null` when [json] holds none.
  ///
  /// An effect this build cannot read, such as one a newer build added, is
  /// left out; a style left with no effect at all is unreadable.
  static EffectStyle? fromJson(Object? json) {
    if (json is! Map) return null;
    final rawEffects = json[_effectsKey];
    if (rawEffects is! List) return null;
    final effects = <EditorVideoEffect>[];
    for (final (index, entry) in rawEffects.indexed) {
      if (entry is! Map) continue;
      try {
        effects.add(
          EditorVideoEffect.fromMap(
            Map<String, dynamic>.from(entry),
            fallbackId: 'effect_$index',
          ),
        );
      } on Object {
        // Unknown or malformed effect; the rest of the style still applies.
        continue;
      }
    }
    if (effects.isEmpty) return null;
    final end = json[_videoEndKey];
    return EffectStyle(
      effects: List.unmodifiable(effects),
      videoEnd: end is int && end > 0 ? Duration(microseconds: end) : null,
    );
  }

  /// The effects of the style on a video whose timeline ends at [videoEnd],
  /// recorded on [dateStamp]'s day at its time of day, each under a new id
  /// from [createId].
  ///
  /// An effect over the whole video stays over the whole video. One that
  /// starts with the video, as an intro does, keeps its length from the
  /// start, and one that ends with it, as an outro does, its length up to the
  /// end; neither outlasts the video. One in between keeps its length, and
  /// starts at the same share of the video as it did, ending by the video's
  /// end. Without both lengths, the windows stay where they were.
  ///
  /// Windows a shorter video pushes together can overlap where the video
  /// they came from kept them apart, so an effect that reads earlier frames
  /// is cut out of the windows of the ones of its kind after it (see
  /// [withoutExclusiveOverlaps]). Others, flashing effects among them, may
  /// overlap.
  ///
  /// A date stamp the style forgot the day or time of (see [EffectStyle.of])
  /// shows [dateStamp]'s, and one the style does not say how to write, as in a
  /// ready-made style, is written in [dateStamp]'s layout.
  List<EditorVideoEffect> placedOn({
    required Duration? videoEnd,
    required String Function() createId,
    DateStampDefaults? dateStamp,
  }) {
    final from = this.videoEnd;
    final to = videoEnd != null && videoEnd > Duration.zero ? videoEnd : null;
    final placed = [
      for (final effect in effects)
        _withRecording(
          from == null || to == null
              ? effect.withId(createId())
              : _placed(effect, from: from, to: to).withId(createId()),
          dateStamp,
        ),
    ];
    return _withoutAnyExclusiveOverlaps(placed, createId: createId);
  }

  @override
  List<Object?> get props => [effects, videoEnd];
}

/// [effect] moved from a video ending at [from] onto one ending at [to]; see
/// [EffectStyle.placedOn].
EditorVideoEffect _placed(
  EditorVideoEffect effect, {
  required Duration from,
  required Duration to,
}) {
  final start = effect.startTime ?? Duration.zero;
  // Where the effect stops before the video does; `null` when it plays to
  // the end.
  final end = switch (effect.endTime) {
    final end? when end < from => end,
    _ => null,
  };
  if (start <= Duration.zero) {
    if (end != null) {
      return effect.retimed(startTime: start, endTime: _min(end, to));
    }
    return effect.endTime == null
        ? effect
        : effect.retimed(startTime: start, endTime: null);
  }
  final length = (end ?? from) - start;
  if (end == null) {
    return effect.retimed(startTime: _atLeastZero(to - length), endTime: null);
  }
  final shifted = Duration(
    microseconds:
        (to.inMicroseconds * start.inMicroseconds / from.inMicroseconds)
            .round(),
  );
  final placedStart = shifted + length > to
      ? _atLeastZero(to - length)
      : shifted;
  return effect.retimed(
    startTime: placedStart,
    endTime: _min(placedStart + length, to),
  );
}

Duration _min(Duration a, Duration b) => a < b ? a : b;

Duration _atLeastZero(Duration value) =>
    value.isNegative ? Duration.zero : value;

/// [effects] with no two effects of one [EditorEffectType.exclusiveGroup],
/// that is no two that read earlier frames, overlapping: each one is cut out
/// of the ones of its kind after it, in order.
List<EditorVideoEffect> _withoutAnyExclusiveOverlaps(
  List<EditorVideoEffect> effects, {
  required String Function() createId,
}) {
  var result = effects;
  // A cut only changes the effects after the one kept, and puts the pieces of
  // a cut effect where it was, so walking on visits them too.
  for (var index = 0; index < result.length; index++) {
    final keep = result[index];
    if (keep.type.exclusiveGroup == null) continue;
    result =
        withoutExclusiveOverlaps(result, keepId: keep.id, createId: createId) ??
        result;
  }
  return result;
}

/// What [effect]'s settings that store when a video was recorded hold for
/// one recorded at [dateStamp]'s day and time, by key: a day (see
/// [EffectDateSetting]) and a time of day (see [EffectTimeSetting]), the
/// latter only when [dateStamp] knows it.
Map<String, int> _recordingValuesOf(
  EditorVideoEffect effect,
  DateStampDefaults dateStamp,
) => {
  for (final setting in effectSettingsOf(effect.type))
    ...switch (setting) {
      EffectDateSetting(:final key) => {key: dateStamp.day},
      EffectTimeSetting(:final key) when dateStamp.secondOfDay != null => {
        key: dateStamp.secondOfDay!,
      },
      _ => const <String, int>{},
    },
};

/// [effect] without the days and times of day its settings store when they
/// are [dateStamp]'s.
EditorVideoEffect _withoutRecording(
  EditorVideoEffect effect,
  DateStampDefaults? dateStamp,
) {
  final custom = effect.custom;
  if (dateStamp == null || custom == null) return effect;
  final keys = {
    for (final MapEntry(:key, :value) in _recordingValuesOf(
      effect,
      dateStamp,
    ).entries)
      if (custom.params[key] == value) key,
  };
  if (keys.isEmpty) return effect;
  return _withParams(effect, {
    for (final MapEntry(:key, :value) in custom.params.entries)
      if (!keys.contains(key)) key: value,
  });
}

/// [effect] with [dateStamp]'s day, time of day and layout in the settings
/// that store one and have none.
EditorVideoEffect _withRecording(
  EditorVideoEffect effect,
  DateStampDefaults? dateStamp,
) {
  final custom = effect.custom;
  if (dateStamp == null || custom == null) return effect;
  final values = {
    ..._recordingValuesOf(effect, dateStamp),
    // Not a recording value: a saved style keeps the format its creator chose.
    for (final setting in effectSettingsOf(effect.type))
      if (setting is EffectDateFormatSetting)
        setting.key: dateStamp.layout.index,
  };
  final missing = {
    for (final MapEntry(:key, :value) in values.entries)
      if (!custom.params.containsKey(key)) key: value,
  };
  if (missing.isEmpty) return effect;
  return _withParams(effect, {...custom.params, ...missing});
}

EditorVideoEffect _withParams(
  EditorVideoEffect effect,
  Map<String, Object?> params,
) {
  final custom = effect.custom!;
  return EditorVideoEffect.custom(
    id: effect.id,
    custom: CustomVideoEffect(
      id: custom.id,
      params: params,
      startTime: custom.startTime,
      endTime: custom.endTime,
      shapeMask: custom.shapeMask,
    ),
  );
}
