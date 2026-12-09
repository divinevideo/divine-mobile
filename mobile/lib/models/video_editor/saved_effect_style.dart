// ABOUTME: A combination of video effects saved under a name of the user's
// ABOUTME: choosing, so it can be applied to later videos (#11695).

import 'package:equatable/equatable.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_style_name.dart';

/// An [EffectStyle] the user saved for reuse across drafts.
///
/// A saved style is a copy of the effects, not a reference: applying it
/// writes them onto the video, so deleting the saved style later leaves every
/// video that used it untouched.
class SavedEffectStyle extends Equatable {
  /// Creates a saved style.
  const SavedEffectStyle({
    required this.id,
    required this.name,
    required this.style,
    required this.createdAt,
    this.orderIndex = 0,
  });

  /// Unique style identifier.
  final String id;

  /// The user's own display name for this style. Never localized.
  final String name;

  /// The look itself.
  final EffectStyle style;

  /// When the user saved the style.
  final DateTime createdAt;

  /// Position in the picker, ascending.
  final int orderIndex;

  /// Longest name a style may carry; see [savedStyleMaxNameLength].
  static const int maxNameLength = savedStyleMaxNameLength;

  /// Trims [rawName] and returns it, or `null` when it holds no usable text;
  /// see [sanitizeSavedStyleName].
  static String? sanitizeName(String rawName) =>
      sanitizeSavedStyleName(rawName);

  /// Copy with the given fields replaced.
  SavedEffectStyle copyWith({String? name, int? orderIndex}) =>
      SavedEffectStyle(
        id: id,
        name: name ?? this.name,
        style: style,
        createdAt: createdAt,
        orderIndex: orderIndex ?? this.orderIndex,
      );

  @override
  List<Object?> get props => [id, name, style, createdAt, orderIndex];
}
