// ABOUTME: The inbox's words for a file message's preview, in the reader's
// ABOUTME: language.

import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';

/// The inbox's words for a file message of [kind].
String dmFilePreviewText(AppLocalizations l10n, DmFilePreview kind) =>
    switch (kind) {
      DmFilePreview.file => l10n.inboxFilePreviewFile,
      DmFilePreview.photo => l10n.inboxFilePreviewPhoto,
      DmFilePreview.video => l10n.inboxFilePreviewVideo,
      DmFilePreview.audio => l10n.inboxFilePreviewAudio,
    };
