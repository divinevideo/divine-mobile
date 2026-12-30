// ABOUTME: The MaterialApp.router, rebuilt when locale or appearance changes
// ABOUTME: Split out of _DivineAppState.build() (#3337)

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show Intl;
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/locale/locale_cubit.dart';
import 'package:openvine/features/app_review/app_review_coordinator.dart';
import 'package:openvine/features/appearance/bloc/appearance_cubit.dart';
import 'package:openvine/features/appearance/widgets/app_text_scale.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/resolve_app_ui_locale.dart';
import 'package:openvine/providers/layer_rasterizer_provider.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/router/share_delivery_host.dart';
import 'package:openvine/startup/database_corruption_gate.dart';
import 'package:openvine/startup/required_update_gate.dart';
import 'package:openvine/ui/adaptive_layout.dart';
import 'package:openvine/ui/back_on_escape.dart';
import 'package:openvine/ui/desktop/desktop_frame.dart';
import 'package:openvine/ui/macos_menu_bar.dart';
import 'package:openvine/ui/page_push_tap_guard.dart';
import 'package:openvine/ui/platform_reduce_motion.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/email_confirmation/email_confirmation_notice.dart';
import 'package:openvine/widgets/video_editor/eyedropper/eyedropper_source.dart';
import 'package:pro_image_editor/pro_image_editor.dart'
    show LayerRasterizerHost;
import 'package:unified_logger/unified_logger.dart';

/// The app's [MaterialApp].
///
/// Reads the locale, appearance and text size cubits provided by
/// [AppCompositionRoot], so it can only be mounted beneath that tree.
class DivineMaterialApp extends ConsumerWidget {
  const DivineMaterialApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = context.watch<LocaleCubit>().state.locale;
    final appearanceMode = context.watch<AppearanceCubit>().state;

    if (locale != null) {
      Intl.defaultLocale = locale.toLanguageTag();
    }
    final themeMode = resolveThemeMode(mode: appearanceMode);
    return PlatformBrightnessStatusBar(
      themeMode: themeMode,
      child: MaterialApp.router(
        title: 'Divine',
        debugShowCheckedModeBanner: false,
        theme: _lightTheme,
        darkTheme: _darkTheme,
        themeMode: themeMode,
        // go_router can fail to decode the route state it reported itself when
        // this router is mounted again or refreshed; unguarded, that leaves
        // the app with no routes (#7869).
        routerConfig: ref.read(routerConfigProvider),
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        localeListResolutionCallback: resolveAppUiLocale,
        // One gate above every route: once the local database reports
        // corruption there is no screen left that can work, so ask for the
        // restart that repairs it instead of failing route by route. The
        // review coordinator lives inside that gate so the recovery screen
        // cannot be interrupted by an OS-native review card.
        //
        // The rasterizer host sits above both: baking a draft's editor layers
        // needs them mounted somewhere, and that has to keep working while the
        // corruption gate swaps out everything below it.
        //
        // The required-update gate wraps the corruption gate, because the update
        // screen also stands in for an app whose database is damaged. It sits
        // below the rasterizer host for the same reason as above: an upload
        // already running goes on behind it.
        //
        // The eyedropper sources sit above the navigator, so a color sheet or
        // a screen pushed over a video view still finds what to pick from.
        //
        // The adaptive layout scope sits above every route too, so screens
        // pushed over the shell (camera, editor, fullscreen feeds) lay out
        // and lock orientation by the same rules as the tabs.
        //
        // The macOS menu bar sits above the corruption gate: taking it out of
        // the tree empties the native menu bar, Quit included.
        //
        // PagePushTapGuard sits above the navigator and every control drawn
        // beside it, so a quick double tap opens a page once (#12824).
        //
        // BackOnEscape sits just above the navigator, so Escape closes the
        // screen on top wherever the focus is.
        //
        // PlatformReduceMotion sits outermost, so everything below reads
        // iOS's Reduce Motion through MediaQuery.disableAnimations (#11667).
        // AppTextScale sits right inside it for the same reason: every route,
        // sheet and gate below reads the chosen text size (#12711).
        builder: (context, child) => PlatformReduceMotion(
          child: AppTextScale(
            child: MacosMenuBar(
              onOpenSupportCenter: () => runDetached(
                ref.read(goRouterProvider).push<void>(RoutePaths.supportCenter),
                'open support center from the menu bar',
                logName: 'DivineMaterialApp',
                category: LogCategory.ui,
              ),
              child: LayerRasterizerHost(
                rasterizer: ref.read(layerRasterizerProvider),
                child: RequiredUpdateGate(
                  child: DatabaseCorruptionGate(
                    child: AppReviewCoordinator(
                      child: AdaptiveLayoutScope(
                        child: EyedropperSources(
                          child: PagePushTapGuard(
                            routeInformationProvider: ref
                                .read(goRouterProvider)
                                .routeInformationProvider,
                            child: ShareDeliveryHost(
                              child: EmailConfirmationNotice(
                                child: BackOnEscape(
                                  // Innermost, so the desktop rail sits beside
                                  // the navigator alone and Escape still goes
                                  // back while the rail has focus.
                                  child: DesktopFrame(
                                    child: child ?? const SizedBox.shrink(),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Keeps the root status-bar style synchronized with the effective appearance.
class PlatformBrightnessStatusBar extends StatefulWidget {
  const PlatformBrightnessStatusBar({
    required this.child,
    this.themeMode = ThemeMode.system,
    super.key,
  });

  final Widget child;
  final ThemeMode themeMode;

  @override
  State<PlatformBrightnessStatusBar> createState() =>
      _PlatformBrightnessStatusBarState();
}

class _PlatformBrightnessStatusBarState
    extends State<PlatformBrightnessStatusBar>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangePlatformBrightness() {
    if (widget.themeMode == ThemeMode.system) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final effectiveBrightness = switch (widget.themeMode) {
      ThemeMode.system =>
        WidgetsBinding.instance.platformDispatcher.platformBrightness,
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
    };
    final statusBarStyle = effectiveBrightness == Brightness.light
        ? VineTheme.lightStatusBarStyle
        : VineTheme.statusBarStyle;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: statusBarStyle,
      child: widget.child,
    );
  }
}

/// The app's themes, framing every page route that takes their transition
/// against a status bar column (see [StatusBarColumnFrame]).
final ThemeData _lightTheme = _framingStatusBarColumn(VineTheme.lightTheme);
final ThemeData _darkTheme = _framingStatusBarColumn(VineTheme.theme);

ThemeData _framingStatusBarColumn(ThemeData theme) => theme.copyWith(
  pageTransitionsTheme: PageTransitionsTheme(
    builders: {
      for (final MapEntry(key: platform, value: builder)
          in theme.pageTransitionsTheme.builders.entries)
        platform: StatusBarColumnPageTransitionsBuilder(builder),
    },
  ),
);
