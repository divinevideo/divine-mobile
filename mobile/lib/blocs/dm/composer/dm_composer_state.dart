part of 'dm_composer_cubit.dart';

/// Something picked to send that waits in the message field until the
/// person taps send.
sealed class DmComposerAttachment extends Equatable {
  const DmComposerAttachment({required this.id});

  /// Tells this attachment apart from the others in the field.
  final int id;
}

/// A clip recorded with the camera or picked from the clip library.
final class DmComposerClip extends DmComposerAttachment {
  const DmComposerClip({required super.id, required this.clip});

  final DivineVideoClip clip;

  @override
  List<Object?> get props => [id, clip];
}

/// A video picked from the phone's gallery.
final class DmComposerGalleryVideo extends DmComposerAttachment {
  const DmComposerGalleryVideo({
    required super.id,
    required this.file,
    this.frame,
  });

  final File file;

  /// A JPEG frame of the video to show in the field, once it has been read.
  final Uint8List? frame;

  DmComposerGalleryVideo withFrame(Uint8List frame) =>
      DmComposerGalleryVideo(id: id, file: file, frame: frame);

  @override
  List<Object?> get props => [id, file.path, frame];
}

/// One of the person's drafts, sent as an editable project.
final class DmComposerDraft extends DmComposerAttachment {
  const DmComposerDraft({required super.id, required this.draft});

  final DraftSummary draft;

  @override
  List<Object?> get props => [id, draft];
}

/// A Divine sticker, sent as a message of its own.
final class DmComposerSticker extends DmComposerAttachment {
  const DmComposerSticker({required super.id, required this.sticker});

  final StickerData sticker;

  @override
  List<Object?> get props => [id, sticker];
}

/// Where sending the waiting attachments stands.
enum DmComposerStatus {
  /// Nothing is being sent.
  idle,

  /// The attachments are going out, a draft being exported first.
  sending,

  /// A draft could not be read or exported.
  draftFailed,

  /// A draft is larger than a message can carry.
  draftTooLarge,

  /// This account may not message the recipient.
  blocked,

  /// The person has blocked the recipient.
  recipientBlockedByUs,

  /// The recipient is a retired account nobody reads.
  retiredRecipient,
}

class DmComposerState extends Equatable {
  const DmComposerState({
    this.attachments = const [],
    this.status = DmComposerStatus.idle,
    this.nextId = 0,
  });

  /// What waits in the field, in the order it was picked and is sent.
  final List<DmComposerAttachment> attachments;

  final DmComposerStatus status;

  /// The id the next attachment gets.
  final int nextId;

  bool get isSending => status == DmComposerStatus.sending;

  /// Whether a clip waits, which the recipient can add to their own clips.
  bool get hasClips => attachments.any((a) => a is DmComposerClip);

  /// Whether a draft waits, which shares its clips and edit history.
  bool get hasDrafts => attachments.any((a) => a is DmComposerDraft);

  /// Whether a sticker waits.
  bool get hasStickers => attachments.any((a) => a is DmComposerSticker);

  DmComposerState copyWith({
    List<DmComposerAttachment>? attachments,
    DmComposerStatus? status,
    int? nextId,
  }) => DmComposerState(
    attachments: attachments ?? this.attachments,
    status: status ?? this.status,
    nextId: nextId ?? this.nextId,
  );

  @override
  List<Object?> get props => [attachments, status, nextId];
}
