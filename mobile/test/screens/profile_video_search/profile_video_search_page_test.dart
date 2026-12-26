// ABOUTME: Tests for the search over one profile's videos: what it shows
// ABOUTME: before, during and after a search, and opening a result.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/view_traffic_source.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/feed/pooled_fullscreen_video_feed_screen.dart';
import 'package:openvine/screens/profile_video_search/profile_video_search_page.dart';
import 'package:openvine/screens/search_results/widgets/videos_section.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideosRepository extends Mock implements VideosRepository {}

VideoEvent _video(String id, {String? title, String content = ''}) =>
    VideoEvent(
      id: id * 64,
      pubkey: syntheticTestPubkey,
      createdAt: 1484265004,
      timestamp: DateTime.fromMillisecondsSinceEpoch(1484265004 * 1000),
      content: content,
      title: title,
    );

final VideoEvent _chairs = _video('a', title: 'Leather Chairs');
final VideoEvent _pranks = _video('b', title: 'Disney pranks');

void main() {
  group(ProfileVideoSearchPage, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockVideosRepository repository;
    late StreamController<List<VideoEvent>> catalog;

    setUpAll(() => registerFallbackValue(<VideoEvent>[]));

    setUp(() {
      repository = _MockVideosRepository();
      when(() => repository.loadAuthorCatalog(any())).thenAnswer((_) {
        catalog = StreamController();
        return catalog.stream;
      });
      when(
        () => repository.applyContentPreferences(
          any(),
          includeFeedShape: false,
          includeReplyOnly: true,
        ),
      ).thenAnswer(
        (invocation) =>
            invocation.positionalArguments.single as List<VideoEvent>,
      );
    });

    Widget page({String? viewer, String? name}) => testMaterialApp(
      home: const ProfileVideoSearchPage(pubkey: syntheticTestPubkey),
      nostrSession: viewer == null
          ? null
          : NostrSessionReadiness.identityKnown(pubkey: viewer),
      additionalOverrides: [
        videosRepositoryProvider.overrideWithValue(repository),
        userProfileReactiveProvider(syntheticTestPubkey).overrideWith(
          (ref) => Stream.value(
            name == null
                ? null
                : UserProfile(
                    pubkey: syntheticTestPubkey,
                    displayName: name,
                    rawData: const {},
                    createdAt: DateTime(2017),
                    eventId: 'e' * 64,
                  ),
          ),
        ),
      ],
    );

    Future<void> search(WidgetTester tester, String query) async {
      await tester.enterText(find.byType(TextField), query);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump();
    }

    group('renders', () {
      testWidgets('whose videos are searched before anything is typed', (
        tester,
      ) async {
        await tester.pumpWidget(page(name: 'Alice'));
        await tester.pump();

        expect(
          find.text(l10n.profileVideoSearchTitle('Alice')),
          findsOneWidget,
        );
        expect(find.text(l10n.profileVideoSearchSubtitle), findsOneWidget);
      });

      testWidgets("the viewer's own wording on their own profile", (
        tester,
      ) async {
        await tester.pumpWidget(
          page(viewer: syntheticTestPubkey, name: 'Alice'),
        );
        await tester.pump();

        expect(find.text(l10n.profileVideoSearchOwnTitle), findsOneWidget);
      });

      testWidgets('matches with their titles while videos still load', (
        tester,
      ) async {
        await tester.pumpWidget(page());
        await search(tester, 'disney');
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);

        catalog.add([_chairs, _pranks]);
        await tester.pump();
        await tester.pump();

        expect(find.byType(SearchVideoTile), findsOneWidget);
        expect(find.text('Disney pranks'), findsOneWidget);
        expect(find.byType(DivineLinearProgressIndicator), findsOneWidget);

        await catalog.close();
        await tester.pump();
        await tester.pump();

        expect(find.byType(DivineLinearProgressIndicator), findsNothing);
      });

      testWidgets('the description of a match without a title', (
        tester,
      ) async {
        await tester.pumpWidget(page());
        catalog.add([_video('c', content: 'Only a description')]);
        await search(tester, 'description');

        expect(find.text('Only a description'), findsOneWidget);
      });

      testWidgets('the description of a match with a whitespace-only title', (
        tester,
      ) async {
        await tester.pumpWidget(page());
        catalog.add([
          _video('c', title: '   ', content: 'Fallback description'),
        ]);
        await search(tester, 'fallback');

        expect(find.text('Fallback description'), findsOneWidget);
      });

      testWidgets('no results only once every video was searched', (
        tester,
      ) async {
        await tester.pumpWidget(page());
        catalog.add([_chairs]);
        await search(tester, 'disney');
        expect(find.text(l10n.searchNoResultsFound('disney')), findsNothing);

        await catalog.close();
        await tester.pump();
        await tester.pump();

        expect(find.text(l10n.searchNoResultsFound('disney')), findsOneWidget);
      });

      testWidgets('a retry below the matches when the rest did not load', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(page());
        catalog.add([_pranks]);
        await search(tester, 'disney');
        catalog.addError(Exception('offline'));
        await tester.pump();
        await tester.pump();

        expect(find.byType(SearchVideoTile), findsOneWidget);
        await tester.tap(find.text(l10n.searchTryAgain));
        await tester.pump();

        verify(
          () => repository.loadAuthorCatalog(syntheticTestPubkey),
        ).called(2);
      });

      testWidgets('a warning instead of searching for a private key', (
        tester,
      ) async {
        await tester.pumpWidget(page());
        catalog.add([_pranks]);
        await search(
          tester,
          'nsec1vl029mgpspedva04g90vltkh6fvh240zqtv9k0t9af8935ke9laqsnlfe5',
        );

        expect(find.text(l10n.searchPrivateKeyWarning), findsOneWidget);
        expect(find.byType(SearchVideoTile), findsNothing);
      });
    });

    group('interactions', () {
      testWidgets('typing needs no tap into the field', (tester) async {
        await tester.pumpWidget(page());
        await tester.pump();

        expect(
          tester.widget<TextField>(find.byType(TextField)).focusNode?.hasFocus,
          isTrue,
        );
      });

      testWidgets('a result opens among the matches, and the matches are '
          'checked again on the way back', (tester) async {
        final router = MockGoRouter();
        final closed = Completer<void>();
        when(
          () => router.push<void>(any(), extra: any(named: 'extra')),
        ).thenAnswer((_) => closed.future);
        final second = _video('c', title: 'Disney songs');
        await tester.pumpWidget(
          MockGoRouterProvider(goRouter: router, child: page()),
        );
        catalog.add([_chairs, _pranks, second]);
        await search(tester, 'disney');

        await tester.tap(
          find.bySemanticsIdentifier(SemanticIds.searchVideoTileAt(1)),
        );
        await tester.pump();

        final args =
            verify(
                  () => router.push<void>(
                    any(),
                    extra: captureAny(named: 'extra'),
                  ),
                ).captured.single
                as PooledFullscreenVideoFeedArgs;
        expect(args.initialVideoId, equals(second.id));
        expect(args.initialIndex, equals(1));
        expect(args.trafficSource, ViewTrafficSource.search);
        final played = <List<VideoEvent>>[];
        final playing = args.feedRepository
            .watchView(args.source)
            .listen(played.add);
        addTearDown(() => unawaited(playing.cancel()));
        await tester.pump();
        expect(played.single, equals([_pranks, second]));

        // The viewer deleted the video in the player.
        when(
          () => repository.applyContentPreferences(
            any(),
            includeFeedShape: false,
            includeReplyOnly: true,
          ),
        ).thenReturn([_pranks]);
        closed.complete();
        await tester.pump();
        await tester.pump();

        expect(played.last, equals([_pranks]));
        expect(find.byType(SearchVideoTile), findsOneWidget);
      });
    });
  });
}
