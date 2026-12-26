import 'package:flutter/widgets.dart';

/// Activity shared by stickers whose periodic timers need to stop when
/// the feed page is offscreen or the app is in the background.
mixin StickerAnimationActivity<T extends StatefulWidget> on State<T> {
  late final AppLifecycleListener _activityListener;
  late bool _appVisible;
  bool _tickersEnabled = true;

  bool get stickerAnimationActive => _appVisible && _tickersEnabled;

  @override
  void initState() {
    super.initState();
    _appVisible = _isVisible(WidgetsBinding.instance.lifecycleState);
    // A backgrounded app may stop building frames before the outer
    // TickerMode rebuilds. Cancel timers as soon as the lifecycle changes.
    _activityListener = AppLifecycleListener(onStateChange: _onLifecycle);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tickersEnabled = TickerMode.valuesOf(context).enabled;
  }

  @override
  void dispose() {
    _activityListener.dispose();
    super.dispose();
  }

  static bool _isVisible(AppLifecycleState? state) => switch (state) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => false,
    _ => true,
  };

  void _onLifecycle(AppLifecycleState state) {
    final wasActive = stickerAnimationActive;
    _appVisible = _isVisible(state);
    if (stickerAnimationActive != wasActive) onStickerActivityChanged();
  }

  /// Called when an app lifecycle event changes whether this sticker can
  /// animate. Inherited ticker-mode changes arrive in didChangeDependencies.
  void onStickerActivityChanged();
}
