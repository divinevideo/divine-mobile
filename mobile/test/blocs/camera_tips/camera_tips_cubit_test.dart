// ABOUTME: Unit tests for CameraTipsContext ranking, caption helpers, and
// ABOUTME: CameraTipsCubit loading and selection behavior.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart'
    show SubEditorType;
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

VideoEvent _video({
  required String id,
  String? title,
  String content = '',
  List<String> hashtags = const [],
  String? videoUrl = 'https://media.divine.video/test.mp4',
  int? duration = 6,
}) {
  return VideoEvent(
    id: id,
    pubkey: AppConstants.howToDivinePubkey,
    createdAt: 1770000000,
    content: content,
    timestamp: DateTime.fromMillisecondsSinceEpoch(1770000000 * 1000),
    title: title,
    hashtags: hashtags,
    videoUrl: videoUrl,
    duration: duration,
  );
}

void main() {
  group('CameraTipsContext', () {
    test('maps every VideoRecorderMode', () {
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.capture),
        CameraTipsContext.recorderCapture,
      );
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.stopMotion),
        CameraTipsContext.recorderStopMotion,
      );
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.together),
        CameraTipsContext.recorderTogether,
      );
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.classic),
        CameraTipsContext.recorderClassic,
      );
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.upload),
        CameraTipsContext.recorderUpload,
      );
      expect(
        CameraTipsContext.fromRecorderMode(VideoRecorderMode.sixtySeconds),
        CameraTipsContext.recorderCapture,
      );
    });

    test('maps SubEditorType and null main editor', () {
      expect(
        CameraTipsContext.fromSubEditor(null),
        CameraTipsContext.editorMain,
      );
      expect(
        CameraTipsContext.fromSubEditor(SubEditorType.draw),
        CameraTipsContext.editorDraw,
      );
      expect(
        CameraTipsContext.fromSubEditor(SubEditorType.stickers),
        CameraTipsContext.editorStickers,
      );
      expect(
        CameraTipsContext.fromSubEditor(SubEditorType.music),
        CameraTipsContext.editorMusic,
      );
      expect(
        CameraTipsContext.fromSubEditor(SubEditorType.layout),
        CameraTipsContext.editorLayout,
      );
    });
  });

  group('rankTutorialsForContext', () {
    final drawVideo = _video(
      id: 'draw',
      title: 'Need help combining your drawings?',
      hashtags: const ['howto', 'drawing', 'tutorial', 'divine'],
    );
    final censorVideo = _video(
      id: 'censor',
      title: 'Need to censor part of your video?',
      hashtags: const ['howto', 'censor', 'tutorial', 'divine'],
    );
    final audioVideo = _video(
      id: 'audio',
      title: 'Want to add custom audio?',
      hashtags: const ['audio', 'divine', 'howto', 'editing'],
    );
    final multiMatchDraw = _video(
      id: 'draw_censor',
      title: 'Draw and blur',
      hashtags: const ['drawing', 'censor', 'blur'],
    );
    final unplayable = _video(
      id: 'no_url',
      title: 'Missing URL',
      hashtags: const ['drawing'],
      videoUrl: null,
    );

    test('pins matching tags into recommended ordered by match score', () {
      final ranked = rankTutorialsForContext(
        [audioVideo, drawVideo, multiMatchDraw, censorVideo, unplayable],
        CameraTipsContext.editorDraw,
      );

      expect(
        ranked.recommended.map((v) => v.id).toList(),
        ['draw_censor', 'draw', 'censor'],
      );
      expect(ranked.more.map((v) => v.id).toList(), ['audio']);
    });

    test(
      'ignores generic tags so unmatched contexts keep all videos in more',
      () {
        final ranked = rankTutorialsForContext(
          [audioVideo, drawVideo, censorVideo],
          CameraTipsContext.recorderCapture,
        );

        expect(ranked.recommended, isEmpty);
        expect(
          ranked.more.map((v) => v.id).toList(),
          ['audio', 'draw', 'censor'],
        );
      },
    );
  });

  group('tutorial text helpers', () {
    test('strips inline hashtags and avoids repeating the title', () {
      final video = _video(
        id: 'v1',
        title: 'Need to censor part of your video?',
        content: 'Need to censor part of your video?\nUse the draw tool to cover it! #howto #censor #divine',
      );

      expect(tutorialDisplayTitle(video), 'Need to censor part of your video?');
      expect(
        tutorialSummaryCaption(video),
        'Use the draw tool to cover it!',
      );
    });

    test('falls back to first cleaned caption line when title is missing', () {
      final video = _video(
        id: 'v2',
        content: 'Tap the layout icon #howto #layout\nChoose your grid',
      );

      expect(tutorialDisplayTitle(video), 'Tap the layout icon');
      expect(tutorialSummaryCaption(video), 'Choose your grid');
    });
  });

  group('tutorialDescriptionBlocks', () {
    test('splits paragraphs, numbered steps and the credit line', () {
      final video = _video(
        id: 'censor',
        title: 'Need to censor part of your video?',
        content:
            'To blur or pixelate part of your video:\n\n'
            '1. Tap “Edit Video”\n'
            '2. Tap “Censor”\n\n'
            'Comment any other feature you want to see!\n\n'
            '♪ Elevator Music – YellowTree, CC BY 4.0',
      );

      expect(tutorialDescriptionBlocks(video), const [
        TutorialParagraph('To blur or pixelate part of your video:'),
        TutorialList([
          (marker: '1.', text: 'Tap “Edit Video”'),
          (marker: '2.', text: 'Tap “Censor”'),
        ]),
        TutorialParagraph('Comment any other feature you want to see!'),
        TutorialCredit(
          'Elevator Music – YellowTree, CC BY 4.0',
          work: 'Elevator Music',
          author: 'YellowTree',
          license: (name: 'CC BY 4.0', url: null),
        ),
      ]);
    });

    test('ends a paragraph where its steps start without a blank line', () {
      final video = _video(
        id: 'draw',
        title: 'Need help combining your drawings?',
        content:
            'To combine your layers:\n1. Select a layer\n2) Press “Combine”',
      );

      expect(tutorialDescriptionBlocks(video), const [
        TutorialParagraph('To combine your layers:'),
        TutorialList([
          (marker: '1.', text: 'Select a layer'),
          (marker: '2.', text: 'Press “Combine”'),
        ]),
      ]);
    });

    test('keeps line breaks inside a paragraph and reads bullets', () {
      final video = _video(
        id: 'audio',
        title: 'Custom audio',
        content:
            'Custom audio\nDon’t have one ready?\nRecord a voice memo.\n'
            '- Voice Memos\n• CapCut',
      );

      expect(tutorialDescriptionBlocks(video), const [
        TutorialParagraph('Don’t have one ready?\nRecord a voice memo.'),
        TutorialList([
          (marker: '•', text: 'Voice Memos'),
          (marker: '•', text: 'CapCut'),
        ]),
      ]);
    });

    test('reads the source, links and edit note of a credit', () {
      const line =
          'Elevator Music – YellowTree via Freesound '
          'https://freesound.org/people/YellowTree/sounds/686020/, '
          'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ (edited)';
      final video = _video(id: 'credit', title: 'Credit', content: '♪ $line');

      expect(tutorialDescriptionBlocks(video), [
        TutorialCredit(
          line,
          work: 'Elevator Music',
          author: 'YellowTree',
          source: (
            name: 'Freesound',
            url: Uri.parse(
              'https://freesound.org/people/YellowTree/sounds/686020/',
            ),
          ),
          license: (
            name: 'CC BY 4.0',
            url: Uri.parse('https://creativecommons.org/licenses/by/4.0/'),
          ),
          isEdited: true,
        ),
      ]);
    });

    test('keeps a credit of another shape as written', () {
      final video = _video(
        id: 'credit',
        title: 'Credit',
        content: '♪ Music by a friend',
      );

      expect(tutorialDescriptionBlocks(video), const [
        TutorialCredit('Music by a friend'),
      ]);
    });

    test('drops hashtags and a line that only repeats the title', () {
      final video = _video(
        id: 'layout',
        title: 'Want to change the layout?',
        content: 'Want to change the layout?\nTap “Layout” #howto #layout',
      );

      expect(tutorialDescriptionBlocks(video), const [
        TutorialParagraph('Tap “Layout”'),
      ]);
    });
  });

  group(CameraTipsCubit, () {
    late _MockVideosRepository mockVideosRepository;

    setUpAll(() => registerFallbackValue(<VideoEvent>[]));

    setUp(() {
      mockVideosRepository = _MockVideosRepository();
    });

    void stubContentFilter([
      List<VideoEvent> Function(List<VideoEvent> videos)? filter,
    ]) {
      when(
        () => mockVideosRepository.applyContentPreferences(
          any(),
          includeFeedShape: any(named: 'includeFeedShape'),
        ),
      ).thenAnswer((invocation) {
        final videos = invocation.positionalArguments.first as List<VideoEvent>;
        return filter?.call(videos) ?? videos;
      });
    }

    final drawVideo = _video(
      id: 'draw',
      title: 'Combine drawings',
      hashtags: const ['drawing', 'howto'],
    );
    final layoutVideo = _video(
      id: 'layout',
      title: 'Split-screen layout',
      hashtags: const ['layout', 'howto'],
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'emits loading then loaded with ranked tutorials',
      build: () {
        stubContentFilter();
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        ).thenAnswer(
          (_) async => AuthorFeedResult(
            authorPubkey: AppConstants.howToDivinePubkey,
            videos: [layoutVideo, drawVideo],
          ),
        );
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.editorDraw,
        );
      },
      act: (cubit) => cubit.load(),
      expect: () => [
        const CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loading,
        ),
        CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loaded,
          recommended: [drawVideo],
          more: [layoutVideo],
        ),
      ],
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'drops tutorials the viewer content preferences exclude',
      build: () {
        stubContentFilter(
          (videos) => videos.where((video) => video.id != 'draw').toList(),
        );
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        ).thenAnswer(
          (_) async => AuthorFeedResult(
            authorPubkey: AppConstants.howToDivinePubkey,
            videos: [layoutVideo, drawVideo],
          ),
        );
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.editorDraw,
        );
      },
      act: (cubit) => cubit.load(),
      expect: () => [
        const CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loading,
        ),
        CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loaded,
          more: [layoutVideo],
        ),
      ],
      verify: (_) {
        verify(
          () => mockVideosRepository.applyContentPreferences(
            [layoutVideo, drawVideo],
            includeFeedShape: false,
          ),
        ).called(1);
      },
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'omits tutorials that need a warning before preview or playback',
      build: () {
        stubContentFilter(
          (videos) => [
            for (final video in videos)
              if (video.id == drawVideo.id)
                video.copyWith(warnLabels: const ['content-warning'])
              else
                video,
          ],
        );
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        ).thenAnswer(
          (_) async => AuthorFeedResult(
            authorPubkey: AppConstants.howToDivinePubkey,
            videos: [drawVideo, layoutVideo],
          ),
        );
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.editorDraw,
        );
      },
      act: (cubit) => cubit.load(),
      expect: () => [
        const CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loading,
        ),
        CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          status: CameraTipsStatus.loaded,
          more: [layoutVideo],
        ),
      ],
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'passes skipCache: true on forceRefresh',
      build: () {
        stubContentFilter();
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
            skipCache: true,
          ),
        ).thenAnswer(
          (_) async => const AuthorFeedResult(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        );
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.recorderCapture,
        );
      },
      act: (cubit) => cubit.load(forceRefresh: true),
      verify: (_) {
        verify(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
            skipCache: true,
          ),
        ).called(1);
      },
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'emits failure when repository throws',
      build: () {
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        ).thenThrow(Exception('network down'));
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.recorderCapture,
        );
      },
      act: (cubit) => cubit.load(),
      expect: () => const [
        CameraTipsState(
          tipsContext: CameraTipsContext.recorderCapture,
          status: CameraTipsStatus.loading,
        ),
        CameraTipsState(
          tipsContext: CameraTipsContext.recorderCapture,
          status: CameraTipsStatus.failure,
        ),
      ],
      errors: () => [
        isA<Exception>().having(
          (error) => error is ReportableError,
          'is reportable',
          isFalse,
        ),
      ],
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'emits failure and reports a programming error',
      build: () {
        when(
          () => mockVideosRepository.getAuthorFeed(
            authorPubkey: AppConstants.howToDivinePubkey,
          ),
        ).thenThrow(StateError('bad page'));
        return CameraTipsCubit(
          videosRepository: mockVideosRepository,
          tipsContext: CameraTipsContext.recorderCapture,
        );
      },
      act: (cubit) => cubit.load(),
      expect: () => const [
        CameraTipsState(
          tipsContext: CameraTipsContext.recorderCapture,
          status: CameraTipsStatus.loading,
        ),
        CameraTipsState(
          tipsContext: CameraTipsContext.recorderCapture,
          status: CameraTipsStatus.failure,
        ),
      ],
      errors: () => [
        isA<Reportable<Object>>().having(
          (reportable) => reportable.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      ],
    );

    blocTest<CameraTipsCubit, CameraTipsState>(
      'selectVideo opens a video and closes it when selected again',
      build: () => CameraTipsCubit(
        videosRepository: mockVideosRepository,
        tipsContext: CameraTipsContext.editorDraw,
      ),
      act: (cubit) {
        cubit
          ..selectVideo(drawVideo)
          ..selectVideo(drawVideo);
      },
      expect: () => [
        CameraTipsState(
          tipsContext: CameraTipsContext.editorDraw,
          selectedVideo: drawVideo,
        ),
        const CameraTipsState(tipsContext: CameraTipsContext.editorDraw),
      ],
    );
  });
}
