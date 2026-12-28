// ABOUTME: Tests for LastEditorToolCubit: the stored tool, picking another and
// ABOUTME: a write that fails.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/last_editor_tool/last_editor_tool_cubit.dart';
import 'package:openvine/models/video_editor/video_editor_tool.dart';
import 'package:openvine/repositories/editor_view_repository.dart';

class _MockEditorViewRepository extends Mock implements EditorViewRepository {}

void main() {
  group(LastEditorToolCubit, () {
    late _MockEditorViewRepository repository;

    setUp(() {
      repository = _MockEditorViewRepository();
      when(() => repository.lastTool).thenReturn(VideoEditorTool.text);
    });

    LastEditorToolCubit build() => LastEditorToolCubit(repository: repository);

    test('starts with the stored tool', () async {
      final cubit = build();
      addTearDown(cubit.close);

      expect(cubit.state, VideoEditorTool.text);
    });

    blocTest<LastEditorToolCubit, VideoEditorTool>(
      'offers and saves the picked tool',
      setUp: () => when(
        () => repository.saveLastTool(VideoEditorTool.stickers),
      ).thenAnswer((_) async {}),
      build: build,
      act: (cubit) => cubit.toolPicked(VideoEditorTool.stickers),
      expect: () => [VideoEditorTool.stickers],
      verify: (_) => verify(
        () => repository.saveLastTool(VideoEditorTool.stickers),
      ).called(1),
    );

    blocTest<LastEditorToolCubit, VideoEditorTool>(
      'still offers the picked tool when saving it fails',
      setUp: () => when(
        () => repository.saveLastTool(VideoEditorTool.stickers),
      ).thenThrow(Exception('disk full')),
      build: build,
      act: (cubit) => cubit.toolPicked(VideoEditorTool.stickers),
      expect: () => [VideoEditorTool.stickers],
      errors: () => [isA<Exception>()],
    );
  });
}
