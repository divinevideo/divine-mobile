// ABOUTME: The pages of the profile card's sheet, turned in place: the card,
// ABOUTME: then the More menu and its confirmation with a Back button.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/profile_card_pages/profile_card_pages_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet_layout.dart';
import 'package:openvine/widgets/profile/more_sheet/block_confirmation_view.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_menu.dart';
import 'package:openvine/widgets/profile/more_sheet/more_sheet_result.dart';
import 'package:openvine/widgets/profile/more_sheet/unblock_confirmation_view.dart';

/// Shows [card], or the page opened over it, in the same sheet.
///
/// Reads the page from the [ProfileCardPagesCubit] above it.
class ProfileCardPages extends StatelessWidget {
  /// Creates the pages about the person named [displayName].
  const ProfileCardPages({
    required this.card,
    required this.displayName,
    required this.onAction,
    this.forYouCreator,
    super.key,
  });

  /// Creator eligible for local For You controls.
  final String? forYouCreator;

  /// The first page.
  final Widget card;

  /// Name of the person on the card.
  final String displayName;

  /// Carries out what the viewer picked, once the card is back.
  final ValueChanged<MoreSheetResult> onAction;

  static const _duration = Duration(milliseconds: 220);

  @override
  Widget build(BuildContext context) {
    final page = context.select(
      (ProfileCardPagesCubit pages) => pages.state.page,
    );
    void act(MoreSheetResult result) {
      context.read<ProfileCardPagesCubit>().cardShown();
      onAction(result);
    }

    return AnimatedSwitcher(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _duration,
      // One page has mostly gone before the next shows, so their texts do not
      // tangle.
      switchInCurve: const Interval(0.35, 1, curve: Curves.easeOut),
      switchOutCurve: const Interval(0.5, 1, curve: Curves.easeIn),
      layoutBuilder: (current, previous) => Stack(
        alignment: Alignment.topCenter,
        children: [
          // Out of the layout, so the sheet takes the height of the new page.
          for (final page in previous)
            Positioned(
              key: page.key,
              top: 0,
              left: 0,
              right: 0,
              child: ExcludeSemantics(child: IgnorePointer(child: page)),
            ),
          ?current,
        ],
      ),
      child: KeyedSubtree(
        key: ValueKey(page),
        child: switch (page) {
          ProfileCardPage.card => card,
          ProfileCardPage.menu => _MenuPage(
            forYouCreator: forYouCreator,
            displayName: displayName,
            onAction: act,
          ),
          ProfileCardPage.confirmation => _ConfirmationPage(
            displayName: displayName,
            onAction: act,
          ),
        },
      ),
    );
  }
}

class _MenuPage extends StatelessWidget {
  const _MenuPage({
    required this.displayName,
    required this.onAction,
    required this.forYouCreator,
  });

  final String? forYouCreator;

  final String displayName;
  final ValueChanged<MoreSheetResult> onAction;

  @override
  Widget build(BuildContext context) {
    final pages = context.read<ProfileCardPagesCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _PageHeader(title: displayName),
        // The sheet's own surface sits above the modal's Material, so the rows
        // need a transparent one of their own for their ink to show.
        Material(
          type: MaterialType.transparency,
          child: MoreSheetMenu(
            forYouCreator: forYouCreator,
            displayName: displayName,
            isFollowing: pages.state.isFollowing,
            isBlocked: pages.state.isBlocked,
            onAddToList: () => onAction(MoreSheetResult.addToList),
            onCopy: () => onAction(MoreSheetResult.copy),
            onUnfollow: () => onAction(MoreSheetResult.unfollow),
            onReport: () => onAction(MoreSheetResult.report),
            onBlockTap: pages.confirmationOpened,
            // No "Award a badge": the card has its own.
          ),
        ),
      ],
    );
  }
}

class _ConfirmationPage extends StatelessWidget {
  const _ConfirmationPage({required this.displayName, required this.onAction});

  final String displayName;
  final ValueChanged<MoreSheetResult> onAction;

  @override
  Widget build(BuildContext context) {
    final pages = context.read<ProfileCardPagesCubit>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // The question below is the title.
        const _PageHeader(),
        if (pages.state.isBlocked)
          UnblockConfirmationView(
            displayName: displayName,
            onCancel: pages.cardShown,
            onConfirm: () => onAction(MoreSheetResult.unblockConfirmed),
          )
        else
          BlockConfirmationView(
            displayName: displayName,
            onCancel: pages.cardShown,
            onConfirm: () => onAction(MoreSheetResult.blockConfirmed),
          ),
      ],
    );
  }
}

/// The sheet's header, below the drag handle the card already shows.
class _PageHeader extends StatelessWidget {
  const _PageHeader({this.title});

  final String? title;

  @override
  Widget build(BuildContext context) {
    final title = this.title;
    return VineBottomSheetHeader(
      showDragHandle: false,
      showDivider: title != null,
      padding: listInfoSheetHeaderPadding.copyWith(top: 0),
      title: title == null
          ? null
          : Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
      leadingAction: DivineIconButton(
        icon: DivineIconName.caretLeft,
        type: DivineIconButtonType.secondary,
        size: DivineIconButtonSize.small,
        semanticLabel: context.l10n.commonBack,
        onPressed: context.read<ProfileCardPagesCubit>().wentBack,
      ),
    );
  }
}
