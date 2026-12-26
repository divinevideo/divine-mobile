// ABOUTME: Prompts for a missing animated sticker on editor export routes.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/models/video_editor/animated_stickers_missing_choice.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_stickers_missing_sheet.dart';

/// Offers to retry a missing animation or render its still image.
class AnimatedStickerRenderPrompt extends ConsumerStatefulWidget {
  /// Listens for sticker download failures while [child] shows the export.
  const AnimatedStickerRenderPrompt({required this.child, super.key});

  /// The screen that is waiting for the render.
  final Widget child;

  @override
  ConsumerState<AnimatedStickerRenderPrompt> createState() =>
      _AnimatedStickerRenderPromptState();
}

class _AnimatedStickerRenderPromptState
    extends ConsumerState<AnimatedStickerRenderPrompt> {
  bool _promptOpen = false;

  @override
  void initState() {
    super.initState();
    // A render may have failed before the route was ready.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_showPrompt());
    });
  }

  Future<void> _showPrompt() async {
    final stickers = ref.read(videoEditorProvider).unavailableStickers;
    if (_promptOpen || stickers.isEmpty) return;

    _promptOpen = true;
    final AnimatedStickersMissingChoice? choice;
    try {
      choice = await showAnimatedStickersMissingSheet(context, stickers);
    } finally {
      _promptOpen = false;
    }
    if (!mounted ||
        ref.read(videoEditorProvider).unavailableStickers != stickers) {
      return;
    }
    final notifier = ref.read(videoEditorProvider.notifier);
    switch (choice) {
      case AnimatedStickersMissingChoice.retry:
        unawaited(notifier.startRenderVideo());
      case AnimatedStickersMissingChoice.useStill:
        unawaited(notifier.renderWithStillStickers());
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(videoEditorProvider.select((s) => s.unavailableStickers), (
      _,
      next,
    ) {
      if (next.isNotEmpty) unawaited(_showPrompt());
    });
    return widget.child;
  }
}
