// ABOUTME: Keeps a list page alive behind the player opened from it, so going
// ABOUTME: back lands where the viewer was instead of at the top of the list.

import 'package:flutter/widgets.dart';

/// A list page with fullscreen playback over it.
///
/// While [player] is given it covers the screen and [list] stays mounted at
/// its full size, unseen and out of reach, so its scroll position survives. A
/// page that opens straight into its player does not build [list] until the
/// viewer first leaves the player.
class ListPlaybackLayers extends StatefulWidget {
  const ListPlaybackLayers({
    required this.list,
    required this.player,
    super.key,
  });

  /// The whole list page, app bar included.
  final Widget list;

  /// Fullscreen playback, or null while the list shows.
  final Widget? player;

  @override
  State<ListPlaybackLayers> createState() => _ListPlaybackLayersState();
}

class _ListPlaybackLayersState extends State<ListPlaybackLayers> {
  bool _hasShownList = false;

  @override
  Widget build(BuildContext context) {
    final player = widget.player;
    final isPlaying = player != null;
    if (!isPlaying) _hasShownList = true;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (_hasShownList)
          Offstage(
            offstage: isPlaying,
            child: TickerMode(
              enabled: !isPlaying,
              child: ExcludeFocus(
                excluding: isPlaying,
                // A snackbar over the player is built in the list's scaffold
                // too, and each copy holds a hero with the same tag.
                child: HeroMode(enabled: !isPlaying, child: widget.list),
              ),
            ),
          ),
        ?player,
      ],
    );
  }
}
