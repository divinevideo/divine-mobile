import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Carries a stable control ID from a typed route to its destination.
class SettingsSearchDestination extends InheritedWidget {
  const SettingsSearchDestination({
    required this.setting,
    required super.child,
    super.key,
  });
  final String? setting;

  static String? of(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SettingsSearchDestination>()
      ?.setting;

  @override
  bool updateShouldNotify(SettingsSearchDestination oldWidget) =>
      setting != oldWidget.setting;
}

/// Reveals the requested control without activating it.
///
/// Keyed by [id], so a conditional sibling appearing or disappearing cannot
/// hand one control's reveal state to another in an unkeyed list.
class SettingsSearchTarget extends StatefulWidget {
  SettingsSearchTarget({
    required this.id,
    required this.child,
    this.highlighted = true,
  }) : super(key: _TargetKey(id));
  final String id;
  final Widget child;

  /// False while the slot shows a different control than [id] names, so the
  /// tint is dropped rather than carried onto it.
  final bool highlighted;

  @override
  State<SettingsSearchTarget> createState() => _SettingsSearchTargetState();
}

class _TargetKey extends ValueKey<String> {
  const _TargetKey(super.value);
}

class _SettingsSearchTargetState extends State<SettingsSearchTarget>
    with SingleTickerProviderStateMixin {
  static const _highlightDuration = Duration(seconds: 2);
  static const _highlightOpacity = 0.18;

  /// Where the revealed control lands, as a fraction of the viewport height.
  static const _revealAlignment = 0.3;

  late final _highlight = AnimationController(
    vsync: this,
    value: 1,
    duration: _highlightDuration,
  );
  String? _revealed;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final requested = SettingsSearchDestination.of(context);
    if (requested != widget.id || _revealed == requested) return;
    _revealed = requested;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Bounded settings lists mount offscreen controls so the target exists.
      Scrollable.ensureVisible(context, alignment: _revealAlignment);
      if (!widget.highlighted) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _highlight.value = 0;
      } else {
        _highlight.forward(from: 0);
      }
    });
  }

  @override
  void didUpdateWidget(SettingsSearchTarget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.highlighted) {
      _highlight
        ..stop()
        ..value = 1;
    }
  }

  @override
  void dispose() {
    _highlight.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _highlight,
    // In front of the child, so an opaque card or button cannot hide it.
    builder: (context, child) => DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        color: context.vineColors.accentPositive.withValues(
          alpha: (1 - _highlight.value) * _highlightOpacity,
        ),
      ),
      child: child,
    ),
    child: widget.child,
  );
}

/// A settings list whose offscreen controls can be reached by stable ID.
class SettingsSearchList extends StatelessWidget {
  const SettingsSearchList({required this.children, this.padding, super.key});
  final List<Widget> children;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    if (SettingsSearchDestination.of(context) == null) {
      return ListView(padding: padding, children: children);
    }
    // Match ListView, which pads by the safe area when given no padding.
    final safeArea = MediaQuery.paddingOf(context);
    return SingleChildScrollView(
      padding:
          padding ??
          EdgeInsets.only(top: safeArea.top, bottom: safeArea.bottom),
      child: MediaQuery.removePadding(
        context: context,
        removeTop: padding == null,
        removeBottom: padding == null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}
