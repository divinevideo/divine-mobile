// ABOUTME: Widget tests for SearchableFollowList.
// ABOUTME: Covers the search, filtered rows, progress bar and no-match copy.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/follow_list_search/follow_list_search_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/profile/searchable_follow_list.dart';
import 'package:profile_repository/profile_repository.dart';

import '../../helpers/test_pubkeys.dart';

class _MockProfileRepository extends Mock implements ProfileRepository {}

class _MockFollowRepository extends Mock implements FollowRepository {}

// Full 64-character hex pubkeys — never truncate in app code, logs, or
// stored state. Full IDs only.
const String _alicePubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _bobPubkey =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

const List<String> _allPubkeys = [_alicePubkey, _bobPubkey];

/// Long enough to clear the 300 ms search debounce.
const _pastDebounce = Duration(milliseconds: 400);

UserProfile _profile({required String pubkey, required String displayName}) {
  return UserProfile(
    pubkey: pubkey,
    displayName: displayName,
    rawData: const {},
    createdAt: DateTime.utc(2026),
    eventId: 'event_for_$pubkey',
  );
}

void main() {
  setUpAll(() {
    registerFallbackValue(FollowListKind.followers);
  });

  group(SearchableFollowList, () {
    late _MockProfileRepository profileRepository;
    late _MockFollowRepository followRepository;

    setUp(() {
      profileRepository = _MockProfileRepository();
      followRepository = _MockFollowRepository();
      when(
        () => followRepository.searchFollowList(
          pubkey: any(named: 'pubkey'),
          query: any(named: 'query'),
          kind: any(named: 'kind'),
        ),
      ).thenAnswer((_) async => null);
      when(
        () => profileRepository.getCachedProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) async => const <UserProfile>[]);
      when(
        () => profileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer(
        (_) async => {
          _alicePubkey: _profile(pubkey: _alicePubkey, displayName: 'Alice'),
          _bobPubkey: _profile(pubkey: _bobPubkey, displayName: 'Bob'),
        },
      );
    });

    Widget buildTestWidget({
      List<String> pubkeys = _allPubkeys,
      bool isRefreshing = false,
    }) {
      return MaterialApp(
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider(
            create: (_) => FollowListSearchBloc(
              followRepository: followRepository,
              subjectPubkey: _alicePubkey,
              listKind: FollowListKind.followers,
              profileRepository: profileRepository,
            ),
            child: SearchableFollowList(
              pubkeys: pubkeys,
              isRefreshing: isRefreshing,
              onRefresh: () async {},
              itemBuilder: (context, pubkey, index) => Text(pubkey),
            ),
          ),
        ),
      );
    }

    testWidgets('renders the search hint and every row', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.exploreSearchHint), findsOneWidget);
      expect(find.text(_alicePubkey), findsOneWidget);
      expect(find.text(_bobPubkey), findsOneWidget);
    });

    testWidgets('typing narrows the list to the matching row', (tester) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), 'ali');
      await tester.pump(_pastDebounce);
      await tester.pump();

      expect(find.text(_alicePubkey), findsOneWidget);
      expect(find.text(_bobPubkey), findsNothing);
    });

    testWidgets(
      'warns and keeps every row when the text holds a private key',
      (tester) async {
        await tester.pumpWidget(buildTestWidget());

        await tester.enterText(
          find.byType(TextField),
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
        );
        await tester.pump(_pastDebounce);
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.searchPrivateKeyWarning), findsOneWidget);
        expect(find.text(_alicePubkey), findsOneWidget);
        expect(find.text(_bobPubkey), findsOneWidget);
        verifyNever(
          () => followRepository.searchFollowList(
            pubkey: any(named: 'pubkey'),
            query: any(named: 'query'),
            kind: any(named: 'kind'),
          ),
        );
      },
    );

    testWidgets('shows the no-results copy when nothing matches', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(_pastDebounce);
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.searchNoResultsFound('zzz')), findsOneWidget);
      expect(find.text(_alicePubkey), findsNothing);
    });

    testWidgets('announces the no-results copy to screen readers', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(_pastDebounce);
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        tester.takeAnnouncements().map((announcement) => announcement.message),
        equals([l10n.searchNoResultsFound('zzz')]),
      );
    });

    testWidgets('keeps pull-to-refresh reachable when nothing matches', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget());

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pump(_pastDebounce);
      await tester.pump();

      expect(find.byType(RefreshIndicator), findsOneWidget);
      // The empty state must itself be scrollable, or the gesture never
      // reaches the indicator. Fling the copy rather than the TextField's own
      // scrollable.
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.fling(
        find.text(l10n.searchNoResultsFound('zzz')),
        const Offset(0, 300),
        1000,
      );
      await tester.pump();

      expect(find.byType(RefreshProgressIndicator), findsOneWidget);
    });

    testWidgets('resolves names for rows added while a query is active', (
      tester,
    ) async {
      await tester.pumpWidget(buildTestWidget(pubkeys: const [_alicePubkey]));

      await tester.enterText(find.byType(TextField), 'bob');
      await tester.pump(_pastDebounce);
      await tester.pump();

      expect(find.text(_alicePubkey), findsNothing);

      // A refresh lands Bob in the list. His name was never resolved with the
      // original query, so without a re-dispatch he could only match his
      // generated fallback name.
      await tester.pumpWidget(buildTestWidget());
      await tester.pump(_pastDebounce);
      await tester.pump();

      expect(find.text(_bobPubkey), findsOneWidget);
      expect(find.text(_alicePubkey), findsNothing);
    });

    testWidgets(
      'shows a progress bar over the list until the API answers, then the '
      'no-results copy',
      (tester) async {
        final api = Completer<List<String>?>();
        when(
          () => followRepository.searchFollowList(
            pubkey: any(named: 'pubkey'),
            query: any(named: 'query'),
            kind: any(named: 'kind'),
          ),
        ).thenAnswer((_) => api.future);
        // Names from the network never arrive: an API answer must be enough.
        when(
          () => profileRepository.fetchBatchProfiles(
            pubkeys: any(named: 'pubkeys'),
          ),
        ).thenAnswer((_) => Completer<Map<String, UserProfile>>().future);
        await tester.pumpWidget(buildTestWidget());

        await tester.enterText(find.byType(TextField), 'zzz');
        await tester.pump(_pastDebounce);
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);
        // The rows stay until the answer is in.
        expect(find.text(_alicePubkey), findsOneWidget);
        expect(find.text(l10n.searchNoResultsFound('zzz')), findsNothing);
        expect(tester.takeAnnouncements(), isEmpty);

        api.complete(const []);
        await tester.pump();

        expect(find.byType(DivineLinearProgressIndicator), findsNothing);
        expect(find.text(_alicePubkey), findsNothing);
        expect(find.text(l10n.searchNoResultsFound('zzz')), findsOneWidget);
        expect(
          tester.takeAnnouncements().map(
            (announcement) => announcement.message,
          ),
          equals([l10n.searchNoResultsFound('zzz')]),
        );
      },
    );

    group('progress bar', () {
      testWidgets('shows one while the list refreshes', (tester) async {
        await tester.pumpWidget(buildTestWidget(isRefreshing: true));

        expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);
      });

      testWidgets('shows none when nothing is loading', (tester) async {
        await tester.pumpWidget(buildTestWidget());

        expect(find.byType(DivineLinearProgressIndicator), findsNothing);
      });

      testWidgets('shows only one while a search runs during a refresh', (
        tester,
      ) async {
        when(
          () => followRepository.searchFollowList(
            pubkey: any(named: 'pubkey'),
            query: any(named: 'query'),
            kind: any(named: 'kind'),
          ),
        ).thenAnswer((_) => Completer<List<String>?>().future);
        await tester.pumpWidget(buildTestWidget(isRefreshing: true));

        await tester.enterText(find.byType(TextField), 'zzz');
        await tester.pump(_pastDebounce);
        await tester.pump();

        expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);
        expect(
          tester
              .widget<DivineLinearProgressIndicator>(
                find.byType(DivineLinearProgressIndicator),
              )
              .semanticsLabel,
          lookupAppLocalizations(const Locale('en')).searchPeopleLoadingLabel,
        );
      });
    });

    testWidgets('keeps the state of a row that moves up in the results', (
      tester,
    ) async {
      final initStates = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: VineTheme.theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider(
              create: (_) => FollowListSearchBloc(
                followRepository: followRepository,
                subjectPubkey: _alicePubkey,
                listKind: FollowListKind.followers,
                profileRepository: profileRepository,
              ),
              child: SearchableFollowList(
                pubkeys: _allPubkeys,
                onRefresh: () async {},
                itemBuilder: (context, pubkey, index) => _InitStateRecorder(
                  pubkey: pubkey,
                  initStates: initStates,
                ),
              ),
            ),
          ),
        ),
      );
      expect(initStates, _allPubkeys);

      await tester.enterText(find.byType(TextField), 'bob');
      await tester.pump(_pastDebounce);
      await tester.pump();

      // Bob moved from the second row to the first. Without the key his row
      // would be built afresh there, and lose what it had loaded.
      expect(find.text(_bobPubkey), findsOneWidget);
      expect(find.text(_alicePubkey), findsNothing);
      expect(initStates, _allPubkeys);
    });

    testWidgets('keeps a shown row in place when a later match arrives', (
      tester,
    ) async {
      final listFirst = testPubkeyFromSeed(1);
      final listSecond = testPubkeyFromSeed(2);
      when(
        () => profileRepository.getCachedProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer(
        (_) async => [_profile(pubkey: listSecond, displayName: 'Quinzel B')],
      );
      final network = Completer<Map<String, UserProfile>>();
      when(
        () => profileRepository.fetchBatchProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer((_) => network.future);
      await tester.pumpWidget(
        buildTestWidget(pubkeys: [listFirst, listSecond]),
      );

      await tester.enterText(find.byType(TextField), 'quinzel');
      await tester.pump(_pastDebounce);
      await tester.pump();
      expect(find.text(listFirst), findsNothing);
      final shownAt = tester.getTopLeft(find.text(listSecond));

      network.complete({
        listFirst: _profile(pubkey: listFirst, displayName: 'Quinzel A'),
      });
      await tester.pump();

      expect(find.text(listFirst), findsOneWidget);
      expect(tester.getTopLeft(find.text(listSecond)), shownAt);
      expect(
        tester.getTopLeft(find.text(listFirst)).dy,
        greaterThan(shownAt.dy),
      );
    });
  });
}

/// Records each pubkey whose row state is created.
class _InitStateRecorder extends StatefulWidget {
  const _InitStateRecorder({required this.pubkey, required this.initStates});

  final String pubkey;
  final List<String> initStates;

  @override
  State<_InitStateRecorder> createState() => _InitStateRecorderState();
}

class _InitStateRecorderState extends State<_InitStateRecorder> {
  @override
  void initState() {
    super.initState();
    widget.initStates.add(widget.pubkey);
  }

  @override
  Widget build(BuildContext context) => Text(widget.pubkey);
}
