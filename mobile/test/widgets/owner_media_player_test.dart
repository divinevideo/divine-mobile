// ABOUTME: Tests the player for a file only its owner may open.
// ABOUTME: Covers the signed request and trying again after a refusal.

import 'dart:async';

import 'package:divine_video_player/divine_video_player.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/viewer_auth_result.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/services/media_viewer_auth_service.dart';
import 'package:openvine/widgets/owner_media_player.dart';

import '../helpers/divine_video_player_channel.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockMediaViewerAuthService extends Mock
    implements MediaViewerAuthService {}

class _PlayerEvents extends MockStreamHandler {
  MockStreamHandlerEventSink? sink;

  @override
  void onListen(Object? arguments, MockStreamHandlerEventSink events) {
    sink = events;
  }

  @override
  void onCancel(Object? arguments) {
    sink = null;
  }
}

void main() {
  group(OwnerMediaPlayer, () {
    const globalChannel = MethodChannel('divine_video_player');
    final l10n = lookupAppLocalizations(const Locale('en'));
    final hash = 'ab' * 32;
    late _MockMediaViewerAuthService auth;
    late List<MethodCall> calls;
    late _PlayerEvents events;

    setUp(() {
      auth = _MockMediaViewerAuthService();
      calls = [];
      events = _PlayerEvents();
      DivineVideoPlayerController.resetIdCounterForTesting();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(
            globalChannel,
            (call) async => call.method == 'create' ? {'textureId': 1} : null,
          );
    });

    tearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(globalChannel, null),
    );

    Future<void> pumpPlayer(WidgetTester tester) async {
      when(() => auth.canCreatePassiveHeaders).thenReturn(true);
      when(
        () => auth.createAuthHeaders(
          sha256Hash: any(named: 'sha256Hash'),
          serverUrl: any(named: 'serverUrl'),
        ),
      ).thenAnswer(
        (_) async => const ViewerAuthAuthorized({'Authorization': 'Nostr x'}),
      );
      for (final playerId in [0, 1]) {
        installMockDivineVideoPlayer(
          playerId: playerId,
          onMethodCall: (call) async {
            calls.add(call);
            return null;
          },
          streamHandler: events,
        );
      }
      await tester.pumpWidget(
        testMaterialApp(
          home: OwnerMediaPlayer(
            video: VideoEvent(
              id: 'cd' * 32,
              pubkey: testPubkeyFromSeed(1),
              createdAt: 1798000000,
              content: '',
              timestamp: DateTime(2026, 12, 29),
              videoUrl: 'https://media.example.com/$hash.mp4',
            ),
          ),
          additionalOverrides: [
            mediaViewerAuthServiceProvider.overrideWithValue(auth),
          ],
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('signs for the file and plays it', (tester) async {
      await pumpPlayer(tester);

      verify(
        () => auth.createAuthHeaders(
          sha256Hash: hash,
          serverUrl: 'https://media.example.com',
        ),
      ).called(1);
      final source = calls.firstWhere((call) => call.method == 'setClips');
      expect('${source.arguments}', contains('Nostr x'));
      expect(calls.map((call) => call.method), contains('play'));
    });

    testWidgets('offers another try when the file is refused', (tester) async {
      await pumpPlayer(tester);
      events.sink!.success({'status': 'error', 'errorMessage': '404'});
      await tester.pump();
      await tester.pump();
      expect(find.byType(DivineVideoPlayer), findsNothing);
      calls.clear();

      await tester.tap(find.text(l10n.commonRetry));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(calls.map((call) => call.method), contains('play'));
      expect(find.text(l10n.commonRetry), findsNothing);
    });

    testWidgets(
      'skips configuring the player if unmounted during initialization',
      (tester) async {
        final initCompleter = Completer<Map<String, Object?>>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(
              globalChannel,
              (call) => call.method == 'create'
                  ? initCompleter.future
                  : Future<Object?>.value(),
            );
        when(() => auth.canCreatePassiveHeaders).thenReturn(true);
        when(
          () => auth.createAuthHeaders(
            sha256Hash: any(named: 'sha256Hash'),
            serverUrl: any(named: 'serverUrl'),
          ),
        ).thenAnswer(
          (_) async => const ViewerAuthAuthorized({'Authorization': 'Nostr x'}),
        );
        installMockDivineVideoPlayer(
          onMethodCall: (call) async {
            calls.add(call);
            return null;
          },
          streamHandler: events,
        );

        await tester.pumpWidget(
          testMaterialApp(
            home: OwnerMediaPlayer(
              video: VideoEvent(
                id: 'cd' * 32,
                pubkey: testPubkeyFromSeed(1),
                createdAt: 1798000000,
                content: '',
                timestamp: DateTime(2026, 12, 29),
                videoUrl: 'https://media.example.com/$hash.mp4',
              ),
            ),
            additionalOverrides: [
              mediaViewerAuthServiceProvider.overrideWithValue(auth),
            ],
          ),
        );
        await tester.pump();

        await tester.pumpWidget(const SizedBox.shrink());
        initCompleter.complete({'textureId': 1});
        await tester.pump();

        expect(calls.map((call) => call.method), isNot(contains('setLooping')));
        expect(calls.map((call) => call.method), isNot(contains('setClips')));
      },
    );
  });
}
