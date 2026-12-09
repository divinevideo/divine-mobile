// ABOUTME: Tests for VineBottomSheetSelectionMenu component
// ABOUTME: Verifies modal behavior and selection return values

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('VineBottomSheetSelectionMenu', () {
    const testOptions = [
      VineBottomSheetSelectionOptionData(label: 'New', value: 'latest'),
      VineBottomSheetSelectionOptionData(label: 'Popular', value: 'popular'),
      VineBottomSheetSelectionOptionData(label: 'Following', value: 'home'),
    ];

    testWidgets('shows all options', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => VineBottomSheetSelectionMenu.show(
                  context: context,
                  options: testOptions,
                ),
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      expect(find.text('New'), findsOneWidget);
      expect(find.text('Popular'), findsOneWidget);
      expect(find.text('Following'), findsOneWidget);
    });

    testWidgets('shows title when provided', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => VineBottomSheetSelectionMenu.show(
                  context: context,
                  options: testOptions,
                  title: const Text('Feed Mode'),
                ),
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      expect(find.text('Feed Mode'), findsOneWidget);
    });

    testWidgets('shows checkmark for selected option', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => VineBottomSheetSelectionMenu.show(
                  context: context,
                  options: testOptions,
                  selectedValue: 'popular',
                ),
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.check,
        ),
        findsOneWidget,
      );
    });

    testWidgets('exposes each option as a button reporting selected state', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => VineBottomSheetSelectionMenu.show(
                    context: context,
                    options: testOptions,
                    selectedValue: 'popular',
                  ),
                  child: const Text('Show Menu'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show Menu'));
        await tester.pumpAndSettle();

        // The label is exactly the option label — the wrapper must not
        // concatenate the child Text on top of it.
        expect(
          tester.getSemantics(find.bySemanticsLabel('Popular')),
          isSemantics(
            label: 'Popular',
            isButton: true,
            isSelected: true,
            hasTapAction: true,
          ),
        );

        expect(
          tester.getSemantics(find.bySemanticsLabel('New')),
          isSemantics(
            label: 'New',
            isButton: true,
            isSelected: false,
            hasTapAction: true,
          ),
        );
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('shows a description below its label and reads both', (
      tester,
    ) async {
      final semanticsHandle = tester.ensureSemantics();
      try {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => VineBottomSheetSelectionMenu.show(
                    context: context,
                    options: const [
                      VineBottomSheetSelectionOptionData(
                        label: 'Loop start',
                        value: 'loop',
                        description: 'Ghosts the first frame.',
                        semanticIdentifier: 'loop_option',
                      ),
                      VineBottomSheetSelectionOptionData(
                        label: 'Off',
                        value: 'off',
                      ),
                    ],
                    selectedValue: 'loop',
                  ),
                  child: const Text('Show Menu'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Show Menu'));
        await tester.pumpAndSettle();

        expect(
          tester.getTopLeft(find.text('Ghosts the first frame.')).dy,
          greaterThan(tester.getBottomLeft(find.text('Loop start')).dy - 1),
        );
        expect(
          tester.getSemantics(
            find.bySemanticsLabel('Loop start\nGhosts the first frame.'),
          ),
          isSemantics(
            label: 'Loop start\nGhosts the first frame.',
            identifier: 'loop_option',
            isButton: true,
            isSelected: true,
            hasTapAction: true,
          ),
        );
        // An option without a description keeps its plain label.
        expect(
          tester.getSemantics(find.bySemanticsLabel('Off')),
          isSemantics(label: 'Off', isButton: true, hasTapAction: true),
        );
      } finally {
        semanticsHandle.dispose();
      }
    });

    testWidgets('shows no checkmark when nothing selected', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => VineBottomSheetSelectionMenu.show(
                  context: context,
                  options: testOptions,
                ),
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.check,
        ),
        findsNothing,
      );
    });

    testWidgets('shows leading icon when provided', (tester) async {
      const optionsWithIcon = [
        VineBottomSheetSelectionOptionData(
          label: 'Newest',
          value: 'newest',
          leadingIcon: DivineIconName.arrowFatLineDown,
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () => VineBottomSheetSelectionMenu.show(
                  context: context,
                  options: optionsWithIcon,
                ),
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineIcon && w.icon == DivineIconName.arrowFatLineDown,
        ),
        findsOneWidget,
      );
    });

    group('leading icon slash', () {
      Future<void> openWith(
        WidgetTester tester, {
        required bool slashed,
      }) async {
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => ElevatedButton(
                  onPressed: () => VineBottomSheetSelectionMenu.show(
                    context: context,
                    options: [
                      VineBottomSheetSelectionOptionData(
                        label: 'Off',
                        value: 'off',
                        leadingIcon: DivineIconName.ghost,
                        leadingIconSlashed: slashed,
                      ),
                    ],
                  ),
                  child: const Text('Show Menu'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('Show Menu'));
        await tester.pumpAndSettle();
      }

      testWidgets('strikes the icon through when slashed', (tester) async {
        await openWith(tester, slashed: true);

        final slash = tester.widget<DivineIconSlash>(
          find.byType(DivineIconSlash),
        );
        expect(slash.slashed, isTrue);
        expect(
          find.descendant(
            of: find.byType(DivineIconSlash),
            matching: find.byWidgetPredicate(
              (w) => w is DivineIcon && w.icon == DivineIconName.ghost,
            ),
          ),
          findsOneWidget,
        );
      });

      testWidgets('draws no slash by default', (tester) async {
        await openWith(tester, slashed: false);

        expect(find.byType(DivineIconSlash), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) => w is DivineIcon && w.icon == DivineIconName.ghost,
          ),
          findsOneWidget,
        );
      });
    });

    testWidgets('returns selected value when option tapped', (tester) async {
      String? selectedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedValue = await VineBottomSheetSelectionMenu.show(
                    context: context,
                    options: testOptions,
                    selectedValue: 'latest',
                  );
                },
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Popular'));
      await tester.pumpAndSettle();

      expect(selectedValue, 'popular');
    });

    testWidgets('returns null when dismissed', (tester) async {
      String? selectedValue = 'initial';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedValue = await VineBottomSheetSelectionMenu.show(
                    context: context,
                    options: testOptions,
                  );
                },
                child: const Text('Show Menu'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      // Dismiss by tapping the modal barrier.
      await tester.tap(
        find.byType(ModalBarrier).first,
        warnIfMissed: false,
      );
      await tester.pumpAndSettle();

      expect(selectedValue, isNull);
    });

    testWidgets('returns the tapped value after its opener unmounts', (
      tester,
    ) async {
      // The sheet outlives the widget that opened it whenever that widget is
      // torn down while the sheet is up — a route redirect, a recycled feed
      // item, a memory-pressure rebuild. Resolving the navigator from the
      // opener's context at tap time then throws on a defunct element, which
      // shipped as a fatal crash on 1.0.22.
      String? selectedValue;
      final openerVisible = ValueNotifier<bool>(true);
      addTearDown(openerVisible.dispose);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: openerVisible,
              builder: (context, visible, _) => visible
                  ? _SelectionMenuOpener(
                      options: testOptions,
                      onResult: (value) => selectedValue = value,
                    )
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      openerVisible.value = false;
      await tester.pumpAndSettle();
      expect(find.text('Show Menu'), findsNothing);
      expect(find.text('Popular'), findsOneWidget);

      await tester.tap(find.text('Popular'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(selectedValue, 'popular');
      expect(find.text('Popular'), findsNothing);
    });

    testWidgets('closes itself when opened from a nested navigator', (
      tester,
    ) async {
      // The menu opens on the root navigator. Popping the opener's nearest
      // navigator instead would pop the tab's page and leave the menu open.
      String? selectedValue;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (context) => ElevatedButton(
                  onPressed: () async {
                    selectedValue = await VineBottomSheetSelectionMenu.show(
                      context: context,
                      options: testOptions,
                    );
                  },
                  child: const Text('Show Menu'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Menu'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Popular'));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(selectedValue, 'popular');
      expect(find.text('Popular'), findsNothing);
      expect(find.text('Show Menu'), findsOneWidget);
    });
  });

  group('VineBottomSheetSelectionOptionData', () {
    test('creates with required parameters', () {
      // Use non-const to ensure constructor coverage instrumentation.
      // ignore: prefer_const_constructors
      final data = VineBottomSheetSelectionOptionData(
        label: 'Test',
        value: 'test_value',
      );

      expect(data.label, 'Test');
      expect(data.value, 'test_value');
    });

    test('creates with optional leading icon', () {
      const data = VineBottomSheetSelectionOptionData(
        label: 'Test',
        value: 'test_value',
        leadingIcon: DivineIconName.arrowUp,
      );

      expect(data.leadingIcon, DivineIconName.arrowUp);
      expect(data.leadingIconSlashed, isFalse);
    });

    test('creates with a slashed leading icon', () {
      const data = VineBottomSheetSelectionOptionData(
        label: 'Off',
        value: 'off',
        leadingIcon: DivineIconName.ghost,
        leadingIconSlashed: true,
      );

      expect(data.leadingIconSlashed, isTrue);
    });

    test('creates with optional description and identifier', () {
      const data = VineBottomSheetSelectionOptionData(
        label: 'Test',
        value: 'test_value',
        description: 'What it does',
        semanticIdentifier: 'test_option',
      );

      expect(data.description, 'What it does');
      expect(data.semanticIdentifier, 'test_option');
    });
  });
}

/// Opens the selection menu from its own [State.context].
///
/// A `StatefulWidget` on purpose: `Navigator.of` reads `StatefulElement.state`
/// before it walks ancestors, so only a stateful opener reproduces the defunct
/// lookup this file guards against.
class _SelectionMenuOpener extends StatefulWidget {
  const _SelectionMenuOpener({required this.options, required this.onResult});

  final List<VineBottomSheetSelectionOptionData> options;
  final ValueChanged<String?> onResult;

  @override
  State<_SelectionMenuOpener> createState() => _SelectionMenuOpenerState();
}

class _SelectionMenuOpenerState extends State<_SelectionMenuOpener> {
  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: () async {
        widget.onResult(
          await VineBottomSheetSelectionMenu.show(
            context: context,
            options: widget.options,
          ),
        );
      },
      child: const Text('Show Menu'),
    );
  }
}
