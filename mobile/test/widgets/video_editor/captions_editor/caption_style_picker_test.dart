// ABOUTME: Tests for the caption style picker's names and tile order.
// ABOUTME: Rendering is not widget-tested: the tiles draw real Google Fonts,
// ABOUTME: which are not available in unit tests. The Saved tile's sheet
// ABOUTME: is covered by video_editor_saved_caption_styles_sheet_test.dart.

import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/caption_style_preset.dart';
import 'package:openvine/widgets/video_editor/captions_editor/caption_style_picker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  final l10n = lookupAppLocalizations(const Locale('en'));

  group('captionPresetDisplayName', () {
    test('resolves a distinct localized name for every preset', () {
      // Two tiles with the same name can't be told apart, so this holds in
      // every locale, not just English.
      for (final locale in AppLocalizations.supportedLocales) {
        final localized = lookupAppLocalizations(locale);
        final names = [
          for (final preset in CaptionStylePreset.presets)
            captionPresetDisplayName(localized, preset.id),
        ];

        expect(
          names.toSet(),
          hasLength(CaptionStylePreset.presets.length),
          reason: '$locale',
        );
        for (final name in names) {
          expect(name, isNotEmpty, reason: '$locale');
        }
      }
    });

    test('falls back to the classic name for unknown ids', () {
      expect(
        captionPresetDisplayName(l10n, 'does-not-exist'),
        equals(l10n.videoEditorCaptionsPresetClassic),
      );
    });

    test('resolves localized names in other locales', () {
      final de = lookupAppLocalizations(const Locale('de'));

      expect(
        captionPresetDisplayName(de, 'classic'),
        equals(de.videoEditorCaptionsPresetClassic),
      );
      expect(captionPresetDisplayName(de, 'classic'), equals('Klassisch'));
    });
  });

  group('presetAtGridIndex', () {
    test('reserves the first tiles for CC only, Custom and Saved', () {
      expect(presetAtGridIndex(0), isNull);
      expect(presetAtGridIndex(1), isNull);
      expect(presetAtGridIndex(2), isNull);
    });

    test('maps the grid onto the presets in order', () {
      expect(presetAtGridIndex(3), CaptionStylePreset.presets.first);
      expect(presetAtGridIndex(4), CaptionStylePreset.presets[1]);
      expect(
        presetAtGridIndex(CaptionStylePreset.presets.length + 2),
        CaptionStylePreset.presets.last,
      );
    });
  });
}
