import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/onboarding_tutorial_feed.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

class _VideosRepository extends Mock implements VideosRepository {}

String _id(int value) => value.toRadixString(16).padLeft(64, '0');
VideoEvent _video(int value) => VideoEvent(
  id: _id(value),
  pubkey: _id(2000),
  createdAt: 1,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
  videoUrl: 'https://example.com/$value.mp4',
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
}
