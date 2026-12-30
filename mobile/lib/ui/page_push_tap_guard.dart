// ABOUTME: Drops taps between a go_router push and the frame that draws its
// ABOUTME: page, so a quick double tap cannot open the page twice (#12824)

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

/// Gives go_router pushes the tap protection of [Navigator.push].
///
/// [Navigator.push] ignores taps until the next frame and cancels fingers that
/// are already down. A go_router push skips that: its page joins the route list
/// at once but is only drawn with the next frame, so until then a second tap
/// still reaches the control that pushed it and pushes another copy.
///
/// It drops taps, never pushes, so a page opened by a deep link or a listener
/// is not affected. A finger held as long as a long press is left alone.
///
/// A control that waits for something before it pushes takes more taps in the
/// meantime and has to check for itself.
class PagePushTapGuard extends StatefulWidget {
  /// Creates a [PagePushTapGuard].
  const PagePushTapGuard({
    required this.routeInformationProvider,
    required this.child,
    super.key,
  });

  /// Announces the pushes of the router that draws [child]'s pages.
  final GoRouteInformationProvider routeInformationProvider;

  /// The pages, and the controls beside them that can push one.
  final Widget child;

  @override
  State<PagePushTapGuard> createState() => _PagePushTapGuardState();
}

class _PagePushTapGuardState extends State<PagePushTapGuard> {
  final GlobalKey _absorberKey = GlobalKey();
  final _downSince = <int, DateTime>{};

  @override
  void initState() {
    super.initState();
    widget.routeInformationProvider.addListener(_onRouteInformation);
  }

  @override
  void didUpdateWidget(PagePushTapGuard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.routeInformationProvider == widget.routeInformationProvider) {
      return;
    }
    oldWidget.routeInformationProvider.removeListener(_onRouteInformation);
    widget.routeInformationProvider.addListener(_onRouteInformation);
  }

  @override
  void dispose() {
    widget.routeInformationProvider.removeListener(_onRouteInformation);
    super.dispose();
  }

  void _onRouteInformation() {
    if (widget.routeInformationProvider.value.state case RouteInformationState(
      type: NavigatingType.push,
    )) {
      _dropTaps();
    }
  }

  void _dropTaps() {
    // The rebuild comes with the frame that draws the page and switches the
    // absorber off again. Asked for first: if it throws, taps keep working.
    setState(() {});
    // Switched on in place, because a rebuild would come too late.
    if (_absorberKey.currentContext?.findRenderObject()
        case final RenderAbsorbPointer absorber) {
      absorber.absorbing = true;
    }
    final now = clock.now();
    for (final MapEntry(key: pointer, value: since)
        in _downSince.entries.toList()) {
      // A recognized long press hears nothing when its finger is cancelled, so
      // a camera shutter held down would go on recording after the release.
      if (now.difference(since) >= kLongPressTimeout) continue;
      WidgetsBinding.instance.cancelPointer(pointer);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (event) => _downSince[event.pointer] = clock.now(),
      onPointerUp: (event) => _downSince.remove(event.pointer),
      onPointerCancel: (event) => _downSince.remove(event.pointer),
      child: AbsorbPointer(
        key: _absorberKey,
        absorbing: false,
        child: widget.child,
      ),
    );
  }
}
