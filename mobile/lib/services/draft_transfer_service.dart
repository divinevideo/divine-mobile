// ABOUTME: Packs a portable, editable video draft for an encrypted DM.
// ABOUTME: Restores its media into new local files and saves an account-scoped copy.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:blurhash_service/blurhash_service.dart';
import 'package:crypto/crypto.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/aid.dart';
import 'package:nostr_sdk/nip19/pubkeys_equal.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/utils/clip_swap_files.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:openvine/utils/editor_state_history_compaction.dart';
import 'package:openvine/utils/json_tree_rewrite.dart';
import 'package:openvine/utils/local_media_fields.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';
import 'package:uuid/uuid.dart';

/// The project format is a bounded JSON manifest followed by the listed
/// media bytes. Media entries use numeric references and generated filenames.
class DraftTransferService {
  /// Creates a [DraftTransferService] for the files under [documentsPath].
  ///
  /// [signOwnPhotos], [signOwnClips] and [signEditSteps] sign a draft before
  /// it is sent (see [signForTransfer]), binding each file to the sender's
  /// account only; leave them out where this device or build cannot sign.
  ///
  /// [verifier] checks every picture and video of a received draft (see
  /// [importDraft]); leave it out where this platform cannot read C2PA,
  /// which refuses the draft.
  DraftTransferService({
    required this.documentsPath,
    ClipProvenanceVerifier? verifier,
    Future<Set<String>> Function(List<String> photos, String senderPubkey)?
    signOwnPhotos,
    Future<Set<String>> Function(
      List<DivineVideoClip> clips,
      String senderPubkey,
    )?
    signOwnClips,
    Future<Set<String>> Function(List<C2paEditStep> steps, String senderPubkey)?
    signEditSteps,
  }) : _verifier = verifier,
       _signOwnPhotos = signOwnPhotos,
       _signOwnClips = signOwnClips,
       _signEditSteps = signEditSteps;

  final String documentsPath;
  final ClipProvenanceVerifier? _verifier;
  final Future<Set<String>> Function(List<String> photos, String senderPubkey)?
  _signOwnPhotos;
  final Future<Set<String>> Function(
    List<DivineVideoClip> clips,
    String senderPubkey,
  )?
  _signOwnClips;
  final Future<Set<String>> Function(
    List<C2paEditStep> steps,
    String senderPubkey,
  )?
  _signEditSteps;
  final Map<
    String,
    ({Future<DivineVideoDraft> job, bool Function() stillWanted})
  >
  _imports = {};

  static const _magic = 0x44564431; // DVD1
  static const _headerBytes = 8;
  static const int _maxManifestBytes = 8 * 1024 * 1024;
  static const _maxFiles = 256;
  static const _extensions = {
    '.mp4',
    '.mov',
    '.m4v',
    '.webm',
    '.mkv',
    '.avi',
    '.3gp',
    '.png',
    '.jpg',
    '.jpeg',
    '.webp',
    '.gif',
    '.heic',
    '.heif',
    '.avif',
    '.aac',
    '.m4a',
    '.mp3',
    '.wav',
    '.ogg',
    '.flac',
    '.opus',
    '.caf',
    '.aiff',
  };

  /// Signs what [draft] holds of this device's own photos, footage and edits
  /// that is still without a C2PA manifest, before the draft is sent.
  ///
  /// The recipient keeps only pictures and videos that carry valid
  /// credentials (see [importDraft]), so a photo the camera took and could
  /// not sign then, or never signs, is signed now as a capture.
  ///
  /// A received copy keeps no record of what its videos were edited from, so
  /// its recipient can only sign an edit against the files themselves. A
  /// recording left unsigned offline, or a file the editor rendered and kept
  /// unsigned, would otherwise arrive without credentials and leave every
  /// post made from it unsigned. Footage someone else sent or published is
  /// not signed (see [editStepsOf]).
  ///
  /// Every file is bound to [senderPubkey]'s account: one that would be
  /// bound to anyone else, after the session changed, is left unsigned.
  ///
  /// Best effort: a file that cannot be signed, for example offline, is sent
  /// as it is, and a failure to sign is logged rather than thrown.
  Future<void> signForTransfer(
    DivineVideoDraft draft, {
    required String senderPubkey,
  }) async {
    final signOwnPhotos = _signOwnPhotos;
    final signOwnClips = _signOwnClips;
    final signEditSteps = _signEditSteps;
    if (signOwnPhotos == null ||
        signOwnClips == null ||
        signEditSteps == null) {
      return;
    }
    try {
      final clips = [
        for (final clip in clipsOfDraft(draft, documentsPath)) ...[
          clip,
          ?clip.secondaryCamera?.clip,
        ],
      ];
      // A clip and its undo copies, and split halves, name a file twice.
      final steps = <String, C2paEditStep>{
        for (final clip in clips)
          for (final step in editStepsOf(clip)) step.path: step,
        for (final (:clip, :file) in bakedSwapFilesInHistory(
          draft.editorStateHistory,
          documentsPath,
        ))
          for (final step in editStepOf(clip, file) ?? const <C2paEditStep>[])
            step.path: step,
      };
      // Photos first, those the draft sends and those its edits were made
      // from, such as a still before it was turned: an edit is signed against
      // them, and one signed after them carries their credentials.
      final photos = {
        ..._photosOf(draft),
        for (final step in steps.values)
          for (final source in step.sources)
            if (source.kind == C2paSourceKind.image) source.path,
      }.toList();
      if (photos.isNotEmpty) await signOwnPhotos(photos, senderPubkey);
      // Recordings next: the edits are signed against them.
      await signOwnClips(clips, senderPubkey);
      if (steps.isNotEmpty) {
        await signEditSteps(steps.values.toList(), senderPubkey);
      }
    } on Exception catch (error, stackTrace) {
      Log.warning(
        'Could not sign a draft before sending it',
        name: 'DraftTransferService',
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// The pictures [draft] sends: every file it names that is not a sound
  /// or a poster, and that has a photo's extension.
  List<String> _photosOf(DivineVideoDraft draft) {
    final photos = <String>{};
    _rewriteMedia(_projectFields(draft.toJson()), (
      value, {
      required audio,
      required optional,
    }) {
      if (!audio &&
          !optional &&
          C2paSigningService.photoMimeTypeFor(value) != null) {
        photos.add(p.join(documentsPath, p.basename(value)));
      }
      return value;
    });
    return photos.toList();
  }

  /// Creates an owned temporary project file. The caller deletes or transfers it.
  Future<File> exportDraft(
    DivineVideoDraft draft, {
    required Directory temporaryDirectory,
  }) async {
    if (draft.isLocalOnly) throw const FormatException('Device-only draft');
    if (draft.clips.isEmpty) throw const FormatException('Empty draft');
    final canonicalDocumentsPath = Directory(
      documentsPath,
    ).resolveSymbolicLinksSync();
    final media =
        <String, ({File file, int size, String extension, int index})>{};
    var mediaBytes = 0;
    final project = _rewriteMedia(_projectFields(draft.toJson()), (
      value, {
      required audio,
      required optional,
    }) {
      final resolved = audio
          ? resolveAudioPath(value, documentsPath)
          : p.join(documentsPath, p.basename(value));
      final file = File(resolved);
      if (!file.existsSync() && optional) return null;
      if (!file.existsSync() ||
          !p.isWithin(
            canonicalDocumentsPath,
            file.resolveSymbolicLinksSync(),
          )) {
        throw const FormatException('Draft media is missing or external');
      }
      final extension = p.extension(resolved).toLowerCase();
      if (!_extensions.contains(extension)) {
        throw const FormatException('Unsupported draft media');
      }
      final key = file.path;
      final existing = media[key];
      if (existing != null) return '@${existing.index}';
      final size = file.lengthSync();
      mediaBytes += size;
      if (size == 0 || media.length == _maxFiles) {
        throw const FormatException('Invalid draft media');
      }
      if (mediaBytes > dmVideoMaxPlaintextBytes) {
        throw DmVideoTooLargeException(mediaBytes);
      }
      final index = media.length;
      media[key] = (file: file, size: size, extension: extension, index: index);
      return '@$index';
    });
    final manifest = utf8.encode(
      jsonEncode({
        'project': project,
        'files': [
          for (final entry in media.values)
            {'extension': entry.extension, 'size': entry.size},
        ],
      }),
    );
    final total = _headerBytes + manifest.length + mediaBytes;
    if (manifest.length > _maxManifestBytes ||
        total > dmVideoMaxPlaintextBytes) {
      throw DmVideoTooLargeException(total);
    }

    _validateHistory(project, manifest.length);

    final output = File(
      p.join(temporaryDirectory.path, '${const Uuid().v4()}.divinedraft'),
    );
    try {
      final header = ByteData(_headerBytes)
        ..setUint32(0, _magic)
        ..setUint32(4, manifest.length);
      final sink = output.openWrite();
      try {
        sink
          ..add(header.buffer.asUint8List())
          ..add(manifest);
        for (final entry in media.values) {
          await sink.addStream(entry.file.openRead(0, entry.size));
        }
      } finally {
        await sink.close();
      }
      if (output.lengthSync() != total) {
        throw const FormatException('Media changed during export');
      }
      return output;
    } on Object {
      await _deleteFiles([output]);
      rethrow;
    }
  }

  /// A blurhash of [draft]'s cover, sent with a share so the chat card shows
  /// a preview before anyone downloads the project. Only the blurhash leaves
  /// the device: an encrypted thumbnail would reuse the project's GCM nonce.
  ///
  /// Null when the draft has no readable cover or encoding takes longer than
  /// [timeout]. Never throws.
  Future<String?> readCoverBlurhash(
    DivineVideoDraft draft, {
    Duration timeout = const Duration(seconds: 10),
  }) async {
    final path = draft.coverThumbnailPath;
    if (path == null || path.isEmpty) return null;
    try {
      var file = File(path);
      if (!file.existsSync()) {
        file = File(p.join(documentsPath, p.basename(path)));
      }
      if (!file.existsSync()) return null;
      final bytes = await file.readAsBytes();
      return await BlurhashService.generateBlurhash(
        bytes,
      ).timeout(timeout, onTimeout: () => null);
    } on Object catch (error) {
      // The preview is optional; a draft whose cover cannot be read still
      // sends. The path is left out of the log.
      Log.warning(
        'Left the cover out of a shared draft: ${error.runtimeType}',
        name: 'DraftTransferService',
        category: LogCategory.video,
      );
      return null;
    }
  }

  /// Downloads only on request. Reopening the same message returns the
  /// recipient's existing copy, including any edits made since importing.
  ///
  /// A received clip counts as footage of its own file. Every picture and
  /// video the draft carries must have valid credentials of its own, as for a
  /// restored library backup. A file the editor could swap in as a clip's
  /// video (see [ClipSwapFile]) that has none is left out, and the edit stays
  /// with only undoing it lost; any other such file takes the clip or layer
  /// that uses it along (see [_withOnlyProvenMedia]).
  ///
  /// Throws a [StateError] when a check cannot run, so the import can be
  /// tried again, and a [FormatException] when a file without credentials is
  /// still needed or this platform cannot check.
  Future<DivineVideoDraft> importDraft({
    required String messageId,
    required String senderPubkey,
    required DraftStorageService storage,
    required Future<Uint8List> Function() download,
    required bool Function() stillWanted,
  }) async {
    final owner = storage.ownerPubkey;
    if (owner == null || !stillWanted()) {
      throw StateError('No active draft owner');
    }
    final digest = sha256.convert(utf8.encode('$owner:$messageId'));
    final id = 'draft_shared_$digest';
    final active = _imports[id];
    if (active != null) {
      try {
        return await active.job;
      } on Object {
        // An import its own caller gave up on fails on its way out. A later
        // tap that still wants the draft starts over rather than sharing it.
        if (active.stillWanted() || !stillWanted()) rethrow;
      }
      return importDraft(
        messageId: messageId,
        senderPubkey: senderPubkey,
        storage: storage,
        download: download,
        stillWanted: stillWanted,
      );
    }
    final job = _importDraft(
      id: id,
      senderPubkey: senderPubkey,
      storage: storage,
      download: download,
      stillWanted: stillWanted,
    );
    _imports[id] = (job: job, stillWanted: stillWanted);
    try {
      return await job;
    } finally {
      if (identical(_imports[id]?.job, job)) _imports.remove(id);
    }
  }

  Future<DivineVideoDraft> _importDraft({
    required String id,
    required String senderPubkey,
    required DraftStorageService storage,
    required Future<Uint8List> Function() download,
    required bool Function() stillWanted,
  }) async {
    final existing = await storage.getDraftById(id);
    if (existing != null) return existing;
    if (!stillWanted()) throw StateError('Draft import cancelled');
    final bundle = await download();
    if (!stillWanted()) throw StateError('Draft import cancelled');
    if (bundle.length < _headerBytes ||
        bundle.length > dmVideoMaxPlaintextBytes) {
      throw const FormatException('Invalid draft size');
    }
    final header = ByteData.sublistView(bundle, 0, _headerBytes);
    final manifestSize = header.getUint32(4);
    if (header.getUint32(0) != _magic ||
        manifestSize > _maxManifestBytes ||
        manifestSize > bundle.length - _headerBytes) {
      throw const FormatException('Unknown project format');
    }
    var offset = _headerBytes + manifestSize;
    final manifest = jsonDecode(
      utf8.decode(Uint8List.sublistView(bundle, _headerBytes, offset)),
    ) as Map<String, dynamic>;
    final project = manifest['project'] as Map<String, dynamic>;
    _validateDepth(project);
    _validateHistory(project, manifestSize);
    final files = manifest['files'] as List<dynamic>;
    if (files.length > _maxFiles) {
      throw const FormatException('Too many media files');
    }
    final entries = <({String extension, int start, int end})>[];
    for (final item in files.cast<Map<String, dynamic>>()) {
      final extension = item['extension'] as String;
      final size = item['size'] as int;
      if (!_extensions.contains(extension) ||
          size <= 0 ||
          size > bundle.length - offset) {
        throw const FormatException('Invalid media entry');
      }
      entries.add((extension: extension, start: offset, end: offset + size));
      offset += size;
    }
    if (offset != bundle.length) throw const FormatException('Trailing data');

    int indexOf(String value) {
      final index = value.startsWith('@')
          ? int.tryParse(value.substring(1))
          : null;
      if (index == null || index < 0 || index >= entries.length) {
        throw const FormatException('Invalid media reference');
      }
      return index;
    }

    final nonce = const Uuid().v4();
    final destinations = <int, String>{};
    // Files only a list of edit sources named, which earlier versions sent,
    // and posters, which no one signs and the app draws again. They are left
    // behind with the field that named them.
    final dropped = <int>{};
    final audioFiles = <int>{};
    final restored = _rewriteMedia(
      _projectFields(project),
      (value, {required audio, required optional}) {
        final index = indexOf(value);
        if (optional) {
          dropped.add(index);
          return null;
        }
        if (audio) audioFiles.add(index);
        final name = 'shared_${nonce}_$index${entries[index].extension}';
        final relative = audio ? p.join(extractedClipAudioDirName, name) : name;
        if (destinations.putIfAbsent(index, () => relative) != relative) {
          throw const FormatException('Conflicting media reference');
        }
        return relative;
      },
      senderPubkey: senderPubkey,
      dropMedia: (value) => dropped.add(indexOf(value)),
    );
    if ({...destinations.keys, ...dropped}.length != entries.length) {
      throw const FormatException('Unreferenced media');
    }

    final written = <File>[];
    try {
      for (final destination in destinations.entries) {
        if (!stillWanted()) throw StateError('Draft import cancelled');
        final entry = entries[destination.key];
        final file = File(p.join(documentsPath, destination.value));
        written.add(file);
        await file.parent.create(recursive: true);
        await file.writeAsBytes(
          Uint8List.sublistView(bundle, entry.start, entry.end),
        );
      }
      final kept = await _withOnlyProvenMedia(
        restored,
        written: written,
        checked: {
          for (final MapEntry(:key, :value) in destinations.entries)
            if (!audioFiles.contains(key)) value,
        },
        nonce: nonce,
        stillWanted: stillWanted,
      );
      final now = DateTime.now().toIso8601String();
      final draft = DivineVideoDraft.fromJson({
        ...kept,
        'id': id,
        'createdAt': now,
        'lastModified': now,
        'publishStatus': PublishStatus.draft.name,
        'clipSourceCredits': _creditSender(
          ClipSourceCredit.listFromJson(kept['clipSourceCredits']),
          senderPubkey,
        ),
      }, documentsPath);
      if (draft.clips.isEmpty ||
          draft.clips.any((clip) => !clip.hasResolvableVideoFile) ||
          draft.clips.map((clip) => clip.id).toSet().length !=
              draft.clips.length) {
        throw const FormatException('Unusable draft timeline');
      }
      final clips = [
        for (final clip in draft.clips) ...[clip, ?clip.secondaryCamera?.clip],
      ];
      if (clips.any((clip) => !_isImportedCopy(clip, senderPubkey)) ||
          !_creditsSanitized(draft.clipSourceCredits, senderPubkey)) {
        throw const FormatException('Unsanitized clip');
      }
      if (!stillWanted()) throw StateError('Draft import cancelled');
      await storage.saveDraft(draft);
      return draft;
    } on Object {
      await _deleteFiles(written);
      rethrow;
    }
  }

  /// [project] with only media that carries valid credentials of its own.
  ///
  /// Every file in [checked], each picture and video the import wrote, is
  /// verified. One that fails goes, with what uses it:
  ///
  /// * A file the editor could swap in (see [withoutSwapFiles]) only loses
  ///   that field or record, and so does the footage a clip's chroma key was
  ///   applied to unless the keyed video that clip plays is proven too, as in
  ///   a restored library backup: a keyed clip can be signed as an edit of
  ///   that footage (see [DivineVideoClip.unkeyedSources]). That pairing
  ///   belongs to one clip, so only that clip loses its footage. A footage
  ///   record with no key beside it, which this app never writes, is dropped
  ///   too.
  /// * Any other file takes the clip or editor layer that names it along.
  ///
  /// Pictures the editor history carries as raw bytes are dropped as well:
  /// no file holds them, so nothing can prove where they came from. Where
  /// this platform cannot check, nothing is proven.
  ///
  /// Throws a [FormatException] when a failed file is still named somewhere
  /// else. Each file the import wrote that the result no longer names is
  /// deleted; it stays in [written], so a failed import retries the delete.
  Future<Map<String, dynamic>> _withOnlyProvenMedia(
    Map<String, dynamic> project, {
    required List<File> written,
    required Set<String> checked,
    required String nonce,
    required bool Function() stillWanted,
  }) async {
    final ownFiles = {for (final file in written) file.path: file};
    final verdicts = <String, bool>{};
    Future<bool> proven(String? name) async {
      if (name == null) return false;
      if (!stillWanted()) throw StateError('Draft import cancelled');
      final path = p.join(documentsPath, name);
      if (verdicts[path] case final verdict?) return verdict;
      final file = ownFiles[path];
      return verdicts[path] = file != null && await _hasOwnCredentials(file);
    }

    final ownName = RegExp('shared_${RegExp.escape(nonce)}_(\\d+)');
    String? ownKey(String name) => ownName.firstMatch(name)?[0];
    final unproven = <String>{
      for (final name in checked)
        if (!await proven(name)) ?ownKey(name),
    };

    final refused = <String>{};
    for (final name in swapFileNamesIn(project)) {
      if (!await proven(name)) refused.add(name);
    }
    var kept = refused.isEmpty
        ? project
        : withoutSwapFiles(project, (name) => !refused.contains(name))!
              as Map<String, dynamic>;
    for (final video in _keyedVideosIn(kept)) {
      await proven(video);
    }
    var unpaired = 0;
    kept =
        rewriteJsonMaps(kept, (map) {
              if (map['chromaKeySourcePath'] is! String) return null;
              final video = map['filePath'];
              final paired =
                  _readsAsKey(map['chromaKey']) &&
                  video is String &&
                  verdicts[p.join(documentsPath, video)] == true;
              if (paired) return null;
              unpaired++;
              return Map<String, dynamic>.from(map)
                ..remove('chromaKeySourcePath');
            })!
            as Map<String, dynamic>;

    bool namesUnproven(Object? json) {
      var found = false;
      _forEachString(json, (value) {
        found =
            found ||
            ownName
                .allMatches(value)
                .any((match) => unproven.contains(match[0]));
      });
      return found;
    }

    var removed = 0;
    final droppedLayers = <String>{};
    void noteDropped(Object? item) {
      if (item is Map && !_isClipJson(item) && item['id'] is String) {
        droppedLayers.add(item['id'] as String);
      }
    }

    kept =
        rewriteJsonMaps(kept, (map) {
              Map<String, dynamic>? copy;
              for (final MapEntry(:key, :value) in map.entries) {
                // A layer the editor history keeps once under its id.
                if (_isRawPictureList(key, value) ||
                    (value is Map &&
                        _usesMedia(value) &&
                        namesUnproven(value))) {
                  (copy ??= Map<String, dynamic>.from(map)).remove(key);
                  noteDropped(value);
                  removed++;
                  continue;
                }
                if (value is! List) continue;
                final remaining = <Object?>[];
                for (final item in value) {
                  // A step that changes a layer lists only what changed, with
                  // no type.
                  final isLayer = key == 'layers' && item is Map;
                  if ((isLayer || _usesMedia(item)) && namesUnproven(item)) {
                    noteDropped(item);
                  } else {
                    remaining.add(item);
                  }
                }
                if (remaining.length == value.length) continue;
                removed += value.length - remaining.length;
                (copy ??= Map<String, dynamic>.from(map))[key! as String] =
                    remaining;
              }
              return copy;
            })!
            as Map<String, dynamic>;
    kept = _withoutLayers(kept, droppedLayers);
    if (namesUnproven(kept)) {
      throw const FormatException('Unproven media');
    }
    if (refused.isNotEmpty || unpaired > 0 || removed > 0) {
      Log.info(
        'Left out of a received draft, for carrying no valid credentials: '
        '${refused.length} files the editor could swap in, the footage of '
        '$unpaired keyed clips, and $removed clips, layers and pictures',
        name: 'DraftTransferService',
        category: LogCategory.video,
      );
    }
    // One walk of the draft, however many files the import wrote.
    final mentioned = <String>{};
    _forEachString(kept, (value) {
      for (final match in ownName.allMatches(value)) {
        mentioned.add(match[0]!);
      }
    });
    await _deleteFiles([
      for (final file in written)
        if (ownKey(p.basename(file.path)) case final key?
            when !mentioned.contains(key))
          file,
    ]);
    return kept;
  }

  /// [project] without the editor layers [ids] anywhere in its editor
  /// history.
  ///
  /// The editor keeps a layer in full once under `references`, and each undo
  /// step lists it by id, usually without what it shows. A step that still
  /// named a dropped layer would load it empty, and the draft could not be
  /// posted until it was opened in the editor.
  static Map<String, dynamic> _withoutLayers(
    Map<String, dynamic> project,
    Set<String> ids,
  ) {
    final history = project['editorStateHistory'];
    if (ids.isEmpty || history is! Map) return project;
    bool isDropped(Object? layer) => layer is Map && ids.contains(layer['id']);
    final kept = rewriteJsonMaps(history, (map) {
      Map<String, dynamic>? copy;
      final layers = map['layers'];
      if (layers is List && layers.any(isDropped)) {
        copy = Map<String, dynamic>.from(map)
          ..['layers'] = [
            for (final layer in layers)
              if (!isDropped(layer)) layer,
          ];
      }
      final references = map['references'];
      if (references is Map && references.keys.any(ids.contains)) {
        (copy ??= Map<String, dynamic>.from(map))['references'] =
            Map<String, dynamic>.from(references)
              ..removeWhere((id, _) => ids.contains(id));
      }
      return copy;
    });
    return {...project, 'editorStateHistory': kept};
  }

  /// Whether [item], an entry of a list, is something a draft can do
  /// without that names media: a clip, or an editor layer. A file name in a
  /// clip's `retainedSourcePaths` counts too.
  static bool _usesMedia(Object? item) => switch (item) {
    String() => true,
    final Map<Object?, Object?> map =>
      _isClipJson(map) || (map['id'] is String && map['type'] is String),
    _ => false,
  };

  /// Whether [value], under [key] in the editor history, is the editor's
  /// list of widgets it captured as pictures: `widgetRecords`, or
  /// `stickers` in its older format.
  static bool _isRawPictureList(Object? key, Object? value) =>
      key == 'widgetRecords' ||
      (key == 'stickers' &&
          value is List &&
          value.every((item) => item is List));

  /// Whether [raw] loads as a clip's chroma key, as
  /// [DivineVideoClip.fromJson] reads it: a key it cannot read is dropped
  /// there, which would leave its footage behind without it.
  bool _readsAsKey(Object? raw) {
    if (raw is! Map) return false;
    try {
      ClipChromaKey.fromJson(raw.cast<String, dynamic>(), documentsPath);
      return true;
    } on Object {
      return false;
    }
  }

  /// The video each clip in [project] plays that names its chroma key's
  /// footage.
  static Set<String> _keyedVideosIn(Map<String, dynamic> project) {
    final found = <String>{};
    rewriteJsonMaps(project, (map) {
      final video = map['filePath'];
      if (map['chromaKeySourcePath'] is String && video is String) {
        found.add(video);
      }
      return null;
    });
    return found;
  }

  /// Whether the received [file] carries valid credentials. None does where
  /// this platform cannot check.
  ///
  /// Throws a [StateError] when the check cannot run, for example offline.
  Future<bool> _hasOwnCredentials(File file) async {
    final verifier = _verifier;
    if (verifier == null) return false;
    final result = await verifier.verify(
      file.path,
      unsettledSignerIsUnavailable: true,
    );
    // Reopening the message returns the stored copy, so importing without
    // the file would lose it for good. A failed import can be tried again.
    if (result.status == ClipProvenanceStatus.unavailable) {
      throw StateError('Draft media could not be checked');
    }
    return result.status == ClipProvenanceStatus.verified;
  }

  /// Calls [visit] with every string [json] holds, at any depth.
  static void _forEachString(Object? json, void Function(String) visit) {
    switch (json) {
      case final String value:
        visit(value);
      case final Map<Object?, Object?> map:
        for (final value in map.values) {
          _forEachString(value, visit);
        }
      case final List<Object?> list:
        for (final value in list) {
          _forEachString(value, visit);
        }
    }
  }

  static const _projectKeys = {
    'clips',
    'title',
    'description',
    'allowVideoReuse',
    'captionMentions',
    'inspiredByVideo',
    'inspiredByNpubs',
    'hashtags',
    'selectedApproach',
    'editorStateHistory',
    'editorEditingParameters',
    'selectedSound',
    'audioShareAttribution',
    'contentWarning',
    'thumbnailTimestamp',
    'customThumbnailPath',
    'clipSourceCredits',
  };

  static Map<String, dynamic> _projectFields(Map<String, dynamic> json) => {
    for (final key in _projectKeys)
      if (json.containsKey(key)) key: json[key],
  };

  /// The keys under which a clip and its undo records name the files a video
  /// was edited from (see [DivineVideoClip.derivedFrom]).
  ///
  /// Only the device that rendered a file knows what it was made from, so
  /// these lists never travel: a received clip is media in its own right, and
  /// an edit of it is signed against its own file. The sender signs its edits
  /// before they leave (see [signForTransfer]).
  static const _editSourceKeys = {'derivedFrom', 'sourceDerivedFrom'};

  /// [project] with its media references passed through [replace], and the
  /// fields that do not travel removed.
  ///
  /// [dropMedia] sees each media reference a removed list of edit sources
  /// held, so an import can tell a file only such a list named from one
  /// nothing names.
  static Map<String, dynamic> _rewriteMedia(
    Map<String, dynamic> project,
    String? Function(
      String value, {
      required bool audio,
      required bool optional,
    })
    replace, {
    String? senderPubkey,
    void Function(String value)? dropMedia,
  }) =>
      rewriteJsonMaps(project, (map) {
            // Divine exports widget layers by ID or captures their pixels,
            // and its stickers are bundled assets. A file URL has no
            // draft-owned lifetime on another device, and a network URL would
            // have the recipient's device fetch from a host the sender chose.
            if (map['fileUrl'] != null || map['networkUrl'] != null) {
              throw const FormatException('Unsupported external layer');
            }
            final result = Map<String, dynamic>.from(map)
              ..remove('proofManifestJson')
              ..remove(proofManifestRefKey)
              ..remove(proofManifestsKey)
              ..remove('recordingSha256')
              ..remove('galleryBackup')
              // Only this device can say it checked a clip.
              ..remove('importChecked')
              ..remove('assetRecoveryAttempts')
              // Only the device that baked a key can say it signed the keyed
              // file as an edit.
              ..remove(detachedClipBakedChromaKeySignsAsEditKey);
            for (final key in _editSourceKeys) {
              final sources = result.remove(key);
              if (dropMedia == null || sources is! List) continue;
              for (final source in sources) {
                if (source is Map && source['path'] is String) {
                  dropMedia(source['path'] as String);
                }
              }
            }
            // A reply sticker loads its picture from a URL when the editor
            // shows it and again when the video renders. A sender could point
            // it at any host, so the copy keeps the sticker and shows its
            // initial instead.
            if (map[infoStickerLayerKindKey] == socialStickerLayerKind) {
              result.remove('replyImageUrl');
            }
            final clip = _isClipJson(map);
            if (clip) result['importedSource'] = true;
            if (senderPubkey != null) {
              // Folded into sourceCredits below, so a dropped credit cannot
              // come back through a clip's single-credit fields, and no other
              // map keeps a credit at all.
              _clipCreditKeys.forEach(result.remove);
              if (clip) {
                result['sourceCredits'] = _creditSender(
                  _clipCredits(map),
                  senderPubkey,
                );
              }
            }
            // Every audio map whose paths load rebased onto the documents
            // directory, so none reaches a file the package did not carry.
            final retained = <String?>[];
            for (final field in localMediaFieldsOf(map)) {
              final replaced = replace(
                field.value,
                audio: field.audio,
                optional: field.optional,
              );
              if (field.index == null) {
                result[field.key] = replaced;
              } else {
                retained.add(replaced);
              }
            }
            if (map['retainedSourcePaths'] is List) {
              result['retainedSourcePaths'] = retained;
            }
            return result;
          })!
          as Map<String, dynamic>;

  /// Whether [map] is a clip [DivineVideoClip.fromJson] can restore: a file
  /// or stop-motion stills, and when it was made under either name.
  static bool _isClipJson(Map<Object?, Object?> map) =>
      (map.containsKey('filePath') || map.containsKey('stopMotionFrames')) &&
      (map.containsKey('recordedAt') || map.containsKey('createdAt'));

  /// Every key a clip keeps its credits under: the list, and the single
  /// credit of a clip saved before the list existed.
  static const _clipCreditKeys = [
    'sourceCredits',
    'sourceAuthorPubkey',
    'sourceEventId',
    'sourceAddressableId',
    'sourceRelayHint',
  ];

  /// Every credit a clip map carries: its list, and the single credit of a
  /// clip saved before the list existed.
  static List<ClipSourceCredit> _clipCredits(Map<dynamic, dynamic> clip) {
    String? field(String key) {
      final value = clip[key];
      return value is String && value.isNotEmpty ? value : null;
    }

    final author = field('sourceAuthorPubkey');
    final addressable = field('sourceAddressableId');
    return [
      ...ClipSourceCredit.listFromJson(clip['sourceCredits']),
      if (author != null)
        ClipSourceCredit(
          authorPubkey: author,
          eventId: field('sourceEventId'),
          addressableId: addressable,
          relayUrl: field('sourceRelayHint'),
        )
      else if (addressable != null)
        ClipSourceCredit.fromAddressableId(
          addressableId: addressable,
          eventId: field('sourceEventId'),
          relayUrl: field('sourceRelayHint'),
        ),
    ];
  }

  /// Keeps the credits whose video coordinate names the credited account, and
  /// adds the sender.
  ///
  /// Credits become locked rows in the recipient's post form and `p`/`a` tags
  /// that notify the credited account, published under the recipient's name.
  /// Only a coordinate ties the account to the video without a lookup; a
  /// credit naming just an account or an event id is the sender's word alone,
  /// so it is dropped. The sender is credited for what they shared.
  static List<Map<String, dynamic>> _creditSender(
    Iterable<ClipSourceCredit> credits,
    String senderPubkey,
  ) {
    final kept = credits.where(_namesPublishedVideo).toList();
    // The first entry backs the original author's pubkey and source event.
    return [
      for (final credit in kept) credit.toJson(),
      if (!kept.any(
        (credit) => pubkeysEqual(credit.authorPubkey, senderPubkey),
      ))
        ClipSourceCredit(authorPubkey: senderPubkey).toJson(),
    ];
  }

  /// Whether [credit] names the published video a clip was reused from by a
  /// coordinate, which names that video's author, and credits that author.
  ///
  /// The coordinate must be a whole video address, `<kind>:<hex>:<d>`, since
  /// it is published as an `a` tag beside the author's `p` tag.
  static bool _namesPublishedVideo(ClipSourceCredit credit) {
    final address = credit.addressableId;
    final coordinate = address == null ? null : AId.fromString(address);
    return coordinate != null &&
        NIP71VideoKinds.isAddressableVideoKind(coordinate.kind) &&
        _hexPubkey.hasMatch(coordinate.pubkey) &&
        coordinate.dTag.isNotEmpty &&
        pubkeysEqual(coordinate.pubkey, credit.authorPubkey);
  }

  static final _hexPubkey = RegExp(r'^[0-9a-fA-F]{64}$');

  /// Whether [clip] reads as footage received from [senderPubkey], with only
  /// the credits an import keeps and no sources it was edited from.
  static bool _isImportedCopy(DivineVideoClip clip, String senderPubkey) =>
      clip.importedSource &&
      clip.derivedFrom == null &&
      clip.boomerang?.sourceDerivedFrom == null &&
      clip.stabilization?.sourceDerivedFrom == null &&
      clip.loopAlignment?.sourceDerivedFrom == null &&
      _creditsSanitized(clip.sourceCredits, senderPubkey);

  static bool _creditsSanitized(
    List<ClipSourceCredit> credits,
    String senderPubkey,
  ) => credits.every(
    (credit) =>
        _namesPublishedVideo(credit) ||
        credit == ClipSourceCredit(authorPubkey: senderPubkey),
  );

  /// A saved history shares identical metadata across undo steps. Restoring
  /// it makes a distinct copy per step, so the transfer limit must also cover
  /// those copies. The writer only references earlier entries with full meta.
  static void _validateHistory(
    Map<String, dynamic> project,
    int manifestBytes,
  ) {
    final history = project['editorStateHistory'];
    if (history == null) return;
    if (history is! Map || history['m'] == true) {
      throw const FormatException('Unsupported editor history');
    }
    final entries = history['history'];
    if (entries is! List) return;
    var expandedBytes = manifestBytes;
    final metaSizes = <int, int>{};
    for (var i = 0; i < entries.length; i++) {
      final entry = entries[i];
      if (entry is! Map || !entry.containsKey(historyMetaRefKey)) continue;
      final index = entry[historyMetaRefKey];
      if (index is! int || index < 0 || index >= i) {
        throw const FormatException('Invalid editor history reference');
      }
      final source = entries[index];
      if (source is! Map ||
          source['meta'] is! Map ||
          source.containsKey(historyMetaRefKey)) {
        throw const FormatException('Invalid editor history reference');
      }
      expandedBytes += metaSizes.putIfAbsent(
        index,
        () => utf8.encode(jsonEncode(source['meta'])).length,
      );
      if (expandedBytes > _maxManifestBytes) {
        throw DmVideoTooLargeException(expandedBytes);
      }
    }
  }

  static void _validateDepth(Object? root) {
    void visit(Object? value, int depth) {
      if (depth > 64) {
        throw const FormatException('Project nesting is too deep');
      }
      final children = switch (value) {
        Map() => value.values,
        List() => value,
        _ => const <Object?>[],
      };
      for (final child in children) {
        visit(child, depth + 1);
      }
    }

    visit(root, 0);
  }

  static Future<void> _deleteFiles(Iterable<File> files) async {
    for (final file in files) {
      try {
        if (file.existsSync()) await file.delete();
      } on FileSystemException {
        // Cleanup is best effort; preserve the original import/export error.
      }
    }
  }
}
