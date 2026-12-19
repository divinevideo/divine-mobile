// ABOUTME: Tests for the header of Explore's Series tab: the New / Popular
// ABOUTME: switch it drives, and the create button.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/series_discovery/cubit/series_discovery_order_cubit.dart';
import 'package:openvine/features/series_discovery/view/series_discovery_header.dart';
import 'package:openvine/l10n/l10n.dart';

import '../../../helpers/test_provider_overrides.dart';

void main() {
  group(SeriesDiscoveryHeader, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late SeriesDiscoveryOrderCubit cubit;

    setUp(() {
      cubit = SeriesDiscoveryOrderCubit();
    });

    tearDown(() => cubit.close());

    Finder icon(DivineIconName name) => find.byWidgetPredicate(
      (widget) => widget is DivineIcon && widget.icon == name,
    );

    Widget buildSubject({VoidCallback? onCreate}) => testMaterialApp(
      home: Scaffold(
        body: BlocProvider.value(
          value: cubit,
          child: SeriesDiscoveryHeader(onCreate: onCreate),
        ),
      ),
    );

    group('renders', () {
      testWidgets('labels the chosen order only', (tester) async {
        await tester.pumpWidget(buildSubject());

        expect(find.text(l10n.exploreTabNew), findsOneWidget);
        expect(find.text(l10n.exploreTabPopular), findsNothing);
      });

      testWidgets('disables the create button while nothing can create', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        final button = tester.widget<DivineIconButton>(
          find.ancestor(
            of: icon(DivineIconName.plus),
            matching: find.byType(DivineIconButton),
          ),
        );
        expect(button.onPressed, isNull);
        expect(button.semanticLabel, l10n.videoSeriesNewSeries);
      });
    });

    group('interactions', () {
      testWidgets('shows the popular series when Popular is tapped', (
        tester,
      ) async {
        await tester.pumpWidget(buildSubject());

        await tester.tap(icon(DivineIconName.trendUp));
        await tester.pumpAndSettle();

        expect(cubit.state, SeriesDiscoveryOrder.popular);
        expect(find.text(l10n.exploreTabPopular), findsOneWidget);
        expect(find.text(l10n.exploreTabNew), findsNothing);
      });

      testWidgets('goes back to the newest series when the seal is tapped', (
        tester,
      ) async {
        cubit.select(SeriesDiscoveryOrder.popular);
        await tester.pumpWidget(buildSubject());

        await tester.tap(icon(DivineIconName.seal));
        await tester.pumpAndSettle();

        expect(cubit.state, SeriesDiscoveryOrder.newest);
        expect(find.text(l10n.exploreTabNew), findsOneWidget);
      });

      testWidgets('starts a new series from the create button', (
        tester,
      ) async {
        var created = 0;
        await tester.pumpWidget(buildSubject(onCreate: () => created++));

        await tester.tap(icon(DivineIconName.plus));

        expect(created, 1);
      });
    });
  });
}
