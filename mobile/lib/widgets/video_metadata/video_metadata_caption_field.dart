import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/caption_mentions/caption_mentions_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/mentions/mention_text_editing.dart';
import 'package:openvine/models/caption_mention.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/widgets/mentions/mention_overlay.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_text_field_row.dart';

/// Caption input with `@` mention autocomplete.
///
/// The picker is what makes a mention reliable: it records the pubkey the
/// author chose, so publishing tags that account even when the typed name is
/// ambiguous or the handle carries characters the text scanner would have to
/// guess at.
class VideoMetadataCaptionField extends ConsumerStatefulWidget {
  const VideoMetadataCaptionField({
    required this.controller,
    required this.focusNode,
    this.onSeriesPartChanged,
    super.key,
  });

  final TextEditingController controller;
  final FocusNode focusNode;

  /// Later episodes have their own caption. Only the post's description
  /// stores mention ranges, so this callback bypasses its mention picker.
  final ValueChanged<String>? onSeriesPartChanged;

  @override
  ConsumerState<VideoMetadataCaptionField> createState() =>
      _VideoMetadataCaptionFieldState();
}

class _VideoMetadataCaptionFieldState
    extends ConsumerState<VideoMetadataCaptionField> {
  // The repositories are read per search rather than captured here. That keeps
  // the cubit from holding a previous account's instances after a switch (so
  // no identity key is needed), and keeps a caption field renderable on a
  // screen where the repository layer is not reachable — every sibling input
  // in this form reads its repository on interaction too.
  late final CaptionMentionsCubit _cubit = CaptionMentionsCubit(
    profileRepositoryOf: () => ref.read(profileRepositoryProvider),
    candidatePubkeys: () => ref.read(followRepositoryProvider).followingPubkeys,
  );

  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_handleFocusChange);
  }

  @override
  void didUpdateWidget(covariant VideoMetadataCaptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onSeriesPartChanged == null &&
        widget.onSeriesPartChanged != null) {
      _cubit.clear();
    }
    if (oldWidget.focusNode == widget.focusNode) return;
    oldWidget.focusNode.removeListener(_handleFocusChange);
    widget.focusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (!widget.focusNode.hasFocus) _cubit.clear();
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_handleFocusChange);
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CaptionMentionsCubit>.value(
      value: _cubit,
      child: _CaptionFieldView(
        controller: widget.controller,
        focusNode: widget.focusNode,
        onSeriesPartChanged: widget.onSeriesPartChanged,
      ),
    );
  }
}

class _CaptionFieldView extends ConsumerWidget {
  const _CaptionFieldView({
    required this.controller,
    required this.focusNode,
    required this.onSeriesPartChanged,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String>? onSeriesPartChanged;

  void _onChanged(BuildContext context, WidgetRef ref, String value) {
    ref.read(videoEditorProvider.notifier).updateMetadata(description: value);
    unawaited(
      context.read<CaptionMentionsCubit>().search(
        activeMentionQuery(value, controller.selection.baseOffset),
      ),
    );
  }

  MentionInsertion? _allowedInsertion(WidgetRef ref, String displayName) {
    final insertion = applyMentionSelection(
      text: controller.text,
      cursor: controller.selection.baseOffset,
      display: displayName,
    );
    if (insertion == null) return null;
    final fits = ref
        .read(videoEditorProvider.notifier)
        .fitsMetadataLimit(description: insertion.text);
    return fits ? insertion : null;
  }

  void _onSuggestionSelected(
    BuildContext context,
    WidgetRef ref,
    String pubkey,
    String displayName,
  ) {
    final insertion = _allowedInsertion(ref, displayName);
    if (insertion == null) return;

    final notifier = ref.read(videoEditorProvider.notifier);
    notifier.updateMetadata(description: insertion.text);
    if (ref.read(videoEditorProvider).metadataLimitReached) {
      return;
    }

    controller.text = insertion.text;
    controller.selection = TextSelection.collapsed(offset: insertion.selection);
    notifier.recordCaptionMention(
      CaptionMention(
        display: displayName,
        pubkey: pubkey,
        start: insertion.start,
        end: insertion.end,
      ),
    );

    context.read<CaptionMentionsCubit>().clear();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      mainAxisSize: .min,
      crossAxisAlignment: .stretch,
      children: [
        VideoMetadataTextFieldRow(
          icon: .textAlignLeft,
          focusNode: focusNode,
          child: DivineTextField(
            controller: controller,
            labelText: context.l10n.videoMetadataDescriptionLabel,
            focusNode: focusNode,
            keyboardType: .multiline,
            textInputAction: .newline,
            primaryWhenFilled: true,
            minLines: 1,
            maxLines: 10,
            onChanged:
                onSeriesPartChanged ??
                (value) => _onChanged(context, ref, value),
          ),
        ),
        if (onSeriesPartChanged == null)
          _CaptionMentionSuggestions(
            controller: controller,
            canSelect: (displayName) =>
                _allowedInsertion(ref, displayName) != null,
            onSelect: (pubkey, displayName) =>
                _onSuggestionSelected(context, ref, pubkey, displayName),
          ),
      ],
    );
  }
}

/// Suggestion list, rendered inline under the caption rather than floating.
///
/// The metadata form scrolls, so an overlay anchored to the field would drift
/// away from it; an inline list stays put and pushes the fields below down.
class _CaptionMentionSuggestions extends StatelessWidget {
  const _CaptionMentionSuggestions({
    required this.controller,
    required this.canSelect,
    required this.onSelect,
  });

  final TextEditingController controller;
  final bool Function(String displayName) canSelect;
  final void Function(String pubkey, String displayName) onSelect;

  @override
  Widget build(BuildContext context) {
    final suggestions = context.select(
      (CaptionMentionsCubit cubit) => cubit.state.suggestions,
    );
    if (suggestions.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      // Text outside the query can change the byte budget while the
      // suggestions stay the same.
      child: ValueListenableBuilder(
        valueListenable: controller,
        builder: (context, value, child) => MentionOverlay(
          suggestions: suggestions,
          canSelect: canSelect,
          onSelect: onSelect,
        ),
      ),
    );
  }
}
