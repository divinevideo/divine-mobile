// ABOUTME: Manual TikTok review inside the existing crosspost picker.
// ABOUTME: Only an explicit submit returns consent to the pending submission.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_crosspost/tiktok_review_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/screens/comments/widgets/video_comment_player.dart';
import 'package:url_launcher/url_launcher.dart';

class TikTokReviewSheet extends StatelessWidget {
  const TikTokReviewSheet({required this.destinations, super.key});

  final List<String> destinations;

  @override
  Widget build(BuildContext context) =>
      BlocBuilder<TikTokReviewCubit, TikTokReviewState>(
        builder: (context, state) {
          final review = state.review;
          if (review != null) {
            return _ReviewForm(
              review: review,
              draft: state.draft,
              destinations: destinations,
            );
          }
          return Padding(
            padding: const EdgeInsets.all(24),
            child: state.failed
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(context.l10n.tiktokPreviewError),
                      DivineButton(
                        label: context.l10n.commonRetry,
                        onPressed: context.read<TikTokReviewCubit>().load,
                      ),
                    ],
                  )
                : const Center(child: DivineCircularProgressIndicator()),
          );
        },
      );
}

class _ReviewForm extends StatefulWidget {
  const _ReviewForm({
    required this.review,
    required this.draft,
    required this.destinations,
  });
  final TikTokReview review;
  final String? draft;
  final List<String> destinations;

  @override
  State<_ReviewForm> createState() => _ReviewFormState();
}

class _ReviewFormState extends State<_ReviewForm> {
  late final _caption = TextEditingController(
    text: widget.draft ?? widget.review.caption,
  );
  String? _visibility;
  bool _comment = false;
  bool _duet = false;
  bool _stitch = false;
  bool _commercial = false;
  bool _own = false;
  bool _other = false;
  bool _agreed = false;
  bool _busy = false;
  late bool _hasDraft = widget.draft != null;
  String? _message;

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  Future<void> _save({bool discard = false}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final saved = await context.read<TikTokReviewCubit>().save(
      discard ? null : _caption.text,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!saved) {
        _message = context.l10n.crosspostFailedGeneric;
        return;
      }
      _hasDraft = !discard;
      _agreed = false;
      _message = discard ? null : context.l10n.tiktokSaved;
      if (discard) _caption.text = widget.review.caption;
    });
  }

  Future<void> _policy(String path) async {
    try {
      if (await launchUrl(Uri.https('www.tiktok.com', path))) return;
    } on Exception {
      // A missing browser and a rejected launch share the same recovery UI.
    }
    if (mounted) setState(() => _message = context.l10n.crosspostFailedGeneric);
  }

  @override
  Widget build(BuildContext context) {
    final review = widget.review;
    final creator = review.creator;
    final l = context.l10n;
    final labels = {
      'PUBLIC_TO_EVERYONE': l.tiktokEveryone,
      'MUTUAL_FOLLOW_FRIENDS': l.tiktokFriends,
      'FOLLOWER_OF_CREATOR': l.tiktokFollowers,
      'SELF_ONLY': l.tiktokOnlyMe,
    };
    final canBrand = _visibility == null
        ? review.privacyLevels.any(TikTokReview.brandedPrivacy.contains)
        : TikTokReview.brandedPrivacy.contains(_visibility);
    final confirmation = review.confirm(
      text: _caption.text,
      visibility: _visibility,
      agreed: _agreed,
      comment: _comment,
      duet: _duet,
      stitch: _stitch,
      commercial: _commercial,
      ownBrand: _own,
      otherBrand: _other,
    );
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.viewInsetsOf(context).bottom + 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            "${creator['creator_nickname']} (@${creator['creator_username']})",
            style: VineTheme.bodyLargeFont(color: context.vineColors.onSurface),
          ),
          if (widget.destinations.length > 1)
            Text(widget.destinations.join(' · ')),
          const SizedBox(height: 12),
          Center(
            child: SizedBox(
              height: 232,
              child: VideoCommentPlayer(videoUrl: review.mediaUrl),
            ),
          ),
          TextFormField(
            controller: _caption,
            enabled: !_busy,
            minLines: 2,
            maxLines: 6,
            decoration: InputDecoration(
              labelText: l.tiktokCaption,
              counterText: '${_caption.text.length} / 2200',
            ),
            onChanged: (_) => setState(() {
              _message = null;
              _agreed = false;
            }),
          ),
          Wrap(
            children: [
              DivineButton(
                type: DivineButtonType.link,
                onPressed: _busy ? null : _save,
                label: l.tiktokSave,
              ),
              if (_hasDraft)
                DivineButton(
                  type: DivineButtonType.link,
                  onPressed: _busy ? null : () => _save(discard: true),
                  label: l.tiktokDiscard,
                ),
            ],
          ),
          if (_message != null)
            Semantics(liveRegion: true, child: Text(_message!)),
          DropdownMenu<String>(
            selectOnly: true,
            expandedInsets: EdgeInsets.zero,
            initialSelection: _visibility,
            hintText: l.tiktokVisibility,
            dropdownMenuEntries: [
              for (final level in review.privacyLevels)
                DropdownMenuEntry<String>(
                  value: level,
                  label: labels[level]!,
                  enabled:
                      !_other || TikTokReview.brandedPrivacy.contains(level),
                  labelWidget:
                      _other && !TikTokReview.brandedPrivacy.contains(level)
                      ? Tooltip(
                          message: l.tiktokBrandedVisibility,
                          child: Text(labels[level]!),
                        )
                      : null,
                ),
            ],
            onSelected: (level) => setState(() {
              _visibility = level;
              _agreed = false;
            }),
          ),
          _Check(
            l.tiktokComments,
            _comment,
            creator['comment_disabled'] == true
                ? null
                : (v) => setState(() => _comment = v),
          ),
          _Check(
            l.tiktokDuet,
            _duet,
            creator['duet_disabled'] == true
                ? null
                : (v) => setState(() => _duet = v),
          ),
          _Check(
            l.tiktokStitch,
            _stitch,
            creator['stitch_disabled'] == true
                ? null
                : (v) => setState(() => _stitch = v),
          ),
          _Check(
            l.tiktokCommercial,
            _commercial,
            (v) => setState(() {
              _commercial = v;
              _agreed = false;
              if (!v) {
                _own = false;
                _other = false;
              }
            }),
          ),
          if (_commercial) ...[
            Text(l.tiktokDisclosure),
            _Check(
              l.tiktokOwnBrand,
              _own,
              (v) => setState(() {
                _own = v;
                _agreed = false;
              }),
            ),
            _Check(
              l.tiktokOtherBrand,
              _other,
              canBrand
                  ? (v) => setState(() {
                      _other = v;
                      _agreed = false;
                    })
                  : null,
            ),
            if (!canBrand) Text(l.tiktokBrandedVisibility),
            if (_other || _own)
              Text(_other ? l.tiktokPartnership : l.tiktokPromotion),
          ],
          Wrap(
            children: [
              DivineButton(
                type: DivineButtonType.link,
                onPressed: () =>
                    _policy('/legal/page/global/music-usage-confirmation/en'),
                label: l.tiktokMusic,
              ),
              if (_other)
                DivineButton(
                  type: DivineButtonType.link,
                  onPressed: () => _policy('/legal/page/global/bc-policy/en'),
                  label: l.tiktokPolicy,
                ),
            ],
          ),
          _Check(
            _other ? l.tiktokAgreeBranded : l.tiktokAgree,
            _agreed,
            (v) => setState(() => _agreed = v),
          ),
          DivineButton(
            label: widget.destinations.length > 1
                ? l.tiktokPostOthers
                : l.tiktokPost,
            expanded: true,
            onPressed: _busy || confirmation == null
                ? null
                : () {
                    if (_busy) return;
                    _busy = true;
                    Navigator.of(context).pop(confirmation);
                  },
          ),
          DivineButton(
            type: DivineButtonType.link,
            onPressed: () => Navigator.of(context).pop(),
            label: l.commonCancel,
          ),
        ],
      ),
    );
  }
}

class _Check extends StatelessWidget {
  const _Check(this.label, this.value, this.onChange);
  final String label;
  final bool value;
  final ValueChanged<bool>? onChange;
  @override
  Widget build(BuildContext context) => CheckboxListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    value: value,
    controlAffinity: ListTileControlAffinity.leading,
    onChanged: onChange == null ? null : (next) => onChange!(next ?? false),
  );
}
