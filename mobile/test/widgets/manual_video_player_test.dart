import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/playback_eligibility_provider.dart';
import 'package:openvine/widgets/manual_video_player.dart';
import 'package:openvine/widgets/video_feed_item/center_playback_control.dart';

import '../helpers/test_provider_overrides.dart';

class _Player extends DivineVideoPlayerController {
  _Player({this.requiresExplicitPlayback = true});
  @override
  final bool requiresExplicitPlayback;
  @override
  bool get isInitialized => true;
  int plays = 0;
  final List<Duration> seeks = [];
  Completer<void>? seekDelay;
  DivineVideoPlayerState current = const DivineVideoPlayerState(
    status: PlaybackStatus.ready,
  );
  final states = StreamController<DivineVideoPlayerState>.broadcast();
  @override
  DivineVideoPlayerState get state => current;
  @override
  Stream<DivineVideoPlayerState> get stateStream => states.stream;
  @override
  Future<void> play() async {
    plays++;
    current = const DivineVideoPlayerState(status: PlaybackStatus.playing);
    states.add(current);
  }

  @override
  Future<void> seekTo(Duration position) async {
    seeks.add(position);
    await seekDelay?.future;
    current = const DivineVideoPlayerState(status: PlaybackStatus.ready);
    states.add(current);
  }

  @override
  Future<void> dispose() => states.close();
}

void main() {
  group('ManualPlaybackGate', () {
    testWidgets('a ready Mac player waits for the localized Play action', (
      tester,
    ) async {
      final player = _Player();
      addTearDown(player.dispose);
      await tester.pumpWidget(
        testMaterialApp(
          home: ManualPlaybackGate(
            controller: player,
            child: const SizedBox.expand(),
          ),
        ),
      );
      expect(player.plays, 0);
      expect(find.byType(CenterPlaybackControl), findsOneWidget);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.bySemanticsLabel(l10n.videoPlayerPlayVideo), findsOneWidget);
      await tester.tap(find.byType(CenterPlaybackControl));
      await tester.pump();
      expect(player.plays, 1);
      expect(find.byType(CenterPlaybackControl), findsNothing);
    });

    testWidgets('a late Play tap cannot start a backgrounded player', (
      tester,
    ) async {
      final player = _Player();
      addTearDown(player.dispose);
      await tester.pumpWidget(
        testMaterialApp(
          home: ManualPlaybackGate(
            controller: player,
            child: const SizedBox.expand(),
          ),
        ),
      );
      final oldTap = tester
          .widget<GestureDetector>(
            find.descendant(
              of: find.byType(ManualPlaybackGate),
              matching: find.byType(GestureDetector),
            ),
          )
          .onTap!;
      final container = ProviderScope.containerOf(
        tester.element(find.byType(ManualPlaybackGate)),
      );
      container.read(appForegroundProvider.notifier).setForeground(false);
      oldTap();
      await tester.pump();
      expect(player.plays, 0);
      expect(find.byType(CenterPlaybackControl), findsNothing);
      container.read(appForegroundProvider.notifier).setForeground(true);
      await tester.pump();
      expect(player.plays, 0);
      expect(find.byType(CenterPlaybackControl), findsOneWidget);
    });

    testWidgets('replays a completed video from its start', (tester) async {
      final player = _Player()
        ..current = const DivineVideoPlayerState(
          status: PlaybackStatus.completed,
        );
      addTearDown(player.dispose);
      await tester.pumpWidget(
        testMaterialApp(
          home: ManualPlaybackGate(
            controller: player,
            child: const SizedBox.expand(),
          ),
        ),
      );
      await tester.tap(find.byType(CenterPlaybackControl));
      await tester.pump();
      expect(player.seeks, [Duration.zero]);
      expect(player.plays, 1);
    });

    testWidgets(
      'requires a fresh Play after background and refocus during a replay seek',
      (tester) async {
        final player = _Player()
          ..current = const DivineVideoPlayerState(
            status: PlaybackStatus.completed,
          )
          ..seekDelay = Completer<void>();
        addTearDown(player.dispose);
        await tester.pumpWidget(
          testMaterialApp(
            home: ManualPlaybackGate(
              controller: player,
              child: const SizedBox.expand(),
            ),
          ),
        );
        await tester.tap(find.byType(CenterPlaybackControl));
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(ManualPlaybackGate)),
        );
        container.read(appForegroundProvider.notifier).setForeground(false);
        await tester.pump();
        container.read(appForegroundProvider.notifier).setForeground(true);
        await tester.pump();
        player.seekDelay!.complete();
        await tester.pump();
        expect(player.seeks, [Duration.zero]);
        expect(player.plays, 0);
      },
    );

    testWidgets('phone playback retains its existing controls', (tester) async {
      final player = _Player(requiresExplicitPlayback: false);
      addTearDown(player.dispose);
      await tester.pumpWidget(
        testMaterialApp(
          home: ManualPlaybackGate(
            controller: player,
            child: const Text('Video surface'),
          ),
        ),
      );
      expect(find.text('Video surface'), findsOneWidget);
      expect(find.byType(CenterPlaybackControl), findsNothing);
    });
  });

  group('playbackEligibleForLifecycleState', () {
    for (final platform in [
      TargetPlatform.macOS,
      TargetPlatform.iOS,
      TargetPlatform.android,
      TargetPlatform.linux,
    ]) {
      test('matches foreground and focus policy on $platform', () {
        final previous = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = platform;
        addTearDown(() => debugDefaultTargetPlatformOverride = previous);

        expect(playbackEligibleForLifecycleState(null), isTrue);
        expect(
          playbackEligibleForLifecycleState(AppLifecycleState.resumed),
          isTrue,
        );
        expect(
          playbackEligibleForLifecycleState(AppLifecycleState.inactive),
          platform == TargetPlatform.linux,
        );
        expect(
          playbackEligibleForLifecycleState(AppLifecycleState.hidden),
          isFalse,
        );
        expect(
          playbackEligibleForLifecycleState(AppLifecycleState.paused),
          isFalse,
        );
        expect(
          playbackEligibleForLifecycleState(AppLifecycleState.detached),
          isFalse,
        );
      });
    }
  });
}
