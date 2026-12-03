import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_parts/video_series_parts_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_part_tabs.dart';

void main() {
  group(VideoMetadataSeriesPartTabs, () {
    late VideoSeriesPartsCubit cubit;
    final l10n = lookupAppLocalizations(const Locale('en'));
    final windows = videoSeriesPartWindows(const Duration(seconds: 15));

    setUp(() {
      cubit = VideoSeriesPartsCubit(readFrame: (_, _) async => Uint8List(0));
    });

    tearDown(() => cubit.close());

    Future<void> pumpTabs(WidgetTester tester) => tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: VideoMetadataSeriesPartTabs(windows: windows),
          ),
        ),
      ),
    );

    testWidgets('shows a tab per part with its time range', (tester) async {
      await pumpTabs(tester);

      expect(windows, hasLength(3));
      for (var number = 1; number <= 3; number++) {
        expect(
          find.text(l10n.videoMetadataSeriesPartLabel('$number')),
          findsOneWidget,
        );
      }
      expect(find.text('00:06–00:12'), findsOneWidget);
      expect(find.text(l10n.videoMetadataSeriesPartsHint), findsOneWidget);
    });

    testWidgets('opens the tapped part', (tester) async {
      await pumpTabs(tester);

      await tester.tap(find.text(l10n.videoMetadataSeriesPartLabel('3')));
      await tester.pump();

      expect(cubit.state.activeIndex, equals(2));
    });

    testWidgets('tells screen readers which part is open', (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpTabs(tester);

      expect(
        tester.getSemantics(
          find.bySemanticsLabel(
            l10n.videoMetadataSeriesPartSemanticLabel('1', '3'),
          ),
        ),
        isSemantics(
          label: l10n.videoMetadataSeriesPartSemanticLabel('1', '3'),
          value: '00:00–00:06',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      semantics.dispose();
    });
  });
}
