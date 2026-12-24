// ABOUTME: Tests for the Explore Lists discovery gallery: the People / Videos
// ABOUTME: switch, the grid of each kind, its loading, error and empty
// ABOUTME: states, and card navigation.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_discovery_cubit.dart';
import 'package:openvine/features/lists_discovery/cubit/lists_gallery_kind_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/routes/route_extras.dart';
import 'package:openvine/screens/explore/tabs/explore_lists_tab.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/widgets/collapsing_toggle.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../helpers/go_router.dart';
import '../../../helpers/large_screen_layout.dart';
import '../../../helpers/people_lists_scope.dart';
import '../../../helpers/test_provider_overrides.dart';

class _MockListsDiscoveryCubit extends MockCubit<ListsDiscoveryState>
    implements ListsDiscoveryCubit {}

class _MockCuratedListService extends Mock implements CuratedListService {
  _MockCuratedListService({this.recoveryNeedsRepair = false});

  @override
  final bool recoveryNeedsRepair;
}

class _MockCuratedListRepository extends Mock
    implements CuratedListRepository {}

class _MockPeopleListsRepository extends Mock
    implements PeopleListsRepository {}

class _TestCuratedListsState extends CuratedListsState {
  _TestCuratedListsState(this._service);
  final CuratedListService _service;

  @override
  CuratedListService get service => _service;

  @override
  Future<List<CuratedList>> build() async => const [];
}

class _RecoveringCuratedListsState extends _TestCuratedListsState {
  _RecoveringCuratedListsState(super._service, this.shouldFail);
  final bool Function() shouldFail;

  @override
  Future<List<CuratedList>> build() async {
    if (shouldFail()) throw Exception('saved-list recovery unavailable');
    return const [];
  }
}

class _FakeCuratedListsState extends CuratedListsState {
  @override
  CuratedListService? get service => null;

  @override
  Future<List<CuratedList>> build() async => const [];
}

final String _author = 'a' * 64;

CuratedList _videoList(String id) => CuratedList(
  id: id,
  name: 'Video $id',
  pubkey: _author,
  videoEventIds: const ['v1'],
  createdAt: DateTime(2026),
  updatedAt: DateTime(2026),
);

CuratedListSearchResult _result(String id) =>
    CuratedListSearchResult(_videoList(id));

/// Answers [repository]'s video-list discovery with [next] on each call.
void _answerDiscovery(
  _MockCuratedListRepository repository,
  Stream<List<CuratedListSearchResult>> Function() next,
) {
  when(
    () => repository.discoverLists(
      onlyMadeInDivine: true,
      limit: any(named: 'limit'),
      relayLimit: any(named: 'relayLimit'),
      excludeAuthor: any(named: 'excludeAuthor'),
      maxThumbnails: any(named: 'maxThumbnails'),
      excludeSeries: any(named: 'excludeSeries'),
    ),
  ).thenAnswer(
    (_) => next().map((lists) => CuratedListDiscoveryPage(lists: lists)),
  );
}

/// A curated list repository whose discovery finds nothing.
_MockCuratedListRepository _emptyDiscovery() {
  final repository = _MockCuratedListRepository();
  _answerDiscovery(repository, () => Stream.value(const []));
  return repository;
}

PeopleListSearchResult _peopleList(String id) => PeopleListSearchResult(
  ownerPubkey: _author,
  list: UserList(
    id: id,
    name: 'People $id',
    pubkeys: [_author],
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  ),
);

// Gallery lifecycle cases inject repositories that own their preview policy.
// Keep that policy stable unless the case explicitly changes it.
List<Override> _galleryTestOverrides() => [
  ...getStandardTestOverrides(),
  curatedListThumbnailFilterProvider.overrideWithValue((_) => false),
];

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  Finder kindSegment(String label) => find.descendant(
    of: find.byType(CollapsingToggle<ListsGalleryKind>),
    matching: find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    ),
  );

  /// Waits for the cards to slide across. The loading silhouettes shimmer for
  /// ever, so this cannot settle.
  Future<void> pumpKindChange(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(kTabScrollDuration * 2);
  }

  Future<void> showVideos(WidgetTester tester) async {
    await tester.tap(kindSegment(l10n.searchVideosSectionHeader));
    await pumpKindChange(tester);
  }

  Future<void> showPeople(WidgetTester tester) async {
    await tester.tap(kindSegment(l10n.peopleListsPeopleLabel));
    await pumpKindChange(tester);
  }

  Rect cardRect(WidgetTester tester, String name) => tester.getRect(
    find.ancestor(
      of: find.text(name),
      matching: find.byType(DivineListThumbnail),
    ),
  );

  group('ExploreListsTab before the saved lists are ready', () {
    Widget buildPage() => testProviderScope(
      additionalOverrides: [
        curatedListsStateProvider.overrideWith(_FakeCuratedListsState.new),
        curatedListRepositoryProvider.overrideWithValue(
          _MockCuratedListRepository(),
        ),
        peopleListsRepositoryProvider.overrideWithValue(
          _MockPeopleListsRepository(),
        ),
        listsDiscoveryBlockFilterProvider.overrideWithValue((_) => false),
      ],
      child: const MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
      ),
    );

    testWidgets('shimmers the chosen kind under the switch', (tester) async {
      // Only the video fan silhouette positions its slots.
      final fanSlots = find.descendant(
        of: find.byType(DivineListThumbnailSkeleton),
        matching: find.byType(Positioned),
      );
      await tester.pumpWidget(buildPage());
      await tester.pump();

      expect(find.byType(DivineListThumbnailSkeleton), findsNWidgets(8));
      expect(fanSlots, findsNothing);

      await showVideos(tester);

      expect(find.byType(DivineListThumbnailSkeleton), findsNWidgets(8));
      expect(fanSlots, findsWidgets);
    });

    testWidgets('offers list creation already', (tester) async {
      await tester.pumpWidget(buildPage());
      await tester.pump();

      final create = tester.widget<DivineIconButton>(
        find.byType(DivineIconButton),
      );
      expect(create.icon, DivineIconName.plus);
      expect(create.semanticLabel, l10n.listCreateNewList);
      expect(create.onPressed, isNotNull);
    });

    testWidgets('drops the status-bar inset above the switch', (tester) async {
      tester.view.padding = const FakeViewPadding(top: 120);
      addTearDown(tester.view.resetPadding);
      await tester.pumpWidget(buildPage());
      await tester.pump();

      final kindSwitch = find.byType(CollapsingToggle<ListsGalleryKind>);
      expect(tester.getTopLeft(kindSwitch), const Offset(16, 16));
    });
  });

  group(ExploreListsTab, () {
    testWidgets('discovers video and people lists', (tester) async {
      final service = _MockCuratedListService();
      final videos = _MockCuratedListRepository();
      final people = _MockPeopleListsRepository();
      _answerDiscovery(videos, () => Stream.value([_result('skate')]));
      when(
        () => people.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer(
        (_) async => PeopleListDiscoveryPage(lists: [_peopleList('crew')]),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._galleryTestOverrides(),
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
            curatedListRepositoryProvider.overrideWithValue(videos),
            peopleListsRepositoryProvider.overrideWithValue(people),
            listsDiscoveryBlockFilterProvider.overrideWithValue((_) => false),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('People crew'), findsOneWidget);
      expect(find.text('Video skate'), findsNothing);

      await showVideos(tester);
      await tester.pumpAndSettle();
      expect(find.text('Video skate'), findsOneWidget);
      expect(find.text('People crew'), findsNothing);
      verify(
        () => people.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).called(1);
    });

    testWidgets('leaves series out of discovery while they have a tab of '
        'their own', (tester) async {
      final service = _MockCuratedListService();
      final videos = _MockCuratedListRepository();
      final people = _MockPeopleListsRepository();
      when(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          CuratedListDiscoveryPage(lists: [_result('skate')]),
        ),
      );
      when(
        () => people.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer((_) async => const PeopleListDiscoveryPage(lists: []));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._galleryTestOverrides(),
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
            curatedListRepositoryProvider.overrideWithValue(videos),
            peopleListsRepositoryProvider.overrideWithValue(people),
            listsDiscoveryBlockFilterProvider.overrideWithValue((_) => false),
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(true),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: true,
        ),
      ).called(1);
    });

    testWidgets('keeps series in discovery while the series player is off', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      final videos = _MockCuratedListRepository();
      final people = _MockPeopleListsRepository();
      when(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).thenAnswer(
        (_) => Stream.value(
          CuratedListDiscoveryPage(lists: [_result('skate')]),
        ),
      );
      when(
        () => people.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer((_) async => const PeopleListDiscoveryPage(lists: []));
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._galleryTestOverrides(),
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
            curatedListRepositoryProvider.overrideWithValue(videos),
            peopleListsRepositoryProvider.overrideWithValue(people),
            listsDiscoveryBlockFilterProvider.overrideWithValue((_) => false),
            isFeatureEnabledProvider(
              FeatureFlag.seriesPlayer,
            ).overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
        ),
      ).called(1);
    });

    for (final policy in ['content', 'adult verification', 'provenance']) {
      for (final initiallyPending in [false, true]) {
        testWidgets(
          '$policy change retires ${initiallyPending ? "pending" : "rendered"} video previews with stable repositories',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            final age = AgeVerificationService(
              hasProtectedMinorClearance: () => true,
              preferences: preferences,
            );
            await age.initialize();
            final service = _MockCuratedListService();
            final videos = _MockCuratedListRepository();
            final people = _MockPeopleListsRepository();
            // Stays open: the first discovery still resolving thumbnails.
            final pending = StreamController<List<CuratedListSearchResult>>();
            // Not awaited: a stream nobody listened to never reports done.
            addTearDown(() => unawaited(pending.close()));
            var permitted = true;
            var requests = 0;
            final initialList = _videoList('policy-list').copyWith(
              videoEventIds: [_author],
              thumbnailUrls: const ['https://media.divine.video/allowed.jpg'],
            );
            _answerDiscovery(videos, () {
              requests++;
              if (initiallyPending && requests == 1) {
                pending.add([
                  CuratedListSearchResult(
                    initialList.copyWith(thumbnailUrls: const []),
                  ),
                ]);
                return pending.stream;
              }
              return Stream.value([
                CuratedListSearchResult(
                  initialList.copyWith(
                    thumbnailUrls: permitted ? initialList.thumbnailUrls : [],
                  ),
                ),
              ]);
            });
            when(
              () => people.discoverPublicLists(
                onlyMadeInDivine: true,
                limit: any(named: 'limit'),
                relayLimit: any(named: 'relayLimit'),
                excludeAuthor: any(named: 'excludeAuthor'),
              ),
            ).thenAnswer((_) async => const PeopleListDiscoveryPage(lists: []));
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  ...getStandardTestOverrides(),
                  ageVerificationServiceProvider.overrideWithValue(age),
                  curatedListsStateProvider.overrideWith(
                    () => _TestCuratedListsState(service),
                  ),
                  curatedListRepositoryProvider.overrideWithValue(videos),
                  peopleListsRepositoryProvider.overrideWithValue(people),
                  listsDiscoveryBlockFilterProvider.overrideWithValue(
                    (_) => false,
                  ),
                  curatedListThumbnailFilterProvider.overrideWith((ref) {
                    final version = switch (policy) {
                      'content' => ref.watch(contentFilterVersionProvider),
                      'adult verification' => ref.watch(
                        adultContentVerificationVersionProvider,
                      ),
                      _ => ref.watch(videoProvenanceFilterVersionProvider),
                    };
                    return (_) => version != 0;
                  }),
                ],
                child: const MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: PeopleListsScope(child: ExploreListsTab()),
                  ),
                ),
              ),
            );
            await tester.pump();
            await tester.runAsync(pumpEventQueue);
            await tester.pump();
            await showVideos(tester);
            final view = tester.element(find.byType(ExploreListsView));
            final oldCubit = view.read<ListsDiscoveryCubit>();
            expect(oldCubit.isClosed, isFalse);
            expect(requests, 1);
            if (!initiallyPending) {
              expect(
                oldCubit.state.videoLists.single.list.thumbnailUrls,
                initialList.thumbnailUrls,
              );
            }
            final container = ProviderScope.containerOf(view);
            permitted = false;
            switch (policy) {
              case 'content':
                container
                    .read(contentFilterVersionProvider.notifier)
                    .increment();
              case 'adult verification':
                container
                    .read(adultContentVerificationVersionProvider.notifier)
                    .increment();
              default:
                container
                    .read(videoProvenanceFilterVersionProvider.notifier)
                    .increment();
            }
            await tester.pump();
            await tester.runAsync(pumpEventQueue);
            await tester.pump();
            expect(oldCubit.isClosed, isTrue);
            final freshCubit = tester
                .element(find.byType(ExploreListsView))
                .read<ListsDiscoveryCubit>();
            expect(freshCubit, isNot(same(oldCubit)));
            expect(
              freshCubit.state.videoLists.single.list.thumbnailUrls,
              isEmpty,
            );
            expect(find.text('Video policy-list'), findsOneWidget);
            expect(requests, 2);
            if (initiallyPending) {
              pending.add([CuratedListSearchResult(initialList)]);
              await tester.pump();
              await tester.runAsync(pumpEventQueue);
              await tester.pump();
              expect(
                freshCubit.state.videoLists.single.list.thumbnailUrls,
                isEmpty,
              );
            }
            expect(tester.takeException(), isNull);
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pump();
            await tester.runAsync(pumpEventQueue);
            await tester.pump();
            expect(freshCubit.isClosed, isTrue);
          },
        );
      }
    }

    testWidgets('block change retires pending people discovery', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      final people = _MockPeopleListsRepository();
      final pending = Completer<PeopleListDiscoveryPage>();
      var blocked = false;
      var requests = 0;
      when(
        () => people.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer(
        (_) async => ++requests == 1
            ? pending.future
            : const PeopleListDiscoveryPage(lists: []),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._galleryTestOverrides(),
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
            curatedListRepositoryProvider.overrideWithValue(
              _emptyDiscovery(),
            ),
            peopleListsRepositoryProvider.overrideWithValue(people),
            listsDiscoveryBlockFilterProvider.overrideWith((ref) {
              ref.watch(blocklistVersionProvider);
              return (_) => blocked;
            }),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
          ),
        ),
      );
      await tester.pump();
      final element = tester.element(find.byType(ExploreListsView));
      final oldCubit = element.read<ListsDiscoveryCubit>();
      final container = ProviderScope.containerOf(element);
      blocked = true;
      container.read(blocklistVersionProvider.notifier).increment();
      await tester.pumpAndSettle();
      expect(oldCubit.isClosed, isTrue);
      pending.complete(PeopleListDiscoveryPage(lists: [_peopleList('late')]));
      await tester.pumpAndSettle();
      expect(find.text('People late'), findsNothing);
      expect(find.byType(DivineListThumbnailSkeleton), findsNothing);
    });

    testWidgets(
      'live block changes retire hydration and refresh both sources',
      (tester) async {
        final service = _MockCuratedListService();
        final videos = _MockCuratedListRepository();
        final people = _MockPeopleListsRepository();
        var blocked = false;
        // The first discovery stays open, still resolving thumbnails.
        final pending = StreamController<List<CuratedListSearchResult>>();
        addTearDown(() => unawaited(pending.close()));
        var requests = 0;
        _answerDiscovery(videos, () {
          if (requests++ > 0) return Stream.value([_result('skate')]);
          pending.add([_result('skate')]);
          return pending.stream;
        });
        when(
          () => people.discoverPublicLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
          ),
        ).thenAnswer(
          (_) async => PeopleListDiscoveryPage(lists: [_peopleList('crew')]),
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ..._galleryTestOverrides(),
              curatedListsStateProvider.overrideWith(
                () => _TestCuratedListsState(service),
              ),
              curatedListRepositoryProvider.overrideWithValue(videos),
              peopleListsRepositoryProvider.overrideWithValue(people),
              listsDiscoveryBlockFilterProvider.overrideWithValue(
                (author) => blocked && author == _author,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
            ),
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('People crew'), findsOneWidget);
        await showVideos(tester);
        expect(find.text('Video skate'), findsOneWidget);
        final element = tester.element(find.byType(ExploreListsView));
        final oldCubit = element.read<ListsDiscoveryCubit>();
        blocked = true;
        ProviderScope.containerOf(element)
            .read(blocklistVersionProvider.notifier)
            .increment();
        await tester.pumpAndSettle();
        expect(oldCubit.isClosed, isTrue);
        // Still on the videos: the choice outlives the rebuilt cubit.
        expect(find.text(l10n.listsDiscoveryEmpty), findsOneWidget);
        expect(
          tester
              .element(find.byType(ExploreListsView))
              .read<ListsGalleryKindCubit>()
              .state,
          ListsGalleryKind.videos,
        );
        expect(find.text('Video skate'), findsNothing);
        pending.add([_result('skate')]);
        await tester.pumpAndSettle();
        expect(find.text('Video skate'), findsNothing);
        await showPeople(tester);
        expect(find.text('People crew'), findsNothing);
        verify(
          () => people.discoverPublicLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
          ),
        ).called(2);
        verify(
          () => videos.discoverLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
            maxThumbnails: any(named: 'maxThumbnails'),
            excludeSeries: any(named: 'excludeSeries'),
          ),
        ).called(2);
      },
    );

    testWidgets(
      'saved video recovery shows retry while people remain available',
      (tester) async {
        final service = _MockCuratedListService();
        final people = _MockPeopleListsRepository();
        var attempts = 0;
        when(
          () => people.discoverPublicLists(
            onlyMadeInDivine: true,
            limit: any(named: 'limit'),
            relayLimit: any(named: 'relayLimit'),
            excludeAuthor: any(named: 'excludeAuthor'),
          ),
        ).thenAnswer(
          (_) async => PeopleListDiscoveryPage(lists: [_peopleList('crew')]),
        );
        await tester.pumpWidget(
          ProviderScope(
            retry: (_, _) => null,
            overrides: [
              ..._galleryTestOverrides(),
              curatedListsStateProvider.overrideWith(
                () => _RecoveringCuratedListsState(
                  service,
                  () => attempts++ == 0,
                ),
              ),
              curatedListRepositoryProvider.overrideWithValue(
                _emptyDiscovery(),
              ),
              peopleListsRepositoryProvider.overrideWithValue(people),
              listsDiscoveryBlockFilterProvider.overrideWithValue((_) => false),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(body: PeopleListsScope(child: ExploreListsTab())),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('People crew'), findsOneWidget);
        await showVideos(tester);
        expect(find.text(l10n.listErrorLoading), findsOneWidget);
        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pumpAndSettle();
        expect(find.text(l10n.listErrorLoading), findsNothing);
        expect(find.text(l10n.listsDiscoveryEmpty), findsOneWidget);
        await showPeople(tester);
        expect(find.text('People crew'), findsOneWidget);
        expect(attempts, 2);
      },
    );

    testWidgets('tab navigation preserves discovery until explicit refresh', (
      tester,
    ) async {
      final service = _MockCuratedListService();
      final peopleRepository = _MockPeopleListsRepository();
      final videos = _emptyDiscovery();
      when(
        () => peopleRepository.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).thenAnswer((_) async => const PeopleListDiscoveryPage(lists: []));
      late TabController controller;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ..._galleryTestOverrides(),
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
            curatedListRepositoryProvider.overrideWithValue(videos),
            peopleListsRepositoryProvider.overrideWithValue(peopleRepository),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: DefaultTabController(
              length: 3,
              child: Builder(
                builder: (context) {
                  controller = DefaultTabController.of(context);
                  return const Scaffold(
                    body: TabBarView(
                      children: [
                        PeopleListsScope(child: ExploreListsTab()),
                        SizedBox(),
                        SizedBox(),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final initial = tester
          .element(find.byType(ExploreListsView))
          .read<ListsDiscoveryCubit>();
      controller.animateTo(2);
      await tester.pumpAndSettle();
      expect(initial.isClosed, isFalse);
      controller.animateTo(0);
      await tester.pumpAndSettle();
      final returned = tester
          .element(find.byType(ExploreListsView))
          .read<ListsDiscoveryCubit>();
      expect(identical(initial, returned), isTrue);
      verify(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).called(1);
      verify(
        () => peopleRepository.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).called(1);
      await tester.runAsync(returned.load);
      await tester.pumpAndSettle();
      verify(
        () => videos.discoverLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
          maxThumbnails: any(named: 'maxThumbnails'),
          excludeSeries: any(named: 'excludeSeries'),
        ),
      ).called(1);
      verify(
        () => peopleRepository.discoverPublicLists(
          onlyMadeInDivine: true,
          limit: any(named: 'limit'),
          relayLimit: any(named: 'relayLimit'),
          excludeAuthor: any(named: 'excludeAuthor'),
        ),
      ).called(1);
    });
  });

  group(ExploreListsView, () {
    late _MockListsDiscoveryCubit cubit;

    setUp(() {
      cubit = _MockListsDiscoveryCubit();
    });

    Widget provideCubits(ListsGalleryKind kind, Widget child) =>
        MultiBlocProvider(
          providers: [
            BlocProvider<ListsDiscoveryCubit>.value(value: cubit),
            BlocProvider(
              create: (_) => ListsGalleryKindCubit(initialKind: kind),
            ),
          ],
          child: PeopleListsScope(child: child),
        );

    Widget buildSubject({
      ListsGalleryKind kind = ListsGalleryKind.people,
      MockGoRouter? goRouter,
      CuratedListService? service,
    }) {
      const view = ExploreListsView();
      return ProviderScope(
        overrides: [
          ...getStandardTestOverrides(),
          if (service != null)
            curatedListsStateProvider.overrideWith(
              () => _TestCuratedListsState(service),
            ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: provideCubits(
              kind,
              goRouter == null
                  ? view
                  : MockGoRouterProvider(goRouter: goRouter, child: view),
            ),
          ),
        ),
      );
    }

    testWidgets('shows one kind of list at a time, people first', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoLists: [_result('skate')],
          peopleLists: [_peopleList('crew')],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final people = kindSegment(l10n.peopleListsPeopleLabel);
      final videos = kindSegment(l10n.searchVideosSectionHeader);
      expect(
        tester.getCenter(people).dx,
        lessThan(tester.getCenter(videos).dx),
      );
      expect(find.text('People crew'), findsOneWidget);
      expect(find.text('Video skate'), findsNothing);

      await showVideos(tester);
      expect(find.text('Video skate'), findsOneWidget);
      expect(find.text('People crew'), findsNothing);

      await showPeople(tester);
      expect(find.text('People crew'), findsOneWidget);
    });

    testWidgets('lays the cards out two to a row', (
      tester,
    ) async {
      setTestWindowSize(tester, 393);
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [
            _peopleList('a'),
            _peopleList('b'),
            _peopleList('c'),
          ],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final a = cardRect(tester, 'People a');
      final b = cardRect(tester, 'People b');
      final c = cardRect(tester, 'People c');
      final kindSwitch = tester.getRect(
        find.byType(CollapsingToggle<ListsGalleryKind>),
      );
      expect(a.left, 16);
      expect(a.top, kindSwitch.bottom + 16);
      expect(b.top, a.top);
      expect(b.left, a.right + 16);
      expect(b.right, moreOrLessEquals(393 - 16));
      expect(c.left, a.left);
      expect(c.width, moreOrLessEquals(a.width));
      expect(c.top, moreOrLessEquals(a.bottom + 20));
    });

    testWidgets('lines the switch and the create button up with the cards', (
      tester,
    ) async {
      setTestWindowSize(tester, 393);
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [_peopleList('a'), _peopleList('b')],
        ),
      );
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      final kindSwitch = tester.getRect(
        find.byType(CollapsingToggle<ListsGalleryKind>),
      );
      final create = tester.getRect(
        find.descendant(
          of: find.byType(DivineIconButton),
          matching: find.byType(Ink),
        ),
      );
      expect(kindSwitch.left, cardRect(tester, 'People a').left);
      expect(
        create.right,
        moreOrLessEquals(cardRect(tester, 'People b').right),
      );
      expect(create.center.dy, kindSwitch.center.dy);
    });

    testWidgets('asks which type of list to create', (tester) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: const ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
        ),
      );
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      await tester.tap(find.byType(DivineIconButton));
      await tester.pumpAndSettle();

      expect(find.text(l10n.listTypeSheetTitle), findsOneWidget);
      expect(find.text(l10n.listTypeVideoList), findsOneWidget);
      expect(find.text(l10n.listTypePeopleList), findsOneWidget);
    });

    testWidgets(
      'explains the video-list recovery hold and offers support in both galleries',
      (tester) async {
        final goRouter = MockGoRouter();
        when(() => goRouter.push<void>(RoutePaths.supportCenter))
            .thenAnswer((_) async {});
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: const ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
          ),
        );
        await tester.pumpWidget(
          buildSubject(
            goRouter: goRouter,
            service: _MockCuratedListService(recoveryNeedsRepair: true),
          ),
        );
        await tester.pumpAndSettle();

        final notice = find.text(l10n.listRecoveryReadOnly);
        final support = find.text(l10n.supportContactSupport);
        expect(notice.hitTestable(), findsOneWidget);
        expect(support.hitTestable(), findsOneWidget);

        await showVideos(tester);
        await tester.pumpAndSettle();
        expect(notice.hitTestable(), findsOneWidget);
        await tester.tap(support);
        verify(() => goRouter.push<void>(RoutePaths.supportCenter)).called(1);
      },
    );

    testWidgets('keeps the keyboard out of the kind not shown', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoInitializationFailed: true,
          peopleLists: [_peopleList('crew')],
        ),
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [...getStandardTestOverrides()],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: provideCubits(
                ListsGalleryKind.people,
                ExploreListsView(onRetryVideoInitialization: () {}),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      // The videos, not shown, hold a retry button.
      expect(
        find.text(l10n.searchTryAgain, skipOffstage: false),
        findsOneWidget,
      );

      // Round the whole tab, and more.
      for (var i = 0; i < 6; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focused = FocusManager.instance.primaryFocus?.context;
        expect(
          focused?.findAncestorWidgetOfExactType<DivineButton>()?.label,
          isNot(l10n.searchTryAgain),
        );
      }
    });

    group('changing kind', () {
      final kindSwitch = find.byType(CollapsingToggle<ListsGalleryKind>);
      final pill = find.descendant(
        of: kindSwitch,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is BoxDecoration &&
              (widget.decoration as BoxDecoration).color == VineTheme.primary,
        ),
      );

      Future<void> pumpBothKinds(
        WidgetTester tester, {
        bool disableAnimations = false,
        TextDirection textDirection = TextDirection.ltr,
      }) async {
        setTestWindowSize(tester, 393);
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
            videoLists: [_result('skate')],
            peopleLists: [_peopleList('crew')],
          ),
        );
        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData.fromView(
              tester.view,
            ).copyWith(disableAnimations: disableAnimations),
            child: ProviderScope(
              overrides: [...getStandardTestOverrides()],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Directionality(
                  textDirection: textDirection,
                  child: Scaffold(
                    body: provideCubits(
                      ListsGalleryKind.people,
                      const ExploreListsView(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
      }

      /// Taps [label] and stops [elapsed] into the change.
      Future<void> tapKind(
        WidgetTester tester,
        String label,
        Duration elapsed,
      ) async {
        await tester.tap(kindSegment(label));
        await tester.pump();
        await tester.pump(elapsed);
      }

      final partway = kTabScrollDuration ~/ 4;

      testWidgets('slides the cards a page across under a still switch', (
        tester,
      ) async {
        await pumpBothKinds(tester);
        final resting = cardRect(tester, 'People crew');
        final switchCorner = tester.getTopLeft(kindSwitch);

        await tapKind(tester, l10n.searchVideosSectionHeader, partway);

        final leaving = cardRect(tester, 'People crew');
        final coming = cardRect(tester, 'Video skate');
        expect(
          leaving.left,
          inExclusiveRange(resting.left - 393, resting.left),
        );
        // Side by side, like two pages.
        expect(coming.left, moreOrLessEquals(leaving.left + 393));
        expect(tester.getTopLeft(kindSwitch), switchCorner);

        await tester.pumpAndSettle();
        expect(cardRect(tester, 'Video skate').left, resting.left);
        expect(find.text('People crew'), findsNothing);
        expect(kindSwitch, findsOneWidget);
      });

      testWidgets('moves the pill on the way back too', (tester) async {
        await pumpBothKinds(tester);
        final onPeople = tester.getRect(pill);
        await tapKind(tester, l10n.searchVideosSectionHeader, partway);
        await tester.pumpAndSettle();
        final onVideos = tester.getRect(pill);
        expect(onVideos.left, greaterThan(onPeople.left));

        await tapKind(tester, l10n.peopleListsPeopleLabel, partway);
        expect(
          tester.getRect(pill).left,
          inExclusiveRange(onPeople.left, onVideos.left),
        );

        await tester.pumpAndSettle();
        expect(tester.getRect(pill), onPeople);
      });

      testWidgets('keeps a screen reader on the switch it used', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        await pumpBothKinds(tester);
        final videos = find.bySemanticsLabel(l10n.searchVideosSectionHeader);
        final before = tester.getSemantics(videos);
        expect(before.flagsCollection.isSelected, isNot(Tristate.isTrue));

        await tapKind(tester, l10n.searchVideosSectionHeader, partway);
        await tester.pumpAndSettle();

        final after = tester.getSemantics(videos);
        expect(after.id, before.id);
        expect(after.flagsCollection.isSelected, Tristate.isTrue);
        handle.dispose();
      });

      testWidgets('switches galleries with the keyboard and keeps focus', (
        tester,
      ) async {
        await pumpBothKinds(tester);

        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focusedSegment = FocusManager.instance.primaryFocus;
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pumpAndSettle();

        expect(find.text('Video skate').hitTestable(), findsOneWidget);
        expect(find.text('People crew'), findsNothing);
        expect(FocusManager.instance.primaryFocus, same(focusedSegment));

        await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.space);
        await tester.pumpAndSettle();

        expect(find.text('People crew').hitTestable(), findsOneWidget);
      });

      testWidgets('turns round from where the cards are', (tester) async {
        await pumpBothKinds(tester);
        final resting = cardRect(tester, 'People crew').left;
        await tapKind(tester, l10n.searchVideosSectionHeader, partway);
        final left = cardRect(tester, 'People crew').left;
        expect(left, lessThan(resting));

        await tapKind(tester, l10n.peopleListsPeopleLabel, Duration.zero);
        expect(cardRect(tester, 'People crew').left, moreOrLessEquals(left));

        await tester.pumpAndSettle();
        expect(cardRect(tester, 'People crew').left, resting);
        expect(find.text('Video skate'), findsNothing);
      });

      testWidgets('slides the other way in RTL', (tester) async {
        await pumpBothKinds(tester, textDirection: TextDirection.rtl);
        final resting = cardRect(tester, 'People crew').left;

        await tapKind(tester, l10n.searchVideosSectionHeader, partway);

        final leaving = cardRect(tester, 'People crew').left;
        expect(leaving, greaterThan(resting));
        expect(
          cardRect(tester, 'Video skate').left,
          moreOrLessEquals(leaving - 393),
        );
      });

      testWidgets('swaps the cards at once under reduced motion', (
        tester,
      ) async {
        await pumpBothKinds(tester, disableAnimations: true);
        final resting = cardRect(tester, 'People crew').left;

        await tapKind(tester, l10n.searchVideosSectionHeader, Duration.zero);

        expect(find.text('People crew'), findsNothing);
        expect(cardRect(tester, 'Video skate').left, resting);
      });
    });

    group('scrolling', () {
      final kindSwitch = find.byType(CollapsingToggle<ListsGalleryKind>);

      Future<void> pumpLongLists(WidgetTester tester) async {
        setTestWindowSize(tester, 393);
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
            videoLists: [for (var i = 0; i < 50; i++) _result('$i')],
            peopleLists: [for (var i = 0; i < 50; i++) _peopleList('$i')],
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();
      }

      Future<void> scrollBy(WidgetTester tester, double dy) async {
        await tester.drag(
          find.byType(CustomScrollView),
          Offset(0, -dy),
          // One move per drag, so a short one is not eaten by touch slop.
          touchSlopY: 0,
        );
        await tester.pumpAndSettle();
      }

      testWidgets(
        'keeps the focused switch visible when returning to a scrolled gallery',
        (
          tester,
        ) async {
          await pumpLongLists(tester);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.pump();
          final focused = FocusManager.instance.primaryFocus;

          await tester.sendEventToBinding(
            PointerScrollEvent(
              position: tester.getCenter(find.byType(CustomScrollView)),
              scrollDelta: const Offset(0, 900),
            ),
          );
          await tester.pumpAndSettle();
          expect(kindSwitch.hitTestable(), findsNothing);
          expect(FocusManager.instance.primaryFocus, same(focused));
          final peopleOffset = tester
              .state<ScrollableState>(find.byType(Scrollable))
              .position
              .pixels;
          expect(peopleOffset, greaterThan(0));

          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(find.text('Video 0').hitTestable(), findsOneWidget);
          expect(kindSwitch.hitTestable(), findsOneWidget);

          await tester.sendKeyDownEvent(LogicalKeyboardKey.shift);
          await tester.sendKeyEvent(LogicalKeyboardKey.tab);
          await tester.sendKeyUpEvent(LogicalKeyboardKey.shift);
          await tester.pump();
          final peopleSegment = FocusManager.instance.primaryFocus;
          await tester.sendKeyEvent(LogicalKeyboardKey.enter);
          await tester.pumpAndSettle();
          expect(find.text('Video 0'), findsNothing);
          expect(kindSwitch.hitTestable(), findsOneWidget);
          expect(FocusManager.instance.primaryFocus, same(peopleSegment));
          expect(
            tester
                .state<ScrollableState>(find.byType(Scrollable))
                .position
                .pixels,
            peopleOffset,
          );
        },
      );

      testWidgets(
        'down takes the switch away, a little up brings it all back',
        (
          tester,
        ) async {
          await pumpLongLists(tester);
          final atTop = tester.getRect(kindSwitch);

          await scrollBy(tester, 600);
          expect(kindSwitch.hitTestable(), findsNothing);

          // Far less than the switch is tall, and still far from the top.
          await scrollBy(tester, -24);
          expect(kindSwitch.hitTestable(), findsOneWidget);
          expect(tester.getRect(kindSwitch), atTop);
          expect(find.text('People 0').hitTestable(), findsNothing);

          await scrollBy(tester, 200);
          expect(kindSwitch.hitTestable(), findsNothing);
        },
      );

      testWidgets('stays away when the end of the lists springs back', (
        tester,
      ) async {
        await pumpLongLists(tester);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        var furthest = 0.0;
        position.addListener(
          () => furthest = math.max(
            furthest,
            position.pixels - position.maxScrollExtent,
          ),
        );
        for (var i = 0; i < 12 && furthest <= 0; i++) {
          await tester.fling(
            find.byType(CustomScrollView),
            const Offset(0, -500),
            4000,
          );
          await tester.pumpAndSettle();
        }

        expect(furthest, greaterThan(0));
        expect(position.pixels, position.maxScrollExtent);
        expect(kindSwitch.hitTestable(), findsNothing);
      }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

      testWidgets('stops animating the header when reduced motion is enabled', (
        tester,
      ) async {
        await pumpLongLists(tester);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        final focusedSegment = FocusManager.instance.primaryFocus;
        final atTop = tester.getRect(kindSwitch);
        await scrollBy(tester, 600);
        await scrollBy(tester, -24);
        expect(tester.getRect(kindSwitch), atTop);
        final position = tester
            .state<ScrollableState>(find.byType(Scrollable))
            .position;
        final offset = position.pixels;
        expect(offset, greaterThan(0));

        tester.platformDispatcher.accessibilityFeaturesTestValue =
            const FakeAccessibilityFeatures(disableAnimations: true);
        addTearDown(
          tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
        );
        await tester.pumpAndSettle();
        expect(kindSwitch.hitTestable(), findsOneWidget);
        expect(FocusManager.instance.primaryFocus, same(focusedSegment));
        expect(position.pixels, offset);

        await scrollBy(tester, 200);
        expect(kindSwitch.hitTestable(), findsNothing);
        await tester.drag(
          find.byType(CustomScrollView),
          const Offset(0, 24),
          touchSlopY: 0,
        );
        await tester.pump();

        expect(tester.getRect(kindSwitch), atTop);
      });

      testWidgets('keeps each kind where it was left', (tester) async {
        await pumpLongLists(tester);
        // The rows past the screen are not built until they come into view.
        expect(find.text('People 49'), findsNothing);

        await scrollBy(tester, 900);
        await scrollBy(tester, -24);
        final card = find.text('People 8');
        final left = tester.getTopLeft(card);

        await showVideos(tester);
        expect(find.text('Video 0').hitTestable(), findsOneWidget);
        expect(kindSwitch.hitTestable(), findsOneWidget);

        await showPeople(tester);
        expect(tester.getTopLeft(card), left);
        expect(kindSwitch.hitTestable(), findsOneWidget);
      });

      testWidgets(
        'a status bar tap leaves the kind not shown where it was',
        (tester) async {
          await pumpLongLists(tester);
          await scrollBy(tester, 900);
          await scrollBy(tester, -24);
          final card = find.text('People 8');
          final left = tester.getTopLeft(card);
          await showVideos(tester);
          await scrollBy(tester, 900);
          expect(find.text('Video 0').hitTestable(), findsNothing);

          // What Scaffold does on a tap on the iOS status bar.
          final scaffold = tester.element(find.byType(ExploreListsView));
          PrimaryScrollController.of(scaffold).animateTo(
            0,
            duration: const Duration(milliseconds: 100),
            curve: Curves.linear,
          );
          await tester.pumpAndSettle();
          expect(find.text('Video 0').hitTestable(), findsOneWidget);

          await showPeople(tester);
          // A scroll held back while hidden would play now.
          await tester.pumpAndSettle();
          expect(tester.getTopLeft(card), left);
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );

      testWidgets('does not rebuild the cards on screen', (tester) async {
        await pumpLongLists(tester);
        final card = find.ancestor(
          of: find.text('People 4'),
          matching: find.byType(DivineListThumbnail),
        );
        final before = tester.widget(card);
        final top = tester.getTopLeft(card).dy;

        await scrollBy(tester, 20);

        expect(tester.getTopLeft(card).dy, lessThan(top));
        expect(tester.widget(card), same(before));
      });

      testWidgets('pulling down at the top reloads the lists', (tester) async {
        when(() => cubit.load()).thenAnswer((_) async {});
        await pumpLongLists(tester);

        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, 400),
          1000,
        );
        await tester.pumpAndSettle();

        verify(() => cubit.load()).called(1);
      });
    });

    testWidgets('anchors each video card for the screenshot run', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoLists: [_result('skate'), _result('surf')],
        ),
      );
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(buildSubject(kind: ListsGalleryKind.videos));
      await tester.pump();
      expect(
        find.bySemanticsIdentifier(SemanticIds.listCard(0)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsIdentifier(SemanticIds.listCard(1)),
        findsOneWidget,
      );
      expect(find.bySemanticsIdentifier(SemanticIds.listCard(2)), findsNothing);
      semantics.dispose();
    });

    testWidgets('cards in a row come out equally tall', (tester) async {
      // The media aspect ratio and the two-line footer are fixed, so a row
      // lines up even when only one of its lists has a description.
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoLists: [
            CuratedListSearchResult(
              CuratedList(
                id: 'skate',
                name: 'Video \u{1F51D} skate',
                description:
                    'A description long enough to wrap onto a second line '
                    'and then keep going past it for the ellipsis.',
                pubkey: _author,
                videoEventIds: const ['v1'],
                createdAt: DateTime(2026),
                updatedAt: DateTime(2026),
              ),
            ),
            _result('surf'),
          ],
        ),
      );

      await tester.pumpWidget(buildSubject(kind: ListsGalleryKind.videos));
      await tester.pump();

      final cards = find.byType(DivineListThumbnail);
      expect(cards, findsNWidgets(2));
      expect(tester.getSize(cards.at(0)), tester.getSize(cards.at(1)));
    });

    testWidgets('tells the cards while their thumbnails are still resolving', (
      tester,
    ) async {
      final skate = _result('skate');
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoLists: [skate, _result('done')],
          videoListsAwaitingThumbnails: {skate.list.authorScopedId},
        ),
      );

      await tester.pumpWidget(buildSubject(kind: ListsGalleryKind.videos));
      await tester.pump();

      DivineListThumbnail card(String name) => tester.widget(
        find.ancestor(
          of: find.text(name),
          matching: find.byType(DivineListThumbnail),
        ),
      );
      expect(card('Video skate').thumbnailsPending, isTrue);
      expect(card('Video done').thumbnailsPending, isFalse);
    });

    group('on a wide window', () {
      /// The gallery in a 1300 pt window: 1268 pt between the side padding,
      /// past the last breakpoint, so five columns with the large-screen
      /// layouts.
      Future<void> pumpWide(
        WidgetTester tester, {
        required ListsDiscoveryState state,
        ListsGalleryKind kind = ListsGalleryKind.people,
      }) async {
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: state,
        );
        setTestWindowSize(tester, 1300);
        await tester.pumpWidget(
          largeScreenLayoutApp(
            overrides: getStandardTestOverrides(),
            home: Scaffold(
              body: provideCubits(kind, const ExploreListsView()),
            ),
          ),
        );
        await tester.pump();
      }

      testWidgets('gives each kind all five columns', (tester) async {
        for (final kind in ListsGalleryKind.values) {
          final name = kind == ListsGalleryKind.people ? 'People' : 'Video';
          await pumpWide(
            tester,
            kind: kind,
            state: ListsDiscoveryState(
              videoStatus: ListsDiscoveryColumnStatus.success,
              peopleStatus: ListsDiscoveryColumnStatus.success,
              videoLists: [for (var i = 0; i < 6; i++) _result('$i')],
              peopleLists: [for (var i = 0; i < 6; i++) _peopleList('$i')],
            ),
          );

          final firstRow = [
            for (var i = 0; i < 5; i++) cardRect(tester, '$name $i'),
          ];
          // (1268 - 4 gaps of 16) / 5 columns, all equally wide.
          for (final rect in firstRow) {
            expect(rect.width, moreOrLessEquals(240.8));
            expect(rect.top, equals(firstRow.first.top));
          }
          for (var i = 1; i < firstRow.length; i++) {
            expect(firstRow[i].left, greaterThan(firstRow[i - 1].right));
          }
          final sixth = cardRect(tester, '$name 5');
          expect(sixth.left, equals(firstRow.first.left));
          expect(sixth.width, moreOrLessEquals(240.8));
          expect(sixth.top, greaterThan(firstRow.first.bottom));

          await tester.pumpWidget(const SizedBox.shrink());
        }
      });

      testWidgets('fills the loading columns with silhouettes', (
        tester,
      ) async {
        await pumpWide(
          tester,
          state: const ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.loading,
            peopleStatus: ListsDiscoveryColumnStatus.loading,
          ),
        );

        // Four silhouettes in each of the five columns.
        expect(find.byType(DivineListThumbnailSkeleton), findsNWidgets(20));
      });
    });

    testWidgets('keeps one kind usable while the other loads', (tester) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.loading,
          videoLists: [_result('skate')],
        ),
      );

      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      // The loading kind is card silhouettes, announced once, not a spinner.
      expect(find.byType(DivineListThumbnailSkeleton), findsNWidgets(8));
      expect(
        find.bySemanticsLabel(l10n.listsDiscoveryLoadingLabel),
        findsOneWidget,
      );
      semantics.dispose();

      await showVideos(tester);
      expect(find.byType(DivineListThumbnail), findsOneWidget);
      expect(find.byType(DivineListThumbnailSkeleton), findsNothing);
    });

    testWidgets('shows an error only for the kind that failed', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.failure,
          videoLists: [_result('skate')],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();
      expect(find.text(l10n.exploreErrorLoadingLists), findsOneWidget);

      await showVideos(tester);
      expect(find.text(l10n.exploreErrorLoadingLists), findsNothing);
      expect(find.byType(DivineListThumbnail), findsOneWidget);
    });

    testWidgets('shows the empty message only for the kind without lists', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [_peopleList('crew')],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();
      expect(find.text(l10n.listsDiscoveryEmpty), findsNothing);

      await showVideos(tester);
      expect(find.text(l10n.listsDiscoveryEmpty), findsOneWidget);
      expect(find.byType(DivineListThumbnail), findsNothing);
    });

    testWidgets('pulling down reloads from a grid and from a message', (
      tester,
    ) async {
      when(() => cubit.load()).thenAnswer((_) async {});
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [_peopleList('crew')],
        ),
      );

      await tester.pumpWidget(buildSubject());
      await tester.pump();
      await tester.fling(find.text('People crew'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();
      verify(() => cubit.load()).called(1);

      await showVideos(tester);
      await tester.fling(
        find.text(l10n.listsDiscoveryEmpty),
        const Offset(0, 400),
        1000,
      );
      await tester.pumpAndSettle();
      verify(() => cubit.load()).called(1);
    });

    testWidgets('video card navigates to the list detail route', (
      tester,
    ) async {
      final goRouter = MockGoRouter();
      when(() => goRouter.push<void>(any(), extra: any(named: 'extra')))
          .thenAnswer((_) async {});
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          videoLists: [_result('skate')],
        ),
      );

      await tester.pumpWidget(
        buildSubject(
          kind: ListsGalleryKind.videos,
          goRouter: goRouter,
        ),
      );
      await tester.pump();

      await tester.tap(find.text('Video skate'));

      final extra =
          verify(
                () => goRouter.push<void>(
                  '/list/$_author/skate',
                  extra: captureAny(named: 'extra'),
                ),
              ).captured.single
              as CuratedListRouteExtra;
      expect(extra.listName, equals('Video skate'));
      expect(extra.authorPubkey, equals(_videoList('skate').pubkey));
      expect(extra.list?.id, equals('skate'));
      expect(extra.authorPubkey, equals(extra.list?.pubkey));
    });

    testWidgets(
      'a summary card counts the index videos and opens the list by its '
      'address',
      (tester) async {
        final goRouter = MockGoRouter();
        when(
          () => goRouter.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) async {});
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
            videoLists: [
              CuratedListSearchResult.summary(
                list: _videoList('skate').copyWith(videoEventIds: const []),
                itemCount: 12,
              ),
            ],
          ),
        );

        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          buildSubject(
            kind: ListsGalleryKind.videos,
            goRouter: goRouter,
          ),
        );
        await tester.pump();

        expect(
          find.bySemanticsLabel(
            l10n.listCardSemanticLabel(
              'Video skate',
              'public',
              l10n.listVideoCount(12),
            ),
          ),
          findsOneWidget,
        );
        semantics.dispose();
        await tester.tap(find.text('Video skate'));

        final extra =
            verify(
                  () => goRouter.push<void>(
                    '/list/$_author/skate',
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as CuratedListRouteExtra;
        expect(extra.videoIds, isNull);
        expect(extra.list, isNull);
      },
    );

    testWidgets('people card counts every member, not just the preview', (
      tester,
    ) async {
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [
            PeopleListSearchResult(
              ownerPubkey: _author,
              list: _peopleList('crew').list,
              memberCount: 17,
            ),
          ],
        ),
      );

      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(buildSubject());
      await tester.pump();

      expect(
        find.bySemanticsLabel(
          l10n.listCardSemanticLabel(
            'People crew',
            'public',
            l10n.listMemberCount(17),
          ),
        ),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('people card navigates with the owner query param', (
      tester,
    ) async {
      final goRouter = MockGoRouter();
      when(() => goRouter.push<void>(any(), extra: any(named: 'extra')))
          .thenAnswer((_) async {});
      whenListen(
        cubit,
        const Stream<ListsDiscoveryState>.empty(),
        initialState: ListsDiscoveryState(
          videoStatus: ListsDiscoveryColumnStatus.success,
          peopleStatus: ListsDiscoveryColumnStatus.success,
          peopleLists: [_peopleList('crew')],
        ),
      );

      await tester.pumpWidget(buildSubject(goRouter: goRouter));
      await tester.pump();

      await tester.tap(find.text('People crew'));

      verify(() => goRouter.push<void>('/people-lists/crew?owner=$_author'))
          .called(1);
    });

    group('long galleries', () {
      Future<void> pumpPeople(
        WidgetTester tester, {
        required int count,
        String? nextCursor,
        ListsDiscoveryMoreStatus moreStatus = ListsDiscoveryMoreStatus.idle,
      }) async {
        setTestWindowSize(tester, 393, height: 852);
        when(
          () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
        ).thenAnswer((_) async {});
        whenListen(
          cubit,
          const Stream<ListsDiscoveryState>.empty(),
          initialState: ListsDiscoveryState(
            videoStatus: ListsDiscoveryColumnStatus.success,
            peopleStatus: ListsDiscoveryColumnStatus.success,
            peopleLists: [for (var i = 0; i < count; i++) _peopleList('$i')],
            peopleNextCursor: nextCursor,
            peopleMoreStatus: moreStatus,
          ),
        );
        await tester.pumpWidget(buildSubject());
        await tester.pump();
      }

      Future<void> scrollToEnd(WidgetTester tester) async {
        await tester.fling(
          find.byType(CustomScrollView),
          const Offset(0, -20000),
          5000,
        );
        await tester.pumpAndSettle();
      }

      testWidgets('builds only the cards on and near the screen', (
        tester,
      ) async {
        await pumpPeople(tester, count: 50);

        final built = tester
            .widgetList(
              find.byType(DivineListThumbnail, skipOffstage: false),
            )
            .length;
        expect(find.text('People 0'), findsOneWidget);
        expect(find.text('People 49', skipOffstage: false), findsNothing);
        expect(built, lessThan(20));

        await scrollToEnd(tester);

        expect(find.text('People 49'), findsOneWidget);
        expect(find.text('People 0', skipOffstage: false), findsNothing);
      });

      testWidgets(
        'asks for the next page only once its last cards are built',
        (tester) async {
          await pumpPeople(tester, count: 40, nextCursor: 'p2');
          verifyNever(
            () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
          );

          await scrollToEnd(tester);

          verify(cubit.loadMorePeopleLists).called(greaterThan(0));
        },
      );

      testWidgets('can continue a gallery with no cards and a next page', (
        tester,
      ) async {
        await pumpPeople(tester, count: 0, nextCursor: 'p2');

        expect(find.text(l10n.listsDiscoveryEmpty), findsNothing);
        await tester.tap(find.text(l10n.findPeopleLoadMore));
        await tester.pump();

        verify(cubit.loadMorePeopleLists).called(1);
      });

      testWidgets('waits for a tap after consecutive empty pages', (
        tester,
      ) async {
        await pumpPeople(
          tester,
          count: 4,
          nextCursor: 'p2',
          moreStatus: ListsDiscoveryMoreStatus.paused,
        );

        verifyNever(
          () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
        );
        await tester.tap(find.text(l10n.findPeopleLoadMore));
        await tester.pump();

        verify(cubit.loadMorePeopleLists).called(1);
      });

      testWidgets('can retry a failed page with no cards', (tester) async {
        await pumpPeople(
          tester,
          count: 0,
          nextCursor: 'p2',
          moreStatus: ListsDiscoveryMoreStatus.failure,
        );

        expect(find.text(l10n.exploreErrorLoadingLists), findsOneWidget);
        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pump();

        verify(() => cubit.loadMorePeopleLists(retry: true)).called(1);
      });

      testWidgets('asks for no page after the last one', (tester) async {
        await pumpPeople(tester, count: 40);

        await scrollToEnd(tester);

        verifyNever(
          () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
        );
      });

      testWidgets('asks again only once a failed page is retried', (
        tester,
      ) async {
        await pumpPeople(
          tester,
          count: 4,
          nextCursor: 'p2',
          moreStatus: ListsDiscoveryMoreStatus.failure,
        );
        verifyNever(
          () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
        );
        expect(find.text(l10n.exploreErrorLoadingLists), findsOneWidget);

        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pump();

        verify(() => cubit.loadMorePeopleLists(retry: true)).called(1);
      });

      testWidgets('shows a spinner under the cards while a page loads', (
        tester,
      ) async {
        await pumpPeople(
          tester,
          count: 4,
          nextCursor: 'p2',
          moreStatus: ListsDiscoveryMoreStatus.loading,
        );

        expect(
          find.bySemanticsLabel(l10n.listsDiscoveryLoadingLabel),
          findsOneWidget,
        );
        verifyNever(
          () => cubit.loadMorePeopleLists(retry: any(named: 'retry')),
        );
      });
    });
  });
}
