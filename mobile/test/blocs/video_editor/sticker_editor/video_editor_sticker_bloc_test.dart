// ABOUTME: Tests for VideoEditorStickerBloc - loading, searching, and filtering stickers.
// ABOUTME: Covers initial state, load events, search functionality, and error handling.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';
import 'package:openvine/repositories/sticker_repository.dart';

class _MockStickerRepository extends Mock implements StickerRepository {}

class _MockRecentStickersRepository extends Mock
    implements RecentStickersRepository {}

void main() {
  group('VideoEditorStickerBloc', () {
    late StickerRepository repository;
    late List<StickerData> testStickers;

    setUp(() {
      repository = _MockStickerRepository();
      testStickers = const [
        StickerData.asset(
          'assets/stickers/happy.png',
          description: LocalizedText({
            'en': 'Happy face',
            'de': 'Frohes Gesicht',
          }),
          tags: ['happy', 'smile', 'emoji'],
          packData: StickerPackData.fallback,
        ),
        StickerData.asset(
          'assets/stickers/sad.png',
          description: LocalizedText({'en': 'Sad face'}),
          tags: ['sad', 'cry', 'emoji'],
          packData: StickerPackData.fallback,
        ),
        StickerData.network(
          'https://example.com/star.png',
          description: LocalizedText({'en': 'Golden star'}),
          tags: ['star', 'gold', 'award'],
          packData: StickerPackData.fallback,
        ),
      ];

      when(() => repository.loadStickers(any())).thenAnswer(
        (_) async => testStickers,
      );
    });

    VideoEditorStickerBloc buildBloc() => VideoEditorStickerBloc(
      stickerRepository: repository,
      onPrecacheStickers: (_) {},
    );

    test('initial state is VideoEditorStickerInitial', () async {
      final bloc = buildBloc();
      expect(bloc.state, const VideoEditorStickerInitial());
      await bloc.close();
    });

    group('VideoEditorStickerLoad', () {
      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'emits [loading, loaded] when stickers load successfully',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('en')),
        expect: () => [
          const VideoEditorStickerLoading(),
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 3)
              .having((s) => s.hasSearchQuery, 'hasSearchQuery', false),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'requests stickers for the event locale',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('de')),
        verify: (_) {
          verify(() => repository.loadStickers('de')).called(1);
        },
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'loads stickers with correct properties',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('en')),
        verify: (bloc) {
          final state = bloc.state as VideoEditorStickerLoaded;
          expect(state.stickers[0].description, testStickers[0].description);
          expect(state.stickers[0].tags, testStickers[0].tags);
          expect(state.stickers[0].assetPath, testStickers[0].assetPath);
          expect(state.stickers[2].networkUrl, testStickers[2].networkUrl);
        },
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'wraps unexpected load error in Reportable with context',
        setUp: () {
          when(() => repository.loadStickers(any())).thenThrow(
            const FormatException('corrupt manifest'),
          );
        },
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('en')),
        expect: () => [
          const VideoEditorStickerLoading(),
          const VideoEditorStickerError(),
        ],
        errors: () => [
          isA<Reportable<Object>>()
              .having((r) => r.unwrap(), 'unwrap', isA<FormatException>())
              .having((r) => r.context, 'context', '_onLoad'),
        ],
      );
    });

    group('VideoEditorStickerSearch', () {
      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'filters stickers by description',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('happy'));
        },
        skip: 2, // Skip loading and loaded states
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 1)
              .having(
                (s) => s.stickers.first.description,
                'first sticker description',
                testStickers[0].description,
              )
              .having((s) => s.searchQuery, 'searchQuery', 'happy')
              .having((s) => s.hasSearchQuery, 'hasSearchQuery', true),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'filters stickers by a non-English localized description',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('de'))
            ..add(const VideoEditorStickerSearch('frohes'));
        },
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 1)
              .having(
                (s) => s.stickers.first.description,
                'first sticker description',
                testStickers[0].description,
              ),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'filters stickers by tag',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('gold'));
        },
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 1)
              .having(
                (s) => s.stickers.first.description,
                'first sticker description',
                testStickers[2].description,
              ),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'returns all stickers when search query is empty',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('gold'))
            ..add(const VideoEditorStickerSearch(''));
        },
        skip: 3, // Skip loading, loaded, and filtered states
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 3)
              .having((s) => s.hasSearchQuery, 'hasSearchQuery', false),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'returns all stickers when search query is whitespace only',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('happy')) // First filter
            ..add(const VideoEditorStickerSearch('   ')); // Then whitespace
        },
        skip: 3, // Skip loading, loaded, and first filter states
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 3)
              .having((s) => s.hasSearchQuery, 'hasSearchQuery', false),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'search is case-insensitive',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('HAPPY'));
        },
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers.length, 'stickers.length', 1)
              .having(
                (s) => s.stickers.first.description,
                'first sticker description',
                testStickers[0].description,
              ),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'returns empty list when no stickers match',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('nonexistent'));
        },
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.stickers, 'stickers', isEmpty)
              .having((s) => s.isEmpty, 'isEmpty', true)
              .having((s) => s.hasSearchQuery, 'hasSearchQuery', true),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'matches partial tag',
        build: buildBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('emo'));
        },
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>().having(
            (s) => s.stickers.length,
            'stickers.length',
            2,
          ),
        ],
      );
    });

    group('VideoEditorStickerSearch results', () {
      List<String> names(VideoEditorStickerState state) => [
        for (final sticker in (state as VideoEditorStickerLoaded).stickers)
          sticker.description.fallback,
      ];

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'puts a sticker with the name before one with the tag',
        setUp: () => testStickers = const [
          StickerData.asset(
            'a.webp',
            description: LocalizedText({'en': 'Leash'}),
            tags: ['dog'],
            packData: StickerPackData.fallback,
          ),
          StickerData.asset(
            'b.webp',
            description: LocalizedText({'en': 'Dog'}),
            tags: [],
            packData: StickerPackData.fallback,
          ),
        ],
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const VideoEditorStickerLoad('en'))
          ..add(const VideoEditorStickerSearch('dog')),
        verify: (bloc) => expect(names(bloc.state), equals(['Dog', 'Leash'])),
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'forgives a typo',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const VideoEditorStickerLoad('en'))
          ..add(const VideoEditorStickerSearch('goldn')),
        verify: (bloc) => expect(names(bloc.state), equals(['Golden star'])),
      );
    });

    group('recent stickers', () {
      const happy = 'assets/stickers/happy.png';
      const sad = 'assets/stickers/sad.png';
      late _MockRecentStickersRepository recent;

      setUp(() {
        recent = _MockRecentStickersRepository();
        when(() => recent.assetPaths).thenReturn([sad, 'removed.webp', happy]);
        when(() => recent.remember(any())).thenAnswer((_) async {});
      });

      VideoEditorStickerBloc buildRecentBloc() => VideoEditorStickerBloc(
        stickerRepository: repository,
        recentStickersRepository: recent,
        onPrecacheStickers: (_) {},
      );

      List<String?> recentPaths(VideoEditorStickerBloc bloc) => [
        for (final sticker in (bloc.state as VideoEditorStickerLoaded).recent)
          sticker.assetPath,
      ];

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'are loaded newest first, without one the catalog no longer has',
        build: buildRecentBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('en')),
        verify: (bloc) => expect(recentPaths(bloc), equals([sad, happy])),
      );

      test('are precached first, and no sticker twice', () async {
        // As the repository builds them: equal to their still version.
        testStickers = [
          for (final sticker in testStickers)
            sticker.copyWith(
              animation: const StickerAnimation(width: 512, height: 512),
            ),
        ];
        final precached = <StickerData>[];
        final bloc = VideoEditorStickerBloc(
          stickerRepository: repository,
          recentStickersRepository: recent,
          onPrecacheStickers: precached.addAll,
        )..add(const VideoEditorStickerLoad('en'));
        addTearDown(bloc.close);

        await pumpEventQueue();

        expect(
          precached.map((sticker) => sticker.assetPath ?? sticker.networkUrl),
          equals([sad, happy, 'https://example.com/star.png']),
        );
      });

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'are read again, and the search is forgotten, when the picker opens',
        build: buildRecentBloc,
        act: (bloc) async {
          bloc
            ..add(const VideoEditorStickerLoad('en'))
            ..add(const VideoEditorStickerSearch('gold'));
          await pumpEventQueue();
          when(() => recent.assetPaths).thenReturn([happy]);
          bloc.add(const VideoEditorStickerPickerOpened());
        },
        verify: (bloc) {
          expect(recentPaths(bloc), equals([happy]));
          final state = bloc.state as VideoEditorStickerLoaded;
          expect(state.hasSearchQuery, isFalse);
          expect(state.stickers, hasLength(testStickers.length));
        },
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'take in a used sticker without rearranging the open picker',
        build: buildRecentBloc,
        act: (bloc) => bloc
          ..add(const VideoEditorStickerLoad('en'))
          ..add(VideoEditorStickerUsed(testStickers.first)),
        expect: () => [
          const VideoEditorStickerLoading(),
          isA<VideoEditorStickerLoaded>(),
        ],
        verify: (_) => verify(() => recent.remember(happy)).called(1),
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'do not take in a supporter pack sticker',
        build: buildRecentBloc,
        act: (bloc) => bloc.add(
          VideoEditorStickerUsed(
            testStickers.first.copyWith(
              packData: const StickerPackData(packId: 'miso', packName: 'Miso'),
            ),
          ),
        ),
        verify: (_) => verifyNever(() => recent.remember(any())),
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'report a write that fails',
        setUp: () => when(
          () => recent.remember(any()),
        ).thenThrow(Exception('disk full')),
        build: buildRecentBloc,
        act: (bloc) => bloc.add(VideoEditorStickerUsed(testStickers.first)),
        expect: () => <VideoEditorStickerState>[],
        errors: () => [isA<Exception>()],
      );
    });

    group('VideoEditorStickerState', () {
      test('sections list the stickers by category, in category order and '
          'without empty ones', () {
        final party = testStickers[1].copyWith(category: StickerCategory.party);
        final food = testStickers[0].copyWith(category: StickerCategory.food);
        final stickers = [food, party, testStickers[2]];
        final state = VideoEditorStickerLoaded(
          stickers: stickers,
          allStickers: stickers,
        );

        expect(
          state.sections.entries.map(
            (entry) => (entry.key, entry.value.single),
          ),
          equals([
            (StickerCategory.party, party),
            (StickerCategory.food, food),
          ]),
        );
      });

      test(
        'VideoEditorStickerLoaded props include stickers and searchQuery',
        () {
          final state1 = VideoEditorStickerLoaded(
            stickers: testStickers,
            allStickers: testStickers,
          );
          final state2 = VideoEditorStickerLoaded(
            stickers: testStickers,
            allStickers: testStickers,
          );
          final state3 = VideoEditorStickerLoaded(
            stickers: testStickers,
            allStickers: testStickers,
            searchQuery: 'test',
          );

          expect(state1, equals(state2));
          expect(state1, isNot(equals(state3)));
        },
      );

      test('hasSearchQuery returns correct value', () {
        final withQuery = VideoEditorStickerLoaded(
          stickers: testStickers,
          allStickers: testStickers,
          searchQuery: 'test',
        );
        final withoutQuery = VideoEditorStickerLoaded(
          stickers: testStickers,
          allStickers: testStickers,
        );

        expect(withQuery.hasSearchQuery, isTrue);
        expect(withoutQuery.hasSearchQuery, isFalse);
      });

      test('isEmpty returns correct value', () {
        const empty = VideoEditorStickerLoaded(stickers: [], allStickers: []);
        final notEmpty = VideoEditorStickerLoaded(
          stickers: testStickers,
          allStickers: testStickers,
        );

        expect(empty.isEmpty, isTrue);
        expect(notEmpty.isEmpty, isFalse);
      });
    });

    group('VideoEditorStickerEvent', () {
      test('VideoEditorStickerLoad props include localeCode', () {
        const event1 = VideoEditorStickerLoad('en');
        const event2 = VideoEditorStickerLoad('en');
        const event3 = VideoEditorStickerLoad('de');

        expect(event1, equals(event2));
        expect(event1, isNot(equals(event3)));
        expect(event1.props, ['en']);
      });

      test('VideoEditorStickerSearch props include query', () {
        const event1 = VideoEditorStickerSearch('test');
        const event2 = VideoEditorStickerSearch('test');
        const event3 = VideoEditorStickerSearch('other');

        expect(event1, equals(event2));
        expect(event1, isNot(equals(event3)));
        expect(event1.props, ['test']);
      });
    });

    group('VideoEditorStickerModeChanged', () {
      const animation = StickerAnimation(width: 512, height: 256);

      setUp(() {
        // As the repository builds them: plain StickerData, which never equals
        // one made by its asset and network constructors.
        testStickers = [for (final s in testStickers) s.copyWith()];
        when(() => repository.loadStickers(any())).thenAnswer(
          (_) async => [
            testStickers[0].copyWith(animation: animation),
            testStickers[1],
            testStickers[2],
          ],
        );
      });

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'starts with every sticker holding still',
        build: buildBloc,
        act: (bloc) => bloc.add(const VideoEditorStickerLoad('en')),
        skip: 1,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.mode, 'mode', VideoEditorStickerMode.still)
              .having((s) => s.offersAnimated, 'offersAnimated', isTrue)
              .having((s) => s.stickers, 'stickers', testStickers),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'shows the moving stickers alone, and all of them still again',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const VideoEditorStickerLoad('en'))
          ..add(const VideoEditorStickerModeChanged(.animated))
          ..add(const VideoEditorStickerModeChanged(.still)),
        skip: 2,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.mode, 'mode', VideoEditorStickerMode.animated)
              .having((s) => s.stickers, 'stickers', [
                testStickers[0].copyWith(animation: animation),
              ]),
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.mode, 'mode', VideoEditorStickerMode.still)
              .having((s) => s.stickers, 'stickers', testStickers),
        ],
      );

      blocTest<VideoEditorStickerBloc, VideoEditorStickerState>(
        'keeps the mode when the search changes, and the search when the mode '
        'does',
        build: buildBloc,
        act: (bloc) => bloc
          ..add(const VideoEditorStickerLoad('en'))
          ..add(const VideoEditorStickerModeChanged(.animated))
          ..add(const VideoEditorStickerSearch('sad'))
          ..add(const VideoEditorStickerModeChanged(.still)),
        skip: 3,
        expect: () => [
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.mode, 'mode', VideoEditorStickerMode.animated)
              .having((s) => s.stickers, 'stickers', isEmpty),
          isA<VideoEditorStickerLoaded>()
              .having((s) => s.searchQuery, 'searchQuery', 'sad')
              .having((s) => s.stickers, 'stickers', [testStickers[1]]),
        ],
      );
    });
  });
}
