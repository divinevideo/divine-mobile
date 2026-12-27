import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:db_client/db_client.dart';
import 'package:dio/dio.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart' show SizedBox;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show
        AspectRatio,
        AudioEvent,
        ClipSourceCredit,
        DmFileMetadata,
        DmMessage,
        InspiredByInfo;
import 'package:openvine/models/c2pa_edit_source.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/models/video_editor/clip_chroma_key.dart';
import 'package:openvine/models/video_editor/detached_clip_layer.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/services/clip_provenance_verifier.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/draft_transfer_service.dart';
import 'package:openvine/utils/draft_audio_path_resolver.dart';
import 'package:openvine/utils/editor_state_history_compaction.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../mocks/mock_path_provider_platform.dart';

class _MockDio extends Mock implements Dio {}

/// A verifier that reports [statusOf] each file.
Map<String, dynamic> _greenScreenJson() =>
    const ClipChromaKey(key: ChromaKey.greenScreen()).toJson();

class _FakeVerifier extends Fake implements ClipProvenanceVerifier {
  _FakeVerifier(this.statusOf);

  final ClipProvenanceStatus Function(String path) statusOf;

  /// Whether each check asked for an unsettled signer to count as a check
  /// that could not run.
  final unsettledSignerIsUnavailableFlags = <bool>[];

  @override
  Future<ClipProvenanceResult> verify(
    String filePath, {
    bool unsettledSignerIsUnavailable = false,
  }) async {
    unsettledSignerIsUnavailableFlags.add(unsettledSignerIsUnavailable);
    return ClipProvenanceResult(statusOf(filePath));
  }
}

const _sender =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _recipient =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _url = 'https://media.example.test/ciphertext';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory directory;
  late Directory outbox;
  late AppDatabase database;
  late DraftStorageService senderStorage;
  late DraftStorageService recipientStorage;
  late DraftTransferService transfer;

  Map<String, dynamic> history(String text, AudioEvent sound) => {
    'version': '6.5.0',
    'position': 0,
    'references': {'caption': TextLayer(id: 'caption', text: text).toMap()},
    'history': [
      {
        'layers': [
          {'id': 'caption'},
        ],
        'meta': {
          'audio': [sound.toJson()],
        },
      },
    ],
  };

  String displayedText(DivineVideoDraft draft) {
    final restored = ImportStateHistory.fromMap(
      draft.editorStateHistory,
      configs: ImportEditorConfigs(
        widgetLoader: (id, {meta}) => const SizedBox(),
      ),
    );
    return restored.stateHistory[restored.editorPosition].layers
        .whereType<TextLayer>()
        .single
        .text;
  }

  setUpAll(() {
    registerFallbackValue(Options());
    registerFallbackValue(CancelToken());
    registerFallbackValue((int received, int total) {});
  });

  setUp(() async {
    final root = Directory.systemTemp.createTempSync('draft-transfer-');
    directory = Directory(p.join(root.path, 'documents'))..createSync();
    outbox = Directory(p.join(root.path, 'outbox'))..createSync();
    final previous = PathProviderPlatform.instance;
    PathProviderPlatform.instance = MockPathProviderPlatform()
      ..setApplicationDocumentsPath(directory.path)
      ..setTemporaryPath(outbox.path);
    database = AppDatabase.test(NativeDatabase.memory());
    DraftStorageService storage(String owner) => DraftStorageService(
      draftsDao: database.draftsDao,
      clipsDao: database.clipsDao,
      ownerPubkey: owner,
    );
    senderStorage = storage(_sender);
    recipientStorage = storage(_recipient);
    // Every file passes unless a test says otherwise.
    transfer = DraftTransferService(
      documentsPath: directory.path,
      verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
    );
    addTearDown(() async {
      await database.close();
      PathProviderPlatform.instance = previous;
      await root.delete(recursive: true);
    });
  });

  File document(String name, List<int> bytes) {
    final file = File(p.join(directory.path, name));
    file.parent.createSync(recursive: true);
    return file..writeAsBytesSync(bytes);
  }

  DivineVideoClip editedClip(
    String id,
    File file, {
    List<C2paEditSource>? derivedFrom,
    bool importedSource = false,
  }) => DivineVideoClip(
    id: id,
    video: EditorVideo.file(file.path),
    duration: const Duration(seconds: 2),
    recordedAt: DateTime.utc(2026),
    targetAspectRatio: AspectRatio.vertical,
    originalAspectRatio: 9 / 16,
    derivedFrom: derivedFrom,
    importedSource: importedSource,
  );

  DivineVideoDraft makeDraft() {
    final clip = document('camera.mp4', [1, 2, 3]);
    final still = document('frame.jpg', [4, 5]);
    final audio = document(p.join(voiceOverRecordingsDirName, 'voice.m4a'), [
      6,
      7,
    ]);
    final sound = AudioEvent.fromLocalImport(
      id: 'local_import_voice',
      filePath: audio.path,
      createdAt: 1,
      title: 'Voice-over',
      mimeType: 'audio/mp4',
      duration: 4,
    );
    return DivineVideoDraft.create(
      id: 'sender-draft',
      clips: [
        DivineVideoClip(
          id: 'camera',
          video: EditorVideo.file(clip.path),
          duration: const Duration(seconds: 6),
          recordedAt: DateTime.utc(2026),
          targetAspectRatio: AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          trimStart: const Duration(seconds: 1),
          trimEnd: const Duration(seconds: 4),
          volume: 0.4,
          recordingSha256: 'a' * 64,
        ),
        DivineVideoClip(
          id: 'stop-motion',
          duration: const Duration(seconds: 1),
          recordedAt: DateTime.utc(2026),
          targetAspectRatio: AspectRatio.vertical,
          originalAspectRatio: 9 / 16,
          stopMotionFrames: [
            StopMotionClipFrame(
              path: still.path,
              duration: const Duration(seconds: 1),
            ),
          ],
        ),
      ],
      title: 'Work in progress',
      description: 'First cut',
      hashtags: {'editing'},
      selectedApproach: 'camera',
      editorStateHistory: history('Original caption', sound),
      editorEditingParameters: {
        'meta': {
          'audio': [sound.toJson()],
        },
      },
      selectedSound: sound,
      collaboratorPubkeys: {_recipient},
      scheduledAt: DateTime.utc(2026, 12),
    );
  }

  Future<Uint8List> encryptedDownload(File project) async {
    final encryption = DmVideoEncryption();
    final encrypted = await encryption.encryptFile(project);
    final bytes = await encrypted.ciphertextFile.readAsBytes();
    final dio = _MockDio();
    when(() => dio.options).thenReturn(BaseOptions());
    when(
      () => dio.get<List<int>>(
        _url,
        options: any(named: 'options'),
        cancelToken: any(named: 'cancelToken'),
        onReceiveProgress: any(named: 'onReceiveProgress'),
      ),
    ).thenAnswer(
      (_) async => Response<List<int>>(
        requestOptions: RequestOptions(path: _url),
        statusCode: 200,
        data: bytes,
      ),
    );
    return DmVideoDecryptor(dio: dio).decrypt(
      DmMessage(
        id: '1' * 64,
        conversationId: 'feedback-chat',
        senderPubkey: _sender,
        content: _url,
        createdAt: 1,
        giftWrapId: '2' * 64,
        messageKind: 15,
        fileMetadata: DmFileMetadata(
          fileType: DmFileMetadata.editableDraftMimeType,
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: encrypted.key,
          decryptionNonce: encrypted.nonce,
          fileHash: encrypted.ciphertextHash,
          fileSize: encrypted.ciphertextSize,
        ),
      ),
      editableDraft: true,
    );
  }

  group(DraftTransferService, () {
    group('device-only recordings', () {
      test('refuses export even if the caller bypasses the picker', () async {
        final draft = makeDraft().copyWith(
          publishStatus: PublishStatus.localOnly,
        );
        await expectLater(
          transfer.exportDraft(draft, temporaryDirectory: outbox),
          throwsFormatException,
        );
        expect(outbox.listSync(), isEmpty);
      });
    });

    group('importDraft', () {
      test(
        'restores repeated undo steps with their own editable metadata',
        () async {
          final original = makeDraft();
          final editorHistory = history(
            'Draft caption',
            original.selectedSound!,
          );
          final step = (editorHistory['history'] as List).single;
          editorHistory['history'] = [step, step, step];
          editorHistory['position'] = 2;
          final project = await transfer.exportDraft(
            original.copyWith(editorStateHistory: editorHistory),
            temporaryDirectory: outbox,
          );
          final imported = await transfer.importDraft(
            messageId: 'undo-history',
            senderPubkey: _sender,
            storage: recipientStorage,
            download: project.readAsBytes,
            stillWanted: () => true,
          );
          final steps = imported.editorStateHistory['history'] as List;
          expect(steps, hasLength(3));
          final firstMeta = (steps.first as Map)['meta'] as Map;
          final secondMeta = (steps[1] as Map)['meta'] as Map;
          expect(secondMeta, equals(firstMeta));
          expect(secondMeta, isNot(same(firstMeta)));
          expect(displayedText(imported), 'Draft caption');
        },
      );

      test('preserves caption mentions and the original clip credit', () async {
        const artist =
            'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
        const credit = ClipSourceCredit(
          authorPubkey: artist,
          addressableId: '34236:$artist:original',
        );
        const inspiration = InspiredByInfo(
          addressableId: '34236:$artist:inspiration',
        );
        const mention = CaptionMention(display: 'Artist', pubkey: artist);
        final draft = makeDraft();
        final credited = draft.copyWith(
          description: 'Edited with @Artist',
          allowVideoReuse: false,
          captionMentions: [mention],
          inspiredByVideo: inspiration,
          clips: [
            draft.clips.first.copyWith(sourceCredits: [credit]),
          ],
        );
        final package = await transfer.exportDraft(
          credited,
          temporaryDirectory: outbox,
        );
        final imported = await transfer.importDraft(
          messageId: 'credit-message',
          senderPubkey: _sender,
          storage: recipientStorage,
          download: package.readAsBytes,
          stillWanted: () => true,
        );
        expect(imported.clips.single.sourceAuthorPubkey, artist);
        expect(imported.clips.single.sourceAddressableId, credit.addressableId);
        expect(
          imported.clipSourceCredits.map((item) => item.authorPubkey),
          contains(_sender),
        );
        expect(imported.allowVideoReuse, isFalse);
        expect(imported.captionMentions, [mention]);
        expect(imported.inspiredByVideo, inspiration);
      });

      test('drops a credit whose coordinate is not a whole video address', () async {
        const artist =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
        // Each names the credited account, but none is a video an `a` tag
        // can point at: no d tag, a non-video kind, or no kind at all.
        const noDTag = ClipSourceCredit(
          authorPubkey: artist,
          addressableId: '34236:$artist:',
        );
        const notAVideo = ClipSourceCredit(
          authorPubkey: artist,
          addressableId: '30023:$artist:article',
        );
        const noKind = ClipSourceCredit(
          authorPubkey: artist,
          addressableId: ':$artist:video',
        );
        final draft = makeDraft();
        final credited = draft.copyWith(
          clips: [
            draft.clips.first.copyWith(
              sourceCredits: const [noDTag, notAVideo, noKind],
            ),
          ],
        );
        final package = await transfer.exportDraft(
          credited,
          temporaryDirectory: outbox,
        );

        final imported = await transfer.importDraft(
          messageId: 'malformed-coordinate-message',
          senderPubkey: _sender,
          storage: recipientStorage,
          download: package.readAsBytes,
          stillWanted: () => true,
        );

        expect(imported.clips.single.sourceCredits, const [
          ClipSourceCredit(authorPubkey: _sender),
        ]);
      });

      test('keeps only credits whose coordinate names the author', () async {
        const artist =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
        const other =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
        const stranger =
            '2222222222222222222222222222222222222222222222222222222222222222';
        const video = ClipSourceCredit(
          authorPubkey: artist,
          addressableId: '34236:$artist:original',
        );
        const legacyVideo = ClipSourceCredit(
          authorPubkey: other,
          eventId: 'ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff',
        );
        // An account with no video, an event id nothing ties to that
        // account, and a real video under someone else's pubkey: none is a
        // fact the recipient can stand behind without a lookup.
        const accountOnly = ClipSourceCredit(authorPubkey: stranger);
        const wrongAuthor = ClipSourceCredit(
          authorPubkey: stranger,
          addressableId: '34236:$artist:other-video',
        );
        final draft = makeDraft();
        final credited = draft.copyWith(
          clipSourceCredits: const [
            video,
            legacyVideo,
            accountOnly,
            wrongAuthor,
          ],
          clips: [
            draft.clips.first.copyWith(
              sourceCredits: const [
                video,
                legacyVideo,
                accountOnly,
                wrongAuthor,
              ],
            ),
          ],
        );
        final package = await transfer.exportDraft(
          credited,
          temporaryDirectory: outbox,
        );

        final imported = await transfer.importDraft(
          messageId: 'forged-credit-message',
          senderPubkey: _sender,
          storage: recipientStorage,
          download: package.readAsBytes,
          stillWanted: () => true,
        );

        final clip = imported.clips.single;
        expect(clip.sourceCredits, const [
          video,
          ClipSourceCredit(authorPubkey: _sender),
        ]);
        expect(clip.sourceAuthorPubkey, artist);
        expect(imported.clipSourceCredits, const [
          video,
          ClipSourceCredit(authorPubkey: _sender),
        ]);
      });

      test(
        'encrypted project round trips, opens in the editor, edits and returns',
        () async {
          // The sender's series is theirs; the copy must not post into it.
          final original = makeDraft().copyWith(
            seriesSelection: const ExistingVideoSeries(
              '30005:$_sender:their-series',
            ),
            skipUpdateLastModified: true,
          );
          expect(displayedText(original), 'Original caption');
          await senderStorage.saveDraft(original);
          final project = await transfer.exportDraft(
            original,
            temporaryDirectory: outbox,
          );
          final imported = await transfer.importDraft(
            messageId: '1' * 64,
            senderPubkey: _sender,
            storage: recipientStorage,
            download: () => encryptedDownload(project),
            stillWanted: () => true,
          );

          expect(imported.id, isNot(original.id));
          expect(await senderStorage.getDraftById(imported.id), isNull);
          final opened = (await recipientStorage.getDraftById(imported.id))!;
          expect(opened.canPost, isTrue);
          expect(opened.publishStatus, PublishStatus.draft);
          expect(opened.collaboratorPubkeys, isEmpty);
          expect(opened.scheduledAt, isNull);
          expect(opened.seriesSelection, isNull);
          expect(opened.clips.first.recordingSha256, isNull);
          expect(opened.clips.first.sourceCredits.first.authorPubkey, _sender);
          expect(opened.clips.first.trimStart, const Duration(seconds: 1));
          expect(opened.clips.first.volume, 0.4);
          final copiedVideo = File(opened.clips.first.requireVideo.file!.path);
          expect(
            copiedVideo.path,
            isNot(original.clips.first.requireVideo.file!.path),
          );
          expect(copiedVideo.readAsBytesSync(), [1, 2, 3]);
          expect(
            File(opened.clips.last.stopMotionFrames!.single.path)
                .readAsBytesSync(),
            [4, 5],
          );
          expect(displayedText(opened), 'Original caption');
          final copiedAudio = opened.selectedSound!;
          expect(
            copiedAudio.localFilePath,
            isNot(original.selectedSound!.localFilePath),
          );
          expect(File(copiedAudio.localFilePath!).readAsBytesSync(), [6, 7]);

          final editedAudio = copiedAudio.copyWith(volume: 0.2);
          final edited = opened.copyWith(
            clips: [
              opened.clips.first.copyWith(
                trimStart: const Duration(seconds: 2),
              ),
              opened.clips.last,
            ],
            editorStateHistory: history('Recipient caption', editedAudio),
            selectedSound: editedAudio,
          );
          await recipientStorage.saveDraft(edited);
          final reopened = await transfer.importDraft(
            messageId: '1' * 64,
            senderPubkey: _sender,
            storage: recipientStorage,
            download: () async => throw StateError('Already imported'),
            stillWanted: () => true,
          );
          expect(displayedText(reopened), 'Recipient caption');

          final revision = await transfer.exportDraft(
            reopened,
            temporaryDirectory: outbox,
          );
          final returned = await transfer.importDraft(
            messageId: '2' * 64,
            senderPubkey: _recipient,
            storage: senderStorage,
            download: () => encryptedDownload(revision),
            stillWanted: () => true,
          );
          expect(displayedText(returned), 'Recipient caption');
          expect(returned.clips.first.trimStart, const Duration(seconds: 2));
          expect(returned.selectedSound!.volume, 0.2);
          expect(
            displayedText((await senderStorage.getDraftById(original.id))!),
            'Original caption',
          );
        },
      );

      test(
        'rejects project media that names a local file instead of an index',
        () async {
          final draft = makeDraft();
          final package = await transfer.exportDraft(
            draft,
            temporaryDirectory: outbox,
          );
          final bytes = package.readAsBytesSync();
          final header = ByteData.sublistView(bytes, 0, 8);
          final end = 8 + header.getUint32(4);
          final manifest =
              jsonDecode(utf8.decode(bytes.sublist(8, end))) as Map;
          final timeline = (manifest['project'] as Map)['clips'] as List;
          (timeline.first as Map)['filePath'] = '../private.mp4';
          final json = utf8.encode(jsonEncode(manifest));
          final badHeader = ByteData(8)
            ..setUint32(0, header.getUint32(0))
            ..setUint32(4, json.length);
          final modified = Uint8List.fromList([
            ...badHeader.buffer.asUint8List(),
            ...json,
            ...bytes.sublist(end),
          ]);
          final before = directory.listSync().length;

          await expectLater(
            transfer.importDraft(
              messageId: '3' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => modified,
              stillWanted: () => true,
            ),
            throwsFormatException,
          );
          expect(await recipientStorage.getDraftCount(), 0);
          expect(directory.listSync().length, before);
        },
      );

      Future<({Map<String, dynamic> manifest, Uint8List media})>
      exported() async {
        final package = await transfer.exportDraft(
          makeDraft(),
          temporaryDirectory: outbox,
        );
        final bytes = package.readAsBytesSync();
        final end = 8 + ByteData.sublistView(bytes, 0, 8).getUint32(4);
        return (
          manifest: jsonDecode(
            utf8.decode(bytes.sublist(8, end)),
          ) as Map<String, dynamic>,
          media: Uint8List.fromList(bytes.sublist(end)),
        );
      }

      Uint8List pack(
        Map<String, dynamic> manifest,
        List<int> media, {
        int? manifestSize,
      }) {
        final json = utf8.encode(jsonEncode(manifest));
        final header = ByteData(8)
          ..setUint32(0, 0x44564431)
          ..setUint32(4, manifestSize ?? json.length);
        return Uint8List.fromList([
          ...header.buffer.asUint8List(),
          ...json,
          ...media,
        ]);
      }

      Map<String, dynamic> firstClip(Map<String, dynamic> manifest) =>
          ((manifest['project'] as Map)['clips'] as List).first
              as Map<String, dynamic>;

      group('rejects a tampered package', () {
        Future<void> expectRejected(Uint8List bundle) async {
          final before = directory.listSync(recursive: true).length;
          await expectLater(
            transfer.importDraft(
              messageId: '4' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => bundle,
              stillWanted: () => true,
            ),
            throwsFormatException,
          );
          expect(await recipientStorage.getDraftCount(), 0);
          expect(directory.listSync(recursive: true).length, before);
        }

        test('a media extension that is not on the allowlist', () async {
          final (:manifest, :media) = await exported();
          ((manifest['files'] as List).first as Map)['extension'] =
              '/../../escaped.mp4';
          await expectRejected(pack(manifest, media));
        });

        test('a media reference past the last file', () async {
          final (:manifest, :media) = await exported();
          firstClip(manifest)['filePath'] = '@99';
          await expectRejected(pack(manifest, media));
        });

        test('bytes after the last listed file', () async {
          final (:manifest, :media) = await exported();
          await expectRejected(pack(manifest, [...media, 0]));
        });

        test('a listed file that nothing references', () async {
          final (:manifest, :media) = await exported();
          (manifest['files'] as List).add({'extension': '.mp4', 'size': 1});
          await expectRejected(pack(manifest, [...media, 0]));
        });

        test('a layer that points at a file URL', () async {
          final (:manifest, :media) = await exported();
          firstClip(manifest)['layer'] = {'fileUrl': 'file:///etc/hosts'};
          await expectRejected(pack(manifest, media));
        });

        test('a sticker that loads from the network', () async {
          final (:manifest, :media) = await exported();
          firstClip(manifest)['layer'] = {
            'meta': {'networkUrl': 'https://tracker.example/p.png'},
          };
          await expectRejected(pack(manifest, media));
        });

        test('a manifest size larger than the package', () async {
          final (:manifest, :media) = await exported();
          // Under the 8 MiB manifest cap, so only the package-length bound
          // can catch it.
          final json = utf8.encode(jsonEncode(manifest));
          await expectRejected(
            pack(manifest, media, manifestSize: json.length + media.length + 1),
          );
        });

        test('a project nested deeper than the limit', () async {
          final (:manifest, :media) = await exported();
          Object nested = 'leaf';
          for (var i = 0; i < 80; i++) {
            nested = {'n': nested};
          }
          firstClip(manifest)['extra'] = nested;
          await expectRejected(pack(manifest, media));
        });

        test('an editor history entry that refers forward', () async {
          final (:manifest, :media) = await exported();
          (manifest['project'] as Map)['editorStateHistory'] = {
            'history': [
              {'meta': <String, dynamic>{}},
              {historyMetaRefKey: 5},
            ],
          };
          await expectRejected(pack(manifest, media));
        });

        test('one media index used as both video and audio', () async {
          final (:manifest, :media) = await exported();
          ((manifest['project'] as Map)['selectedSound'] as Map)['url'] = '@0';
          await expectRejected(pack(manifest, media));
        });

        test('a local track that names a web address', () async {
          final (:manifest, :media) = await exported();
          // Loads rebased onto the recipient's own voice-over folder.
          ((manifest['project'] as Map)['selectedSound'] as Map)['url'] =
              'https://cdn.example/voice_over_recordings/take.m4a';
          await expectRejected(pack(manifest, media));
        });

        test('a processed copy behind a web scheme with no host', () async {
          final (:manifest, :media) = await exported();
          ((manifest['project'] as Map)['selectedSound'] as Map)
            ..['id'] = 'c' * 64
            ..['originalUrl'] = 'https://cdn.example/sound.m4a'
            ..['url'] = 'http:/voice_over_recordings/take.m4a';
          await expectRejected(pack(manifest, media));
        });

        test('two clips that share an id', () async {
          final (:manifest, :media) = await exported();
          final clips = (manifest['project'] as Map)['clips'] as List;
          (clips[1] as Map)['id'] = (clips[0] as Map)['id'];
          // This check runs after the media is written, so it also proves the
          // written files are removed. It can leave an empty audio folder.
          List<String> files() => directory
              .listSync(recursive: true)
              .whereType<File>()
              .map((f) => f.path)
              .toList();
          final before = files();
          await expectLater(
            transfer.importDraft(
              messageId: '4' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => pack(manifest, media),
              stillWanted: () => true,
            ),
            throwsFormatException,
          );
          expect(await recipientStorage.getDraftCount(), 0);
          expect(files(), unorderedEquals(before));
        });
      });

      group('keeps no record of what a video was edited from', () {
        // Every file passes, so only the edit-source rules are in play.
        setUp(() {
          transfer = DraftTransferService(
            documentsPath: directory.path,
            verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
          );
        });

        /// [manifest] and [media] with one more video, the one an edit
        /// claims to come from, and that video's media reference.
        ({Map<String, dynamic> manifest, Uint8List media, String reference})
        withClaimedSource(Map<String, dynamic> manifest, Uint8List media) {
          final files = manifest['files'] as List;
          files.add({'extension': '.mp4', 'size': 3});
          return (
            manifest: manifest,
            media: Uint8List.fromList([...media, 9, 9, 9]),
            reference: '@${files.length - 1}',
          );
        }

        Future<DivineVideoDraft> importPacked(Uint8List bundle) =>
            transfer.importDraft(
              messageId: '5' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => bundle,
              stillWanted: () => true,
            );

        bool restoredClaimedSource() => directory
            .listSync(recursive: true)
            .whereType<File>()
            .any((file) => listEquals(file.readAsBytesSync(), [9, 9, 9]));

        test('signs an edit of a clip against its own file', () async {
          final base = await exported();
          final (:manifest, :media, :reference) = withClaimedSource(
            base.manifest,
            base.media,
          );
          firstClip(manifest)['derivedFrom'] = [
            {'path': reference},
          ];

          final clip = (await importPacked(pack(manifest, media))).clips.first;

          expect(clip.derivedFrom, isNull);
          expect(clip.signingSources, [
            C2paEditSource(path: clip.requireVideo.file!.path),
          ]);
          expect(restoredClaimedSource(), isFalse);
        });

        test('drops a claim that a clip was drawn from nothing', () async {
          final (:manifest, :media) = await exported();
          firstClip(manifest)['derivedFrom'] = <Object>[];

          final clip = (await importPacked(pack(manifest, media))).clips.first;

          expect(clip.derivedFrom, isNull);
          expect(clip.signingSources, isNotEmpty);
        });

        test('drops the sources an undo record would restore', () async {
          final base = await exported();
          final (:manifest, :media, :reference) = withClaimedSource(
            base.manifest,
            base.media,
          );
          final clipJson = firstClip(manifest);
          clipJson['boomerang'] = {
            'boomerangSourcePath': clipJson['filePath'],
            'sourceDurationUs': 6000000,
            'sourceDerivedFrom': [
              {'path': reference},
            ],
          };

          final clip = (await importPacked(pack(manifest, media))).clips.first;

          expect(clip.boomerang, isNotNull);
          expect(clip.boomerang!.sourceDerivedFrom, isNull);
          expect(restoredClaimedSource(), isFalse);
        });

        test('drops the sources a still claims', () async {
          // Signing late trusts the sources of a still in a clip someone
          // sent, because none arrive with it.
          final base = await exported();
          final (:manifest, :media, :reference) = withClaimedSource(
            base.manifest,
            base.media,
          );
          final stillsJson =
              ((manifest['project'] as Map)['clips'] as List)[1]
                  as Map<String, dynamic>;
          ((stillsJson['stopMotionFrames'] as List).single
              as Map<String, dynamic>)['derivedFrom'] = [
            {'path': reference},
          ];

          final draft = await importPacked(pack(manifest, media));

          final still = draft.clips[1].stopMotionFrames!.single;
          expect(still.derivedFrom, isNull);
          expect(restoredClaimedSource(), isFalse);
        });

        test('still rejects a source reference past the last file', () async {
          final (:manifest, :media) = await exported();
          firstClip(manifest)['derivedFrom'] = [
            {'path': '@99'},
          ];

          await expectLater(
            importPacked(pack(manifest, media)),
            throwsFormatException,
          );
          expect(await recipientStorage.getDraftCount(), 0);
        });
      });

      group('keeps a file the editor could swap in only with its own '
          'credentials', () {
        const swapBytes = [8, 8, 8];

        /// A bundle whose first clip can swap in one more video under
        /// [field], by default the other direction of a reversed clip.
        Future<Uint8List> withSwapFile({
          String field = 'forwardVideoPath',
          bool keyed = false,
        }) async {
          final (:manifest, :media) = await exported();
          final files = manifest['files'] as List;
          files.add({'extension': '.mp4', 'size': swapBytes.length});
          firstClip(manifest)[field] = '@${files.length - 1}';
          if (keyed) firstClip(manifest)['chromaKey'] = _greenScreenJson();
          return pack(manifest, [...media, ...swapBytes]);
        }

        Future<DivineVideoClip> importWith(
          Uint8List bundle, {
          ClipProvenanceVerifier? verifier,
        }) async {
          final draft =
              await DraftTransferService(
                documentsPath: directory.path,
                verifier: verifier,
              ).importDraft(
                messageId: '6' * 64,
                senderPubkey: _sender,
                storage: recipientStorage,
                download: () async => bundle,
                stillWanted: () => true,
              );
          return draft.clips.first;
        }

        bool restoredSwapFile() => directory
            .listSync(recursive: true)
            .whereType<File>()
            .any((file) => listEquals(file.readAsBytesSync(), swapBytes));

        test('keeps one that carries valid credentials', () async {
          final clip = await importWith(
            await withSwapFile(),
            verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
          );

          expect(clip.forwardVideoPath, isNotNull);
          expect(
            File(clip.forwardVideoPath!).readAsBytesSync(),
            swapBytes,
          );
        });

        test('drops one without them and deletes its file', () async {
          final clip = await importWith(
            await withSwapFile(),
            verifier: _FakeVerifier(
              (path) => listEquals(File(path).readAsBytesSync(), swapBytes)
                  ? ClipProvenanceStatus.noCredentials
                  : ClipProvenanceStatus.verified,
            ),
          );

          expect(clip.forwardVideoPath, isNull);
          expect(clip.hasResolvableVideoFile, isTrue);
          expect(restoredSwapFile(), isFalse);
          expect(await recipientStorage.getDraftCount(), 1);
        });

        test('fails, so it can be retried, when a check cannot run', () async {
          final verifier = _FakeVerifier(
            (path) => listEquals(File(path).readAsBytesSync(), swapBytes)
                ? ClipProvenanceStatus.unavailable
                : ClipProvenanceStatus.verified,
          );

          await expectLater(
            importWith(await withSwapFile(), verifier: verifier),
            throwsStateError,
          );

          expect(await recipientStorage.getDraftCount(), 0);
          expect(restoredSwapFile(), isFalse);
          // A signer the cached trust anchors do not know yet is retried too.
          expect(verifier.unsettledSignerIsUnavailableFlags, isNotEmpty);
          expect(
            verifier.unsettledSignerIsUnavailableFlags,
            everyElement(isTrue),
          );
        });

        test('imports nothing where this platform cannot check', () async {
          await expectLater(
            importWith(await withSwapFile()),
            throwsFormatException,
          );

          expect(await recipientStorage.getDraftCount(), 0);
          expect(restoredSwapFile(), isFalse);
        });

        test('deletes the poster only a dropped record named', () async {
          const posterBytes = [7, 7, 7];
          final (:manifest, :media) = await exported();
          final files = manifest['files'] as List
            ..add({'extension': '.mp4', 'size': swapBytes.length})
            ..add({'extension': '.jpg', 'size': posterBytes.length});
          final clipJson = firstClip(manifest);
          clipJson['bakedChromaKey'] = {
            'video': '@${files.length - 2}',
            'source': clipJson['filePath'],
            'chromaKey': <String, dynamic>{},
            'thumbnail': '@${files.length - 1}',
          };

          await importWith(
            pack(manifest, [...media, ...swapBytes, ...posterBytes]),
            verifier: _FakeVerifier(
              (path) => listEquals(File(path).readAsBytesSync(), swapBytes)
                  ? ClipProvenanceStatus.noCredentials
                  : ClipProvenanceStatus.verified,
            ),
          );

          final left = directory
              .listSync(recursive: true)
              .whereType<File>()
              .map((file) => file.readAsBytesSync());
          expect(left.any((bytes) => listEquals(bytes, swapBytes)), isFalse);
          expect(left.any((bytes) => listEquals(bytes, posterBytes)), isFalse);
        });

        test('forgets that the sender signed a baked key as an edit', () async {
          final (:manifest, :media) = await exported();
          final clipJson = firstClip(manifest);
          (manifest['project'] as Map)['editorStateHistory'] = {
            'history': [
              {
                'meta': {
                  detachedClipLayerBakedChromaKeyKey: {
                    'video': clipJson['filePath'],
                    'source': clipJson['filePath'],
                    'chromaKey': <String, dynamic>{},
                    detachedClipBakedChromaKeySignsAsEditKey: true,
                  },
                },
              },
            ],
          };

          final draft =
              await DraftTransferService(
                documentsPath: directory.path,
                verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
              ).importDraft(
                messageId: '6' * 64,
                senderPubkey: _sender,
                storage: recipientStorage,
                download: () async => pack(manifest, media),
                stillWanted: () => true,
              );

          final step = (draft.editorStateHistory['history'] as List).single;
          final record =
              ((step as Map)['meta'] as Map)[detachedClipLayerBakedChromaKeyKey]
                  as Map;
          expect(record['video'], isNotNull);
          expect(
            record.containsKey(detachedClipBakedChromaKeySignsAsEditKey),
            isFalse,
          );
        });

        test('stops checking once the import is cancelled', () async {
          final (:manifest, :media) = await exported();
          final files = manifest['files'] as List
            ..add({'extension': '.mp4', 'size': swapBytes.length});
          final clipJson = firstClip(manifest);
          clipJson['forwardVideoPath'] = '@${files.length - 1}';
          clipJson['reversedVideoPath'] = clipJson['filePath'];
          var wanted = true;
          var checks = 0;

          await expectLater(
            DraftTransferService(
              documentsPath: directory.path,
              verifier: _FakeVerifier((_) {
                checks++;
                wanted = false;
                return ClipProvenanceStatus.verified;
              }),
            ).importDraft(
              messageId: '6' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => pack(manifest, [...media, ...swapBytes]),
              stillWanted: () => wanted,
            ),
            throwsStateError,
          );
          expect(checks, 1);
          expect(await recipientStorage.getDraftCount(), 0);
          expect(restoredSwapFile(), isFalse);
        });

        group('keeps the footage a key was applied to', () {
          test('when the keyed video carries credentials too', () async {
            final clip = await importWith(
              await withSwapFile(field: 'chromaKeySourcePath', keyed: true),
              verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
            );

            expect(clip.chromaKeySourcePath, isNotNull);
            expect(
              File(clip.chromaKeySourcePath!).readAsBytesSync(),
              swapBytes,
            );
          });

          test('only when the keyed video carries credentials too', () async {
            final clip = await importWith(
              await withSwapFile(field: 'chromaKeySourcePath', keyed: true),
              verifier: _FakeVerifier(
                (path) => listEquals(File(path).readAsBytesSync(), [1, 2, 3])
                    ? ClipProvenanceStatus.noCredentials
                    : ClipProvenanceStatus.verified,
              ),
            );

            // The keyed clip goes with its video, and its footage with it.
            expect(clip.id, 'stop-motion');
            expect(restoredSwapFile(), isFalse);
          });

          test('only on a clip that carries the key', () async {
            final clip = await importWith(
              await withSwapFile(field: 'chromaKeySourcePath'),
              verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
            );

            expect(clip.chromaKeySourcePath, isNull);
            expect(restoredSwapFile(), isFalse);
          });

          test('only beside a key that loads', () async {
            final (:manifest, :media) = await exported();
            final files = manifest['files'] as List
              ..add({'extension': '.mp4', 'size': swapBytes.length});
            firstClip(manifest)
              ..['chromaKeySourcePath'] = '@${files.length - 1}'
              ..['chromaKey'] = {..._greenScreenJson(), 'backgroundImage': 7};

            final clip = await importWith(
              pack(manifest, [...media, ...swapBytes]),
              verifier: _FakeVerifier((_) => ClipProvenanceStatus.verified),
            );

            expect(clip.chromaKey, isNull);
            expect(clip.chromaKeySourcePath, isNull);
            expect(restoredSwapFile(), isFalse);
          });

          test('for another clip that shares it', () async {
            const otherBytes = [6, 6, 6];
            final (:manifest, :media) = await exported();
            final files = manifest['files'] as List
              ..add({'extension': '.mp4', 'size': swapBytes.length})
              ..add({'extension': '.mp4', 'size': otherBytes.length});
            final first = firstClip(manifest)
              ..['chromaKeySourcePath'] = '@${files.length - 2}'
              ..['chromaKey'] = _greenScreenJson();
            // A second keyed clip of the same footage, playing a keyed video
            // that carries no credentials.
            ((manifest['project'] as Map)['clips'] as List).add({
              ...first,
              'id': 'camera-again',
              'filePath': '@${files.length - 1}',
            });

            final draft =
                await DraftTransferService(
                  documentsPath: directory.path,
                  verifier: _FakeVerifier(
                    (path) =>
                        listEquals(File(path).readAsBytesSync(), otherBytes)
                        ? ClipProvenanceStatus.noCredentials
                        : ClipProvenanceStatus.verified,
                  ),
                ).importDraft(
                  messageId: '6' * 64,
                  senderPubkey: _sender,
                  storage: recipientStorage,
                  download: () async =>
                      pack(manifest, [...media, ...swapBytes, ...otherBytes]),
                  stillWanted: () => true,
                );

            // The clip whose keyed video carries none goes; the other keeps
            // the footage they share.
            final kept = draft.clips.first;
            expect(draft.clips.map((clip) => clip.id), [
              'camera',
              'stop-motion',
            ]);
            expect(kept.chromaKeySourcePath, isNotNull);
            expect(
              File(kept.chromaKeySourcePath!).readAsBytesSync(),
              swapBytes,
            );
          });
        });
      });

      group('keeps only media that carries valid credentials', () {
        const cameraBytes = [1, 2, 3];
        const stillBytes = [4, 5];
        const extraBytes = [8, 8, 8];

        /// A verifier that rejects the files holding [refused].
        ClipProvenanceVerifier rejecting(List<int> refused) => _FakeVerifier(
          (path) => listEquals(File(path).readAsBytesSync(), refused)
              ? ClipProvenanceStatus.noCredentials
              : ClipProvenanceStatus.verified,
        );

        Future<DivineVideoDraft> importWith(
          Uint8List bundle,
          ClipProvenanceVerifier verifier,
        ) =>
            DraftTransferService(
              documentsPath: directory.path,
              verifier: verifier,
            ).importDraft(
              messageId: '7' * 64,
              senderPubkey: _sender,
              storage: recipientStorage,
              download: () async => bundle,
              stillWanted: () => true,
            );

        bool restored(List<int> bytes) => directory
            .listSync(recursive: true)
            .whereType<File>()
            .where((file) => p.basename(file.path).startsWith('shared_'))
            .any((file) => listEquals(file.readAsBytesSync(), bytes));

        /// [manifest] and [media] with one more file of [bytes], and that
        /// file's media reference.
        ({Map<String, dynamic> manifest, Uint8List media, String reference})
        withFile(
          Map<String, dynamic> manifest,
          Uint8List media,
          List<int> bytes, {
          String extension = '.mp4',
        }) {
          final files = manifest['files'] as List
            ..add({'extension': extension, 'size': bytes.length});
          return (
            manifest: manifest,
            media: Uint8List.fromList([...media, ...bytes]),
            reference: '@${files.length - 1}',
          );
        }

        test('drops a clip whose video carries none, and its file', () async {
          final (:manifest, :media) = await exported();

          final draft = await importWith(
            pack(manifest, media),
            rejecting(cameraBytes),
          );

          expect(draft.clips.map((clip) => clip.id), ['stop-motion']);
          expect(restored(cameraBytes), isFalse);
        });

        test('drops a clip whose stills carry none', () async {
          final (:manifest, :media) = await exported();

          final draft = await importWith(
            pack(manifest, media),
            rejecting(stillBytes),
          );

          expect(draft.clips.map((clip) => clip.id), ['camera']);
          expect(restored(stillBytes), isFalse);
        });

        test('refuses a draft none of whose clips carries any', () async {
          final (:manifest, :media) = await exported();

          await expectLater(
            importWith(
              pack(manifest, media),
              _FakeVerifier((_) => ClipProvenanceStatus.noCredentials),
            ),
            throwsFormatException,
          );

          expect(await recipientStorage.getDraftCount(), 0);
          expect(restored(cameraBytes), isFalse);
          expect(restored(stillBytes), isFalse);
        });

        test('drops posters without checking them', () async {
          final base = await exported();
          final (:manifest, :media, :reference) = withFile(
            base.manifest,
            base.media,
            extraBytes,
            extension: '.jpg',
          );
          firstClip(manifest)['thumbnailPath'] = reference;
          final checked = <List<int>>[];

          final draft = await importWith(
            pack(manifest, media),
            _FakeVerifier((path) {
              checked.add(File(path).readAsBytesSync());
              return ClipProvenanceStatus.verified;
            }),
          );

          expect(draft.clips.first.thumbnailPath, isNull);
          expect(restored(extraBytes), isFalse);
          expect(
            checked.any((bytes) => listEquals(bytes, extraBytes)),
            isFalse,
          );
        });

        test('drops an editor layer whose picture carries none', () async {
          final base = await exported();
          final (:manifest, :media, :reference) = withFile(
            base.manifest,
            base.media,
            extraBytes,
            extension: '.png',
          );
          final history =
              (manifest['project'] as Map)['editorStateHistory'] as Map;
          history['extraLayers'] = [
            {'id': 'picture', 'type': 'image', 'image': reference},
            {'id': 'caption', 'type': 'text', 'text': 'Hi'},
          ];

          final draft = await importWith(
            pack(manifest, media),
            rejecting(extraBytes),
          );

          expect(
            (draft.editorStateHistory['extraLayers'] as List).map(
              (layer) => (layer as Map)['id'],
            ),
            ['caption'],
          );
          expect(restored(extraBytes), isFalse);
        });

        test('drops the pictures the editor history keeps as bytes', () async {
          final (:manifest, :media) = await exported();
          final history =
              (manifest['project'] as Map)['editorStateHistory'] as Map;
          history['widgetRecords'] = [
            [137, 80, 78, 71],
          ];

          final draft = await importWith(
            pack(manifest, media),
            _FakeVerifier((_) => ClipProvenanceStatus.verified),
          );

          expect(draft.editorStateHistory, isNot(contains('widgetRecords')));
        });

        test('drops the pictures of the older sticker format', () async {
          final (:manifest, :media) = await exported();
          final history =
              (manifest['project'] as Map)['editorStateHistory'] as Map;
          history['stickers'] = [
            [137, 80, 78, 71],
          ];

          final draft = await importWith(
            pack(manifest, media),
            _FakeVerifier((_) => ClipProvenanceStatus.verified),
          );

          expect(draft.editorStateHistory, isNot(contains('stickers')));
        });

        test(
          'drops a layer an undo step changed to a picture that carries none',
          () async {
            final base = await exported();
            final (:manifest, :media, :reference) = withFile(
              base.manifest,
              base.media,
              extraBytes,
              extension: '.png',
            );
            final project = manifest['project'] as Map;
            project['editorStateHistory'] = {
              'position': 1,
              'references': {
                'layer': {'id': 'layer', 'type': 'text', 'text': 'Hi'},
                'caption': {'id': 'caption', 'type': 'text', 'text': 'Yo'},
              },
              'history': [
                {
                  'layers': [
                    {'id': 'layer'},
                    {'id': 'caption'},
                  ],
                },
                {
                  'layers': [
                    {
                      'id': 'layer',
                      'meta': {'backgroundImage': reference},
                    },
                    {'id': 'caption'},
                  ],
                },
              ],
            };

            final draft = await importWith(
              pack(manifest, media),
              rejecting(extraBytes),
            );

            final history = draft.editorStateHistory;
            expect((history['references'] as Map).keys, ['caption']);
            expect(
              [
                for (final step in history['history'] as List)
                  [
                    for (final layer in (step as Map)['layers'] as List)
                      (layer as Map)['id'],
                  ],
              ],
              [
                ['caption'],
                ['caption'],
              ],
            );
            expect(restored(extraBytes), isFalse);
          },
        );

        test(
          'drops a layer whose picture carries none from every undo step',
          () async {
            final base = await exported();
            final (:manifest, :media, :reference) = withFile(
              base.manifest,
              base.media,
              extraBytes,
              extension: '.png',
            );
            final project = manifest['project'] as Map;
            project['editorStateHistory'] = {
              'position': 1,
              'references': {
                'picture': {
                  'id': 'picture',
                  'type': 'image',
                  'image': reference,
                },
                'caption': {'id': 'caption', 'type': 'text', 'text': 'Hi'},
              },
              'history': [
                {
                  'layers': [
                    {'id': 'picture'},
                  ],
                },
                {
                  'layers': [
                    {'id': 'picture', 'x': 4},
                    {'id': 'caption'},
                  ],
                },
              ],
            };

            final draft = await importWith(
              pack(manifest, media),
              rejecting(extraBytes),
            );

            final history = draft.editorStateHistory;
            expect((history['references'] as Map).keys, ['caption']);
            expect(
              [
                for (final step in history['history'] as List)
                  [
                    for (final layer in (step as Map)['layers'] as List)
                      (layer as Map)['id'],
                  ],
              ],
              [
                <Object?>[],
                ['caption'],
              ],
            );
            expect(restored(extraBytes), isFalse);
          },
        );

        test(
          'refuses a draft that names a file without them where nothing '
          'can go',
          () async {
            final base = await exported();
            final (:manifest, :media, :reference) = withFile(
              base.manifest,
              base.media,
              extraBytes,
            );
            final history =
                (manifest['project'] as Map)['editorStateHistory'] as Map;
            history['backdrop'] = {'path': reference};

            await expectLater(
              importWith(pack(manifest, media), rejecting(extraBytes)),
              throwsFormatException,
            );
            expect(await recipientStorage.getDraftCount(), 0);
            expect(restored(extraBytes), isFalse);
          },
        );
      });

      test(
        "drops the sender's proof manifest from the imported copy",
        () async {
          final package = await transfer.exportDraft(
            makeDraft(),
            temporaryDirectory: outbox,
          );
          final bytes = package.readAsBytesSync();
          final end = 8 + ByteData.sublistView(bytes, 0, 8).getUint32(4);
          final manifest = jsonDecode(
            utf8.decode(bytes.sublist(8, end)),
          ) as Map<String, dynamic>;
          final clips = (manifest['project'] as Map)['clips'] as List;
          (clips.first as Map)['proofManifestJson'] = '{"sender":true}';
          final json = utf8.encode(jsonEncode(manifest));
          final header = ByteData(8)
            ..setUint32(0, 0x44564431)
            ..setUint32(4, json.length);
          final bundle = Uint8List.fromList([
            ...header.buffer.asUint8List(),
            ...json,
            ...bytes.sublist(end),
          ]);
          final imported = await transfer.importDraft(
            messageId: '5' * 64,
            senderPubkey: _sender,
            storage: recipientStorage,
            download: () async => bundle,
            stillWanted: () => true,
          );
          expect(imported.clips.first.proofManifestJson, isNull);
        },
      );

      test(
        "drops a reply sticker's picture URL from the imported copy",
        () async {
          final package = await transfer.exportDraft(
            makeDraft(),
            temporaryDirectory: outbox,
          );
          final bytes = package.readAsBytesSync();
          final end = 8 + ByteData.sublistView(bytes, 0, 8).getUint32(4);
          final manifest = jsonDecode(
            utf8.decode(bytes.sublist(8, end)),
          ) as Map<String, dynamic>;
          final history =
              (manifest['project'] as Map)['editorStateHistory'] as Map;
          (((history['history'] as List).first as Map)['layers'] as List).add({
            'id': 'reply-sticker',
            'meta': {
              'kind': 'divine.socialSticker',
              'socialKind': 'reply',
              'name': 'Ada',
              'replyImageUrl': 'https://tracker.example/reply.png',
            },
          });
          final json = utf8.encode(jsonEncode(manifest));
          final header = ByteData(8)
            ..setUint32(0, 0x44564431)
            ..setUint32(4, json.length);
          final imported = await transfer.importDraft(
            messageId: '6' * 64,
            senderPubkey: _sender,
            storage: recipientStorage,
            download: () async => Uint8List.fromList([
              ...header.buffer.asUint8List(),
              ...json,
              ...bytes.sublist(end),
            ]),
            stillWanted: () => true,
          );
          final restored = jsonEncode(imported.toJson());
          expect(restored, contains('reply-sticker'));
          expect(restored, isNot(contains('tracker.example')));
        },
      );

      test('drops a forged single credit on a clip', () async {
        const stranger =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final (:manifest, :media) = await exported();
        firstClip(manifest)['sourceAuthorPubkey'] = stranger;

        final imported = await transfer.importDraft(
          messageId: '5' * 64,
          senderPubkey: _sender,
          storage: recipientStorage,
          download: () async => pack(manifest, media),
          stillWanted: () => true,
        );

        expect(imported.clips.first.sourceCredits, const [
          ClipSourceCredit(authorPubkey: _sender),
        ]);
      });

      group('drops forged credits on a clip', () {
        const stranger =
            '2222222222222222222222222222222222222222222222222222222222222222';
        final forged = [
          const ClipSourceCredit(authorPubkey: stranger).toJson(),
          // A coordinate with no kind still names the stranger's pubkey.
          const ClipSourceCredit(
            authorPubkey: stranger,
            addressableId: ':$stranger',
          ).toJson(),
        ];

        Future<DivineVideoDraft> importForged(
          Map<String, dynamic> Function(List<dynamic> clips) clipOf,
        ) async {
          final (:manifest, :media) = await exported();
          clipOf((manifest['project'] as Map)['clips'] as List)
            ..['sourceCredits'] = forged
            ..['sourceAuthorPubkey'] = stranger;
          return transfer.importDraft(
            messageId: '5' * 64,
            senderPubkey: _sender,
            storage: recipientStorage,
            download: () async => pack(manifest, media),
            stillWanted: () => true,
          );
        }

        test('dated by createdAt rather than recordedAt', () async {
          final imported = await importForged((clips) {
            final clip = clips.first as Map<String, dynamic>;
            return clip..['createdAt'] = clip.remove('recordedAt');
          });

          expect(imported.clips.first.importedSource, isTrue);
          expect(imported.clips.first.sourceCredits, const [
            ClipSourceCredit(authorPubkey: _sender),
          ]);
        });

        test('made of stop-motion stills with no file key', () async {
          final imported = await importForged(
            (clips) => (clips[1] as Map<String, dynamic>)..remove('filePath'),
          );

          expect(imported.clips[1].importedSource, isTrue);
          expect(imported.clips[1].sourceCredits, const [
            ClipSourceCredit(authorPubkey: _sender),
          ]);
        });
      });

      test('starts over for a tap made while a cancelled one ends', () async {
        final package = await transfer.exportDraft(
          makeDraft(),
          temporaryDirectory: outbox,
        );
        final firstDownload = Completer<Uint8List>();
        var firstWanted = true;
        final first = transfer.importDraft(
          messageId: '6' * 64,
          senderPubkey: _sender,
          storage: recipientStorage,
          download: () => firstDownload.future,
          stillWanted: () => firstWanted,
        );
        final firstFailure = expectLater(first, throwsStateError);
        await pumpEventQueue();
        final second = transfer.importDraft(
          messageId: '6' * 64,
          senderPubkey: _sender,
          storage: recipientStorage,
          download: package.readAsBytes,
          stillWanted: () => true,
        );

        firstWanted = false;
        firstDownload.complete(await package.readAsBytes());

        await firstFailure;
        final imported = await second;
        expect(await recipientStorage.getDraftById(imported.id), isNotNull);
      });
    });
    group('readCoverBlurhash', () {
      test("encodes the draft's cover", () async {
        final cover = document(
          'cover.png',
          img.encodePng(
            img.fill(
              img.Image(width: 16, height: 16),
              color: img.ColorRgb8(200, 40, 40),
            ),
          ),
        );

        final blurhash = await transfer.readCoverBlurhash(
          makeDraft().copyWith(customThumbnailPath: cover.path),
        );

        expect(blurhash, isNotNull);
        expect(blurhash, isNotEmpty);
      });

      test('returns null when the cover is missing', () async {
        final blurhash = await transfer.readCoverBlurhash(
          makeDraft().copyWith(
            customThumbnailPath: p.join(directory.path, 'gone.png'),
          ),
        );

        expect(blurhash, isNull);
      });

      test('returns null when the cover is not an image', () async {
        final cover = document('cover.png', [1, 2, 3]);

        final blurhash = await transfer.readCoverBlurhash(
          makeDraft().copyWith(customThumbnailPath: cover.path),
        );

        expect(blurhash, isNull);
      });
    });

    group('exportDraft', () {
      test('does not export a project with missing source media', () async {
        final draft = makeDraft();
        File(draft.clips.first.requireVideo.file!.path).deleteSync();
        await expectLater(
          transfer.exportDraft(draft, temporaryDirectory: outbox),
          throwsFormatException,
        );
        expect(outbox.listSync(), isEmpty);
      });

      test('leaves out what each video was edited from', () async {
        final recording = document('recording.mp4', [7, 7, 7]);
        final reversed = document('reversed.mp4', [8, 8]);
        final draft = DivineVideoDraft.create(
          id: 'edited-draft',
          clips: [
            editedClip(
              'reversed',
              reversed,
              derivedFrom: [C2paEditSource(path: recording.path)],
            ),
          ],
          title: 'Reversed',
          description: '',
          hashtags: const {},
          selectedApproach: 'camera',
        );

        final project = await transfer.exportDraft(
          draft,
          temporaryDirectory: outbox,
        );

        final bytes = project.readAsBytesSync();
        final end = 8 + ByteData.sublistView(bytes, 0, 8).getUint32(4);
        final manifest = utf8.decode(bytes.sublist(8, end));
        expect(manifest, isNot(contains('derivedFrom')));
        expect((jsonDecode(manifest) as Map)['files'], hasLength(1));
        expect(bytes.length - end, reversed.lengthSync());
      });
    });

    group('signForTransfer', () {
      late List<String> calls;
      late List<DivineVideoClip> signedClips;
      late List<C2paEditStep> signedSteps;
      late List<String> signedPhotos;
      late Future<Set<String>> Function() signClipsResult;
      late List<String> signedFor;

      setUp(() {
        calls = [];
        signedFor = [];
        signedPhotos = [];
        signedClips = [];
        signedSteps = [];
        signClipsResult = () async => const {};
        transfer = DraftTransferService(
          documentsPath: directory.path,
          signOwnPhotos: (photos, senderPubkey) async {
            calls.add('photos');
            signedFor.add(senderPubkey);
            signedPhotos = photos;
            return const {};
          },
          signOwnClips: (clips, senderPubkey) {
            calls.add('clips');
            signedFor.add(senderPubkey);
            signedClips = clips;
            return signClipsResult();
          },
          signEditSteps: (steps, senderPubkey) async {
            calls.add('steps');
            signedFor.add(senderPubkey);
            signedSteps = steps;
            return const {};
          },
        );
      });

      test('signs the recordings, then the edits the sender made', () async {
        final recording = document('recording.mp4', [1]);
        final reversed = document('reversed.mp4', [2]);
        final draft = DivineVideoDraft.create(
          id: 'own-draft',
          clips: [
            editedClip('recording', recording),
            editedClip(
              'reversed',
              reversed,
              derivedFrom: [C2paEditSource(path: recording.path)],
            ),
          ],
          title: 'Own',
          description: '',
          hashtags: const {},
          selectedApproach: 'camera',
        );

        await transfer.signForTransfer(draft, senderPubkey: _sender);

        expect(calls, ['clips', 'steps']);
        expect(signedFor, [_sender, _sender]);
        expect(signedClips.map((clip) => clip.id), ['recording', 'reversed']);
        expect(signedSteps.single.path, reversed.path);
        expect(signedSteps.single.sources, [
          C2paEditSource(path: recording.path),
        ]);
      });

      test('signs the photos it sends first, and no poster', () async {
        final poster = document('poster.jpg', [9]);
        final sent = makeDraft();
        final draft = sent.copyWith(
          clips: [
            ...sent.clips,
            editedClip(
              'posted',
              document('posted.mp4', [8]),
            ).copyWith(thumbnailPath: poster.path),
          ],
        );

        await transfer.signForTransfer(draft, senderPubkey: _sender);

        expect(calls.first, 'photos');
        expect(signedFor.first, _sender);
        expect(signedPhotos, [p.join(directory.path, 'frame.jpg')]);
      });

      test('signs the photo a turned still was made from first', () async {
        final photo = document('photo.jpg', [1]);
        final turned = document('turned.jpg', [2]);
        final source = C2paEditSource(
          path: photo.path,
          kind: C2paSourceKind.image,
        );
        final draft = DivineVideoDraft.create(
          id: 'stills-draft',
          clips: [
            DivineVideoClip(
              id: 'stills',
              stopMotionFrames: [
                StopMotionClipFrame(
                  path: turned.path,
                  duration: const Duration(seconds: 1),
                  derivedFrom: [source],
                ),
              ],
              duration: const Duration(seconds: 1),
              recordedAt: DateTime.utc(2026),
              targetAspectRatio: AspectRatio.vertical,
              originalAspectRatio: 9 / 16,
            ),
          ],
          title: 'Stills',
          description: '',
          hashtags: const {},
          selectedApproach: 'camera',
        );

        await transfer.signForTransfer(draft, senderPubkey: _sender);

        expect(calls, ['photos', 'clips', 'steps']);
        expect(signedPhotos, contains(photo.path));
        expect(signedSteps.single.path, turned.path);
        expect(signedSteps.single.sources, [source]);
      });

      test('signs no edit of footage someone else sent', () async {
        final received = document('shared_received.mp4', [1]);
        final reversed = document('reversed.mp4', [2]);
        final draft = DivineVideoDraft.create(
          id: 'received-draft',
          clips: [
            // A derived id, which `isImportedClip` does not count as
            // imported, so only `importedSource` keeps this from signing.
            editedClip(
              'merged_1',
              reversed,
              derivedFrom: [C2paEditSource(path: received.path)],
              importedSource: true,
            ),
          ],
          title: 'Received',
          description: '',
          hashtags: const {},
          selectedApproach: 'camera',
        );

        await transfer.signForTransfer(draft, senderPubkey: _sender);

        expect(calls, ['clips']);
        expect(signedSteps, isEmpty);
      });

      test('still sends when signing fails', () async {
        signClipsResult = () async => throw const FileSystemException('busy');
        final draft = DivineVideoDraft.create(
          id: 'offline-draft',
          clips: [
            editedClip('recording', document('recording.mp4', [1])),
          ],
          title: 'Offline',
          description: '',
          hashtags: const {},
          selectedApproach: 'camera',
        );

        await expectLater(
          transfer.signForTransfer(draft, senderPubkey: _sender),
          completes,
        );
        expect(calls, ['clips']);
      });
    });
  });
}
