import 'package:flutter/services.dart';

/// Something an on-device classifier saw in one sampled frame.
class FrameLabel {
  /// Creates a label with the classifier's [confidence], from 0 to 1.
  const FrameLabel({required this.label, required this.confidence});

  /// The classifier's own name for it, such as `dog` or `Sunset`. Apple's
  /// and Android's classifiers name things differently.
  final String label;

  /// How sure the classifier is, from 0 to 1.
  final double confidence;
}

/// Labels a video's frames on the device: with Vision on Apple platforms and
/// with ML Kit's image classifier on Android. Nothing leaves the device, and
/// nothing is logged.
class FrameLabeler {
  /// Creates a bridge with an injectable channel.
  FrameLabeler({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('publishing_suggestions');

  final MethodChannel _channel;

  /// What the classifier saw in [frames], every frame's labels in one list.
  /// Empty where the device cannot label frames.
  Future<List<FrameLabel>> label(List<Uint8List> frames) async {
    if (frames.isEmpty) return const [];
    try {
      final result = await _channel.invokeListMethod<Object?>('labels', {
        'frames': frames,
      });
      return [
        for (final entry in result ?? const <Object?>[])
          if (entry case {
            'label': final String label,
            'confidence': final num confidence,
          })
            FrameLabel(label: label, confidence: confidence.toDouble()),
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }
}
