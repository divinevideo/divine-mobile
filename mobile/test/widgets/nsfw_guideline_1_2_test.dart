import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/content_filters/content_filters_cubit.dart';
import 'package:openvine/blocs/video_playback_status/video_playback_status_state.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/content_filters_screen.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/auth/auth_terms_notice.dart';
import 'package:openvine/widgets/video_feed_item/content_warning_helpers.dart';
import 'package:openvine/widgets/video_feed_item/moderated_content_overlay.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _testPubkey =
    '1111111111111111111111111111111111111111111111111111111111111111';

Widget _wrap(Widget child) => MaterialApp(
  localizationsDelegates: appLocalizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: child),
);

void main() {
  tearDown(() {
    debugUsesWebOnlyNsfwControlsOverride = null;
  });

  group('Apple Guideline 1.2 UI controls and notices', () {
    testWidgets(
      'ContentFiltersView hides NSFW toggles and shows web-managed notice on '
      'Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final ageService = AgeVerificationService(
          preferences: prefs,
          currentPubkeyHex: () => _testPubkey,
        );
        final filterService = ContentFilterService(
          ageVerificationService: ageService,
        );
        final cubit = ContentFiltersCubit(
          contentFilterService: filterService,
          ageVerificationService: ageService,
        );
        addTearDown(() async {
          await cubit.close();
          filterService.dispose();
          ageService.dispose();
        });
        await cubit.load();

        await tester.pumpWidget(
          _wrap(
            BlocProvider<ContentFiltersCubit>.value(
              value: cubit,
              child: const ContentFiltersView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('NSFW content settings are managed on divine.video.'),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('content-filter-nudity')),
          findsNothing,
        );
        expect(
          find.byKey(const ValueKey('content-filter-sexual')),
          findsNothing,
        );
        expect(
          find.text(
            'Verify your age in Safety & Privacy settings to unlock adult '
            'content filters',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ModeratedContentOverlay hides Verify age button on Apple storefronts',
      (tester) async {
        debugUsesWebOnlyNsfwControlsOverride = true;

        await tester.pumpWidget(
          _wrap(
            ModeratedContentOverlay(
              status: PlaybackStatus.ageRestricted,
              allowWebOnlyAgeGate: true,
              onSkip: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text(
            'This video is age-restricted. Manage adult content settings on '
            'divine.video.',
          ),
          findsOneWidget,
        );
        expect(find.text('Verify age'), findsNothing);
        expect(find.text('Skip'), findsOneWidget);
      },
    );

    testWidgets('ContentWarningBlurOverlay visibly tags NSFW content as NSFW', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          ContentWarningBlurOverlay(
            labels: const ['nudity'],
            onReveal: () {},
            useBackdropBlur: false,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('NSFW'), findsOneWidget);
      expect(find.text('Nudity'), findsOneWidget);
    });

    testWidgets(
      'AuthTermsNotice states zero tolerance for objectionable content',
      (
        tester,
      ) async {
        await tester.pumpWidget(_wrap(const AuthTermsNotice()));
        await tester.pumpAndSettle();

        final richText = tester.widget<RichText>(find.byType(RichText));
        expect(
          richText.text.toPlainText(),
          contains(
            'Divine has no tolerance for objectionable content or abusive users.',
          ),
        );
      },
    );
  });
}
