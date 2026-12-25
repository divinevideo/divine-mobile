import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/onboarding_tutorial_feed.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

class _VideosRepository extends Mock implements VideosRepository {}

String _id(int value) => value.toRadixString(16).padLeft(64, '0');
VideoEvent _video(int value, {int? originalLoops}) => VideoEvent(
  id: _id(value),
  pubkey: _id(2000),
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
  videoUrl: 'https://example.com/$value.mp4',
  originalLoops: originalLoops,
);
HomeFeedResult _classics() => HomeFeedResult(
  videos: List.generate(5, (index) => _video(index + 1)),
);

void main() {
  group('createOnboardingTutorialFeed', () {
    late SharedPreferences preferences;
    late _VideosRepository repository;
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      repository = _VideosRepository();
      when(() => repository.applyContentPreferences(any())).thenAnswer(
        (call) => call.positionalArguments.single as List<VideoEvent>,
      );
    });

    test('uses current policy and excludes warmup views even without seen filtering', () async {
      final watched = _video(101).copyWith(addressableDTag: 'tutorial');
      final revision = watched.copyWith(id: _id(102));
      final hidden = _video(103);
      final allowed = _video(104);
      await ClassicsWarmup.enroll(preferences, _id(1000));
      final history = ClassicsWarmup(preferences, _id(1000));
      await history.recordView(watched.feedDedupKey);
      addTearDown(history.close);
      when(
        () => repository.getAuthorFeed(authorPubkey: onboardingTutorialAuthor),
      ).thenAnswer(
        (_) async => AuthorFeedResult(
          authorPubkey: _id(2000),
          videos: [revision, hidden, allowed],
        ),
      );
      when(() => repository.applyHomeFeedPreferences(any())).thenAnswer(
        (call) async => (call.positionalArguments.single as List<VideoEvent>)
            .where((video) => video.id != hidden.id)
            .toList(),
      );
      final mixer = createOnboardingTutorialFeed(
        videosRepository: () => repository,
        preferences: preferences,
        viewerPubkey: _id(1000),
      );
      final page = await mixer.decorate(_classics());
      expect(page.videos.last, allowed);
      expect(page.videos, hasLength(6));
      expect(page.videos, isNot(contains(revision)));
      expect(page.videos, isNot(contains(hidden)));
    });

    test(
      'leaves anonymous and imported accounts on their normal feed',
      () async {
        final page = _classics();
        for (final viewer in [null, _id(1000)]) {
          final mixer = createOnboardingTutorialFeed(
            videosRepository: () => repository,
            preferences: preferences,
            viewerPubkey: viewer,
          );
          expect(await mixer.decorate(page), same(page));
        }
      },
    );

    test(
      'stops adding tutorials after the 100 distinct-video warmup',
      () async {
        final viewer = _id(1000);
        await ClassicsWarmup.enroll(preferences, viewer);
        final history = ClassicsWarmup(preferences, viewer);
        for (var index = 0; index < 100; index++) {
          await history.recordView(_video(index + 1).feedDedupKey);
        }
        await history.close();
        final mixer = createOnboardingTutorialFeed(
          videosRepository: () => repository,
          preferences: preferences,
          viewerPubkey: viewer,
        );
        final page = _classics();
        expect(await mixer.decorate(page), same(page));
      },
    );
  });

  group('createOnboardingStarterFeed', () {
    late SharedPreferences preferences;
    late _VideosRepository repository;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      repository = _VideosRepository();
      when(() => repository.applyContentPreferences(any())).thenAnswer(
        (call) => call.positionalArguments.single as List<VideoEvent>,
      );
      when(() => repository.applyHomeFeedPreferences(any())).thenAnswer(
        (call) async => call.positionalArguments.single as List<VideoEvent>,
      );
    });

    test(
      'plays Divine HQ starter classics in archived loop-descending order '
      'before general classics and tutorials, excluding watched and '
      'unavailable items',
      () async {
        final viewer = _id(1000);
        await ClassicsWarmup.enroll(preferences, viewer);
        final history = ClassicsWarmup(preferences, viewer);
        addTearDown(history.close);

        final watchedStarter = _video(501).copyWith(addressableDTag: 'seen');
        final watchedRevision = watchedStarter.copyWith(
          id: _id(502),
          originalLoops: 200_000_000,
        );
        final brokenStarter = _video(503, originalLoops: 150_000_000);
        final starterA = _video(504, originalLoops: 30_000_000);
        final starterB = _video(505, originalLoops: 123_000_000);
        final starterC = _video(506, originalLoops: 80_000_000);
        final tutorial = _video(901).copyWith(pubkey: onboardingTutorialAuthor);

        await history.recordView(watchedStarter.feedDedupKey);

        when(() => repository.applyContentPreferences(any())).thenAnswer(
          (call) => [
            for (final video
                in call.positionalArguments.single as List<VideoEvent>)
              if (video.id != brokenStarter.id) video,
          ],
        );
        when(
          () => repository.getCuratedListVideos(
            pubkey: starterClassicsListPubkey,
            dTag: starterClassicsListDTag,
          ),
        ).thenAnswer(
          (_) async => [
            watchedRevision,
            brokenStarter,
            starterA,
            starterB,
            starterC,
          ],
        );
        when(
          () => repository.getAuthorFeed(
            authorPubkey: onboardingTutorialAuthor,
          ),
        ).thenAnswer(
          (_) async => AuthorFeedResult(
            authorPubkey: onboardingTutorialAuthor,
            videos: [tutorial],
          ),
        );

        final starterFeed = createOnboardingStarterFeed(
          videosRepository: () => repository,
          preferences: preferences,
          viewerPubkey: viewer,
        );

        final page = await starterFeed.decorate(
          HomeFeedResult(
            videos: [
              _video(1),
              _video(2),
              watchedStarter,
              for (var index = 3; index <= 6; index++) _video(index),
            ],
          ),
        );

        expect(page.videos, [
          starterB,
          starterC,
          starterA,
          _video(1),
          _video(2),
          _video(3),
          _video(4),
          _video(5),
          tutorial,
          _video(6),
        ]);
        expect(starterFeed.isStarterClassic(starterA), isTrue);
        expect(starterFeed.isStarterClassic(_video(1)), isFalse);
      },
    );

    test(
      'leaves non-enrolled and completed accounts on regular Classics without fetching the starter list',
      () async {
        final page = _classics();
        final completedViewer = _id(1001);
        await ClassicsWarmup.enroll(preferences, completedViewer);
        final history = ClassicsWarmup(preferences, completedViewer);
        addTearDown(history.close);
        for (var index = 0; index < 100; index++) {
          await history.recordView(_video(index).feedDedupKey);
        }
        expect(ClassicsWarmup.isEnrolled(preferences, completedViewer), isTrue);
        expect(
          ClassicsWarmup.startsInClassics(preferences, completedViewer),
          isFalse,
        );
        for (final viewer in [null, _id(1000), completedViewer]) {
          final starterFeed = createOnboardingStarterFeed(
            videosRepository: () => repository,
            preferences: preferences,
            viewerPubkey: viewer,
          );
          expect(await starterFeed.decorate(page), same(page));
        }

        verifyNever(
          () => repository.getCuratedListVideos(
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        );
      },
    );

    test(
      'keepsOnboardingVideo drops watched starter classics during warmup',
      () {
        final starter = _video(501);
        final other = _video(1);
        expect(
          keepsOnboardingVideo(
            starter,
            [starter.feedDedupKey],
            isStarterClassic: (video) => video.id == starter.id,
          ),
          isFalse,
        );
        expect(
          keepsOnboardingVideo(
            starter,
            const [],
            isStarterClassic: (video) => video.id == starter.id,
          ),
          isTrue,
        );
        expect(
          keepsOnboardingVideo(
            other,
            [other.feedDedupKey],
            isStarterClassic: (video) => video.id == starter.id,
          ),
          isTrue,
        );
      },
    );
  });
}
