import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/main_editor/video_editor_main_bloc.dart';
import 'package:openvine/widgets/video_editor/main_editor/pause_preview_while.dart';

void main() {
  group('pausePreviewWhile', () {
    late VideoEditorMainBloc bloc;
    late Completer<int> picker;

    setUp(() {
      bloc = VideoEditorMainBloc();
      picker = Completer<int>();
    });

    tearDown(() => bloc.close());

    test('plays on once the picker closes when it was playing', () async {
      bloc.add(const VideoEditorPlaybackChanged(isPlaying: true));
      await pumpEventQueue();

      final result = pausePreviewWhile(bloc, () => picker.future);
      await pumpEventQueue();
      expect(bloc.state.isExternalPauseRequested, isTrue);

      picker.complete(7);
      expect(await result, equals(7));
      await pumpEventQueue();
      expect(bloc.state.isExternalPauseRequested, isFalse);
    });

    test('stays paused when it was paused', () async {
      final result = pausePreviewWhile(bloc, () => picker.future);
      picker.complete(7);
      await result;
      await pumpEventQueue();

      expect(bloc.state.isExternalPauseRequested, isTrue);
    });

    test('plays on when the picker fails', () async {
      bloc.add(const VideoEditorPlaybackChanged(isPlaying: true));
      await pumpEventQueue();

      final result = pausePreviewWhile(bloc, () => picker.future);
      final failure = expectLater(result, throwsStateError);
      picker.completeError(StateError('picker'));
      await failure;
      await pumpEventQueue();

      expect(bloc.state.isExternalPauseRequested, isFalse);
    });

    test('returns the pick when the editor is gone by then', () async {
      bloc.add(const VideoEditorPlaybackChanged(isPlaying: true));
      await pumpEventQueue();

      final result = pausePreviewWhile(bloc, () => picker.future);
      await bloc.close();
      picker.complete(7);

      expect(await result, equals(7));
    });
  });
}
