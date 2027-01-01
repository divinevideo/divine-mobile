// ABOUTME: Tests for SeriesVideoEditService: the draft it makes of a series,
// ABOUTME: what it leaves behind when that fails, and which drafts it discards.

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' hide LogCategory;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/c2pa_signing_service.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_edit_service.dart';
import 'package:openvine/services/video_file_fetcher.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';
import '../mocks/mock_path_provider_platform.dart';

class _MockVideoFileFetcher extends Mock implements VideoFileFetcher {}

class _MockDraftStorageService extends Mock implements DraftStorageService {}

class _MockC2paSigningService extends Mock implements C2paSigningService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

class _FakeDraft extends Fake implements DivineVideoDraft {}

VideoMetadata _metadata({
  Duration? audio,
  Size size = const Size(720, 1280),
}) => VideoMetadata(
  duration: const Duration(seconds: 6),
  audioDuration: audio,
  extension: 'mp4',
  fileSize: 1024,
  resolution: size,
  rotation: 0,
  bitrate: 1_000_000,
);

/// Renders by writing the output file, and keeps what it was asked for.
class _FakeProVideoEditor extends ProVideoEditor {
  final metadata = <String, VideoMetadata>{};
  final renders = <VideoRenderData>[];

  /// Fails the render with this, when set.
  Object? renderError;

  @override
  void initializeStream() {}

  @override
  Future<VideoMetadata> getMetadata(
    EditorVideo value, {
    bool checkStreamingOptimization = false,
    NativeLogLevel? nativeLogLevel,
  }) async => metadata[p.basename(value.file!.path)] ?? _metadata();

  @override
  Future<List<Uint8List>> getThumbnails(
    ThumbnailConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async => [
    Uint8List.fromList(const [1]),
  ];

  @override
  Future<Uint8List?> getSingleThumbnail(
    SingleThumbnailConfigs value, {
    NativeLogLevel? nativeLogLevel,
  }) async => Uint8List.fromList(const [2]);

  @override
  Future<String> renderVideoToFile(
    String filePath,
    VideoRenderData value, {
    NativeLogLevel? nativeLogLevel,
  }) async {
    renders.add(value);
    if (renderError case final error?) throw error;
    File(filePath).writeAsStringSync('centered');
    return filePath;
  }

  @override
  Future<void> cancel(String taskId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(SeriesVideoEditService, () {
    late _MockVideoFileFetcher videoFiles;
    late _MockDraftStorageService drafts;
    late _MockC2paSigningService c2paSigningService;
    late _FakeProVideoEditor editor;
    late SeriesVideoEditService service;
    late Directory cache;
    late Directory documents;
    late ProVideoEditor originalEditor;
    late PathProviderPlatform originalPathProvider;

    final episodes = [
      for (var number = 1; number <= 3; number++)
        VideoEvent(
          id: '$number' * 64,
          pubkey: syntheticTestPubkey,
          createdAt: 1767225600,
          content: '',
          timestamp: DateTime(2026),
        ),
    ];

    File fileOf(VideoEvent episode) =>
        File('${cache.path}/episode-${episode.id[0]}.mp4');

    setUpAll(() {
      registerFallbackValue(_FakeVideoEvent());
      registerFallbackValue(_FakeDraft());
    });

    setUp(() {
      cache = Directory.systemTemp.createTempSync('series_edit_cache_');
      documents = Directory.systemTemp.createTempSync('series_edit_docs_');
      for (final episode in episodes) {
        fileOf(episode).writeAsStringSync('episode ${episode.id[0]}');
      }
      videoFiles = _MockVideoFileFetcher();
      when(() => videoFiles.fetch(any())).thenAnswer(
        (invocation) async =>
            fileOf(invocation.positionalArguments.single as VideoEvent),
      );
      drafts = _MockDraftStorageService();
      when(() => drafts.saveDraft(any())).thenAnswer((_) async {});
      when(() => drafts.deleteDraft(any())).thenAnswer((_) async {});
      c2paSigningService = _MockC2paSigningService();
      when(
        () => c2paSigningService.signEditInPlace(
          outputPath: any(named: 'outputPath'),
          sources: any(named: 'sources'),
        ),
      ).thenAnswer(
        (_) async =>
            const C2paSigningResult(signedFilePath: '', success: false),
      );
      originalPathProvider = PathProviderPlatform.instance;
      PathProviderPlatform.instance = MockPathProviderPlatform()
        ..setTemporaryPath(cache.path)
        ..setApplicationDocumentsPath(documents.path);
      originalEditor = ProVideoEditor.instance;
      ProVideoEditor.instance = editor = _FakeProVideoEditor();
      service = SeriesVideoEditService(
        videoFiles: videoFiles,
        drafts: drafts,
        c2paSigningService: c2paSigningService,
      );
    });

    tearDown(() {
      ProVideoEditor.instance = originalEditor;
      PathProviderPlatform.instance = originalPathProvider;
      cache.deleteSync(recursive: true);
      documents.deleteSync(recursive: true);
    });

    Future<String> createDraft({
      void Function(int count)? onDownloaded,
      void Function(int count)? onPrepared,
      bool Function()? isCancelled,
    }) => service.createDraft(
      episodes: episodes,
      title: 'Road trip',
      watermarkText: 'creator.divine.video',
      taskId: 'series-task',
      onDownloaded: onDownloaded ?? (_) {},
      onPrepared: onPrepared ?? (_) {},
      isCancelled: isCancelled ?? () => false,
    );

    Future<DivineVideoDraft> savedDraft() async {
      final id = await createDraft();
      final draft =
          verify(() => drafts.saveDraft(captureAny())).captured.single
              as DivineVideoDraft;
      expect(draft.id, id);
      return draft;
    }

    group('createDraft', () {
      test('saves a draft that cannot be posted, with every episode as a clip '
          'in the order of the series', () async {
        final draft = await savedDraft();

        expect(draft.title, 'Road trip');
        expect(draft.isLocalOnly, isTrue);
        expect(draft.canPost, isFalse);
        expect(draft.postsAsSeries, isFalse);
        expect(draft.seriesVideoEdit?.watermarkText, 'creator.divine.video');
        expect(
          [for (final clip in draft.clips) clip.sourceEventId],
          [for (final episode in episodes) episode.id],
        );
        // The minute on top is for a clip or still added in the editor.
        expect(
          draft.maxOutputDuration,
          const Duration(seconds: 18) +
              VideoEditorConstants.seriesVideoEditHeadroom,
        );
      });

      test('gives the draft files of its own', () async {
        final draft = await savedDraft();

        for (final (index, clip) in draft.clips.indexed) {
          final file = clip.video!.file!;
          expect(p.dirname(file.path), documents.path);
          expect(
            File(file.path).readAsStringSync(),
            'episode ${episodes[index].id[0]}',
          );
          expect(File(clip.thumbnailPath!).existsSync(), isTrue);
        }
        expect(editor.renders, isEmpty);
      });

      test('ends an episode where its sound ends', () async {
        editor.metadata['episode-2.mp4'] = _metadata(
          audio: const Duration(milliseconds: 5900),
        );

        final draft = await savedDraft();

        expect(
          [for (final clip in draft.clips) clip.duration.inMilliseconds],
          [6000, 5900, 6000],
        );
      });

      test('renders an episode of another shape whole into the shape of the '
          'video, and keeps its provenance', () async {
        editor.metadata['episode-2.mp4'] = _metadata(
          size: const Size(1080, 1080),
        );

        final draft = await savedDraft();

        final layer = editor.renders.single.composition!.layers.single;
        expect(layer.transform?.fit, SegmentFit.contain);
        final frame = editor.renders.single.composition!.canvasSize!;
        expect(frame.width / frame.height, closeTo(9 / 16, 0.01));
        final centered = draft.clips[1];
        expect(
          File(centered.video!.file!.path).readAsStringSync(),
          'centered',
        );
        expect(
          {for (final clip in draft.clips) clip.targetAspectRatio},
          {AspectRatio.vertical},
        );
        expect(centered.originalAspectRatio, AspectRatio.vertical.value);
        final sources =
            verify(
                  () => c2paSigningService.signEditInPlace(
                    outputPath: centered.video!.file!.path,
                    sources: captureAny(named: 'sources'),
                  ),
                ).captured.single
                as List<C2paEditSource>;
        expect(sources.single.path, fileOf(episodes[1]).path);
      });

      test('makes a square video of a series of square episodes', () async {
        for (var number = 1; number <= 3; number++) {
          editor.metadata['episode-$number.mp4'] = _metadata(
            size: const Size(1080, 1080),
          );
        }

        final draft = await savedDraft();

        expect(editor.renders, isEmpty);
        expect(
          {for (final clip in draft.clips) clip.targetAspectRatio},
          {AspectRatio.square},
        );
      });

      test('reports each episode downloaded and prepared', () async {
        final downloaded = <int>[];
        final prepared = <int>[];

        await createDraft(
          onDownloaded: downloaded.add,
          onPrepared: prepared.add,
        );

        expect(downloaded, [1, 2, 3]);
        expect(prepared, [1, 2, 3]);
      });

      test('writes nothing when an episode cannot be downloaded', () async {
        when(
          () => videoFiles.fetch(episodes[1]),
        ).thenAnswer((_) async => null);

        await expectLater(
          createDraft(),
          throwsA(isA<SeriesEpisodeUnavailableException>()),
        );

        expect(documents.listSync(), isEmpty);
        verifyNever(() => drafts.saveDraft(any()));
      });

      test('removes the files again when it is cancelled half way', () async {
        var cancelled = false;

        await expectLater(
          createDraft(
            onPrepared: (count) {
              // The first clip is on disk, so there is something to remove.
              if (count == 1) {
                expect(documents.listSync(), isNotEmpty);
                cancelled = true;
              }
            },
            isCancelled: () => cancelled,
          ),
          throwsA(isA<SeriesVideoCancelledException>()),
        );

        expect(documents.listSync(), isEmpty);
        verifyNever(() => drafts.saveDraft(any()));
      });

      test('counts a stopped render as cancelled', () async {
        editor
          ..metadata['episode-2.mp4'] = _metadata(size: const Size(1080, 1080))
          ..renderError = const RenderCanceledException();

        await expectLater(
          createDraft(),
          throwsA(isA<SeriesVideoCancelledException>()),
        );
        expect(documents.listSync(), isEmpty);
      });

      test('removes the files again when the draft cannot be saved', () async {
        when(
          () => drafts.saveDraft(any()),
        ).thenThrow(const FileSystemException('disk full'));

        await expectLater(createDraft(), throwsA(isA<FileSystemException>()));

        expect(documents.listSync(), isEmpty);
      });
    });

    group('discardIfUntouched', () {
      final clip = DivineVideoClip(
        id: 'clip',
        video: EditorVideo.file('/documents/clip.mp4'),
        duration: const Duration(seconds: 6),
        recordedAt: DateTime(2026),
        targetAspectRatio: AspectRatio.vertical,
        originalAspectRatio: 9 / 16,
      );

      DivineVideoDraft draftWith({
        Map<String, dynamic> history = const {},
        DivineVideoClip? render,
      }) => DivineVideoDraft.create(
        id: 'draft_1',
        clips: [clip],
        title: 'Road trip',
        description: '',
        hashtags: const {},
        selectedApproach: 'video',
        editorStateHistory: history,
        finalRenderedClip: render,
      );

      Future<void> discard(DivineVideoDraft? draft) {
        when(
          () => drafts.getDraftById('draft_1'),
        ).thenAnswer((_) async => draft);
        return service.discardIfUntouched('draft_1');
      }

      test('deletes a draft nobody changed', () async {
        await discard(draftWith());

        verify(() => drafts.deleteDraft('draft_1')).called(1);
      });

      test('keeps a draft with edits', () async {
        final edited = draftWith(
          history: const {
            'version': '6.0.0',
            'position': 0,
            'history': [
              {'blur': 2.0},
            ],
          },
        );
        expect(edited.hasEditorStateEdits, isTrue);

        await discard(edited);

        verifyNever(() => drafts.deleteDraft(any()));
      });

      test('keeps a draft the creator made the video of', () async {
        await discard(draftWith(render: clip));

        verifyNever(() => drafts.deleteDraft(any()));
      });

      test('has nothing to do for a draft that is gone', () async {
        await discard(null);

        verifyNever(() => drafts.deleteDraft(any()));
      });
    });
  });
}
