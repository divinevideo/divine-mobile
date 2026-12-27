import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/home_session_taste.dart';

void main() {
  VideoEvent video(
    int index,
    String topic, {
    bool runway = false,
    String? sound,
  }) => VideoEvent(
    id: index.toRadixString(16).padLeft(64, '0'),
    pubkey: 'a' * 64,
    createdAt: 1,
    content: '',
    timestamp: DateTime.utc(2026),
    duration: 6,
    categories: [topic],
    audioEventId: sound,
    homePlacement: (cold: true, runway: runway),
  );

  group('HomeSessionTaste', () {
    test('matches sound-only posts without sending sound identifiers', () {
      final taste = HomeSessionTaste();
      final videos = List.generate(
        10,
        (i) => video(i, '', sound: i == 0 || i == 8 ? 'b' * 64 : null),
      );
      taste.record(videos.first, const Duration(seconds: 10), 2);
      expect(taste.headerFor(2), isNull);
      expect(taste.seedFor(2), videos.first.id);
      expect(taste.rank(videos, 0, 1)![5], videos[8]);
    });

    test('reorders only unseen slots, without displacing a runway item', () {
      final taste = HomeSessionTaste();
      final videos = List.generate(
        21,
        (i) => video(i, i == 12 ? 'cats' : 'music', runway: i == 5),
      );
      taste.record(video(0, 'cats'), const Duration(seconds: 9), 1);
      final ranked = taste.rank(videos, 1, 2)!;
      expect(ranked.take(6), videos.take(6));
      expect(ranked[6], videos[12]);
      expect(ranked[20], videos[20]);
      expect(ranked, unorderedEquals(videos));
      expect(taste.headerFor(2), isNull);
    });

    test(
      'only sub-second skips, likes and strong loops affect the session',
      () {
        final taste = HomeSessionTaste()
          ..record(video(1, 'cats'), const Duration(milliseconds: 999), 1)
          ..record(video(2, 'sports'), const Duration(seconds: 1), 1)
          ..record(
            video(3, 'music'),
            const Duration(seconds: 2),
            1,
            liked: true,
          );
        expect(taste.headerFor(1), '-cats,+music');
        expect(taste.seedFor(1), video(3, 'music').id);
        taste.record(video(4, 'dance'), Duration.zero, 2);
        expect(taste.headerFor(2), isNull);
        expect(taste.seedFor(2), isNull);
      },
    );
  });
}
