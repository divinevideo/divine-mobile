// ABOUTME: Keeps a message that leaves the thread on screen while it folds
// ABOUTME: away, so a delete closes its gap instead of jumping.

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_unfold.dart';

/// Builds the thread from [messages], with the ones on their way out still in
/// it, and how far each of those is gone, keyed by message id: 1 while it is
/// still whole, 0 once it has folded away.
typedef DmLeavingMessagesBuilder = Widget Function(
  BuildContext context,
  List<DmMessage> messages,
  Map<String, Animation<double>> leaving,
);

/// Keeps a message that leaves [messages] on screen while it folds away,
/// where it was, so the thread closes the gap instead of jumping. A message
/// that comes back before it is gone stays.
///
/// Several leaving at once is not a delete but a different thread or a sweep,
/// and they go at once, as they do under reduced motion.
class DmLeavingMessages extends StatefulWidget {
  /// Creates a [DmLeavingMessages] over [messages], newest first.
  const DmLeavingMessages({
    required this.messages,
    required this.builder,
    super.key,
  });

  /// The thread, newest first, ordered as
  /// `ConversationState.displayedMessages` orders it.
  final List<DmMessage> messages;

  final DmLeavingMessagesBuilder builder;

  /// How long a message takes to fold away.
  static const Duration duration = Duration(milliseconds: 280);

  /// The most messages that fold away together.
  static const int maxLeaving = 3;

  @override
  State<DmLeavingMessages> createState() => _DmLeavingMessagesState();
}

class _DmLeavingMessagesState extends State<DmLeavingMessages>
    with TickerProviderStateMixin {
  final Map<String, ({DmMessage message, AnimationController controller})>
  _leaving = {};

  @override
  void didUpdateWidget(DmLeavingMessages oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (identical(oldWidget.messages, widget.messages)) return;
    final present = {for (final message in widget.messages) message.id};
    for (final id in _leaving.keys.where(present.contains).toList()) {
      _leaving.remove(id)!.controller.dispose();
    }
    final gone = [
      for (final message in oldWidget.messages)
        if (!present.contains(message.id) && !_leaving.containsKey(message.id))
          message,
    ];
    if (gone.isEmpty ||
        gone.length > DmLeavingMessages.maxLeaving ||
        MediaQuery.disableAnimationsOf(context)) {
      return;
    }
    for (final message in gone) {
      final controller = AnimationController(
        vsync: this,
        duration: DmLeavingMessages.duration,
        value: 1,
      );
      controller
        ..addStatusListener((status) {
          if (status.isDismissed) _finish(message.id, controller);
        })
        ..reverse();
      _leaving[message.id] = (message: message, controller: controller);
    }
  }

  void _finish(String id, AnimationController controller) {
    if (!mounted || !identical(_leaving[id]?.controller, controller)) return;
    setState(() => _leaving.remove(id));
    // Its row reads the animation until the frame that drops it.
    SchedulerBinding.instance.addPostFrameCallback(
      (_) => controller.dispose(),
    );
  }

  @override
  void dispose() {
    for (final leaving in _leaving.values) {
      leaving.controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_leaving.isEmpty) {
      return widget.builder(context, widget.messages, const {});
    }
    final messages = [...widget.messages];
    for (final (:message, controller: _) in _leaving.values) {
      final older = messages.indexWhere((other) => _isOlder(other, message));
      messages.insert(older == -1 ? messages.length : older, message);
    }
    return widget.builder(context, messages, {
      for (final MapEntry(:key, :value) in _leaving.entries)
        key: value.controller.view,
    });
  }

  /// Whether [other] sits below [message] in a newest-first thread: older,
  /// or of the same second with a lower id.
  static bool _isOlder(DmMessage other, DmMessage message) {
    final byTime = other.createdAt.compareTo(message.createdAt);
    return byTime < 0 || (byTime == 0 && other.id.compareTo(message.id) < 0);
  }
}

/// A row of the thread that folds away and fades while [leaving] runs down,
/// and takes no taps meanwhile. Built the same whether or not it is leaving,
/// so a row that starts to go keeps its state.
class DmLeavingRow extends StatelessWidget {
  /// Creates a [DmLeavingRow] around [child].
  const DmLeavingRow({required this.child, this.leaving, super.key});

  /// How far the row is still there, from 1 to 0; null while it stays.
  final Animation<double>? leaving;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animation = leaving ?? kAlwaysCompleteAnimation;
    return IgnorePointer(
      ignoring: leaving != null,
      child: AnimatedBuilder(
        animation: animation,
        builder: (_, child) => DmUnfold(
          extent: Curves.easeInOutCubic.transform(animation.value),
          child: child,
        ),
        // Faded out before its room has closed.
        child: FadeTransition(
          opacity: animation.drive(
            CurveTween(curve: const Interval(0.4, 1, curve: Curves.easeOut)),
          ),
          child: child,
        ),
      ),
    );
  }
}
