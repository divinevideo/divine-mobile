import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/heartbeat_pulse.dart';

void main() {
  group(HeartbeatPulse, () {
    group('pumpAt and swellAt', () {
      test('pump and swell as the Android and Swift pulses do', () {
        // Worked out independently of all three; the Kotlin and Swift tests
        // pin the same numbers, so the tile beats as the renderers do.
        const cases = [
          (0.05, 0.9942659075715219, 0.9505087124623928),
          (0.13, 0.4369148613280988, 0.7881209991143356),
          (0.3, 0.6440563180737157, 0.9513610737876592),
          (0.62, 0.0011433453410998199, 0.019446034716361006),
        ];
        for (final (seconds, pump, swell) in cases) {
          expect(
            HeartbeatPulse.pumpAt(seconds),
            closeTo(pump, 1e-12),
            reason: '$seconds s',
          );
          expect(
            HeartbeatPulse.swellAt(seconds),
            closeTo(swell, 1e-12),
            reason: '$seconds s',
          );
        }
      });

      test('beat a lub and then a weaker dub', () {
        const rise = HeartbeatPulse.pumpRiseSeconds;
        final lub = HeartbeatPulse.pumpAt(rise);
        final dub = HeartbeatPulse.pumpAt(HeartbeatPulse.dubSeconds + rise);

        expect(lub, closeTo(1, 1e-3));
        expect(dub, closeTo(HeartbeatPulse.dubPump, 0.04));
        // Between the two the picture settles most of the way back.
        expect(
          HeartbeatPulse.pumpAt(HeartbeatPulse.dubSeconds),
          lessThan(0.1),
        );
      });

      test('start and end at rest, so one beat leads into the next', () {
        for (final seconds in [-0.1, 0.0, HeartbeatPulse.beatSeconds, 0.8]) {
          expect(HeartbeatPulse.pumpAt(seconds), 0, reason: '$seconds s');
          expect(HeartbeatPulse.swellAt(seconds), 0, reason: '$seconds s');
        }
      });

      test('never swell past full', () {
        for (var step = 0; step <= 700; step++) {
          final seconds = step / 1000;
          expect(HeartbeatPulse.swellAt(seconds), lessThanOrEqualTo(1));
          expect(HeartbeatPulse.pumpAt(seconds), lessThanOrEqualTo(1 + 1e-12));
        }
      });
    });
  });
}
