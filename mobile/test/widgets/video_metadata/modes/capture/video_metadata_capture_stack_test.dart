import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' as models;
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_editor/video_render_failure_reason.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_arrival.dart';
import 'package:openvine/widgets/editor_metadata_flight/editor_metadata_flight.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_app_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_clip_preview.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_preview_thumbnail.dart';
import 'package:openvine/widgets/video_metadata/modes/capture/video_metadata_capture_stack.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_render_failure_banner.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

import '../../../../helpers/editor_metadata_flight.dart';
import '../../../../helpers/test_provider_overrides.dart';

void main() {
  group(VideoMetadataCaptureStack, () {
    late DivineVideoClip testClip;

    setUp(() {
      testClip = DivineVideoClip(
        id: 'test-clip',
        video: EditorVideo.file('test.mp4'),
        duration: const Duration(seconds: 10),
        recordedAt: DateTime.now(),
        thumbnailPath: 'test_thumbnail.jpg',
        targetAspectRatio: models.AspectRatio.square,
        originalAspectRatio: 9 / 16,
      );
    });

    Widget buildWidget({
      TextScaler textScaler = TextScaler.noScaling,
      EdgeInsets viewInsets = EdgeInsets.zero,
      VideoEditorProviderState? state,
      ClipManagerState? timeline,
      VoidCallback? onPost,
      Future<DivineVideoClip> Function()? render,
      EditorMetadataFlight? flight,
    }) {
      const stack = VideoMetadataCaptureStack();
      return ProviderScope(
        overrides: [
          authServiceProvider.overrideWithValue(createMockAuthService()),
          isFeatureEnabledProvider(FeatureFlag.publishingIdeas)
              .overrideWithValue(false),
          isFeatureEnabledProvider(FeatureFlag.videoSeries)
              .overrideWithValue(false),
          clipManagerProvider.overrideWith(
            () => _MockClipManagerNotifier(
              timeline ?? ClipManagerState(clips: [testClip]),
            ),
          ),
          videoEditorProvider.overrideWith(
            () => _MockVideoEditorNotifier(
              state ?? VideoEditorProviderState(),
              onPost,
              render,
            ),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: ThemeData(platform: TargetPlatform.iOS),
          builder: (context, child) {
            final mediaQuery = MediaQuery.of(context);
            return MediaQuery(
              data: mediaQuery.copyWith(
                textScaler: textScaler,
                viewInsets: viewInsets,
              ),
              child: child!,
            );
          },
          home: flight == null
              ? stack
              : EditorMetadataFlightScope(flight: flight, child: stack),
        ),
      );
    }

    testWidgets('renders $VideoMetadataCaptureStack', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataCaptureStack), findsOneWidget);
    });

    group('opened out of the editor', () {
      const video = Rect.fromLTWH(200, 0, 400, 400);

      double opacityOf(WidgetTester tester, Finder part) => tester
          .widgetList<FadeTransition>(
            find.ancestor(
              of: part,
              matching: find.descendant(
                of: find.byType(VideoMetadataCaptureStack),
                matching: find.byType(FadeTransition),
              ),
            ),
          )
          .fold(1, (product, fade) => product * fade.opacity.value);

      testWidgets('lets the editor through until its video is the cover', (
        tester,
      ) async {
        final route = AnimationController(vsync: tester);
        addTearDown(route.dispose);
        final flight = testEditorMetadataFlight(
          route: route,
          canvasFrame: video,
        );
        addTearDown(flight.dispose);
        await tester.pumpWidget(buildWidget(flight: flight));
        Color? background() => tester
            .widget<Scaffold>(find.byType(Scaffold).first)
            .backgroundColor;
        final parts = [
          find.byType(VideoMetadataCaptureAppBar),
          find.byType(VideoMetadataCapturePreviewThumbnail),
          find.byType(VideoMetadataFormFields),
          find.byType(VideoMetadataCaptureBottomBar),
        ];

        expect(background()?.a, equals(0));
        for (final part in parts) {
          expect(opacityOf(tester, part), equals(0), reason: '$part');
        }

        route.value = 1;
        flight.cover();
        await tester.pump();

        expect(background()?.a, equals(1));
        for (final part in parts) {
          expect(opacityOf(tester, part), equals(1), reason: '$part');
        }
      });

      testWidgets('lands the video on the cover', (tester) async {
        final route = AnimationController(vsync: tester);
        addTearDown(route.dispose);
        final flight = testEditorMetadataFlight(
          route: route,
          canvasFrame: video,
        );
        addTearDown(flight.dispose);
        await tester.pumpWidget(buildWidget(flight: flight));
        expect(flight.frame?.outerRect, equals(video));

        route.value = 1;
        flight.cover();
        await tester.pump();

        final cover = tester.getRect(
          find.descendant(
            of: find.byType(VideoMetadataCaptureClipPreview),
            matching: find.byType(EditorMetadataCoverTarget),
          ),
        );
        expect(cover.width, lessThan(video.width));
        expect(flight.frame?.outerRect, equals(cover));
      });
    });

    testWidgets('renders $VideoMetadataCaptureAppBar', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataCaptureAppBar), findsOneWidget);
    });

    testWidgets('renders $VideoMetadataCaptureClipPreview', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataCaptureClipPreview), findsOneWidget);
    });

    testWidgets('renders $VideoMetadataFormFields', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataFormFields), findsOneWidget);
    });

    testWidgets(
      'explains a render that failed out of storage below the preview '
      '(#7125)',
      (tester) async {
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorProviderState(
              renderFailed: true,
              renderFailureReason: VideoRenderFailureReason.insufficientStorage,
            ),
          ),
        );

        expect(find.byType(VideoMetadataRenderFailureBanner), findsOneWidget);
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).publishErrorLowStorage,
          ),
          findsOneWidget,
          reason:
              'the stack must mount the banner, or an out-of-storage user '
              'only reads "Generation failed"',
        );
        expect(
          tester.takeException(),
          isNull,
          reason:
              'the copy lives outside the 112px card, so nothing wraps '
              'past it',
        );
      },
    );

    testWidgets('renders $VideoMetadataCaptureBottomBar', (tester) async {
      await tester.pumpWidget(buildWidget());

      expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
    });

    for (final withTag in [false, true]) {
      testWidgets(
        'checks later metadata before enabling Post (shared tag: $withTag)',
        (tester) async {
          final clip = testClip.copyWith(duration: const Duration(seconds: 12));
          await tester.pumpWidget(
            buildWidget(
              state: VideoEditorProviderState(
                finalRenderedClip: clip,
                tags: withTag ? {'cat'} : {},
                seriesParts: {
                  1: VideoSeriesPartDetails(
                    description: 'x' * (withTag ? 65534 : 65537),
                  ),
                },
              ),
              timeline: ClipManagerState(
                clips: [clip],
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              ),
            ),
          );
          final l10n = lookupAppLocalizations(const Locale('en'));
          final post = tester.widget<DivineButton>(
            find.widgetWithText(DivineButton, l10n.videoMetadataPostButton),
          );
          expect(post.onPressed, isNull);
          expect(
            find.text(l10n.videoMetadataLimitReachedWarning),
            findsOneWidget,
          );
        },
      );
    }

    testWidgets('checks later metadata only for remaining episodes', (
      tester,
    ) async {
      final clip = testClip.copyWith(duration: const Duration(seconds: 12));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            finalRenderedClip: clip,
            title: 'x' * 65537,
            tags: {'cat'},
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
            seriesParts: {
              1: VideoSeriesPartDetails(description: 'x' * 65533),
              2: VideoSeriesPartDetails(description: 'x' * 65537),
            },
          ),
          timeline: ClipManagerState(
            clips: [clip],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
        ),
      );
      final l10n = lookupAppLocalizations(const Locale('en'));
      final post = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, l10n.videoMetadataPostButton),
      );
      expect(post.onPressed, isNotNull);
      expect(find.text(l10n.videoMetadataLimitReachedWarning), findsNothing);
    });

    for (final (seconds, posted) in [(0, 0), (6, 0), (6, 1), (8, 1)]) {
      testWidgets(
        'retries a ${seconds}s render of 12s with $posted posted',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final full = testClip.copyWith(duration: const Duration(seconds: 12));
          var renders = 0;
          var posts = 0;
          await tester.pumpWidget(
            buildWidget(
              state: VideoEditorProviderState(
                finalRenderedClip: testClip.copyWith(
                  duration: Duration(seconds: seconds),
                ),
                seriesPartsPublished: posted,
                seriesPublishedUntil: posted == 0
                    ? null
                    : const Duration(seconds: 6),
              ),
              timeline: ClipManagerState(
                clips: [full],
                maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
              ),
              render: () async {
                renders++;
                return full;
              },
              onPost: () => posts++,
            ),
          );

          expect(find.text(l10n.seriesManageEpisodesEmpty), findsNothing);
          expect(find.text(l10n.videoMetadataGenerationFailed), findsOneWidget);
          expect(find.byType(VideoMetadataCaptureBottomBar), findsNothing);
          await tester.tap(find.widgetWithText(DivineButton, l10n.commonRetry));
          await tester.pump();
          expect(renders, 1);
          expect(posts, 0);
          final form = tester.widget<VideoMetadataFormFields>(
            find.byType(VideoMetadataFormFields),
          );
          expect(form.seriesPartIndex, posted);
          expect(find.byType(VideoMetadataCaptureBottomBar), findsOneWidget);
        },
      );
    }

    testWidgets('announces an incomplete render of a 60s recording', (
      tester,
    ) async {
      final announcements = <String>[];
      final messenger = tester.binding.defaultBinaryMessenger
        ..setMockDecodedMessageHandler<Object?>(SystemChannels.accessibility, (
          message,
        ) async {
          if (message case {
            'type': 'announce',
            'data': {'message': final String text},
          }) {
            announcements.add(text);
          }
          return null;
        });
      addTearDown(
        () => messenger.setMockDecodedMessageHandler<Object?>(
          SystemChannels.accessibility,
          null,
        ),
      );

      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            finalRenderedClip: testClip.copyWith(
              duration: const Duration(seconds: 6),
            ),
          ),
          timeline: ClipManagerState(
            clips: [testClip.copyWith(duration: const Duration(seconds: 12))],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
        ),
      );
      await tester.pump();

      expect(announcements, [
        lookupAppLocalizations(
          const Locale('en'),
        ).videoMetadataGenerationFailed,
      ]);
    });

    testWidgets('only offers Back after the last unposted clip is removed', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final posted = testClip.copyWith(duration: const Duration(seconds: 6));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            finalRenderedClip: posted,
            seriesPartsPublished: 1,
            seriesPublishedUntil: posted.duration,
          ),
          timeline: ClipManagerState(
            clips: [posted],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
        ),
      );

      expect(find.text(l10n.seriesManageEpisodesEmpty), findsOneWidget);
      expect(find.byType(VideoMetadataFormFields), findsNothing);
      expect(find.byType(VideoMetadataCaptureClipPreview), findsNothing);
      expect(find.byType(VideoMetadataCaptureBottomBar), findsNothing);
      final back = tester.widget<DivineIconButton>(
        find.byType(DivineIconButton),
      );
      expect(
        back.semanticLabel,
        l10n.videoMetadataClosePostDetailsSemanticLabel,
      );
      expect(back.onPressed, isNotNull);
    });

    testWidgets('keeps membership retry for a last frame rounded down', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final full = testClip.copyWith(duration: const Duration(seconds: 12));
      const encoded = Duration(milliseconds: 11990);
      var posts = 0;
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            finalRenderedClip: full.copyWith(duration: encoded),
            seriesPartsPublished: 1,
            seriesPublishedUntil: encoded,
            seriesEpisodeNotAdded: '34236:${'a' * 64}:second',
          ),
          timeline: ClipManagerState(
            clips: [full],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
          onPost: () => posts++,
        ),
      );
      expect(find.text(l10n.videoMetadataGenerationFailed), findsNothing);
      expect(find.text(l10n.publishErrorSeriesEpisodeNotAdded), findsOneWidget);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();
      expect(posts, 1);
    });

    testWidgets('only retries membership when the final episode is up', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final clip = testClip.copyWith(duration: const Duration(seconds: 12));
      var posts = 0;
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            finalRenderedClip: clip,
            seriesPartsPublished: 1,
            seriesPublishedUntil: clip.duration,
            seriesEpisodeNotAdded: '34236:${'a' * 64}:second',
          ),
          timeline: ClipManagerState(
            clips: [clip],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
          onPost: () => posts++,
        ),
      );
      expect(find.byType(VideoMetadataFormFields), findsNothing);
      expect(find.byType(VideoMetadataCaptureClipPreview), findsNothing);
      expect(find.byType(DivineEpisodeThumb), findsNothing);
      expect(find.text(l10n.publishErrorSeriesEpisodeNotAdded), findsOneWidget);
      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();
      expect(posts, 1);
    });

    testWidgets('keeps the next episode editable when a prior append failed', (
      tester,
    ) async {
      final clip = testClip.copyWith(duration: const Duration(seconds: 12));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            seriesPublishedUntil: const Duration(seconds: 6),
            seriesEpisodeNotAdded: '34236:${'a' * 64}:first',
          ),
          timeline: ClipManagerState(
            clips: [clip],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
          ),
        ),
      );
      expect(
        tester
            .widget<VideoMetadataFormFields>(
              find.byType(VideoMetadataFormFields),
            )
            .seriesPartIndex,
        1,
      );
      expect(find.byType(VideoMetadataCaptureClipPreview), findsOneWidget);
    });

    testWidgets('a cut in a posted part does not renumber the next form', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            seriesPartsPublished: 1,
            seriesPublishedUntil: const Duration(seconds: 6),
          ),
          timeline: ClipManagerState(
            clips: [testClip.copyWith(duration: const Duration(seconds: 12))],
            maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
            seriesCuts: const [Duration(seconds: 3), Duration(seconds: 6)],
          ),
        ),
      );
      expect(
        find.text(
          '${l10n.videoMetadataSeriesEpisodeLabel('2', '2')} · 0:06–0:12',
          findRichText: true,
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<VideoMetadataFormFields>(
              find.byType(VideoMetadataFormFields),
            )
            .seriesPartIndex,
        1,
      );
    });

    testWidgets('uses correct background color', (tester) async {
      await tester.pumpWidget(buildWidget());

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, equals(VineTheme.surfaceContainerHigh));
    });

    testWidgets('body scroll dismisses the keyboard', (tester) async {
      await tester.pumpWidget(buildWidget());

      final scrollView = tester.widget<CustomScrollView>(
        find.byType(CustomScrollView),
      );
      expect(
        scrollView.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.onDrag,
      );
    });

    testWidgets('a drag notification from the description dismisses keyboard', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(402, 874));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        buildWidget(
          textScaler: const TextScaler.linear(1.35),
          viewInsets: const EdgeInsets.only(bottom: 336),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      final description = find.byWidgetPredicate(
        (widget) =>
            widget is DivineTextField && widget.labelText == 'Description',
      );
      await tester.enterText(
        description,
        List.generate(40, (index) => 'description line $index').join('\n'),
      );
      await tester.pump(const Duration(seconds: 1));

      final descriptionField = tester.widget<DivineTextField>(description);
      expect(descriptionField.focusNode?.hasFocus, isTrue);

      final editable = find.descendant(
        of: description,
        matching: find.byType(EditableText),
      );
      final outerScrollable = tester.state<ScrollableState>(
        find.byType(Scrollable).first,
      );
      final initialOffset = outerScrollable.position.pixels;

      final editableContext = tester.element(editable);
      final descriptionScrollable = tester.state<ScrollableState>(
        find.descendant(of: description, matching: find.byType(Scrollable)),
      );
      ScrollUpdateNotification(
        metrics: descriptionScrollable.position,
        context: editableContext,
        scrollDelta: 10,
        dragDetails: DragUpdateDetails(
          globalPosition: Offset.zero,
          delta: const Offset(0, -10),
        ),
      ).dispatch(editableContext);
      await tester.pump();

      // The description consumes this drag to scroll its own text. Dismissing
      // the keyboard is intentional: it restores the viewport so the next
      // page drag can reach Tags and the remaining metadata controls.
      expect(outerScrollable.position.pixels, initialOffset);
      expect(descriptionField.focusNode?.hasFocus, isFalse);
    });
  });
}

class _MockClipManagerNotifier extends ClipManagerNotifier {
  _MockClipManagerNotifier(this._timeline);

  final ClipManagerState _timeline;

  @override
  ClipManagerState build() => _timeline;
}

class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._state, this.onPost, this.render);

  final Future<DivineVideoClip> Function()? render;

  @override
  void invalidateFinalRenderedClip() {
    state = state.copyWith(clearFinalRenderedClip: true);
  }

  @override
  Future<void> startRenderVideo() async {
    if (state.finalRenderedClip != null) return;
    final clip = await render!();
    state = state.copyWith(finalRenderedClip: clip);
  }

  final VoidCallback? onPost;

  @override
  Future<void> createRequestedSeries() async {}

  @override
  Future<void> postVideo(BuildContext context) async => onPost?.call();

  final VideoEditorProviderState _state;

  @override
  VideoEditorProviderState build() => _state;
}
