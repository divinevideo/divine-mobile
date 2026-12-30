// ABOUTME: Checks the private week and its creative tip inside Creator Analytics.
// ABOUTME: Empty data leaves no controls or fabricated totals.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/creator_week/creator_week_cubit.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/creator_analytics/creator_week_card.dart';

class _Cubit extends MockCubit<CreatorWeekReport> implements CreatorWeekCubit {}

void main() {
  Future<void> pump(WidgetTester tester, CreatorWeekReport report) async {
    final cubit = _Cubit();
    when(() => cubit.state).thenReturn(report);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 290,
              child: BlocProvider<CreatorWeekCubit>.value(
                value: cubit,
                child: const CreatorWeekCard(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('renders', () {
    testWidgets('shows one week, a single threshold and a creative tip', (
      tester,
    ) async {
      await pump(
        tester,
        CreatorWeekReport(
          week: CreatorWeek(
            start: DateTime.utc(2026, 12, 21),
            views: 86,
            viewers: 13,
            loops: 121.8,
            reactors: 7,
            reposters: 1,
            commenters: 2,
          ),
        ),
      );
      expect(find.text('Dec 21 – Dec 27 UTC'), findsOneWidget);
      expect(find.text('Unique viewers · 13'), findsOneWidget);
      expect(
        find.text('Loops (including partial plays) · 121.8'),
        findsOneWidget,
      );
      expect(find.text('100 loops last week'), findsOneWidget);
      expect(find.textContaining('seamless loop'), findsOneWidget);
      expect(find.text('Watch latest remix'), findsNothing);
    });

    testWidgets('stays hidden without verified data', (tester) async {
      await pump(tester, const CreatorWeekReport());
      expect(find.text('Your creator highlights'), findsNothing);
    });
  });
}
