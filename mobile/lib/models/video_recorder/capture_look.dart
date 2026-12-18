// ABOUTME: The filter, contrast, saturation and sharpness set on the camera,
// ABOUTME: carried by each take into the editor as edits instead of burned in

import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_editor/filter_settings.dart';
import 'package:pro_image_editor/features/filter_editor/utils/combine_color_matrix_utils.dart'
    show mergeColorMatrices;
import 'package:pro_image_editor/pro_image_editor.dart'
    show FilterMatrix, FilterModel, TuneAdjustmentItem;

/// The look the camera settings page sets before a take: one of the editor's
/// filters, and contrast, saturation and sharpness, each in the units of the
/// editor's Adjust slider of the same kind.
///
/// Neither camera API offers these for video, so the recording stays the raw
/// camera picture. Each take carries the look instead
/// (`DivineVideoClip.captureLook`), and the editor turns the filter into a
/// filter over the take and the rest into an Adjust set over it, where both
/// stay editable. The viewfinder previews the filter, contrast and saturation
/// with [previewMatrix]; sharpness has no colour matrix and shows only in the
/// editor.
class CaptureLook extends Equatable {
  /// Creates a look; there is no filter by default, and every value defaults
  /// to the Adjust slider's neutral 0.
  const CaptureLook({
    this.filter,
    this.contrast = 0,
    this.saturation = 0,
    this.sharpness = 0,
  });

  /// Restores a look written by [toJson]. Returns null for anything else,
  /// and for a look that changes nothing. A filter the picker no longer
  /// offers is dropped.
  static CaptureLook? fromJson(Object? json) {
    if (json is! Map) return null;
    double read(String key) => switch (json[key]) {
      final num value => value.toDouble(),
      _ => 0,
    };
    final look = CaptureLook(
      filter: switch (json[filterKey]) {
        final String name when editorFilterNamed(name) != null => name,
        _ => null,
      },
      contrast: read(contrastKind),
      saturation: read(saturationKind),
      sharpness: read(sharpnessKind),
    );
    return look.isNeutral ? null : look;
  }

  /// The key [toJson] writes [filter] under.
  static const filterKey = 'filter';

  /// The Adjust kind [contrast] is applied as.
  static const contrastKind = 'contrast';

  /// The Adjust kind [saturation] is applied as.
  static const saturationKind = 'saturation';

  /// The Adjust kind [sharpness] is applied as.
  static const sharpnessKind = 'sharpen';

  /// The name of the editor filter over the picture, as the filter picker
  /// lists it (see [editorFilterNamed]), or null for none.
  final String? filter;

  /// Contrast, as the Adjust editor's contrast slider sets it.
  final double contrast;

  /// Saturation, as the Adjust editor's saturation slider sets it.
  final double saturation;

  /// Sharpness, as the Adjust editor's sharpen slider sets it.
  final double sharpness;

  /// Whether the look leaves the picture as the camera took it.
  bool get isNeutral =>
      filterModel == null && contrast == 0 && saturation == 0 && sharpness == 0;

  /// The editor filter [filter] names, or null for none, or for a name the
  /// picker does not offer.
  FilterModel? get filterModel => switch (filter) {
    final name? => editorFilterNamed(name),
    null => null,
  };

  /// The colour matrices of [filterModel] as the filter editor commits a
  /// picked filter, at full strength; empty without a filter.
  FilterMatrix get filterMatrices => switch (filterModel) {
    final preset? => EditedFilter(preset: preset).matrices,
    null => const [],
  };

  /// This look without its filter, or null when nothing else is set.
  ///
  /// The Adjust set is placed from this part alone, so takes that differ
  /// only in their filter share one.
  CaptureLook? get adjustLook {
    final look = withFilter(null);
    return look.isNeutral ? null : look;
  }

  /// The Adjust kinds this look sets, each with its value, in the order the
  /// Adjust editor lists them. That is also the order the editor composes
  /// their colour matrices in, so [previewMatrix] follows it.
  Map<String, double> get adjustValues => {
    if (contrast != 0) contrastKind: contrast,
    if (saturation != 0) saturationKind: saturation,
    if (sharpness != 0) sharpnessKind: sharpness,
  };

  /// One colour matrix for the filter, contrast and saturation of this look,
  /// composed the way the editor draws a filter under an Adjust set, or null
  /// when none of them is set.
  List<double>? get previewMatrix {
    final filters = filterMatrices;
    final tunes = [
      for (final MapEntry(key: kind, :value) in adjustValues.entries)
        if (kind != sharpnessKind) adjustmentOf(kind).toMatrix(value),
    ];
    if (filters.isEmpty && tunes.isEmpty) return null;
    return mergeColorMatrices(filterList: filters, tuneAdjustmentList: tunes);
  }

  /// The editor's Adjust slider for [kind], whose range and colour matrix
  /// the camera uses too.
  static TuneAdjustmentItem adjustmentOf(String kind) => VideoEditorConstants
      .tuneAdjustments
      .firstWhere((item) => item.id == kind);

  /// The value this look gives the Adjust kind [kind], 0 for a kind it does
  /// not set.
  double valueOf(String kind) => switch (kind) {
    contrastKind => contrast,
    saturationKind => saturation,
    sharpnessKind => sharpness,
    _ => 0,
  };

  /// A copy giving the Adjust kind [kind] [value]; a kind this look cannot
  /// set leaves it as it is.
  CaptureLook withValue(String kind, double value) => switch (kind) {
    contrastKind => copyWith(contrast: value),
    saturationKind => copyWith(saturation: value),
    sharpnessKind => copyWith(sharpness: value),
    _ => this,
  };

  /// A copy with the editor filter named [filter], or with none for null.
  CaptureLook withFilter(String? filter) => CaptureLook(
    filter: filter,
    contrast: contrast,
    saturation: saturation,
    sharpness: sharpness,
  );

  /// The filters the camera offers, no filter first and the rest most used
  /// first, the order of its filter strip.
  static final List<String?> filterChoices = [
    null,
    for (final filter in EditorFilterCategory.byPopularity) filter.name,
  ];

  /// A copy with the filter [step] places from this look's in
  /// [filterChoices], as a swipe across the viewfinder moves: 1 the next, -1
  /// the one before. No filter comes before the first and after the last, so
  /// the steps run round.
  CaptureLook withFilterStep(int step) {
    final index = filterChoices.indexOf(filterModel?.name);
    return withFilter(
      filterChoices[(index + step) % filterChoices.length],
    );
  }

  /// A copy with the given values replaced; see [withFilter] for the filter.
  CaptureLook copyWith({
    double? contrast,
    double? saturation,
    double? sharpness,
  }) => CaptureLook(
    filter: filter,
    contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation,
    sharpness: sharpness ?? this.sharpness,
  );

  /// The filter under [filterKey] and the Adjust values by kind, each only
  /// when set.
  Map<String, dynamic> toJson() => {
    if (filterModel case final filter?) filterKey: filter.name,
    ...adjustValues,
  };

  @override
  List<Object?> get props => [filter, contrast, saturation, sharpness];
}
