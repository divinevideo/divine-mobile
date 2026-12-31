// ABOUTME: The message and comment composers' sticker sheet: the Divine
// ABOUTME: sticker set in a grid, closing on the still or moving sticker picked.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show StickerData;
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/repositories/sticker_repository.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/supporter_sticker_picker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Opens the sticker sheet and resolves to the sticker picked, or null.
typedef DmStickerPicker = Future<StickerData?> Function(BuildContext context);

/// The sticker sheet the composer opens; tests swap it out.
final dmStickerPickerProvider = Provider<DmStickerPicker>(
  (_) => showDmStickerPicker,
);

/// Shows the Divine sticker set, the one the video editor offers, and closes
/// on the sticker picked.
Future<StickerData?> showDmStickerPicker(BuildContext context) {
  final localeCode = Localizations.localeOf(context).languageCode;
  // The sheet opens on the root navigator, so it is closed from there.
  final navigator = Navigator.of(context, rootNavigator: true);
  return VineBottomSheet.show<StickerData>(
    context: context,
    maxChildSize: 1,
    initialChildSize: 1,
    minChildSize: VineTheme.bottomSheetDismissFloor,
    title: Text(context.l10n.dmAttachSticker),
    headerLeadingAction: DivineIconButton(
      icon: .x,
      type: .secondary,
      size: .small,
      semanticLabel: context.l10n.commonClose,
      onPressed: navigator.pop,
    ),
    contentWrapper: (sheetContext, child) => BlocProvider(
      create: (_) => VideoEditorStickerBloc(
        stickerRepository: StickerRepository(),
        onPrecacheStickers: (stickers) {
          if (!sheetContext.mounted) return;
          for (final sticker in stickers) {
            final assetPath = sticker.assetPath;
            if (assetPath == null) continue;
            runDetached(
              precacheStickerPickerImage(sheetContext, assetPath),
              'precache DM sticker',
              logName: 'DmStickerPicker',
              category: LogCategory.ui,
            );
          }
        },
      )..add(VideoEditorStickerLoad(localeCode)),
      child: child,
    ),
    buildScrollBody: (scrollController) => SupporterStickerPicker(
      scrollController: scrollController,
      originals: DmStickerGrid(
        scrollController: scrollController,
        onSelected: (gridContext, sticker) =>
            Navigator.of(gridContext).pop(sticker),
      ),
    ),
  );
}

/// The stickers from the [VideoEditorStickerBloc] above, four to a row.
class DmStickerGrid extends StatelessWidget {
  const DmStickerGrid({
    required this.onSelected,
    this.scrollController,
    super.key,
  });

  final ScrollController? scrollController;

  /// Called with the grid's own context, which is inside the sheet.
  final void Function(BuildContext context, StickerData sticker) onSelected;

  static const int _columns = 4;
  static const double _spacing = 16;
  static const double _rowExtent = 164;

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;
    return CustomScrollView(
      controller: scrollController,
      slivers: [
        const SliverToBoxAdapter(child: DivineOriginalsStickerHeader()),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottomInset),
          sliver: BlocBuilder<VideoEditorStickerBloc, VideoEditorStickerState>(
            builder: (context, state) => switch (state) {
              VideoEditorStickerLoaded(:final stickers)
                  when stickers.isNotEmpty =>
                SliverGrid.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: _columns,
                    mainAxisSpacing: _spacing,
                    crossAxisSpacing: _spacing,
                    mainAxisExtent: _rowExtent,
                  ),
                  itemCount: stickers.length,
                  itemBuilder: (context, index) {
                    final sticker = stickers[index];
                    final cell = VideoEditorSticker(
                      sticker: sticker,
                      onTap: () => onSelected(context, sticker),
                    );
                    return sticker.animation == null
                        ? cell
                        : StickerMovesOnScreen(
                            key: ValueKey(sticker.assetPath),
                            child: cell,
                          );
                  },
                ),
              VideoEditorStickerLoaded() ||
              VideoEditorStickerError() => SliverToBoxAdapter(
                child: Text(
                  context.l10n.videoEditorFailedLoadStickers,
                  style: VineTheme.bodyLargeFont(
                    color: context.vineColors.onSurfaceMuted,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
              VideoEditorStickerInitial() ||
              VideoEditorStickerLoading() => const SliverToBoxAdapter(
                child: Center(child: DivineCircularProgressIndicator()),
              ),
            },
          ),
        ),
      ],
    );
  }
}
