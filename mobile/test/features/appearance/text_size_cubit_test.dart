import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';

class _MockTextSizeRepository extends Mock implements TextSizeRepository {}

void main() {
  group(TextSizeCubit, () {
    late _MockTextSizeRepository repository;

    setUp(() {
      repository = _MockTextSizeRepository();
    });

    test('starts with the stored size', () {
      when(repository.load).thenReturn(TextSize.large);

      final cubit = TextSizeCubit(repository);
      addTearDown(cubit.close);

      expect(cubit.state, TextSize.large);
    });

    group('setSize', () {
      blocTest<TextSizeCubit, TextSize>(
        'applies and stores the size',
        setUp: () {
          when(repository.load).thenReturn(TextSize.system);
          when(
            () => repository.save(TextSize.small),
          ).thenAnswer((_) async {});
        },
        build: () => TextSizeCubit(repository),
        act: (cubit) => cubit.setSize(TextSize.small),
        expect: () => [TextSize.small],
        verify: (_) => verify(() => repository.save(TextSize.small)).called(1),
      );

      blocTest<TextSizeCubit, TextSize>(
        'keeps the size for this run and reports the error when storing fails',
        setUp: () {
          when(repository.load).thenReturn(TextSize.system);
          when(
            () => repository.save(TextSize.small),
          ).thenThrow(StateError('write failed'));
        },
        build: () => TextSizeCubit(repository),
        act: (cubit) => cubit.setSize(TextSize.small),
        expect: () => [TextSize.small],
        errors: () => [isA<StateError>()],
      );
    });
  });
}
