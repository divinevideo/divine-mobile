import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/widgets/mentions/mention_overlay.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_stack.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_caption_field.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:riverpod/misc.dart' show Override;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/test_pubkeys.dart';

class _MockFollowRepository extends Mock implements FollowRepository {}

class _MockProfileRepository extends Mock implements ProfileRepository {}

void main() {
  group(VideoMetadataEditStack, () {
    testWidgets('keeps the form visible above a compact phone keyboard', (
      tester,
    ) async {
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      tester.view.viewInsets = const FakeViewPadding(bottom: 336);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        tester.getSize(find.byType(CustomScrollView)).height,
        greaterThan(0),
      );

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.shareSheetAddToList).hitTestable(), findsOneWidget);
    });

    testWidgets('body scroll dismisses the keyboard', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      final scrollView = tester.widget<CustomScrollView>(
        find.byType(CustomScrollView),
      );
      expect(
        scrollView.keyboardDismissBehavior,
        ScrollViewKeyboardDismissBehavior.onDrag,
      );
    });

    testWidgets('keeps the form baseline after a subtitle republish', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      final finder = find.byType(VideoMetadataEditBottomBar);
      final opened = tester.widget<VideoMetadataEditBottomBar>(finder);
      final updated = opened.video.copyWith(id: 'c' * 64, title: 'Newer title');
      opened.onVideoUpdated!(updated);
      await tester.pump();

      final rebuilt = tester.widget<VideoMetadataEditBottomBar>(finder);
      expect(rebuilt.video, same(updated));
      expect(rebuilt.editorBaseline, same(opened.video));
    });

    testWidgets('suggests accounts while an @ is typed in the description', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final sam = testPubkeyFromSeed(41);
      final followRepository = _MockFollowRepository();
      when(() => followRepository.followingPubkeys).thenReturn([sam]);
      final profileRepository = _MockProfileRepository();
      when(
        () => profileRepository.getCachedProfiles(
          pubkeys: any(named: 'pubkeys'),
        ),
      ).thenAnswer(
        (_) async => [
          UserProfile(
            pubkey: sam,
            name: 'sam',
            rawData: const {},
            createdAt: DateTime.utc(2026),
            eventId: 'event-$sam',
          ),
        ],
      );
      when(
        () => profileRepository.searchUsersFromApi(
          query: any(named: 'query'),
          limit: any(named: 'limit'),
          sortBy: any(named: 'sortBy'),
        ),
      ).thenAnswer((_) async => const <UserProfile>[]);

      await tester.pumpWidget(
        _buildSubject(
          preferences,
          overrides: [
            followRepositoryProvider.overrideWithValue(followRepository),
            profileRepositoryProvider.overrideWithValue(profileRepository),
          ],
        ),
      );
      await tester.pump();

      await tester.enterText(
        find.descendant(
          of: find.byType(VideoMetadataCaptionField),
          matching: find.byType(TextField),
        ),
        'Exploring Dunedin with @sa',
      );
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byType(MentionOverlay),
          matching: find.text('sam'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('offers no audience or series change for a published video', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      final form = tester.widget<VideoMetadataFormFields>(
        find.byType(VideoMetadataFormFields),
      );
      expect(form.enableSeries, isFalse);
      expect(form.enableAudience, isFalse);
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.videoAudienceOnlyMe), findsNothing);
    });
  });
}

Widget _buildSubject(
  SharedPreferences preferences, {
  List<Override> overrides = const [],
}) {
  return ProviderScope(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(preferences),
      ...overrides,
    ],
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: VideoMetadataEditStack(
        video: VideoEvent(
          id: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          pubkey: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
          createdAt: 1757385263,
          content: 'Description',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
          title: 'Title',
        ),
      ),
    ),
  );
}
