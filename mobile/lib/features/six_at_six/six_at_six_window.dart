// ABOUTME: Keeps the staff edition in sync with the viewer's local clock.
// ABOUTME: Never mount a closed edition or retain its loaded grid past expiry.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/six_at_six/six_at_six.dart';
import 'package:openvine/l10n/l10n.dart';

/// A presentation window within the server's normal eligibility rules.
class SixAtSixWindow extends StatefulWidget {
  const SixAtSixWindow({required this.edition, required this.child, super.key});

  final SixAtSix edition;
  final Widget child;

  @override
  State<SixAtSixWindow> createState() => _SixAtSixWindowState();
}

class _SixAtSixWindowState extends State<SixAtSixWindow> {
  // Keeps each Timer within JS setTimeout's signed 32-bit millisecond ceiling.
  static const _maxTimerDelay = Duration(days: 1);

  Timer? _timer;
  late final AppLifecycleListener _listener;
  bool _open = false;

  @override
  void initState() {
    super.initState();
    _listener = AppLifecycleListener(onResume: _refresh);
    _schedule();
  }

  @override
  void didUpdateWidget(SixAtSixWindow oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  void _refresh() => setState(_schedule);

  void _schedule() {
    _timer?.cancel();
    final now = clock.now();
    final edition = widget.edition;
    _open = edition.isOpen(now);
    final boundary = _open ? edition.end : edition.start;
    if (boundary != null && boundary.isAfter(now)) {
      final remaining = boundary.difference(now);
      final delay = remaining > _maxTimerDelay ? _maxTimerDelay : remaining;
      _timer = Timer(delay, _refresh);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _listener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _open
      ? widget.child
      : Center(child: Text(context.l10n.featuredFeedUnavailable));
}
