// ABOUTME: Asks on the export routes of the editor what to do about an animated
// ABOUTME: sticker or a color look of the video that did not download.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/models/video_editor/animated_stickers_missing_choice.dart';
import 'package:openvine/models/video_editor/looks_missing_choice.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/video_editor/effects_editor/looks_missing_sheet.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/animated_stickers_missing_sheet.dart';

/// Offers to retry a failed download, or to render a sticker's still image and
/// the video without the look.
class MissingFilesRenderPrompt extends ConsumerStatefulWidget {
  /// Listens for failed downloads while [child] shows the export.
  const MissingFilesRenderPrompt({required this.child, super.key});

  /// The screen that is waiting for the render.
  final Widget child;

  @override
  ConsumerState<MissingFilesRenderPrompt> createState() =>
      _MissingFilesRenderPromptState();
}

class _MissingFilesRenderPromptState
    extends ConsumerState<MissingFilesRenderPrompt> {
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
    if (_promptOpen) return;
    _promptOpen = true;
    try {
      // A render fails for one of the two at a time.
      await _askAboutStickers();
      await _askAboutLooks();
    } finally {
      _promptOpen = false;
    }
  }

  Future<void> _askAboutStickers() async {
    final stickers = ref.read(videoEditorProvider).unavailableStickers;
    if (stickers.isEmpty) return;

    final choice = await showAnimatedStickersMissingSheet(context, stickers);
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

  Future<void> _askAboutLooks() async {
    if (!mounted) return;
    final looks = ref.read(videoEditorProvider).unavailableLooks;
    if (looks.isEmpty) return;

    final choice = await showLooksMissingSheet(context);
    if (!mounted || ref.read(videoEditorProvider).unavailableLooks != looks) {
      return;
    }
    final notifier = ref.read(videoEditorProvider.notifier);
    switch (choice) {
      case LooksMissingChoice.retry:
        unawaited(notifier.startRenderVideo());
      case LooksMissingChoice.leaveOut:
        unawaited(notifier.renderWithoutLooks());
      case null:
        return;
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(
      videoEditorProvider.select(
        (s) => (s.unavailableStickers, s.unavailableLooks),
      ),
      (_, next) {
        if (next.$1.isNotEmpty || next.$2.isNotEmpty) unawaited(_showPrompt());
      },
    );
    return widget.child;
  }
}
