// ABOUTME: Static guards for stereo capture from the iPhone's built-in mics.
// ABOUTME: Pins left/right per camera, the mono fallbacks and the track format.

import 'package:flutter_test/flutter_test.dart';

import 'helpers/native_source.dart';

void main() {
  group('iOS stereo audio contract', () {
    late final String controllerSource;
    late final String stereoSource;
    late final String forMainCamera;
    late final String applyLayout;
    late final String attachAudioToSession;
    late final String startRecordingAfterAudioReady;

    setUpAll(() {
      controllerSource = readDarwinNativeSource('CameraController.swift');
      stereoSource = readDarwinNativeSource('StereoAudioInput.swift');
      forMainCamera = declarationAt(
        stereoSource,
        'static func forMainCamera(',
      );
      applyLayout = declarationAt(stereoSource, 'static func apply(');
      attachAudioToSession = declarationAt(
        controllerSource,
        'private func attachAudioToSessionIfNeeded(',
      );
      startRecordingAfterAudioReady = declarationAt(
        controllerSource,
        'private func startRecordingAfterAudioReady(',
      );
    });

    group('left and right', () {
      test('follow the back camera from the back data source', () {
        expect(
          forMainCamera,
          contains('return .stereo(facing: .back, orientation: .portrait)'),
        );
      });

      test('follow the front picture, mirrored or not', () {
        // The front data source's left is the left of the unmirrored front
        // picture; a mirrored picture needs the channels swapped, which the
        // upside-down orientation does without turning the mics away from
        // the user.
        expect(forMainCamera, contains('facing: .front,'));
        expect(
          forMainCamera,
          contains('orientation: mirrored ? .portraitUpsideDown : .portrait'),
        );
      });

      test('follow the installed camera, not the requested one', () {
        // A failed flip leaves currentLens on the camera that never opened.
        expect(
          controllerSource,
          contains('position: videoDevice?.position ?? currentLens,'),
        );
      });

      test('stay mono with two cameras facing opposite ways', () {
        expect(
          forMainCamera,
          contains('if dualCamera { return .mono(reason: "dualCamera") }'),
        );
      });
    });

    group('microphone selection', () {
      test('asks for stereo only while the built-in mic is routed', () {
        // A wired or USB microphone keeps whatever it delivers; the stereo
        // pattern is a property of the built-in mic's data sources.
        expect(applyLayout, contains('guard routed.portType == .builtInMic'));
      });

      test('lets only the microphone picker override the routed input', () {
        // setPreferredInput would pull the recording off an external
        // microphone the user plugged in on purpose. The microphone picker
        // is the one caller: it passes the port the user chose, and with no
        // choice nil, which hands the pick back to iOS.
        const call = 'setPreferredInput(';
        final picker = declarationAt(
          controllerSource,
          'private func applyPreferredInput(',
        );
        final chosenPort = declarationAt(
          controllerSource,
          'private func preferredInputPort(',
        );
        expect(stereoSource, isNot(contains(call)));
        expect(call.allMatches(controllerSource), hasLength(1));
        expect(picker, contains('try session.${call}port)'));
        expect(
          chosenPort,
          contains('guard let id = preferredAudioInputId else { return nil }'),
        );
      });

      test('falls back to mono when the system refuses stereo', () {
        // A refused request must never cost the recording its sound.
        expect(applyLayout, contains('} catch {'));
        expect(applyLayout, contains('clearStereoPreference(session)'));
        expect(applyLayout, contains('"mono(stereoRefused: '));
        expect(applyLayout, contains('refused: true'));
      });

      test('stops asking after a refusal instead of restarting the mic', () {
        // Otherwise every attach, the record tap's included, reads the mono
        // fallback as out of date and restarts the capture to ask again.
        expect(
          controllerSource,
          contains(
            'if isStereoRefused { return .mono(reason: "stereoRefused") }',
          ),
        );
        expect(controllerSource, contains('isStereoRefused = true'));
      });

      test('hands the mic back without a stereo pattern on release', () {
        // The selection lives on the app-wide audio session, which the
        // editor's mono voice-over recorder uses next.
        final release = declarationAt(controllerSource, 'func release(');
        expect(release, contains('.mono(reason: "released")'));
      });

      test('re-points the mics only with the capture stopped and no take', () {
        // A capture session left running across the route change delivers
        // digital silence, and stopping it under an open take cuts its sound.
        final repoint = declarationAt(
          attachAudioToSession,
          'if !self.isRecording, self.recordingWindow == nil,',
        );
        expect(repoint, contains('existing.stopRunning()'));
        expect(
          repoint.indexOf('existing.stopRunning()'),
          lessThan(repoint.indexOf('applyStereoInputLayout(to: session)')),
        );
      });

      test('leaves the mics alone when a reconfigure runs under a take', () {
        // Interruption recovery reconfigures the session even while
        // recording; a mic change there would switch the channel count of
        // the open take.
        final configure = declarationAt(
          controllerSource,
          'private func configureAudioSessionForRecording(',
        );
        expect(
          configure,
          contains(
            'if !isRecording, recordingWindow == nil {\n'
            '                applyStereoInputLayout(to: audioSession)',
          ),
        );
      });
    });

    group('audio track', () {
      test('forgets the cached channel count on a route change', () {
        // A record tap after switching inputs must not encode with the
        // channel count the previous route delivered.
        expect(
          controllerSource,
          contains('AVAudioSession.routeChangeNotification'),
        );
        final handler = declarationAt(
          controllerSource,
          '@objc private func handleAudioRouteChange(',
        );
        expect(handler, contains('self?.deliveredAudioChannelCount = nil'));
      });

      test('is encoded with the channel count the capture delivers', () {
        // A literal count either downmixes real stereo or writes a mono
        // capture as two copies of itself.
        expect(controllerSource, isNot(contains('AVNumberOfChannelsKey: 1')));
        expect(
          startRecordingAfterAudioReady,
          contains('RecordingAudioFormat.settings(channels: audioChannels)'),
        );
        expect(
          stereoSource,
          contains('(delivered ?? hint) == 2 ? 2 : 1'),
        );
      });

      test('doubles the AAC bitrate for two channels only', () {
        expect(
          stereoSource,
          contains('AVEncoderBitRateKey: channels == 2 ? 128_000 : 64000'),
        );
      });

      test('stays mono on the Mac', () {
        expect(controllerSource, contains('let audioChannels = 1'));
      });

      test('logs the channel counts of every finished clip', () {
        // A stereo file built from a one-channel capture must be visible in
        // the log without pulling the file off the device.
        expect(controllerSource, contains('audioChannels=encoded:'));
        expect(controllerSource, contains('peakDbByChannel=['));
      });
    });
  });
}
