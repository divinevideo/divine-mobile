// ABOUTME: Widget tests for CameraTipsSheetBody and showCameraTipsSheet
// ABOUTME: lifecycle coordination with recorder and editor blocs.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_cubit.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/blocs/video_recorder/video_recorder_bloc.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_recorder/video_recorder_mode.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_sheet.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_tutorial_card.dart';
import 'package:videos_repository/videos_repository.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockVideoRecorderBloc
    extends MockBloc<VideoRecorderEvent, VideoRecorderBlocState>
    implements VideoRecorderBloc {}

class _MockVideoEditorMainBloc
    extends MockBloc<VideoEditorMainEvent, VideoEditorMainState>
    implements VideoEditorMainBloc {}

VideoEvent _tutorial({
  required String id,
  required String title,
  String content = '',
  List<String> hashtags = const ['howto'],
}) {
  return VideoEvent(
    id: id,
    pubkey: AppConstants.howToDivinePubkey,
    createdAt: 1770000000,
    content: content,
    timestamp: DateTime.fromMillisecondsSinceEpoch(1770000000 * 1000),
    title: title,
    hashtags: hashtags,
    videoUrl: 'https://media.divine.video/$id.mp4',
    duration: 6,
  );
}

/// Lets every tutorial through the repository's content filter.
void _stubContentFilterPassThrough(_MockVideosRepository repository) {
  when(
    () => repository.applyContentPreferences(
      any(),
      includeFeedShape: any(named: 'includeFeedShape'),
    ),
  ).thenAnswer(
    (invocation) => invocation.positionalArguments.first as List<VideoEvent>,
  );
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  setUpAll(() {
    registerFallbackValue(<VideoEvent>[]);
    registerFallbackValue(const VideoRecorderRemoteRecordPaused());
  });

  group(CameraTipsSheetBody, () {
    late _MockVideosRepository mockVideosRepository;

    setUp(() {
      mockVideosRepository = _MockVideosRepository();
      _stubContentFilterPassThrough(mockVideosRepository);
    });

    Widget buildSheetBody(CameraTipsCubit cubit) {
      return MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<CameraTipsCubit>.value(
            value: cubit,
            child: CameraTipsSheetBody(
              scrollController: ScrollController(),
              playerBuilder: (context, {required video}) =>
                  SizedBox.expand(key: ValueKey('fake-player-${video.id}')),
            ),
          ),
        ),
      );
    }

    testWidgets('shows contextual split sections and plays tutorial inline', (
      tester,
    ) async {
      final drawTip = _tutorial(
        id: 'draw1',
        title: 'Need help combining your drawings?',
        content: 'Tap merge layers to combine strokes #drawing #howto',
        hashtags: const ['drawing', 'howto'],
      );
      final audioTip = _tutorial(
        id: 'audio1',
        title: 'Want to add custom audio?',
        hashtags: const ['audio', 'howto'],
      );

      when(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      ).thenAnswer(
        (_) async => AuthorFeedResult(
          authorPubkey: AppConstants.howToDivinePubkey,
          videos: [audioTip, drawTip],
        ),
      );

      final cubit = CameraTipsCubit(
        videosRepository: mockVideosRepository,
        tipsContext: CameraTipsContext.editorDraw,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(buildSheetBody(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.cameraTipsQuickTipEditorDraw), findsOneWidget);
      expect(find.text(l10n.cameraTipsRecommendedSection), findsOneWidget);
      expect(find.text(l10n.cameraTipsMoreSection), findsOneWidget);
      expect(
        find.text('Need help combining your drawings?'),
        findsOneWidget,
      );
      double top(Finder finder) => tester.getTopLeft(finder).dy;
      final recommendedTop = top(find.text(l10n.cameraTipsRecommendedSection));
      final moreTop = top(find.text(l10n.cameraTipsMoreSection));
      final drawTop = top(find.text('Need help combining your drawings?'));
      final audioTop = top(find.text('Want to add custom audio?'));
      expect(drawTop, inExclusiveRange(recommendedTop, moreTop));
      expect(audioTop, greaterThan(moreTop));

      // Tap a tutorial to open its card in place.
      await tester.tap(find.text('Need help combining your drawings?'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('fake-player-draw1')), findsOneWidget);
      expect(
        find.text('Tap merge layers to combine strokes'),
        findsOneWidget,
      );
      expect(
        top(find.byKey(const ValueKey('fake-player-draw1'))),
        lessThan(moreTop),
      );

      await tester.tap(find.bySemanticsLabel(l10n.cameraTipsClosePlayerLabel));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('fake-player-draw1')), findsNothing);
      expect(cubit.state.selectedVideo, isNull);
    });

    testWidgets('shows placeholder cards until the tutorials arrive', (
      tester,
    ) async {
      final feed = Completer<AuthorFeedResult>();
      when(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      ).thenAnswer((_) => feed.future);
      final cubit = CameraTipsCubit(
        videosRepository: mockVideosRepository,
        tipsContext: CameraTipsContext.editorDraw,
      );
      addTearDown(cubit.close);
      final load = cubit.load();

      await tester.pumpWidget(buildSheetBody(cubit));
      await tester.pump();

      expect(
        find.bySemanticsLabel(l10n.cameraTipsLoadingLabel),
        findsOneWidget,
      );
      expect(find.byType(CameraTipsTutorialCardSkeleton), findsNWidgets(4));
      expect(find.byType(CameraTipsTutorialCard), findsNothing);

      feed.complete(
        AuthorFeedResult(
          authorPubkey: AppConstants.howToDivinePubkey,
          videos: [_tutorial(id: 'draw1', title: 'Combine your drawings')],
        ),
      );
      await load;
      await tester.pumpAndSettle();

      expect(find.byType(CameraTipsTutorialCardSkeleton), findsNothing);
      expect(find.byType(CameraTipsTutorialCard), findsOneWidget);
    });

    testWidgets('shows offline quick tip and retry button on load failure', (
      tester,
    ) async {
      var attempts = 0;
      when(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer((_) async {
        attempts++;
        if (attempts == 1) throw Exception('offline');
        return AuthorFeedResult(
          authorPubkey: AppConstants.howToDivinePubkey,
          videos: [
            _tutorial(id: 'v1', title: 'Request a tutorial!'),
          ],
        );
      });

      final cubit = CameraTipsCubit(
        videosRepository: mockVideosRepository,
        tipsContext: CameraTipsContext.recorderCapture,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(buildSheetBody(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.cameraTipsQuickTipCapture), findsOneWidget);
      expect(find.text(l10n.cameraTipsLoadErrorTitle), findsOneWidget);

      await tester.tap(find.text(l10n.cameraTipsLoadErrorRetry));
      await tester.pumpAndSettle();

      expect(find.text('Request a tutorial!'), findsOneWidget);
      expect(find.text(l10n.cameraTipsAllSection), findsOneWidget);
      verify(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
          skipCache: true,
        ),
      ).called(1);
    });

    testWidgets('shows the empty message when no tutorials are available', (
      tester,
    ) async {
      when(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      ).thenAnswer(
        (_) async => const AuthorFeedResult(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      );

      final cubit = CameraTipsCubit(
        videosRepository: mockVideosRepository,
        tipsContext: CameraTipsContext.recorderCapture,
      );
      addTearDown(cubit.close);
      await cubit.load();

      await tester.pumpWidget(buildSheetBody(cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.cameraTipsEmptyMessage), findsOneWidget);
      expect(find.text(l10n.cameraTipsAllSection), findsNothing);
    });
  });

  group('showCameraTipsSheet lifecycle coordination', () {
    late _MockVideosRepository mockVideosRepository;

    setUp(() {
      mockVideosRepository = _MockVideosRepository();
      _stubContentFilterPassThrough(mockVideosRepository);
      when(
        () => mockVideosRepository.getAuthorFeed(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      ).thenAnswer(
        (_) async => const AuthorFeedResult(
          authorPubkey: AppConstants.howToDivinePubkey,
        ),
      );
    });

    testWidgets(
      'pauses and resumes camera + remote record when opened from recorder',
      (
        tester,
      ) async {
        final recorderBloc = _MockVideoRecorderBloc();
        when(() => recorderBloc.state).thenReturn(
          const VideoRecorderBlocState(
            isCameraInitialized: true,
          ),
        );
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => unawaited(
                      showCameraTipsSheet(
                        context,
                        videosRepository: ref.read(videosRepositoryProvider),
                        tipsContext: CameraTipsContext.recorderCapture,
                        recorderBloc: recorderBloc,
                      ),
                    ),
                    child: const Text('Open Tips'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Tips'));
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(
            const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: true),
          ),
        ).called(1);
        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordPaused()),
        ).called(1);

        expect(find.text(l10n.cameraTipsSheetTitle), findsOneWidget);

        // Dismiss the sheet.
        Navigator.of(tester.element(find.text(l10n.cameraTipsSheetTitle)))
            .pop();
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
        ).called(1);
        verify(
          () => recorderBloc.add(
            const VideoRecorderAppLifecycleChanged.tipsSheet(isOpen: false),
          ),
        ).called(1);
      },
    );

    for (final (description, recorderState) in [
      (
        'leaves a camera that is not initialized alone',
        const VideoRecorderBlocState(),
      ),
      (
        'leaves the camera alone in a mode that does not record video',
        const VideoRecorderBlocState(
          isCameraInitialized: true,
          recorderMode: VideoRecorderMode.upload,
        ),
      ),
    ]) {
      testWidgets(description, (tester) async {
        final recorderBloc = _MockVideoRecorderBloc();
        when(() => recorderBloc.state).thenReturn(recorderState);
        when(() => recorderBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => unawaited(
                      showCameraTipsSheet(
                        context,
                        videosRepository: ref.read(videosRepositoryProvider),
                        tipsContext: CameraTipsContext.recorderCapture,
                        recorderBloc: recorderBloc,
                      ),
                    ),
                    child: const Text('Open Tips'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Tips'));
        await tester.pumpAndSettle();
        Navigator.of(tester.element(find.text(l10n.cameraTipsSheetTitle)))
            .pop();
        await tester.pumpAndSettle();

        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordPaused()),
        ).called(1);
        verify(
          () => recorderBloc.add(const VideoRecorderRemoteRecordResumed()),
        ).called(1);
        verifyNever(
          () => recorderBloc.add(
            any(that: isA<VideoRecorderAppLifecycleChanged>()),
          ),
        );
      });
    }

    for (final (description, initialState, shouldResume) in [
      (
        'pauses and resumes a playing editor preview',
        const VideoEditorMainState(isPlaying: true),
        true,
      ),
      (
        'leaves a user-paused editor preview paused',
        const VideoEditorMainState(),
        false,
      ),
      (
        'does not release an existing external pause',
        const VideoEditorMainState(
          isPlaying: true,
          isExternalPauseRequested: true,
        ),
        false,
      ),
    ]) {
      testWidgets(description, (tester) async {
        final editorBloc = _MockVideoEditorMainBloc();
        when(() => editorBloc.state).thenReturn(initialState);
        when(() => editorBloc.isClosed).thenReturn(false);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              videosRepositoryProvider.overrideWithValue(mockVideosRepository),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    onPressed: () => unawaited(
                      showCameraTipsSheet(
                        context,
                        videosRepository: ref.read(videosRepositoryProvider),
                        tipsContext: CameraTipsContext.editorMain,
                        editorMainBloc: editorBloc,
                      ),
                    ),
                    child: const Text('Open Editor Tips'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Open Editor Tips'));
        await tester.pumpAndSettle();

        final sheetTitle = find.text(l10n.cameraTipsSheetTitle);
        expect(sheetTitle, findsOneWidget);
        void pausePlayback() => editorBloc.add(
          const VideoEditorExternalPauseRequested(isPaused: true),
        );
        void resumePlayback() => editorBloc.add(
          const VideoEditorExternalPauseRequested(isPaused: false),
        );

        if (shouldResume) {
          verify(pausePlayback).called(1);
          verifyNever(resumePlayback);
        } else {
          verifyNever(pausePlayback);
        }

        Navigator.of(tester.element(sheetTitle)).pop();
        await tester.pumpAndSettle();

        if (shouldResume) {
          verify(resumePlayback).called(1);
        } else {
          verifyNever(resumePlayback);
        }
      });
    }
  });
}
