// ABOUTME: Outgoing video DM models: an entry's phase, failure and progress,
// ABOUTME: and how a send request ended, shared by the outbox, bloc and UI.

import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/services/dm_video_encryption.dart';

/// Size limit for a picked video, in whole megabytes, for display copy.
const int videoDmMaxMegabytes = dmVideoMaxPlaintextBytes ~/ (1024 * 1024);

/// Where an [OutgoingVideoDm] is in its send.
enum OutgoingVideoDmPhase {
  /// Waiting for the sends ahead of it.
  queued,

  /// A library clip's C2PA credential is being checked.
  checking,

  /// The plaintext file is being encrypted for upload.
  encrypting,

  /// The ciphertext is being uploaded to Blossom.
  uploading,

  /// The kind 15 file message is being published to relays.
  publishing,

  /// The recipient's gift wrap reached a relay; in a group, every member's.
  sent,

  /// The send ended without delivering; see [OutgoingVideoDm.failure].
  failed,
}

/// Why an [OutgoingVideoDm] ended [OutgoingVideoDmPhase.failed].
enum OutgoingVideoDmFailure {
  /// The file exceeds [dmVideoMaxPlaintextBytes]; nothing was uploaded.
  tooLarge,

  /// A library clip failed its C2PA camera-capture check and is not an
  /// archived Vine. It waits, with the rest of its batch, until the sender
  /// sends it anyway as a plain video or removes it.
  clipNotVerified,

  /// The upload broke off because the connection failed. Retrying redoes the
  /// whole pipeline, which can succeed once the connection is back.
  connectionLost,

  /// The media server answered the upload with a server error. Retrying
  /// redoes the whole pipeline, which can succeed once the server recovers.
  serverError,

  /// The send did not complete. Retrying publishes a finished upload again,
  /// or otherwise redoes the whole pipeline.
  failed,
}

/// How a finished send request ended.
enum VideoDmOutcomeStatus {
  /// Everything in the request went out.
  sent,

  /// The file was too large to send.
  tooLarge,

  /// A library clip failed its C2PA camera-capture check, so the batch waits
  /// for the sender to send it anyway or remove it.
  clipNotVerified,

  /// The upload broke off because the connection failed.
  connectionLost,

  /// The media server answered the upload with a server error.
  serverError,

  /// The send did not complete.
  failed,
}

/// One outgoing video DM, from the moment it is requested until its message
/// row is on screen or it is removed.
class OutgoingVideoDm extends Equatable {
  /// Creates an [OutgoingVideoDm].
  const OutgoingVideoDm({
    required this.id,
    required this.conversationId,
    required this.recipientPubkeys,
    required this.localPath,
    required this.requestedAt,
    this.createdAt,
    this.stalledAt,
    this.clip,
    this.batchId,
    this.frame,
    this.phase = OutgoingVideoDmPhase.queued,
    this.uploadProgress,
    this.failure,
    this.rumorEventId,
    this.sentFramePath,
    this.isDraft = false,
    this.draftTitle,
    this.draftBlurhash,
  });

  /// Local id, stable for the entry's life.
  final String id;

  /// The conversation the video is sent in.
  final String conversationId;

  /// Hex public keys it is sent to: the peer of a one-to-one chat, or every
  /// other member of a group.
  final List<String> recipientPubkeys;

  /// The picked or library file being sent.
  final String localPath;

  /// The library clip being sent; null for a gallery video.
  final DivineVideoClip? clip;

  /// Shared by the clips of one library pick; null for a gallery video.
  final String? batchId;

  /// When the send was requested.
  final DateTime requestedAt;

  /// The `created_at`, in Unix seconds, its message goes out with, so it
  /// keeps its place among what was sent with it from the field; null to date
  /// the message when it is published.
  final int? createdAt;

  /// When the send stopped to wait on the sender: it failed, or its batch is
  /// held for a clip that failed its check. Null while it is on its way.
  final DateTime? stalledAt;

  /// JPEG bytes of the card frame; null until read, or if it cannot be.
  final Uint8List? frame;

  /// Where the send is.
  final OutgoingVideoDmPhase phase;

  /// Upload completion fraction (0.0 to 1.0); set only while uploading.
  final double? uploadProgress;

  /// Why the send failed; set only when [phase] is failed.
  final OutgoingVideoDmFailure? failure;

  /// The id of the sent message's row, set once its message is built. The
  /// row exists once [phase] is sent, and can show a moment before.
  final String? rumorEventId;

  /// Where this device keeps the frame its message's card shows, once the
  /// message is built; null for a draft, or when no frame could be read.
  final String? sentFramePath;

  /// Whether the file is an editable video project.
  final bool isDraft;

  /// The draft's title, sent so the chat card can name it; null for a video
  /// or an untitled draft.
  final String? draftTitle;

  /// A blurhash of the draft's cover, sent as the message's preview; null for
  /// a video, whose preview is read from the file while it uploads.
  final String? draftBlurhash;

  /// Whether retrying could succeed: a too-large file or a rejected clip
  /// would fail again the same way.
  bool get canRetry =>
      phase == OutgoingVideoDmPhase.failed &&
      switch (failure) {
        OutgoingVideoDmFailure.failed ||
        OutgoingVideoDmFailure.connectionLost ||
        OutgoingVideoDmFailure.serverError => true,
        OutgoingVideoDmFailure.tooLarge ||
        OutgoingVideoDmFailure.clipNotVerified ||
        null => false,
      };

  /// Whether this is a clip that failed its check and can still go out as a
  /// plain video, which the recipient can watch but not add to their clips.
  bool get canSendAnyway =>
      phase == OutgoingVideoDmPhase.failed &&
      failure == OutgoingVideoDmFailure.clipNotVerified;

  /// Returns a copy with the given fields replaced. Nullable fields take a
  /// getter so they can be cleared: `uploadProgress: () => null`.
  OutgoingVideoDm copyWith({
    OutgoingVideoDmPhase? phase,
    Uint8List? Function()? frame,
    double? Function()? uploadProgress,
    OutgoingVideoDmFailure? Function()? failure,
    String? Function()? rumorEventId,
    String? Function()? sentFramePath,
    DateTime? Function()? stalledAt,
  }) => OutgoingVideoDm(
    id: id,
    conversationId: conversationId,
    recipientPubkeys: recipientPubkeys,
    localPath: localPath,
    clip: clip,
    batchId: batchId,
    requestedAt: requestedAt,
    createdAt: createdAt,
    stalledAt: stalledAt != null ? stalledAt() : this.stalledAt,
    frame: frame != null ? frame() : this.frame,
    phase: phase ?? this.phase,
    uploadProgress: uploadProgress != null
        ? uploadProgress()
        : this.uploadProgress,
    failure: failure != null ? failure() : this.failure,
    rumorEventId: rumorEventId != null ? rumorEventId() : this.rumorEventId,
    sentFramePath: sentFramePath != null ? sentFramePath() : this.sentFramePath,
    isDraft: isDraft,
    draftTitle: draftTitle,
    draftBlurhash: draftBlurhash,
  );

  @override
  List<Object?> get props => [
    id,
    conversationId,
    recipientPubkeys,
    localPath,
    clip,
    batchId,
    requestedAt,
    createdAt,
    stalledAt,
    frame,
    phase,
    uploadProgress,
    failure,
    rumorEventId,
    sentFramePath,
    isDraft,
    draftTitle,
    draftBlurhash,
  ];
}

/// How one send request (a single video, or a whole clip batch) ended.
class VideoDmSendOutcome extends Equatable {
  /// Creates a [VideoDmSendOutcome].
  const VideoDmSendOutcome({
    required this.conversationId,
    required this.recipientPubkeys,
    required this.status,
    required this.sentCount,
    required this.total,
    this.isDraft = false,
  });

  /// The chat this result belongs to, used to suppress an on-screen toast.
  final String conversationId;

  /// Whether the send was for an editable video project.
  final bool isDraft;

  /// Whom it was sent to, used to name the chat in the UI layer: the peer of
  /// a one-to-one chat, or every other member of a group.
  final List<String> recipientPubkeys;

  /// The terminal status: [VideoDmOutcomeStatus.sent] when everything went
  /// out.
  final VideoDmOutcomeStatus status;

  /// How many videos were delivered before the request ended.
  final int sentCount;

  /// How many videos the request held.
  final int total;

  /// Whether some, but not all, videos went out.
  bool get isPartial => sentCount > 0 && sentCount < total;

  @override
  List<Object?> get props => [
    conversationId,
    recipientPubkeys,
    status,
    sentCount,
    total,
    isDraft,
  ];
}
