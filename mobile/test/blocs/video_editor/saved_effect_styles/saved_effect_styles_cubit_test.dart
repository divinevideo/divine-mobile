// ABOUTME: Tests for SavedEffectStylesCubit: loading the saved styles and
// ABOUTME: routing save, rename, delete and reorder through the repository.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_editor/saved_effect_styles/saved_effect_styles_cubit.dart';
import 'package:openvine/models/video_editor/editor_video_effect.dart';
import 'package:openvine/models/video_editor/effect_style.dart';
import 'package:openvine/models/video_editor/saved_effect_style.dart';
import 'package:openvine/repositories/saved_effect_style_repository.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show VideoEffectType;

class _MockSavedEffectStyleRepository extends Mock
    implements SavedEffectStyleRepository {}

void main() {
  final style = EffectStyle(
    effects: [
      EditorVideoEffect.of(
        id: 'glitch',
        type: const EditorEffectType.builtIn(VideoEffectType.glitch),
        intensity: 0.4,
      ),
    ],
  );

  SavedEffectStyle saved(String id, {int orderIndex = 0}) => SavedEffectStyle(
    id: id,
    name: 'Style $id',
    style: style,
    createdAt: DateTime(2026, 12, 9),
    orderIndex: orderIndex,
  );

  final a = saved('a');
  final b = saved('b', orderIndex: 1);
  final c = saved('c', orderIndex: 2);

  group(SavedEffectStylesCubit, () {
    late _MockSavedEffectStyleRepository repository;

    setUp(() {
      repository = _MockSavedEffectStyleRepository();
    });

    setUpAll(() {
      registerFallbackValue(style);
    });

    group('load', () {
      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'emits loading then the saved styles',
        setUp: () {
          when(() => repository.getStyles()).thenAnswer((_) async => [a, b]);
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        act: (cubit) => cubit.load(),
        expect: () => [
          const SavedEffectStylesState(
            status: SavedEffectStylesStatus.loading,
          ),
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.ready,
            styles: [a, b],
          ),
        ],
      );

      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'reports a failure and keeps the list empty when the read throws',
        setUp: () {
          when(
            () => repository.getStyles(),
          ).thenThrow(StateError('database closed'));
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        act: (cubit) => cubit.load(),
        expect: () => const [
          SavedEffectStylesState(status: SavedEffectStylesStatus.loading),
          SavedEffectStylesState(status: SavedEffectStylesStatus.failure),
        ],
        errors: () => [isA<StateError>()],
      );
    });

    group('save', () {
      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'writes through the repository and reloads the list',
        setUp: () {
          when(
            () => repository.save(
              rawName: any(named: 'rawName'),
              style: any(named: 'style'),
            ),
          ).thenAnswer((_) async => a);
          when(() => repository.getStyles()).thenAnswer((_) async => [a]);
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        act: (cubit) => cubit.save(name: 'Neon', style: style),
        expect: () => [
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.ready,
            styles: [a],
          ),
        ],
        verify: (_) {
          verify(
            () => repository.save(rawName: 'Neon', style: style),
          ).called(1);
        },
      );

      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'keeps the loaded list and reports a failure when the write throws',
        setUp: () {
          when(
            () => repository.save(
              rawName: any(named: 'rawName'),
              style: any(named: 'style'),
            ),
          ).thenThrow(StateError('disk full'));
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        seed: () => SavedEffectStylesState(
          status: SavedEffectStylesStatus.ready,
          styles: [a],
        ),
        act: (cubit) => cubit.save(name: 'Neon', style: style),
        expect: () => [
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.failure,
            styles: [a],
          ),
        ],
        errors: () => [isA<StateError>()],
        verify: (_) => verifyNever(() => repository.getStyles()),
      );
    });

    group('rename', () {
      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'renames through the repository and reloads',
        setUp: () {
          when(
            () => repository.rename(
              id: any(named: 'id'),
              rawName: any(named: 'rawName'),
            ),
          ).thenAnswer((_) async => true);
          when(
            () => repository.getStyles(),
          ).thenAnswer((_) async => [a.copyWith(name: 'Retro')]);
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        act: (cubit) => cubit.rename(id: 'a', name: 'Retro'),
        expect: () => [
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.ready,
            styles: [a.copyWith(name: 'Retro')],
          ),
        ],
        verify: (_) {
          verify(() => repository.rename(id: 'a', rawName: 'Retro')).called(1);
        },
      );
    });

    group('delete', () {
      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'deletes through the repository and reloads',
        setUp: () {
          when(() => repository.delete(any())).thenAnswer((_) async => true);
          when(() => repository.getStyles()).thenAnswer((_) async => [b]);
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        seed: () => SavedEffectStylesState(
          status: SavedEffectStylesStatus.ready,
          styles: [a, b],
        ),
        act: (cubit) => cubit.delete('a'),
        expect: () => [
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.ready,
            styles: [b],
          ),
        ],
        verify: (_) => verify(() => repository.delete('a')).called(1),
      );
    });

    group('reorder', () {
      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'shows the new order at once, then persists and reloads it',
        setUp: () {
          when(() => repository.reorder(any())).thenAnswer((_) async {});
          when(() => repository.getStyles()).thenAnswer(
            (_) async => [
              c.copyWith(orderIndex: 0),
              a.copyWith(orderIndex: 1),
              b.copyWith(orderIndex: 2),
            ],
          );
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        seed: () => SavedEffectStylesState(
          status: SavedEffectStylesStatus.ready,
          styles: [a, b, c],
        ),
        // Dragging the last row to the top: the target index is the final
        // position, as ReorderableListView.onReorderItem reports it.
        act: (cubit) => cubit.reorder(2, 0),
        expect: () => [
          SavedEffectStylesState(
            status: SavedEffectStylesStatus.ready,
            styles: [
              c.copyWith(orderIndex: 0),
              a.copyWith(orderIndex: 1),
              b.copyWith(orderIndex: 2),
            ],
          ),
        ],
        verify: (_) {
          verify(() => repository.reorder(['c', 'a', 'b'])).called(1);
        },
      );

      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'moves a row down to the end',
        setUp: () {
          when(() => repository.reorder(any())).thenAnswer((_) async {});
          when(() => repository.getStyles()).thenAnswer(
            (_) async => [
              b.copyWith(orderIndex: 0),
              c.copyWith(orderIndex: 1),
              a.copyWith(orderIndex: 2),
            ],
          );
        },
        build: () => SavedEffectStylesCubit(repository: repository),
        seed: () => SavedEffectStylesState(
          status: SavedEffectStylesStatus.ready,
          styles: [a, b, c],
        ),
        act: (cubit) => cubit.reorder(0, 2),
        verify: (_) {
          verify(() => repository.reorder(['b', 'c', 'a'])).called(1);
        },
      );

      blocTest<SavedEffectStylesCubit, SavedEffectStylesState>(
        'ignores a drop back onto the same position',
        build: () => SavedEffectStylesCubit(repository: repository),
        seed: () => SavedEffectStylesState(
          status: SavedEffectStylesStatus.ready,
          styles: [a, b, c],
        ),
        act: (cubit) => cubit.reorder(1, 1),
        expect: () => const <SavedEffectStylesState>[],
        verify: (_) => verifyNever(() => repository.reorder(any())),
      );
    });
  });
}
