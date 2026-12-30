// ABOUTME: A skippable, non-modal invitation on the current Home video.
// ABOUTME: Reuses regular camera permissions and the credited Remix sheet.

import 'dart:async';

import 'package:clock/clock.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/features/creation_prompt/creation_prompt_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/screens/video_recorder_screen.dart';
import 'package:openvine/utils/camera_permission_check.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/library/open_library_draft.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_expanded_sheet.dart';
import 'package:unified_logger/unified_logger.dart';

/// Only placed under the interactive player, after its content gates.
class CreationPromptCard extends ConsumerStatefulWidget {
  const CreationPromptCard({required this.video, super.key});

  final VideoEvent video;

  @override
  ConsumerState<CreationPromptCard> createState() => _CreationPromptCardState();
}

class _CreationPromptCardState extends ConsumerState<CreationPromptCard> {
  bool _checking = false;
  bool _blocked = false;
  bool _resuming = false;

  Future<void> _resume(CreationPromptCubit cubit) async {
    final reminder = cubit.store.reminder;
    if (_resuming || reminder == null) return;
    _resuming = true;
    try {
      final storage = ref.read(draftStorageServiceProvider);
      final viewer = cubit.store.owner;
      if (storage.ownerPubkey != viewer) return;
      // Revalidate the Library's current summary and series lock on tap.
      final editable = await storage.watchEditableDraft(reminder.id).first;
      // Skip or a replacement reminder can win while validation is pending.
      if (!mounted ||
          cubit.isClosed ||
          cubit.state != CreationOffer.draft ||
          cubit.store.reminder != reminder ||
          ref.read(authServiceProvider).currentPublicKeyHex != viewer) {
        return;
      }
      if (!editable) {
        unawaited(cubit.dismiss());
        ScaffoldMessenger.of(context).showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.videoRecorderAutosaveRestoreFailure,
          ),
        );
        return;
      }
      unawaited(cubit.dismiss());
      await openLibraryDraft(context, ref, reminder.id);
    } finally {
      _resuming = false;
    }
  }

  Future<void> _remix(CreationPromptCubit cubit) async {
    if (_checking || _blocked) return;
    final video = widget.video;
    setState(() => _checking = true);
    final repo = ref.read(remixConsentRepositoryProvider);
    var consent = RemixConsent.unknown;
    try {
      consent = await repo?.consentForVideo(video) ?? RemixConsent.unknown;
    } on Exception {
      // A failed read leaves the camera prompt available without any reuse.
      consent = RemixConsent.unknown;
    }
    if (!mounted || widget.video.id != video.id) return;
    setState(() {
      _checking = false;
      _blocked = consent != RemixConsent.allowed;
    });
    if (cubit.isClosed ||
        cubit.state != CreationOffer.prompt ||
        ref.read(authServiceProvider).currentPublicKeyHex !=
            cubit.store.owner) {
      return;
    }
    if (_blocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        DivineSnackbarContainer.snackBar(
          consent == RemixConsent.blocked
              ? context.l10n.remixBlockedByCreator
              : context.l10n.remixConsentCheckFailed,
        ),
      );
      return;
    }
    // The regular sheet provides attribution, clears sound rights separately
    // and checks current reuse policy again at the actual import.
    await MetadataExpandedSheet.show(context, video);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CreationPromptCubit?>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<CreationPromptCubit, CreationOffer>(
      bloc: cubit,
      builder: (context, offer) {
        if (offer == CreationOffer.none) return const SizedBox.shrink();
        final draft = offer == CreationOffer.draft;
        final l10n = context.l10n;
        return SafeArea(
          bottom: false,
          minimum: const EdgeInsets.symmetric(horizontal: 12),
          child: Padding(
            padding: const EdgeInsets.only(top: 62),
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: 420,
                  maxHeight: MediaQuery.sizeOf(context).height * .4,
                ),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.vineColors.surfaceContainerHigh,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: SingleChildScrollView(
                  primary: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        draft
                            ? l10n.creationDraftResume
                            : clock.now().day.isOdd
                            ? l10n.creationPromptMorning
                            : l10n.creationPromptMagic,
                        style: VineTheme.bodyMediumFont(
                          color: context.vineColors.primaryText,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          DivineButton(
                            label: draft
                                ? l10n.libraryDraftActionEdit
                                : l10n.creationPromptTry,
                            size: .small,
                            onPressed: () {
                              if (cubit.state != offer) return;
                              if (!draft) unawaited(cubit.dismiss());
                              runDetached(
                                draft
                                    ? _resume(cubit)
                                    : context.pushToCameraWithPermission(
                                        entryPoint: CreationEntryPoint.direct,
                                      ),
                                'open creation from Home',
                                logName: 'CreationPrompt',
                                category: LogCategory.ui,
                              );
                            },
                          ),
                          if (!draft &&
                              !kIsWeb &&
                              widget.video.isVerifiedArchive &&
                              !_blocked)
                            DivineButton(
                              label: l10n.metadataRemixAction,
                              size: .small,
                              type: .secondary,
                              onPressed: _checking
                                  ? null
                                  : () => runDetached(
                                      _remix(cubit),
                                      'show credited remix choices',
                                      logName: 'CreationPrompt',
                                      category: LogCategory.ui,
                                    ),
                            ),
                          DivineButton(
                            label: l10n.videoErrorSkip,
                            size: .small,
                            type: .quiet,
                            onPressed: () => unawaited(cubit.dismiss()),
                          ),
                        ],
                      ),
                    ],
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
