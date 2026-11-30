// ABOUTME: Tests for the info sheet's In lists section: when it hides, the
// ABOUTME: lists it shows with their curators, and opening one.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/curated_list_by_author_screen.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_lists_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_lists_cubit.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

class _MockVideoListsCubit extends MockCubit<VideoListsState>
    implements VideoListsCubit {}

final String _curator = testPubkeyFromSeed(1);
final String _otherCurator = testPubkeyFromSeed(2);

CuratedList _list({
  String id = 'faves',
  String name = 'Faves',
  String? pubkey,
}) => CuratedList(
  id: id,
  name: name,
  pubkey: pubkey ?? _curator,
  videoEventIds: const ['34236:aaaa:clip'],
  createdAt: DateTime.utc(2026, 11),
  updatedAt: DateTime.utc(2026, 11),
);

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

    Widget buildSubject({VideoListsCubit? lists}) => testMaterialApp(
      additionalOverrides: [
        fetchUserProfileProvider(
          _curator,
        ).overrideWith((ref) async => _profile(_curator, 'Curator')),
      ],
      home: Scaffold(
        body: lists == null
            ? const MetadataListsSection()
            : BlocProvider<VideoListsCubit>.value(
                value: lists,
                child: const MetadataListsSection(),
              ),
      ),
    );

    group('renders', () {
      testWidgets('nothing while no list is known to hold the video', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(const VideoListsState());

        await tester.pumpWidget(buildSubject(lists: cubit));

        expect(find.text(l10n.metadataInListsLabel), findsNothing);
      });

      testWidgets('nothing without a lists cubit', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.metadataInListsLabel), findsNothing);
      });

      testWidgets('a row for each list, with who curates it', (tester) async {
        when(() => cubit.state).thenReturn(
          VideoListsState(
            lists: [
              _list(),
              _list(id: 'later', name: 'Watch later', pubkey: _otherCurator),
            ],
          ),
        );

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
    });

    group('navigation', () {
      testWidgets('closes the sheet, then opens the tapped list', (
        tester,
      ) async {
        when(
          () => cubit.state,
        ).thenReturn(VideoListsState(lists: [_list()]));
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
                          child: const MetadataListsSection(),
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
                  'Opened ${state.pathParameters['pubkey']}/'
                  '${state.pathParameters['listId']}',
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

        await tester.tap(find.text('Faves'));
        await tester.pumpAndSettle();

        expect(find.text('Opened $_curator/faves'), findsOneWidget);
        expect(find.byType(MetadataListsSection), findsNothing);
      });
    });
  });
}
