// ABOUTME: Text input bar for composing and sending messages, after the
// ABOUTME: Figma "commenting v3" component: a row of actions under the text,
// ABOUTME: with send at its end. Selection context menu adds wrap/unwrap
// ABOUTME: actions for inline markdown (bold / italic / strike / code) — #4621.
// ABOUTME: Can offer an emoji panel that takes the keyboard's place in turn.

import 'dart:async';
import 'dart:math' as math;

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_edit_range.dart';
import 'package:openvine/screens/inbox/conversation/widgets/composer_emoji_panel.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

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

/// A button in the row of actions under the composer's text.
sealed class MessageInputAction {
  const MessageInputAction();
}

/// The emoji panel's toggle, which the bar runs itself.
final class MessageInputEmojiAction extends MessageInputAction {
  const MessageInputEmojiAction();
}

/// A button whose tap the bar's owner handles.
final class MessageInputButtonAction extends MessageInputAction {
  const MessageInputButtonAction({
    required this.icon,
    required this.semanticLabel,
    required this.semanticIdentifier,
    required this.onPressed,
  });

  final DivineIconName icon;

  /// What the button does, for screen readers.
  final String semanticLabel;

  /// Stable identifier for integration tests.
  final String semanticIdentifier;

  final VoidCallback? onPressed;
}

/// Message input bar at the bottom of the conversation screen.
///
/// A rounded field on surfaceContainer. While it has focus, or holds text or
/// [attachments], a row under the text shows the [actions] and, at its end,
/// the send button, which stays in place whether or not there is anything to
/// send yet.
class MessageInputBar extends StatefulWidget {
  const MessageInputBar({
    required this.onSend,
    this.controller,
    this.enabled = true,
    this.clearOnSend = true,
    this.textCapitalization = TextCapitalization.none,
    this.actions = const [],
    this.attachments,
    this.suggestions,
    this.footerMinimumHeight = 0,
    this.canSendWithoutText = false,
    this.sending = false,
    this.focusNode,
    this.onChanged,
    this.hintText,
    this.footer,
    this.sendsOnEnter = false,
    this.offersFormatting = true,
    this.checksSpelling = false,
    this.maxLength = dmComposerMaxCharacters,
    this.fieldSemanticIdentifier,
    this.fieldSemanticLabel,
    this.fieldSemanticHint,
    this.sendSemanticLabel,
    this.sendSemanticIdentifier = 'dm_message_send_button',
    super.key,
  });

  /// Called with the trimmed text when the person taps send. The text is
  /// empty only when [canSendWithoutText] is set.
  final ValueChanged<String> onSend;

  /// Disables composition while a conversation is unavailable or sending.
  final bool enabled;

  /// False when the caller clears its controller after durable acceptance.
  final bool clearOnSend;

  /// Keyboard capitalization policy for the hosting conversation.
  final TextCapitalization textCapitalization;

  /// The buttons in the row under the text, in order. A
  /// [MessageInputEmojiAction] among them adds the emoji panel, which takes
  /// the keyboard's place below the bar while it is open.
  final List<MessageInputAction> actions;

  /// What waits to be sent with the text, shown above it, or in the row of
  /// actions when the bar is too short for it there.
  final Widget? attachments;

  /// Shown above the field, such as people to mention, or in the row of
  /// actions when the bar is too short for them there.
  final Widget? suggestions;

  /// The height [footer] needs, so a bar too short for it moves it into the
  /// row of actions. At 0 the footer always stays under the text.
  final double footerMinimumHeight;

  /// Whether there is something to send besides the text, such as
  /// [attachments], so send works with the field empty.
  final bool canSendWithoutText;

  /// Whether a send is still going out, which holds the send button until it
  /// is done.
  final bool sending;

  /// Optional externally-owned controller.
  ///
  /// By default the bar clears when [onSend] fires, before any outcome is
  /// known. A caller that can learn the send was refused — an oversized rumor
  /// leaves no queue row and so no failed bubble (#7331) — passes its own
  /// controller so it can put the text back rather than lose it, or sets
  /// [clearOnSend] to false and clears after acceptance.
  final TextEditingController? controller;

  /// Optional externally-owned focus node, for an owner that puts the cursor
  /// in the field itself. The bar disposes only the one it creates.
  final FocusNode? focusNode;

  /// Called with the text whenever the person changes it.
  final ValueChanged<String>? onChanged;

  /// The hint shown while the field is empty. Defaults to the DM hint.
  final String? hintText;

  /// Shown under the text, above the row of actions, such as a note saying
  /// what the text replies to; in the row itself when the bar is too short
  /// for it, see [footerMinimumHeight].
  final Widget? footer;

  /// Whether the keyboard's action key sends rather than starting a new
  /// line.
  final bool sendsOnEnter;

  /// Whether the selection menu offers markdown formatting.
  final bool offersFormatting;

  /// Whether the field underlines misspelled words.
  final bool checksSpelling;

  /// Longest text the field accepts, in characters, or null for no limit.
  final int? maxLength;

  /// Stable identifier of the text field, for integration tests.
  final String? fieldSemanticIdentifier;

  /// What the text field is, for screen readers.
  final String? fieldSemanticLabel;

  /// What typing in the text field does, for screen readers.
  final String? fieldSemanticHint;

  /// What the send button does, for screen readers. Defaults to sending a
  /// message.
  final String? sendSemanticLabel;

  /// Stable identifier of the send button, for integration tests.
  final String sendSemanticIdentifier;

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
  FocusNode? _internalFocusNode;
  bool _hasText = false;

  /// Whether the emoji panel stands in for the keyboard.
  bool _emojiOpen = false;

  /// The emoji panel's recent emoji, which only a send changes.
  final ComposerRecentEmoji _recentEmoji = ComposerRecentEmoji();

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

  /// The animated padding a sheet footer has actually applied, if present.
  double? _footerKeyboardPadding;

  /// The room below the bar the keyboard already holds. Under a sheet
  /// footer: its animated padding, plus whatever ancestors above it (a
  /// resizing Scaffold) already took out of the bar's MediaQuery.
  double get _keyboardRoom {
    final footer = _footerKeyboardPadding;
    if (footer == null) return _keyboardInset;
    final seen = MediaQuery.viewInsetsOf(context).bottom;
    return footer + math.max(0, _keyboardInset - seen);
  }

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

  FocusNode get _focusNode =>
      widget.focusNode ??
      (_internalFocusNode ??= FocusNode(debugLabel: 'MessageInputBar'));

  /// Whether the bar offers the emoji panel.
  bool get _offersEmoji =>
      widget.actions.any((action) => action is MessageInputEmojiAction);

  /// Whether there is something to send.
  bool get _canSend =>
      widget.enabled &&
      !widget.sending &&
      (_hasText || widget.canSendWithoutText);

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
    // A composer can hand over a controller that already holds a draft.
    _hasText = _controller.text.trim().isNotEmpty;
    _controller.addListener(_onTextChanged);
    _focusNode.addListener(_onFocusChanged);
    _panelController.addStatusListener(_onPanelStatusChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _readViewInsets();
    _footerKeyboardPadding = VineKeyboardAwareFooter.appliedKeyboardPaddingOf(
      context,
    );
    if (_awaitingKeyboard && _keyboardRoom >= _panelHeight) {
      _finishKeyboardReturn(animate: false);
    }
  }

  @override
  void didUpdateWidget(MessageInputBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      (oldWidget.focusNode ?? _internalFocusNode)?.removeListener(
        _onFocusChanged,
      );
      if (widget.focusNode != null) {
        _internalFocusNode?.dispose();
        _internalFocusNode = null;
      }
      _focusNode.addListener(_onFocusChanged);
      // The panel stands in for the keyboard of a focused field only.
      if (!_focusNode.hasFocus && (_emojiOpen || _awaitingKeyboard)) {
        _closeEmojiPanel();
      }
    }
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _internalController)?.removeListener(
        _onTextChanged,
      );
      if (widget.controller != null) {
        _internalController?.dispose();
        _internalController = null;
      }
      _controller.addListener(_onTextChanged);
      _onTextChanged();
    }
    if (!_offersEmoji && (_emojiOpen || _awaitingKeyboard)) {
      _closeEmojiPanel();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _keyboardSettle?.cancel();
    _panelController.dispose();
    // Only the internally-created focus node is ours to dispose.
    _focusNode.removeListener(_onFocusChanged);
    _internalFocusNode?.dispose();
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
    // Under a sheet footer the footer's padding is stale until the next
    // build, so didChangeDependencies or the settle timer below finishes.
    if (_footerKeyboardPadding == null &&
        _awaitingKeyboard &&
        _keyboardRoom >= _panelHeight) {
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
    // The row of actions shows while the field has focus.
    setState(() {});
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
    if (!_canSend) return;
    final text = _controller.text.trim();
    widget.onSend(text);
    runDetached(
      _recentEmoji.recordSent(text),
      'record sent emoji as recent',
      logName: 'MessageInputBar',
      category: LogCategory.ui,
    );
    if (widget.clearOnSend) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final panelActive =
        _emojiOpen || _awaitingKeyboard || _panelController.value > 0;
    final fieldStyle = VineTheme.bodyLargeFont(
      color: context.vineColors.primaryText,
    );
    final expanded =
        widget.enabled &&
        (_focusNode.hasFocus ||
            _hasText ||
            widget.canSendWithoutText ||
            panelActive);
    return PopScope(
      // Back closes the panel first, as it would the keyboard. iOS keeps its
      // edge swipe: that gesture is for leaving the chat.
      canPop: !_emojiOpen || defaultTargetPlatform == TargetPlatform.iOS,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _emojiOpen) _closeEmojiPanel();
      },
      // Taps on the row of actions and on the emoji panel belong to the
      // field, so they do not take its focus away.
      child: TextFieldTapRegion(
        child: ColoredBox(
          color: context.vineColors.surface,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // With less room than it wants, the bar gives up lines of text
              // first: the field scrolls, and a line of it and send stay in
              // view.
              Flexible(
                child: _ComposerWithSuggestions(
                  suggestions: widget.suggestions,
                  fieldStyle: fieldStyle,
                  footerMinimumHeight: widget.footerMinimumHeight,
                  hasAttachments: widget.attachments != null,
                  builder: (layout) => Padding(
                    padding: layout.padding,
                    child: SafeArea(
                      top: false,
                      bottom: false,
                      child: Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        decoration: BoxDecoration(
                          color: context.vineColors.surfaceContainer,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Flexible(
                              child: _ComposerTextRegion(
                                attachments: layout.inlineAttachment
                                    ? null
                                    : widget.attachments,
                                style: fieldStyle,
                                // Field honours font scaling (#4620): no
                                // withNoTextScaling.
                                fieldBuilder: (verticalPadding) =>
                                    _FieldSemantics(
                                      identifier:
                                          widget.fieldSemanticIdentifier,
                                      label: widget.fieldSemanticLabel,
                                      hint: widget.fieldSemanticHint,
                                      child: TextField(
                                        controller: _controller,
                                        focusNode: _focusNode,
                                        enabled: widget.enabled,
                                        // Read-only keeps the keyboard down
                                        // while the emoji panel stands in for
                                        // it; the cursor stays.
                                        readOnly:
                                            _emojiOpen && _hasSoftKeyboard,
                                        showCursor: true,
                                        onTap: _emojiOpen
                                            ? _showKeyboard
                                            : null,
                                        onChanged: widget.onChanged,
                                        style: fieldStyle,
                                        cursorColor:
                                            context.vineColors.accentPositive,
                                        keyboardType: TextInputType.multiline,
                                        textCapitalization:
                                            widget.textCapitalization,
                                        // DMs: Return = newline; send via
                                        // button only (#4620).
                                        textInputAction: widget.sendsOnEnter
                                            ? TextInputAction.send
                                            : TextInputAction.newline,
                                        onSubmitted: widget.sendsOnEnter
                                            ? (_) => _handleSend()
                                            : null,
                                        // A raw TextField leaves spell check
                                        // off unless a config is passed.
                                        spellCheckConfiguration:
                                            widget.checksSpelling
                                            ? DivineTextField
                                                  .defaultSpellCheckConfiguration
                                            : null,
                                        minLines: 1,
                                        maxLines: 5,
                                        maxLength: widget.maxLength,
                                        buildCounter: _buildCounter,
                                        contextMenuBuilder:
                                            widget.offersFormatting
                                            ? _buildContextMenu
                                            : _buildPlainContextMenu,
                                        decoration: InputDecoration(
                                          hintText:
                                              widget.hintText ??
                                              context.l10n.dmMessageInputHint,
                                          hintStyle: VineTheme.bodyLargeFont(
                                            color: context
                                                .vineColors
                                                .onSurfaceMuted,
                                          ),
                                          border: InputBorder.none,
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: verticalPadding,
                                          ),
                                        ),
                                      ),
                                    ),
                              ),
                            ),
                            if (!layout.inlineFooter) ?widget.footer,
                            _ActionRowReveal(
                              expanded: expanded,
                              builder: (reveal) => _ActionRow(
                                reveal: reveal,
                                actions: widget.actions,
                                suggestions: layout.inlineSuggestions
                                    ? widget.suggestions
                                    : null,
                                attachment: layout.inlineAttachment
                                    ? widget.attachments
                                    : null,
                                footer: layout.inlineFooter
                                    ? widget.footer
                                    : null,
                                compactSend: layout.compactSend,
                                enabled: widget.enabled && !widget.sending,
                                emojiOpen: _emojiOpen,
                                onToggleEmoji: _toggleEmojiPanel,
                                sending: widget.sending,
                                onSend: _canSend ? _handleSend : null,
                                sendSemanticLabel:
                                    widget.sendSemanticLabel ??
                                    context.l10n.dmMessageSendLabel,
                                sendSemanticIdentifier:
                                    widget.sendSemanticIdentifier,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _ComposerBottomRoom(
                panel: _panel,
                panelHeight: _panelHeight,
                // A sheet footer animates the padding it reserves for the
                // keyboard. Share its applied room to avoid reserving both
                // the departing keyboard and the replacement panel.
                keyboardInset: _keyboardRoom,
                child: panelActive
                    ? ComposerEmojiPanel(
                        controller: _controller,
                        onChanged: widget.onChanged,
                        maxLength: widget.maxLength,
                        recentEmoji: _recentEmoji,
                        // Under a SafeArea, such as a sheet's footer, the
                        // inset is already kept clear below the bar.
                        bottomPadding: math.min(
                          _systemBottomInset,
                          MediaQuery.viewPaddingOf(context).bottom,
                        ),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Selection toolbar with only the platform's default items, for a field
  /// whose text is not read as markdown.
  Widget _buildPlainContextMenu(
    BuildContext context,
    EditableTextState editableTextState,
  ) => AdaptiveTextSelectionToolbar.editableText(
    editableTextState: editableTextState,
  );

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
    final selection = composerEditRange(value);
    if (selection.isCollapsed) return;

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

/// Opens the row of actions under the text when the field is in use, its
/// buttons popping in one after another, and folds it away when the field is
/// left empty. Under reduced motion it simply appears and goes.
class _ActionRowReveal extends StatefulWidget {
  const _ActionRowReveal({required this.expanded, required this.builder});

  final bool expanded;

  /// Builds the row, given how far it is in.
  final Widget Function(Animation<double> reveal) builder;

  @override
  State<_ActionRowReveal> createState() => _ActionRowRevealState();
}

class _ActionRowRevealState extends State<_ActionRowReveal>
    with SingleTickerProviderStateMixin {
  static const Duration _duration = Duration(milliseconds: 320);

  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: _duration,
    value: widget.expanded ? 1 : 0,
  )..addStatusListener(_onStatus);

  late final Animation<double> _size = _reveal.drive(
    CurveTween(curve: Curves.easeOutCubic),
  );

  void _onStatus(AnimationStatus status) {
    // Once folded away, the row leaves the tree.
    if (status.isDismissed) setState(() {});
  }

  @override
  void didUpdateWidget(_ActionRowReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.expanded == oldWidget.expanded) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _reveal.value = widget.expanded ? 1 : 0;
    } else if (widget.expanded) {
      _reveal.forward();
    } else {
      // Not animateTo(0), which ends as completed rather than dismissed.
      _reveal.reverse();
    }
  }

  @override
  void dispose() {
    _reveal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.expanded && _reveal.isDismissed) {
      return const SizedBox(width: double.infinity);
    }
    return SizeTransition(
      sizeFactor: _size,
      alignment: AlignmentDirectional.topCenter,
      child: widget.builder(_reveal),
    );
  }
}

/// The actions under the text, and send at the end of the row. A bar too
/// short for its suggestions, attachment or footer puts them at the start of
/// the row. On a narrow phone the row scrolls sideways while send stays in
/// place.
class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.reveal,
    required this.actions,
    required this.suggestions,
    required this.attachment,
    required this.footer,
    required this.compactSend,
    required this.enabled,
    required this.emojiOpen,
    required this.onToggleEmoji,
    required this.sending,
    required this.onSend,
    required this.sendSemanticLabel,
    required this.sendSemanticIdentifier,
  });

  /// How far the row is in; each button pops in on its own part of it.
  final Animation<double> reveal;

  final List<MessageInputAction> actions;

  /// The bar's suggestions, when it is too short to show them above the field.
  final Widget? suggestions;

  /// The bar's attachment, when it is too short to show it above the field.
  final Widget? attachment;

  /// The bar's footer, when it is too short to show it under the text.
  final Widget? footer;

  /// Whether send stops growing with the text size, keeping the row 48 dp
  /// tall.
  final bool compactSend;

  /// Whether the actions can be used.
  final bool enabled;

  final bool emojiOpen;
  final VoidCallback onToggleEmoji;
  final bool sending;

  /// Null while there is nothing to send.
  final VoidCallback? onSend;

  final String sendSemanticLabel;
  final String sendSemanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final count = actions.length + 1;
    final height = compactSend
        ? _InFieldButton.extent
        : math.max(_InFieldButton.extent, DivineIcon.scaleSize(context, 48));
    final send = _SendButton(
      sending: sending,
      onPressed: onSend,
      semanticLabel: sendSemanticLabel,
      semanticIdentifier: sendSemanticIdentifier,
    );
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (suggestions != null)
                  SizedBox(width: 180, height: height, child: suggestions),
                if (attachment != null)
                  SizedBox(width: 100, height: height, child: attachment),
                if (footer != null)
                  SizedBox(
                    width: 112,
                    height: height,
                    child: Align(child: footer),
                  ),
                for (final (index, action) in actions.indexed)
                  _PopIn(
                    reveal: reveal,
                    index: index,
                    count: count,
                    child: switch (action) {
                      MessageInputEmojiAction() => _InFieldButton(
                        icon: emojiOpen
                            ? DivineIconName.keyboard
                            : DivineIconName.smiley,
                        semanticLabel: emojiOpen
                            ? l10n.dmComposerShowKeyboard
                            : l10n.dmComposerShowEmoji,
                        semanticIdentifier: 'dm_emoji_toggle_button',
                        onPressed: enabled ? onToggleEmoji : null,
                      ),
                      MessageInputButtonAction() => _InFieldButton(
                        icon: action.icon,
                        semanticLabel: action.semanticLabel,
                        semanticIdentifier: action.semanticIdentifier,
                        onPressed: enabled ? action.onPressed : null,
                      ),
                    },
                  ),
              ],
            ),
          ),
        ),
        _PopIn(
          reveal: reveal,
          index: count - 1,
          count: count,
          child: compactSend
              ? MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1,
                  child: send,
                )
              : send,
        ),
      ],
    );
  }
}

/// A button of the row fading and growing in, the [index]th of [count], a
/// little after the one before it.
class _PopIn extends StatelessWidget {
  const _PopIn({
    required this.reveal,
    required this.index,
    required this.count,
    required this.child,
  });

  final Animation<double> reveal;
  final int index;
  final int count;
  final Widget child;

  /// How much of the reveal the buttons' starts spread over.
  static const double _stagger = 0.35;

  @override
  Widget build(BuildContext context) {
    final start = count <= 1 ? 0.0 : _stagger * index / (count - 1);
    final interval = Interval(start, start + 1 - _stagger);
    return FadeTransition(
      opacity: reveal.drive(CurveTween(curve: interval)),
      child: ScaleTransition(
        scale: reveal.drive(
          Tween<double>(begin: 0.6, end: 1).chain(
            CurveTween(
              curve: Interval(
                interval.begin,
                interval.end,
                curve: Curves.easeOutBack,
              ),
            ),
          ),
        ),
        child: child,
      ),
    );
  }
}

/// A plain icon button inside the field: a 48 px tap area around a 20 px
/// icon.
class _InFieldButton extends StatelessWidget {
  const _InFieldButton({
    required this.icon,
    required this.semanticLabel,
    required this.semanticIdentifier,
    required this.onPressed,
  });

  /// The size of a button's tap area.
  static const double extent = 48;

  final DivineIconName icon;
  final String semanticLabel;
  final String semanticIdentifier;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: semanticLabel,
      identifier: semanticIdentifier,
      onTap: onPressed,
      excludeSemantics: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(16),
          child: SizedBox.square(
            dimension: extent,
            // A wide icon such as the camera keeps its aspect ratio and
            // would draw wider than the others; the box holds every icon to
            // the same 20 px footprint.
            child: Center(
              child: SizedBox.square(
                dimension: 20,
                child: FittedBox(
                  child: DivineIcon(
                    icon: icon,
                    size: 20,
                    color: onPressed == null
                        ? colors.disabled
                        : colors.accentBrand,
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

/// The green arrow that sends the message, held by a spinner while a send is
/// still going out.
class _SendButton extends StatelessWidget {
  const _SendButton({
    required this.sending,
    required this.onPressed,
    required this.semanticLabel,
    required this.semanticIdentifier,
  });

  final bool sending;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final String semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    if (sending) {
      return SizedBox.square(
        dimension: 48,
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: DivineCircularProgressIndicator(
              color: context.vineColors.accentBrand,
              strokeWidth: 2.5,
              semanticsLabel: context.l10n.dmPendingVideoPreparing,
            ),
          ),
        ),
      );
    }
    return DivineIconButton(
      icon: DivineIconName.arrowUp,
      size: DivineIconButtonSize.small,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      semanticIdentifier: semanticIdentifier,
    );
  }
}

/// Names the text field for screen readers and tests, when its owner gives
/// it a name; otherwise the field speaks for itself.
class _FieldSemantics extends StatelessWidget {
  const _FieldSemantics({
    required this.identifier,
    required this.label,
    required this.hint,
    required this.child,
  });

  final String? identifier;
  final String? label;
  final String? hint;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (identifier == null && label == null && hint == null) return child;
    return Semantics(
      identifier: identifier,
      textField: true,
      label: label,
      hint: hint,
      child: child,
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

const _composerPadding = EdgeInsets.fromLTRB(16, 16, 16, 8);

double _preferredLineHeight(BuildContext context, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: ' ', style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );
  final height = painter.preferredLineHeight;
  painter.dispose();
  return height;
}

/// Shares the bar's height between [suggestions], above the field, and what
/// [builder] draws, so a line of text and send stay in view. As the height
/// runs short it shrinks the padding, moves the attachment, the suggestions
/// and the footer into the row of actions, and stops send growing with the
/// text size.
class _ComposerWithSuggestions extends StatelessWidget {
  const _ComposerWithSuggestions({
    required this.suggestions,
    required this.fieldStyle,
    required this.footerMinimumHeight,
    required this.hasAttachments,
    required this.builder,
  });

  final Widget? suggestions;
  final TextStyle fieldStyle;
  final double footerMinimumHeight;
  final bool hasAttachments;
  final Widget Function(_ComposerLayout layout) builder;

  static const double _suggestionRowHeight = 56;
  static const double _minimumSuggestionHeight = 24;
  static const double _minimumAttachmentHeight = 48;

  @override
  Widget build(BuildContext context) {
    final lineHeight = _preferredLineHeight(context, fieldStyle);
    final scaledActionHeight = math.max(
      _InFieldButton.extent,
      DivineIcon.scaleSize(context, 48),
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final minimumSuggestions = suggestions == null
            ? 0.0
            : _minimumSuggestionHeight;
        // The icon-only Send button keeps its standard 48 dp touch target
        // when its scaled size would crowd out the text or suggestions.
        final compactSend =
            constraints.maxHeight <
            scaledActionHeight + lineHeight + minimumSuggestions;
        final actionHeight = compactSend
            ? _InFieldButton.extent
            : scaledActionHeight;
        final inlineFooter =
            footerMinimumHeight > 0 &&
            constraints.maxHeight <
                actionHeight +
                    lineHeight +
                    footerMinimumHeight +
                    minimumSuggestions;
        final minimumBarHeight =
            actionHeight +
            lineHeight +
            (inlineFooter ? 0.0 : footerMinimumHeight);
        final available = math.max(
          0.0,
          constraints.maxHeight - minimumBarHeight,
        );
        final inlineAttachment =
            hasAttachments && available < _minimumAttachmentHeight;
        final inlineSuggestions =
            suggestions != null && available < _minimumSuggestionHeight;
        final row = suggestions == null || inlineSuggestions
            ? 0.0
            : math.min(_suggestionRowHeight, available);
        final attachmentRoom = hasAttachments && !inlineAttachment
            ? _minimumAttachmentHeight
            : 0.0;
        final verticalPadding = (available - row - attachmentRoom).clamp(
          0.0,
          _composerPadding.vertical,
        );
        final gap = suggestions == null || inlineSuggestions
            ? 0.0
            : math.min(_composerPadding.top, available - row - verticalPadding);
        final padding = _composerPadding.copyWith(
          top:
              verticalPadding *
              _composerPadding.top /
              _composerPadding.vertical,
          bottom:
              verticalPadding *
              _composerPadding.bottom /
              _composerPadding.vertical,
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (suggestions != null && !inlineSuggestions) ...[
              SizedBox(height: gap),
              Flexible(child: suggestions!),
            ],
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(0, constraints.maxHeight - row - gap),
              ),
              child: builder(
                _ComposerLayout(
                  padding: padding,
                  inlineAttachment: inlineAttachment,
                  inlineSuggestions: inlineSuggestions,
                  inlineFooter: inlineFooter,
                  compactSend: compactSend,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ComposerLayout {
  const _ComposerLayout({
    required this.padding,
    required this.inlineAttachment,
    required this.inlineSuggestions,
    required this.inlineFooter,
    required this.compactSend,
  });

  final EdgeInsets padding;
  final bool inlineAttachment;
  final bool inlineSuggestions;
  final bool inlineFooter;
  final bool compactSend;
}

/// Gives the attachment its natural height while leaving room for at least
/// one line of text; in a tight composer, the attachment and padding compact.
class _ComposerTextRegion extends StatelessWidget {
  const _ComposerTextRegion({
    required this.attachments,
    required this.style,
    required this.fieldBuilder,
  });

  final Widget? attachments;
  final TextStyle style;
  final Widget Function(double verticalPadding) fieldBuilder;

  @override
  Widget build(BuildContext context) {
    final lineHeight = _preferredLineHeight(context, style);

    return LayoutBuilder(
      builder: (context, constraints) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (attachments != null)
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: math.max(0, constraints.maxHeight - lineHeight),
              ),
              child: attachments,
            ),
          Flexible(
            child: LayoutBuilder(
              builder: (context, constraints) => fieldBuilder(
                ((constraints.maxHeight - lineHeight) / 2).clamp(0.0, 12.0),
              ),
            ),
          ),
        ],
      ),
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
