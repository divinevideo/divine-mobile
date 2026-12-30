import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/widgets/filtered_feed_notice.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/go_router.dart';

void main() {
  group(FilteredFeedNotice, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late MockGoRouter router;

    setUp(() {
      router = MockGoRouter();
      when(() => router.push<void>(any())).thenAnswer((_) async {});
    });

    Widget host(Set<FeedHiddenReason> reasons, {VoidCallback? onRetry}) =>
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MockGoRouterProvider(
            goRouter: router,
            child: Scaffold(
              body: FilteredFeedNotice(reasons: reasons, onRetry: onRetry),
            ),
          ),
        );

    group('interactions', () {
      final settings = <FeedHiddenReason, (String, SettingsSearchItem)>{
        FeedHiddenReason.camera: (
          l10n.feedHiddenCamera,
          SettingsSearchItem.safetySettingsShowVerifiedOnly,
        ),
        FeedHiddenReason.hosting: (
          l10n.feedHiddenHost,
          SettingsSearchItem.safetySettingsShowDivineHostedOnly,
        ),
        FeedHiddenReason.content: (
          l10n.feedHiddenLabels,
          SettingsSearchItem.contentPreferencesContentFilters,
        ),
        FeedHiddenReason.shape: (
          l10n.feedHiddenShape,
          SettingsSearchItem.generalSettingsVideoShapeSquareOnly,
        ),
        FeedHiddenReason.blocked: (
          l10n.feedHiddenBlocked,
          SettingsSearchItem.safetySettingsBlockedUsers,
        ),
      };
      for (final MapEntry(key: reason, value: (message, setting))
          in settings.entries) {
        testWidgets('${reason.name} opens ${setting.name}, then retries', (
          tester,
        ) async {
          var retries = 0;
          await tester.pumpWidget(host({reason}, onRetry: () => retries++));
          expect(find.text(message), findsOneWidget);

          await tester.tap(find.text(l10n.feedReviewSettings));
          await tester.pumpAndSettle();

          verify(() => router.push<void>(setting.location)).called(1);
          expect(retries, 1);
        });
      }

      testWidgets('offers no setting for videos that none can bring back', (
        tester,
      ) async {
        await tester.pumpWidget(host({FeedHiddenReason.unavailable}));

        expect(find.text(l10n.feedHiddenUnavailable), findsOneWidget);
        expect(find.text(l10n.feedReviewSettings), findsNothing);
      });
    });

    group('accessibility', () {
      testWidgets('each settings button says which setting it opens', (
        tester,
      ) async {
        await tester.pumpWidget(
          host({FeedHiddenReason.camera, FeedHiddenReason.blocked}),
        );

        for (final (index, setting) in [
          SettingsSearchItem.safetySettingsShowVerifiedOnly,
          SettingsSearchItem.safetySettingsBlockedUsers,
        ].indexed) {
          expect(
            tester.getSemantics(find.byType(DivineButton).at(index)),
            isSemantics(
              label: l10n.feedReviewSettings,
              hint: setting.title(l10n),
              isButton: true,
              hasTapAction: true,
            ),
          );
        }
      });
    });
  });
}
