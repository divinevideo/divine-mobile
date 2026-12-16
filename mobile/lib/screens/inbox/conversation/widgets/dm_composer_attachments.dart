// ABOUTME: What waits in the DM composer's field to be sent: a row of
// ABOUTME: thumbnails, each with an X to take it out, above the text.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/composer/dm_composer_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_send_flight.dart';
import 'package:openvine/widgets/video_clip/clip_thumbnail_image.dart';

/// The attachments from the [DmComposerCubit] above, or nothing when none
/// wait.
///
/// An attachment taken out with its X shrinks and fades away. One that goes
/// out with the message flies up to its bubble in the thread, through the
/// [DmSendFlightScope] above, while its place in the row closes. The row
/// opens and closes with what is in it.
class DmComposerAttachments extends StatefulWidget {
  const DmComposerAttachments({super.key});

  @override
  State<DmComposerAttachments> createState() => _DmComposerAttachmentsState();
}

class _DmComposerAttachmentsState extends State<DmComposerAttachments>
    with TickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 260);

  /// What the row shows, in order: what waits, and what is still leaving.
  final List<_Shown> _shown = [];

  late final AnimationController _row = AnimationController(
    vsync: this,
    duration: _duration,
  );

  @override
  void initState() {
    super.initState();
    for (final attachment
        in context.read<DmComposerCubit>().state.attachments) {
      _shown.add(_Shown(attachment, _controller(value: 1)));
    }
    _row.value = _shown.isEmpty ? 0 : 1;
  }

  AnimationController _controller({double value = 0}) =>
      AnimationController(vsync: this, duration: _duration, value: value);

  void _sync(DmComposerState state) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final waiting = {for (final a in state.attachments) a.id: a};
    // What was sent closes over its flight, at the pace the thread opens the
    // sent rows, so the bubble the picture flies to moves one way only.
    var sent = false;
    setState(() {
      for (final shown in _shown) {
        final current = waiting[shown.attachment.id];
        if (current != null) {
          // A gallery video's frame arrives after it is added.
          shown.attachment = current;
        } else if (!shown.leaving) {
          shown.leaving = true;
          // Sending is the only time attachments leave without their X.
          if (state.isSending) {
            shown.sent = sent = true;
            _launchFlight(shown);
          }
          unawaited(
            _animate(
              shown.controller,
              0,
              reduceMotion,
              duration: shown.sent
                  ? DmSendFlightScopeState.flightDuration
                  : null,
            ).whenComplete(() {
              if (!mounted) return;
              setState(() => _shown.remove(shown));
              shown.controller.dispose();
            }),
          );
        }
      }
      final shownIds = {for (final s in _shown) s.attachment.id};
      for (final (index, attachment) in state.attachments.indexed) {
        if (shownIds.contains(attachment.id)) continue;
        final shown = _Shown(attachment, _controller());
        // New picks go after the ones that wait, before any still leaving.
        _shown.insert(_insertionIndex(index), shown);
        unawaited(_animate(shown.controller, 1, reduceMotion));
      }
    });
    unawaited(
      _animate(
        _row,
        _shown.any((shown) => !shown.leaving) ? 1 : 0,
        reduceMotion,
        duration: sent ? DmSendFlightScopeState.flightDuration : null,
        // Eased on the controller, so the row closes fast first, as it opens;
        // a curve on top of animateTo(0) would close it slowly first.
        curve: Curves.easeOutCubic,
      ),
    );
  }

  /// Where the [waitingIndex]th waiting attachment goes among [_shown].
  int _insertionIndex(int waitingIndex) {
    var seen = 0;
    for (final (index, shown) in _shown.indexed) {
      if (shown.leaving) continue;
      if (seen == waitingIndex) return index;
      seen++;
    }
    return _shown.length;
  }

  static TickerFuture _animate(
    AnimationController controller,
    double target,
    bool reduceMotion, {
    Duration? duration,
    Curve curve = Curves.linear,
  }) {
    if (reduceMotion) {
      controller.value = target;
      return TickerFuture.complete();
    }
    return controller.animateTo(target, duration: duration, curve: curve);
  }

  void _launchFlight(_Shown shown) {
    final box = shown.pictureKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) return;
    final attachment = shown.attachment;
    final key = switch (attachment) {
      DmComposerClip(:final clip) => DmSendFlightKeys.clip(clip.id),
      DmComposerGalleryVideo() => DmSendFlightKeys.video,
      DmComposerDraft() => DmSendFlightKeys.draft,
      DmComposerSticker(:final sticker) => switch (DmSticker.fromAssetPath(
        sticker.assetPath,
      )) {
        final name? => DmSendFlightKeys.sticker(name.fileName),
        null => null,
      },
    };
    if (key == null) return;
    final scope = DmSendFlightScope.maybeOf(context);
    // A sticker is a message of its own: its row opens up as the sticker
    // flies into it.
    if (attachment case DmComposerSticker(:final sticker)) {
      if (DmSticker.fromAssetPath(sticker.assetPath) case final name?) {
        scope?.launch(
          key: DmSendFlightKeys.message(DmSticker.contentFor(name)),
        );
      }
    }
    scope?.launch(
      key: key,
      from: box.localToGlobal(Offset.zero) & box.size,
      fromRadius: attachment is DmComposerSticker
          ? 0
          : _AttachmentTile.thumbnailRadius,
      picture: _AttachmentPicture(attachment: attachment),
    );
  }

  @override
  void dispose() {
    for (final shown in _shown) {
      shown.controller.dispose();
    }
    _row.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSending = context.select(
      (DmComposerCubit cubit) => cubit.state.isSending,
    );
    return BlocListener<DmComposerCubit, DmComposerState>(
      listenWhen: (previous, current) =>
          previous.attachments != current.attachments ||
          previous.isSending != current.isSending,
      listener: (_, state) => _sync(state),
      child: SizeTransition(
        sizeFactor: _row,
        alignment: AlignmentDirectional.bottomStart,
        child: _shown.isEmpty
            ? const SizedBox.shrink()
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsetsDirectional.only(
                  start: 12,
                  bottom: 10,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final shown in _shown)
                      _AnimatedTile(
                        key: ValueKey(shown.attachment.id),
                        shown: shown,
                        onRemove: isSending || shown.leaving
                            ? null
                            : () => context.read<DmComposerCubit>().remove(
                                shown.attachment.id,
                              ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }
}

/// An attachment in the row, and how far it is in or out of it.
class _Shown {
  _Shown(this.attachment, this.controller);

  DmComposerAttachment attachment;
  final AnimationController controller;

  /// The picture's place on screen, where a sent attachment's flight starts.
  final GlobalKey pictureKey = GlobalKey();

  /// It left the field and is on its way out of the row.
  bool leaving = false;

  /// It left to be sent, so its picture flies and its place only closes.
  bool sent = false;
}

/// A tile that grows into the row as it is added, and shrinks and fades out
/// as it is taken out. A sent one is gone from its place at once, its picture
/// already flying, and only its gap closes.
class _AnimatedTile extends StatelessWidget {
  const _AnimatedTile({required this.shown, required this.onRemove, super.key});

  final _Shown shown;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final curved = CurvedAnimation(
      parent: shown.controller,
      curve: Curves.easeOutCubic,
    );
    final tile = _AttachmentTile(
      attachment: shown.attachment,
      pictureKey: shown.pictureKey,
      onRemove: onRemove,
    );
    return SizeTransition(
      axis: Axis.horizontal,
      alignment: AlignmentDirectional.centerStart,
      sizeFactor: curved,
      child: shown.sent
          ? Opacity(opacity: 0, child: tile)
          : FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.6, end: 1).animate(curved),
                child: tile,
              ),
            ),
    );
  }
}

/// One waiting attachment: its picture, a badge for a draft, and the X that
/// takes it out of the field. A sticker is drawn on its own, without a frame.
class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.pictureKey,
    required this.onRemove,
  });

  final DmComposerAttachment attachment;

  /// Marks the picture, where a flight to the thread starts.
  final GlobalKey pictureKey;

  /// The corner radius of a video's or draft's thumbnail.
  static const double thumbnailRadius = 8;

  /// Null while the attachments are being sent.
  final VoidCallback? onRemove;

  static const double _width = 64;
  static const double _height = 91;

  /// The X's tap area, centred on the thumbnail's top end corner, reaches
  /// this far past the thumbnail, so the tile makes room for it.
  static const double _overhang = 22;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = switch (attachment) {
      DmComposerClip() => l10n.dmClipBadge,
      DmComposerGalleryVideo() => l10n.dmComposerAttachmentVideo,
      DmComposerDraft() => l10n.dmComposerAttachmentDraft,
      DmComposerSticker(:final sticker) => l10n.dmStickerLabel(
        sticker.description.resolve(
          Localizations.localeOf(context).languageCode,
        ),
      ),
    };
    return SizedBox(
      width: _width + _overhang,
      height: _height + _overhang,
      child: Stack(
        children: [
          PositionedDirectional(
            start: 0,
            top: _overhang,
            width: _width,
            height: _height,
            child: Semantics(
              image: true,
              label: label,
              child: KeyedSubtree(
                key: pictureKey,
                child: attachment is DmComposerSticker
                    ? _AttachmentPicture(attachment: attachment)
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(thumbnailRadius),
                        child: _AttachmentPicture(attachment: attachment),
                      ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            top: 0,
            child: _RemoveButton(onPressed: onRemove),
          ),
        ],
      ),
    );
  }
}

/// What an attachment looks like, in the row and on its way to the thread:
/// a sticker on its own, or a thumbnail, with a badge for a draft.
class _AttachmentPicture extends StatelessWidget {
  const _AttachmentPicture({required this.attachment});

  final DmComposerAttachment attachment;

  @override
  Widget build(BuildContext context) {
    return switch (attachment) {
      DmComposerSticker(:final sticker) => Image.asset(
        sticker.assetPath!,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      ),
      _ => Stack(
        fit: StackFit.expand,
        children: [
          _Thumbnail(attachment: attachment),
          if (attachment is DmComposerDraft)
            const PositionedDirectional(
              start: 6,
              bottom: 6,
              child: _DraftBadge(),
            ),
        ],
      ),
    };
  }
}

/// The attachment's picture, or an icon until there is one.
class _Thumbnail extends StatelessWidget {
  const _Thumbnail({required this.attachment});

  final DmComposerAttachment attachment;

  @override
  Widget build(BuildContext context) {
    final placeholder = ColoredBox(
      color: context.vineColors.surfaceContainerHigh,
      child: Center(
        child: DivineIcon(
          icon: DivineIconName.filmSlate,
          color: context.vineColors.secondaryText,
          size: 20,
        ),
      ),
    );
    final path = switch (attachment) {
      DmComposerClip(:final clip) => clip.thumbnailPath,
      DmComposerDraft(:final draft) => draft.coverThumbnailPath,
      DmComposerGalleryVideo() || DmComposerSticker() => null,
    };
    if (attachment case DmComposerGalleryVideo(:final frame?)) {
      return Image.memory(frame, fit: BoxFit.cover, excludeFromSemantics: true);
    }
    if (path == null) return placeholder;
    return ClipThumbnailImage(
      path: path,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
      placeholder: placeholder,
    );
  }
}

/// Marks a draft among the attachments: it goes out as an editable project.
class _DraftBadge extends StatelessWidget {
  const _DraftBadge();

  @override
  Widget build(BuildContext context) {
    // Drawn over the thumbnail, so fixed media chrome rather than palette.
    return const DecoratedBox(
      decoration: BoxDecoration(
        color: VineTheme.scrim56,
        borderRadius: BorderRadius.all(Radius.circular(6)),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        child: DivineIcon(
          icon: DivineIconName.videoDraft,
          color: VineTheme.whiteText,
          size: 16,
        ),
      ),
    );
  }
}

/// The small white X on a thumbnail's corner, with a 48 px tap area.
class _RemoveButton extends StatelessWidget {
  const _RemoveButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: context.l10n.dmPendingVideoRemove,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onPressed,
        child: SizedBox.square(
          dimension: 48,
          child: Center(
            // Over the thumbnail, so fixed media chrome rather than palette.
            child: Opacity(
              opacity: onPressed == null ? 0.5 : 1,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  color: VineTheme.whiteText,
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                ),
                child: SizedBox.square(
                  dimension: 20,
                  child: Center(
                    child: DivineIcon(
                      icon: DivineIconName.x,
                      color: VineTheme.backgroundColor,
                      size: 16,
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
