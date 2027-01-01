// ABOUTME: Events for the ProfileEditorBloc
// ABOUTME: Defines actions for saving profile, claiming username, and
// ABOUTME: staging avatar / banner uploads for the current edit session.

part of 'profile_editor_bloc.dart';

/// Base class for all profile editor events.
sealed class ProfileEditorEvent {
  const ProfileEditorEvent();
}

/// Request to save profile and optionally claim a username.
final class ProfileSaved extends ProfileEditorEvent {
  const ProfileSaved({
    required this.pubkey,
    required this.displayName,
    this.about,
    this.website,
    this.username,
    this.externalNip05,
    this.picture,
    this.banner,
    this.isConfirmed = false,
  });

  /// User's public key in hex format.
  final String pubkey;

  /// Display name (required).
  final String displayName;

  /// Bio/about text (optional).
  final String? about;

  /// Website URL from the Kind-0 `website` field (optional).
  final String? website;

  /// Username to claim as `_@username.divine.video` (optional, divine mode).
  final String? username;

  /// Full external NIP-05 identifier (optional, external mode).
  ///
  /// When provided, this is used directly as the NIP-05 value without
  /// constructing a divine.video identifier. No username claiming is performed.
  final String? externalNip05;

  /// Profile picture URL (optional).
  final String? picture;

  /// Banner field - can be a hex color (e.g., "0x33ccbf") or URL (optional).
  final String? banner;

  /// Whether the user already agreed to create a new profile, so the save
  /// goes out without [ProfileEditorStatus.confirmationRequired].
  final bool isConfirmed;
}

/// Request to save only the NIP-05-related profile identity fields.
///
/// The BLoC queues its own NIP-05 editor state as a settings-only save, which
/// takes every unrelated field from the profile as it is at publish time, so
/// settings screens do not need to mirror those fields.
final class ProfileNip05Saved extends ProfileEditorEvent {
  const ProfileNip05Saved({required this.currentProfile});

  final UserProfile currentProfile;
}

/// The question behind [ProfileEditorStatus.confirmationRequired] is no longer
/// on screen, whatever the answer was, so the next save can ask it again.
final class ProfileSaveConfirmationClosed extends ProfileEditorEvent {
  const ProfileSaveConfirmationClosed();
}

/// Sets the initially-loaded text profile fields and current edit values.
final class InitialProfileFieldsSet extends ProfileEditorEvent {
  const InitialProfileFieldsSet({
    required this.displayName,
    required this.about,
    required this.website,
  });

  final String displayName;
  final String about;
  final String website;
}

/// Event triggered when display name text changes.
final class DisplayNameChanged extends ProfileEditorEvent {
  const DisplayNameChanged(this.displayName);

  final String displayName;
}

/// Event triggered when bio/about text changes.
final class AboutChanged extends ProfileEditorEvent {
  const AboutChanged(this.about);

  final String about;
}

/// Event triggered when website text changes.
final class WebsiteChanged extends ProfileEditorEvent {
  const WebsiteChanged(this.website);

  final String website;
}

/// User intentionally discarded the current profile edit session.
final class ProfileEditDiscarded extends ProfileEditorEvent {
  const ProfileEditDiscarded();
}

/// Sets the user's existing claimed username after profile load.
final class InitialUsernameSet extends ProfileEditorEvent {
  const InitialUsernameSet(this.username);

  /// The user's current claimed username extracted from their NIP-05.
  final String username;
}

/// Event triggered when username text changes.
final class UsernameChanged extends ProfileEditorEvent {
  const UsernameChanged(this.username);

  /// The new username value from the text field.
  final String username;
}

/// Event triggered when the NIP-05 mode changes.
final class Nip05ModeChanged extends ProfileEditorEvent {
  const Nip05ModeChanged(this.mode);

  /// The new NIP-05 mode (divine.video or external).
  final Nip05Mode mode;
}

/// Event triggered when external NIP-05 text changes.
final class ExternalNip05Changed extends ProfileEditorEvent {
  const ExternalNip05Changed(this.nip05);

  /// The new external NIP-05 value from the text field.
  final String nip05;
}

/// Sets the user's existing external NIP-05 after profile load.
final class InitialExternalNip05Set extends ProfileEditorEvent {
  const InitialExternalNip05Set(this.nip05);

  /// The user's current external NIP-05 identifier.
  final String nip05;
}

/// The settled profile carries no NIP-05, so the handle or external address
/// seeded from an older copy no longer exists.
///
/// Resets the value and its baseline together, so Save neither publishes the
/// stale identifier back nor treats its absence as the user removing it.
final class InitialNip05Cleared extends ProfileEditorEvent {
  const InitialNip05Cleared();
}

/// Re-check a previously reserved username to see if support has released it.
final class UsernameRechecked extends ProfileEditorEvent {
  const UsernameRechecked();
}

/// Sets the user's existing persisted profile picture URL after profile load.
///
/// Mirrors what the user's kind 0 currently advertises. The avatar widget
/// renders this when no staged change is present for the session.
final class InitialPersistedPictureSet extends ProfileEditorEvent {
  const InitialPersistedPictureSet(this.pictureUrl);

  /// The picture URL from the user's currently persisted kind 0, or `null`
  /// if the user has no profile yet or no picture set.
  final String? pictureUrl;
}

/// Request to upload a new profile picture for the current edit session.
///
/// [bytes] are the cropped JPEG produced by the crop editor — every pick
/// (native and web) is cropped to bounded bytes before dispatch. The bloc
/// handles the upload via the injected `BlossomUploadService` and stages the
/// resulting CDN URL on success. Save remains the only path that publishes a
/// kind 0 — this event does **not** trigger publish.
final class ProfilePictureUploadRequested extends ProfileEditorEvent {
  const ProfilePictureUploadRequested({
    required this.pubkey,
    required this.bytes,
    required this.filename,
    this.mimeType = 'image/jpeg',
  });

  /// User's public key in hex format. Required by the upload service for
  /// the BUD-01 auth event.
  final String pubkey;

  /// In-memory cropped JPEG bytes to upload.
  final Uint8List bytes;

  /// Filename for the bytes payload. Used by the metadata stripper to
  /// preserve / normalize the extension.
  final String filename;

  /// MIME type. Defaults to `image/jpeg`.
  final String mimeType;
}

/// Clears any staged profile picture for the current edit session.
///
/// Used when the user explicitly removes their pick before saving. After
/// this fires, the avatar reverts to the persisted picture (or
/// placeholder) and a subsequent Save publishes whatever the persisted
/// value already was.
final class ProfilePictureUploadCleared extends ProfileEditorEvent {
  const ProfilePictureUploadCleared();
}

/// Stages removal of the profile picture.
///
/// The counterpart to [ProfileBannerCleared], and the stronger form of
/// [ProfilePictureUploadCleared]: that one only drops an unsaved pick, while
/// this makes Save publish `null` over a picture already on the user's kind 0.
/// Staging a new picture — uploaded or pasted — cancels the removal.
final class ProfilePictureCleared extends ProfileEditorEvent {
  const ProfilePictureCleared();
}

/// Stages a profile picture URL the user pasted manually.
///
/// Used by the manual-URL entry sheet. Bypasses the upload step because
/// the bytes are already hosted somewhere; we just need to stage the URL
/// for the Save step to write into kind 0.
final class ProfilePictureUrlSet extends ProfileEditorEvent {
  const ProfilePictureUrlSet(this.url);

  /// The picture URL the user entered. Empty string clears the staged
  /// picture (effectively the same as [ProfilePictureUploadCleared]).
  final String url;
}

/// Sets the user's existing persisted banner value after profile load.
///
/// Mirrors what the user's kind 0 currently advertises. The banner string
/// can be either a CDN URL or a hex color (e.g. `0x33ccbf`); the bloc
/// classifies it and seeds [ProfileEditorState.pendingBannerColor] when it
/// looks like a color so the color picker pre-selects.
final class InitialPersistedBannerSet extends ProfileEditorEvent {
  const InitialPersistedBannerSet(this.banner);

  /// The banner value from the user's currently persisted kind 0, or
  /// `null` if the user has no profile yet or no banner set.
  final String? banner;
}

/// Request to upload a new banner image for the current edit session.
///
/// [bytes] are the cropped JPEG produced by the crop editor — every pick
/// (native and web) is cropped to bounded bytes before dispatch. The bloc
/// handles the upload via the injected `BlossomUploadService` and stages the
/// resulting CDN URL on success. Save remains the only path that publishes a
/// kind 0 — this event does **not** trigger publish.
final class ProfileBannerUploadRequested extends ProfileEditorEvent {
  const ProfileBannerUploadRequested({
    required this.pubkey,
    required this.bytes,
    required this.filename,
    this.mimeType = 'image/jpeg',
  });

  /// User's public key in hex format.
  final String pubkey;

  /// In-memory cropped JPEG bytes to upload.
  final Uint8List bytes;

  /// Filename for the bytes payload. Used by the metadata stripper to
  /// preserve / normalize the extension.
  final String filename;

  /// MIME type. Defaults to `image/jpeg`.
  final String mimeType;
}

/// User picked a banner color. Mutually exclusive with an uploaded image —
/// selecting a color clears any staged banner image URL.
final class ProfileBannerColorSelected extends ProfileEditorEvent {
  const ProfileBannerColorSelected(this.color);

  /// The selected color. The bloc serializes this into a hex string when
  /// publishing kind 0 via [ProfileEditorState.effectiveBanner].
  final Color color;
}

/// User typed or pasted a banner image URL rather than uploading a file.
///
/// The mirror of [ProfilePictureUrlSet] for the banner. An empty string
/// clears the staged URL.
final class ProfileBannerUrlSet extends ProfileEditorEvent {
  const ProfileBannerUrlSet(this.url);

  /// The URL to stage. Empty clears any prior staged change.
  final String url;
}

/// User explicitly cleared the banner. Drops both the staged image URL and
/// the staged color; Save will publish `null` for the banner field.
final class ProfileBannerCleared extends ProfileEditorEvent {
  const ProfileBannerCleared();
}
