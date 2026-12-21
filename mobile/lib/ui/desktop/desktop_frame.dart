// ABOUTME: Frames the whole app in the desktop layout: the side rail beside
// ABOUTME: every signed-in screen, with the screens laid out in what is left

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/profile_feed/profile_tab_retap_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_rail.dart';
import 'package:openvine/ui/desktop/desktop_window.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Lays [child], the app's navigator, out beside the desktop rail and
/// publishes whether the desktop layout is drawn ([DesktopLayoutScope]).
///
/// The rail is outside the navigator, so it stays while screens open over
/// the tabs. [child] is told the window is narrower by the rail's width, so
/// every screen lays itself out in the space it really has.
///
/// The tree keeps its shape whether the rail shows or not: resizing a
/// browser window across the threshold, or signing in, never rebuilds the
/// navigator.
class DesktopFrame extends ConsumerWidget {
  const DesktopFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.desktopLayout),
    );
    final media = MediaQuery.of(context);
    final isActive =
        enabled && isDesktopLayoutPlatform && desktopLayoutFits(media.size);
    final showRail =
        isActive &&
        ref.watch(
          nostrSessionProvider.select((s) => s.signedInPubkey != null),
        ) &&
        desktopRailShowsFor(ref.watch(pageContextProvider).value);
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    const railWidth = DesktopLayoutMetrics.railWidth;

    // The rail takes the window's leading edge, and its inset with it.
    final pageMedia = showRail
        ? media.copyWith(
            size: Size(media.size.width - railWidth, media.size.height),
            padding: media.padding.copyWith(
              left: isRtl ? null : 0,
              right: isRtl ? 0 : null,
            ),
            viewPadding: media.viewPadding.copyWith(
              left: isRtl ? null : 0,
              right: isRtl ? 0 : null,
            ),
          )
        : media;

    return DesktopLayoutScope(
      isActive: isActive,
      // Above the navigator so the rail and the tabs reach the same
      // instances: the rail asks for a refresh, the feed answers it.
      child: MultiBlocProvider(
        providers: [
          BlocProvider<HomeFeedRetapCubit>(create: (_) => HomeFeedRetapCubit()),
          BlocProvider<ProfileTabRetapCubit>(
            create: (_) => ProfileTabRetapCubit(),
          ),
        ],
        child: Row(
          children: [
            if (showRail) const DesktopRail(),
            Expanded(
              // Keeps the navigator when the rail comes and goes.
              key: const ValueKey('desktop-frame-app'),
              child: _DesktopWindowSize(
                enabled: enabled,
                child: MediaQuery(data: pageMedia, child: child),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keeps the window large enough for the desktop layout while it is
/// [enabled], and gives it back its usual minimum when it is switched off.
class _DesktopWindowSize extends StatefulWidget {
  const _DesktopWindowSize({required this.enabled, required this.child});

  final bool enabled;
  final Widget child;

  @override
  State<_DesktopWindowSize> createState() => _DesktopWindowSizeState();
}

class _DesktopWindowSizeState extends State<_DesktopWindowSize> {
  @override
  void initState() {
    super.initState();
    // Off is the size startup already gave the window.
    if (widget.enabled) _apply();
  }

  @override
  void didUpdateWidget(_DesktopWindowSize oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) _apply();
  }

  void _apply() => runDetached(
    applyDesktopLayoutWindowSize(enabled: widget.enabled),
    'size the window for the desktop layout',
    logName: 'DesktopFrame',
    category: LogCategory.ui,
  );

  @override
  Widget build(BuildContext context) => widget.child;
}
