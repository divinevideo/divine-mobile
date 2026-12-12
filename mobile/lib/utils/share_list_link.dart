// ABOUTME: Opens the share sheet on a list's web link and reports a failure
// ABOUTME: in a snackbar, for the video-list and people-list screens alike.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:openvine/utils/share_sheet.dart';
import 'package:quest_repository/quest_repository.dart' show QuestAppAction;
import 'package:unified_logger/unified_logger.dart';

/// Shares the list named [name] at its web [path] under
/// [AppConstants.webOrigin].
///
/// A sheet that cannot open is logged and reported in a snackbar on the
/// messenger [context] resolves before the sheet is asked for, while that
/// context remains mounted and its originating route is still current. A share
/// the platform confirms completes the 30 Days of Divine list quest.
Future<void> shareListLink(
  BuildContext context, {
  required String name,
  required String path,
}) async {
  final l10n = context.l10n;
  final messenger = ScaffoldMessenger.of(context);
  final originRoute = ModalRoute.of(context);
  final url = '${AppConstants.webOrigin}$path';
  final reportQuestAction = ProviderScope.containerOf(
    context,
    listen: false,
  ).read(reportQuestActionProvider);
  try {
    final result = await showShareSheet(
      context,
      ShareParams(
        text: l10n.listShareText(name, url),
        subject: l10n.listShareSubject(name),
      ),
    );
    if (result.status == ShareResultStatus.success) {
      reportQuestAction(QuestAppAction.listShared);
    }
  } on Exception catch (error, stackTrace) {
    Log.error(
      'Failed to share list',
      name: 'shareListLink',
      category: LogCategory.ui,
      error: error,
      stackTrace: stackTrace,
    );
    if (context.mounted &&
        messenger.mounted &&
        (originRoute?.isCurrent ?? true)) {
      messenger.showSnackBar(SnackBar(content: Text(l10n.listShareFailed)));
    }
  }
}
