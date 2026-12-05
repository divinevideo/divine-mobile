// ABOUTME: Text input bar for composing and sending messages.
// ABOUTME: Matches Figma "commenting v2" component with send button.
// ABOUTME: Selection context menu adds wrap/unwrap actions for inline
// ABOUTME: markdown (bold / italic / strike / code) — #4621.
// ABOUTME: Can offer an emoji panel that takes the keyboard's place in turn.

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_emoji_panel.dart';

/// Markdown delimiters the selection toolbar can wrap selected text
/// with. Kept package-private so the bar's tests can target the
/// individual handlers by delimiter.
@visibleForTesting
const String boldDelimiter = '**';
@visibleForTesting
const String italicDelimiter = '_';
@visibleForTesting
const String strikeDelimiter = '~~';
@visibleForTesting
const String codeDelimiter = '`';

/// Longest message the composer accepts, in characters.
///
/// This is an affordance, not the correctness bound. `maxLength` truncates by
/// grapheme cluster, and one cluster can be many bytes — a ZWJ emoji sequence
/// runs past 25 — so a character limit cannot bound the UTF-8 size that NIP-44
/// actually constrains. `maxDmRumorBytes` in `dm_repository` is what guarantees
/// the send can be built, and it bounds the serialized rumor so tags count too;
/// this stops the ordinary long paste at the keyboard instead of letting it
/// fail after the fact (#7331).
@visibleForTesting
const int dmComposerMaxCharacters = 10000;

/// How close to [dmComposerMaxCharacters] the counter starts showing.
///
/// A chat composer with a permanent counter reads as a form, and the number is
/// noise until it is nearly actionable.
@visibleForTesting
const int dmComposerCounterThreshold = 500;

/// Hides the character counter until the message is within
/// [dmComposerCounterThreshold] of the limit.
///
/// A builder is Flutter's own contract for `TextField.buildCounter`, and
/// returning `null` is how the counter is hidden — the widget itself is a
/// class, per the widgets-over-methods rule.
Widget? _buildCounter(
  BuildContext context, {
  required int currentLength,
  required int? maxLength,
  required bool isFocused,
}) {
  if (maxLength == null) return null;
  final remaining = maxLength - currentLength;
  if (remaining > dmComposerCounterThreshold) return null;
  return _RemainingCounter(remaining: remaining);
}

/// Message input bar at the bottom of the conversation screen.
///
/// Features a text field with surfaceContainer background, 20px radius,
/// and a green send button that appears when text is entered.
class MessageInputBar extends StatefulWidget {
  const MessageInputBar({
    required this.onSend,
    this.controller,
    this.enabled = true,
    this.clearOnSend = true,
    this.textCapitalization = TextCapitalization.none,
    this.onAttach,
    this.showEmojiPicker = false,
    super.key,
  });

  final ValueChanged<String> onSend;

  /// Disables composition while a conversation is unavailable or sending.
  final bool enabled;

  /// False when the caller clears its controller after durable acceptance.
  final bool clearOnSend;

  /// Keyboard capitalization policy for the hosting conversation.
  final TextCapitalization textCapitalization;

  /// Invoked when the user taps the attach affordance.
  ///
  /// The button is not rendered when this is `null`.
  final VoidCallback? onAttach;

  /// Whether the bar offers an emoji panel, which takes the keyboard's place
  /// below it while it is open.
  final bool showEmojiPicker;

  /// Optional externally-owned controller.
  ///
  /// By default the bar clears when [onSend] fires, before any outcome is
  /// known. A caller that can learn the send was refused — an oversized rumor
  /// leaves no queue row and so no failed bubble (#7331) — passes its own
  /// controller so it can put the text back rather than lose it, or sets
  /// [clearOnSend] to false and clears after acceptance.
  final TextEditingController? controller;

  @override
  State<MessageInputBar> createState() => _MessageInputBarState();
}

class _MessageInputBarState extends State<MessageInputBar>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  /// A bottom inset above this is the keyboard rather than a toolbar or a
  /// rounding error.
  static const double _keyboardThreshold = 100;

  /// Share of the screen height the emoji panel takes before the keyboard's
  /// own height is known.
  static const double _panelScreenShare = 0.4;

  /// How long the emoji panel takes to slide in or out where no keyboard is
  /// moving with it.
  static const Duration _panelDuration = Duration(milliseconds: 250);

  /// How long the keyboard inset has to stay put to count as settled.
  static const Duration _keyboardSettleDelay = Duration(milliseconds: 150);

  /// How long the keyboard may take to start rising once asked for, before
  /// the emoji panel gives its room back without it, as with a hardware
  /// keyboard.
  static const Duration _keyboardArrivalTimeout = Duration(milliseconds: 400);

  TextEditingController? _internalController;
  final _focusNode = FocusNode(debugLabel: 'MessageInputBar');
  bool _hasText = false;

  /// Whether the emoji panel stands in for the keyboard.
  bool _emojiOpen = false;

  /// Whether the keyboard was asked back over the emoji panel, which keeps
  /// its room until the keyboard has risen into it.
  bool _awaitingKeyboard = false;

  /// Height of the emoji panel: the keyboard's, once it has been seen.
  double _panelHeight = 0;

  /// The keyboard's height when it last came to rest.
  double? _keyboardHeight;

  /// The keyboard's inset right now. Read from the view, because the
  /// scaffold above this bar takes it out of the bar's [MediaQuery].
  double _keyboardInset = 0;

  /// The bottom of the screen the system keeps clear, such as the home
  /// indicator, whatever the keyboard is doing.
  double _systemBottomInset = 0;

  /// Fires once the keyboard has stopped moving.
  Timer? _keyboardSettle;

  /// How much of [_panelHeight] the emoji panel claims below the bar.
  late final AnimationController _panelController = AnimationController(
    vsync: this,
    duration: _panelDuration,
  );
  late final Animation<double> _panel = CurvedAnimation(
    parent: _panelController,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );

  TextEditingController get _controller =>
      widget.controller ?? (_internalController ??= TextEditingController());

  /// Whether this platform shows an on-screen keyboard, which the emoji panel
  /// then takes the place of. Elsewhere the panel opens below the bar and
  /// the field keeps taking typed text.
  static bool get _hasSoftKeyboard =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _panelController.addStatusListener(_onPanelStatusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readViewInsets();
  }

  @override
  void didUpdateWidget(MessageInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.showEmojiPicker && (_emojiOpen || _awaitingKeyboard)) {
      _closeEmojiPanel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyboardSettle?.cancel();
    _panelController.dispose();
    _focusNode
      ..removeListener(_onFocusChanged)
      ..dispose();
    // Only the internally-created controller is ours to dispose; an external
    // one outlives this widget.
    _controller.removeListener(_onTextChanged);
    _internalController?.dispose();
    super.dispose();
  }

  /// Reads the keyboard and system insets from the view; true when the
  /// keyboard inset changed.
  bool _readViewInsets() {
    final view = View.of(context);
    final ratio = view.devicePixelRatio;
    _systemBottomInset = view.viewPadding.bottom / ratio;
    final inset = view.viewInsets.bottom / ratio;
    if (inset == _keyboardInset) return false;
    _keyboardInset = inset;
    return true;
  }

  @override
  void didChangeMetrics() {
    if (!mounted || !_readViewInsets()) return;
    // Only the emoji panel's room depends on the inset; without it the
    // scaffold already moves the bar with the keyboard.
    if (_panelController.value > 0) setState(() {});
    if (_awaitingKeyboard && _keyboardInset >= _panelHeight) {
      // The keyboard now covers all the room the panel kept for it.
      _finishKeyboardReturn(animate: false);
      return;
    }
    _keyboardSettle?.cancel();
    _keyboardSettle = Timer(_keyboardSettleDelay, _onKeyboardSettled);
  }

  void _onKeyboardSettled() {
    if (!mounted) return;
    if (!_emojiOpen && _keyboardInset > _keyboardThreshold) {
      _keyboardHeight = _keyboardInset;
    }
    // A keyboard shorter than the panel, or none at all: give the rest back.
    if (_awaitingKeyboard) _finishKeyboardReturn(animate: true);
  }

  void _finishKeyboardReturn({required bool animate}) {
    _keyboardSettle?.cancel();
    setState(() => _awaitingKeyboard = false);
    if (animate && !MediaQuery.disableAnimationsOf(context)) {
      _panelController.reverse();
    } else {
      _panelController.value = 0;
    }
  }

  /// Takes the emoji panel out of the tree once it has slid fully away.
  void _onPanelStatusChanged(AnimationStatus status) {
    if (status.isDismissed && mounted) setState(() {});
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  void _onFocusChanged() {
    // Tapping outside the bar or opening a sheet takes focus away: the panel
    // leaves with it, as the keyboard does.
    if (!_focusNode.hasFocus && (_emojiOpen || _awaitingKeyboard)) {
      _closeEmojiPanel();
    }
  }

  void _toggleEmojiPanel() => _emojiOpen ? _showKeyboard() : _showEmojiPanel();

  void _showEmojiPanel() {
    _keyboardSettle?.cancel();
    _readViewInsets();
    final keyboardShown = _keyboardInset > _keyboardThreshold;
    final screenHeight = MediaQuery.sizeOf(context).height;
    setState(() {
      _emojiOpen = true;
      _awaitingKeyboard = false;
      // Over an open keyboard the panel takes exactly its room, so the bar
      // stays where it is while the keyboard slides away beneath the panel.
      _panelHeight = keyboardShown
          ? _keyboardInset
          : _keyboardHeight ?? screenHeight * _panelScreenShare;
    });
    if (keyboardShown || MediaQuery.disableAnimationsOf(context)) {
      _panelController.value = 1;
    } else {
      _panelController.forward();
    }
    // Focus keeps the cursor, which is where a picked emoji goes. The field
    // is read-only while the panel is open, so no keyboard comes up.
    if (!_focusNode.hasFocus) _focusNode.requestFocus();
  }

  void _showKeyboard() {
    if (!_emojiOpen) return;
    if (!_hasSoftKeyboard) {
      _closeEmojiPanel();
      return;
    }
    setState(() {
      _emojiOpen = false;
      _awaitingKeyboard = _panelController.value > 0;
    });
    // Leaving read-only reopens the input connection, which shows the
    // keyboard; it rises over the panel, which keeps its room until then.
    if (!_focusNode.hasFocus) _focusNode.requestFocus();
    if (_awaitingKeyboard) {
      _keyboardSettle?.cancel();
      _keyboardSettle = Timer(_keyboardArrivalTimeout, _onKeyboardSettled);
    }
  }

  void _closeEmojiPanel() {
    _keyboardSettle?.cancel();
    setState(() {
      _emojiOpen = false;
      _awaitingKeyboard = false;
    });
    if (MediaQuery.disableAnimationsOf(context)) {
      _panelController.value = 0;
    } else {
      _panelController.reverse();
    }
  }

  void _handleSend() {
    if (!widget.enabled) return;
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    widget.onSend(text);
    if (widget.clearOnSend) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final panelActive =
        _emojiOpen || _awaitingKeyboard || _panelController.value > 0;
    return PopScope(
      // Back closes the panel first, as it would the keyboard. iOS keeps its
      // edge swipe: that gesture is for leaving the chat.
      canPop: !_emojiOpen || defaultTargetPlatform == TargetPlatform.iOS,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emojiOpen) _closeEmojiPanel();
      },
      child: ColoredBox(
        color: context.vineColors.surface,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: SafeArea(
                top: false,
                bottom: false,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  decoration: BoxDecoration(
                    color: context.vineColors.surfaceContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    // Anchor send button to pill bottom as the field grows.
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (widget.showEmojiPicker)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 4,
                            bottom: 4,
                          ),
                          child: _EmojiToggleButton(
                            emojiOpen: _emojiOpen,
                            onPressed: widget.enabled
                                ? _toggleEmojiPanel
                                : null,
                          ),
                        ),
                      // Text input
                      Expanded(
                        // Field honours font scaling (#4620): no
                        // withNoTextScaling.
                        child: TextField(
                          controller: _controller,
                          focusNode: _focusNode,
                          enabled: widget.enabled,
                          // Read-only keeps the keyboard down while the emoji
                          // panel stands in for it; the cursor stays.
                          readOnly: _emojiOpen && _hasSoftKeyboard,
                          showCursor: true,
                          onTap: _emojiOpen ? _showKeyboard : null,
                          style: VineTheme.bodyLargeFont(
                            color: context.vineColors.primaryText,
                          ),
                          cursorColor: context.vineColors.accentPositive,
                          keyboardType: TextInputType.multiline,
                          textCapitalization: widget.textCapitalization,
                          // Return = newline; send via button only (#4620).
                          textInputAction: TextInputAction.newline,
                          minLines: 1,
                          maxLines: 5,
                          maxLength: dmComposerMaxCharacters,
                          buildCounter: _buildCounter,
                          contextMenuBuilder: _buildContextMenu,
                          decoration: InputDecoration(
                            hintText: context.l10n.dmMessageInputHint,
                            hintStyle: VineTheme.bodyLargeFont(
                              color: context.vineColors.onSurfaceMuted,
                            ),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                          ),
                        ),
                      ),
                      if (widget.onAttach != null)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(
                            end: 4,
                            bottom: 4,
                          ),
                          child: SizedBox.square(
                            dimension: 40,
                            child: DivineIconButton(
                              icon: DivineIconName.paperclip,
                              type: DivineIconButtonType.ghostSecondary,
                              size: DivineIconButtonSize.small,
                              onPressed: widget.onAttach,
                              semanticLabel: context.l10n.dmAttach,
                              semanticIdentifier: 'dm_attach_button',
                            ),
                          ),
                        ),
                      _SendButtonSlot(
                        visible: _hasText,
                        onPressed: widget.enabled ? _handleSend : null,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            _ComposerBottomRoom(
              panel: _panel,
              panelHeight: _panelHeight,
              keyboardInset: _keyboardInset,
              child: panelActive
                  ? ComposerEmojiPanel(
                      controller: _controller,
                      maxLength: dmComposerMaxCharacters,
                      bottomPadding: _systemBottomInset,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  /// Selection toolbar with the platform's default items (cut / copy /
  /// paste / select all) plus four markdown formatting actions when
  /// the user has a non-empty selection. Each action wraps the
  /// selection with the corresponding markdown delimiter, or unwraps
  /// it if the selection is already enclosed by that delimiter.
  Widget _buildContextMenu(
    BuildContext context,
    EditableTextState editableTextState,
  ) {
    final items = <ContextMenuButtonItem>[];
    final selection = editableTextState.textEditingValue.selection;
    if (selection.isValid && !selection.isCollapsed) {
      final l10n = context.l10n;
      items.addAll([
        ContextMenuButtonItem(
          label: l10n.dmFormatBold,
          onPressed: () => _wrapSelection(editableTextState, boldDelimiter),
        ),
        ContextMenuButtonItem(
          label: l10n.dmFormatItalic,
          onPressed: () => _wrapSelection(editableTextState, italicDelimiter),
        ),
        ContextMenuButtonItem(
          label: l10n.dmFormatStrikethrough,
          onPressed: () => _wrapSelection(editableTextState, strikeDelimiter),
        ),
        ContextMenuButtonItem(
          label: l10n.dmFormatCode,
          onPressed: () => _wrapSelection(editableTextState, codeDelimiter),
        ),
      ]);
    }
    items.addAll(editableTextState.contextMenuButtonItems);
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: editableTextState.contextMenuAnchors,
      buttonItems: items,
    );
  }

  /// Wraps the current selection in [editableTextState] with
  /// [delimiter] on both sides — or, if the selection is already
  /// surrounded by that delimiter, unwraps it. Updates the underlying
  /// controller via [EditableTextState.userUpdateTextEditingValue] so
  /// the platform's undo / redo stack tracks the change.
  void _wrapSelection(EditableTextState state, String delimiter) {
    final value = state.textEditingValue;
    final selection = value.selection;
    if (!selection.isValid || selection.isCollapsed) return;

    final text = value.text;
    final start = selection.start;
    final end = selection.end;
    final selected = text.substring(start, end);

    final before = text.substring(0, start);
    final after = text.substring(end);

    final hasDelimiterBefore =
        start >= delimiter.length &&
        text.substring(start - delimiter.length, start) == delimiter;
    final hasDelimiterAfter =
        end + delimiter.length <= text.length &&
        text.substring(end, end + delimiter.length) == delimiter;

    final TextEditingValue newValue;
    if (hasDelimiterBefore && hasDelimiterAfter) {
      // Unwrap: drop the surrounding delimiters, keep selection on
      // the original content.
      final newText =
          before.substring(0, before.length - delimiter.length) +
          selected +
          after.substring(delimiter.length);
      newValue = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start - delimiter.length,
          extentOffset: end - delimiter.length,
        ),
      );
    } else {
      // Wrap: insert delimiters around the selection, then keep the
      // (now-wrapped) text selected so a second tap can unwrap.
      final newText = '$before$delimiter$selected$delimiter$after';
      newValue = TextEditingValue(
        text: newText,
        selection: TextSelection(
          baseOffset: start + delimiter.length,
          extentOffset: end + delimiter.length,
        ),
      );
    }

    state
      ..userUpdateTextEditingValue(newValue, SelectionChangedCause.toolbar)
      ..hideToolbar();
  }
}

/// Switches between the emoji panel and the keyboard, showing the one it
/// switches to.
/// The send button, which grows in at the end of the bar while there is
/// something to send and shrinks away when the field empties, so the attach
/// button beside it slides over instead of jumping.
class _SendButtonSlot extends StatelessWidget {
  const _SendButtonSlot({required this.visible, required this.onPressed});

  /// Whether there is something to send.
  final bool visible;

  final VoidCallback? onPressed;

  static const Duration _duration = Duration(milliseconds: 200);

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // No begin: a bar that opens with text, such as a restored draft,
      // shows the button at once.
      tween: Tween<double>(end: visible ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _duration,
      curve: Curves.easeOutCubic,
      child: _SendButton(onPressed: onPressed),
      builder: (context, shown, child) {
        if (shown == 0) return const SizedBox.shrink();
        // On its way out the button can no longer be pressed or found.
        return IgnorePointer(
          ignoring: !visible,
          child: ExcludeSemantics(
            excluding: !visible,
            child: ClipRect(
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: shown,
                heightFactor: 1,
                child: Opacity(
                  opacity: shown,
                  child: Transform.scale(
                    scale: 0.6 + 0.4 * shown,
                    child: child,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The green arrow that sends the message.
class _SendButton extends StatelessWidget {
  const _SendButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the send button clear of the attach button beside it.
      padding: const EdgeInsetsDirectional.only(start: 4, end: 4, bottom: 4),
      child: Semantics(
        identifier: 'dm_message_send_button',
        button: true,
        label: context.l10n.dmMessageSendLabel,
        child: SizedBox.square(
          dimension: 40,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: VineTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: IconButton(
              onPressed: onPressed,
              padding: EdgeInsets.zero,
              icon: DivineIcon(
                icon: DivineIconName.arrowUp,
                color: context.vineColors.surface,
                size: 20,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _EmojiToggleButton extends StatelessWidget {
  const _EmojiToggleButton({required this.emojiOpen, required this.onPressed});

  final bool emojiOpen;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 40,
      child: DivineIconButton(
        icon: emojiOpen ? DivineIconName.keyboard : DivineIconName.smiley,
        type: DivineIconButtonType.ghostSecondary,
        size: DivineIconButtonSize.small,
        onPressed: onPressed,
        semanticLabel: emojiOpen
            ? context.l10n.dmComposerShowKeyboard
            : context.l10n.dmComposerShowEmoji,
        semanticIdentifier: 'dm_emoji_toggle_button',
        iconSwapTransition: DivineIconSwap.popTransition,
      ),
    );
  }
}

/// The room below the bar: the emoji panel's, and the system's bottom inset.
///
/// The panel claims [panel] of [panelHeight] measured from the screen's
/// bottom edge, so the part the keyboard already covers is not claimed twice:
/// while the keyboard slides down under an opening panel, or up over a
/// closing one, the bar stays where it is.
class _ComposerBottomRoom extends StatelessWidget {
  const _ComposerBottomRoom({
    required this.panel,
    required this.panelHeight,
    required this.keyboardInset,
    required this.child,
  });

  final Animation<double> panel;
  final double panelHeight;
  final double keyboardInset;

  /// The emoji panel, or null when it is not showing.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    // Already reduced by the keyboard, which covers that inset when it is up.
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    return AnimatedBuilder(
      animation: panel,
      child: child,
      builder: (context, panelChild) {
        final room = math.max(0, panel.value * panelHeight - keyboardInset);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (panelChild != null)
              SizedBox(
                height: room.toDouble(),
                // The panel keeps its full height and slides behind the
                // screen's edge, as a keyboard does, rather than squeezing.
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: panelHeight,
                    maxHeight: panelHeight,
                    child: panelChild,
                  ),
                ),
              ),
            SizedBox(height: math.max(0, safeBottom - room).toDouble()),
          ],
        );
      },
    );
  }
}

/// Characters left before the composer stops accepting input.
///
/// Numerals only, so it needs no ARB key and reads the same in every locale.
class _RemainingCounter extends StatelessWidget {
  const _RemainingCounter({required this.remaining});

  final int remaining;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 4, end: 4),
      child: Text(
        '$remaining',
        style: VineTheme.labelSmallFont(
          color: remaining <= 0
              ? context.vineColors.onErrorContainer
              : context.vineColors.onSurfaceMuted,
        ),
      ),
    );
  }
}
