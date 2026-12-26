// ABOUTME: Folds an own message away the moment it is deleted for everyone,
// ABOUTME: and opens it again if that delete does not reach everyone.

import 'package:flutter/widgets.dart';

/// Shows an own message while [visible], and folds it away when [visible]
/// turns false, as a pending video is removed: it shrinks toward the sender's
/// side, fades out and closes the space it took. It opens again when
/// [visible] turns true.
///
/// A message first built hidden takes no space. Under reduced motion it is
/// shown or gone at once.
class RetractingMessage extends StatefulWidget {
  /// Creates a message that folds away while it is not [visible].
  const RetractingMessage({
    required this.visible,
    required this.child,
    super.key,
  });

  /// How long the message takes to fold away or open again.
  static const Duration duration = Duration(milliseconds: 260);

  /// Whether the message shows. False while its delete for everyone is under
  /// way.
  final bool visible;

  /// The message's row.
  final Widget child;

  @override
  State<RetractingMessage> createState() => _RetractingMessageState();
}

class _RetractingMessageState extends State<RetractingMessage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: RetractingMessage.duration,
    value: widget.visible ? 1 : 0,
  );

  late final CurvedAnimation _curved = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  late final Animation<double> _scale = Tween<double>(
    begin: 0.8,
    end: 1,
  ).animate(_curved);

  @override
  void didUpdateWidget(RetractingMessage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible == oldWidget.visible) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.visible ? 1 : 0;
    } else if (widget.visible) {
      _controller.forward();
    } else {
      // Not animateTo(0), which ends as completed rather than dismissed.
      _controller.reverse().whenCompleteOrCancel(_onFolded);
    }
  }

  /// Folded away, or interrupted by the message opening again: rebuild, so a
  /// folded message leaves the tree.
  void _onFolded() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _curved.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.visible && _controller.isDismissed) {
      return const SizedBox.shrink();
    }
    return IgnorePointer(
      ignoring: !widget.visible,
      child: ExcludeSemantics(
        excluding: !widget.visible,
        child: SizeTransition(
          sizeFactor: _curved,
          child: FadeTransition(
            opacity: _curved,
            child: ScaleTransition(
              // Only the sender's own message is deleted for everyone.
              alignment: AlignmentDirectional.centerEnd.resolve(
                Directionality.of(context),
              ),
              scale: _scale,
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}
