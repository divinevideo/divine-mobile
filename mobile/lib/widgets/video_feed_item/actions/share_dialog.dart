part of 'share_action_button.dart';

// ---------------------------------------------------------------------------
// The desktop layout's share dialog. Same state and actions as the sheet,
// laid out for a pointer over the dimmed stage.
// ---------------------------------------------------------------------------

/// The dialog's box, scrolling when the window is too short for it.
class _ShareDialogFrame extends StatelessWidget {
  const _ShareDialogFrame({required this.child});

  final Widget child;

  static const double _width = 560;
  static const double _windowMargin = 24;
  static const double _padding = 24;
  static final BorderRadius _borderRadius = BorderRadius.circular(24);

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: context.l10n.desktopShareTitle,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(_windowMargin),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: _borderRadius,
              boxShadow: const [
                BoxShadow(
                  color: VineTheme.scrim50,
                  offset: Offset(0, 12),
                  blurRadius: 32,
                ),
              ],
            ),
            child: Material(
              color: colors.surfaceContainer,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: _borderRadius,
                side: BorderSide(color: colors.outlineMuted),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _width),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(_padding),
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareDialogHeader extends StatelessWidget {
  const _ShareDialogHeader();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: Text(
            l10n.desktopShareTitle,
            style: VineTheme.titleLargeFont(
              color: context.vineColors.onSurface,
            ),
          ),
        ),
        DivineIconButton(
          icon: DivineIconName.x,
          type: DivineIconButtonType.ghost,
          size: DivineIconButtonSize.compact,
          semanticLabel: l10n.commonClose,
          onPressed: () => dismissSheet(context),
        ),
      ],
    );
  }
}

/// The video being shared: its poster, what it is called, and who made it.
class _ShareDialogVideo extends ConsumerWidget {
  const _ShareDialogVideo({required this.video});

  final VideoEvent video;

  static const double _posterWidth = 40;
  static const double _posterHeight = 72;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final profile = ref.watch(userProfileReactiveProvider(video.pubkey)).value;
    final title = video.displayTitle?.isNotEmpty == true
        ? video.displayTitle!
        : video.displayContent;
    final duration = video.duration;
    final details = [
      profile?.bestDisplayName ??
          UserProfile.defaultDisplayNameFor(video.pubkey),
      if (duration != null && duration > 0)
        l10n.videoEditorEffectSeconds('$duration'),
      if (video.shouldShowProofModeBadge) l10n.metadataBadgeHumanMade,
    ].join(' · ');
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          spacing: 12,
          children: [
            ExcludeSemantics(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  width: _posterWidth,
                  height: _posterHeight,
                  child: VideoThumbnailWidget(
                    video: video,
                    width: _posterWidth,
                    height: _posterHeight,
                  ),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  if (title.isNotEmpty)
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: VineTheme.labelLargeFont(color: colors.onSurface),
                    ),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.bodySmallFont(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The people the viewer shares with most, and a way to search for anyone
/// else.
///
/// One row that always fits, rather than the sheet's scrolling one: a mouse
/// wheel cannot scroll sideways.
class _ShareDialogPeople extends StatelessWidget {
  const _ShareDialogPeople({
    required this.state,
    required this.tapSends,
    required this.onFindPeople,
    required this.onContactTapped,
    required this.onContactLongPressed,
  });

  final ShareSheetState state;
  final bool tapSends;
  final VoidCallback onFindPeople;
  final ValueChanged<ShareableUser> onContactTapped;
  final ValueChanged<ShareableUser> onContactLongPressed;

  static const int _maxPeople = 6;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final contactsLoaded = state.contactsLoaded || state.contacts.isNotEmpty;
    final contacts = contactsLoaded ? state.contacts : _skeletonContacts;
    return Semantics(
      identifier: SemanticIds.shareWithSection,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            spacing: 12,
            children: [
              Text(
                l10n.desktopShareSendTo,
                style: VineTheme.labelLargeFont(color: colors.onSurfaceVariant),
              ),
              if (tapSends && state.contacts.isNotEmpty)
                Expanded(
                  child: Text(
                    l10n.shareRecipientGestureHint,
                    textAlign: TextAlign.end,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.bodySmallFont(
                      color: colors.onSurfaceMuted,
                    ),
                  ),
                ),
            ],
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (index, contact) in contacts.take(_maxPeople).indexed)
                _ShareContactSlot(
                  contact: contact,
                  index: index,
                  contactsLoaded: contactsLoaded,
                  disabledPubkeys: state.disabledPubkeys,
                  selectedPubkeys: {
                    for (final recipient in state.selectedRecipients)
                      recipient.pubkey,
                  },
                  isSending: state.isSending,
                  tapSends: tapSends,
                  onTapped: onContactTapped,
                  onLongPressed: onContactLongPressed,
                ),
              _ShareDialogSearch(onTap: onFindPeople),
            ],
          ),
        ],
      ),
    );
  }
}

class _ShareDialogSearch extends StatelessWidget {
  const _ShareDialogSearch({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      container: true,
      button: true,
      label: context.l10n.shareFindPeople,
      child: InkWell(
        borderRadius: BorderRadius.circular(_ShareWithSection._avatarRadius),
        onTap: onTap,
        child: ExcludeSemantics(
          child: SizedBox(
            width: _ShareWithSection._itemWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 6,
              children: [
                SizedBox.square(
                  dimension: _ShareWithSection._avatarSize,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: DivineIcon(
                        icon: DivineIconName.search,
                        size: 20,
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ),
                Text(
                  context.l10n.emojiPickerSearchHint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: VineTheme.labelSmallFont(
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The dialog's actions, all the same width: four to a row, or five where
/// four would leave one alone in the last row.
class _ShareTiles extends StatelessWidget {
  const _ShareTiles({required this.actions, required this.isLocked});

  final List<VideoActionRowItem> actions;

  /// See [VideoActionRow.isLocked].
  final bool isLocked;

  static const double _gap = 12;

  @override
  Widget build(BuildContext context) {
    final perRow = actions.length % 4 == 1 ? 5 : 4;
    return Column(
      spacing: _gap,
      children: [
        for (final row in actions.slices(perRow))
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                for (final action in row)
                  Expanded(
                    child: _ShareTile(action: action, isLocked: isLocked),
                  ),
                for (var i = row.length; i < perRow; i++)
                  const Expanded(child: SizedBox.shrink()),
              ],
            ),
          ),
      ],
    );
  }
}

class _ShareTile extends StatelessWidget {
  const _ShareTile({required this.action, required this.isLocked});

  final VideoActionRowItem action;
  final bool isLocked;

  static const double _iconSize = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final isEnabled = !action.isPending && !action.isDisabled && !isLocked;
    final color = isEnabled || action.isPending
        ? colors.onSurface
        : colors.onSurfaceMuted;
    final tile = Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      label: action.label,
      child: Material(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: isEnabled ? action.onTap : null,
          child: ExcludeSemantics(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                spacing: 8,
                children: [
                  if (action.isPending)
                    SizedBox.square(
                      dimension: _iconSize,
                      child: DivineCircularProgressIndicator(
                        strokeWidth: 2,
                        color: color,
                      ),
                    )
                  else
                    DivineIcon(
                      icon: action.icon,
                      color: color,
                    ),
                  Text(
                    action.label,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: VineTheme.labelMediumFont(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final onShown = action.onShown;
    if (onShown == null) return tile;
    return VisibilityDetector(
      key: ValueKey(onShown),
      onVisibilityChanged: (info) {
        if (info.visibleFraction > 0) onShown();
      },
      child: tile,
    );
  }
}

/// The video's link, exactly as Copy puts it on the clipboard, without the
/// scheme nobody reads.
class _ShareLinkField extends StatelessWidget {
  const _ShareLinkField({required this.url, required this.onCopy});

  final String url;
  final VoidCallback onCopy;

  static const String _scheme = 'https://';

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.containerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineMuted),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 6, 6),
        child: Row(
          spacing: 8,
          children: [
            DivineIcon(
              icon: DivineIconName.linkSimple,
              size: 18,
              color: colors.onSurfaceVariant,
            ),
            Expanded(
              child: Text(
                url.startsWith(_scheme) ? url.substring(_scheme.length) : url,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: VineTheme.bodyMediumFont(color: colors.onSurfaceVariant),
              ),
            ),
            DivineButton(
              label: context.l10n.shareSheetCopy,
              leadingIcon: DivineIconName.copy,
              size: DivineButtonSize.compact,
              onPressed: onCopy,
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareDialogFooter extends StatelessWidget {
  const _ShareDialogFooter();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: Row(
      spacing: 8,
      children: [
        Text(
          context.l10n.desktopShareEscToClose,
          style: VineTheme.bodySmallFont(
            color: context.vineColors.onSurfaceMuted,
          ),
        ),
        const DesktopKeyCap(
          shortcut: SingleActivator(LogicalKeyboardKey.escape),
        ),
      ],
    ),
  );
}
