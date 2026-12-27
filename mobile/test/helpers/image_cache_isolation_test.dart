// ABOUTME: Tests that no test looks images up in the app's real image cache.
// ABOUTME: Such a lookup left a timer pending in whichever test finished it.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_cache/media_cache.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

void main() {
  group('flutter_test_config', () {
    // Runs before the root setUp of the first test in this group, the way a
    // suite that resets the override in its tearDown leaves it behind.
    setUpAll(() => debugImageCacheOverride = null);

    testWidgets('keeps an image loading without the real cache', (
      tester,
    ) async {
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: VineCachedImage(
            imageUrl: 'https://example.com/image-cache-isolation.jpg',
            placeholder: (_, _) => const Text('loading'),
            errorWidget: (_, _, _) => const Text('failed'),
          ),
        ),
      );
      // Real time is what lets a lookup in the real cache finish.
      await tester.runAsync(pumpEventQueue);
      await tester.pumpAndSettle();

      final provider = tester.widget<Image>(find.byType(Image)).image;
      expect(
        provider,
        isA<MediaCacheImageProvider>().having(
          (image) => image.cacheManager,
          'cacheManager',
          isNot(same(openVineImageCache)),
        ),
      );
      expect(find.text('loading'), findsOneWidget);
      expect(find.text('failed'), findsNothing);
    });
  });
}
