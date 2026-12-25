// ABOUTME: Tests for UserPickerSheet widget
// ABOUTME: Verifies search functionality, local follow search, and user selection

import 'dart:async';

// Riverpod 3 exports `Override` from `misc.dart`, not the main entry point.
import 'package:bloc/bloc.dart';
import 'package:clock/clock.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/user_search/user_search_bloc.dart';
import 'package:openvine/constants/search_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_ranking_providers.dart';
import 'package:openvine/services/user_ranking/user_ranking_signals_loader.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/user_indicator_line.dart';
import 'package:openvine/widgets/user_picker_sheet.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod/misc.dart';
import 'package:rxdart/rxdart.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:user_ranking/user_ranking.dart';

import '../helpers/test_pubkeys.dart';

/// Mock for ProfileRepository
class _MockProfileRepository extends Mock implements ProfileRepository {}

/// Mock for FollowRepository
class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

/// Fails the picker's search bloc on close and leaves every other bloc alone.
class _FailingSearchCloseObserver extends BlocObserver {
  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    if (bloc is UserSearchBloc) throw Exception('search close failed');
  }
}

_MockContentBlocklistRepository _createMockContentBlocklistRepository({
  Set<String> blockedPubkeys = const {},
}) {
  final mock = _MockContentBlocklistRepository();
  when(() => mock.shouldFilterFromFeeds(any())).thenReturn(false);
  for (final pubkey in blockedPubkeys) {
    when(() => mock.shouldFilterFromFeeds(pubkey)).thenReturn(true);
  }
  return mock;
}

/// Create a mock ProfileRepository
_MockProfileRepository _createMockProfileRepository({
  List<UserProfile> searchResults = const [],
  List<UserProfile> cachedProfiles = const [],
}) {
  final mock = _MockProfileRepository();

  // Mock searchUsersProgressive (used by UserSearchBloc)
  when(
    () => mock.searchUsersProgressive(
      query: any(named: 'query'),
      limit: any(named: 'limit'),
      offset: any(named: 'offset'),
      sortBy: any(named: 'sortBy'),
      hasVideos: any(named: 'hasVideos'),
      boostPubkeys: any(named: 'boostPubkeys'),
      cancellationToken: any(named: 'cancellationToken'),
    ),
  ).thenAnswer(
    (_) => Stream.value(
      ProgressiveSearchResult(
        profiles: searchResults,
        sources: const {},
        isComplete: true,
      ),
    ),
  );

  // Default for unknown pubkeys. Registered first so the per-profile stubs
  // below win — mocktail resolves to the most recently registered match.
  when(
    () => mock.getCachedProfile(pubkey: any(named: 'pubkey')),
  ).thenAnswer((_) async => null);

  // Mock getCachedProfile
  for (final profile in cachedProfiles) {
    when(
      () => mock.getCachedProfile(pubkey: profile.pubkey),
    ).thenAnswer((_) async => profile);
  }

  // The batch lookup answers from the same per-pubkey stubs, so a test that
  // stubs a single profile gets it back through either entry point.
  when(() => mock.getCachedProfiles(pubkeys: any(named: 'pubkeys'))).thenAnswer(
    (invocation) async {
      final pubkeys = invocation.namedArguments[#pubkeys] as List<String>;
      final profiles = await Future.wait(
        pubkeys.map((pubkey) => mock.getCachedProfile(pubkey: pubkey)),
      );
      return profiles.whereType<UserProfile>().toList();
    },
  );
  when(
    () => mock.fetchBatchProfiles(pubkeys: any(named: 'pubkeys')),
  ).thenAnswer((_) async => const {});
  when(() => mock.isVanished(any())).thenReturn(false);

  return mock;
}

/// Create a mock FollowRepository
_MockFollowRepository _createMockFollowRepository({
  List<String> followingPubkeys = const [],
}) {
  final mock = _MockFollowRepository();
  when(() => mock.followingPubkeys).thenReturn(followingPubkeys);
  when(() => mock.followingStream).thenAnswer(
    (_) => BehaviorSubject<List<String>>.seeded(followingPubkeys).stream,
  );
  when(() => mock.isInitialized).thenReturn(true);
  when(() => mock.followingCount).thenReturn(followingPubkeys.length);
  when(mock.getMyFollowers).thenAnswer((_) async => followingPubkeys);
  when(
    mock.streamMyFollowers,
  ).thenAnswer((_) => Stream.value(followingPubkeys));
  return mock;
}

/// No account carries a NIP-62 tombstone.
///
/// Every scope needs it: `UserPickerSheet` resolves each row's name and avatar
/// through `profileVanishedProvider`, which derives from this stream, and
/// without an override that reaches the real database.
// ignore: specify_nonobvious_property_types
final _noVanishedProfiles = _vanishedProfiles(const {});

/// [pubkeys] carry a tombstone; nothing else does.
Override _vanishedProfiles(Set<String> pubkeys) =>
    vanishedProfilePubkeysProvider.overrideWith((ref) => Stream.value(pubkeys));

class _MockRankingSignalsLoader extends Mock
    implements UserRankingSignalsLoader {}

class _TestNostrSession extends NostrSession {
  void selectOwner(String pubkey) =>
      state = NostrSessionReadiness.identityKnown(pubkey: pubkey);
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: 'f' * 64);
}

final _profileAvailability = StateProvider<int>((ref) => 0);

final _rankingLoaderSelection = StateProvider<bool>((ref) => false);

List<String> _rowNames(WidgetTester tester) => find
    .descendant(of: find.byType(ListView), matching: find.byType(Text))
    .evaluate()
    .where(
      (element) =>
          element.findAncestorWidgetOfExactType<UserIndicatorLine>() == null,
    )
    .map((element) => (element.widget as Text).data)
    .whereType<String>()
    .toList();

void main() {
  late _MockRankingSignalsLoader rankingLoader;
  setUp(() {
    rankingLoader = _MockRankingSignalsLoader();
    when(() => rankingLoader.isEligible(any())).thenReturn(true);
    when(() => rankingLoader.load(any())).thenAnswer(
      (invocation) async => {
        for (final key
            in invocation.positionalArguments.single as Iterable<String>)
          key: UserRankingSignals(pubkey: key),
      },
    );
    when(() => rankingLoader.refreshInBackground(any())).thenReturn(null);
  });
  setUpAll(() {
    registerFallbackValue(SearchCancellationToken('test-search'));
  });

  TestWidgetsFlutterBinding.ensureInitialized();

  group(UserPickerSheet, () {
    group('account dependencies', () {
      testWidgets(
        'an owner change retires the picker even after switching back',
        (tester) async {
          final session = _TestNostrSession();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(() => session),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(
                  _createMockProfileRepository(),
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Private selection',
                    filterMode: UserPickerFilterMode.allUsers,
                  ),
                ),
              ),
            ),
          );
          expect(find.byType(TextField), findsOneWidget);
          session.selectOwner('e' * 64);
          await tester.pump();
          expect(find.byType(TextField), findsNothing);
          session.selectOwner('f' * 64);
          await tester.pump();
          expect(find.byType(TextField), findsNothing);
        },
      );

      for (final scenario in [
        (
          name: 'the owner changes',
          readiness: NostrSessionReadiness.identityKnown(pubkey: 'e' * 64),
        ),
        (
          name: 'sign-out starts',
          readiness: NostrSessionReadiness.tearingDown(pubkey: 'f' * 64),
        ),
      ]) {
        testWidgets(
          'a captured chip removal is inert after ${scenario.name}',
          (tester) async {
            final session = _TestNostrSession();
            final removable = UserProfile(
              pubkey: 'a' * 64,
              displayName: 'First collaborator',
              rawData: const {},
              createdAt: DateTime.utc(2026),
              eventId: 'c' * 64,
            );
            final retained = UserProfile(
              pubkey: 'b' * 64,
              displayName: 'Second collaborator',
              rawData: const {},
              createdAt: DateTime.utc(2026),
              eventId: 'd' * 64,
            );
            final toggled = <String>[];
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  nostrSessionProvider.overrideWith(() => session),
                  userRankingSignalsLoaderProvider.overrideWithValue(
                    rankingLoader,
                  ),
                  _noVanishedProfiles,
                  profileRepositoryProvider.overrideWithValue(
                    _createMockProfileRepository(),
                  ),
                  followRepositoryProvider.overrideWithValue(
                    _createMockFollowRepository(),
                  ),
                ],
                child: MaterialApp(
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: Scaffold(
                    body: UserPickerSheet(
                      title: 'Collaborators',
                      filterMode: UserPickerFilterMode.allUsers,
                      initialSelectedProfiles: [removable, retained],
                      showSelectedProfiles: true,
                      onUserToggled: (profile) => toggled.add(profile.pubkey),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            await tester.tap(
              find.bySemanticsLabel('Remove First collaborator'),
            );
            await tester.pumpAndSettle();
            expect(toggled, [removable.pubkey]);
            expect(find.text('First collaborator'), findsNothing);
            expect(find.text('Second collaborator'), findsOneWidget);

            // Chip removal completes after its reverse animation. Retain the
            // parent callback to exercise a completion after session retirement.
            final selectedRow = tester.widget(
              find.byWidgetPredicate(
                (widget) =>
                    widget.runtimeType.toString() == '_SelectedChipsRow',
              ),
            );
            final onRemove =
                (selectedRow as dynamic).onRemove as ValueChanged<UserProfile>;
            session.update(scenario.readiness);
            // No frame has unmounted the old view yet: the account gate must
            // reject this callback even while its State is still mounted.
            expect(() => onRemove(retained), returnsNormally);
            expect(toggled, [removable.pubkey]);
            await tester.pumpAndSettle();
            expect(find.byType(TextField), findsNothing);
            // A callback retained beyond disposal must also be harmless.
            expect(() => onRemove(retained), returnsNormally);
            session.selectOwner('f' * 64);
            await tester.pumpAndSettle();
            expect(find.byType(TextField), findsNothing);
            expect(toggled, [removable.pubkey]);
            expect(tester.takeException(), isNull);
          },
        );
      }

      testWidgets(
        'preserves search text when same-owner ranking dependencies change',
        (tester) async {
          final replacement = _MockRankingSignalsLoader();
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWith(
                  (ref) => ref.watch(_rankingLoaderSelection)
                      ? replacement
                      : rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(
                  _createMockProfileRepository(),
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.allUsers,
                  ),
                ),
              ),
            ),
          );
          await tester.enterText(find.byType(TextField), 'before');
          await tester.pump();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'before',
          );
          final container = ProviderScope.containerOf(
            tester.element(find.byType(UserPickerSheet)),
          );
          container.read(_rankingLoaderSelection.notifier).state = true;
          await tester.pump();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'before',
          );
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump(searchDebounceDuration);
          expect(tester.takeException(), isNull);
        },
      );
    });

    // #10017: a clear must win over a search that has not started yet.
    group('clearing the search', () {
      testWidgets('starts no search when the field is cleared before the '
          'debounce ends', (tester) async {
        final repository = _createMockProfileRepository(
          searchResults: [
            UserProfile(
              pubkey: 'b' * 64,
              displayName: 'Bob',
              rawData: const {},
              createdAt: DateTime(2026),
              eventId: 'e' * 64,
            ),
          ],
        );
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(repository),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'bo');
        await tester.pump(const Duration(milliseconds: 100));
        await tester.enterText(find.byType(TextField), '');
        await tester.pump(const Duration(milliseconds: 400));
        // The search stream's own completion needs a real turn to land.
        await tester.runAsync(() async {});
        await tester.pump();
        await tester.runAsync(() async {});
        await tester.pump();

        expect(find.text('Bob'), findsNothing);
        verifyNever(
          () => repository.searchUsersProgressive(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        );
      });
    });

    group('renders', () {
      testWidgets(
        'stored nonmutual collaborator can be removed',
        (tester) async {
          final former = UserProfile(
            pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
            name: 'Former mutual',
            rawData: const {'name': 'Former mutual'},
            createdAt: DateTime(2026),
            eventId: 'former-profile',
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(
                  _createMockProfileRepository(cachedProfiles: [former]),
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Collaborators',
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                    initialSelectedProfiles: [former],
                    showSelectedProfiles: true,
                    onUserToggled: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text('Former mutual'),
            findsOneWidget,
            reason: 'An existing collaborator remains revocable even after they cease to be a mutual follow',
          );
          await tester.tap(find.bySemanticsLabel('Remove Former mutual'));
          await tester.pumpAndSettle();
          expect(find.text('Former mutual'), findsNothing);
        },
      );

      testWidgets('header describes cancel and confirm actions', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  maxCount: 2,
                ),
              ),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.userPickerCancelSemanticLabel),
          findsOneWidget,
        );
        expect(
          find.bySemanticsLabel(l10n.userPickerConfirmSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('header offers confirm in uncapped multi-select too', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  // No maxCount: the caller tracks the selection itself, and
                  // still needs a way to say "done".
                  onUserToggled: (_) {},
                ),
              ),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.userPickerConfirmSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('header describes clearing an existing selection', (
        tester,
      ) async {
        final selectedProfile = UserProfile(
          pubkey: 'selected-pubkey',
          name: 'Selected User',
          rawData: const {'name': 'Selected User'},
          createdAt: DateTime(2026),
          eventId: 'selected-event',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  initialSelectedProfiles: [selectedProfile],
                ),
              ),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.userPickerClearSelectionSemanticLabel),
          findsOneWidget,
        );
      });

      testWidgets('header offers nothing to clear when the only initial '
          'selection is the excluded viewer', (tester) async {
        const viewerPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final viewer = UserProfile(
          pubkey: viewerPubkey,
          name: 'Viewer',
          rawData: const {'name': 'Viewer'},
          createdAt: DateTime(2026),
          eventId: 'viewer-event',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  excludeViewerPubkey: viewerPubkey,
                  initialSelectedProfiles: [viewer],
                ),
              ),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.userPickerClearSelectionSemanticLabel),
          findsNothing,
        );
      });

      testWidgets('search text field', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        expect(find.byType(TextField), findsOneWidget);
      });

      testWidgets('search icon in text field', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == DivineIconName.search,
          ),
          findsOneWidget,
        );
      });

      testWidgets('"Type a name to search" hint for allUsers mode', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Type a name to search'), findsOneWidget);
      });

      testWidgets('shows custom searchText in the header when provided', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  searchText: 'Mutual followers',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        expect(find.text('Mutual followers'), findsOneWidget);
      });
    });

    group('ranked local mutuals', () {
      final a = 'a' * 64;
      final b = 'b' * 64;
      final c = 'c' * 64;
      final d = 'd' * 64;
      UserProfile profile(String key, String name) => UserProfile(
        pubkey: key,
        displayName: name,
        rawData: const {},
        createdAt: DateTime.utc(2026),
        eventId: 'e' * 64,
      );

      Future<void> pumpLocal(
        WidgetTester tester, {
        required List<UserProfile> profiles,
        Stream<List<String>>? followers,
        Stream<Set<String>>? vanished,
      }) async {
        final follow = _createMockFollowRepository(
          followingPubkeys: profiles.map((p) => p.pubkey).toList(),
        );
        if (followers != null) {
          when(follow.streamMyFollowers).thenAnswer((_) => followers);
        }
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              vanishedProfilePubkeysProvider.overrideWith(
                (ref) => vanished ?? Stream.value(<String>{}),
              ),
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: profiles),
              ),
              followRepositoryProvider.overrideWithValue(follow),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  onUserToggled: (_) {},
                ),
              ),
            ),
          ),
        );
        if (followers == null) {
          await tester.pumpAndSettle();
        } else {
          await tester.pump();
          await tester.pump();
        }
      }

      testWidgets('local picker displays cached count and recent post', (
        tester,
      ) async {
        when(() => rankingLoader.load(any())).thenAnswer(
          (_) async => {
            a: UserRankingSignals(
              pubkey: a,
              videoCount: 18,
              lastPostedAt: clock.now().subtract(const Duration(hours: 2)),
            ),
          },
        );
        await pumpLocal(tester, profiles: [profile(a, 'Ada')]);
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.textContaining(l10n.searchUserVideoCount(18, '18')),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            l10n.userRowPosted(l10n.timeAgo(l10n.timeShortHours(2))),
          ),
          findsOneWidget,
        );
      });

      List<String> rows(WidgetTester tester) => _rowNames(tester);

      testWidgets("picker lists DM'd mutuals before other mutuals", (
        tester,
      ) async {
        when(() => rankingLoader.load(any())).thenAnswer(
          (_) async => {
            a: UserRankingSignals(pubkey: a, youFollow: true, followsYou: true),
            b: UserRankingSignals(
              pubkey: b,
              youFollow: true,
              followsYou: true,
              lastInteractionAt: DateTime.now(),
            ),
          },
        );
        await pumpLocal(
          tester,
          profiles: [profile(a, 'Alice'), profile(b, 'Zoe')],
        );
        expect(rows(tester), ['Zoe', 'Alice']);
        expect(
          find.text(
            lookupAppLocalizations(const Locale('en')).socialProofMutual,
          ),
          findsNWidgets(2),
        );
      });

      testWidgets('vanished update keeps positions', (tester) async {
        final vanished = StreamController<Set<String>>();
        addTearDown(() => unawaited(vanished.close()));
        await pumpLocal(
          tester,
          profiles: [profile(a, 'Zoe'), profile(b, 'Maria')],
          vanished: vanished.stream,
        );
        expect(rows(tester), ['Maria', 'Zoe']);
        vanished.add({a});
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(rows(tester), ['Maria', l10n.profileDeletedAccountName]);
      });

      testWidgets('late mutuals append in first-visible order', (tester) async {
        final followers = StreamController<List<String>>();
        addTearDown(() => unawaited(followers.close()));
        await pumpLocal(
          tester,
          profiles: [
            profile(a, 'Zoe'),
            profile(b, 'Maria'),
            profile(c, 'Aaron'),
            profile(d, 'Abel'),
          ],
          followers: followers.stream,
        );
        followers.add([a]);
        await tester.pumpAndSettle();
        expect(rows(tester), ['Zoe']);
        followers.add([a, b]);
        await tester.pumpAndSettle();
        expect(rows(tester), ['Zoe', 'Maria']);
        followers.add([a, b, c, d]);
        await tester.pumpAndSettle();
        expect(rows(tester), ['Zoe', 'Maria', 'Aaron', 'Abel']);
      });

      testWidgets('successful ranking omissions stay hidden', (tester) async {
        when(() => rankingLoader.load(any())).thenAnswer(
          (_) async => {
            b: UserRankingSignals(pubkey: b),
          },
        );
        await pumpLocal(
          tester,
          profiles: [profile(a, 'Omitted'), profile(b, 'Visible')],
        );
        expect(rows(tester), ['Visible']);
      });

      testWidgets('ranking failure still excludes ineligible mutuals', (
        tester,
      ) async {
        final previousCategories = Set<LogCategory>.from(
          UnifiedLogger.enabledCategories,
        );
        UnifiedLogger.enableCategories({LogCategory.relay});
        addTearDown(() => UnifiedLogger.enableCategories(previousCategories));
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        when(() => rankingLoader.load(any()))
            .thenThrow(StateError('local signals'));
        when(() => rankingLoader.isEligible(a)).thenReturn(false);
        await pumpLocal(
          tester,
          profiles: [profile(a, 'Blocked'), profile(b, 'Visible')],
        );
        expect(rows(tester), ['Visible']);
        expect(tester.takeException(), isNull);
        final rankingFailures = logCapture
            .getRecentLogs()
            .where(
              (entry) =>
                  entry.name == 'UserPickerSheet' &&
                  entry.level == LogLevel.error &&
                  entry.message.startsWith('Failed to load follow ranking:'),
            )
            .toList();
        expect(rankingFailures, hasLength(1));
        expect(rankingFailures.single.category, LogCategory.system);
        expect(
          rankingFailures.single.message,
          contains('Failed to load follow ranking: Bad state: local signals'),
        );
      });
    });

    group('local account boundary', () {
      final a = 'a' * 64;
      final b = 'b' * 64;
      UserProfile profile(String key, String name) => UserProfile(
        pubkey: key,
        displayName: name,
        rawData: const {},
        createdAt: DateTime.utc(2026),
        eventId: 'e' * 64,
      );

      testWidgets(
        'same-owner profile availability preserves query selection and visible order',
        (tester) async {
          final profiles = [profile(a, 'Zelda'), profile(b, 'Maria')];
          final original = _createMockProfileRepository(
            cachedProfiles: profiles,
          );
          final replacement = _createMockProfileRepository(
            cachedProfiles: [profile(a, 'Aaron')],
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWith(
                  (ref) => switch (ref.watch(_profileAvailability)) {
                    0 => original,
                    1 => null,
                    _ => replacement,
                  },
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(followingPubkeys: [a, b]),
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    maxCount: 3,
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('Maria'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'a');
          await tester.pumpAndSettle();
          expect(find.text('1/3 Title'), findsOneWidget);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(UserPickerSheet)),
          );
          container.read(_profileAvailability.notifier).state = 1;
          await tester.pumpAndSettle();
          expect(container.read(profileRepositoryProvider), isNull);
          container.read(_profileAvailability.notifier).state = 2;
          await tester.pumpAndSettle();
          expect(container.read(profileRepositoryProvider), same(replacement));
          // A completed Stream.value subscription cancels through a root-zone
          // future. Let that real microtask finish before reading refreshed rows.
          await tester.runAsync(() async {});
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'a',
          );
          expect(find.text('1/3 Title'), findsOneWidget);
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(
            find.bySemanticsLabel(
              l10n.userPickerRemoveSelectionSemantics('Maria'),
            ),
          );
          await tester.pumpAndSettle();
          final names = _rowNames(tester);
          expect(names, ['Maria', 'Aaron']);
        },
      );

      testWidgets(
        'tombstone during profile unavailability updates restored search without resetting the flow',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final vanished = StreamController<Set<String>>();
          addTearDown(() => unawaited(vanished.close()));
          final repository = _createMockProfileRepository(
            cachedProfiles: [
              profile(a, 'Zoe').copyWith(nip05: 'zoe@example.invalid'),
              profile(b, 'Maria'),
            ],
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                vanishedProfilePubkeysProvider.overrideWith(
                  (ref) => vanished.stream,
                ),
                profileRepositoryProvider.overrideWith(
                  (ref) =>
                      ref.watch(_profileAvailability) == 1 ? null : repository,
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(followingPubkeys: [a, b]),
                ),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    maxCount: 3,
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          List<String> names() => tester
              .widgetList<Text>(
                find.descendant(
                  of: find.byType(ListView),
                  matching: find.byType(Text),
                ),
              )
              .map((text) => text.data)
              .whereType<String>()
              .where(
                (text) =>
                    text == 'Maria' ||
                    text == 'Zoe' ||
                    text == l10n.profileDeletedAccountName,
              )
              .toList();
          expect(names(), ['Maria', 'Zoe']);
          await tester.tap(find.text('Maria'));
          await tester.pumpAndSettle();
          await tester.enterText(find.byType(TextField), 'Zoe');
          await tester.pumpAndSettle();
          expect(names(), ['Zoe']);
          expect(find.text('1/3 Title'), findsOneWidget);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(UserPickerSheet)),
          );
          // Another mounted surface keeps the persistent identity stream active
          // while this sheet temporarily has no profile-backed rows.
          final identitySubscription = container.listen(
            vanishedProfilePubkeysProvider,
            (_, _) {},
          );
          addTearDown(identitySubscription.close);
          container.read(_profileAvailability.notifier).state = 1;
          await tester.pumpAndSettle();
          expect(find.byType(TextField), findsNothing);
          vanished.add({a});
          await tester.pumpAndSettle();
          expect(container.read(vanishedProfilePubkeysProvider).value, {a});
          container.read(_profileAvailability.notifier).state = 2;
          await tester.pumpAndSettle();
          expect(
            tester.widget<TextField>(find.byType(TextField)).controller!.text,
            'Zoe',
          );
          expect(find.text('1/3 Title'), findsOneWidget);
          expect(names(), isEmpty);
          await tester.enterText(find.byType(TextField), 'zoe@example.invalid');
          await tester.pumpAndSettle();
          expect(names(), isEmpty);
          await tester.enterText(
            find.byType(TextField),
            l10n.profileDeletedAccountName,
          );
          await tester.pumpAndSettle();
          expect(names(), [l10n.profileDeletedAccountName]);
          await tester.enterText(find.byType(TextField), '');
          await tester.pumpAndSettle();
          await tester.tap(
            find.bySemanticsLabel(
              l10n.userPickerRemoveSelectionSemantics('Maria'),
            ),
          );
          await tester.pumpAndSettle();
          expect(names(), ['Maria', l10n.profileDeletedAccountName]);
        },
      );

      testWidgets(
        'cache refresh failure removes newly ineligible and unfollowed rows',
        (tester) async {
          final capture = LogCaptureService();
          await capture.clearAllLogs();
          addTearDown(capture.clearAllLogs);
          final c = 'c' * 64;
          final profiles = [
            profile(a, 'Blocked'),
            profile(b, 'Unfollowed'),
            profile(c, 'Visible'),
          ];
          final original = _createMockProfileRepository(
            cachedProfiles: profiles,
          );
          final replacement = _createMockProfileRepository();
          when(
            () => replacement.getCachedProfiles(pubkeys: any(named: 'pubkeys')),
          ).thenThrow(StateError('cache refresh'));
          final follow = _createMockFollowRepository(
            followingPubkeys: [a, b, c],
          );
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWith(
                  (ref) => ref.watch(_profileAvailability) == 0
                      ? original
                      : replacement,
                ),
                followRepositoryProvider.overrideWithValue(follow),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Blocked'), findsOneWidget);
          expect(find.text('Unfollowed'), findsOneWidget);
          expect(find.text('Visible'), findsOneWidget);
          when(() => follow.followingPubkeys).thenReturn([a, c]);
          when(() => rankingLoader.isEligible(a)).thenReturn(false);
          final container = ProviderScope.containerOf(
            tester.element(find.byType(UserPickerSheet)),
          );
          container.read(_profileAvailability.notifier).state = 1;
          await tester.pumpAndSettle();
          await tester.runAsync(() async {});
          await tester.pumpAndSettle();
          expect(find.text('Blocked'), findsNothing);
          expect(find.text('Unfollowed'), findsNothing);
          expect(find.text('Visible'), findsOneWidget);
          expect(tester.takeException(), isNull);
          expect(
            capture
                .getRecentLogs()
                .where((entry) => entry.name == 'UserPickerSheet')
                .map((entry) => entry.message),
            contains(
              'Failed to load the user picker: Bad state: cache refresh',
            ),
          );
        },
      );

      testWidgets('owner switch discards an in-flight local preload', (
        tester,
      ) async {
        final cached = Completer<List<UserProfile>>();
        final repository = _createMockProfileRepository();
        var calls = 0;
        when(() => repository.getCachedProfiles(pubkeys: any(named: 'pubkeys')))
            .thenAnswer((_) {
              calls++;
              return calls == 1
                  ? cached.future
                  : Future.value([profile(b, 'Current')]);
            });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(repository),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(followingPubkeys: [a, b]),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        final container = ProviderScope.containerOf(
          tester.element(find.byType(UserPickerSheet)),
        );
        container
            .read(nostrSessionProvider.notifier)
            .update(NostrSessionReadiness.identityKnown(pubkey: 'e' * 64));
        await tester.pump();
        await tester.pump();
        cached.complete([profile(a, 'Previous')]);
        await tester.pumpAndSettle();
        expect(find.text('Current'), findsNothing);
        expect(find.text('Previous'), findsNothing);
        expect(find.byType(TextField), findsNothing);
        container
            .read(nostrSessionProvider.notifier)
            .update(NostrSessionReadiness.identityKnown(pubkey: 'f' * 64));
        await tester.pump();
        expect(find.byType(TextField), findsNothing);
      });
    });

    group('mutualFollowsOnly mode', () {
      testWidgets('excludes the viewer from self-following mutuals', (
        tester,
      ) async {
        const viewerPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final viewer = UserProfile(
          pubkey: viewerPubkey,
          name: 'Viewer',
          rawData: const {'name': 'Viewer'},
          createdAt: DateTime.now(),
          eventId: 'viewer-event',
        );
        final mutual = UserProfile(
          pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          name: 'Mutual',
          rawData: const {'name': 'Mutual'},
          createdAt: DateTime.now(),
          eventId: 'mutual-event',
        );
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [viewer.pubkey, mutual.pubkey],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [viewer, mutual]),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  excludeViewerPubkey: viewerPubkey,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Viewer'), findsNothing);
        expect(find.text('Mutual'), findsNWidgets(2));
      });

      testWidgets('excludes the viewer case-insensitively', (tester) async {
        const viewerPubkey =
            'abcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcdefabcd';
        final viewer = UserProfile(
          pubkey: viewerPubkey,
          name: 'Viewer',
          rawData: const {'name': 'Viewer'},
          createdAt: DateTime.now(),
          eventId: 'viewer-event',
        );
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [viewer.pubkey],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [viewer]),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  excludeViewerPubkey: viewerPubkey.toUpperCase(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Viewer'), findsNothing);
      });

      testWidgets('excluded initial viewer does not consume a selection slot', (
        tester,
      ) async {
        const viewerPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final viewer = UserProfile(
          pubkey: viewerPubkey,
          name: 'Viewer',
          rawData: const {'name': 'Viewer'},
          createdAt: DateTime.now(),
          eventId: 'viewer-event',
        );
        final mutual = UserProfile(
          pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          name: 'Mutual',
          rawData: const {'name': 'Mutual'},
          createdAt: DateTime.now(),
          eventId: 'mutual-event',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [viewer, mutual]),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(
                  followingPubkeys: [viewer.pubkey, mutual.pubkey],
                ),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  maxCount: 1,
                  excludeViewerPubkey: viewerPubkey,
                  initialSelectedProfiles: [viewer],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('0/1 Title'), findsOneWidget);
        await tester.tap(find.text('Mutual').first);
        await tester.pumpAndSettle();

        expect(find.text('1/1 Title'), findsOneWidget);
      });

      testWidgets('shows loading indicator until the first follower source '
          'answers', (tester) async {
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: ['pubkey1'],
        );
        // No source has answered yet.
        final followers = StreamController<List<String>>();
        // Not awaited: the widget is still listening at teardown, so the done
        // event would never be delivered and the test would hang.
        addTearDown(() => unawaited(followers.close()));
        when(
          mockFollowRepo.streamMyFollowers,
        ).thenAnswer((_) => followers.stream);

        final mockProfileRepo = _createMockProfileRepository(
          cachedProfiles: [
            UserProfile(
              pubkey: 'pubkey1',
              name: 'User One',
              rawData: const {'name': 'User One'},
              createdAt: DateTime.now(),
              eventId: 'event1',
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pump();

        // Profiles are already resolved — the spinner is waiting on the
        // mutual check, not on the profile lookup.
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text('User One'), findsNothing);
      });

      testWidgets('shows empty state when no follows exist', (tester) async {
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should show empty follow list message
        expect(find.text('Your crew is out there'), findsOneWidget);
      });

      testWidgets('shows "Go back" button in empty state', (tester) async {
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Go back'), findsOneWidget);
      });

      testWidgets('falls back to local follows when every follower source '
          'fails', (tester) async {
        final profile = UserProfile(
          pubkey: 'pubkey1',
          name: 'User One',
          rawData: const {'name': 'User One'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: ['pubkey1'],
        );
        when(mockFollowRepo.streamMyFollowers).thenAnswer(
          (_) => Stream<List<String>>.error(Exception('relay down')),
        );

        final mockProfileRepo = _createMockProfileRepository();
        when(
          () => mockProfileRepo.getCachedProfile(pubkey: 'pubkey1'),
        ).thenAnswer((_) async => profile);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text('User One'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      group('mutual lookup', () {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final maria = UserProfile(
          pubkey: syntheticTestPubkey,
          name: 'Maria',
          rawData: const {},
          createdAt: DateTime.utc(2026),
          eventId: 'event1',
        );

        Future<void> pumpPicker(
          WidgetTester tester, {
          required Stream<List<String>> followers,
          List<UserProfile> cachedProfiles = const [],
          int? maxCount,
          ValueChanged<UserProfile>? onUserToggled,
        }) {
          final follow = _createMockFollowRepository(
            followingPubkeys: [syntheticTestPubkey],
          );
          when(follow.streamMyFollowers).thenAnswer((_) => followers);
          return tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(
                  _createMockProfileRepository(cachedProfiles: cachedProfiles),
                ),
                followRepositoryProvider.overrideWithValue(follow),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                    maxCount: maxCount,
                    onUserToggled: onUserToggled,
                  ),
                ),
              ),
            ),
          );
        }

        testWidgets('says the search failed when no follower source answers', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await pumpPicker(
            tester,
            followers: Stream.error(Exception('relay down')),
          );
          await tester.pumpAndSettle();

          expect(
            tester.getSemantics(find.text(l10n.userPickerSearchFailedTryAgain)),
            isSemantics(
              label: l10n.userPickerSearchFailedTryAgain,
              isLiveRegion: true,
            ),
          );
          expect(find.text(l10n.userPickerEmptyFollowListTitle), findsNothing);
          handle.dispose();
        });

        group('when nobody is confirmed and one source timed out', () {
          late _MockNostrClient nostr;
          late _MockFunnelcakeApiClient api;
          late Stream<List<String>> followers;

          setUp(() {
            registerFallbackValue(<Filter>[]);
            nostr = _MockNostrClient();
            api = _MockFunnelcakeApiClient();
            when(() => nostr.publicKey).thenReturn(testPubkeyFromSeed(1));
            when(nostr.resolvePublicKey)
                .thenAnswer((_) async => testPubkeyFromSeed(1));
            when(() => nostr.hasKeys).thenReturn(true);
            when(() => api.isAvailable).thenReturn(true);
            followers = FollowRepository(
              nostrClient: nostr,
              funnelcakeApiClient: api,
              indexerRelayUrls: const [],
            ).streamMyFollowers();
          });

          void stubRelays(Future<QueryResult> Function() answer) => when(
            () => nostr.readEvents(any(), requireAllRelaysSettled: true),
          ).thenAnswer((_) => answer());

          void stubApi(Future<PaginatedPubkeys> Function() answer) => when(
            () => api.getFollowers(
              pubkey: any(named: 'pubkey'),
              limit: any(named: 'limit'),
            ),
          ).thenAnswer((_) => answer());

          testWidgets('asks to try again instead of listing a follow when the '
              'API timed out', (tester) async {
            stubRelays(
              () async =>
                  const QueryResult(events: [], endedBy: QueryEnd.complete),
            );
            stubApi(() async => throw const FunnelcakeTimeoutException());
            await pumpPicker(
              tester,
              followers: followers,
              cachedProfiles: [maria],
            );
            await tester.pumpAndSettle();

            expect(find.text('Maria'), findsNothing);
            expect(
              find.text(l10n.userPickerSearchFailedTryAgain),
              findsOneWidget,
            );
          });

          testWidgets('lists nobody when the relays timed out after a full '
              'answer from the API', (tester) async {
            stubRelays(() async => throw TimeoutException('relays'));
            stubApi(() async => PaginatedPubkeys.empty);
            await pumpPicker(
              tester,
              followers: followers,
              cachedProfiles: [maria],
            );
            await tester.pumpAndSettle();

            expect(find.text('Maria'), findsNothing);
            expect(
              find.text(l10n.userPickerEmptyFollowListTitle),
              findsOneWidget,
            );
          });
        });

        testWidgets('keeps loading a typed name until every answer is in', (
          tester,
        ) async {
          final followers = StreamController<List<String>>();
          addTearDown(() => unawaited(followers.close()));
          await pumpPicker(
            tester,
            followers: followers.stream,
            cachedProfiles: [maria],
          );
          followers.add([syntheticTestPubkey]);
          await tester.pumpAndSettle();
          expect(find.text('Maria'), findsOneWidget);

          await tester.enterText(find.byType(TextField), 'Zoe');
          await tester.pump();
          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
          expect(find.text(l10n.userSearchNoResults), findsNothing);

          unawaited(followers.close());
          await tester.pumpAndSettle();
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          expect(find.text(l10n.userSearchNoResults), findsOneWidget);
        });

        testWidgets('keeps loading while everyone listed so far is picked', (
          tester,
        ) async {
          final followers = StreamController<List<String>>();
          addTearDown(() => unawaited(followers.close()));
          await pumpPicker(
            tester,
            followers: followers.stream,
            cachedProfiles: [maria],
            maxCount: 2,
          );
          followers.add([syntheticTestPubkey]);
          await tester.pumpAndSettle();
          expect(find.byType(BrandedLoadingIndicator), findsNothing);

          await tester.tap(find.text('Maria'));
          await tester.pump();
          expect(find.byType(BrandedLoadingIndicator), findsOneWidget);

          unawaited(followers.close());
          await tester.pumpAndSettle();
          expect(find.byType(BrandedLoadingIndicator), findsNothing);
        });

        testWidgets('shows the empty state when nobody follows back', (
          tester,
        ) async {
          await pumpPicker(tester, followers: Stream.value(const []));
          await tester.pumpAndSettle();

          expect(
            find.text(l10n.userPickerEmptyFollowListTitle),
            findsOneWidget,
          );
          expect(find.text(l10n.userPickerSearchFailedTryAgain), findsNothing);
        });

        testWidgets('lets a mutual without a profile be picked', (
          tester,
        ) async {
          final picked = <String>[];
          await pumpPicker(
            tester,
            followers: Stream.value([syntheticTestPubkey]),
            onUserToggled: (profile) => picked.add(profile.pubkey),
          );
          await tester.pumpAndSettle();
          await tester.tap(
            find.text(UserProfile.defaultDisplayNameFor(syntheticTestPubkey)),
          );

          expect(picked, [syntheticTestPubkey]);
        });
      });

      testWidgets('result tile announces the action and the nip05 handle', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        final profile = UserProfile(
          pubkey: 'pubkey1',
          name: 'User One',
          nip05: 'user.one@example.com',
          rawData: const {'name': 'User One', 'nip05': 'user.one@example.com'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );

        when(() => rankingLoader.load(any())).thenAnswer(
          (_) async => {
            'pubkey1': const UserRankingSignals(
              pubkey: 'pubkey1',
              youFollow: true,
              followsYou: true,
              videoCount: 18,
            ),
          },
        );

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: ['pubkey1'],
        );
        when(
          mockFollowRepo.streamMyFollowers,
        ).thenAnswer((_) => Stream<List<String>>.value(['pubkey1']));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [profile]),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        final label = tester
            .getSemantics(find.text('User One'))
            .getSemanticsData()
            .label;

        expect(label, contains(l10n.userPickerSelectSemantics('User One')));
        // Two follows can share a display name; the handle is what tells
        // them apart, so it must survive the tile's ExcludeSemantics.
        expect(label, contains('user.one@example.com'));
        expect(label, contains(l10n.socialProofMutual));
        expect(label, contains(l10n.searchUserVideoCount(18, '18')));

        handle.dispose();
      });

      testWidgets('renders mutuals from the first follower source and adds '
          'later ones', (tester) async {
        final profiles = [
          UserProfile(
            pubkey: 'pubkey1',
            name: 'Fast User',
            rawData: const {'name': 'Fast User'},
            createdAt: DateTime.now(),
            eventId: 'event1',
          ),
          UserProfile(
            pubkey: 'pubkey2',
            name: 'Slow User',
            rawData: const {'name': 'Slow User'},
            createdAt: DateTime.now(),
            eventId: 'event2',
          ),
        ];

        final followers = StreamController<List<String>>();
        // Not awaited: the widget is still listening at teardown, so the done
        // event would never be delivered and the test would hang.
        addTearDown(() => unawaited(followers.close()));

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: ['pubkey1', 'pubkey2'],
        );
        when(
          mockFollowRepo.streamMyFollowers,
        ).thenAnswer((_) => followers.stream);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: profiles),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // The fast source alone is enough to leave the spinner. Two pumps:
        // one to deliver the stream event, one to render the rebuild.
        followers.add(['pubkey1']);
        await tester.pump();
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsNothing);
        expect(find.text('Fast User'), findsOneWidget);
        expect(find.text('Slow User'), findsNothing);

        // A slower source only ever adds rows.
        followers.add(['pubkey1', 'pubkey2']);
        await tester.pump();
        await tester.pump();

        expect(find.text('Fast User'), findsOneWidget);
        expect(find.text('Slow User'), findsOneWidget);
      });

      testWidgets(
        'keeps the active filter when later follower sources add rows',
        (tester) async {
          final profiles = [
            UserProfile(
              pubkey: 'pubkey1',
              name: 'Fast User',
              rawData: const {'name': 'Fast User'},
              createdAt: DateTime.now(),
              eventId: 'event1',
            ),
            UserProfile(
              pubkey: 'pubkey2',
              name: 'Slow Match',
              rawData: const {'name': 'Slow Match'},
              createdAt: DateTime.now(),
              eventId: 'event2',
            ),
          ];

          final followers = StreamController<List<String>>();
          addTearDown(() => unawaited(followers.close()));

          final mockFollowRepo = _createMockFollowRepository(
            followingPubkeys: ['pubkey1', 'pubkey2'],
          );
          when(
            mockFollowRepo.streamMyFollowers,
          ).thenAnswer((_) => followers.stream);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(
                  _createMockProfileRepository(cachedProfiles: profiles),
                ),
                followRepositoryProvider.overrideWithValue(mockFollowRepo),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          followers.add(['pubkey1']);
          await tester.pump();
          await tester.pump();

          expect(find.text('Fast User'), findsOneWidget);
          expect(find.text('Slow Match'), findsNothing);

          await tester.enterText(find.byType(TextField), 'slow');
          await tester.pump();

          expect(find.text('Fast User'), findsNothing);
          expect(find.text('Slow Match'), findsNothing);

          followers.add(['pubkey1', 'pubkey2']);
          await tester.pump();
          await tester.pump();

          expect(find.text('Fast User'), findsNothing);
          expect(find.text('Slow Match'), findsOneWidget);
        },
      );

      testWidgets('keeps the spinner while an early source reports no '
          'followers', (tester) async {
        final profile = UserProfile(
          pubkey: 'pubkey1',
          name: 'Late Mutual',
          rawData: const {'name': 'Late Mutual'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );

        final followers = StreamController<List<String>>();
        // Not awaited: the widget is still listening at teardown, so the done
        // event would never be delivered and the test would hang.
        addTearDown(() => unawaited(followers.close()));

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: ['pubkey1'],
        );
        when(
          mockFollowRepo.streamMyFollowers,
        ).thenAnswer((_) => followers.stream);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [profile]),
              ),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        // An empty first emission must not flash the "no follows" state.
        followers.add(const []);
        await tester.pump();
        await tester.pump();

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text('Your crew is out there'), findsNothing);

        followers.add(['pubkey1']);
        await tester.pump();
        await tester.pump();

        expect(find.text('Late Mutual'), findsOneWidget);
      });

      testWidgets('displays follow list after loading', (tester) async {
        final followPubkeys = ['pubkey1', 'pubkey2'];
        final profiles = [
          UserProfile(
            pubkey: 'pubkey1',
            name: 'User One',
            rawData: const {'name': 'User One'},
            createdAt: DateTime.now(),
            eventId: 'event1',
          ),
          UserProfile(
            pubkey: 'pubkey2',
            name: 'User Two',
            rawData: const {'name': 'User Two'},
            createdAt: DateTime.now(),
            eventId: 'event2',
          ),
        ];

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: followPubkeys,
        );

        final mockProfileRepo = _createMockProfileRepository(
          cachedProfiles: profiles,
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should not show empty state
        expect(find.text('Your crew is out there'), findsNothing);
      });

      testWidgets('clear button restores the unfiltered follow list', (
        tester,
      ) async {
        final profiles = [
          UserProfile(
            pubkey: 'pubkey1',
            name: 'Alpha',
            rawData: const {'name': 'Alpha'},
            createdAt: DateTime.now(),
            eventId: 'event1',
          ),
          UserProfile(
            pubkey: 'pubkey2',
            name: 'Bravo',
            rawData: const {'name': 'Bravo'},
            createdAt: DateTime.now(),
            eventId: 'event2',
          ),
        ];

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: profiles),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(
                  followingPubkeys: ['pubkey1', 'pubkey2'],
                ),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Alpha');
        await tester.pumpAndSettle();
        expect(find.text('Bravo'), findsNothing);

        // TextEditingController.clear() alone does not fire onChanged, so the
        // button has to dispatch the reset itself.
        final clearButton = find.descendant(
          of: find.byType(TextField),
          matching: find.byType(DivineIconButton),
        );
        expect(clearButton, findsOneWidget);
        await tester.tap(clearButton);
        await tester.pumpAndSettle();

        expect(find.text('Alpha'), findsOneWidget);
        expect(find.text('Bravo'), findsOneWidget);
      });

      testWidgets('clear button carries a semantic label', (tester) async {
        final profile = UserProfile(
          pubkey: 'pubkey1',
          name: 'Alpha',
          rawData: const {'name': 'Alpha'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(cachedProfiles: [profile]),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(followingPubkeys: ['pubkey1']),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField), 'Alpha');
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.bySemanticsLabel(l10n.userPickerClearSearchSemantics),
          findsOneWidget,
        );
      });

      testWidgets('filters blocked users from the follow list', (tester) async {
        final allowedProfile = UserProfile(
          pubkey: 'pubkey1',
          name: 'Allowed User',
          rawData: const {'name': 'Allowed User'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );
        final blockedProfile = UserProfile(
          pubkey: 'pubkey2',
          name: 'Blocked User',
          rawData: const {'name': 'Blocked User'},
          createdAt: DateTime.now(),
          eventId: 'event2',
        );

        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [allowedProfile.pubkey, blockedProfile.pubkey],
        );
        final mockProfileRepo = _createMockProfileRepository(
          cachedProfiles: [allowedProfile, blockedProfile],
        );
        final mockBlocklistRepo = _createMockContentBlocklistRepository(
          blockedPubkeys: {blockedProfile.pubkey},
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                mockBlocklistRepo,
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Allowed User'), findsOneWidget);
        expect(find.text('Blocked User'), findsNothing);
      });

      testWidgets(
        'displays "Filter by name..." hint for mutualFollowsOnly mode',
        (tester) async {
          final followPubkeys = ['pubkey1'];
          final profiles = [
            UserProfile(
              pubkey: 'pubkey1',
              name: 'User One',
              rawData: const {'name': 'User One'},
              createdAt: DateTime.now(),
              eventId: 'event1',
            ),
          ];

          final mockFollowRepo = _createMockFollowRepository(
            followingPubkeys: followPubkeys,
          );

          final mockProfileRepo = _createMockProfileRepository();
          when(
            () => mockProfileRepo.getCachedProfile(pubkey: 'pubkey1'),
          ).thenAnswer((_) async => profiles.first);

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(mockProfileRepo),
                profileReadRepositoryProvider.overrideWithValue(
                  mockProfileRepo,
                ),
                followRepositoryProvider.overrideWithValue(mockFollowRepo),
                contentBlocklistRepositoryProvider.overrideWithValue(
                  _createMockContentBlocklistRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.mutualFollowsOnly,
                  ),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          // Check for hint text in TextField
          final textField = tester.widget<TextField>(find.byType(TextField));
          expect(textField.decoration?.hintText, equals('Filter by name...'));
        },
      );
    });

    group('allUsers mode', () {
      testWidgets('excludes the viewer from network search results', (
        tester,
      ) async {
        const viewerPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final viewer = UserProfile(
          pubkey: viewerPubkey,
          name: 'Viewer',
          rawData: const {'name': 'Viewer'},
          createdAt: DateTime.now(),
          eventId: 'viewer-event',
        );
        final other = UserProfile(
          pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          name: 'Other',
          rawData: const {'name': 'Other'},
          createdAt: DateTime.now(),
          eventId: 'other-event',
        );
        final mockProfileRepo = _createMockProfileRepository(
          searchResults: [viewer, other],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  excludeViewerPubkey: viewerPubkey,
                ),
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'vie');
        // Past the 300ms search debounce.
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();

        expect(find.text('Other'), findsOneWidget);
        expect(find.text('Viewer'), findsNothing);
      });

      group('signed-in account the ranking never scores', () {
        // The session owner of _TestNostrSession.
        final viewerPubkey = 'f' * 64;

        setUp(() {
          // The real loader treats the signed-in account as ineligible and
          // leaves it out of every signal snapshot.
          when(() => rankingLoader.isEligible(viewerPubkey)).thenReturn(false);
          when(() => rankingLoader.load(any())).thenAnswer(
            (invocation) async => {
              for (final key
                  in invocation.positionalArguments.single as Iterable<String>)
                if (key != viewerPubkey) key: UserRankingSignals(pubkey: key),
            },
          );
        });

        Future<void> searchFor(
          WidgetTester tester, {
          required bool includeViewer,
          String? excludeViewerPubkey,
        }) async {
          final mockProfileRepo = _createMockProfileRepository(
            searchResults: [
              UserProfile(
                pubkey: viewerPubkey,
                name: 'Viewer',
                rawData: const {'name': 'Viewer'},
                createdAt: DateTime.now(),
                eventId: 'viewer-event',
              ),
              UserProfile(
                pubkey: testPubkeyFromSeed(2),
                name: 'Other',
                rawData: const {'name': 'Other'},
                createdAt: DateTime.now(),
                eventId: 'other-event',
              ),
            ],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(mockProfileRepo),
                profileReadRepositoryProvider.overrideWithValue(
                  mockProfileRepo,
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.allUsers,
                    includeViewer: includeViewer,
                    excludeViewerPubkey: excludeViewerPubkey,
                  ),
                ),
              ),
            ),
          );

          await tester.enterText(find.byType(TextField), 'vie');
          // Past the 300ms search debounce.
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();
        }

        testWidgets('is dropped by default', (tester) async {
          await searchFor(tester, includeViewer: false);

          expect(find.text('Other'), findsOneWidget);
          expect(find.text('Viewer'), findsNothing);
        });

        testWidgets('is listed when includeViewer is set', (tester) async {
          await searchFor(tester, includeViewer: true);

          expect(find.text('Other'), findsOneWidget);
          expect(find.text('Viewer'), findsOneWidget);
        });

        testWidgets('stays dropped when excludeViewerPubkey also names it', (
          tester,
        ) async {
          await searchFor(
            tester,
            includeViewer: true,
            excludeViewerPubkey: viewerPubkey,
          );

          expect(find.text('Other'), findsOneWidget);
          expect(find.text('Viewer'), findsNothing);
        });
      });

      testWidgets(
        'warns instead of searching when the text holds a private key',
        (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final mockProfileRepo = _createMockProfileRepository();

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(mockProfileRepo),
                profileReadRepositoryProvider.overrideWithValue(
                  mockProfileRepo,
                ),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.allUsers,
                  ),
                ),
              ),
            ),
          );

          await tester.enterText(
            find.byType(TextField),
            'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
          );
          // Past the 300ms search debounce.
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          expect(find.text(l10n.searchPrivateKeyWarning), findsOneWidget);
          verifyNever(
            () => mockProfileRepo.searchUsersProgressive(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
              boostPubkeys: any(named: 'boostPubkeys'),
              cancellationToken: any(named: 'cancellationToken'),
            ),
          );
        },
      );

      testWidgets('shows hint text initially', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should display hint to type a name
        expect(find.text('Type a name to search'), findsOneWidget);
      });

      testWidgets('displays "Search by name..." hint text', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        // Check for hint text in TextField
        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.decoration?.hintText, equals('Search by name...'));
      });

      testWidgets('renders tiles during progressive loading '
          'instead of the full-screen spinner', (tester) async {
        // Stream controller kept open after the first yield — this
        // simulates the real progressive search still running (e.g.
        // NIP-50 WebSocket phase) while the REST phase has already
        // delivered results.
        final streamController =
            StreamController<ProgressiveSearchResult>.broadcast();
        addTearDown(streamController.close);

        final alice = UserProfile(
          pubkey: 'p_alice',
          name: 'Alice',
          rawData: const {'name': 'Alice'},
          createdAt: DateTime.now(),
          eventId: 'event_alice',
        );
        final mockProfileRepo = _createMockProfileRepository();
        when(
          () => mockProfileRepo.searchUsersProgressive(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        ).thenAnswer((_) => streamController.stream);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'alice');
        // Past the 300ms search debounce.
        await tester.pump(const Duration(milliseconds: 400));

        // Emit the first batch — stream stays open, so the BLoC
        // stays in `loading` with results available. The fix is that
        // the picker now renders these results instead of a spinner.
        streamController.add(
          ProgressiveSearchResult(
            profiles: [alice],
            sources: const {},
            isComplete: false,
          ),
        );
        await tester.pump();

        // The tile renders while the stream is still open (loading). Before
        // the fix, the UI showed a full-screen spinner and Alice never
        // appeared until the progressive stream completed.
        expect(find.text('Alice'), findsOneWidget);
        // Only the footer load-more spinner should be in the tree (1);
        // before the fix there was a full-screen spinner instead (also 1),
        // so we distinguish by asserting the tile is present above.
      });

      for (final hasFirstMatch in [false, true]) {
        testWidgets(
          'offers the next page when the first page has '
          '${hasFirstMatch ? 'one match' : 'no matches'}',
          (
            tester,
          ) async {
            final l10n = lookupAppLocalizations(const Locale('en'));
            final profile = UserProfile(
              pubkey: 'a' * 64,
              displayName: 'Sam Match',
              createdAt: DateTime(2026),
              eventId: 'event_match',
              rawData: const {},
            );
            final mockProfileRepo = _createMockProfileRepository();
            when(
              () => mockProfileRepo.searchUsersProgressive(
                query: any(named: 'query'),
                limit: any(named: 'limit'),
                offset: any(named: 'offset'),
                sortBy: any(named: 'sortBy'),
                hasVideos: any(named: 'hasVideos'),
                boostPubkeys: any(named: 'boostPubkeys'),
                cancellationToken: any(named: 'cancellationToken'),
              ),
            ).thenAnswer((invocation) {
              final offset = invocation.namedArguments[#offset] as int;
              return Stream.value(
                ProgressiveSearchResult(
                  profiles: offset == 0
                      ? [
                          if (hasFirstMatch)
                            UserProfile(
                              pubkey: 'b' * 64,
                              displayName: 'Sam First',
                              createdAt: DateTime(2026),
                              eventId: 'c' * 64,
                              rawData: const {},
                            ),
                        ]
                      : [profile],
                  sources: const {},
                  isComplete: true,
                  nextRestOffset: offset == 0 ? 50 : 51,
                  restHasMore: offset == 0,
                ),
              );
            });

            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  nostrSessionProvider.overrideWith(_TestNostrSession.new),
                  userRankingSignalsLoaderProvider.overrideWithValue(
                    rankingLoader,
                  ),
                  _noVanishedProfiles,
                  profileRepositoryProvider.overrideWithValue(mockProfileRepo),
                  profileReadRepositoryProvider.overrideWithValue(
                    mockProfileRepo,
                  ),
                  followRepositoryProvider.overrideWithValue(
                    _createMockFollowRepository(),
                  ),
                ],
                child: MaterialApp(
                  theme: ThemeData(platform: TargetPlatform.android),
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  home: const Scaffold(
                    body: UserPickerSheet(
                      title: 'Title',
                      filterMode: UserPickerFilterMode.allUsers,
                    ),
                  ),
                ),
              ),
            );

            await tester.enterText(find.byType(TextField), 'sam');
            await tester.pump(const Duration(milliseconds: 400));
            await tester.runAsync(pumpEventQueue);
            await tester.pumpAndSettle();
            if (hasFirstMatch) {
              expect(find.text('Sam First'), findsOneWidget);
              final list = tester.state<ScrollableState>(
                find.byType(Scrollable).last,
              );
              expect(list.position.maxScrollExtent, 0);
            }
            expect(find.text(l10n.profileShowMore), findsOneWidget);
            await tester.tap(find.text(l10n.profileShowMore));
            await tester.pumpAndSettle();

            verify(
              () => mockProfileRepo.searchUsersProgressive(
                query: 'sam',
                limit: 50,
                offset: 50,
                sortBy: any(named: 'sortBy'),
              ),
            ).called(1);
            expect(find.text('Sam Match'), findsOneWidget);
            expect(find.text(l10n.profileShowMore), findsNothing);
          },
        );
      }

      testWidgets('loads the next people page when scrolled to the end', (
        tester,
      ) async {
        UserProfile profile(int index) => UserProfile(
          pubkey: index.toRadixString(16).padLeft(64, '0'),
          displayName: 'Sam $index',
          createdAt: DateTime(2026),
          eventId: 'event_$index',
          rawData: const {},
        );
        final firstPage = [
          for (var index = 0; index < 50; index++) profile(index),
        ];
        final nextPage = profile(50);
        final mockProfileRepo = _createMockProfileRepository();
        when(
          () => mockProfileRepo.searchUsersProgressive(
            query: any(named: 'query'),
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        ).thenAnswer((invocation) {
          final offset = invocation.namedArguments[#offset] as int;
          return Stream.value(
            ProgressiveSearchResult(
              profiles: offset == 0 ? firstPage : [nextPage],
              sources: const {},
              isComplete: true,
              nextRestOffset: offset == 0 ? 50 : 51,
              restHasMore: offset == 0,
            ),
          );
        });

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        await tester.enterText(find.byType(TextField), 'sam');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();
        await tester.drag(find.byType(ListView).last, const Offset(0, -5000));
        await tester.pumpAndSettle();
        final list = tester.state<ScrollableState>(
          find.byType(Scrollable).last,
        );
        expect(list.position.extentAfter, lessThan(400));

        verify(
          () => mockProfileRepo.searchUsersProgressive(
            query: 'sam',
            limit: 50,
            offset: 50,
            sortBy: any(named: 'sortBy'),
          ),
        ).called(1);
        await tester.scrollUntilVisible(
          find.text('Sam 50'),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        expect(find.text('Sam 50'), findsOneWidget);
      });

      testWidgets(
        'boosts followed users above non-followed in search results',
        (tester) async {
          final zoe = UserProfile(
            pubkey: 'p_zoe',
            name: 'Zoe',
            rawData: const {'name': 'Zoe'},
            createdAt: DateTime.now(),
            eventId: 'event_zoe',
          );
          final liz = UserProfile(
            pubkey: 'p_liz',
            name: 'Liz Sweigart',
            rawData: const {'name': 'Liz Sweigart'},
            createdAt: DateTime.now(),
            eventId: 'event_liz',
          );
          final mockProfileRepo = _MockProfileRepository();
          // Simulate the real repository's boost behaviour: profiles whose
          // pubkey is in [boostPubkeys] are promoted to the front while
          // preserving server-relative order. Boost ordering itself is
          // unit-tested in profile_repository_test.dart; here we just need
          // a mock that reacts to [boostPubkeys] so the widget test can
          // assert that the UI reflects it.
          when(
            () => mockProfileRepo.searchUsersProgressive(
              query: any(named: 'query'),
              limit: any(named: 'limit'),
              offset: any(named: 'offset'),
              sortBy: any(named: 'sortBy'),
              hasVideos: any(named: 'hasVideos'),
              boostPubkeys: any(named: 'boostPubkeys'),
              cancellationToken: any(named: 'cancellationToken'),
            ),
          ).thenAnswer((invocation) {
            final boost =
                invocation.namedArguments[#boostPubkeys] as Set<String>? ??
                const <String>{};
            final results = [zoe, liz];
            ProgressiveSearchResult wrap(List<UserProfile> profiles) =>
                ProgressiveSearchResult(
                  profiles: profiles,
                  sources: const {},
                  isComplete: true,
                );
            if (boost.isEmpty) return Stream.value(wrap(results));
            final boosted = <UserProfile>[];
            final rest = <UserProfile>[];
            for (final p in results) {
              if (boost.contains(p.pubkey)) {
                boosted.add(p);
              } else {
                rest.add(p);
              }
            }
            return Stream.value(wrap([...boosted, ...rest]));
          });
          when(
            () =>
                mockProfileRepo.getCachedProfile(pubkey: any(named: 'pubkey')),
          ).thenAnswer((_) async => null);
          final mockFollowRepo = _createMockFollowRepository(
            followingPubkeys: ['p_liz'],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(mockProfileRepo),
                profileReadRepositoryProvider.overrideWithValue(
                  mockProfileRepo,
                ),
                followRepositoryProvider.overrideWithValue(mockFollowRepo),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.allUsers,
                  ),
                ),
              ),
            ),
          );

          await tester.enterText(find.byType(TextField), 'liz');
          await tester.pump(const Duration(milliseconds: 400));
          await tester.pumpAndSettle();

          final lizTile = find.text('Liz Sweigart');
          final zoeTile = find.text('Zoe');
          expect(lizTile, findsOneWidget);
          expect(zoeTile, findsOneWidget);

          final lizY = tester.getTopLeft(lizTile).dy;
          final zoeY = tester.getTopLeft(zoeTile).dy;
          expect(
            lizY,
            lessThan(zoeY),
            reason: 'Followed user should render above non-followed user',
          );
        },
      );

      testWidgets('disables iOS autocorrect and predictive suggestions on the '
          'search field', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(
          textField.autocorrect,
          isFalse,
          reason: 'autocorrect must be off or iOS silently rewrites queries',
        );
        expect(
          textField.enableSuggestions,
          isFalse,
          reason: 'enableSuggestions must be off for the same reason',
        );
      });

      testWidgets('preserves previous results while a new query is loading', (
        tester,
      ) async {
        final alice = UserProfile(
          pubkey: 'p_alice',
          name: 'Alice',
          rawData: const {'name': 'Alice'},
          createdAt: DateTime.now(),
          eventId: 'event_alice',
        );
        final bob = UserProfile(
          pubkey: 'p_bob',
          name: 'Bob',
          rawData: const {'name': 'Bob'},
          createdAt: DateTime.now(),
          eventId: 'event_bob',
        );
        final bobController =
            StreamController<ProgressiveSearchResult>.broadcast();
        addTearDown(bobController.close);

        final mockProfileRepo = _createMockProfileRepository();
        when(
          () => mockProfileRepo.searchUsersProgressive(
            query: 'alice',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        ).thenAnswer(
          (_) => Stream.value(
            ProgressiveSearchResult(
              profiles: [alice],
              sources: const {},
              isComplete: true,
            ),
          ),
        );
        when(
          () => mockProfileRepo.searchUsersProgressive(
            query: 'bob',
            limit: any(named: 'limit'),
            offset: any(named: 'offset'),
            sortBy: any(named: 'sortBy'),
            hasVideos: any(named: 'hasVideos'),
            boostPubkeys: any(named: 'boostPubkeys'),
            cancellationToken: any(named: 'cancellationToken'),
          ),
        ).thenAnswer((_) => bobController.stream);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        // First query — 'alice' succeeds.
        await tester.enterText(find.byType(TextField), 'alice');
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pumpAndSettle();
        expect(find.text('Alice'), findsOneWidget);

        // Second query — 'bob' starts loading (stream stays open).
        await tester.enterText(find.byType(TextField), 'bob');
        await tester.pump(const Duration(milliseconds: 400));

        // Alice is still visible — we did NOT blank the list.
        expect(find.text('Alice'), findsOneWidget);

        // When 'bob' results arrive, the list updates in place.
        bobController.add(
          ProgressiveSearchResult(
            profiles: [bob],
            sources: const {},
            isComplete: true,
          ),
        );
        // Pump twice: once to let the stream event propagate through the
        // bloc's emit.forEach, once more for the rebuilt BlocBuilder.
        await tester.pump();
        await tester.pump();
        expect(find.text('Bob'), findsOneWidget);
      });
    });

    group('autoFocus', () {
      testWidgets('text field is autofocused when autoFocus is true', (
        tester,
      ) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                  autoFocus: true,
                ),
              ),
            ),
          ),
        );

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.autofocus, isTrue);
      });

      testWidgets('text field is not autofocused by default', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );

        final textField = tester.widget<TextField>(find.byType(TextField));
        expect(textField.autofocus, isFalse);
      });
    });

    group('null profileRepository', () {
      testWidgets(
        'shows error state for allUsers mode when profileRepository is null',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                nostrSessionProvider.overrideWith(_TestNostrSession.new),
                userRankingSignalsLoaderProvider.overrideWithValue(
                  rankingLoader,
                ),
                _noVanishedProfiles,
                profileRepositoryProvider.overrideWithValue(null),
                profileReadRepositoryProvider.overrideWithValue(null),
                followRepositoryProvider.overrideWithValue(
                  _createMockFollowRepository(),
                ),
              ],
              child: const MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                home: Scaffold(
                  body: UserPickerSheet(
                    title: 'Title',
                    filterMode: UserPickerFilterMode.allUsers,
                  ),
                ),
              ),
            ),
          );

          await tester.pumpAndSettle();

          expect(
            find.text('User search is unavailable. Please try again later.'),
            findsOneWidget,
          );
          // Should not show the search field
          expect(find.byType(TextField), findsNothing);
        },
      );

      testWidgets('shows error state for mutualFollowsOnly mode '
          'when profileRepository is null', (tester) async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(null),
              profileReadRepositoryProvider.overrideWithValue(null),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text('User search is unavailable. Please try again later.'),
          findsOneWidget,
        );
        // Should not show the search field
        expect(find.byType(TextField), findsNothing);
      });
    });

    group('background failures', () {
      testWidgets('logs a follow-list load that fails outside its own '
          'try/catch', (tester) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        final profile = UserProfile(
          pubkey: 'pubkey1',
          name: 'User One',
          rawData: const {'name': 'User One'},
          createdAt: DateTime.now(),
          eventId: 'event1',
        );
        final mockFollowRepo = _createMockFollowRepository(
          followingPubkeys: [profile.pubkey],
        );
        // Thrown after the cached-profile lookup has returned, so the load's
        // own try/catch no longer covers it.
        when(
          mockFollowRepo.streamMyFollowers,
        ).thenThrow(Exception('follower lookup failed'));
        final mockProfileRepo = _createMockProfileRepository(
          cachedProfiles: [profile],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(mockProfileRepo),
              profileReadRepositoryProvider.overrideWithValue(mockProfileRepo),
              followRepositoryProvider.overrideWithValue(mockFollowRepo),
              contentBlocklistRepositoryProvider.overrideWithValue(
                _createMockContentBlocklistRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.mutualFollowsOnly,
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        final logs = logCapture.getRecentLogs().where(
          (entry) => entry.name == 'UserPickerSheet',
        );
        expect(logs, hasLength(1));
        expect(
          logs.single.message,
          equals(
            'Failed to load followed profiles: '
            'Exception: follower lookup failed',
          ),
        );
        expect(logs.single.category, equals(LogCategory.ui));
      });

      testWidgets('logs a search bloc that fails to close', (tester) async {
        final logCapture = LogCaptureService();
        await logCapture.clearAllLogs();
        addTearDown(logCapture.clearAllLogs);
        // A bloc reads Bloc.observer when it is created, so the failing
        // observer must be installed before the sheet builds its search bloc.
        final priorObserver = Bloc.observer;
        Bloc.observer = _FailingSearchCloseObserver();
        addTearDown(() => Bloc.observer = priorObserver);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              nostrSessionProvider.overrideWith(_TestNostrSession.new),
              userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
              _noVanishedProfiles,
              profileRepositoryProvider.overrideWithValue(
                _createMockProfileRepository(),
              ),
              followRepositoryProvider.overrideWithValue(
                _createMockFollowRepository(),
              ),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: UserPickerSheet(
                  title: 'Title',
                  filterMode: UserPickerFilterMode.allUsers,
                ),
              ),
            ),
          ),
        );
        // Unmounting disposes the sheet, which closes its search bloc.
        await tester.pumpWidget(const SizedBox());
        // Bloc.close() awaits subscription cancels whose completed futures
        // belong to the root zone, so it only settles once the real event
        // loop turns; the failure then reaches the test zone on the next pump.
        await tester.runAsync(pumpEventQueue);
        await tester.pump();

        final logs = logCapture.getRecentLogs().where(
          (entry) => entry.name == 'UserPickerSheet',
        );
        expect(logs, hasLength(1));
        expect(
          logs.single.message,
          equals('Failed to close user search: Exception: search close failed'),
        );
        expect(logs.single.category, equals(LogCategory.ui));
      });
    });
  });

  // #8421 adjacent: this picker feeds badge awards (kind 8, which NIP-58
  // calls "immutable and non-transferable"), people lists (kind 30000) and
  // video `p` tags (kind 34236). A wrong identity here is published
  // permanently and in public, and `allUsers` mode reaches third-party
  // NIP-50 relays that a vanish addressed elsewhere never obliged to forget.
  group('vanished accounts', () {
    const vanishedPubkey =
        'b75b9a3131f4263add94ba20beb352a1'
        '1032684f2dac07a7e1af827c6f3c1505';
    const livePubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa'
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

    UserProfile profileFor(String pubkey, String name, {String? nip05}) =>
        UserProfile(
          pubkey: pubkey,
          displayName: name,
          nip05: nip05,
          picture: 'https://example.invalid/$pubkey.png',
          rawData: const {},
          createdAt: DateTime(2026),
          eventId: 'e' * 64,
        );

    Future<void> pumpPicker(
      WidgetTester tester, {
      required List<UserProfile> profiles,
      required Set<String> vanished,
      UserPickerFilterMode filterMode = UserPickerFilterMode.mutualFollowsOnly,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nostrSessionProvider.overrideWith(_TestNostrSession.new),
            userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
            _vanishedProfiles(vanished),
            profileRepositoryProvider.overrideWithValue(
              _createMockProfileRepository(
                cachedProfiles: profiles,
                searchResults: profiles,
              ),
            ),
            followRepositoryProvider.overrideWithValue(
              _createMockFollowRepository(
                followingPubkeys: [for (final p in profiles) p.pubkey],
              ),
            ),
            contentBlocklistRepositoryProvider.overrideWithValue(
              _createMockContentBlocklistRepository(),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: UserPickerSheet(title: 'Title', filterMode: filterMode),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('names a vanished follow "Deleted account"', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpPicker(
        tester,
        profiles: [profileFor(vanishedPubkey, 'Aeontropy')],
        vanished: {vanishedPubkey},
      );

      expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
      expect(find.text('Aeontropy'), findsNothing);
    });

    testWidgets("hides a vanished account's NIP-05, which identifies it too", (
      tester,
    ) async {
      await pumpPicker(
        tester,
        profiles: [
          profileFor(
            vanishedPubkey,
            'Aeontropy',
            nip05: 'aeontropy@example.com',
          ),
        ],
        vanished: {vanishedPubkey},
      );

      expect(find.text('aeontropy@example.com'), findsNothing);
    });

    testWidgets('announces the substitute, not the name it no longer shows', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpPicker(
        tester,
        profiles: [profileFor(vanishedPubkey, 'Aeontropy')],
        vanished: {vanishedPubkey},
      );

      expect(
        find.bySemanticsLabel(
          l10n.userPickerSelectSemantics(l10n.profileDeletedAccountName),
        ),
        findsOneWidget,
      );
    });

    testWidgets('leaves a live account untouched', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await pumpPicker(
        tester,
        profiles: [profileFor(livePubkey, 'Alice')],
        vanished: const {},
      );

      expect(find.text('Alice'), findsOneWidget);
      expect(find.text(l10n.profileDeletedAccountName), findsNothing);
    });

    testWidgets('orders rows by the rendered name, not the raw one', (
      tester,
    ) async {
      // Raw, "Aardvark" sorts first; rendered, "Deleted account" sorts last.
      // The two orders disagree, so only one of them can pass.
      await pumpPicker(
        tester,
        profiles: [
          profileFor(vanishedPubkey, 'Aardvark'),
          profileFor(livePubkey, 'Aaron'),
        ],
        vanished: {vanishedPubkey},
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      final rendered = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => t.data)
          .whereType<String>()
          .where((t) => t == 'Aaron' || t == l10n.profileDeletedAccountName)
          .toList();
      expect(rendered, ['Aaron', l10n.profileDeletedAccountName]);
    });

    testWidgets(
      'renders a divine NIP-05 in the short form every other row uses',
      (tester) async {
        // The raw `nip05` field is the long form and skips the sanitizer;
        // `shortDisplayNip05` is what the rest of the app renders and runs the
        // value through `text_sanitizer` on the way. Relay search results are
        // arbitrary kind-0 JSON, so this row is a display boundary.
        await pumpPicker(
          tester,
          profiles: [
            profileFor(livePubkey, 'Alice', nip05: '_@alice.divine.video'),
          ],
          vanished: const {},
        );

        expect(find.textContaining('@alice'), findsOneWidget);
        expect(find.text('_@alice.divine.video'), findsNothing);
      },
    );
  });

  group('showUserPickerSheet', () {
    testWidgets('a short drag on the results keeps the picker and its picks', (
      tester,
    ) async {
      final profiles = [
        UserProfile(
          pubkey: 'pubkey1',
          name: 'Picked User',
          rawData: const {'name': 'Picked User'},
          createdAt: DateTime(2026),
          eventId: 'event1',
        ),
        UserProfile(
          pubkey: 'pubkey2',
          name: 'Other User',
          rawData: const {'name': 'Other User'},
          createdAt: DateTime(2026),
          eventId: 'event2',
        ),
      ];

      var pickerClosed = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            nostrSessionProvider.overrideWith(_TestNostrSession.new),
            userRankingSignalsLoaderProvider.overrideWithValue(rankingLoader),
            _noVanishedProfiles,
            profileRepositoryProvider.overrideWithValue(
              _createMockProfileRepository(cachedProfiles: profiles),
            ),
            followRepositoryProvider.overrideWithValue(
              _createMockFollowRepository(
                followingPubkeys: ['pubkey1', 'pubkey2'],
              ),
            ),
            contentBlocklistRepositoryProvider.overrideWithValue(
              _createMockContentBlocklistRepository(),
            ),
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () async {
                    await showUserPickerSheet(
                      context,
                      filterMode: UserPickerFilterMode.mutualFollowsOnly,
                      title: 'Title',
                      maxCount: 2,
                    );
                    pickerClosed = true;
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Picked User'));
      await tester.pumpAndSettle();

      // A third of the viewport: past the floor the sheet used to sit on,
      // short of the one it sits on now. Reaching the floor pops the modal,
      // and the selection pops with it.
      await tester.drag(find.byType(ListView), const Offset(0, 200));
      await tester.pumpAndSettle();

      expect(pickerClosed, isFalse);
      expect(find.byType(UserPickerSheet), findsOneWidget);
      expect(find.text('Picked User'), findsOneWidget);
    });
  });

  group(UserPickerFilterMode, () {
    test('has correct enum values', () {
      expect(UserPickerFilterMode.values.length, equals(2));
      expect(
        UserPickerFilterMode.values,
        contains(UserPickerFilterMode.mutualFollowsOnly),
      );
      expect(
        UserPickerFilterMode.values,
        contains(UserPickerFilterMode.allUsers),
      );
    });
  });
}
