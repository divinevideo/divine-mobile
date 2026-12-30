import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mentions/mention_suggestion.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/follow_relationship_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/avatar_svg_repository.dart';
import 'package:openvine/repositories/new_profile_videos_repository.dart';
import 'package:openvine/screens/search_results/widgets/search_user_tile.dart';
import 'package:openvine/widgets/avatar_unwatched_videos.dart';
import 'package:openvine/widgets/mentions/mention_overlay.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/user_profile_tile.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _Repository extends Mock implements NewProfileVideosRepository {}

class _Svg extends Mock implements AvatarSvgRepository {}

class _Blocks extends Mock implements ContentBlocklistRepository {}

void main() {
  final author = testPubkeyFromSeed(1);
  late _Repository repository;
  late _Blocks blocks;
  late StreamController<List<VideoEvent>> updates;
  late int taps;

  setUp(() {
    final detector = VisibilityDetectorController.instance;
    final interval = detector.updateInterval;
    detector.updateInterval = Duration.zero;
    addTearDown(() => detector.updateInterval = interval);
    taps = 0;
    repository = _Repository();
    blocks = _Blocks();
    updates = StreamController.broadcast();
    addTearDown(updates.close);
    when(() => repository.accepts(author)).thenReturn(true);
    when(() => repository.watch(author)).thenAnswer((_) => updates.stream);
    when(() => blocks.canUnblock(author)).thenReturn(false);
  });

  Widget app({
    AvatarSvgRepository? svg,
    bool reduce = false,
    double size = 44,
    bool vanished = false,
    VideoEvent? playing,
  }) {
    return ProviderScope(
      overrides: [
        contentBlocklistRepositoryProvider.overrideWithValue(blocks),
        profileVanishedProvider(author).overrideWith((_) => vanished),
      ],
      child: RepositoryProvider<NewProfileVideosRepository>.value(
        value: repository,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          home: MediaQuery(
            data: MediaQueryData(disableAnimations: reduce),
            child: Center(
              child: UserAvatar(
                pubkey: author,
                avatarSvgRepository: svg,
                imageUrl: svg == null ? null : 'https://example.com/avatar.svg',
                playingVideo: playing == null
                    ? null
                    : (id: playing.id, key: playing.feedDedupKey),
                size: size,
                name: 'Author',
                onTap: () => taps++,
              ),
            ),
          ),
        ),
      ),
    );
  }

  final video = VideoEvent(
    id: 'new',
    pubkey: author,
    createdAt: 123,
    timestamp: DateTime(2026),
    content: '',
  );

  group('interactions', () {
    testWidgets('keeps the original target and clears after playback', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      final rect = tester.getRect(find.byType(UserAvatar));
      expect(find.byType(AvatarVideoRing), findsNothing);
      updates.add([video]);
      await tester.pump();
      await tester.pump();
      expect(tester.getRect(find.byType(AvatarVideoRing)), rect);
      await tester.tapAt(rect.topLeft + const Offset(2, 2));
      expect(taps, 1);
      updates.add([]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsNothing);
      expect(tester.getRect(find.byType(UserAvatar)), rect);
    });
  });
  group('renders', () {
    testWidgets('visibility and ring changes keep the avatar mounted', (
      tester,
    ) async {
      final svg = _Svg();
      when(() => svg.load(any())).thenAnswer((_) async => null);
      await tester.pumpWidget(app(reduce: true, svg: svg));
      await tester.pumpAndSettle();
      updates.add([video]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsOneWidget);
      updates.add([]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsNothing);
      verify(() => svg.load('https://example.com/avatar.svg')).called(1);
    });

    testWidgets('runs for 1.8 s, rests, then starts again at 5 s', (
      tester,
    ) async {
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      updates.add([video]);
      await tester.pump();
      await tester.pump();
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pump(const Duration(milliseconds: 1850));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(milliseconds: 3100));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(milliseconds: 60));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pumpWidget(const SizedBox.shrink());
      expect(updates.hasListener, isFalse);
    });

    for (final size in [17.0, 44.0, 144.0]) {
      testWidgets('reduce motion keeps a static border at $size', (
        tester,
      ) async {
        await tester.pumpWidget(app(reduce: true, size: size));
        await tester.pumpAndSettle();
        updates.add([video]);
        await tester.pumpAndSettle();
        expect(tester.getSize(find.byType(AvatarVideoRing)), Size.square(size));
        await tester.pump(const Duration(seconds: 5));
        expect(tester.binding.transientCallbackCount, 0);
      });
    }
  });
  group('rows that name the person', () {
    final profile = UserProfile(
      pubkey: author,
      displayName: 'Lauren Test',
      rawData: const {},
      createdAt: DateTime(2026),
      eventId: 'e' * 64,
    );
    final rows = <String, Widget>{
      'search result': SearchUserTile(profile: profile, onTap: () {}),
      'people list': UserProfileTile(pubkey: author, onTap: () {}),
      'mention suggestion': MentionOverlay(
        suggestions: [
          MentionSuggestion(pubkey: author, displayName: 'Lauren Test'),
        ],
        onSelect: (_, _) {},
      ),
    };

    for (final MapEntry(key: name, value: row) in rows.entries) {
      testWidgets('$name announces unwatched videos', (tester) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocks),
              profileVanishedProvider(author).overrideWith((_) => false),
              userProfileReactiveProvider(
                author,
              ).overrideWith((_) => Stream.value(profile)),
              followRelationshipProvider(
                author,
              ).overrideWith((_) => Stream.value(FollowRelationship.none)),
            ],
            home: RepositoryProvider<NewProfileVideosRepository>.value(
              value: repository,
              child: MediaQuery(
                data: const MediaQueryData(disableAnimations: true),
                child: Scaffold(body: row),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final rowName = find.text('Lauren Test');
        expect(tester.getSemantics(rowName), isSemantics(value: ''));

        updates.add([video]);
        await tester.pumpAndSettle();

        expect(
          tester.getSemantics(rowName),
          isSemantics(
            value: lookupAppLocalizations(
              const Locale('en'),
            ).profileCardUnwatched,
            isButton: true,
          ),
        );
      });
    }
  });
  group('visibility', () {
    testWidgets('the playing post cannot light the ring before playback', (
      tester,
    ) async {
      final playing = video.copyWith(addressableDTag: 'post');
      await tester.pumpWidget(app(playing: playing, reduce: true));
      await tester.pumpAndSettle();
      updates.add([video]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsNothing);

      updates.add([playing.copyWith(id: 'edit')]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsNothing);

      updates.add([video.copyWith(id: 'another')]);
      await tester.pumpAndSettle();
      expect(find.byType(AvatarVideoRing), findsOneWidget);
    });

    testWidgets('blocked accounts never request videos', (tester) async {
      when(() => blocks.canUnblock(author)).thenReturn(true);
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      verifyNever(() => repository.watch(author));
    });

    testWidgets('deleted accounts never request videos', (tester) async {
      await tester.pumpWidget(app(vanished: true));
      await tester.pumpAndSettle();
      verifyNever(() => repository.watch(author));
    });
  });
}
