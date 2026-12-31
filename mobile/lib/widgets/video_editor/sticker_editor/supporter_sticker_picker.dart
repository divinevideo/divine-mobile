// ABOUTME: The shared sticker pack strip for the video and message pickers.
// ABOUTME: Extra packs open as previews until the account has membership.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show StickerData, StickerPackData;
import 'package:openvine/blocs/supporter/supporter_cubit.dart';
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/extensions/media_query_extensions.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/screens/settings/supporter_screen.dart';
import 'package:openvine/widgets/supporter_membership.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';

/// Each sheet starts on its usual picker. A fresh membership scope listens
/// while the supporter screen is above it, so returning unlocks the same pack.
class SupporterStickerPicker extends StatelessWidget {
  const SupporterStickerPicker({
    required this.originals,
    required this.scrollController,
    super.key,
  });

  final Widget originals;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) => SupporterMembershipScope(
    child: BlocProvider(
      create: (_) => _PackCubit(),
      child: _Packs(originals: originals, scrollController: scrollController),
    ),
  );
}

class _PackCubit extends Cubit<StickerPackData> {
  _PackCubit() : super(StickerPackData.fallback);

  void select(StickerPackData pack) => emit(pack);
}

class _Packs extends StatelessWidget {
  const _Packs({required this.originals, required this.scrollController});

  final Widget originals;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    // Null without a membership to read: signed out, or no supporter API.
    final unlocked = context.select(
      (SupporterCubit? membership) => membership?.state.isSupporter,
    );
    final state = context.watch<VideoEditorStickerBloc>().state;
    if (unlocked == null || state is! VideoEditorStickerLoaded) {
      return originals;
    }
    final packs = state.supporterPacks;
    if (packs.isEmpty) return originals;

    final selected = context.watch<_PackCubit>().state;
    final stickers = packs[selected];
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const .symmetric(horizontal: 16, vertical: 8),
          child: Row(
            spacing: 12,
            children: [
              _PackTab(
                pack: StickerPackData.fallback,
                label: context.l10n.videoEditorStickersDivineOriginals,
                image: DivineStickerName.balloonDog.assetPath,
                selected: stickers == null,
                locked: false,
              ),
              for (final MapEntry(key: pack, value: items) in packs.entries)
                _PackTab(
                  pack: pack,
                  label: pack.packName,
                  image: items.first.assetPath!,
                  selected: selected == pack,
                  locked: !unlocked,
                ),
            ],
          ),
        ),
        Expanded(
          child: stickers == null
              ? originals
              : _PackGrid(
                  scrollController: scrollController,
                  pack: selected,
                  stickers: stickers,
                  unlocked: unlocked,
                ),
        ),
      ],
    );
  }
}

class _PackTab extends StatelessWidget {
  const _PackTab({
    required this.pack,
    required this.label,
    required this.image,
    required this.selected,
    required this.locked,
  });

  final StickerPackData pack;
  final String label;
  final String image;
  final bool selected;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      label: label,
      hint: locked ? context.l10n.supporterStickerPacks : null,
      selected: selected,
      button: true,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          color: selected ? colors.iconButton : colors.surface,
          shape: RoundedRectangleBorder(
            borderRadius: .circular(16),
            side: selected
                ? BorderSide(color: colors.accentBrand, width: 2)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              Scrollable.ensureVisible(
                context,
                alignment: 0.5,
                duration: const Duration(milliseconds: 200)
                    .autoReduceMotion(context),
                curve: Curves.easeOut,
              );
              if (selected) return;
              FocusScope.of(context).unfocus();
              if (pack != StickerPackData.fallback) {
                context.read<VideoEditorStickerBloc>().add(
                  const VideoEditorStickerSearch(''),
                );
              }
              context.read<_PackCubit>().select(pack);
            },
            child: SizedBox.square(
              dimension: 56,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image(
                    image: stickerPickerImage(
                      image,
                      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
                    ),
                    width: 40,
                    height: 40,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                  if (locked)
                    PositionedDirectional(
                      end: 2,
                      bottom: 2,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colors.iconButton,
                        ),
                        child: Padding(
                          padding: const .all(3),
                          child: DivineIcon(
                            icon: .lockSimple,
                            size: 14,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PackGrid extends StatelessWidget {
  const _PackGrid({
    required this.scrollController,
    required this.pack,
    required this.stickers,
    required this.unlocked,
  });

  final ScrollController scrollController;
  final StickerPackData pack;
  final List<StickerData> stickers;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const .symmetric(vertical: 16),
            child: Semantics(
              header: true,
              child: Text(
                pack.packName,
                textAlign: TextAlign.center,
                style: VineTheme.titleLargeFont(color: colors.primaryText),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const .all(16),
          sliver: SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: stickerPickerCellExtent,
              mainAxisSpacing: 20,
              crossAxisSpacing: 16,
            ),
            itemCount: stickers.length,
            itemBuilder: (context, index) {
              final sticker = stickers[index];
              return VideoEditorSticker(
                sticker: sticker,
                onTap: unlocked
                    ? () {
                        // The entitlement may have expired with the sheet open.
                        if (context
                            .read<SupporterCubit>()
                            .checkSupporterAccess()) {
                          Navigator.of(context).pop(sticker);
                        }
                      }
                    : null,
              );
            },
          ),
        ),
        if (!unlocked)
          SliverToBoxAdapter(
            child: Padding(
              padding: const .all(24),
              child: Column(
                spacing: 16,
                children: [
                  Text(
                    context.l10n.supporterStickerPacks,
                    textAlign: TextAlign.center,
                    style: VineTheme.bodyLargeFont(color: colors.primaryText),
                  ),
                  const _MembershipButton(),
                ],
              ),
            ),
          ),
        SliverPadding(
          padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom),
        ),
      ],
    );
  }
}

class _MembershipButton extends ConsumerWidget {
  const _MembershipButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inactive = context.select(
      (SupporterCubit membership) => membership.state.isConfirmedInactive,
    );
    final canJoin = ref.watch(supporterStoreBillingAvailableProvider);
    return DivineButton(
      label: inactive && canJoin
          ? context.l10n.supporterJoinLabel
          : context.l10n.supporterTitle,
      onPressed: () => context.push(SupporterScreen.path),
    );
  }
}
