// ABOUTME: Widget tests for CameraTipsVideoPlayer against mocked native
// ABOUTME: divine_video_player channels: playback, mute, pause, errors, dispose.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/camera_tips/camera_tips_video_player.dart';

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
  late StreamController<Map<Object?, Object?>> playerEvents;

  setUp(() {
    DivineVideoPlayerController.resetIdCounterForTesting();
    globalCalls = [];
    playerCalls = [];
    failCreate = false;
    playerEvents = StreamController<Map<Object?, Object?>>.broadcast();
    messenger
      ..setMockMethodCallHandler(_globalChannel, (call) async {
        globalCalls.add(call);
        if (call.method == 'create') {
          if (failCreate) throw PlatformException(code: 'create_failed');
          return <String, Object?>{'textureId': 1};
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

  Widget buildPlayer({bool isMuted = false, VoidCallback? onToggleMute}) {
    return MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 240,
            child: CameraTipsVideoPlayer(
              videoUrl: 'https://media.divine.video/tip.mp4',
              isMuted: isMuted,
              onToggleMute: onToggleMute ?? () {},
              onClose: () {},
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
  Future<void> startPlayer(WidgetTester tester, {bool isMuted = false}) async {
    await tester.pumpWidget(buildPlayer(isMuted: isMuted));
    await drainChannels(tester);
  }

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
        expect(
          find.bySemanticsLabel(l10n.cameraTipsPauseVideoLabel),
          findsOneWidget,
        );
      });

      testWidgets('starts silent when opened muted', (tester) async {
        await startPlayer(tester, isMuted: true);

        expect(
          playerCalls
              .firstWhere((call) => call.method == 'setVolume')
              .arguments,
          equals({'volume': 0.0}),
        );
      });
    });

    group('interactions', () {
      testWidgets('silences the player when it is muted', (tester) async {
        await startPlayer(tester);
        playerCalls.clear();

        await tester.pumpWidget(buildPlayer(isMuted: true));
        await tester.pump();

        expect(
          playerCalls.where((call) => call.method == 'setVolume'),
          [
            isA<MethodCall>().having(
              (call) => call.arguments,
              'arguments',
              equals({'volume': 0.0}),
            ),
          ],
        );
      });

      testWidgets('the mute button calls onToggleMute', (tester) async {
        var toggles = 0;
        await tester.pumpWidget(buildPlayer(onToggleMute: () => toggles++));
        await tester.pump();

        await tester.tap(find.bySemanticsLabel(l10n.cameraTipsMuteVideoLabel));

        expect(toggles, equals(1));
      });

      testWidgets('pause stops playback and offers play again', (
        tester,
      ) async {
        await startPlayer(tester);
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
