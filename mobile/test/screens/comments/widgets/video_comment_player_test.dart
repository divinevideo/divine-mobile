import 'dart:async';
import 'dart:ui' show SemanticsRole;

import 'package:divine_ui/divine_ui.dart';
import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/comments/widgets/video_comment_player.dart';
import 'package:openvine/widgets/video_feed_item/center_playback_control.dart';
import 'package:visibility_detector/visibility_detector.dart';

void main() {
  // Records the native method invocations the widget drives through
  // divine_video_player, so tests can assert the migrated controller wiring
  // (create/play/pause/dispose) without a real native player.
  final methodCalls = <String>[];
  final setClipsArguments = <Map<Object?, Object?>>[];

  // Per-created-player event streams keyed by native player id. Emitting to a
  // stream drives that controller's stateStream, letting tests simulate a
  // "playing" state without a real native player.
  late Map<int, StreamController<Map<Object?, Object?>>> playerEvents;
  final installedMethodChannels = <String>{};
  final installedEventChannels = <String>{};

  // When true, the mocked native `play` call throws, exercising the widget's
  // start-playback error path.
  var failNextPlay = false;

  // When true, the native player reports a Mac host that waits for Play.
  var requiresExplicitPlayback = false;
  Completer<void>? pendingClips;

  void installPlayerChannels(int id) {
    final methodChannel = 'divine_video_player/player_$id';
    final eventChannel = 'divine_video_player/player_$id/events';
    installedMethodChannels.add(methodChannel);
    installedEventChannels.add(eventChannel);

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(MethodChannel(methodChannel), (call) async {
          methodCalls.add(call.method);
          if (call.method == 'setClips') {
            await pendingClips?.future;
            setClipsArguments.add(
              call.arguments! as Map<Object?, Object?>,
            );
          }
          if (call.method == 'play' && failNextPlay) {
            throw PlatformException(code: 'PLAY_FAILED');
          }
          return null;
        });

    final events = StreamController<Map<Object?, Object?>>.broadcast();
    playerEvents[id] = events;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockStreamHandler(
          EventChannel(eventChannel),
          MockStreamHandler.inline(
            onListen: (arguments, sink) {
              events.stream.listen(sink.success, onDone: sink.endOfStream);
            },
          ),
        );
  }

  setUp(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    methodCalls.clear();
    setClipsArguments.clear();
    playerEvents = {};
    installedMethodChannels.clear();
    installedEventChannels.clear();
    failNextPlay = false;
    requiresExplicitPlayback = false;
    pendingClips = null;
    DivineVideoPlayerController.resetIdCounterForTesting();

    // The global channel dynamically mocks each per-player channel on `create`,
    // so tests that create more than one controller (e.g. retry after a failed
    // play) still route to a live handler.
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('divine_video_player'), (
          call,
        ) async {
          methodCalls.add(call.method);
          if (call.method == 'create') {
            final arguments = call.arguments! as Map<Object?, Object?>;
            installPlayerChannels(arguments['id']! as int);
            return <String, Object?>{
              'textureId': 1,
              'requiresExplicitPlayback': requiresExplicitPlayback,
            };
          }
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('divine_video_player'),
          null,
        );
    for (final channel in installedMethodChannels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(channel), null);
    }
    for (final channel in installedEventChannels) {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockStreamHandler(EventChannel(channel), null);
    }
    for (final events in playerEvents.values) {
      unawaited(events.close());
    }
    // Restore the foreground lifecycle so a test that backgrounds the app
    // doesn't leak a paused state into the next test's playback guard.
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
  });

  Widget buildPlayer({VoidCallback? onOpenVideo}) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: VideoCommentPlayer(
          videoUrl: 'https://media.divine.video/comment-video.mp4',
          onOpenVideo: onOpenVideo,
        ),
      ),
    );
  }

  // Flushes the async initialize→setSource→…→play chain that runs over the
  // mocked platform channels after a tap.
  Future<void> startPlayback(WidgetTester tester) async {
    await tester.tap(find.byType(VideoCommentPlayer));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  group('renders', () {
    testWidgets('clips to the provided border radius', (tester) async {
      const borderRadius = BorderRadius.all(Radius.circular(12));

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoCommentPlayer(
              videoUrl: 'https://media.divine.video/comment-video.mp4',
              borderRadius: borderRadius,
            ),
          ),
        ),
      );

      final clip = tester.widget<ClipRRect>(
        find.ancestor(
          of: find.byType(VisibilityDetector),
          matching: find.byType(ClipRRect),
        ),
      );
      expect(clip.borderRadius, borderRadius);
    });

    testWidgets('opens the full video page from the inline comment player', (
      tester,
    ) async {
      var opened = false;

      await tester.pumpWidget(buildPlayer(onOpenVideo: () => opened = true));

      expect(find.byType(VideoCommentPlayer), findsOneWidget);
      await tester.tap(find.byType(DivineIconButton));
      await tester.pump();

      expect(opened, isTrue);
    });

    testWidgets('announces the video as a button that plays and pauses it', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      pendingClips = Completer<void>();
      await tester.pumpWidget(buildPlayer(onOpenVideo: () {}));

      final play = find.semantics.byLabel(l10n.subtitleEditorPlayPreview);
      expect(
        play,
        isSemantics(
          label: l10n.subtitleEditorPlayPreview,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      tester.semantics.tap(play);
      await tester.pump();
      expect(
        play,
        isSemantics(
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
      expect(
        find.semantics.byPredicate(
          (node) => node.role == SemanticsRole.loadingSpinner,
        ),
        findsNothing,
      );

      pendingClips!.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      playerEvents[0]!.add(<Object?, Object?>{'status': 'playing'});
      await tester.pump();

      expect(
        find.semantics.byLabel(l10n.subtitleEditorPausePreview),
        isSemantics(
          label: l10n.subtitleEditorPausePreview,
          isButton: true,
          hasEnabledState: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
      final controls = find.byType(DivineIconButton);
      expect(controls, findsNWidgets(2));
      for (final control in controls.evaluate()) {
        final button = control.widget as DivineIconButton;
        expect(
          find.semantics.byLabel(button.semanticLabel!),
          isSemantics(isButton: true, hasTapAction: true),
        );
      }
    });

    testWidgets('renders a $DivineVideoPlayer surface', (tester) async {
      await tester.pumpWidget(buildPlayer());

      expect(find.byType(DivineVideoPlayer), findsOneWidget);
    });
  });

  group('playback lifecycle', () {
    for (final explicit in [false, true]) {
      final hosts = explicit
          ? const TargetPlatformVariant({TargetPlatform.iOS})
          : const TargetPlatformVariant({
              TargetPlatform.iOS,
              TargetPlatform.android,
            });

      testWidgets(
        'an inactive window during playback (explicit Play: $explicit)',
        (tester) async {
          requiresExplicitPlayback = explicit;
          await tester.pumpWidget(buildPlayer());
          await startPlayback(tester);
          expect(methodCalls, contains('play'));
          playerEvents[0]!.add(<Object?, Object?>{'status': 'playing'});
          await tester.pump();
          methodCalls.clear();

          // Android can lose window focus without an Activity pause or resume.
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.inactive,
          );
          await tester.pump();
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          await tester.pump();
          expect(
            methodCalls.where((m) => m == 'pause'),
            hasLength(explicit ? 1 : 0),
          );
          expect(methodCalls, isNot(contains('play')));
        },
        variant: hosts,
      );

      for (final completeWhileInactive in [true, false]) {
        testWidgets(
          'source loading across an inactive interruption '
          '(explicit Play: $explicit, '
          'complete while inactive: $completeWhileInactive)',
          (tester) async {
            requiresExplicitPlayback = explicit;
            pendingClips = Completer<void>();
            await tester.pumpWidget(buildPlayer());
            await startPlayback(tester);
            expect(methodCalls, contains('setClips'));
            expect(methodCalls, isNot(contains('play')));

            tester.binding.handleAppLifecycleStateChanged(
              AppLifecycleState.inactive,
            );
            if (!completeWhileInactive) {
              tester.binding.handleAppLifecycleStateChanged(
                AppLifecycleState.resumed,
              );
            }
            pendingClips!.complete();
            await tester.pump();
            expect(
              methodCalls.where((m) => m == 'play'),
              hasLength(explicit ? 0 : 1),
            );
            expect(
              DivineVideoPlayerController.liveControllerCount,
              explicit ? 0 : 1,
            );
          },
          variant: hosts,
        );
      }
    }

    for (final state in [AppLifecycleState.hidden, AppLifecycleState.paused]) {
      testWidgets('does not finish starting a comment while ${state.name}', (
        tester,
      ) async {
        pendingClips = Completer<void>();
        await tester.pumpWidget(buildPlayer());
        await startPlayback(tester);
        expect(methodCalls, contains('setClips'));
        tester.binding.handleAppLifecycleStateChanged(state);
        pendingClips!.complete();
        await tester.pump();
        expect(methodCalls, isNot(contains('play')));
        expect(DivineVideoPlayerController.liveControllerCount, 0);
      });
    }

    testWidgets('creates and plays a Divine controller when tapped', (
      tester,
    ) async {
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);

      expect(
        methodCalls,
        containsAll(<String>['create', 'setClips', 'setLooping', 'play']),
      );
      final clips = setClipsArguments.single['clips']! as List<Object?>;
      final clip = clips.single! as Map<Object?, Object?>;
      expect(clip['trimToCommonTrackEnd'], isTrue);
    });

    testWidgets('disposes the native controller when unmounted', (
      tester,
    ) async {
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);
      expect(DivineVideoPlayerController.liveControllerCount, 1);

      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SizedBox(),
        ),
      );
      await tester.pump();

      // dispose() drops the controller from the live registry synchronously.
      expect(DivineVideoPlayerController.liveControllerCount, 0);
    });

    testWidgets('pauses playback when the app is backgrounded', (tester) async {
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);

      methodCalls.clear();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(methodCalls, contains('pause'));
    });

    testWidgets('recovers from a failed play() and starts a fresh controller', (
      tester,
    ) async {
      await tester.pumpWidget(buildPlayer());

      failNextPlay = true;
      await startPlayback(tester);

      // The failed controller is torn down (dropped from the live registry) and
      // its references cleared, so no controller lingers.
      expect(DivineVideoPlayerController.liveControllerCount, 0);

      // A second tap must build a brand-new controller instead of calling into
      // the disposed one (which would throw StateError from the package guard).
      failNextPlay = false;
      final createsBefore = methodCalls.where((m) => m == 'create').length;
      await startPlayback(tester);

      expect(tester.takeException(), isNull);
      expect(methodCalls.where((m) => m == 'create').length, createsBefore + 1);
      expect(DivineVideoPlayerController.liveControllerCount, 1);
    });

    testWidgets(
      'unmounting while playing never touches the disposed controller',
      (tester) async {
        await tester.pumpWidget(buildPlayer());
        await startPlayback(tester);

        // Drive the controller into a playing state so the visibility/lifecycle
        // pause guards would act on it if the widget still held a reference.
        playerEvents[0]!.add(<Object?, Object?>{'status': 'playing'});
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        // Unmount, then pump extra frames so any deferred VisibilityDetector
        // callback (delivered after the render object is disposed) fires.
        await tester.pumpWidget(
          const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: SizedBox(),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));

        expect(tester.takeException(), isNull);
        expect(DivineVideoPlayerController.liveControllerCount, 0);
      },
    );

    testWidgets('aborts playback when the app is not in the foreground', (
      tester,
    ) async {
      await tester.pumpWidget(buildPlayer());

      // Backgrounding does not unmount an inline comment player, and the play()
      // decision happens only after the initialize()/setSource() awaits. The
      // widget must abort instead of starting playback in the background.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      await startPlayback(tester);

      expect(methodCalls, isNot(contains('play')));
      expect(DivineVideoPlayerController.liveControllerCount, 0);
    });

    testWidgets('pauses when scrolled offscreen after playback starts', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              children: const [
                SizedBox(
                  height: 400,
                  child: VideoCommentPlayer(
                    videoUrl: 'https://media.divine.video/comment-video.mp4',
                  ),
                ),
                SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      );

      // Start playback. No 'playing' event is emitted, so controller.state
      // .isPlaying stays false and only the optimistic _isPlaying flag is set.
      await tester.tap(find.byType(VideoCommentPlayer));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      methodCalls.clear();
      // Scroll the 400px player mostly offscreen (~12% visible, below the 0.35
      // threshold) while keeping it mounted (a full scroll past the ListView
      // cacheExtent would dispose it instead). The pause must still fire even
      // though state.isPlaying never flipped.
      await tester.drag(find.byType(Scrollable), const Offset(0, -350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(methodCalls, contains('pause'));
    });
  });

  group('on a Mac host', () {
    testWidgets('sleep during source loading cancels a pending Play', (
      tester,
    ) async {
      requiresExplicitPlayback = true;
      pendingClips = Completer<void>();
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);
      expect(methodCalls, contains('setClips'));
      expect(methodCalls, isNot(contains('play')));

      const codec = StandardMethodCodec();
      for (final foreground in [false, true]) {
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              'divine_video_player',
              codec.encodeMethodCall(
                MethodCall('onHostPlaybackForegroundChanged', foreground),
              ),
              (_) {},
            );
      }
      pendingClips!.complete();
      await tester.pump();
      expect(methodCalls, isNot(contains('play')));
      expect(DivineVideoPlayerController.liveControllerCount, 0);

      await startPlayback(tester);
      expect(methodCalls, contains('play'));
    });

    testWidgets('a tap plays it, and a pause shows only its own control', (
      tester,
    ) async {
      requiresExplicitPlayback = true;
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);
      expect(methodCalls, contains('play'));

      playerEvents[0]!.add(<Object?, Object?>{'status': 'playing'});
      await tester.pump();
      playerEvents[0]!.add(<Object?, Object?>{
        'status': 'paused',
        'isFirstFrameRendered': true,
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.play,
        ),
        findsOneWidget,
      );
      expect(find.byType(CenterPlaybackControl), findsNothing);
    });
  });

  group('buffering', () {
    // A stalled clip reports buffering and resumes on its own, so it must be
    // handled as running.
    Future<void> playThenBuffer(WidgetTester tester) async {
      playerEvents[0]!.add(<Object?, Object?>{'status': 'playing'});
      await tester.pump();
      playerEvents[0]!.add(<Object?, Object?>{'status': 'buffering'});
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
    }

    testWidgets('pauses on tap while the clip buffers', (tester) async {
      await tester.pumpWidget(buildPlayer());
      await startPlayback(tester);
      await playThenBuffer(tester);

      methodCalls.clear();
      await tester.tap(find.byType(VideoCommentPlayer));
      await tester.pump();

      expect(methodCalls, contains('pause'));
      expect(methodCalls, isNot(contains('play')));
    });

    testWidgets('pauses when scrolled offscreen while the clip buffers', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ListView(
              children: const [
                SizedBox(
                  height: 400,
                  child: VideoCommentPlayer(
                    videoUrl: 'https://media.divine.video/comment-video.mp4',
                  ),
                ),
                SizedBox(height: 1200),
              ],
            ),
          ),
        ),
      );
      await startPlayback(tester);
      await playThenBuffer(tester);

      methodCalls.clear();
      await tester.drag(find.byType(Scrollable), const Offset(0, -350));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(methodCalls, contains('pause'));
    });
  });
}
