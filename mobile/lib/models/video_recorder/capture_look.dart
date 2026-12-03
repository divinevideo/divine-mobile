// ABOUTME: The contrast, saturation and sharpness set on the camera, carried
// ABOUTME: by each take into the editor as an Adjust set instead of burned in

import 'package:equatable/equatable.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:pro_image_editor/features/filter_editor/utils/combine_color_matrix_utils.dart'
    show mergeColorMatrices;
import 'package:pro_image_editor/pro_image_editor.dart' show TuneAdjustmentItem;

/// The look the camera settings page sets before a take: contrast,
/// saturation and sharpness, each in the units of the editor's Adjust slider
/// of the same kind.
///
/// Neither camera API offers these for video, so the recording stays the raw
/// camera picture. Each take carries the look instead
/// (`DivineVideoClip.captureLook`), and the editor turns it into an Adjust
/// set over the take, where it stays editable. The viewfinder previews
/// contrast and saturation with [previewMatrix]; sharpness has no colour
/// matrix and shows only in the editor.
class CaptureLook extends Equatable {
  /// Creates a look; every value defaults to the Adjust slider's neutral 0.
  const CaptureLook({
    this.contrast = 0,
    this.saturation = 0,
    this.sharpness = 0,
  });

  /// Restores a look written by [toJson]. Returns null for anything else,
  /// and for a look that changes nothing.
  static CaptureLook? fromJson(Object? json) {
    if (json is! Map) return null;
    double read(String key) => switch (json[key]) {
      final num value => value.toDouble(),
      _ => 0,
    };
    final look = CaptureLook(
      contrast: read(contrastKind),
      saturation: read(saturationKind),
      sharpness: read(sharpnessKind),
    );
    return look.isNeutral ? null : look;
  }

  /// The Adjust kind [contrast] is applied as.
  static const contrastKind = 'contrast';

  /// The Adjust kind [saturation] is applied as.
  static const saturationKind = 'saturation';

  /// The Adjust kind [sharpness] is applied as.
  static const sharpnessKind = 'sharpen';

  /// Contrast, as the Adjust editor's contrast slider sets it.
  final double contrast;

  /// Saturation, as the Adjust editor's saturation slider sets it.
  final double saturation;

  /// Sharpness, as the Adjust editor's sharpen slider sets it.
  final double sharpness;

  /// Whether the look leaves the picture as the camera took it.
  bool get isNeutral => contrast == 0 && saturation == 0 && sharpness == 0;

  /// The Adjust kinds this look sets, each with its value, in the order the
  /// Adjust editor lists them. That is also the order the editor composes
  /// their colour matrices in, so [previewMatrix] follows it.
  Map<String, double> get adjustValues => {
    if (contrast != 0) contrastKind: contrast,
    if (saturation != 0) saturationKind: saturation,
    if (sharpness != 0) sharpnessKind: sharpness,
  };

  /// One colour matrix for the contrast and saturation of this look, built
  /// and composed the way the editor draws its Adjust set, or null when
  /// neither is set.
  List<double>? get previewMatrix {
    final matrices = [
      for (final MapEntry(key: kind, :value) in adjustValues.entries)
        if (kind != sharpnessKind) adjustmentOf(kind).toMatrix(value),
    ];
    if (matrices.isEmpty) return null;
    return mergeColorMatrices(
      filterList: const [],
      tuneAdjustmentList: matrices,
    );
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

  /// A copy with the given values replaced.
  CaptureLook copyWith({
    double? contrast,
    double? saturation,
    double? sharpness,
  }) => CaptureLook(
    contrast: contrast ?? this.contrast,
    saturation: saturation ?? this.saturation,
    sharpness: sharpness ?? this.sharpness,
  );

  /// The values that are set, by Adjust kind.
  Map<String, dynamic> toJson() => adjustValues;

  @override
  List<Object?> get props => [contrast, saturation, sharpness];
}
