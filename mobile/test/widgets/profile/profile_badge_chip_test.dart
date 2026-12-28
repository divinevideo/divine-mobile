// ABOUTME: Verifies the badge fallback for static and floating profile chips.
// ABOUTME: Exercises both absent artwork and the cached image error builder.

import 'package:badge_repository/badge_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/widgets/profile/profile_badge_chip.dart';
import 'package:openvine/widgets/vine_cached_image.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(ProfileBadgeChip, () {
    for (final imageUrl in [null, '', 'invalid-image-url']) {
      testWidgets('shows a medal for artwork value "$imageUrl"', (
        tester,
      ) async {
        final issuer = 'a' * 64;
        final badge = ProfileBadgeViewData(
          badge: Nip58ProfileBadgeRef(
            definitionCoordinate: '30009:$issuer:weekly',
            awardEventId: 'b' * 64,
          ),
          indexed: IndexedProfileBadge(
            issuerPubkey: issuer,
            name: 'Weekly creator',
            imageUrl: imageUrl,
          ),
        );
        await tester.pumpWidget(
          testMaterialApp(
            theme: VineTheme.lightTheme,
            home: Scaffold(
              body: ProfileBadgeChip(badge: badge, compact: imageUrl != null),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Weekly creator'), findsOneWidget);
        expect(find.text('B'), findsNothing);
        expect(
          find.byType(VineCachedImage),
          imageUrl == null || imageUrl.isEmpty ? findsNothing : findsOneWidget,
        );
        final medal = find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.medal,
        );
        expect(medal, findsOneWidget);
        expect(tester.getSize(medal), const Size.square(20));
        expect(
          tester.widget<DivineIcon>(medal).color,
          VineTheme.lightColors.accentBrand,
        );
      });
    }
  });
}
