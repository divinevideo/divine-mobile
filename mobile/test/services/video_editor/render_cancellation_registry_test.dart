import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/video_editor/render_cancellation_registry.dart';
import 'package:pro_video_editor/pro_video_editor.dart'
    show RenderCanceledException;

void main() {
  group(RenderCancellationRegistry, () {
    tearDown(RenderCancellationRegistry.reset);

    test('records cancellation for the current render generation', () {
      final token = RenderCancellationRegistry.start('render-task');

      RenderCancellationRegistry.cancel('render-task');

      expect(
        RenderCancellationRegistry.isCancellationRequested('render-task'),
        isTrue,
      );
      expect(
        RenderCancellationRegistry.consumeCancellation('render-task'),
        isTrue,
      );
      expect(
        RenderCancellationRegistry.isCancellationRequested('render-task'),
        isFalse,
      );
      RenderCancellationRegistry.finish('render-task', token);
    });

    test('new generations clear stale cancellations', () {
      final oldToken = RenderCancellationRegistry.start('render-task');
      RenderCancellationRegistry.cancel('render-task');

      final newToken = RenderCancellationRegistry.start('render-task');

      expect(
        RenderCancellationRegistry.isCancellationRequested('render-task'),
        isFalse,
      );
      RenderCancellationRegistry.finish('render-task', oldToken);
      expect(
        RenderCancellationRegistry.isCancellationRequested('render-task'),
        isFalse,
      );
      RenderCancellationRegistry.finish('render-task', newToken);
    });

    test('throwIfRequested consumes a cancel aimed at the owning export', () {
      RenderCancellationRegistry.start('export');
      RenderCancellationRegistry.start('export_clip_0_normalized');
      RenderCancellationRegistry.cancel('export');

      expect(
        () => RenderCancellationRegistry.throwIfRequested(
          'export_clip_0_normalized',
          'export',
        ),
        throwsA(isA<RenderCanceledException>()),
      );
      // Consumed: the same intermediate pass does not throw twice for one
      // cancel, and the owner's flag is gone as well.
      expect(
        () => RenderCancellationRegistry.throwIfRequested(
          'export_clip_0_normalized',
          'export',
        ),
        returnsNormally,
      );
      expect(
        RenderCancellationRegistry.isCancellationRequested('export'),
        isFalse,
      );
    });

    test('startIfIdle reuses an active generation', () {
      final token = RenderCancellationRegistry.start('render-task');

      final generation = RenderCancellationRegistry.startIfIdle('render-task');

      expect(generation.started, isFalse);
      expect(identical(generation.token, token), isTrue);
    });

    test('a replacement stops the old wait and keeps the new one', () async {
      final first = RenderCancellationRegistry.start('export');
      final download = Completer<void>();
      final firstResult = expectLater(
        first.waitFor(download.future),
        throwsA(isA<RenderCanceledException>()),
      );

      final second = RenderCancellationRegistry.start('export');
      final secondResult = second.waitFor(download.future);
      await firstResult;

      download.complete();
      await secondResult;
      RenderCancellationRegistry.finish('export', second);
    });
  });
}
