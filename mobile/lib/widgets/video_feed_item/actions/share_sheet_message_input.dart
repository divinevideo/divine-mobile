part of 'share_action_button.dart';

/// What went wrong sending, who the video goes to, and the composer, or the
/// way to confirm an email address for a viewer who has to first.
///
/// Empty while nobody is selected and nothing went wrong.
class _ShareRecipients extends StatelessWidget {
  const _ShareRecipients({
    required this.state,
    required this.messageController,
    required this.emailConfirmationRequired,
    required this.onRecipientToggled,
    this.sideMargin = 16,
    this.messagePadding = const EdgeInsets.fromLTRB(16, 4, 16, 12),
  });

  final ShareSheetState state;
  final TextEditingController messageController;
  final bool emailConfirmationRequired;
  final ValueChanged<ShareableUser> onRecipientToggled;
  final double sideMargin;
  final EdgeInsetsGeometry messagePadding;

  /// Whether there is anything to show for [state].
  static bool hasContent(
    ShareSheetState state, {
    required bool emailConfirmationRequired,
  }) =>
      emailConfirmationRequired ||
      state.sendFailed ||
      state.refusedRecipients.isNotEmpty ||
      state.attemptedRecipients.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final margin = EdgeInsets.symmetric(horizontal: sideMargin);
    // Read from lasting fields, not the one-off actionResult that a
    // background contact refresh clears.
    final error = state.sendFailed
        ? l10n.shareFailedToSend
        : state.refusedRecipients.isEmpty
        ? null
        : state.refusedRecipients
              .map((r) => l10n.shareCouldNotSendTo(r.name))
              .join('\n');
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (error != null)
          Padding(
            padding: margin,
            child: ColoredBox(
              color: context.vineColors.errorContainer,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: VineTheme.bodyMediumFont(
                      color: context.vineColors.onErrorContainer,
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (state.attemptedRecipients.isNotEmpty)
          Padding(
            padding: margin,
            child: Wrap(
              spacing: 8,
              children: [
                for (final user in state.attemptedRecipients)
                  InputChip(
                    selected: !state.disabledPubkeys.contains(user.pubkey),
                    label: Text(
                      user.displayName ??
                          UserProfile.defaultDisplayNameFor(user.pubkey),
                    ),
                    onDeleted: state.isSending
                        ? null
                        : () => onRecipientToggled(user),
                  ),
              ],
            ),
          ),
        if (emailConfirmationRequired)
          Padding(
            padding: margin,
            child: const EmailConfirmationSharePrompt(),
          )
        else if (state.attemptedRecipients.isNotEmpty)
          _MessageInput(
            controller: messageController,
            isSending: state.isSending,
            padding: messagePadding,
            onSend: () => context.read<ShareSheetBloc>().add(
              ShareSheetSendRequested(message: messageController.text),
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Message input (shown when a recipient is selected)
// ---------------------------------------------------------------------------

class _MessageInput extends StatelessWidget {
  const _MessageInput({
    required this.controller,
    required this.isSending,
    required this.onSend,
    this.padding = const EdgeInsets.fromLTRB(16, 4, 16, 12),
  });

  final TextEditingController controller;
  final bool isSending;
  final VoidCallback onSend;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(
                color: context.vineColors.primaryText,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                hintText: context.l10n.shareMessageHint,
                hintStyle: TextStyle(color: context.vineColors.secondaryText),
                filled: true,
                fillColor: context.vineColors.containerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 16,
                ),
              ),
              maxLines: 4,
              minLines: 1,
              maxLength: 500,
              buildCounter: (
                context, {
                required currentLength,
                required isFocused,
                required maxLength,
              }) => null,
            ),
          ),
          _SendButton(isSending: isSending, onTap: onSend),
        ],
      ),
    );
  }
}

class _SendButton extends StatelessWidget {
  const _SendButton({required this.isSending, required this.onTap});

  final bool isSending;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: context.l10n.dmMessageSendLabel,
      button: true,
      enabled: !isSending,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: isSending ? null : onTap,
        child: Ink(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: isSending
                ? VineTheme.vineGreen.withValues(alpha: 0.5)
                : VineTheme.vineGreen,
            shape: BoxShape.circle,
          ),
          child: isSending
              ? const Padding(
                  padding: EdgeInsets.all(10),
                  child: DivineCircularProgressIndicator(
                    strokeWidth: 2,
                    color: VineTheme.onPrimary,
                  ),
                )
              // Center loosens the Container's tight 48x48 constraints —
              // without it the SvgPicture is forced to fill the circle and
              // the size below is silently ignored. The arrow glyph fills
              // only ~66%x78% of its SVG viewBox, so 28 renders a ~18x22pt
              // glyph (device-tuned; Figma spec draws ~18x20).
              : const Center(
                  child: DivineIcon(
                    icon: DivineIconName.arrowUp,
                    size: 28,
                    color: VineTheme.onPrimary,
                  ),
                ),
        ),
      ),
    );
  }
}
