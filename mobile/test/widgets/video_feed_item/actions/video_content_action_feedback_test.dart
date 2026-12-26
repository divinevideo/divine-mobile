// ABOUTME: Tests the shared feedback for per-video content actions.
// ABOUTME: Runs each result against a real VineBottomSheet on a real navigator.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_content_actions/video_content_actions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/widgets/video_feed_item/actions/video_content_action_feedback.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../helpers/test_provider_overrides.dart';

class _MockVideoContentActionsBloc
    extends MockBloc<VideoContentActionsEvent, VideoContentActionsState>
    implements VideoContentActionsBloc {}

const _sheetBodyText = 'sheet body';

/// Opens a [VineBottomSheet] whose body is built by [body] and returns once it
/// has settled. [body] receives a context inside the sheet route.
Future<void> _pumpOpenSheet(
  WidgetTester tester, {
  required Widget Function(BuildContext sheetContext) body,
}) async {
  late BuildContext opener;
  await tester.pumpWidget(
    testMaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) {
            opener = context;
            return const SizedBox();
          },
        ),
      ),
    ),
  );
  unawaited(
    VineBottomSheet.show<void>(
      context: opener,
      body: Builder(builder: body),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('showVideoContentActionFeedback', () {
    late BuildContext sheetContext;

    Future<void> pumpSheet(WidgetTester tester) => _pumpOpenSheet(
      tester,
      body: (context) {
        sheetContext = context;
        return const Text(_sheetBodyText);
      },
    );

    testWidgets('closes the sheet, then confirms a successful save', (
      tester,
    ) async {
      await pumpSheet(tester);
      expect(find.text(_sheetBodyText), findsOneWidget);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentSaveResult(succeeded: true),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareAddedToBookmarks), findsOneWidget);
    });

    testWidgets('names the network when a save timed out', (tester) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentSaveResult(
          succeeded: false,
          failure: BookmarkToggleFailure.timedOut,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.profileSetupNoRelaysConnected), findsOneWidget);
    });

    testWidgets('names the library a clip was saved to', (tester) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentClipImportResult(succeeded: true, libraryTitle: 'x'),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareSheetSavedClipToClips('x')), findsOneWidget);
    });

    testWidgets('copies the event ID and confirms it', (tester) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentCopiedToClipboard(
          kind: VideoContentCopiedKind.eventId,
          text: 'nevent1synthetic',
        ),
      );
      await tester.pumpAndSettle();

      expect(copied, equals(['nevent1synthetic']));
      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareCopiedEventId), findsOneWidget);
    });

    testWidgets('reports a copy the platform refused instead of confirming', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(code: 'unavailable');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentCopiedToClipboard(
          kind: VideoContentCopiedKind.eventJson,
          text: '{}',
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareCopiedEventJson), findsNothing);
      expect(find.text(l10n.shareActionFailed), findsOneWidget);
    });

    testWidgets('says the creator does not allow remixes', (tester) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentRemixRefused(consent: RemixConsent.blocked),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.remixBlockedByCreator), findsOneWidget);
    });

    testWidgets('asks to retry when consent could not be checked', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentRemixRefused(consent: RemixConsent.unknown),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.remixConsentCheckFailed), findsOneWidget);
    });

    testWidgets('explains a missing camera proof in a sheet of its own', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentCameraProofRefused(couldNotCheck: false),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.byType(DivineSnackbarContainer), findsNothing);
      expect(find.text(l10n.remixNoCameraProofTitle), findsOneWidget);
      expect(find.text(l10n.remixNoCameraProofBody), findsOneWidget);

      await tester.tap(find.text(l10n.profileSetupGotItButton));
      await tester.pumpAndSettle();

      expect(find.byType(VineBottomSheetPrompt), findsNothing);
    });

    testWidgets('asks to retry when the camera proof could not be checked', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentCameraProofRefused(couldNotCheck: true),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.dmClipCheckUnavailable), findsOneWidget);
    });

    testWidgets('says a remix that could not start can be retried', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(sheetContext, VideoContentRemixFailed());
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.remixStartFailed), findsOneWidget);
      expect(find.text(l10n.shareSheetAddToClipsFailed), findsNothing);
    });

    testWidgets('keeps the Add to clips copy for a failed Add to clips', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentClipImportResult(succeeded: false),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.shareSheetAddToClipsFailed), findsOneWidget);
      expect(find.text(l10n.remixStartFailed), findsNothing);
    });

    testWidgets('leaves the sheet open and silent for a remix that is ready', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentRemixReady(
          clip: DivineVideoClip(
            id: 'remix-clip',
            video: EditorVideo.file('/tmp/remix.mp4'),
            duration: const Duration(seconds: 6),
            recordedAt: DateTime.utc(2026),
            targetAspectRatio: .square,
            originalAspectRatio: 1,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('closes the sheet before reporting a failed action', (
      tester,
    ) async {
      await pumpSheet(tester);

      showVideoContentActionFeedback(
        sheetContext,
        VideoContentActionFailure(),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareActionFailed), findsOneWidget);
    });
  });

  group(VideoContentActionsFeedbackListener, () {
    late _MockVideoContentActionsBloc bloc;

    setUp(() => bloc = _MockVideoContentActionsBloc());

    testWidgets('reports a result the bloc emits', (tester) async {
      final results = StreamController<VideoContentActionsState>();
      addTearDown(results.close);
      whenListen(
        bloc,
        results.stream,
        initialState: const VideoContentActionsState(),
      );
      await _pumpOpenSheet(
        tester,
        body: (_) => BlocProvider<VideoContentActionsBloc>.value(
          value: bloc,
          child: const VideoContentActionsFeedbackListener(
            child: Text(_sheetBodyText),
          ),
        ),
      );

      results.add(
        VideoContentActionsState(
          actionResult: VideoContentSaveResult(succeeded: true, removed: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(_sheetBodyText), findsNothing);
      expect(find.text(l10n.shareRemovedFromBookmarks), findsOneWidget);
    });

    testWidgets('leaves a route pushed over the sheet open', (tester) async {
      const coverText = 'covering route';
      final results = StreamController<VideoContentActionsState>();
      addTearDown(results.close);
      whenListen(
        bloc,
        results.stream,
        initialState: const VideoContentActionsState(),
      );
      late BuildContext sheetContext;
      await _pumpOpenSheet(
        tester,
        body: (context) {
          sheetContext = context;
          return BlocProvider<VideoContentActionsBloc>.value(
            value: bloc,
            child: const VideoContentActionsFeedbackListener(
              child: Text(_sheetBodyText),
            ),
          );
        },
      );
      Navigator.of(sheetContext).push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text(coverText)),
        ),
      );
      await tester.pumpAndSettle();

      results.add(
        VideoContentActionsState(
          actionResult: VideoContentSaveResult(succeeded: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(coverText), findsOneWidget);
      expect(find.text(l10n.shareAddedToBookmarks), findsNothing);
    });

    group('with keepBookmarkResultsOpen', () {
      late StreamController<VideoContentActionsState> results;

      Future<void> pumpListener(WidgetTester tester) async {
        results = StreamController<VideoContentActionsState>();
        addTearDown(results.close);
        whenListen(
          bloc,
          results.stream,
          initialState: const VideoContentActionsState(),
        );
        await _pumpOpenSheet(
          tester,
          body: (_) => BlocProvider<VideoContentActionsBloc>.value(
            value: bloc,
            child: const VideoContentActionsFeedbackListener(
              keepBookmarkResultsOpen: true,
              child: Text(_sheetBodyText),
            ),
          ),
        );
      }

      testWidgets('leaves the sheet open and silent for a bookmark result', (
        tester,
      ) async {
        await pumpListener(tester);

        results.add(
          VideoContentActionsState(
            actionResult: VideoContentSaveResult(succeeded: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(_sheetBodyText), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
      });

      testWidgets('still closes the sheet to report any other result', (
        tester,
      ) async {
        await pumpListener(tester);

        results.add(
          VideoContentActionsState(actionResult: VideoContentActionFailure()),
        );
        await tester.pumpAndSettle();

        expect(find.text(_sheetBodyText), findsNothing);
        expect(find.text(l10n.shareActionFailed), findsOneWidget);
      });
    });
  });

  group(VideoContentSaveFeedback, () {
    late _MockVideoContentActionsBloc bloc;

    setUp(() => bloc = _MockVideoContentActionsBloc());

    Future<void> pumpFeedback(
      WidgetTester tester,
      VideoContentActionResult result,
    ) async {
      whenListen(
        bloc,
        const Stream<VideoContentActionsState>.empty(),
        initialState: VideoContentActionsState(actionResult: result),
      );
      await tester.pumpWidget(
        testMaterialApp(
          home: Scaffold(
            body: BlocProvider<VideoContentActionsBloc>.value(
              value: bloc,
              child: const VideoContentSaveFeedback(),
            ),
          ),
        ),
      );
    }

    testWidgets('shows a failed save as an error banner', (tester) async {
      await pumpFeedback(tester, VideoContentSaveResult(succeeded: false));

      expect(find.text(l10n.shareFailedToAddBookmark), findsOneWidget);
      expect(
        tester
            .widget<DivineSnackbarContainer>(
              find.byType(DivineSnackbarContainer),
            )
            .error,
        isTrue,
      );
    });

    testWidgets('shows nothing for a result that is not a bookmark', (
      tester,
    ) async {
      await pumpFeedback(tester, VideoContentActionFailure());

      expect(find.byType(DivineSnackbarContainer), findsNothing);
    });
  });

  group('requestAddToClips', () {
    late _MockVideoContentActionsBloc bloc;

    setUpAll(
      () => registerFallbackValue(const VideoContentSaveRequested()),
    );

    setUp(() {
      bloc = _MockVideoContentActionsBloc();
      when(() => bloc.state).thenReturn(const VideoContentActionsState());
      when(() => bloc.defaultClipTitle).thenReturn('Default title');
    });

    Future<void> pumpSheetAndRequest(WidgetTester tester) async {
      await _pumpOpenSheet(
        tester,
        body: (_) => BlocProvider<VideoContentActionsBloc>.value(
          value: bloc,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => requestAddToClips(context),
              child: const Text(_sheetBodyText),
            ),
          ),
        ),
      );
      await tester.tap(find.text(_sheetBodyText));
      await tester.pumpAndSettle();
    }

    testWidgets('prompts with the default title and adds the chosen one', (
      tester,
    ) async {
      await pumpSheetAndRequest(tester);

      expect(find.text('Default title'), findsOneWidget);
      await tester.tap(find.text(l10n.shareSheetSaveClip));
      await tester.pumpAndSettle();

      verify(
        () => bloc.add(
          const VideoContentAddToClipsRequested(libraryTitle: 'Default title'),
        ),
      ).called(1);
    });

    testWidgets('adds nothing when the prompt is cancelled', (tester) async {
      await pumpSheetAndRequest(tester);

      await tester.tap(find.text(l10n.commonCancel));
      await tester.pumpAndSettle();

      verifyNever(() => bloc.add(any()));
    });
  });
}
