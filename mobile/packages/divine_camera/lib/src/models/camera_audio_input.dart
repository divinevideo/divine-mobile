// ABOUTME: A microphone the camera can record from: built-in, wired, USB or
// ABOUTME: Bluetooth, with the name the system gives it

import 'package:equatable/equatable.dart';

/// The kind of microphone a [CameraAudioInput] is.
enum DivineAudioInputType {
  /// The phone's own microphone.
  builtIn,

  /// A microphone on a cable to the headphone jack.
  wired,

  /// A USB microphone or receiver.
  usb,

  /// A Bluetooth headset or microphone. Records at phone-call quality.
  bluetooth;

  /// Reads a type from its platform name; an unknown one is `null`.
  static DivineAudioInputType? fromNativeString(String value) =>
      values.where((type) => type.name == value).firstOrNull;
}

/// A microphone connected right now that the camera can record from.
class CameraAudioInput extends Equatable {
  /// Creates an audio input.
  const CameraAudioInput({
    required this.id,
    required this.name,
    required this.type,
  });

  /// Reads an audio input from a platform map, or `null` for a kind of
  /// microphone this side does not know.
  static CameraAudioInput? fromMap(Map<dynamic, dynamic> map) {
    final type = DivineAudioInputType.fromNativeString(
      map['type'] as String? ?? '',
    );
    if (type == null) return null;
    return CameraAudioInput(
      id: map['id'] as String,
      name: map['name'] as String? ?? '',
      type: type,
    );
  }

  /// What the platform knows this microphone by, to choose it again.
  final String id;

  /// The name the system gives the microphone, such as a headset's product
  /// name. Can be empty.
  final String name;

  /// The kind of microphone.
  final DivineAudioInputType type;

  @override
  String toString() => 'CameraAudioInput(id: $id, name: $name, type: $type)';

  @override
  List<Object?> get props => [id, name, type];
}
