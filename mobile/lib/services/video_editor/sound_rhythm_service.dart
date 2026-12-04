// ABOUTME: Reads where a whole sound hits and how fast it beats, a piece at a
// ABOUTME: time from where the user is, and keeps the result per sound.

import 'dart:async';
import 'dart:io';

import 'package:cache_sync/cache_sync.dart';
import 'package:flutter/foundation.dart';
import 'package:models/models.dart' show AudioEvent, AudioSourceKind;
import 'package:openvine/models/video_editor/sound_rhythm.dart';
import 'package:openvine/services/video_editor/video_editor_beat_resolver.dart';
import 'package:openvine/utils/beat_detection.dart';
import 'package:openvine/utils/wav_decoding.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:sound_service/sound_service.dart';
import 'package:unified_logger/unified_logger.dart';

/// Where [SoundRhythmService] keeps the rhythms it has read.
abstract interface class SoundRhythmStore {
  /// The rhythm kept under [key], or `null` when there is none.
  Future<SoundRhythm?> read(String key);

  /// Keeps [rhythm] under [key].
  Future<void> write(String key, SoundRhythm rhythm);
}

/// Keeps rhythms in the app's [CacheSync] cache.
///
/// A rhythm is read from the sound itself, so it never goes out of date: an
/// entry is kept until the cache's size limit evicts it.
class CacheSyncSoundRhythmStore implements SoundRhythmStore {
  /// Creates a store over [CacheSync], which must be initialised.
  const CacheSyncSoundRhythmStore();

  @override
  Future<SoundRhythm?> read(String key) async {
    final entry = await CacheSync.readEntry(
      key: key,
      fromJson: SoundRhythm.fromJson,
    );
    return entry?.data;
  }

  @override
  Future<void> write(String key, SoundRhythm rhythm) => CacheSync.write(
    key: key,
    value: rhythm,
    toJson: (rhythm) => rhythm.toJson(),
  );
}

/// Reads where a sound hits and how fast it beats, so a music loop can snap
/// to them.
///
/// A song is read in [pieceLength] pieces, the one around where the user is
/// first and then outward, so snapping works there within a moment while the
/// rest is still read. Once the whole sound is read, its rhythm is kept in
/// the [SoundRhythmStore], and reading it again takes no time.
class SoundRhythmService {
  /// Creates the service. The audio of a piece comes from [extractAudio],
  /// a network sound is read from the file [remoteAudioCache] keeps for it,
  /// and finished rhythms go to [store].
  SoundRhythmService({
    Future<Uint8List> Function(AudioExtractConfigs configs)? extractAudio,
    Future<Duration> Function(EditorVideo media)? durationOf,
    RemoteAudioCache? remoteAudioCache,
    SoundRhythmStore? store,
  }) : _extractAudio =
           extractAudio ??
           ((configs) => ProVideoEditor.instance.extractAudio(configs)),
       _durationOf =
           durationOf ??
           ((media) async =>
               (await ProVideoEditor.instance.getMetadata(media)).duration),
       _remoteAudioCache =
           remoteAudioCache ?? (kIsWeb ? null : RemoteAudioCache()),
       _store = store ?? const CacheSyncSoundRhythmStore();

  /// How much of a sound is read at a time.
  static const pieceLength = Duration(seconds: 20);

  /// Bumped whenever the analysis changes, so rhythms read by an older one
  /// are read again.
  static const _keyPrefix = 'sound_rhythm:v1:';

  static const _logName = 'SoundRhythmService';

  final Future<Uint8List> Function(AudioExtractConfigs configs) _extractAudio;
  final Future<Duration> Function(EditorVideo media) _durationOf;
  final RemoteAudioCache? _remoteAudioCache;
  final SoundRhythmStore _store;

  /// The rhythm of [sound], [length] long or as long as its file is when
  /// that is shorter, as more of it is read: first the piece around
  /// [around], then the pieces further away, until the last emitted rhythm
  /// [SoundRhythm.isComplete].
  ///
  /// A rhythm read before is emitted at once, alone; a store that cannot be
  /// read or written to only means the sound is read again. Cancelling the
  /// subscription stops reading after the piece being read.
  ///
  /// Throws when the sound has no source or a piece of it cannot be read;
  /// the pieces read before stay emitted.
  Stream<SoundRhythm> analyze(
    AudioEvent sound, {
    required Duration length,
    required Duration around,
  }) async* {
    final key = await cacheKeyFor(sound);
    if (key != null) {
      final kept = await _kept(key);
      if (kept != null && kept.isComplete) {
        yield kept;
        return;
      }
    }

    final media = await _mediaFor(sound);
    final readLength = await _readLength(media, length);
    final pieces = piecesAround(readLength, around);
    final onsets = <Duration>[];
    TempoEvidence? evidence;
    for (var i = 0; i < pieces.length; i++) {
      final piece = await _readPiece(media, pieces[i], readLength);
      onsets
        ..addAll(piece.hits)
        ..sort();
      evidence = evidence == null ? piece.evidence : evidence + piece.evidence;
      final rhythm = SoundRhythm(
        onsets: List.unmodifiable(onsets),
        tempo: estimateTempo(evidence),
        isComplete: i == pieces.length - 1,
        length: readLength,
      );
      if (rhythm.isComplete && key != null) await _keep(key, rhythm);
      yield rhythm;
    }
  }

  /// The key [sound]'s rhythm is kept under, or `null` when it cannot be
  /// told apart from another sound, such as a file that no longer exists.
  ///
  /// A local file is known by its size and when it last changed as well, so
  /// a file written again under the same path is read again.
  static Future<String?> cacheKeyFor(AudioEvent sound) async {
    final source = sound.resolvedSource;
    if (source == null) return null;
    switch (source.kind) {
      case AudioSourceKind.asset:
        return '${_keyPrefix}asset:${source.path}';
      case AudioSourceKind.network:
        final sha256 = sound.sha256;
        return sha256 != null && sha256.isNotEmpty
            ? '${_keyPrefix}sha256:$sha256'
            : '${_keyPrefix}url:${source.path}';
      case AudioSourceKind.file:
        try {
          final stat = File(source.path).statSync();
          if (stat.type == FileSystemEntityType.notFound) return null;
          return '${_keyPrefix}file:${source.path}:${stat.size}:'
              '${stat.modified.microsecondsSinceEpoch}';
        } on FileSystemException {
          return null;
        }
    }
  }

  /// The stretches of a sound [length] long that are read one at a time,
  /// [pieceLength] each: the one holding [around] first, then the ones after
  /// and before it in turn, nearest first.
  @visibleForTesting
  static List<({Duration from, Duration to})> piecesAround(
    Duration length,
    Duration around,
  ) {
    if (length <= Duration.zero) return const [];
    final count = (length.inMicroseconds / pieceLength.inMicroseconds).ceil();
    final first = (around.inMicroseconds ~/ pieceLength.inMicroseconds).clamp(
      0,
      count - 1,
    );
    ({Duration from, Duration to}) piece(int index) {
      final to = pieceLength * (index + 1);
      return (from: pieceLength * index, to: to < length ? to : length);
    }

    final pieces = [piece(first)];
    for (var step = 1; pieces.length < count; step++) {
      if (first + step < count) pieces.add(piece(first + step));
      if (first - step >= 0) pieces.add(piece(first - step));
    }
    return pieces;
  }

  /// The rhythm kept under [key], or `null` when there is none or the store
  /// cannot be read: the store only saves reading a sound again.
  Future<SoundRhythm?> _kept(String key) async {
    try {
      return await _store.read(key);
    } on Object catch (error, stackTrace) {
      _logStoreFailure('read', error, stackTrace);
      return null;
    }
  }

  /// Keeps [rhythm] under [key], unless the store fails; the rhythm read is
  /// still emitted then.
  Future<void> _keep(String key, SoundRhythm rhythm) async {
    try {
      await _store.write(key, rhythm);
    } on Object catch (error, stackTrace) {
      _logStoreFailure('keep', error, stackTrace);
    }
  }

  static void _logStoreFailure(
    String action,
    Object error,
    StackTrace stackTrace,
  ) => Log.warning(
    'Could not $action a sound rhythm: $error',
    name: _logName,
    category: LogCategory.video,
    error: error,
    stackTrace: stackTrace,
  );

  /// [claimed], or the length of [media] when that is shorter: a sound's
  /// duration comes from its event, which can claim any length.
  Future<Duration> _readLength(EditorVideo media, Duration claimed) async {
    try {
      final actual = await _durationOf(media);
      return actual > Duration.zero && actual < claimed ? actual : claimed;
    } on Object catch (error, stackTrace) {
      // A file the platform cannot tell the length of may still be read.
      Log.warning(
        'Could not tell how long a sound is: $error',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return claimed;
    }
  }

  Future<EditorVideo> _mediaFor(AudioEvent sound) async {
    final source = sound.resolvedSource;
    if (source == null) {
      throw StateError('Sound ${sound.id} has no source to read');
    }
    switch (source.kind) {
      case AudioSourceKind.asset:
        return EditorVideo.asset(source.path);
      case AudioSourceKind.file:
        return EditorVideo.file(File(source.path));
      case AudioSourceKind.network:
        final cache = _remoteAudioCache;
        if (cache == null) return EditorVideo.network(source.path);
        // The editor would download a URL again for every piece; the cache
        // downloads it once, and the waveform shares the file.
        return EditorVideo.file(await cache.fileFor(Uri.parse(source.path)));
    }
  }

  /// The hits and tempo evidence of [piece] of [media], a sound [length]
  /// long, read with a little of the sound around it so a hit at either end
  /// is weighed as it is in the sound.
  Future<_Piece> _readPiece(
    EditorVideo media,
    ({Duration from, Duration to}) piece,
    Duration length,
  ) async {
    const context = VideoEditorBeatResolver.context;
    final start = piece.from > context ? piece.from - context : Duration.zero;
    final end = piece.to + context < length ? piece.to + context : length;
    final wav = await _extractAudio(
      AudioExtractConfigs(
        // The same object for every piece: the plugin keeps its temporary
        // copy of an asset on it instead of copying the asset each time.
        video: media,
        format: AudioFormat.wav,
        startTime: start,
        endTime: end,
      ),
    );
    final read = await compute(
      _analyzePiece,
      (wav: wav, from: piece.from - start, to: piece.to - start),
    );
    return _Piece(
      hits: [for (final hit in read.hits) start + hit],
      evidence: read.evidence,
    );
  }
}

class _Piece {
  const _Piece({required this.hits, required this.evidence});

  final List<Duration> hits;
  final TempoEvidence evidence;
}

/// The hits in [request]'s WAV between its `from` and `to`, and the tempo
/// evidence of that stretch. A WAV that cannot be read holds neither.
_Piece _analyzePiece(({Uint8List wav, Duration from, Duration to}) request) {
  final audio = decodeWavMono(request.wav);
  if (audio == null) {
    return _Piece(
      hits: const [],
      evidence: TempoEvidence.of(
        Float32List(0),
        frameSeconds: OnsetAnalysis.none.frameSeconds,
      ),
    );
  }
  final onsets = analyzeOnsets(audio.samples, sampleRate: audio.sampleRate);
  final frameSeconds = onsets.frameSeconds;
  int frameAt(Duration time) => (time.inMicroseconds / 1e6 / frameSeconds)
      .floor()
      .clamp(0, onsets.strength.length);
  return _Piece(
    hits: [
      for (final hit in onsets.hits)
        if (hit >= request.from && hit < request.to) hit,
    ],
    evidence: TempoEvidence.of(
      Float32List.sublistView(
        onsets.strength,
        frameAt(request.from),
        frameAt(request.to),
      ),
      frameSeconds: frameSeconds,
    ),
  );
}
