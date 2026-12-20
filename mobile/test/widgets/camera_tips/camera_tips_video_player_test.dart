// ABOUTME: Widget tests for CameraTipsVideoPlayer against mocked native
// ABOUTME: divine_video_player channels: playback, full screen, errors, dispose.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_fullscreen_player.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_video_player.dart';
import 'package:skeletonizer/skeletonizer.dart';

const _globalChannel = MethodChannel('divine_video_player');
const _playerChannel = MethodChannel('divine_video_player/player_0');
const _eventChannel = EventChannel('divine_video_player/player_0/events');

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  late List<MethodCall> globalCalls;
  late List<MethodCall> playerCalls;
  late bool failCreate;
  late bool requiresExplicitPlayback;
  late StreamController<Map<Object?, Object?>> playerEvents;

  setUp(() {
    DivineVideoPlayerController.resetIdCounterForTesting();
    globalCalls = [];
    playerCalls = [];
    failCreate = false;
    requiresExplicitPlayback = false;
    playerEvents = StreamController<Map<Object?, Object?>>.broadcast();
    messenger
      ..setMockMethodCallHandler(_globalChannel, (call) async {
        globalCalls.add(call);
        if (call.method == 'create') {
          if (failCreate) throw PlatformException(code: 'create_failed');
          return <String, Object?>{
            'textureId': 1,
            'requiresExplicitPlayback': requiresExplicitPlayback,
          };
        }
        return null;
      })
      ..setMockMethodCallHandler(_playerChannel, (call) async {
        playerCalls.add(call);
        return null;
      })
      ..setMockStreamHandler(
        _eventChannel,
        MockStreamHandler.inline(
          onListen: (_, sink) {
            playerEvents.stream.listen(sink.success);
          },
        ),
      );
  });

  tearDown(() {
    unawaited(playerEvents.close());
    messenger
      ..setMockMethodCallHandler(_globalChannel, null)
      ..setMockMethodCallHandler(_playerChannel, null)
      ..setMockStreamHandler(_eventChannel, null);
  });

  Widget buildPlayer({
    bool showOverlays = true,
    double fallbackAspectRatio = 9 / 16,
    ValueChanged<double>? onAspectRatioChanged,
  }) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 240,
            height: 400,
            child: CameraTipsVideoPlayer(
              videoUrl: 'https://media.divine.video/tip.mp4',
              showOverlays: showOverlays,
              fallbackAspectRatio: fallbackAspectRatio,
              onAspectRatioChanged: onAspectRatioChanged,
            ),
          ),
        ),
      ),
    );
  }

  /// Lets queued platform-channel replies and stream events land.
  ///
  /// [WidgetTester.runAsync] turns are needed as well as pumps: a cancelled
  /// stream subscription resumes its awaiter in the root zone, whose
  /// microtasks a fake-async pump never runs.
  Future<void> drainChannels(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.runAsync(() async {
        for (var turn = 0; turn < 5; turn++) {
          await Future<void>.value();
        }
      });
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Lets the player's start-up calls run through the mocked channels.
  Future<void> startPlayer(
    WidgetTester tester, {
    bool showOverlays = true,
    ValueChanged<double>? onAspectRatioChanged,
  }) async {
    await tester.pumpWidget(
      buildPlayer(
        showOverlays: showOverlays,
        onAspectRatioChanged: onAspectRatioChanged,
      ),
    );
    await drainChannels(tester);
  }

  /// Reports a playing square video, as the native player does once it
  /// decodes the first frame.
  Future<void> reportPlaying(WidgetTester tester) async {
    playerEvents.add(<Object?, Object?>{
      'status': 'playing',
      'videoWidth': 1080,
      'videoHeight': 1080,
      'isFirstFrameRendered': true,
    });
    await drainChannels(tester);
  }

  /// [finder] within the full-screen page, above the card's own copy.
  Finder onPage(Finder finder) => find.descendant(
    of: find.byType(CameraTipsFullscreenPlayer),
    matching: finder,
  );

  /// The box that hides the card's video while it shows full screen.
  final cardCover = find.descendant(
    of: find.byType(CameraTipsVideoPlayer),
    matching: find.byWidgetPredicate(
      (widget) => widget is ColoredBox && widget.child == null,
    ),
  );

  Iterable<String> methods(List<MethodCall> calls) =>
      calls.map((call) => call.method);

  group(CameraTipsVideoPlayer, () {
    group('playback', () {
      testWidgets('starts looping playback with sound on', (tester) async {
        await startPlayer(tester);

        expect(
          methods(playerCalls),
          containsAllInOrder(['setClips', 'setLooping', 'setVolume', 'play']),
        );
        expect(
          playerCalls
              .firstWhere((call) => call.method == 'setLooping')
              .arguments,
          equals({'looping': true}),
        );
        expect(
          playerCalls
              .firstWhere((call) => call.method == 'setVolume')
              .arguments,
          equals({'volume': 1.0}),
        );
      });
    });

    group('loading', () {
      testWidgets('shimmers until the first frame shows', (tester) async {
        await startPlayer(tester);

        expect(find.bySubtype<Skeletonizer>(), findsOneWidget);

        await reportPlaying(tester);
        await tester.pumpAndSettle();

        expect(find.bySubtype<Skeletonizer>(), findsNothing);
      });

      testWidgets('keeps the thumbnail clear while its card opens', (
        tester,
      ) async {
        await startPlayer(tester, showOverlays: false);

        final shimmer = tester.widget<AnimatedOpacity>(
          find
              .ancestor(
                of: find.bySubtype<Skeletonizer>(),
                matching: find.byType(AnimatedOpacity),
              )
              .first,
        );
        expect(shimmer.opacity, equals(0));
      });
    });

    group('layout', () {
      testWidgets("covers its box with the video in the video's shape", (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);

        expect(
          tester.getSize(find.byType(CameraTipsVideoPlayer)),
          equals(const Size(240, 400)),
        );
        expect(
          tester.getSize(find.byType(DivineVideoPlayer)),
          equals(const Size(400, 400)),
        );
      });

      testWidgets('reports the shape it decodes', (tester) async {
        final ratios = <double>[];
        await startPlayer(tester, onAspectRatioChanged: ratios.add);

        await reportPlaying(tester);

        expect(ratios, equals([1.0]));
      });
    });

    group('full screen', () {
      testWidgets('offers no full screen while its card is still opening', (
        tester,
      ) async {
        await startPlayer(tester, showOverlays: false);

        expect(
          find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel),
          findsNothing,
        );
      });

      testWidgets('opens full screen in the known shape while it loads', (
        tester,
      ) async {
        await tester.pumpWidget(buildPlayer(fallbackAspectRatio: 1));
        await drainChannels(tester);

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel));
        await tester.pump();
        // The loading shimmer never settles, so pump past the flight.
        await tester.pump(const Duration(milliseconds: 400));

        expect(
          tester.getSize(onPage(find.byType(DivineVideoPlayer))),
          equals(const Size(600, 600)),
        );
      });

      testWidgets('plays on the same player full screen and back', (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel));
        await tester.pumpAndSettle();

        expect(find.byType(CameraTipsFullscreenPlayer), findsOneWidget);
        expect(
          tester.getSize(onPage(find.byType(DivineVideoPlayer))),
          equals(const Size(600, 600)),
        );
        expect(
          globalCalls.where((call) => call.method == 'create'),
          hasLength(1),
        );

        await tester.tap(
          find.bySemanticsLabel(l10n.cameraTipsExitFullscreenLabel),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CameraTipsFullscreenPlayer), findsNothing);
        expect(
          tester.getSize(find.byType(DivineVideoPlayer)),
          equals(const Size(400, 400)),
        );
      });

      testWidgets('a pause full screen stays when back on the card', (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);
        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel));
        await tester.pumpAndSettle();
        playerCalls.clear();

        await tester.tap(
          onPage(find.bySemanticsLabel(l10n.cameraTipsPauseVideoLabel)),
        );
        await tester.pump();
        expect(methods(playerCalls), equals(['pause']));
        playerEvents.add(<Object?, Object?>{'status': 'paused'});
        await drainChannels(tester);

        await tester.tap(
          find.bySemanticsLabel(l10n.cameraTipsExitFullscreenLabel),
        );
        await tester.pumpAndSettle();

        expect(methods(playerCalls), equals(['pause']));
        expect(
          find.bySemanticsLabel(l10n.cameraTipsPlayVideoLabel),
          findsOneWidget,
        );
      });

      testWidgets('lands on the card without rebuilding its player', (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);
        final cardVideo = tester.element(find.byType(DivineVideoPlayer));

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel));
        await tester.pumpAndSettle();
        await tester.tap(
          find.bySemanticsLabel(l10n.cameraTipsExitFullscreenLabel),
        );
        await tester.pumpAndSettle();

        expect(tester.element(find.byType(DivineVideoPlayer)), same(cardVideo));
      });

      testWidgets("shows the card's video in the frame the page leaves", (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);
        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsFullscreenLabel));
        await tester.pumpAndSettle();

        await tester.tap(
          find.bySemanticsLabel(l10n.cameraTipsExitFullscreenLabel),
        );
        await tester.pump();
        expect(cardCover, findsOneWidget);
        var frames = 0;
        while (find.byType(CameraTipsFullscreenPlayer).evaluate().isNotEmpty) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(++frames, lessThan(60));
        }

        expect(cardCover, findsNothing);
      });
    });

    group('pause', () {
      testWidgets('a tap pauses the card and another resumes it', (
        tester,
      ) async {
        await startPlayer(tester);
        await reportPlaying(tester);
        playerCalls.clear();

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsPauseVideoLabel));
        await tester.pump();

        expect(methods(playerCalls), equals(['pause']));
        expect(
          find.bySemanticsLabel(l10n.cameraTipsPlayVideoLabel),
          findsOneWidget,
        );

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsPlayVideoLabel));
        await tester.pump();

        expect(methods(playerCalls), equals(['pause', 'play']));
      });

      testWidgets(
        'autoplays foregrounded on Mac and resumes on Play after a native pause',
        (tester) async {
          requiresExplicitPlayback = true;
          await startPlayer(tester);

          expect(
            methods(playerCalls).where((m) => m == 'play'),
            hasLength(1),
          );
          expect(
            find.bySemanticsLabel(l10n.cameraTipsPauseVideoLabel),
            findsOneWidget,
          );

          playerEvents.add(<Object?, Object?>{'status': 'paused'});
          await drainChannels(tester);
          expect(
            find.bySemanticsLabel(l10n.cameraTipsPlayVideoLabel),
            findsOneWidget,
          );

          await tester.tap(
            find.bySemanticsLabel(l10n.cameraTipsPlayVideoLabel),
          );
          await tester.pump();

          expect(
            methods(playerCalls).where((m) => m == 'play'),
            hasLength(2),
          );
        },
      );
    });

    group('errors', () {
      testWidgets('shows the unavailable message when the player errors', (
        tester,
      ) async {
        await startPlayer(tester);
        expect(find.text(l10n.cameraTipsVideoUnavailable), findsNothing);

        playerEvents.add(<Object?, Object?>{'status': 'error'});
        await drainChannels(tester);

        expect(find.text(l10n.cameraTipsVideoUnavailable), findsOneWidget);
      });

      testWidgets('shows the unavailable message when the player cannot '
          'be created', (tester) async {
        failCreate = true;
        await startPlayer(tester);

        expect(find.text(l10n.cameraTipsVideoUnavailable), findsOneWidget);
        expect(playerCalls, isEmpty);
      });
    });

    group('lifecycle', () {
      testWidgets('releases the native player when removed', (tester) async {
        await startPlayer(tester);
        expect(DivineVideoPlayerController.liveControllerCount, equals(1));

        await tester.pumpWidget(const SizedBox());
        await drainChannels(tester);

        expect(DivineVideoPlayerController.liveControllerCount, equals(0));
      });
    });
  });
}
