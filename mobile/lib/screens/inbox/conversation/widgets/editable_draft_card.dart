// ABOUTME: Imports an explicitly opened project and takes its recipient to the editor.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/dm_draft_tag.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/draft_transfer_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/router/creation_session_guard.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_draft_badge.dart';
import 'package:openvine/screens/inbox/conversation/widgets/encrypted_video_card.dart'
    show
        encryptedVideoCardHeight,
        encryptedVideoCardRadius,
        encryptedVideoCardWidth,
        encryptedVideoFrameImage;
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/widgets/blurhash_display.dart';

/// Muted text on the sent bubble's fill: Figma's `fg/on-surface-muted`, white
/// at 55%, as the time on a sent bubble.
final Color _sentFillMutedInk = VineTheme.whiteText.withValues(
  alpha: 0x8C / 0xFF,
);

class EditableDraftCard extends ConsumerWidget {
  const EditableDraftCard({
    required this.message,
    required this.canOpen,
    this.showPreview = true,
    this.isOnSentFill = false,
    super.key,
  });

  final DmMessage message;
  final bool canOpen;

  /// Whether the card sits on the sent bubble's fixed green fill, which keeps
  /// its text white and its button white in both appearances.
  final bool isOnSentFill;

  /// Whether the card shows the sender's cover and title. Off for a blocked
  /// or muted sender, whose video cards hold their preview back too.
  final bool showPreview;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metadataBlurhash = showPreview
        ? message.fileMetadata?.blurhash
        : null;
    final blurhash = metadataBlurhash == null || metadataBlurhash.isEmpty
        ? null
        : metadataBlurhash;
    // The cover itself, on the device that sent the draft.
    final coverPath = showPreview
        ? ref.watch(dmVideoStoreProvider)?.knownPreviewPathFor(message)
        : null;
    final title = showPreview ? message.draftTitle : null;
    final textColor = isOnSentFill
        ? VineTheme.whiteText
        : context.vineColors.primaryText;
    final mutedTextColor = isOnSentFill
        ? _sentFillMutedInk
        : context.vineColors.secondaryText;
    return BlocProvider(
      key: ValueKey(message.id),
      create: (_) => _DraftImportCubit(),
      child: BlocBuilder<_DraftImportCubit, _DraftImportState>(
        builder: (context, state) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            _DraftCover(blurhash: blurhash, coverPath: coverPath),
            if (title != null)
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: VineTheme.titleSmallFont(color: textColor),
              ),
            if (canOpen)
              DivineButton(
                label: context.l10n.dmOpenDraft,
                // The green button would get lost on the green fill.
                type: isOnSentFill
                    ? DivineButtonType.tertiary
                    : DivineButtonType.primary,
                maxLines: 2,
                isLoading: state == _DraftImportState.importing,
                onPressed: () => unawaited(_open(context, ref)),
              ),
            if (state == _DraftImportState.failed)
              Semantics(
                liveRegion: true,
                child: Text(
                  context.l10n.dmDraftImportFailed,
                  style: VineTheme.bodyMediumFont(color: mutedTextColor),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, WidgetRef ref) async {
    final route = ModalRoute.of(context);
    final router = GoRouter.of(context);
    final conversation = router.routerDelegate.currentConfiguration;
    bool inConversation() =>
        route?.isCurrent == true &&
        router.routerDelegate.currentConfiguration == conversation;
    final storage = ref.read(draftStorageServiceProvider);
    final auth = ref.read(authServiceProvider);
    final owner = storage.ownerPubkey;
    bool owns(NostrSessionReadiness session) =>
        owner != null &&
        session.pubkey == owner &&
        session.phase != NostrSessionPhase.tearingDown;
    if (!owns(ref.read(nostrSessionProvider))) return;
    var retired = false;
    final session = ref.listenManual(nostrSessionProvider, (_, next) {
      if (!owns(next)) retired = true;
    });
    bool stillWanted() =>
        context.mounted &&
        !retired &&
        auth.currentPublicKeyHex == owner &&
        !ref
            .read(contentBlocklistRepositoryProvider)
            .isBlocked(
              message.senderPubkey.toLowerCase(),
            );

    try {
      final importer = ref.read(draftTransferServiceProvider);
      final decryptor = ref.read(dmVideoDecryptorProvider);
      await context.read<_DraftImportCubit>().open(() async {
        final draft = await importer.importDraft(
          messageId: message.id,
          senderPubkey: message.senderPubkey,
          storage: storage,
          stillWanted: stillWanted,
          download: () => decryptor.decrypt(
            message,
            editableDraft: true,
            timeLimit: const Duration(minutes: 5),
            stillWanted: stillWanted,
          ),
        );
        if (!context.mounted || !stillWanted() || !inConversation()) return;
        if (hasCreationSessionInRouteStack(conversation)) {
          ScaffoldMessenger.of(context).showSnackBar(
            DivineSnackbarContainer.snackBar(
              context.l10n.uploadFailureSheetSavedToDraftsSnackbar,
            ),
          );
          return;
        }
        final publisher = ref.read(videoPublishProvider.notifier);
        await publisher.clearAll(keepAutosavedDraft: true);
        if (!context.mounted || !stillWanted() || !inConversation()) return;
        await VideoEditorDraftRouteData(
          draftId: draft.id,
          from: VideoEditorScreen.libraryOrigin,
        ).push<void>(context);
      });
    } finally {
      session.close();
    }
  }
}

/// The sender's cover blurhash, decoded on the device at the size of the
/// encrypted video card so media cards line up, with the cover itself over it
/// on the device that sent the draft. A sharper image for the recipient would
/// need an encrypted thumbnail, which would reuse the project's GCM nonce.
/// With neither, a draft icon holds the place, so the card is never empty.
/// Over a picture, the draft badge from the composer's field says it is a
/// draft, which a cover alone does not. Screen readers hear it as a shared
/// draft, which no text on the card says.
class _DraftCover extends StatelessWidget {
  const _DraftCover({required this.blurhash, required this.coverPath});

  final String? blurhash;
  final String? coverPath;

  @override
  Widget build(BuildContext context) {
    final blurhash = this.blurhash;
    final coverPath = this.coverPath;
    final hasPicture = blurhash != null || coverPath != null;
    return Semantics(
      container: true,
      image: true,
      label: context.l10n.dmSharedDraft,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(encryptedVideoCardRadius),
        child: SizedBox(
          width: encryptedVideoCardWidth,
          height: encryptedVideoCardHeight,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (blurhash != null)
                BlurhashDisplay(
                  blurhash: blurhash,
                  width: encryptedVideoCardWidth,
                  height: encryptedVideoCardHeight,
                )
              else
                ColoredBox(color: context.vineColors.card),
              if (!hasPicture)
                Center(
                  child: DivineIcon(
                    icon: DivineIconName.videoDraft,
                    color: context.vineColors.onSurfaceMuted,
                    size: 48,
                  ),
                ),
              if (coverPath != null)
                Image(
                  image: encryptedVideoFrameImage(context, coverPath),
                  fit: BoxFit.cover,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) => const SizedBox.shrink(),
                ),
              // The large icon in place of a picture already says it.
              if (hasPicture)
                const PositionedDirectional(
                  start: DmDraftBadge.inset,
                  bottom: DmDraftBadge.inset,
                  child: DmDraftBadge(),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

enum _DraftImportState { idle, importing, failed }

class _DraftImportCubit extends Cubit<_DraftImportState> {
  _DraftImportCubit() : super(_DraftImportState.idle);

  Future<void> open(Future<void> Function() openDraft) async {
    if (isClosed || state == _DraftImportState.importing) return;
    emit(_DraftImportState.importing);
    try {
      await openDraft();
      if (!isClosed) emit(_DraftImportState.idle);
    } on Object {
      if (!isClosed) emit(_DraftImportState.failed);
    }
  }
}
