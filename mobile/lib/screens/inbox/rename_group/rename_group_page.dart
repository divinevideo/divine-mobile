// ABOUTME: Renames a group conversation. Opened from the group's "…" menu; the
// ABOUTME: new name goes to every member as a NIP-17 subject.

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:flutter/services.dart' show FilteringTextInputFormatter;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/conversation/conversation_participants_cubit.dart';
import 'package:openvine/blocs/dm/dm_thread_writability.dart';
import 'package:openvine/blocs/dm/rename_group/rename_group_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/official_accounts_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/inbox/conversation/conversation_page.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Renames a group conversation.
///
/// Resolves the members through [ConversationParticipantsCubit], as the
/// conversation does, so a link and a protected minor get the same answer
/// here as in the thread. A rename is a message to every member, so it is
/// saved only where the thread could be written to.
class RenameGroupPage extends ConsumerWidget {
  const RenameGroupPage({
    required this.conversationId,
    required this.participantPubkeys,
    this.currentName,
    super.key,
  });

  /// Route name for this screen.
  static const routeName = 'renameGroup';

  /// Path pattern for GoRouter.
  static const pathPattern = '${ConversationPage.pathPattern}/name';

  /// Build a path for renaming a specific conversation.
  static String pathForId(String id) => RoutePaths.renameGroupForId(id);

  /// Deterministic conversation ID (SHA-256 of sorted pubkeys).
  final String conversationId;

  /// The other members, as the open conversation knew them. A link has none,
  /// and the members are then read from the conversation row.
  final List<String> participantPubkeys;

  /// The group's name, as the open conversation knew it. A link has none,
  /// and it is then read from the conversation row.
  final String? currentName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dmRepository = ref.watch(dmRepositoryProvider);
    final currentPubkey = ref.watch(
      nostrSessionProvider.select((session) => session.signedInPubkey),
    );
    final isDmRestricted = ref.watch(isDmRestrictedProvider);
    final officialAccounts = ref.watch(officialAccountsServiceProvider);
    // Rebuilds on a block or unblock, so Save follows it as the thread does.
    ref.watch(blocklistVersionProvider);
    final blocklistRepository = ref.watch(contentBlocklistRepositoryProvider);

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          key: ValueKey((
            conversationId,
            dmRepository,
            currentPubkey,
            isDmRestricted,
            officialAccounts,
          )),
          create: (_) {
            final cubit = ConversationParticipantsCubit(
              dmRepository: dmRepository,
              conversationId: conversationId,
              initialParticipantPubkeys: participantPubkeys,
              isDmRestricted: () => isDmRestricted,
              isApprovedRecipient: officialAccounts.isReadableByProtectedMinor,
            );
            runDetached(
              cubit.load(),
              'load group members to rename',
              logName: 'RenameGroupPage',
              category: LogCategory.ui,
            );
            return cubit;
          },
        ),
        BlocProvider(
          key: ValueKey((conversationId, dmRepository, currentPubkey)),
          create: (_) {
            final cubit = RenameGroupCubit(
              dmRepository: dmRepository,
              conversationId: conversationId,
              currentName: currentName,
            );
            runDetached(
              cubit.load(),
              'load group name',
              logName: 'RenameGroupPage',
              category: LogCategory.ui,
            );
            return cubit;
          },
        ),
      ],
      child: RenameGroupView(isBlockedByUs: blocklistRepository.isBlocked),
    );
  }
}

/// The name field and Save, read from [RenameGroupCubit].
class RenameGroupView extends StatelessWidget {
  @visibleForTesting
  const RenameGroupView({required this.isBlockedByUs, super.key});

  /// Whether the viewer blocked a member. A group with every member blocked
  /// is read-only, here as in its thread (#7025, #10150).
  final bool Function(String pubkey) isBlockedByUs;

  @override
  Widget build(BuildContext context) {
    final participants = context.watch<ConversationParticipantsCubit>().state;
    if (participants.status == ConversationParticipantsStatus.denied) {
      return const DeniedConversationRedirect();
    }
    // A group is the viewer and at least two others: one other member is a
    // one-to-one, and none is a conversation that could not be resolved.
    final canRename =
        participants.status == ConversationParticipantsStatus.ready &&
        participants.participantPubkeys.length >= 2 &&
        resolveDmThreadWritability(
              participantPubkeys: participants.participantPubkeys,
              isBlockedByUs: isBlockedByUs,
            ) ==
            DmThreadWritability.writable;
    final isLoading = context.select(
      (RenameGroupCubit cubit) =>
          cubit.state.status == RenameGroupStatus.loading,
    );
    return BlocListener<RenameGroupCubit, RenameGroupState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        switch (state.status) {
          case RenameGroupStatus.saved:
            context.safePop(fallback: _conversationPath(context));
          case RenameGroupStatus.failed:
            final message = context.l10n.inboxRenameGroupFailed;
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                DivineSnackbarContainer.snackBar(message, error: true),
              );
            runDetached(
              SemanticsService.sendAnnouncement(
                View.of(context),
                message,
                Directionality.of(context),
              ),
              'announce failed group rename',
              logName: 'RenameGroupPage',
              category: LogCategory.ui,
            );
          case RenameGroupStatus.loading:
          case RenameGroupStatus.editing:
          case RenameGroupStatus.saving:
            break;
        }
      },
      child: Scaffold(
        backgroundColor: context.vineColors.surface,
        appBar: DiVineAppBar(
          title: context.l10n.inboxRenameGroup,
          showBackButton: true,
          // A link opens this screen with nothing under it; fall back to the
          // conversation it belongs to.
          onBackPressed: () =>
              context.safePop(fallback: _conversationPath(context)),
          backgroundColor: context.vineColors.surface,
        ),
        body: ClipRRect(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(VineTheme.bottomSheetBorderRadius),
          ),
          child: ColoredBox(
            color: context.vineColors.surfaceContainerHigh,
            // Fills the screen: the form alone is only as tall as its field.
            child: SizedBox.expand(
              child: isLoading
                  ? const Center(child: DivineCircularProgressIndicator())
                  : _RenameForm(canRename: canRename),
            ),
          ),
        ),
      ),
    );
  }

  static String _conversationPath(BuildContext context) =>
      ConversationPage.pathForId(
        context.read<ConversationParticipantsCubit>().conversationId,
      );
}

class _RenameForm extends StatefulWidget {
  const _RenameForm({required this.canRename});

  /// Whether the members are known, form a group, and can be written to.
  final bool canRename;

  @override
  State<_RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<_RenameForm> {
  // Built once the name is known: the form is not shown while it loads.
  late final TextEditingController _controller = TextEditingController(
    text: context.read<RenameGroupCubit>().state.name,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    // Done on the keyboard gets here even while Save is off.
    if (!widget.canRename) return;
    final participants = context.read<ConversationParticipantsCubit>().state;
    runDetached(
      context.read<RenameGroupCubit>().save(participants.participantPubkeys),
      'rename group',
      logName: 'RenameGroupPage',
      category: LogCategory.ui,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select(
      (RenameGroupCubit cubit) =>
          cubit.state.status == RenameGroupStatus.saving,
    );
    final canSave = context.select(
      (RenameGroupCubit cubit) => cubit.state.canSave,
    );
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 24,
        children: [
          DivineTextField(
            controller: _controller,
            labelText: context.l10n.inboxGroupNameLabel,
            filled: true,
            fillColor: context.vineColors.surfaceContainer,
            primaryWhenFilled: true,
            autofocus: true,
            enabled: !isSaving,
            maxLength: maxDmGroupSubjectLength,
            // A name is one line: each run of pasted breaks becomes a space.
            // maxLines: 1 adds Flutter's own filter first, which drops a bare
            // line feed before this one sees it.
            maxLines: 1,
            inputFormatters: [
              FilteringTextInputFormatter.deny(
                dmLineBreakRuns,
                replacementString: ' ',
              ),
            ],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onChanged: context.read<RenameGroupCubit>().nameChanged,
            onSubmitted: (_) => _save(),
          ),
          DivineButton(
            label: context.l10n.inboxRenameGroupSave,
            expanded: true,
            isLoading: isSaving,
            onPressed: canSave && widget.canRename ? _save : null,
          ),
        ],
      ),
    );
  }
}
