// ABOUTME: Tracks whether chat can run its expiry and activity deadlines.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final NotifierProvider<ChatForeground, bool> chatForegroundProvider =
    NotifierProvider.autoDispose<ChatForeground, bool>(ChatForeground.new);

class ChatForeground extends Notifier<bool> {
  @override
  bool build() {
    final binding = WidgetsBinding.instance;
    final listener = AppLifecycleListener(
      binding: binding,
      onStateChange: (next) => state = _isVisible(next),
    );
    ref.onDispose(listener.dispose);
    return _isVisible(binding.lifecycleState);
  }

  // An inactive app can still show a chat, for example under a system
  // dialog. Its messages should expire while the chat remains visible.
  static bool _isVisible(AppLifecycleState? state) => switch (state) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => false,
    _ => true,
  };
}
