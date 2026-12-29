import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:openvine/features/appearance/bloc/text_size_cubit.dart';

/// Applies the text size chosen in Settings to everything below it.
///
/// It replaces [MediaQueryData.textScaler], the value every widget already
/// reads for the device's text size, so each layout that copes with a large
/// device setting copes with this one too.
class AppTextScale extends StatelessWidget {
  const AppTextScale({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scaleFactor = context.select(
      (TextSizeCubit cubit) => cubit.state.scaleFactor,
    );

    // Always wrap, even when following the device: inserting the MediaQuery
    // only for a chosen size would rebuild the whole app and lose its state.
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: scaleFactor == null ? null : TextScaler.linear(scaleFactor),
      ),
      child: child,
    );
  }
}
