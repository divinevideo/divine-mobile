// ABOUTME: Tries loaded shader effects out on this device before anything draws
// ABOUTME: them (#12856), remembers which ones it can draw, and draws their tiles.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/remote_shader.dart';
import 'package:path/path.dart' as p;
import 'package:pro_video_editor/pro_video_editor.dart' show CustomVideoEffect;
import 'package:unified_logger/unified_logger.dart';

/// Tells which loaded shader effects this device can draw: the driver has to
/// compile the shader, and the GPU to draw a frame with it within
/// [maxFrameTime]. The native `ShaderEffectCheckChannel` draws it away from the
/// preview and any export.
///
/// What it finds is kept on the device, for the version of the system it was
/// found on, as an update can bring another GPU driver.
///
/// It also draws the tiles of the effects picker, as Flutter only draws
/// shaders that are in the app.
class ShaderEffectCheck {
  /// Creates a check that keeps its answers in the folder [directory] resolves
  /// to.
  ShaderEffectCheck({
    required Future<Directory> Function() directory,
    MethodChannel channel = const MethodChannel('divine/shader_effect_check'),
    String? systemVersion,
  }) : _directory = directory,
       _channel = channel,
       _system =
           '$_rendererVersion ${systemVersion ?? Platform.operatingSystemVersion}';

  /// The longest the GPU may take for one frame of 1080×1920 pixels. The
  /// preview has 33 ms for a frame at 30 frames a second, in which it also
  /// decodes the video and draws every other effect.
  static const maxFrameTime = Duration(milliseconds: 20);

  /// How often an effect without a clear answer is tried, once each time the
  /// app runs: one that was too slow, as the GPU may have been busy, and one
  /// whose try did not come to an end, as it may have crashed the app.
  static const maxTries = 3;

  /// Goes up when the native renderer draws loaded effects differently, so
  /// every one is tried again.
  static const _rendererVersion = 1;

  static const _logName = 'ShaderEffectCheck';
  static const _systemKey = 'system';
  static const _triesKey = 'tries';
  static const _passedKey = 'passed';

  final Future<Directory> Function() _directory;
  final MethodChannel _channel;
  final String _system;

  final _answers = <RemoteShader, Future<bool>>{};
  final _pendingTiles = <(RemoteShader, String), Future<Uint8List?>>{};
  Future<void> _last = Future.value();

  /// Whether this device can draw [shader], whose text is at [path].
  ///
  /// Tries it out unless it already knows, one effect at a time. The answer
  /// stays the same while the app runs.
  ///
  /// Throws an [Exception] when it could not be tried out, as while iOS keeps
  /// an app in the background from the GPU. That says nothing about the effect,
  /// so it neither counts as a try nor is kept: the next call tries again.
  Future<bool> passes(RemoteShader shader, {required String path}) =>
      _answers[shader] ??= _afterTheLast(() async {
        try {
          return await _check(shader, path);
        } on Exception {
          _answers.removeWhere((asked, _) => asked == shader);
          rethrow;
        }
      });

  /// The middle of the picture at [picturePath] with [shader], whose text is at
  /// [path], at full strength on it: a small square JPEG, or `null` when it
  /// could not be drawn. Calls for the same one share the drawing.
  ///
  /// Only for an effect that [passes].
  Future<Uint8List?> drawTile(
    RemoteShader shader, {
    required String path,
    required String picturePath,
  }) {
    final tile = (shader, picturePath);
    return _pendingTiles[tile] ??= _drawTile(shader, path, picturePath)
        .whenComplete(() {
          _pendingTiles.removeWhere((pending, _) => pending == tile);
        });
  }

  Future<Uint8List?> _drawTile(
    RemoteShader shader,
    String path,
    String picturePath,
  ) async {
    try {
      return await _channel.invokeMethod<Uint8List>('drawTile', {
        'effect': _effectOf(shader, path).params,
        'picturePath': picturePath,
      });
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'The tile of the shader effect ${shader.textHash} was not drawn',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  Future<bool> _afterTheLast(Future<bool> Function() check) {
    final answer = _last.then((_) => check());
    // One that fails must not keep the ones after it from being tried.
    _last = answer.then<void>((_) {}, onError: (Object _) {});
    return answer;
  }

  Future<bool> _check(RemoteShader shader, String path) async {
    final file = File(p.join((await _directory()).path, 'shader_checks.json'));
    final key = _keyOf(shader);
    final known = await _read(file);
    final last = switch (known[key]) {
      final Map<String, Object?> entry when entry[_systemKey] == _system =>
        entry,
      _ => const <String, Object?>{},
    };
    if (last[_passedKey] case final bool passed) return passed;
    final triesBefore = switch (last[_triesKey]) {
      final int tries => tries,
      _ => 0,
    };
    if (triesBefore >= maxTries) return false;

    Future<void> keep({required int tries, bool? passed}) => _write(file, {
      ...known,
      key: {_systemKey: _system, _triesKey: tries, _passedKey: ?passed},
    });
    // Before the try, so one that takes the app down with it counts too.
    await keep(tries: triesBefore + 1);
    final Map<String, Object?>? answer;
    try {
      answer = await _channel.invokeMapMethod<String, Object?>(
        'check',
        _effectOf(shader, path).params,
      );
    } on Exception {
      await keep(tries: triesBefore);
      rethrow;
    }
    final frameUs = answer?['frameUs'];
    if (answer?['compiled'] != true || frameUs is! int) {
      await keep(tries: triesBefore + 1, passed: false);
      Log.error(
        'The shader effect ${shader.textHash} does not compile here: '
        '${answer?['reason']}',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }
    final isFastEnough = frameUs <= maxFrameTime.inMicroseconds;
    if (isFastEnough) await keep(tries: triesBefore + 1, passed: true);
    Log.info(
      'The shader effect ${shader.textHash} takes $frameUs µs a frame',
      name: _logName,
      category: LogCategory.video,
    );
    return isFastEnough;
  }

  /// Names the kernel the renderer builds: the text, and the inputs around it.
  static String _keyOf(RemoteShader shader) => [
    shader.textHash,
    for (final input in shader.spec.inputs) '${input.type.name}:${input.key}',
  ].join(' ');

  /// A new effect with [shader] at full strength, as the renderers draw it.
  static CustomVideoEffect _effectOf(RemoteShader shader, String path) {
    final effect = EditorVideoEffect.of(
      id: 'check',
      type: EditorEffectType.shader(shaderFileRendererId, shader),
      intensity: 1,
    );
    return shaderFileEffect(shader, effect.custom!, path: path);
  }

  static Future<Map<String, Object?>> _read(File file) async {
    if (!file.existsSync()) return const {};
    try {
      return jsonDecode(await file.readAsString()) as Map<String, Object?>;
    } on Object {
      // Damaged: every effect is tried again.
      return const {};
    }
  }

  static Future<void> _write(File file, Map<String, Object?> checks) async {
    await file.parent.create(recursive: true);
    final part = File('${file.path}.part');
    await part.writeAsString(jsonEncode(checks), flush: true);
    await part.rename(file.path);
  }
}
