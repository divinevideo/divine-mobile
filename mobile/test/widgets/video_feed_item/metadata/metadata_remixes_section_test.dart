// ABOUTME: Tests for the info sheet's Remixes section: when it hides, the
// ABOUTME: remixes it lists, and opening one after closing the sheet.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_remixes_section.dart';
import 'package:openvine/widgets/video_feed_item/metadata/video_remixes_cubit.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../../../helpers/test_provider_overrides.dart';

class _MockVideoRemixesCubit extends MockCubit<VideoRemixesState>
    implements VideoRemixesCubit {}

class _CommunityLabels extends Fake implements CommunityContentLabelRepository {
  // Created on first use: one made in setUp belongs to another zone and
  // never completes inside testWidgets.
  late final answer = Completer<Set<String>>();

  @override
  Future<Set<String>> communityLabelsForVideo(VideoEvent video) =>
      answer.future;
}

const _creatorPubkey =
    'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
const _remixerPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _remixId =
    '2222222222222222222222222222222222222222222222222222222222222222';

VideoEvent _source({String? dTag = 'source-d'}) => VideoEvent(
  id: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
  pubkey: _creatorPubkey,
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  addressableDTag: dTag,
);

VideoEvent _remix({String id = _remixId, String authorName = 'Remixer'}) =>
    VideoEvent(
      id: id,
      pubkey: _remixerPubkey,
      createdAt: 1700000100,
      content: 'My take',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1700000100 * 1000),
      authorName: authorName,
    );

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(MetadataRemixesSection, () {
    late _MockVideoRemixesCubit cubit;

    setUp(() {
      cubit = _MockVideoRemixesCubit();
    });

    Widget buildSubject(
      VideoEvent video, {
      VideoRemixesCubit? remixes,
      CommunityContentLabelRepository? communityLabels,
    }) => testMaterialApp(
      additionalOverrides: [
        if (communityLabels != null) ...[
          isFeatureEnabledProvider(
            FeatureFlag.communityContentWarnings,
          ).overrideWithValue(true),
          communityContentLabelServiceProvider.overrideWith(
            (ref) => CommunityContentLabelService(
              repository: communityLabels,
              contentFilterService: ref.watch(contentFilterServiceProvider),
            ),
          ),
        ],
      ],
      home: Scaffold(
        body: remixes == null
            ? MetadataRemixesSection(video: video)
            : BlocProvider<VideoRemixesCubit>.value(
                value: remixes,
                child: MetadataRemixesSection(video: video),
              ),
      ),
    );

    group('renders', () {
      testWidgets('nothing for a video with no address', (tester) async {
        when(() => cubit.state).thenReturn(
          VideoRemixesState(remixes: [_remix()], isLoading: false),
        );

        await tester.pumpWidget(
          buildSubject(_source(dTag: null), remixes: cubit),
        );

        expect(_source(dTag: null).addressableId, isNull);
        expect(find.text(l10n.metadataRemixesLabel), findsNothing);
        expect(find.text('Remixer'), findsNothing);
      });

      testWidgets('nothing when no video uses a clip of it', (tester) async {
        when(
          () => cubit.state,
        ).thenReturn(const VideoRemixesState(isLoading: false));

        await tester.pumpWidget(buildSubject(_source(), remixes: cubit));

        expect(find.text(l10n.metadataRemixesLabel), findsNothing);
      });

      testWidgets('nothing while the remixes are read', (tester) async {
        when(() => cubit.state).thenReturn(const VideoRemixesState());

        await tester.pumpWidget(buildSubject(_source(), remixes: cubit));

        expect(find.text(l10n.metadataRemixesLabel), findsNothing);
      });

      testWidgets('nothing without a remixes cubit', (tester) async {
        await tester.pumpWidget(buildSubject(_source()));

        expect(find.text(l10n.metadataRemixesLabel), findsNothing);
      });

      testWidgets('a row for each remix', (tester) async {
        when(() => cubit.state).thenReturn(
          VideoRemixesState(
            remixes: [
              _remix(),
              _remix(
                id: '3333333333333333333333333333333333333333333333333333333333333333',
                authorName: 'Second remixer',
              ),
            ],
            isLoading: false,
          ),
        );

        await tester.pumpWidget(buildSubject(_source(), remixes: cubit));

        expect(find.text(l10n.metadataRemixesLabel), findsOneWidget);
        expect(find.text('Remixer'), findsOneWidget);
        expect(find.text('Second remixer'), findsOneWidget);
        expect(find.text('My take'), findsNWidgets(2));
      });
    });

    group('content warnings', () {
      testWidgets('blurs the thumbnail of a remix the viewer is warned about', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          VideoRemixesState(
            remixes: [
              _remix().copyWith(warnLabels: const ['nudity']),
              _remix(
                id: '3333333333333333333333333333333333333333333333333333333333333333',
                authorName: 'Unwarned',
              ),
            ],
            isLoading: false,
          ),
        );

        await tester.pumpWidget(buildSubject(_source(), remixes: cubit));

        final rowOf = find.ancestor(
          of: find.text('Remixer'),
          matching: find.byType(Row),
        );
        final unwarnedRow = find.ancestor(
          of: find.text('Unwarned'),
          matching: find.byType(Row),
        );
        expect(
          find.descendant(
            of: rowOf.first,
            matching: find.byType(ImageFiltered),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: unwarnedRow.first,
            matching: find.byType(ImageFiltered),
          ),
          findsNothing,
        );
      });
    });

    group('community warnings', () {
      late _CommunityLabels labels;

      setUp(() {
        labels = _CommunityLabels();
        debugImageCacheOverride = createMockMediaCacheManager();
        when(() => cubit.state).thenReturn(
          VideoRemixesState(
            remixes: [
              _remix().copyWith(
                thumbnailUrl: 'https://example.com/remix.jpg',
              ),
            ],
            isLoading: false,
          ),
        );
      });
      tearDown(() => debugImageCacheOverride = null);

      Future<void> pumpPending(WidgetTester tester) async {
        await tester.pumpWidget(
          buildSubject(_source(), remixes: cubit, communityLabels: labels),
        );
        await tester.pump();
        expect(find.text('Remixer'), findsOneWidget);
        expect(find.byType(VineCachedImage), findsNothing);
      }

      testWidgets('withholds the thumbnail when a warning arrives late', (
        tester,
      ) async {
        await pumpPending(tester);

        labels.answer.complete({'gambling'});
        await tester.pump();
        await tester.pump();

        expect(find.text('Remixer'), findsOneWidget);
        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets('shows the thumbnail once no warning is found', (
        tester,
      ) async {
        await pumpPending(tester);

        labels.answer.complete(const {});
        await tester.pump();
        await tester.pump();

        expect(find.byType(VineCachedImage), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('closes the sheet, then opens the tapped remix', (
        tester,
      ) async {
        when(() => cubit.state).thenReturn(
          VideoRemixesState(remixes: [_remix()], isLoading: false),
        );
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => Scaffold(
                        body: BlocProvider<VideoRemixesCubit>.value(
                          value: cubit,
                          child: MetadataRemixesSection(video: _source()),
                        ),
                      ),
                    ),
                  ),
                  child: const Text('open sheet'),
                ),
              ),
            ),
            GoRoute(
              path: VideoDetailScreen.path,
              builder: (_, state) =>
                  Scaffold(body: Text('Opened ${state.pathParameters['id']}')),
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

        await tester.tap(find.text('Remixer'));
        await tester.pumpAndSettle();

        expect(find.text('Opened $_remixId'), findsOneWidget);
        expect(find.byType(MetadataRemixesSection), findsNothing);
        expect(find.text('open sheet', skipOffstage: false), findsOneWidget);
      });
    });
  });
}
