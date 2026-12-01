// ABOUTME: Tests for TagsPickerBloc — sanitize/dedup/search behavior.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_repository/hashtag_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/tags_picker/tags_picker_bloc.dart';

class _MockHashtagRepository extends Mock implements HashtagRepository {}

const _privateKeyQuery =
    'my key nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5';

void main() {
  group(TagsPickerBloc, () {
    late _MockHashtagRepository repo;

    setUp(() {
      repo = _MockHashtagRepository();
      when(
        () => repo.searchHashtags(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          offset: any(named: 'offset'),
        ),
      ).thenAnswer((_) async => []);
    });

    TagsPickerBloc createBloc({Set<String> initial = const <String>{}}) =>
        TagsPickerBloc(hashtagRepository: repo, initialTags: initial);

    test('initial state contains the initialTags and is idle', () async {
      final bloc = createBloc(initial: {'foo', 'bar'});
      expect(bloc.state.selectedTags, {'foo', 'bar'});
      expect(bloc.state.status, TagsPickerStatus.initial);
      expect(bloc.state.query, isEmpty);
      expect(bloc.state.searchResults, isEmpty);
      expect(bloc.state.suggestions, isEmpty);
      await bloc.close();
    });

    group('TagsPickerTagsAdded', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'sanitizes tokens (strips non-alphanumeric)',
        build: createBloc,
        act: (b) => b.add(const TagsPickerTagsAdded(['#foo!', 'bar-baz'])),
        expect: () => [
          isA<TagsPickerState>().having((s) => s.selectedTags, 'selectedTags', {
            'foo',
            'barbaz',
          }),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'is case-insensitive deduping against existing tags',
        build: () => createBloc(initial: {'Foo'}),
        act: (b) => b.add(const TagsPickerTagsAdded(['FOO', 'bar'])),
        expect: () => [
          isA<TagsPickerState>().having((s) => s.selectedTags, 'selectedTags', {
            'foo',
            'bar',
          }),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'emits nothing when all tokens are empty or duplicates',
        build: () => createBloc(initial: {'foo'}),
        act: (b) => b.add(const TagsPickerTagsAdded(['', '   ', 'foo'])),
        expect: () => const <TagsPickerState>[],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'commits all tokens from a pasted batch',
        build: createBloc,
        act: (b) => b.add(const TagsPickerTagsAdded(['foo', 'bar', 'baz'])),
        expect: () => [
          isA<TagsPickerState>().having((s) => s.selectedTags, 'selectedTags', {
            'foo',
            'bar',
            'baz',
          }),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'filters suggestions against newly-added tags',
        build: createBloc,
        seed: () => const TagsPickerState(
          query: 'foo',
          searchResults: ['foo', 'foobar', 'other'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerTagsAdded(['foo'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {'foo'})
              .having((s) => s.suggestions, 'suggestions', ['foobar', 'other']),
        ],
      );
    });

    group('TagsPickerSuggestionSelected', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'preserves the active query while filtering visible suggestions',
        build: createBloc,
        seed: () => const TagsPickerState(
          query: 'mus',
          searchResults: ['music', 'musician'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerSuggestionSelected('music')),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {'music'})
              .having((s) => s.query, 'query', 'mus')
              .having((s) => s.searchResults, 'searchResults', [
                'music',
                'musician',
              ])
              .having((s) => s.suggestions, 'suggestions', ['musician']),
        ],
      );
    });

    group('TagsPickerTagRemoved', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'removes a previously selected tag',
        build: () => createBloc(initial: {'foo', 'bar'}),
        act: (b) => b.add(const TagsPickerTagRemoved('foo')),
        expect: () => [
          isA<TagsPickerState>().having((s) => s.selectedTags, 'selectedTags', {
            'bar',
          }),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'restores a removed suggestion while keeping the active search',
        build: createBloc,
        seed: () => const TagsPickerState(
          selectedTags: {'music'},
          query: 'mus',
          searchResults: ['music', 'musician'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerTagRemoved('music')),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', <String>{})
              .having((s) => s.query, 'query', 'mus')
              .having((s) => s.suggestions, 'suggestions', [
                'music',
                'musician',
              ]),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'is a no-op for an unknown tag',
        build: () => createBloc(initial: {'foo'}),
        act: (b) => b.add(const TagsPickerTagRemoved('xxx')),
        expect: () => const <TagsPickerState>[],
      );
    });

    group('TagsPickerQueryChanged', () {
      // Matches searchDebounceDuration (300ms) plus buffer.
      const debounce = Duration(milliseconds: 400);

      blocTest<TagsPickerBloc, TagsPickerState>(
        'emits [searching, success] with filtered suggestions',
        setUp: () {
          when(
            () => repo.searchHashtags(query: 'mus'),
          ).thenAnswer((_) async => ['music', 'musician']);
        },
        build: () => createBloc(initial: {'Music'}),
        act: (b) => b.add(const TagsPickerQueryChanged('mus')),
        wait: debounce,
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.searching)
              .having((s) => s.query, 'query', 'mus'),
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.success)
              .having((s) => s.searchResults, 'searchResults', [
                'music',
                'musician',
              ])
              .having((s) => s.suggestions, 'suggestions', ['musician']),
        ],
        verify: (_) {
          verify(() => repo.searchHashtags(query: 'mus')).called(1);
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'resets to initial when query is whitespace',
        build: createBloc,
        seed: () => const TagsPickerState(
          query: 'old',
          searchResults: ['old'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerQueryChanged('   ')),
        wait: debounce,
        expect: () => [const TagsPickerState()],
        verify: (_) {
          verifyNever(() => repo.searchHashtags(query: any(named: 'query')));
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'resets to initial without searching when the query contains a '
        'private key',
        build: createBloc,
        seed: () => const TagsPickerState(
          query: 'old',
          searchResults: ['old'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerQueryChanged(_privateKeyQuery)),
        wait: debounce,
        expect: () => [const TagsPickerState()],
        verify: (_) {
          verifyNever(
            () => repo.searchHashtags(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
            ),
          );
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'keeps a too-long notice when the cleared field sends an empty query',
        build: createBloc,
        seed: () => const TagsPickerState(notice: TagsPickerNotice.tagTooLong),
        act: (b) => b.add(const TagsPickerQueryChanged('')),
        wait: debounce,
        expect: () => const <TagsPickerState>[],
        verify: (b) {
          expect(b.state.notice, equals(TagsPickerNotice.tagTooLong));
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'keeps a limit notice when the cleared field sends an empty query',
        build: createBloc,
        seed: () => TagsPickerState(
          selectedTags: {for (var i = 0; i < 10; i++) 'tag$i'},
          notice: TagsPickerNotice.tagLimitReached,
        ),
        act: (b) => b.add(const TagsPickerQueryChanged('')),
        wait: debounce,
        expect: () => const <TagsPickerState>[],
        verify: (b) {
          expect(b.state.notice, equals(TagsPickerNotice.tagLimitReached));
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'keeps a limit notice while typing at the limit',
        build: createBloc,
        seed: () => TagsPickerState(
          selectedTags: {for (var i = 0; i < 10; i++) 'tag$i'},
          notice: TagsPickerNotice.tagLimitReached,
        ),
        act: (b) => b.add(const TagsPickerQueryChanged('news')),
        wait: debounce,
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.searching)
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.success)
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'clears a too-long notice once a new query is typed',
        build: createBloc,
        seed: () => const TagsPickerState(notice: TagsPickerNotice.tagTooLong),
        act: (b) => b.add(const TagsPickerQueryChanged('fu')),
        wait: debounce,
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.searching)
              .having((s) => s.notice, 'notice', TagsPickerNotice.none),
          isA<TagsPickerState>()
              .having((s) => s.status, 'status', TagsPickerStatus.success)
              .having((s) => s.notice, 'notice', TagsPickerNotice.none),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'clears search state immediately on TagsPickerSearchCleared',
        build: createBloc,
        seed: () => const TagsPickerState(
          query: 'old',
          searchResults: ['old'],
          status: TagsPickerStatus.success,
        ),
        act: (b) => b.add(const TagsPickerSearchCleared()),
        expect: () => [const TagsPickerState()],
      );
    });

    group('canAddQuery', () {
      test('false when sanitized query is empty', () {
        const state = TagsPickerState(query: '  ###  ');
        expect(state.canAddQuery, isFalse);
      });

      test('false when query already in selectedTags (case-insensitive)', () {
        const state = TagsPickerState(query: 'FOO', selectedTags: {'foo'});
        expect(state.canAddQuery, isFalse);
      });

      test('true when sanitized query is new', () {
        const state = TagsPickerState(query: 'foo!');
        expect(state.canAddQuery, isTrue);
        expect(state.sanitizedQuery, 'foo');
      });
    });
  });

  group('parseTagsPickerInput', () {
    test('no separator → empty completed and full remainder', () {
      final r = parseTagsPickerInput(text: 'foo', previousText: 'fo');
      expect(r.completed, isEmpty);
      expect(r.remainder, 'foo');
    });

    test(
      'typed trailing separator commits leading token, keeps empty rest',
      () {
        final r = parseTagsPickerInput(text: 'foo ', previousText: 'foo');
        expect(r.completed, ['foo']);
        expect(r.remainder, '');
      },
    );

    test('typed token after separator keeps it as remainder', () {
      final r = parseTagsPickerInput(text: 'foo bar', previousText: 'foo ba');
      expect(r.completed, ['foo']);
      expect(r.remainder, 'bar');
    });

    test('paste of multiple tokens commits all (no remainder kept)', () {
      final r = parseTagsPickerInput(text: 'foo, bar, baz', previousText: '');
      expect(r.completed, ['foo', 'bar', 'baz']);
      expect(r.remainder, '');
    });

    test('paste with trailing separator still commits all tokens', () {
      final r = parseTagsPickerInput(text: 'foo bar baz ', previousText: '');
      expect(r.completed, ['foo', 'bar', 'baz']);
      expect(r.remainder, '');
    });

    test('comma-only separator works the same as space', () {
      final r = parseTagsPickerInput(text: 'foo,bar', previousText: 'foo,ba');
      expect(r.completed, ['foo']);
      expect(r.remainder, 'bar');
    });

    test('typed branch filters empty tokens from consecutive separators', () {
      // User typed a second comma — `foo,,` produces ['foo', '', ''] which
      // must collapse to just the leading token, with an empty remainder.
      final r = parseTagsPickerInput(text: 'foo,,', previousText: 'foo,');
      expect(r.completed, ['foo']);
      expect(r.remainder, '');
    });

    test('paste with mixed separators (comma + space) commits all tokens', () {
      final r = parseTagsPickerInput(
        text: 'foo, bar,baz qux',
        previousText: '',
      );
      expect(r.completed, ['foo', 'bar', 'baz', 'qux']);
      expect(r.remainder, '');
    });

    test('parser is sanitize-agnostic — passes tokens through verbatim', () {
      // Sanitization is the bloc's job (TagsPickerTagsAdded). The parser
      // must not silently drop tokens that contain non-alphanumeric chars,
      // otherwise the bloc never sees them and can't normalize them.
      final r = parseTagsPickerInput(text: 'foo!, bar?', previousText: '');
      expect(r.completed, ['foo!', 'bar?']);
      expect(r.remainder, '');
    });
    test('treats line breaks, tabs, Unicode spaces and # as separators', () {
      final r = parseTagsPickerInput(
        text: '#vines\n#vine\tvinevideo\u00a0funny#comedy',
        previousText: '',
      );
      expect(r.completed, ['vines', 'vine', 'vinevideo', 'funny', 'comedy']);
      expect(r.remainder, '');
    });

    test('commits an over-long pasted word so the bloc can reject it', () {
      final long = 'a' * (HashtagExtractor.maxHashtagLength + 1);
      final r = parseTagsPickerInput(text: long, previousText: '');
      expect(r.completed, [long]);
      expect(r.remainder, isEmpty);
    });

    test('keeps a word of exactly the maximum length in the field', () {
      final word = 'a' * HashtagExtractor.maxHashtagLength;
      final r = parseTagsPickerInput(text: word, previousText: '');
      expect(r.completed, isEmpty);
      expect(r.remainder, word);
    });
  });

  group('$TagsPickerBloc hashtag limits', () {
    late _MockHashtagRepository repo;

    setUp(() {
      repo = _MockHashtagRepository();
    });

    TagsPickerBloc createBloc({Set<String> initial = const <String>{}}) =>
        TagsPickerBloc(hashtagRepository: repo, initialTags: initial);

    final tooLong = 'a' * (HashtagExtractor.maxHashtagLength + 1);
    final maxLength = 'b' * HashtagExtractor.maxHashtagLength;
    final ten = [for (var i = 0; i < 10; i++) 'tag$i'];

    group('TagsPickerTagsAdded', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'stores tags in lowercase',
        build: createBloc,
        act: (b) => b.add(const TagsPickerTagsAdded(['FunnyDivines'])),
        expect: () => [
          isA<TagsPickerState>().having((s) => s.selectedTags, 'selectedTags', {
            'funnydivines',
          }),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'rejects a tag over the length limit instead of truncating it',
        build: createBloc,
        act: (b) => b.add(TagsPickerTagsAdded(['ok', tooLong])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {'ok'})
              .having((s) => s.notice, 'notice', TagsPickerNotice.tagTooLong),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'accepts a tag of exactly the maximum length',
        build: createBloc,
        act: (b) => b.add(TagsPickerTagsAdded([maxLength])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {maxLength})
              .having((s) => s.notice, 'notice', TagsPickerNotice.none),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'adds at most ${HashtagExtractor.maxHashtagsPerVideo} tags',
        build: createBloc,
        act: (b) => b.add(TagsPickerTagsAdded([...ten, 'eleven'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', ten.toSet())
              .having((s) => s.isAtTagLimit, 'isAtTagLimit', isTrue),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'flags a tag turned away at the limit',
        build: () => createBloc(initial: ten.toSet()),
        act: (b) => b.add(const TagsPickerTagsAdded(['eleven'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', ten.toSet())
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'flags the overflow of a pasted list',
        build: () => createBloc(initial: ten.take(9).toSet()),
        act: (b) => b.add(const TagsPickerTagsAdded(['a', 'b'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {
                ...ten.take(9),
                'a',
              })
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'does not flag a tag the video already has',
        build: () => createBloc(initial: ten.toSet()),
        act: (b) => b.add(const TagsPickerTagsAdded(['tag3'])),
        expect: () => const <TagsPickerState>[],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'keeps a limit notice when a tag the video already has is committed',
        build: createBloc,
        seed: () => TagsPickerState(
          selectedTags: ten.toSet(),
          notice: TagsPickerNotice.tagLimitReached,
        ),
        act: (b) => b.add(const TagsPickerTagsAdded(['tag3'])),
        expect: () => const <TagsPickerState>[],
        verify: (b) {
          expect(b.state.notice, equals(TagsPickerNotice.tagLimitReached));
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'keeps a limit notice when a too-long tag is pasted at the limit',
        build: createBloc,
        seed: () => TagsPickerState(
          selectedTags: ten.toSet(),
          notice: TagsPickerNotice.tagLimitReached,
        ),
        act: (b) => b.add(TagsPickerTagsAdded([tooLong])),
        expect: () => const <TagsPickerState>[],
        verify: (b) {
          expect(b.state.notice, equals(TagsPickerNotice.tagLimitReached));
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'limit notice wins over a too-long tag in the same paste',
        build: () => createBloc(initial: ten.take(9).toSet()),
        act: (b) => b.add(TagsPickerTagsAdded([tooLong, 'x', 'y'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', {
                ...ten.take(9),
                'x',
              })
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );
    });

    group('TagsPickerSuggestionSelected', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'is turned away with a limit notice once the limit is reached',
        build: () => createBloc(initial: ten.toSet()),
        act: (b) => b.add(const TagsPickerSuggestionSelected('eleven')),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', ten.toSet())
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );
    });

    group('TagsPickerTagRemoved', () {
      blocTest<TagsPickerBloc, TagsPickerState>(
        'clears a limit notice',
        build: createBloc,
        seed: () => TagsPickerState(
          selectedTags: ten.toSet(),
          notice: TagsPickerNotice.tagLimitReached,
        ),
        act: (b) => b.add(const TagsPickerTagRemoved('tag0')),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.isAtTagLimit, 'isAtTagLimit', isFalse)
              .having((s) => s.notice, 'notice', TagsPickerNotice.none),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'clears a too-long notice',
        build: createBloc,
        seed: () => const TagsPickerState(
          selectedTags: {'foo'},
          notice: TagsPickerNotice.tagTooLong,
        ),
        act: (b) => b.add(const TagsPickerTagRemoved('foo')),
        expect: () => [
          isA<TagsPickerState>().having(
            (s) => s.notice,
            'notice',
            TagsPickerNotice.none,
          ),
        ],
      );
    });

    group('initial tags', () {
      test('are normalized like committed tags but not capped', () async {
        final bloc = createBloc(
          initial: {
            'FunnyDivines',
            tooLong,
            ...ten.map((t) => t.toUpperCase()),
          },
        );
        expect(bloc.state.selectedTags, {'funnydivines', ...ten});
        expect(bloc.state.selectedTags, isNot(contains(tooLong)));
        await bloc.close();
      });

      test(
        'keep a legacy fifteen and add a tag only after six removals',
        () async {
          final legacy = {for (var i = 0; i < 15; i++) 'tag$i'};
          final bloc = createBloc(initial: legacy);
          expect(bloc.state.selectedTags, legacy);
          expect(bloc.state.tagsToRemoveForRoom, 6);

          bloc.add(const TagsPickerTagsAdded(['replacement']));
          await pumpEventQueue();
          expect(bloc.state.selectedTags, legacy);
          expect(bloc.state.notice, TagsPickerNotice.tagLimitReached);

          for (var i = 0; i < 5; i++) {
            bloc.add(TagsPickerTagRemoved('tag$i'));
          }
          bloc.add(const TagsPickerTagsAdded(['replacement']));
          await pumpEventQueue();
          expect(bloc.state.selectedTags, {
            for (var i = 5; i < 15; i++) 'tag$i',
          });

          bloc
            ..add(const TagsPickerTagRemoved('tag5'))
            ..add(const TagsPickerTagsAdded(['replacement']));
          await pumpEventQueue();
          expect(bloc.state.selectedTags, {
            for (var i = 6; i < 15; i++) 'tag$i',
            'replacement',
          });
          await bloc.close();
        },
      );
    });

    group('suggestions', () {
      test('are lowercased, deduplicated and exclude over-long tags', () {
        final state = TagsPickerState(
          query: 'fun',
          searchResults: ['FunnyDivines', 'funnydivines', tooLong, 'funny'],
          status: TagsPickerStatus.success,
        );
        expect(state.suggestions, ['funnydivines', 'funny']);
      });
    });

    group('canAddQuery', () {
      test('is false once the limit is reached', () {
        final state = TagsPickerState(
          query: 'eleven',
          selectedTags: ten.toSet(),
        );
        expect(state.canAddQuery, isFalse);
      });

      test('is false for a query over the length limit', () {
        final state = TagsPickerState(query: tooLong);
        expect(state.canAddQuery, isFalse);
      });
    });

    group('turnsAwayAtLimit', () {
      test('is true for a new tag at the limit', () {
        final state = TagsPickerState(selectedTags: ten.toSet());
        expect(state.turnsAwayAtLimit('News'), isTrue);
      });

      test('is false below the limit', () {
        final state = TagsPickerState(selectedTags: ten.take(9).toSet());
        expect(state.turnsAwayAtLimit('news'), isFalse);
      });

      test('is false for a tag the video already has', () {
        final state = TagsPickerState(selectedTags: ten.toSet());
        expect(state.turnsAwayAtLimit('TAG3'), isFalse);
      });

      test("is false for a sticker's hashtag", () {
        final state = TagsPickerState(
          selectedTags: ten.take(8).toSet(),
          stickerTags: const {'summer', 'beach'},
        );
        expect(state.turnsAwayAtLimit('summer'), isFalse);
      });

      test('is false for input that is not a tag', () {
        final state = TagsPickerState(selectedTags: ten.toSet());
        expect(state.turnsAwayAtLimit(''), isFalse);
        expect(state.turnsAwayAtLimit('   '), isFalse);
        expect(state.turnsAwayAtLimit(tooLong), isFalse);
      });
    });

    group('tagsToRemoveForRoom', () {
      final stickers = {for (var i = 0; i < 10; i++) 'sticker$i'};

      test('is 0 below the limit', () {
        final state = TagsPickerState(selectedTags: ten.take(9).toSet());
        expect(state.tagsToRemoveForRoom, equals(0));
      });

      test('is 1 at the limit', () {
        final state = TagsPickerState(selectedTags: ten.toSet());
        expect(state.tagsToRemoveForRoom, equals(1));
      });

      test('counts the overflow when sticker hashtags push past the limit', () {
        final state = TagsPickerState(
          selectedTags: ten.toSet(),
          stickerTags: stickers.take(2).toSet(),
        );
        expect(state.tagsToRemoveForRoom, equals(3));
      });

      test('is null when sticker hashtags alone fill the limit', () {
        final state = TagsPickerState(stickerTags: stickers);
        expect(state.tagsToRemoveForRoom, isNull);
      });

      test("does not count a tag that is also a sticker's hashtag", () {
        // Removing 'sticker0' from the tags leaves the sticker's copy, so the
        // video keeps carrying it.
        final state = TagsPickerState(
          selectedTags: const {'sticker0'},
          stickerTags: stickers,
        );
        expect(state.tagsToRemoveForRoom, isNull);
      });
    });

    group('sticker tags', () {
      const stickerTags = {'summer', 'beach'};
      final eight = [for (var i = 0; i < 8; i++) 'tag$i'];

      TagsPickerBloc createWithStickers({
        Set<String> initial = const <String>{},
      }) => TagsPickerBloc(
        hashtagRepository: repo,
        initialTags: initial,
        stickerTags: stickerTags,
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'count toward the limit',
        build: createWithStickers,
        act: (b) => b.add(TagsPickerTagsAdded([...eight, 'eleven'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', eight.toSet())
              .having((s) => s.isAtTagLimit, 'isAtTagLimit', isTrue),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'flag a tag turned away when they fill the last slot',
        build: () => createWithStickers(initial: eight.toSet()),
        act: (b) => b.add(const TagsPickerTagsAdded(['new'])),
        expect: () => [
          isA<TagsPickerState>()
              .having((s) => s.selectedTags, 'selectedTags', eight.toSet())
              .having(
                (s) => s.notice,
                'notice',
                TagsPickerNotice.tagLimitReached,
              ),
        ],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'do not flag their own hashtag at the limit',
        build: () => createWithStickers(initial: eight.toSet()),
        act: (b) => b.add(const TagsPickerTagsAdded(['summer'])),
        expect: () => const <TagsPickerState>[],
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'are not added again as tags of the creator',
        build: createWithStickers,
        act: (b) => b.add(const TagsPickerTagsAdded(['Summer', 'party'])),
        expect: () => [
          isA<TagsPickerState>().having(
            (s) => s.selectedTags,
            'selectedTags',
            {'party'},
          ),
        ],
      );

      test('are not suggested', () {
        const state = TagsPickerState(
          stickerTags: stickerTags,
          query: 'summer',
          searchResults: ['summer', 'summertime'],
        );

        expect(state.suggestions, ['summertime']);
        expect(state.canAddQuery, isFalse);
      });
    });

    group('published tags', () {
      final fifteen = {for (var i = 0; i < 15; i++) 'tag$i'};

      TagsPickerBloc createPublished(Set<String> published) => TagsPickerBloc(
        hashtagRepository: repo,
        initialTags: published,
        publishedTags: published,
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'come back above the limit after a removal (#11635)',
        build: () => createPublished(fifteen),
        act: (b) => b
          ..add(const TagsPickerTagRemoved('tag0'))
          ..add(const TagsPickerTagsAdded(['tag0'])),
        verify: (b) {
          expect(b.state.selectedTags, fifteen);
          expect(b.state.notice, TagsPickerNotice.none);
        },
      );

      blocTest<TagsPickerBloc, TagsPickerState>(
        'need room once the video carries a new tag',
        build: () => createPublished(ten.toSet()),
        act: (b) => b
          ..add(const TagsPickerTagRemoved('tag0'))
          ..add(const TagsPickerTagsAdded(['replacement', 'tag0'])),
        verify: (b) {
          expect(b.state.selectedTags, {...ten.skip(1), 'replacement'});
          expect(b.state.notice, TagsPickerNotice.tagLimitReached);
        },
      );

      test('are offered and kept in the field only while they fit', () {
        final state = TagsPickerState(
          selectedTags: fifteen.difference({'tag0'}),
          publishedTags: fifteen,
          query: 'tag',
          searchResults: const ['tag0', 'tagged'],
        );

        expect(state.suggestions, ['tag0']);
        expect(state.turnsAwayAtLimit('tag0'), isFalse);
        expect(state.turnsAwayAtLimit('tagged'), isTrue);
        expect(state.canAddQuery, isFalse);
      });
    });
  });
}
