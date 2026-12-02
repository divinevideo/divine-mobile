import 'package:material_ui/material_ui.dart';

/// A tab view that mutes animations in unselected tabs, including tabs
/// whose children keep their state alive after they leave the viewport.
class ActiveTabBarView extends StatelessWidget {
  const ActiveTabBarView({
    required this.controller,
    required this.children,
    super.key,
  });

  final TabController controller;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => TabBarView(
    controller: controller,
    children: [
      for (final (index, child) in children.indexed)
        ListenableBuilder(
          key: child.key == null ? null : ValueKey(child.key),
          listenable: controller,
          builder: (_, child) => TickerMode(
            enabled: index == controller.index,
            child: child!,
          ),
          child: child,
        ),
    ],
  );
}
