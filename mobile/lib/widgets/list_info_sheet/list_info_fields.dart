// ABOUTME: The filled name, description and episode tags inputs shared by
// ABOUTME: the list info sheets, styled to the design's input cards.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_tags_selector.dart';

/// Corner radius of the form's input cards.
const double _fieldRadius = 24;

/// Space between an input card's edge and its text.
const EdgeInsets _fieldPadding = EdgeInsets.symmetric(
  horizontal: 20,
  vertical: 16,
);

/// Most lines the description shows before it scrolls.
const int _descriptionMaxLines = 4;

/// The list name input, first in the form's focus chain.
class ListNameField extends StatelessWidget {
  /// Creates the name input.
  const ListNameField({
    required this.controller,
    required this.onChanged,
    this.enabled = true,
    this.labelText,
    this.autofocus = false,
    super.key,
  });

  /// Holds the typed name.
  final TextEditingController controller;

  /// Called with the name as typed.
  final ValueChanged<String> onChanged;

  /// Whether the field takes input.
  final bool enabled;

  /// The field's label; [AppLocalizations.listNameLabel] when null.
  final String? labelText;

  /// Whether the field takes focus as soon as it shows.
  final bool autofocus;

  @override
  Widget build(BuildContext context) {
    return DivineTextField(
      controller: controller,
      labelText: labelText ?? context.l10n.listNameLabel,
      autofocus: autofocus,
      filled: true,
      fillColor: context.vineColors.surfaceContainer,
      fillBorderRadius: _fieldRadius,
      contentPadding: _fieldPadding,
      enabled: enabled,
      textCapitalization: TextCapitalization.words,
      // Focus moves on to the description, which is where the chain ends: a
      // multiline field keeps its return key for line breaks.
      textInputAction: TextInputAction.next,
      onChanged: onChanged,
    );
  }
}

/// The optional description input, last in the form.
class ListDescriptionField extends StatelessWidget {
  /// Creates the description input.
  const ListDescriptionField({
    required this.controller,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// Holds the typed description.
  final TextEditingController controller;

  /// Called with the description as typed.
  final ValueChanged<String> onChanged;

  /// Whether the field takes input.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return DivineTextField(
      controller: controller,
      labelText: context.l10n.listDescriptionLabel,
      filled: true,
      fillColor: context.vineColors.surfaceContainer,
      fillBorderRadius: _fieldRadius,
      contentPadding: _fieldPadding,
      enabled: enabled,
      keyboardType: TextInputType.multiline,
      textInputAction: TextInputAction.newline,
      minLines: 1,
      maxLines: _descriptionMaxLines,
      onChanged: onChanged,
    );
  }
}

/// The tags every new episode of a series starts with. Tapping it opens the
/// tags picker.
class ListEpisodeTagsField extends StatefulWidget {
  /// Creates the episode tags input.
  const ListEpisodeTagsField({
    required this.tags,
    required this.onChanged,
    this.enabled = true,
    super.key,
  });

  /// The tags new episodes start with.
  final List<String> tags;

  /// Called with the tags picked.
  final ValueChanged<List<String>> onChanged;

  /// Whether the field takes input.
  final bool enabled;

  @override
  State<ListEpisodeTagsField> createState() => _ListEpisodeTagsFieldState();
}

class _ListEpisodeTagsFieldState extends State<ListEpisodeTagsField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.tags.join(', '),
  );

  @override
  void didUpdateWidget(ListEpisodeTagsField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _controller.text = widget.tags.join(', ');
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    FocusManager.instance.primaryFocus?.unfocus();
    final picked = await showVideoMetadataTagsSelector(
      context,
      initialTags: widget.tags.toSet(),
    );
    if (picked == null || !mounted) return;
    widget.onChanged(picked.toList());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: l10n.videoSeriesEpisodeTagsLabel,
      value: _controller.text,
      hint: l10n.videoSeriesEpisodeTagsHelper,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.enabled ? _pick : null,
        child: ExcludeSemantics(
          child: IgnorePointer(
            child: DivineTextField(
              controller: _controller,
              labelText: l10n.videoSeriesEpisodeTagsLabel,
              helperText: l10n.videoSeriesEpisodeTagsHelper,
              helperMaxLines: 3,
              readOnly: true,
              canRequestFocus: false,
              primaryWhenFilled: true,
              filled: true,
              fillColor: context.vineColors.surfaceContainer,
              fillBorderRadius: _fieldRadius,
              contentPadding: _fieldPadding,
              enabled: widget.enabled,
              // Centered, or the decorator's 48 dp slot stretches the icon.
              suffixIcon: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: DivineIcon(
                  icon: DivineIconName.caretDown,
                  color: context.vineColors.accentPositive,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
