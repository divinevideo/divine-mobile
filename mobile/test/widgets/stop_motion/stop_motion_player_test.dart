import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:divine_ui/divine_ui.dart';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/stop_motion_clip_frame.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/widgets/stop_motion/stop_motion_player.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  // 1x1 transparent PNG.
  final pngBytes = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAAC0lEQVR4nGNgAA'
    'IAAAUAAXpeqz8AAAAASUVORK5CYII=',
  );

  late Directory tempDir;
  late List<StopMotionClipFrame> frames;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('stop_motion_player_test');
    frames = [
      for (final name in ['a', 'b', 'c'])
        StopMotionClipFrame(
          path: (File(
            '${tempDir.path}/$name.png',
          )..writeAsBytesSync(pngBytes)).path,
          duration: const Duration(milliseconds: 100),
        ),
    ];
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  final playLabel = lookupAppLocalizations(
    const Locale('en'),
  ).videoPlayerPlayVideo;

  Widget wrapHosted(
    Widget child, {
    required Future<bool> Function() requiresExplicitPlayback,
    bool reduceMotion = false,
  }) {
    return testProviderScope(
      additionalOverrides: [
        explicitPlaybackRequiredProvider.overrideWith(
          (ref) => requiresExplicitPlayback(),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(disableAnimations: reduceMotion),
          child: child,
        ),
      ),
    );
  }

  String currentPath(WidgetTester tester) {
    final image = tester.widget<Image>(find.byType(Image));
    return (image.image as FileImage).file.path;
  }

  Widget wrap(Widget child, {bool reduceMotion = false}) {
    return testMaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Directionality(textDirection: TextDirection.ltr, child: child),
      ),
    );
  }

  group('interactions', () {
    testWidgets(
      'Mac-hosted clips wait for Play and stay paused after refocus',
      (tester) async {
        addTearDown(
          () => tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          ),
        );
        await tester.pumpWidget(
          testProviderScope(
            additionalOverrides: [
              explicitPlaybackRequiredProvider.overrideWith(
                (ref) async => true,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: StopMotionPlayer(frames: frames),
            ),
          ),
        );
        await tester.pump();
        // Foregrounded Mac autoplays immediately without needing Play first.
        await tester.pump(const Duration(milliseconds: 110));
        expect(currentPath(tester), frames[1].path);
        expect(find.bySemanticsLabel(playLabel), findsNothing);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        final held = currentPath(tester);
        expect(held, frames[1].path);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump(const Duration(milliseconds: 110));
        expect(currentPath(tester), held);
        expect(find.bySemanticsLabel(playLabel), findsOneWidget);
        await tester.tap(find.bySemanticsLabel(playLabel));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));
        final beforeSleep = currentPath(tester);
        expect(beforeSleep, frames[1].path);
        const codec = StandardMethodCodec();
        for (final foreground in [false, true]) {
          await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
            'divine_video_player',
            codec.encodeMethodCall(
              MethodCall('onHostPlaybackForegroundChanged', foreground),
            ),
            (_) {},
          );
        }
        await tester.pump(const Duration(milliseconds: 110));
        expect(currentPath(tester), beforeSleep);
        expect(find.bySemanticsLabel(playLabel), findsOneWidget);
      },
    );

    testWidgets(
      'an iOS build plays while foregrounded even before host policy resolves',
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      (tester) async {
        final hostPolicy = Completer<bool>();
        await tester.pumpWidget(
          wrapHosted(
            StopMotionPlayer(frames: frames),
            requiresExplicitPlayback: () => hostPolicy.future,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 110));
        expect(currentPath(tester), frames[1].path);
        expect(find.bySemanticsLabel(playLabel), findsNothing);

        hostPolicy.complete(false);
        await tester.pump();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));
        expect(currentPath(tester), frames[2].path);
        expect(find.bySemanticsLabel(playLabel), findsNothing);
      },
    );

    testWidgets('a Mac host offers no Play when animations are disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapHosted(
          StopMotionPlayer(frames: frames),
          requiresExplicitPlayback: () async => true,
          reduceMotion: true,
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[0].path);
      expect(find.bySemanticsLabel(playLabel), findsNothing);
    });

    testWidgets('a Mac host offers no Play for a single still', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrapHosted(
          StopMotionPlayer(frames: frames.take(1).toList()),
          requiresExplicitPlayback: () async => true,
        ),
      );
      await tester.pump();
      expect(find.bySemanticsLabel(playLabel), findsNothing);
    });

    testWidgets('autonomous clips pause while inactive', (tester) async {
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await tester.pumpWidget(wrap(StopMotionPlayer(frames: frames)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 110));
      expect(currentPath(tester), frames[1].path);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      final pausedFrame = currentPath(tester);
      expect(pausedFrame, isNotEmpty);
      await tester.pump(const Duration(milliseconds: 110));
      expect(currentPath(tester), pausedFrame);
    });

    testWidgets('advances through frames over time and loops', (tester) async {
      await tester.pumpWidget(wrap(StopMotionPlayer(frames: frames)));

      await tester.pump();
      expect(currentPath(tester), frames[0].path);

      await tester.pump(const Duration(milliseconds: 110));
      expect(currentPath(tester), frames[1].path);

      await tester.pump(const Duration(milliseconds: 100));
      expect(currentPath(tester), frames[2].path);

      // Wraps back to the first frame after the last (seamless loop).
      await tester.pump(const Duration(milliseconds: 100));
      expect(currentPath(tester), frames[0].path);
    });
  });

  group('decode window', () {
    const cacheHeight = 2;
    late List<StopMotionClipFrame> stills;

    setUp(() {
      stills = [
        for (var i = 0; i < 12; i++)
          StopMotionClipFrame(
            path: (File(
              '${tempDir.path}/still_$i.png',
            )..writeAsBytesSync(pngBytes)).path,
            duration: const Duration(milliseconds: 100),
          ),
      ];
    });

    // The key of a still at the decode height every screen passes.
    Future<Object> keyOf(int index) => ResizeImage(
      FileImage(File(stills[index].path)),
      height: cacheHeight,
    ).obtainKey(ImageConfiguration.empty);

    Future<List<int>> cached() async => [
      for (var i = 0; i < stills.length; i++)
        if (imageCache.containsKey(await keyOf(i))) i,
    ];

    // [cached] also lists a still whose decode only started.
    Future<List<int>> decoded() async => [
      for (var i = 0; i < stills.length; i++)
        if (imageCache.statusForKey(await keyOf(i)).keepAlive) i,
    ];

    Future<void> pumpUntilDecoded(
      WidgetTester tester,
      List<int> indexes,
    ) async {
      for (var i = 0; i < 100; i++) {
        if ((await decoded()).toSet().containsAll(indexes)) return;
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
      }
    }

    Future<void> pumpAt(
      WidgetTester tester,
      int index, {
      List<StopMotionClipFrame>? frames,
    }) => tester.pumpWidget(
      wrap(
        StopMotionPlayer(
          frames: frames ?? stills,
          position: Duration(milliseconds: index * 100 + 10),
          cacheHeight: cacheHeight,
        ),
      ),
    );

    testWidgets('decodes four stills ahead and keeps the passed ones', (
      tester,
    ) async {
      await pumpAt(tester, 0);
      expect(await cached(), [0, 1, 2, 3, 4]);

      await pumpUntilDecoded(tester, [0, 1, 2, 3, 4]);
      expect(await cached(), [0, 1, 2, 3, 4]);

      await pumpAt(tester, 1);
      await pumpUntilDecoded(tester, [5]);
      expect(await decoded(), [0, 1, 2, 3, 4, 5]);

      await tester.pumpWidget(const SizedBox());
      expect(await cached(), isEmpty);
    });

    testWidgets('decodes the first stills before a loop restarts', (
      tester,
    ) async {
      await pumpAt(tester, 10);
      expect(await cached(), [0, 1, 2, 10, 11]);
    });

    testWidgets('moves while the player runs on its own', (tester) async {
      await tester.pumpWidget(
        wrap(StopMotionPlayer(frames: stills, cacheHeight: cacheHeight)),
      );
      await pumpUntilDecoded(tester, [0, 1, 2, 3, 4]);
      expect(await cached(), [0, 1, 2, 3, 4]);

      await tester.pump(const Duration(milliseconds: 110));
      await pumpUntilDecoded(tester, [5]);
      expect(await decoded(), [0, 1, 2, 3, 4, 5]);
    });

    testWidgets('is ready before Play is tapped', (tester) async {
      await tester.pumpWidget(
        wrapHosted(
          StopMotionPlayer(frames: stills, cacheHeight: cacheHeight),
          requiresExplicitPlayback: () async => true,
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      expect(find.bySemanticsLabel(playLabel), findsOneWidget);
      expect(await cached(), [0, 1, 2, 3, 4]);
    });

    testWidgets('starts no more than four decodes while scrubbing', (
      tester,
    ) async {
      await pumpAt(tester, 0);
      await pumpAt(tester, 6);
      expect(await cached(), [0, 1, 2, 3, 4, 6]);

      await pumpUntilDecoded(tester, [7, 8, 9, 10]);
      expect(await decoded(), containsAll([7, 8, 9, 10]));
      expect(await cached(), isNot(contains(5)));
    });

    testWidgets('lets go of the stills an edit removes', (tester) async {
      await pumpAt(tester, 0);
      await pumpUntilDecoded(tester, [0, 1, 2, 3, 4]);

      await pumpAt(tester, 0, frames: stills.sublist(1));
      await tester.pump();

      expect(await cached(), isNot(contains(0)));
      expect(await decoded(), containsAll([1, 2, 3, 4]));
    });

    testWidgets('only requests the held still with reduced motion', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(frames: stills, cacheHeight: cacheHeight),
          reduceMotion: true,
        ),
      );
      expect(await cached(), [0]);
    });
  });

  group('renders', () {
    testWidgets('holds the first frame when animations are disabled', (
      tester,
    ) async {
      await tester.pumpWidget(
        wrap(StopMotionPlayer(frames: frames), reduceMotion: true),
      );

      await tester.pump();
      expect(currentPath(tester), frames[0].path);

      await tester.pump(const Duration(milliseconds: 500));
      expect(currentPath(tester), frames[0].path);
    });
  });

  group('controlled mode (position provided)', () {
    testWidgets('renders the frame for the supplied position', (tester) async {
      // Frames are 3 × 100ms → windows [0,100)=0, [100,200)=1, [200,300)=2.
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: frames,
            position: const Duration(milliseconds: 50),
          ),
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[0].path);

      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: frames,
            position: const Duration(milliseconds: 150),
          ),
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[1].path);

      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: frames,
            position: const Duration(milliseconds: 250),
          ),
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[2].path);
    });

    testWidgets('holds the last frame at the end of the sequence', (
      tester,
    ) async {
      // The editor clamps the playhead to the composition total *inclusive*, so
      // scrubbing to the end hands over exactly the 300ms total. Wrapping that
      // to 0 would show the first still while the timed layers sit at the end.
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: frames,
            position: const Duration(milliseconds: 300),
          ),
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[2].path);
    });

    testWidgets('does not self-advance — the frame is frozen for a fixed '
        'position', (tester) async {
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: frames,
            position: const Duration(milliseconds: 50),
          ),
        ),
      );
      await tester.pump();
      expect(currentPath(tester), frames[0].path);

      // Pumping wall-clock time must not change the frame: the caller owns the
      // clock, so play/pause is respected (a paused editor holds the frame).
      await tester.pump(const Duration(milliseconds: 500));
      expect(currentPath(tester), frames[0].path);
    });
  });

  group('missing still', () {
    // Resolving the file is real I/O, so the failure needs real event-loop
    // turns to arrive. Polled rather than waited on for a fixed span: one span
    // is a coin flip once CI runs four shards on one box.
    Future<void> pumpUntilPlaceholder(WidgetTester tester) async {
      for (
        var attempt = 0;
        attempt < 50 && find.byType(DivineIcon).evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(pumpEventQueue);
        await tester.pump();
      }
    }

    // No image-cache eviction here, unlike clip_thumbnail_image_test: setUp
    // makes a fresh randomly-named temp dir per test, so a failed resolution
    // retained under this key can never be read back by another test.
    Future<void> pumpMissing(WidgetTester tester, String name) async {
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(
            frames: [
              StopMotionClipFrame(
                path: '${tempDir.path}/$name',
                duration: const Duration(milliseconds: 100),
              ),
            ],
          ),
        ),
      );
      await pumpUntilPlaceholder(tester);
    }

    // The recorder deletes a still's file on undo, discard, reset and a mode
    // switch, and a library row can outlive them, so a frame path without its
    // file is a reachable state. Decoding it through a bare Image.file throws
    // PathNotFoundException with no image-stream error listener attached,
    // which FlutterError.onError records as a *fatal* crash (#5796's class).
    testWidgets('renders the placeholder instead of throwing when a still is '
        'gone', (tester) async {
      await pumpMissing(tester, 'deleted_by_undo.png');

      expect(tester.takeException(), isNull);
      expect(find.byType(DivineIcon), findsOneWidget);
    });

    // precacheImage always registers its own error listener, so it reports
    // fatally even once the displayed image carries an errorBuilder. Pumping
    // the whole player covers both reporters.
    testWidgets('precaching a gone still reports no error', (tester) async {
      final missing = frames.last.copyWith(
        path: '${tempDir.path}/never_written.png',
      );
      final sequence = [frames.first, missing];
      await tester.pumpWidget(
        wrap(StopMotionPlayer(frames: sequence, position: Duration.zero)),
      );
      expect(imageCache.containsKey(FileImage(File(missing.path))), isTrue);
      await tester.pumpWidget(
        wrap(
          StopMotionPlayer(frames: sequence, position: frames.first.duration),
        ),
      );
      await pumpUntilPlaceholder(tester);

      expect(find.byType(DivineIcon), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
