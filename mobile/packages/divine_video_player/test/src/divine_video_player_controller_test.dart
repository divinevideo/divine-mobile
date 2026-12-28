import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:divine_video_player/src/linux/linux_video_player_backend.dart';
import 'package:divine_video_player/src/web/web_video_player_backend_factory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:unified_logger/unified_logger.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DivineVideoPlayerController controller;
  late List<MethodCall> globalCalls;
  late List<MethodCall> playerCalls;

  /// The event channel stream controller — push events here to simulate
  /// native player state updates.
  late StreamController<Map<Object?, Object?>> eventController;

  setUp(() {
    DivineVideoPlayerController.resetIdCounterForTesting();
    DivineVideoPlayerController.debugForceLinuxBackend = null;
    DivineVideoPlayerController.linuxBackendFactory =
        MediaKitLinuxVideoPlayerBackend.new;
    DivineVideoPlayerController.debugForceWebBackend = null;
    DivineVideoPlayerController.webBackendFactory =
        createDefaultWebVideoPlayerBackend;
    globalCalls = <MethodCall>[];
    playerCalls = <MethodCall>[];
    eventController = StreamController<Map<Object?, Object?>>.broadcast();
    controller = DivineVideoPlayerController();
  });

  tearDown(() async {
    DivineVideoPlayerController.debugForceLinuxBackend = null;
    DivineVideoPlayerController.linuxBackendFactory =
        MediaKitLinuxVideoPlayerBackend.new;
    DivineVideoPlayerController.debugForceWebBackend = null;
    DivineVideoPlayerController.webBackendFactory =
        createDefaultWebVideoPlayerBackend;
    await eventController.close();
  });

  /// The most recent log line emitted by the exclusive-playback rule.
  LogEntry? latestExclusivePauseLog() {
    final matches = LogCaptureService().getRecentLogs().where(
      (entry) => entry.message.contains('exclusive playback pausing'),
    );
    return matches.isEmpty ? null : matches.last;
  }

  /// The most recent log line emitted when pausing a sibling threw.
  LogEntry? latestSiblingPauseFailureLog() {
    final matches = LogCaptureService().getRecentLogs().where(
      (entry) => entry.message.contains('failed to pause sibling player'),
    );
    return matches.isEmpty ? null : matches.last;
  }

  /// Registers platform channel mocks and initializes the controller.
  ///
  /// The event channel mock is set up inside the 'create' handler so that
  /// it is in place before [initialize] subscribes to
  /// `receiveBroadcastStream()`.
  Future<void> initController({
    bool? playbackTelemetrySupported,
    bool? surfaceActivitySupported,
    int? textureId,
    bool? requiresExplicitPlayback,
  }) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('divine_video_player'),
          (call) async {
            globalCalls.add(call);
            if (call.method == 'create') {
              final id = (call.arguments as Map)['id'] as int;

              // Register per-player method channel mock.
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                  .setMockMethodCallHandler(
                    MethodChannel('divine_video_player/player_$id'),
                    (call) async {
                      playerCalls.add(call);
                      return null;
                    },
                  );

              // Register event channel mock BEFORE initialize() subscribes.
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                  .setMockStreamHandler(
                    EventChannel('divine_video_player/player_$id/events'),
                    _TestStreamHandler(eventController),
                  );
              if (playbackTelemetrySupported != null ||
                  surfaceActivitySupported != null ||
                  textureId != null ||
                  requiresExplicitPlayback != null) {
                return {
                  'playbackTelemetrySupported': ?playbackTelemetrySupported,
                  'surfaceActivitySupported': ?surfaceActivitySupported,
                  'textureId': ?textureId,
                  'requiresExplicitPlayback': ?requiresExplicitPlayback,
                };
              }
            }
            return null;
          },
        );

    await controller.initialize();
  }

  group('DivineVideoPlayerController Mac host policy', () {
    for (final advertised in [false, true]) {
      test(
        'reads explicit playback requirement from native host: $advertised',
        () async {
          await initController(requiresExplicitPlayback: advertised);
          expect(controller.requiresExplicitPlayback, advertised);
          await controller.dispose();
        },
      );
    }
  });

  group('explicit playback operations', () {
    Future<void> sleepAndWake() async {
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
    }

    Future<void> duringSiblingPause(Future<void> Function() interrupt) async {
      await initController(requiresExplicitPlayback: true);
      addTearDown(controller.dispose);
      final sibling = DivineVideoPlayerController();
      addTearDown(sibling.dispose);
      await sibling.initialize();
      final pauseReceived = Completer<void>();
      final pauseGate = Completer<void>();
      final channel = MethodChannel(
        'divine_video_player/player_${sibling.playerId}',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            ..setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'pause' && !pauseReceived.isCompleted) {
                pauseReceived.complete();
                await pauseGate.future;
              }
              return null;
            });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final play = controller.play();
      await pauseReceived.future;
      await interrupt();
      pauseGate.complete();
      await play;
    }

    final interruptions = <String, Future<void> Function()>{
      'sleep': sleepAndWake,
      'pause': () => controller.pause(),
      'stop': () => controller.stop(),
      'speed zero': () => controller.setPlaybackSpeed(0),
      'source replacement': () => controller.setSource(
        const VideoClip.file('/replacement.mp4'),
      ),
    };
    for (final entry in interruptions.entries) {
      test(
        '${entry.key} during sibling pause cancels a pending Play',
        () async {
          await duringSiblingPause(entry.value);
          expect(playerCalls.where((call) => call.method == 'play'), isEmpty);

          await controller.play();
          expect(
            playerCalls.where((call) => call.method == 'play'),
            hasLength(1),
          );
        },
      );
    }

    test('volume and nonzero speed during sibling pause keep Play', () async {
      await duringSiblingPause(() async {
        await controller.setVolume(0);
        await controller.setPlaybackSpeed(1.25);
      });
      expect(playerCalls.where((call) => call.method == 'play'), hasLength(1));
    });

    test('a fresh Play during sibling pause supersedes the first', () async {
      await duringSiblingPause(() async {
        await controller.play();
        expect(
          playerCalls.where((call) => call.method == 'play'),
          hasLength(1),
        );
      });
      expect(playerCalls.where((call) => call.method == 'play'), hasLength(1));
    });

    for (final requiredPlay in [false, true]) {
      test('autoplay respects native host policy: $requiredPlay', () async {
        await initController(requiresExplicitPlayback: requiredPlay);
        // Unfocused/backgrounded Mac hosts skip automatic playback rather than
        // starting or deferring it; non-Mac hosts still call play().
        await controller.playAutomatically(isForeground: false);
        expect(
          playerCalls.where((call) => call.method == 'play').length,
          requiredPlay ? 0 : 1,
        );
        // Foregrounded hosts autoplay on both Mac and non-Mac.
        await controller.playAutomatically();
        expect(
          playerCalls.where((call) => call.method == 'play').length,
          requiredPlay ? 1 : 2,
        );
        await controller.play();
        expect(
          playerCalls.where((call) => call.method == 'play').length,
          requiredPlay ? 2 : 3,
        );
        await controller.dispose();
      });
    }
    test(
      'editor compositions can retain automatic foreground playback',
      () async {
        controller = DivineVideoPlayerController(allowAutomaticPlayback: true);
        await initController(requiresExplicitPlayback: true);
        expect(controller.requiresExplicitPlayback, isFalse);
        expect(
          (globalCalls.firstWhere((call) => call.method == 'create').arguments
              as Map)['allowAutomaticPlayback'],
          isTrue,
        );
        await controller.playAutomatically();
        expect(
          playerCalls.where((call) => call.method == 'play'),
          hasLength(1),
        );
        await controller.dispose();
      },
    );
    for (final platform in [
      TargetPlatform.android,
      TargetPlatform.macOS,
      TargetPlatform.iOS,
    ]) {
      for (final hostOnMac in [false, true]) {
        test('queries Mac hosting for $platform ($hostOnMac)', () async {
          final previous = debugDefaultTargetPlatformOverride;
          debugDefaultTargetPlatformOverride = platform;
          addTearDown(() => debugDefaultTargetPlatformOverride = previous);
          const channel = MethodChannel('divine_video_player');
          final messenger =
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                ..setMockMethodCallHandler(channel, (call) async => hostOnMac);
          addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
          expect(
            await DivineVideoPlayerController.requiresExplicitPlaybackOnHost(),
            platform == TargetPlatform.macOS ||
                (platform == TargetPlatform.iOS && hostOnMac),
          );
        });
      }
    }
    test(
      'defaults to false on iOS when host policy method is missing or null',
      () async {
        final previous = debugDefaultTargetPlatformOverride;
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = previous);
        const channel = MethodChannel('divine_video_player');
        final messenger =
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              ..setMockMethodCallHandler(channel, null);
        expect(
          await DivineVideoPlayerController.requiresExplicitPlaybackOnHost(),
          isFalse,
        );
        messenger.setMockMethodCallHandler(channel, (_) async => null);
        addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
        expect(
          await DivineVideoPlayerController.requiresExplicitPlaybackOnHost(),
          isFalse,
        );
      },
    );
    test(
      'forwards native sleep and wake without requiring a Flutter transition',
      () async {
        final epoch = DivineVideoPlayerController.hostPlaybackEpoch;
        final events = DivineVideoPlayerController.hostForegroundChanges
            .take(2)
            .toList();
        await sleepAndWake();
        expect(await events, [false, true]);
        expect(DivineVideoPlayerController.hostPlaybackEpoch, epoch + 1);
      },
    );
  });

  group('DivineVideoPlayerController playbackTelemetry', () {
    for (final (advertised, supported) in [
      (null, false),
      (false, false),
      (true, true),
    ]) {
      test(
        'native create capability $advertised reports revocation support',
        () async {
          await initController(playbackTelemetrySupported: advertised);
          expect(controller.supportsPlaybackTelemetry, supported);
          await controller.dispose();
        },
      );
    }

    test(
      'network telemetry preserves playback state '
      'and privacy clears native context',
      () async {
        await initController();
        final samples = <Map<String, Object?>>[];
        final sub = controller.playbackNetworkEvents.listen(samples.add);
        eventController.add({
          'type': 'playback_network',
          'load_id': '11111111-1111-4111-8111-111111111111',
          'network_headers_ms': 17,
        });
        await Future<void>.delayed(Duration.zero);
        expect(samples.single['network_headers_ms'], 17);
        expect(controller.state.status, PlaybackStatus.idle);
        await DivineVideoPlayerController.clearPlaybackTelemetryContext();
        expect(playerCalls.last.method, 'clearPlaybackTelemetry');
        await sub.cancel();
        await controller.dispose();
      },
    );
  });

  group(DivineVideoPlayerController, () {
    group('before initialize', () {
      test('isInitialized is false', () {
        expect(controller.isInitialized, isFalse);
      });

      test('nextId returns current counter value', () {
        expect(DivineVideoPlayerController.nextId, isA<int>());
      });

      test('viewType is correct', () {
        expect(controller.viewType, equals('divine_video_player_view'));
      });

      test('initial state is default', () {
        expect(controller.state.status, equals(PlaybackStatus.idle));
        expect(controller.state.position, equals(Duration.zero));
      });

      test('play throws StateError', () {
        expect(() => controller.play(), throwsStateError);
      });

      test('pause throws StateError', () {
        expect(() => controller.pause(), throwsStateError);
      });

      test('stop throws StateError', () {
        expect(() => controller.stop(), throwsStateError);
      });

      test('seekTo throws StateError', () {
        expect(
          () => controller.seekTo(Duration.zero),
          throwsStateError,
        );
      });

      test('setVolume throws StateError', () {
        expect(() => controller.setVolume(1), throwsStateError);
      });

      test('setPlaybackSpeed throws StateError', () {
        expect(
          () => controller.setPlaybackSpeed(1),
          throwsStateError,
        );
      });

      test('setLooping throws StateError', () {
        expect(
          () => controller.setLooping(looping: true),
          throwsStateError,
        );
      });

      test('jumpToClip throws StateError', () {
        expect(() => controller.jumpToClip(0), throwsStateError);
      });

      test('setClips throws StateError', () {
        expect(() => controller.setClips([]), throwsStateError);
      });

      test('setAudioTracks throws StateError', () {
        expect(
          () => controller.setAudioTracks([]),
          throwsStateError,
        );
      });

      test('removeAllAudioTracks throws StateError', () {
        expect(
          () => controller.removeAllAudioTracks(),
          throwsStateError,
        );
      });

      test('setAudioTrackVolume throws StateError', () {
        expect(
          () => controller.setAudioTrackVolume(0, 1),
          throwsStateError,
        );
      });
    });

    group('initialize', () {
      test('sets isInitialized to true', () async {
        await initController();

        expect(controller.isInitialized, isTrue);
      });

      test('exposes playerId after initialization', () async {
        await initController();

        expect(controller.playerId, equals(0));
      });

      test("invokes 'create' on global channel", () async {
        await initController();

        expect(globalCalls, hasLength(1));
        expect(globalCalls.first.method, equals('create'));
        expect(
          globalCalls.first.arguments,
          containsPair('id', isA<int>()),
        );
      });

      test('passes debugLabel through create', () async {
        controller = DivineVideoPlayerController(debugLabel: 'cover');

        await initController();

        // The native half builds its own log prefix from this, so its lines
        // name the same screen the Dart lines do.
        expect(
          globalCalls.first.arguments,
          containsPair('debugLabel', 'cover'),
        );
      });

      test(
        'passes default useLegacySurface false through create',
        () async {
          controller = DivineVideoPlayerController(useTexture: true);

          await initController();

          expect(globalCalls, hasLength(1));
          expect(
            globalCalls.first.arguments,
            containsPair('useLegacySurface', isFalse),
          );
        },
      );

      test(
        'passes explicit useLegacySurface true through create',
        () async {
          controller = DivineVideoPlayerController(
            useTexture: true,
            useLegacySurface: true,
          );

          await initController();

          expect(globalCalls, hasLength(1));
          expect(
            globalCalls.first.arguments,
            containsPair('useLegacySurface', isTrue),
          );
        },
      );

      test(
        'passes default bufferProfile full through create',
        () async {
          await initController();

          expect(globalCalls, hasLength(1));
          expect(
            globalCalls.first.arguments,
            containsPair('bufferProfile', VideoBufferProfile.full.wireValue),
          );
        },
      );

      test(
        'passes explicit bufferProfile feed through create',
        () async {
          controller = DivineVideoPlayerController(
            bufferProfile: VideoBufferProfile.feed,
          );

          await initController();

          expect(globalCalls, hasLength(1));
          expect(
            globalCalls.first.arguments,
            containsPair('bufferProfile', VideoBufferProfile.feed.wireValue),
          );
        },
      );

      test('forwards surface activity to a capable native player', () async {
        await initController(surfaceActivitySupported: true);
        await controller.setSurfaceActive(active: false);
        expect(playerCalls.last.method, 'setSurfaceActive');
        expect(playerCalls.last.arguments, {'active': false});
      });

      test(
        'accepts surface activity on a player without native support',
        () async {
          await initController();
          await controller.setSurfaceActive(active: false);
          expect(playerCalls, isEmpty);
        },
      );

      test('throws StateError if called twice', () async {
        await initController();

        expect(() => controller.initialize(), throwsStateError);
      });

      test('stores textureId when useTexture is true', () async {
        controller = DivineVideoPlayerController(useTexture: true);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                if (call.method == 'create') {
                  final id = (call.arguments as Map)['id'] as int;

                  TestDefaultBinaryMessengerBinding
                      .instance
                      .defaultBinaryMessenger
                      .setMockMethodCallHandler(
                        MethodChannel('divine_video_player/player_$id'),
                        (call) async {
                          playerCalls.add(call);
                          return null;
                        },
                      );

                  TestDefaultBinaryMessengerBinding
                      .instance
                      .defaultBinaryMessenger
                      .setMockStreamHandler(
                        EventChannel(
                          'divine_video_player/player_$id/events',
                        ),
                        _TestStreamHandler(eventController),
                      );

                  return <Object?, Object?>{'textureId': 42};
                }
                return null;
              },
            );

        await controller.initialize();

        expect(controller.textureId, equals(42));
      });

      test('buildLinuxView throws when Linux backend is unavailable', () async {
        await initController();

        expect(controller.buildLinuxView, throwsStateError);
      });

      test('uses the Linux backend when forced for testing', () async {
        final fakeLinuxBackend = _ControllerFakeLinuxBackend();
        DivineVideoPlayerController.debugForceLinuxBackend = true;
        DivineVideoPlayerController.linuxBackendFactory = () =>
            fakeLinuxBackend;

        await controller.initialize();

        expect(controller.usesLinuxBackend, isTrue);
        expect(fakeLinuxBackend.initializeCalls, 1);
      });

      test(
        'plays through the native player on Windows and renders a texture '
        'without useTexture',
        () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final networkUri = Uri.https('example.com', '/video.mp4');
          final fileUri = Uri.file(r'C:\synthetic\local.mp4', windows: true);
          final clips = [
            VideoClip.network(networkUri.toString()),
            VideoClip.file(fileUri.toFilePath(windows: true)),
          ];

          await initController(textureId: 7);
          await controller.setClips(clips);
          await controller.play();

          expect(controller.usesLinuxBackend, isFalse);
          expect(controller.textureId, 7);
          expect(globalCalls.first.method, 'create');
          expect(
            playerCalls.map((call) => call.method),
            containsAllInOrder(['setClips', 'play']),
          );
          final sent = playerCalls.firstWhere(
            (call) => call.method == 'setClips',
          );
          expect(
            ((sent.arguments as Map)['clips'] as List).map(
              (clip) => (clip as Map)['uri'],
            ),
            [networkUri.toString(), r'C:\synthetic\local.mp4'],
          );
        },
      );

      test('ignores a texture id it did not ask for off Windows', () async {
        await initController(textureId: 7);

        expect(controller.textureId, isNull);
      });
    });

    group('playback methods', () {
      setUp(() async {
        await initController();
      });

      test('play invokes native method', () async {
        await controller.play();

        expect(playerCalls.last.method, equals('play'));
      });

      test('play pauses other live controllers before starting', () async {
        final otherController = DivineVideoPlayerController();
        addTearDown(otherController.dispose);
        await otherController.initialize();

        playerCalls.clear();

        await otherController.play();

        expect(playerCalls, hasLength(2));
        expect(playerCalls.first.method, equals('pause'));
        expect(playerCalls.last.method, equals('play'));
      });

      test('play continues when pausing another controller fails', () async {
        final otherController = DivineVideoPlayerController();
        addTearDown(otherController.dispose);
        await otherController.initialize();

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              MethodChannel(
                'divine_video_player/player_${controller.playerId}',
              ),
              (call) async {
                playerCalls.add(call);
                if (call.method == 'pause') {
                  throw PlatformException(code: 'pause_failed');
                }
                return null;
              },
            );
        playerCalls.clear();

        await otherController.play();

        expect(playerCalls, hasLength(2));
        expect(playerCalls.first.method, equals('pause'));
        expect(playerCalls.last.method, equals('play'));
      });

      test(
        'play skips the native call when disposed while pausing a sibling',
        () async {
          final other = DivineVideoPlayerController();
          await other.initialize();
          final pauseReceived = Completer<void>();
          final pauseGate = Completer<void>();
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                MethodChannel(
                  'divine_video_player/player_${controller.playerId}',
                ),
                (call) async {
                  if (call.method == 'pause') {
                    pauseReceived.complete();
                    await pauseGate.future;
                  }
                  return null;
                },
              );

          final play = other.play();
          // The dispose has to land while play() is still held on the
          // sibling's pause, or the test passes without exercising the race.
          await pauseReceived.future;
          await other.dispose();
          // The native dispose removes the player's method channel, so any
          // later call on it finds no handler.
          final callsAfterDispose = <MethodCall>[];
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                MethodChannel('divine_video_player/player_${other.playerId}'),
                (call) async {
                  callsAfterDispose.add(call);
                  throw MissingPluginException();
                },
              );
          pauseGate.complete();

          await expectLater(play, completes);
          expect(callsAfterDispose, isEmpty);
        },
      );

      test('names both players when pausing a sibling fails', () async {
        final other = DivineVideoPlayerController(debugLabel: 'editor');
        addTearDown(other.dispose);
        await other.initialize();

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              MethodChannel(
                'divine_video_player/player_${controller.playerId}',
              ),
              (call) async {
                if (call.method == 'pause') {
                  throw PlatformException(code: 'pause_failed');
                }
                return null;
              },
            );

        await other.play();

        final entry = latestSiblingPauseFailureLog();
        expect(entry, isNotNull);
        // Both halves matter: who tried to pause, and which player refused.
        expect(entry!.message, contains('Player ${other.playerId} (editor)'));
        expect(entry.message, contains('Player ${controller.playerId}'));
      });

      test('play leaves others alone when not exclusive', () async {
        final backdrop = DivineVideoPlayerController(exclusivePlayback: false);
        addTearDown(backdrop.dispose);
        await backdrop.initialize();

        playerCalls.clear();

        await backdrop.play();

        expect(playerCalls.map((call) => call.method), equals(['play']));
      });

      test('play does not pause a non-exclusive controller', () async {
        final backdrop = DivineVideoPlayerController(exclusivePlayback: false);
        addTearDown(backdrop.dispose);
        await backdrop.initialize();

        playerCalls.clear();

        await controller.play();

        expect(playerCalls.map((call) => call.method), equals(['play']));
      });

      test('play names the siblings the exclusive rule paused', () async {
        final editor = DivineVideoPlayerController(debugLabel: 'cover');
        addTearDown(editor.dispose);
        await editor.initialize();

        await editor.play();

        final entry = latestExclusivePauseLog();
        expect(entry, isNotNull);
        // The victim is identified so a stopped player in a bug report can be
        // traced back to the screen that stopped it.
        expect(entry!.message, contains('Player ${controller.playerId}'));
        expect(
          entry.message,
          contains('Player ${editor.playerId} (cover)'),
        );
      });

      test('play logs no sibling pause when it is the only player', () async {
        await controller.dispose();
        final solo = DivineVideoPlayerController(debugLabel: 'solo');
        addTearDown(solo.dispose);
        await solo.initialize();
        await LogCaptureService().clearAllLogs();

        await solo.play();

        expect(latestExclusivePauseLog(), isNull);
      });

      test('pause invokes native method', () async {
        await controller.pause();

        expect(playerCalls.last.method, equals('pause'));
      });

      test('stop invokes native method', () async {
        await controller.stop();

        expect(playerCalls.last.method, equals('stop'));
      });

      test(
        'reuse retires the old frame wait before a new clip renders',
        () async {
          await controller.setSource(const VideoClip.file('/first.mp4'));
          final outgoing = controller.firstFrameRendered;
          await controller.prepareForReuse();
          await controller.setSource(const VideoClip.file('/second.mp4'));
          final incoming = controller.firstFrameRendered;
          expect(incoming, isNot(same(outgoing)));
          expect(await outgoing, isFalse);
          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                'divine_video_player/player_${controller.playerId}/events',
                const StandardMethodCodec().encodeSuccessEnvelope({
                  'status': 'ready',
                  'isFirstFrameRendered': true,
                  'sourceEpoch': 1,
                }),
                (_) {},
              );
          expect(await incoming, isTrue);
        },
      );

      test(
        'prepareForReuse resets state and drops stale source events',
        () async {
          const codec = StandardMethodCodec();
          final eventChannelName =
              'divine_video_player/player_${controller.playerId}/events';

          // Simulate a previously rendered frame at epoch 0.
          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                eventChannelName,
                codec.encodeSuccessEnvelope(<Object?, Object?>{
                  'status': 'playing',
                  'videoWidth': 720,
                  'videoHeight': 1280,
                  'isFirstFrameRendered': true,
                  'sourceEpoch': 0,
                }),
                (_) {},
              );
          expect(controller.state.isFirstFrameRendered, isTrue);
          expect(controller.state.videoHeight, equals(1280));

          await controller.prepareForReuse();

          expect(controller.state.isFirstFrameRendered, isFalse);
          expect(controller.state.videoWidth, equals(0));
          expect(controller.state.videoHeight, equals(0));
          expect(controller.state.status, equals(PlaybackStatus.idle));

          // A late event from epoch 0 must be ignored after prepareForReuse.
          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                eventChannelName,
                codec.encodeSuccessEnvelope(<Object?, Object?>{
                  'status': 'playing',
                  'videoWidth': 720,
                  'videoHeight': 1280,
                  'isFirstFrameRendered': true,
                  'sourceEpoch': 0,
                }),
                (_) {},
              );
          expect(controller.state.isFirstFrameRendered, isFalse);

          // Next setSource carries the bumped sourceEpoch (1), and epoch 1
          // events update state and complete firstFrameRendered normally.
          await controller.setSource(
            const VideoClip(uri: 'https://example.com/next.mp4'),
          );
          expect(playerCalls.last.method, equals('setClips'));
          expect(playerCalls.last.arguments, containsPair('sourceEpoch', 1));

          await TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .handlePlatformMessage(
                eventChannelName,
                codec.encodeSuccessEnvelope(<Object?, Object?>{
                  'status': 'ready',
                  'videoWidth': 720,
                  'videoHeight': 1280,
                  'isFirstFrameRendered': true,
                  'sourceEpoch': 1,
                }),
                (_) {},
              );
          expect(controller.state.isFirstFrameRendered, isTrue);
          expect(await controller.firstFrameRendered, isTrue);
        },
      );

      test(
        'reuse cancels a pending play while a sibling is pausing',
        () async {
          final sibling = DivineVideoPlayerController();
          addTearDown(sibling.dispose);
          await sibling.initialize();
          final pauseReceived = Completer<void>();
          final pauseGate = Completer<void>();
          final channel = MethodChannel(
            'divine_video_player/player_${sibling.playerId}',
          );
          final messenger =
              TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                ..setMockMethodCallHandler(channel, (call) async {
                  if (call.method == 'pause') {
                    pauseReceived.complete();
                    await pauseGate.future;
                  }
                  return null;
                });
          addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
          final play = controller.play();
          await pauseReceived.future;
          await controller.prepareForReuse();
          await controller.setSource(const VideoClip.file('/next.mp4'));
          pauseGate.complete();
          await play;
          expect(playerCalls.where((call) => call.method == 'play'), isEmpty);
        },
      );

      test(
        'prepareForReuse resets frame state and firstFrameRendered without '
        'calling stop',
        () async {
          eventController.add({
            'status': 'paused',
            'positionMs': 1500,
            'durationMs': 6000,
            'bufferedPositionMs': 3000,
            'currentClipIndex': 0,
            'clipCount': 1,
            'isLooping': true,
            'volume': 0.75,
            'playbackSpeed': 1.0,
            'isFirstFrameRendered': true,
            'videoWidth': 720,
            'videoHeight': 1280,
          });
          await Future<void>.delayed(Duration.zero);
          expect(controller.state.isFirstFrameRendered, isTrue);
          expect(await controller.firstFrameRendered, isTrue);

          playerCalls.clear();
          await controller.prepareForReuse();

          expect(playerCalls.where((c) => c.method == 'stop'), isEmpty);
          expect(playerCalls.where((c) => c.method == 'pause'), isEmpty);
          expect(controller.state.isFirstFrameRendered, isFalse);
          expect(controller.state.videoWidth, equals(0));
          expect(controller.state.videoHeight, equals(0));
          expect(controller.state.isLooping, isTrue);
          expect(controller.state.volume, equals(0.75));

          var nextRendered = false;
          unawaited(
            controller.firstFrameRendered.then((v) => nextRendered = v),
          );
          await Future<void>.delayed(Duration.zero);
          expect(nextRendered, isFalse);

          eventController.add({
            'status': 'paused',
            'positionMs': 0,
            'durationMs': 6000,
            'bufferedPositionMs': 6000,
            'currentClipIndex': 0,
            'clipCount': 1,
            'isLooping': true,
            'volume': 0.75,
            'playbackSpeed': 1.0,
            'isFirstFrameRendered': true,
            'videoWidth': 1080,
            'videoHeight': 1920,
          });
          await Future<void>.delayed(Duration.zero);
          expect(nextRendered, isTrue);
        },
      );

      test('prepareForReuse pauses when currently playing', () async {
        eventController.add({
          'status': 'playing',
          'positionMs': 1000,
          'durationMs': 6000,
          'bufferedPositionMs': 4000,
          'currentClipIndex': 0,
          'clipCount': 1,
          'isLooping': true,
          'volume': 1.0,
          'playbackSpeed': 1.0,
          'isFirstFrameRendered': true,
          'videoWidth': 720,
          'videoHeight': 1280,
        });
        await Future<void>.delayed(Duration.zero);
        expect(controller.state.isPlaying, isTrue);

        playerCalls.clear();
        await controller.prepareForReuse();

        expect(playerCalls.map((c) => c.method), equals(['pause']));
        expect(controller.state.isFirstFrameRendered, isFalse);
      });

      test('seekTo sends position in milliseconds', () async {
        await controller.seekTo(const Duration(seconds: 10));

        expect(playerCalls.last.method, equals('seekTo'));
        expect(
          playerCalls.last.arguments,
          containsPair('positionMs', 10000),
        );
      });

      test('setClipVolumes sends every volume, negatives as 0', () async {
        await controller.setClipVolumes([2.5, -1, 0.4]);

        expect(playerCalls.last.method, equals('setClipVolumes'));
        expect(
          playerCalls.last.arguments,
          containsPair('volumes', [2.5, 0.0, 0.4]),
        );
      });

      test(
        'setClipEqualizers sends every equalizer, flat ones as null',
        () async {
          const bass = AudioEqualizer(
            bands: [
              AudioEqualizerBand(
                type: AudioEqualizerBandType.lowShelf,
                frequency: 200,
                gain: 6,
              ),
            ],
          );
          await controller.setClipEqualizers([
            bass,
            null,
            const AudioEqualizer(
              bands: [
                AudioEqualizerBand(
                  type: AudioEqualizerBandType.peak,
                  frequency: 1000,
                ),
              ],
            ),
          ]);

          expect(playerCalls.last.method, equals('setClipEqualizers'));
          expect(
            playerCalls.last.arguments,
            containsPair('equalizers', [bass.toMap(), null, null]),
          );
        },
      );

      test('setVolume clamps and sends value', () async {
        await controller.setVolume(0.5);

        expect(playerCalls.last.method, equals('setVolume'));
        expect(
          playerCalls.last.arguments,
          containsPair('volume', 0.5),
        );
      });

      test('setVolume updates controller state immediately', () async {
        await controller.setVolume(0.5);

        expect(controller.state.volume, equals(0.5));
      });

      test('setVolume clamps below 0', () async {
        await controller.setVolume(-1);

        expect(
          playerCalls.last.arguments,
          containsPair('volume', 0.0),
        );
      });

      test('setVolume clamps above 1', () async {
        await controller.setVolume(2);

        expect(
          playerCalls.last.arguments,
          containsPair('volume', 1.0),
        );
      });

      test(
        'setVolume on Linux emits exactly one backend-driven update',
        () async {
          final fakeLinuxBackend = _ControllerFakeLinuxBackend();
          final states = <DivineVideoPlayerState>[];
          controller = DivineVideoPlayerController();
          DivineVideoPlayerController.debugForceLinuxBackend = true;
          DivineVideoPlayerController.linuxBackendFactory = () =>
              fakeLinuxBackend;

          await controller.initialize();
          controller.stateStream.listen(states.add);

          await controller.setVolume(0.5);

          expect(fakeLinuxBackend.lastVolume, 0.5);
          expect(controller.state.volume, 0.5);
          expect(states, hasLength(1));
          expect(states.single.volume, 0.5);
        },
      );

      test('setPlaybackSpeed sends speed', () async {
        await controller.setPlaybackSpeed(2);

        expect(playerCalls.last.method, equals('setPlaybackSpeed'));
        expect(
          playerCalls.last.arguments,
          containsPair('speed', 2.0),
        );
      });

      test('setLooping sends looping flag', () async {
        await controller.setLooping(looping: true);

        expect(playerCalls.last.method, equals('setLooping'));
        expect(
          playerCalls.last.arguments,
          containsPair('looping', true),
        );
      });

      test('jumpToClip sends index', () async {
        await controller.jumpToClip(2);

        expect(playerCalls.last.method, equals('jumpToClip'));
        expect(
          playerCalls.last.arguments,
          containsPair('index', 2),
        );
      });

      test('setFrameEffects sends the effects', () async {
        const effect = <String, Object?>{
          'id': 'test.echo',
          'params': {'intensity': 0.5},
          'startUs': 1000000,
          'endUs': null,
        };

        await controller.setFrameEffects(const [effect]);

        expect(playerCalls.last.method, equals('setFrameEffects'));
        expect(
          playerCalls.last.arguments,
          containsPair('effects', const [effect]),
        );
      });

      test('setFrameEffects does nothing on the Linux backend', () async {
        controller = DivineVideoPlayerController();
        DivineVideoPlayerController.debugForceLinuxBackend = true;
        DivineVideoPlayerController.linuxBackendFactory =
            _ControllerFakeLinuxBackend.new;
        await controller.initialize();
        playerCalls.clear();

        await controller.setFrameEffects(const [
          {'id': 'test.echo'},
        ]);

        expect(playerCalls, isEmpty);
      });
    });

    group('reportShownSize', () {
      List<MethodCall> shownSizeCalls() => playerCalls
          .where((call) => call.method == 'setFrameEffectsShownSize')
          .toList();

      setUp(() async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        controller = DivineVideoPlayerController(useTexture: true);
        await initController(textureId: 5);
      });

      test('sends the size a texture shows at on iOS and macOS', () async {
        controller.reportShownSize(#view, const Size(540, 960));
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        controller.reportShownSize(#view, const Size(270, 480));
        await pumpEventQueue();

        expect(shownSizeCalls().map((call) => call.arguments), [
          {'width': 540.0, 'height': 960.0},
          {'width': 270.0, 'height': 480.0},
        ]);
      });

      test('sends the largest size any widget shows the video at', () async {
        controller
          ..reportShownSize(#wide, const Size(300, 100))
          ..reportShownSize(#tall, const Size(100, 400));
        await pumpEventQueue();

        expect(shownSizeCalls().last.arguments, {
          'width': 300.0,
          'height': 400.0,
        });
      });

      test('does not send an unchanged size again', () async {
        controller
          ..reportShownSize(#view, const Size(540, 960))
          ..reportShownSize(#view, const Size(540, 960))
          ..reportShownSize(#other, const Size(100, 100));
        await pumpEventQueue();

        expect(shownSizeCalls(), hasLength(1));
      });

      test('forgets the size of a widget that stops showing it', () async {
        controller
          ..reportShownSize(#view, const Size(540, 960))
          ..reportShownSize(#view, null);
        await pumpEventQueue();

        expect(shownSizeCalls(), hasLength(2));
        expect(shownSizeCalls().last.arguments, isNull);
      });

      test('sends nothing on other platforms', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        controller.reportShownSize(#view, const Size(540, 960));
        await pumpEventQueue();

        expect(shownSizeCalls(), isEmpty);
      });

      test('sends nothing for a player without a texture', () async {
        await controller.dispose();
        controller = DivineVideoPlayerController();
        await initController();
        addTearDown(controller.dispose);

        controller.reportShownSize(#view, const Size(540, 960));
        await pumpEventQueue();

        expect(shownSizeCalls(), isEmpty);
      });

      test('sends nothing before initialize or after dispose', () async {
        final uninitialized = DivineVideoPlayerController(useTexture: true);
        addTearDown(uninitialized.dispose);
        // Sending would read the channel initialize sets up, and throw.
        expect(
          () => uninitialized.reportShownSize(#view, const Size(1, 1)),
          returnsNormally,
        );

        await controller.dispose();
        controller.reportShownSize(#view, const Size(540, 960));
        await pumpEventQueue();

        expect(shownSizeCalls(), isEmpty);
      });
    });

    group('setSource and setClips', () {
      setUp(() async {
        await initController();
      });

      test('setSource delegates to setClips', () async {
        const clip = VideoClip(uri: '/test.mp4');
        await controller.setSource(clip);

        expect(playerCalls.last.method, equals('setClips'));
        final clips =
            (playerCalls.last.arguments as Map)['clips'] as List<dynamic>;
        expect(clips, hasLength(1));
      });

      test('setClips sends serialized clips', () async {
        const clips = [
          VideoClip(
            uri: '/a.mp4',
            start: Duration(seconds: 1),
            end: Duration(seconds: 5),
          ),
          VideoClip(uri: '/b.mp4'),
        ];
        await controller.setClips(clips);

        expect(playerCalls.last.method, equals('setClips'));
        final sent =
            (playerCalls.last.arguments as Map)['clips'] as List<dynamic>;
        expect(sent, hasLength(2));
      });

      test('setClips rejects an empty clip list', () async {
        expect(
          () => controller.setClips(const []),
          throwsArgumentError,
        );
        expect(playerCalls, isEmpty);
      });

      test(
        'setClips includes startPositionMs when startPosition > zero',
        () async {
          const clips = [VideoClip(uri: '/a.mp4')];
          await controller.setClips(
            clips,
            startPosition: const Duration(seconds: 3),
          );

          final args = playerCalls.last.arguments as Map;
          expect(args['startPositionMs'], equals(3000));
        },
      );

      test('setClips resets firstFrameCompleter when completed', () async {
        // Complete the firstFrameCompleter by sending a state event.
        eventController.add({
          'status': 'playing',
          'isFirstFrameRendered': true,
          'positionMs': 0,
          'durationMs': 10000,
        });
        await Future<void>.delayed(Duration.zero);

        // The future should be completed.
        expect(controller.firstFrameRendered, completes);

        // Now setClips should reset it.
        await controller.setClips([const VideoClip(uri: '/c.mp4')]);

        // The new future should NOT be completed yet.
        var completed = false;
        unawaited(
          controller.firstFrameRendered.then((_) => completed = true),
        );
        await Future<void>.delayed(Duration.zero);
        expect(completed, isFalse);
      });

      test('setClips delegates to the Linux backend when active', () async {
        final fakeLinuxBackend = _ControllerFakeLinuxBackend();
        controller = DivineVideoPlayerController();
        DivineVideoPlayerController.debugForceLinuxBackend = true;
        DivineVideoPlayerController.linuxBackendFactory = () =>
            fakeLinuxBackend;

        await controller.initialize();
        await controller.setClips(
          const [VideoClip(uri: '/linux.mp4')],
          startPosition: const Duration(seconds: 4),
        );

        expect(fakeLinuxBackend.lastClips, hasLength(1));
        expect(
          fakeLinuxBackend.lastStartPosition,
          const Duration(seconds: 4),
        );
      });

      test(
        'setClips swallows PlatformException with code CANCELLED',
        () async {
          final id = controller.playerId;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                MethodChannel('divine_video_player/player_$id'),
                (call) async {
                  if (call.method == 'setClips') {
                    throw PlatformException(code: 'CANCELLED');
                  }
                  return null;
                },
              );

          // Must not throw.
          await expectLater(
            controller.setClips(const [VideoClip(uri: '/a.mp4')]),
            completes,
          );
        },
      );

      test(
        'setClips rethrows PlatformException with non-CANCELLED code',
        () async {
          final id = controller.playerId;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(
                MethodChannel('divine_video_player/player_$id'),
                (call) async {
                  if (call.method == 'setClips') {
                    throw PlatformException(code: 'ERROR');
                  }
                  return null;
                },
              );

          await expectLater(
            controller.setClips(const [VideoClip(uri: '/a.mp4')]),
            throwsA(isA<PlatformException>()),
          );
        },
      );
    });

    group('audio tracks', () {
      setUp(() async {
        await initController();
      });

      test('setAudioTracks sends serialized tracks', () async {
        const tracks = [
          AudioTrack(
            uri: '/audio.mp3',
            volume: 0.5,
            videoStartTime: Duration(seconds: 2),
          ),
        ];
        await controller.setAudioTracks(tracks);

        expect(playerCalls.last.method, equals('setAudioTracks'));
        final sent =
            (playerCalls.last.arguments as Map)['tracks'] as List<dynamic>;
        expect(sent, hasLength(1));
      });

      test('removeAllAudioTracks invokes native method', () async {
        await controller.removeAllAudioTracks();

        expect(
          playerCalls.last.method,
          equals('removeAllAudioTracks'),
        );
      });

      test('setAudioTrackVolume sends index and volume', () async {
        await controller.setAudioTrackVolume(1, 0.7);

        expect(
          playerCalls.last.method,
          equals('setAudioTrackVolume'),
        );
        expect(
          playerCalls.last.arguments,
          containsPair('index', 1),
        );
        expect(
          playerCalls.last.arguments,
          containsPair('volume', 0.7),
        );
      });

      test('setAudioTrackEqualizer sends index and equalizer', () async {
        const treble = AudioEqualizer(
          bands: [
            AudioEqualizerBand(
              type: AudioEqualizerBandType.highShelf,
              frequency: 3000,
              gain: -4,
            ),
          ],
        );
        await controller.setAudioTrackEqualizer(2, treble);

        expect(playerCalls.last.method, equals('setAudioTrackEqualizer'));
        expect(playerCalls.last.arguments, containsPair('index', 2));
        expect(
          playerCalls.last.arguments,
          containsPair('equalizer', treble.toMap()),
        );
      });

      test('setAudioTrackEqualizer leaves out a flat equalizer', () async {
        await controller.setAudioTrackEqualizer(0, const AudioEqualizer());

        expect(
          (playerCalls.last.arguments as Map).containsKey('equalizer'),
          isFalse,
        );
      });

      test('setAudioTrackVolume clamps below 0', () async {
        await controller.setAudioTrackVolume(0, -5);

        expect(
          playerCalls.last.arguments,
          containsPair('volume', 0.0),
        );
      });

      test('setAudioTrackVolume passes a boost above 1 through', () async {
        await controller.setAudioTrackVolume(0, 2.5);

        expect(
          playerCalls.last.arguments,
          containsPair('volume', 2.5),
        );
      });

      test(
        'setAudioTrackVolume delegates to the Linux backend when active',
        () async {
          final fakeLinuxBackend = _ControllerFakeLinuxBackend();
          controller = DivineVideoPlayerController();
          DivineVideoPlayerController.debugForceLinuxBackend = true;
          DivineVideoPlayerController.linuxBackendFactory = () =>
              fakeLinuxBackend;

          await controller.initialize();
          await controller.setAudioTrackVolume(2, 1.5);

          expect(fakeLinuxBackend.lastAudioTrackIndex, 2);
          expect(fakeLinuxBackend.lastAudioTrackVolume, 1.5);
        },
      );
    });

    group('event handling', () {
      setUp(() async {
        await initController();
      });

      test('updates state from event', () async {
        eventController.add({
          'status': 'playing',
          'positionMs': 5000,
          'durationMs': 30000,
          'bufferedPositionMs': 10000,
          'currentClipIndex': 1,
          'clipCount': 3,
          'isLooping': false,
          'volume': 0.8,
          'playbackSpeed': 1.5,
          'isFirstFrameRendered': true,
          'videoWidth': 1920,
          'videoHeight': 1080,
        });
        await Future<void>.delayed(Duration.zero);

        expect(controller.state.status, equals(PlaybackStatus.playing));
        expect(
          controller.state.position,
          equals(const Duration(seconds: 5)),
        );
        expect(
          controller.state.duration,
          equals(const Duration(seconds: 30)),
        );
        expect(controller.state.currentClipIndex, equals(1));
        expect(controller.state.videoWidth, equals(1920));
      });

      test('emits state on stateStream', () async {
        final states = <DivineVideoPlayerState>[];
        controller.stateStream.listen(states.add);

        eventController.add({'status': 'playing', 'positionMs': 1000});
        await Future<void>.delayed(Duration.zero);

        eventController.add({'status': 'paused', 'positionMs': 2000});
        await Future<void>.delayed(Duration.zero);

        expect(states, hasLength(2));
        expect(states[0].status, equals(PlaybackStatus.playing));
        expect(states[1].status, equals(PlaybackStatus.paused));
      });

      test(
        'delivers a completed loop once without storing the pulse',
        () async {
          final states = <DivineVideoPlayerState>[];
          controller.stateStream.listen(states.add);

          eventController.add({
            'status': 'buffering',
            'positionMs': 6000,
            'didCompleteLoop': true,
          });
          await pumpEventQueue();

          expect(states.single.didCompleteLoop, isTrue);
          expect(controller.state.isBuffering, isTrue);
          expect(controller.state.didCompleteLoop, isFalse);
          expect(controller.state, isNot(states.single));

          eventController
            ..add({'status': 'buffering', 'positionMs': 0})
            ..add({'status': 'playing', 'positionMs': 100});
          await pumpEventQueue();

          expect(
            states.map((state) => state.didCompleteLoop),
            [true, false, false],
          );
        },
      );

      test('completes firstFrameRendered on first frame', () async {
        var completed = false;
        unawaited(
          controller.firstFrameRendered.then((_) => completed = true),
        );

        eventController.add({
          'status': 'playing',
          'isFirstFrameRendered': true,
        });
        await Future<void>.delayed(Duration.zero);

        expect(completed, isTrue);
      });

      test(
        'does not double-complete firstFrameRendered',
        () async {
          eventController.add({
            'status': 'playing',
            'isFirstFrameRendered': true,
          });
          await Future<void>.delayed(Duration.zero);

          // Second event should not throw.
          eventController.add({
            'status': 'playing',
            'isFirstFrameRendered': true,
          });
          await Future<void>.delayed(Duration.zero);

          expect(controller.firstFrameRendered, completes);
        },
      );

      test(
        'completes firstFrameRendered with false on Windows when the media '
        'fails',
        () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final rendered = controller.firstFrameRendered;

          eventController.add({
            'status': 'error',
            'errorCode': 'decoder_error',
          });
          await pumpEventQueue();

          expect(await rendered, isFalse);
        },
      );

      test(
        'completes firstFrameRendered with false on Windows when stopped',
        () async {
          debugDefaultTargetPlatformOverride = TargetPlatform.windows;
          addTearDown(() => debugDefaultTargetPlatformOverride = null);
          final rendered = controller.firstFrameRendered;

          await controller.stop();

          expect(await rendered, isFalse);
        },
      );

      test(
        'leaves firstFrameRendered pending after an error elsewhere',
        () async {
          var completed = false;
          unawaited(
            controller.firstFrameRendered.then((_) => completed = true),
          );

          eventController.add({'status': 'error'});
          await pumpEventQueue();

          expect(controller.state.hasError, isTrue);
          expect(completed, isFalse);
        },
      );

      test('ignores non-Map events', () async {
        eventController.add(<Object?, Object?>{});
        await Future<void>.delayed(Duration.zero);

        // State should still be parsable (fromMap handles empty map).
        expect(controller.state.status, equals(PlaybackStatus.idle));
      });
    });

    group('error handling', () {
      setUp(() async {
        await initController();
      });

      test('handles event error by setting error status', () async {
        final states = <DivineVideoPlayerState>[];
        controller.stateStream.listen(states.add);

        eventController.addError('Test error');
        await Future<void>.delayed(Duration.zero);

        expect(states, hasLength(1));
        expect(states.first.status, equals(PlaybackStatus.error));
      });

      test('logs native errorMessage via developer.log', () async {
        final states = <DivineVideoPlayerState>[];
        controller.stateStream.listen(states.add);

        eventController.add(<Object?, Object?>{
          'status': 'error',
          'positionMs': 0,
          'durationMs': 0,
          'bufferedPositionMs': 0,
          'currentClipIndex': 0,
          'clipCount': 0,
          'isLooping': false,
          'volume': 1.0,
          'playbackSpeed': 1.0,
          'isFirstFrameRendered': false,
          'videoWidth': 0,
          'videoHeight': 0,
          'errorMessage': 'AVPlayer failed: codec not supported',
        });
        await Future<void>.delayed(Duration.zero);

        expect(states, hasLength(1));
        expect(states.first.status, equals(PlaybackStatus.error));
      });
    });

    group('dispose', () {
      test("invokes 'dispose' on global channel", () async {
        await initController();
        await controller.dispose();

        expect(
          globalCalls.where((c) => c.method == 'dispose'),
          isNotEmpty,
        );
      });

      test('is idempotent', () async {
        await initController();
        await controller.dispose();
        await controller.dispose(); // Should not throw.

        // Only one 'dispose' call.
        expect(
          globalCalls.where((c) => c.method == 'dispose'),
          hasLength(1),
        );
      });

      test('methods throw StateError after dispose', () async {
        await initController();
        await controller.dispose();

        expect(() => controller.play(), throwsStateError);
        expect(() => controller.pause(), throwsStateError);
      });

      test('disposes the Linux backend when active', () async {
        final fakeLinuxBackend = _ControllerFakeLinuxBackend();
        DivineVideoPlayerController.debugForceLinuxBackend = true;
        DivineVideoPlayerController.linuxBackendFactory = () =>
            fakeLinuxBackend;

        await controller.initialize();
        await controller.dispose();

        expect(fakeLinuxBackend.disposeCalls, 1);
      });

      test(
        'releases a Linux backend that initializes after disposal',
        () async {
          final ready = Completer<void>();
          final fakeLinuxBackend = _ControllerFakeLinuxBackend()
            ..initialization = ready.future;
          DivineVideoPlayerController.debugForceLinuxBackend = true;
          DivineVideoPlayerController.linuxBackendFactory = () =>
              fakeLinuxBackend;

          final initialization = controller.initialize();
          expect(fakeLinuxBackend.initializeCalls, 1);
          await controller.dispose();
          expect(fakeLinuxBackend.disposeCalls, 0);
          ready.complete();
          await initialization;
          await controller.dispose();

          expect(fakeLinuxBackend.disposeCalls, 1);
          expect(controller.isInitialized, isFalse);
          expect(DivineVideoPlayerController.liveControllerCount, 0);
        },
      );
    });

    group('liveControllerCount', () {
      test('is zero after resetIdCounterForTesting', () {
        expect(DivineVideoPlayerController.liveControllerCount, equals(0));
      });

      test('reflects live instances across initialize and dispose', () async {
        expect(DivineVideoPlayerController.liveControllerCount, equals(0));

        await initController();
        expect(DivineVideoPlayerController.liveControllerCount, equals(1));

        await controller.dispose();
        expect(DivineVideoPlayerController.liveControllerCount, equals(0));
      });
    });

    group('static methods', () {
      test('configureCache invokes global channel on Android', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.configureCache(
          maxSizeBytes: 100 * 1024 * 1024,
        );

        expect(globalCalls, hasLength(1));
        expect(globalCalls.first.method, equals('configureCache'));
        expect(
          globalCalls.first.arguments,
          containsPair('maxSizeBytes', 100 * 1024 * 1024),
        );
      });

      test('configureCache uses default size', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.configureCache();

        expect(
          globalCalls.first.arguments,
          containsPair('maxSizeBytes', kDefaultCacheMaxSizeBytes),
        );
      });

      test('preload invokes global channel with clips', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.preload([
          const VideoClip.network('https://example.com/video.mp4'),
        ]);

        expect(globalCalls, hasLength(1));
        expect(globalCalls.first.method, equals('preload'));
        final clips =
            (globalCalls.first.arguments as Map)['clips'] as List<dynamic>;
        expect(clips, hasLength(1));
      });

      test('disposeAll invokes global channel', () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.disposeAll();

        expect(globalCalls, hasLength(1));
        expect(globalCalls.first.method, equals('disposeAll'));
      });

      test('disposeAll is a no-op on Linux', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.disposeAll();

        expect(globalCalls, isEmpty);
      });

      test('disposeAll releases the native players on Windows', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.windows;
        addTearDown(() => debugDefaultTargetPlatformOverride = null);
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );
        addTearDown(
          () => TestDefaultBinaryMessengerBinding
              .instance
              .defaultBinaryMessenger
              .setMockMethodCallHandler(
                const MethodChannel('divine_video_player'),
                null,
              ),
        );

        await DivineVideoPlayerController.disposeAll();

        expect(globalCalls.map((call) => call.method), ['disposeAll']);
      });

      test('configureCache is a no-op on Linux', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.linux;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.configureCache();

        expect(globalCalls, isEmpty);
      });

      // AVFoundation never reads URLCache, so the Apple plugin has no cache
      // to configure; an earlier build replaced URLCache.shared for nothing.
      test('configureCache is a no-op on iOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.configureCache();

        expect(globalCalls, isEmpty);
      });

      test('configureCache is a no-op on macOS', () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
        addTearDown(
          () => debugDefaultTargetPlatformOverride = null,
        );
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              const MethodChannel('divine_video_player'),
              (call) async {
                globalCalls.add(call);
                return null;
              },
            );

        await DivineVideoPlayerController.configureCache();

        expect(globalCalls, isEmpty);
      });
    });
  });
}

class _TestStreamHandler extends MockStreamHandler {
  _TestStreamHandler(this._controller);

  final StreamController<Map<Object?, Object?>> _controller;
  StreamSubscription<Map<Object?, Object?>>? _subscription;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    _subscription = _controller.stream.listen(
      events.success,
      onError: (Object error) => events.error(code: 'error', message: '$error'),
      onDone: events.endOfStream,
    );
  }

  @override
  void onCancel(Object? arguments) {
    unawaited(_subscription?.cancel());
    _subscription = null;
  }
}

class _ControllerFakeLinuxBackend implements LinuxVideoPlayerBackend {
  Future<void>? initialization;
  int initializeCalls = 0;
  int disposeCalls = 0;
  List<VideoClip>? lastClips;
  Duration? lastStartPosition;
  int? lastAudioTrackIndex;
  double? lastAudioTrackVolume;
  double? lastVolume;
  int playCalls = 0;
  Duration? lastSeekPosition;
  late void Function(DivineVideoPlayerState state) _onStateChanged;

  @override
  Widget buildView({bool stretchToBox = false}) => const SizedBox.shrink();

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }

  @override
  Future<void> initialize({
    required void Function(DivineVideoPlayerState state) onStateChanged,
    required void Function(Object error) onError,
  }) async {
    initializeCalls++;
    _onStateChanged = onStateChanged;
    await initialization;
  }

  @override
  Future<void> jumpToClip(int index) async {}

  @override
  Future<void> pause() async {}

  @override
  Future<void> play() async {
    playCalls++;
  }

  @override
  Future<void> removeAllAudioTracks() async {}

  @override
  Future<void> seekTo(Duration position) async {
    lastSeekPosition = position;
  }

  @override
  Future<void> setAudioTrackVolume(int index, double volume) async {
    lastAudioTrackIndex = index;
    lastAudioTrackVolume = volume;
  }

  @override
  Future<void> setAudioTracks(List<AudioTrack> tracks) async {}

  @override
  Future<void> setClips(
    List<VideoClip> clips, {
    Duration? startPosition,
  }) async {
    lastClips = clips;
    lastStartPosition = startPosition;
  }

  @override
  Future<void> setLooping({required bool looping}) async {}

  @override
  Future<void> setPlaybackSpeed(double speed) async {}

  @override
  Future<void> setVolume(double volume) async {
    lastVolume = volume;
    _onStateChanged(
      DivineVideoPlayerState(
        status: PlaybackStatus.ready,
        volume: volume,
      ),
    );
  }

  @override
  Future<void> stop() async {}
}
