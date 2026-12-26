// ABOUTME: Exercises transfer deadlines without network or wall-clock waits.

import 'dart:async';

import 'package:blossom_upload_service/src/upload_watchdog.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('watchUpload', () {
    testWidgets('only advancing progress extends the idle budget', (
      tester,
    ) async {
      late CancelToken token;
      late void Function(double) progress;
      final result = watchUpload(
        deadline: const Duration(minutes: 10),
        stalled: () => 'stalled',
        transfer: (cancel, advance, restart) {
          token = cancel;
          progress = advance;
          return Completer<String>().future;
        },
      );
      await tester.pump(const Duration(seconds: 80));
      progress(0.5);
      await tester.pump(const Duration(seconds: 80));
      expect(token.isCancelled, isFalse);
      progress(0.5);
      progress(0.3);
      await tester.pump(const Duration(seconds: 10));
      expect(await result, 'stalled');
      expect(token.isCancelled, isTrue);
      progress(0.8);
    });

    testWidgets('a fallback has its own progress and the original deadline', (
      tester,
    ) async {
      late CancelToken token;
      late void Function(double) progress;
      late void Function() begin;
      final result = watchUpload(
        deadline: const Duration(minutes: 4),
        stalled: () => 'stalled',
        transfer: (cancel, advance, restart) {
          token = cancel;
          progress = advance;
          begin = restart;
          return Completer<String>().future;
        },
      );
      progress(0.9);
      await tester.pump(const Duration(seconds: 80));
      begin();
      await tester.pump(const Duration(seconds: 80));
      expect(token.isCancelled, isFalse);
      progress(0.3);
      await tester.pump(const Duration(seconds: 79));
      expect(token.isCancelled, isFalse);
      final expired = expectLater(result, throwsA(isA<TimeoutException>()));
      await tester.pump(const Duration(seconds: 1));
      await expired;
      expect(token.isCancelled, isTrue);
    });

    testWidgets('a completed upload retires both timers', (tester) async {
      late CancelToken token;
      expect(
        await watchUpload(
          deadline: const Duration(minutes: 10),
          stalled: () => 'stalled',
          transfer: (cancel, advance, restart) async {
            token = cancel;
            advance(1);
            return 'success';
          },
        ),
        'success',
      );
      await tester.pump(const Duration(minutes: 11));
      expect(token.isCancelled, isFalse);
    });
  });
}
