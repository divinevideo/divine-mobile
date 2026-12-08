// ABOUTME: Tests for VideoEditorPickerSearchCubit: opening and closing the
// ABOUTME: search, finding the query among the entries, and new entries.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_editor/picker_search/video_editor_picker_search_cubit.dart';
import 'package:openvine/utils/local_search.dart';

const LocalSearchEntry<int> _glitch = LocalSearchEntry(item: 1, name: 'Glitch');
const LocalSearchEntry<int> _glow = LocalSearchEntry(item: 2, name: 'Glow');
const LocalSearchEntry<int> _vhs = LocalSearchEntry(item: 3, name: 'VHS');

void main() {
  group(VideoEditorPickerSearchCubit, () {
    test('starts closed, with nothing typed or found', () {
      final cubit = VideoEditorPickerSearchCubit<int>();
      addTearDown(cubit.close);

      expect(cubit.state, equals(const VideoEditorPickerSearchState<int>()));
      expect(cubit.state.showsResults, isFalse);
    });

    group('openSearch', () {
      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'opens the search, keeping the entries',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(entries: [_glitch]),
        act: (cubit) => cubit.openSearch(),
        expect: () => [
          const VideoEditorPickerSearchState<int>(
            isOpen: true,
            entries: [_glitch],
          ),
        ],
      );

      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'does nothing while open',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(isOpen: true),
        act: (cubit) => cubit.openSearch(),
        expect: () => <VideoEditorPickerSearchState<int>>[],
      );
    });

    group('search', () {
      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'finds the query among the entries, best match first, and shows them',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(
          isOpen: true,
          entries: [_glow, _vhs, _glitch],
        ),
        act: (cubit) => cubit.search('gli'),
        verify: (cubit) {
          expect(cubit.state.query, equals('gli'));
          expect(cubit.state.results, equals([1]));
          expect(cubit.state.showsResults, isTrue);
        },
      );

      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'shows nothing found for a query that matches no entry',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(
          isOpen: true,
          entries: [_glow, _vhs, _glitch],
        ),
        act: (cubit) => cubit.search('zzzz'),
        verify: (cubit) {
          expect(cubit.state.results, isEmpty);
          expect(cubit.state.showsResults, isTrue);
        },
      );

      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'shows the categories again for a blank query',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(
          isOpen: true,
          query: 'gli',
          entries: [_glitch],
          results: [1],
        ),
        act: (cubit) => cubit.search('  '),
        verify: (cubit) {
          expect(cubit.state.results, isEmpty);
          expect(cubit.state.showsResults, isFalse);
          expect(cubit.state.isOpen, isTrue);
        },
      );
    });

    group('closeSearch', () {
      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'closes the search and forgets the query, keeping the entries',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(
          isOpen: true,
          query: 'gli',
          entries: [_glitch],
          results: [1],
        ),
        act: (cubit) => cubit.closeSearch(),
        expect: () => [
          const VideoEditorPickerSearchState<int>(entries: [_glitch]),
        ],
      );
    });

    group('updateEntries', () {
      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'finds the query again among new entries, as when the language '
        'changes',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(
          isOpen: true,
          query: 'vhs',
          entries: [_glitch],
        ),
        act: (cubit) => cubit.updateEntries([_glitch, _vhs]),
        verify: (cubit) {
          expect(cubit.state.entries, equals([_glitch, _vhs]));
          expect(cubit.state.results, equals([3]));
          expect(cubit.state.query, equals('vhs'));
        },
      );

      blocTest<
        VideoEditorPickerSearchCubit<int>,
        VideoEditorPickerSearchState<int>
      >(
        'does nothing for the entries it has',
        build: VideoEditorPickerSearchCubit<int>.new,
        seed: () => const VideoEditorPickerSearchState(entries: [_glitch]),
        act: (cubit) => cubit.updateEntries([_glitch]),
        expect: () => <VideoEditorPickerSearchState<int>>[],
      );
    });
  });
}
