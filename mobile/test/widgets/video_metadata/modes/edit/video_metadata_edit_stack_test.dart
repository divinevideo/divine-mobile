import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/modes/edit/video_metadata_edit_stack.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group(VideoMetadataEditStack, () {
    testWidgets('body scroll dismisses the keyboard', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      final scrollView = tester.widget<SingleChildScrollView>(
        find.byType(SingleChildScrollView),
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

    testWidgets('disables caption mention autocomplete', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();

      await tester.pumpWidget(_buildSubject(preferences));
      await tester.pump();

      final form = tester.widget<VideoMetadataFormFields>(
        find.byType(VideoMetadataFormFields),
      );
      expect(form.enableCaptionMentionAutocomplete, isFalse);
    });

    testWidgets('offers no Series field for a published video', (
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
    });
  });
}

Widget _buildSubject(SharedPreferences preferences) {
  return ProviderScope(
    overrides: [sharedPreferencesProvider.overrideWithValue(preferences)],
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
