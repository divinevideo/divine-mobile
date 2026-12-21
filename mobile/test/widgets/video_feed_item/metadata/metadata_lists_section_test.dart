// ABOUTME: Tests for the info sheet's In lists section: when it hides, the
// ABOUTME: three lists it shows, its more button, and where each tap leads.

import 'package:bloc_test/bloc_test.dart';
import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/screens/video_lists/video_lists_screen.dart';
import 'package:openvine/widgets/curated_list_row.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_lists_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockVideoListsCubit extends MockCubit<VideoListsState>
    implements VideoListsCubit {}

final String _curator = testPubkeyFromSeed(1);
final String _otherCurator = testPubkeyFromSeed(2);
final String _creator = testPubkeyFromSeed(3);
const _videoId =
    '4444444444444444444444444444444444444444444444444444444444444444';

VideoEvent _video() => VideoEvent(
  id: _videoId,
  pubkey: _creator,
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  addressableDTag: 'clip',
);

CuratedList _list({
  String id = 'faves',
  String name = 'Faves',
  String? pubkey,
}) => CuratedList(
  id: id,
  name: name,
  pubkey: pubkey ?? _curator,
  videoEventIds: ['34236:$_creator:clip'],
  createdAt: DateTime.utc(2026, 11),
  updatedAt: DateTime.utc(2026, 11),
);

List<CuratedList> _lists(int count) => [
  for (var i = 0; i < count; i++) _list(id: 'list-$i', name: 'List $i'),
];

UserProfile _profile(String pubkey, String name) => UserProfile(
  pubkey: pubkey,
  displayName: name,
  name: name.toLowerCase(),
  rawData: const {},
  createdAt: DateTime(2025),
  eventId: 'evt_$pubkey',
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(MetadataListsSection, () {
    late _MockVideoListsCubit cubit;

    setUp(() {
      cubit = _MockVideoListsCubit();
    });

    void answer(List<CuratedList> lists, {bool isComplete = true}) {
      when(() => cubit.state).thenReturn(
        VideoListsState(
          lists: lists,
          isComplete: isComplete,
          isLoading: false,
        ),
      );
    }

    Widget buildSubject({VideoListsCubit? lists}) => testMaterialApp(
      additionalOverrides: [
        fetchUserProfileProvider(
          _curator,
        ).overrideWith((ref) async => _profile(_curator, 'Curator')),
        curatedListThumbnailFilterProvider.overrideWith(
          (_) =>
              (_) => false,
        ),
      ],
      home: Scaffold(
        body: SingleChildScrollView(
          child: lists == null
              ? MetadataListsSection(video: _video())
              : BlocProvider<VideoListsCubit>.value(
                  value: lists,
                  child: MetadataListsSection(video: _video()),
                ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('nothing while the lists are read', (tester) async {
        when(() => cubit.state).thenReturn(const VideoListsState());

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text(l10n.metadataInListsLabel), findsNothing);
      });

      testWidgets('nothing when no list holds the video', (tester) async {
        answer(const []);

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text(l10n.metadataInListsLabel), findsNothing);
      });

      testWidgets('nothing without a lists cubit', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.metadataInListsLabel), findsNothing);
      });

      testWidgets('a row for each list, with who curates it', (tester) async {
        answer([
          _list(),
          _list(id: 'later', name: 'Watch later', pubkey: _otherCurator),
        ]);

        await tester.pumpWidget(buildSubject(lists: cubit));
        await tester.pump();

        expect(find.text(l10n.metadataInListsLabel), findsOneWidget);
        expect(find.text('Faves'), findsOneWidget);
        expect(find.text(l10n.listByAuthor('Curator')), findsOneWidget);
        expect(find.text('Watch later'), findsOneWidget);
        expect(
          find.text(
            l10n.listByAuthor(UserProfile.generatedNameFor(_otherCurator)),
          ),
          findsOneWidget,
        );
      });

      testWidgets('each row with the cover video read for it', (
        tester,
      ) async {
        final list = _list();
        final cover = _video();
        when(() => cubit.state).thenReturn(
          VideoListsState(
            lists: [list],
            covers: {curatedListCoverKey(list)!: cover},
            isLoading: false,
          ),
        );

        await tester.pumpWidget(buildSubject(lists: cubit));
        await tester.pump();

        expect(
          tester
              .widget<CuratedListRow>(find.byType(CuratedListRow))
              .coverEpisode,
          same(cover),
        );
      });

      testWidgets('no more button for three lists', (tester) async {
        answer(_lists(3));

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text('List 2'), findsOneWidget);
        expect(find.byType(DivineButton), findsNothing);
      });

      testWidgets('three lists and how many more there are', (tester) async {
        answer(_lists(5));

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text('List 0'), findsOneWidget);
        expect(find.text('List 2'), findsOneWidget);
        expect(find.text('List 3'), findsNothing);
        expect(find.text(l10n.metadataMoreLists(2)), findsOneWidget);
      });

      testWidgets('View all when there may be more lists than were read', (
        tester,
      ) async {
        answer(_lists(5), isComplete: false);

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text('List 3'), findsNothing);
        expect(find.text(l10n.metadataAllLists), findsOneWidget);
        expect(find.text(l10n.metadataMoreLists(2)), findsNothing);
      });
    });

    group('navigation', () {
      Future<void> pumpSheetOverRouter(WidgetTester tester) async {
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        body: BlocProvider<VideoListsCubit>.value(
                          value: cubit,
                          child: MetadataListsSection(video: _video()),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('open sheet'),
                ),
              ),
            ),
            GoRoute(
              path: CuratedListByAuthorScreen.path,
              builder: (_, state) => Scaffold(
                body: Text(
                  'List ${state.pathParameters['pubkey']}/'
                  '${state.pathParameters['listId']}',
                ),
              ),
            ),
            GoRoute(
              path: VideoListsScreen.path,
              builder: (_, state) => Scaffold(
                body: Text(
                  'All lists of ${state.pathParameters['eventId']} '
                  'a=${state.uri.queryParameters['a']}',
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          testProviderScope(
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );
        await tester.tap(find.text('open sheet'));
        await tester.pumpAndSettle();
      }

      testWidgets('closes the sheet, then opens the tapped list', (
        tester,
      ) async {
        answer([_list()]);
        await pumpSheetOverRouter(tester);

        await tester.tap(find.text('Faves'));
        await tester.pumpAndSettle();

        expect(find.text('List $_curator/faves'), findsOneWidget);
        expect(find.byType(MetadataListsSection), findsNothing);
      });

      testWidgets('closes the sheet, then opens every list of the video', (
        tester,
      ) async {
        answer(_lists(4));
        await pumpSheetOverRouter(tester);

        await tester.tap(find.text(l10n.metadataMoreLists(1)));
        await tester.pumpAndSettle();

        expect(
          find.text('All lists of $_videoId a=34236:$_creator:clip'),
          findsOneWidget,
        );
        expect(find.byType(MetadataListsSection), findsNothing);
      });
    });
  });
}
