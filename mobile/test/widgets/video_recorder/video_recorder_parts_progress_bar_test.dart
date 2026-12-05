import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_recorder/video_recorder_progress_bar.dart';

void main() {
  group(VideoRecorderPartsProgressBar, () {
    Future<List<double>> pumpFills(
      WidgetTester tester,
      Duration recorded,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: VideoRecorderPartsProgressBar(
              recorded: recorded,
              limit: VideoEditorConstants.seriesMaxDuration,
              partLength: VideoEditorConstants.maxDuration,
              label: '00:09',
            ),
          ),
        ),
      );
      return [
        for (final bar in tester.widgetList<FractionallySizedBox>(
          find.byType(FractionallySizedBox),
        ))
          bar.widthFactor!,
      ];
    }

    testWidgets('shows one bar per part of the minute', (tester) async {
      final fills = await pumpFills(tester, Duration.zero);

      expect(fills, hasLength(10));
      expect(fills, everyElement(0.0));
    });

    testWidgets('fills the parts that are filmed', (tester) async {
      final fills = await pumpFills(tester, const Duration(seconds: 9));

      expect(fills.first, equals(1.0));
      expect(fills[1], closeTo(2700 / 6300, 0.001));
      expect(fills.skip(2), everyElement(0.0));
    });

    testWidgets('fills the short last part when the minute is full', (
      tester,
    ) async {
      final fills = await pumpFills(
        tester,
        VideoEditorConstants.seriesMaxDuration,
      );

      expect(fills, everyElement(1.0));
    });

    testWidgets('shows the label', (tester) async {
      await pumpFills(tester, const Duration(seconds: 9));

      expect(find.text('00:09'), findsOneWidget);
    });
  });
}
