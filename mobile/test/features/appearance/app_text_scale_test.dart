import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';
import 'package:openvine/features/appearance/models/text_size.dart';
import 'package:openvine/features/appearance/repositories/text_size_repository.dart';
import 'package:openvine/features/appearance/widgets/app_text_scale.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reports the text scale it sees and counts how often its state is created.
class _Probe extends StatefulWidget {
  const _Probe({required this.onScale, required this.onInit});

  final ValueChanged<double> onScale;
  final VoidCallback onInit;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> {
  @override
  void initState() {
    super.initState();
    widget.onInit();
  }

  @override
  Widget build(BuildContext context) {
    widget.onScale(MediaQuery.textScalerOf(context).scale(10) / 10);
    return const SizedBox();
  }
}

void main() {
  group(AppTextScale, () {
    const deviceScale = 1.3;
    late TextSizeCubit cubit;
    late double seen;
    late int inits;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cubit = TextSizeCubit(
        TextSizeRepository(await SharedPreferences.getInstance()),
      );
      inits = 0;
    });

    tearDown(() => cubit.close());

    Future<void> pump(WidgetTester tester) => tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(deviceScale)),
        child: BlocProvider.value(
          value: cubit,
          child: AppTextScale(
            child: _Probe(
              onScale: (scale) => seen = scale,
              onInit: () => inits++,
            ),
          ),
        ),
      ),
    );

    testWidgets('keeps the device text size until one is chosen', (
      tester,
    ) async {
      await pump(tester);

      expect(seen, moreOrLessEquals(deviceScale));
    });

    testWidgets('replaces the device text size with the chosen one', (
      tester,
    ) async {
      await pump(tester);

      for (final (size, scale) in [
        (TextSize.small, 0.85),
        (TextSize.medium, 1.0),
        (TextSize.large, 1.25),
        (TextSize.extraLarge, 1.5),
      ]) {
        await cubit.setSize(size);
        await tester.pump();
        expect(seen, moreOrLessEquals(scale), reason: size.name);
      }
    });

    testWidgets('goes back to the device text size without losing state', (
      tester,
    ) async {
      await pump(tester);
      await cubit.setSize(TextSize.extraLarge);
      await tester.pump();
      expect(seen, moreOrLessEquals(1.5));

      await cubit.setSize(TextSize.system);
      await tester.pump();

      expect(seen, moreOrLessEquals(deviceScale));
      expect(inits, 1);
    });
  });
}
