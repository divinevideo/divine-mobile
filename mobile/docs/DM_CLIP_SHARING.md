# Sharing clips in direct messages

Co-creation from a conversation (#7992): people can send each other clips from
their clip library in a DM or a group, and the recipient can add a received
clip to their own library, edit it, send it on, or post it. A clip keeps the proof that
it was shot with the Divine camera through every edit (#9893), and everyone who
recorded or edited it along the way is credited. Joint projects are a later
phase.

## What travels

A clip goes out through the existing encrypted video pipeline
(`DmVideoSendService`): the file is AES-GCM encrypted, the ciphertext is
uploaded to Blossom, and a NIP-17 kind 15 file message carries the key.
Nothing about the transport is new.

The only addition is one rumor tag, written by `DmClipTag`:

```json
["divine-clip", "square"]
```

- It marks the message as a raw clip rather than a finished video, so the
  recipient's app labels the card as a clip. **Add to clips** is offered on
  every received encrypted video, tagged or not, since the C2PA check alone
  decides admission.
- Its value is the clip's target aspect ratio (`square` or `vertical`). A
  recording keeps the camera's full frame and the crop is applied later, so
  the file alone does not say which crop the clip was recorded for. An
  unknown value falls back to deriving the crop from the file.
- The tag is sender-asserted and is only a display hint. It never decides
  whether a clip may enter the library.

Other NIP-17 clients ignore the unknown tag and show an ordinary video.

## How a clip is signed

Every signing step embeds the signed-in account's creator binding
(`video.divine.nostr.creator_binding`) in the manifest it writes, so a clip's
history names who recorded and who edited it. It is a Nostr signature over the
digest of that manifest's hard binding, the `c2pa.hash.*` assertion holding the
hash of the file; [the protocol](CAWG_IDENTITY_PUBLISHING_PROTOCOL.md#version-2-manifest-binding)
defines the digest. Identities that cannot sign a canonical payload (NIP-46,
NIP-55 and NIP-07 signers) sign without one.

The hard binding depends on the size of the manifest, and the binding is part
of the manifest, so `C2paCreatorBindingSigner` signs in two passes:

1. A layout pass writes the manifest with a placeholder binding of the same
   size, a signature of zeros and the certificates from ProofSign's signing
   configuration, which it fetches first. The hard binding is read out of
   that file and the file is deleted.
2. The account signs the digest, and ProofSign signs the manifest with the
   real binding in place of the placeholder.

ProofSign is asked for one signature, as before. When the first pass or the
account's signature fails, the file is signed without a binding.

Both passes have to give the same hard binding, or the credit is lost. That
rests on the C2PA library, the plugin's builder settings and ProofSign's
certificates, so the app compares the two after signing and reports a
difference to Crashlytics.

- **Recording.** A Divine recording is C2PA-signed by ProofSign at capture,
  with a `c2pa.created` action whose `digitalSourceType` is `digitalCapture`.
- **Edits.** Saving a clip to the library from the editor, merging clips, and
  posting a video all sign the output as what it is: an edit of the media it
  was made from, never a fresh capture. One video makes it an edit
  (`c2pa.opened` with the source as `parentOf`, plus `c2pa.edited`); several
  make it a composite (`c2pa.created`, every video a `componentOf`). Its source
  type is `compositeCapture` when every history it embeds, images and sounds
  included, names nothing but captures, and plain `composite` otherwise. Each
  source's own manifest is embedded with it.
- **Editor intermediates.** Reversing, transforming, keying, freezing a frame
  and filling a placeholder render new files without a manifest. The clip
  remembers what they were made from (`DivineVideoClip.derivedFrom`) and keeps
  those files, so the next signing step names the original footage instead.
- **Other media.** A chroma-key backdrop, a placeholder photo and the sound
  tracks are listed as `componentOf` ingredients: with their own manifest when
  they have one, as a plain declaration when they do not.
- **No fabricated provenance.** Every video source must carry a manifest. When
  one does not, such as a gallery import or stop-motion stills, the output is
  left without a C2PA manifest rather than signed with part of its history. The
  editor does not offer to retry signing then, since a retry cannot change it.
- **Recordings signed late.** A recording whose capture signing failed, for
  example offline, keeps the hash the camera wrote
  (`DivineVideoClip.recordingSha256`), and every clip edited from it carries
  that hash in its sources (`C2paEditSource.recordingSha256`). It is signed as
  a capture the next time it is sent or used in an edit, but only while the
  file still matches that hash; nothing else is ever signed as a capture after
  the fact. While such a recording is still unsigned, an edit of it is left
  unsigned too, and the editor offers to retry signing.

  A clip does not always carry the hash itself. The capture proof can come
  back after the take was saved to the clip library, so the library entry is
  given the hash then (`ClipLibraryService.rememberRecordingHash`), and later
  saves of the entry from an older copy keep it. An edit made before the proof
  came back names its sources without it, and so do a recording used as a
  chroma-key backdrop and the footage under a key. Signing therefore also
  looks the hash up by file name in the account's clip library
  (`ClipLibraryService.recordingHashesByFileName`), which covers all of them.

## The C2PA check

Before a received clip is added to the library, `ClipProvenanceVerifier` reads
the decrypted file's manifest and requires all of:

1. **A manifest signed by a trusted ProofSign signer.** The reader is given
   exactly the ProofSign trust anchors and nothing else (`trust_anchors`,
   plus `allowed_list` because the anchors are self-signed end-entity
   certificates). A manifest from any other signer is rejected even when it
   claims a camera capture.
2. **No validation failure.** The reader reports `validation_state: Trusted`
   and no failure code, so the video still matches the hash it was signed
   over.
3. **A history that ends in camera captures.** The active manifest is a
   capture, an edit of exactly one video, or a composite of videos. Following
   every video ingredient, each must carry its own manifest, signed by a
   trusted ProofSign signer and valid when it was edited, and lead the same
   way to `c2pa.created` / `digitalCapture` recordings. The reader reports an
   ingredient's signer only where it differs from what was recorded when the
   ingredient was added, and the app records every ingredient as untrusted
   because it signs without trust anchors, so a trusted ingredient is one the
   reader reports as `signingCredential.trusted`. A video ingredient without a
   manifest or that trusted signer, one recorded with a failure, an `inputTo`
   ingredient, a cycle or a chain deeper than 16 steps fails the clip. A
   recording used twice in one history, such as on its own and through an
   edit of it, is fine. Images and sounds may be declared without a manifest.
4. **No other source type anywhere.** Every action in every manifest of the
   store that names a `digitalSourceType` names `digitalCapture` or
   `compositeCapture`, so a generative (`trainedAlgorithmicMedia`,
   `compositeWithTrainedAlgorithmicMedia`, …) ingredient fails the clip.

The check also returns the accounts whose creator bindings in that history
name the manifest they sit in, which is how the credits below reach every hop.
It recomputes the digest of each manifest's hard binding from the clip. A
binding that names another digest, such as one copied out of another clip,
credits nobody, and the clip itself still passes.

A credit proves that the account signed for the footage the manifest was
written for. It does not prove the account made that footage, or agreed to
anything else the manifest says: the actions and the ingredients are what the
app that signed the step claimed, and are only as strong as the ProofSign
signature around them. The hard binding covers the footage and the size of the
manifest, not its content. Anyone who holds a signed clip and can have ProofSign
sign could therefore put another manifest of exactly that size around the same
footage, and the binding would still credit the account.

Clips signed before #9981 carry version 1 bindings, which sign the hash of the
file as it was before signing. Nothing in the clip shows which file that was,
so those bindings credit nobody.

The check runs entirely on the device. The private clip is never sent
anywhere to be checked, and remote manifests and OCSP are never fetched.

Footage signed by other C2PA cameras, such as a phone that signs its own
recordings, is not admitted. The reasons, and the rules that would apply if
that changes, are in
[C2PA_EXTERNAL_CAPTURE_SIGNERS.md](C2PA_EXTERNAL_CAPTURE_SIGNERS.md).

The sender runs the same check before uploading, so a clip the recipient could
never add is not sent, after first signing any of their own recordings left
unsigned. That check is a convenience only: when it cannot run, the clip is
sent and the recipient's check still decides.

### Trust anchors

`C2paTrustAnchorService` fetches Divine's canonical bundle from
`https://proofsign.divine.video/.well-known/c2pa-trust-anchors.pem`, the same
one the server-side verifier (Inquisitor) reads. It is not derived from the
build's signing endpoint: production builds sign through a ProofSign
deployment that publishes no bundle of its own, and a clip has to verify the
same way whichever build recorded it. The anchors rotate, so they are fetched
rather than built into the app:

| Age of the cached bundle | Behaviour |
|---|---|
| under 1 hour | used without a request |
| 1 hour to 7 days | refetched; the cached bundle is the offline fallback |
| over 7 days | refetched; no fallback, the check reports it cannot run |

A clip that fails as untrusted against a cached bundle is checked once more
against a freshly fetched one, so a key rotation within the hour does not
reject genuine clips.

The bundle must contain an anchor for the chain that actually signs
recordings: either the signer certificates themselves or a CA above them
(the ProofSign intermediate or root CA). A bundle that lists only a different
signer makes every genuine clip fail as untrusted — the check fails closed,
so nothing unverified gets in, but nothing verified does either.

### Outcomes

| Result | What the recipient sees |
|---|---|
| verified | the clip is added to their library |
| no credentials, and the exact file of an archived Vine | the Vine is added to their library (see [Archived Vines](#archived-vines)) |
| no credentials and not an archived Vine, untrusted signer, invalid, not a camera capture | "We couldn't confirm this was shot with the Divine camera…" — nothing is saved |
| check could not run (offline without anchors), or it could not be told whether the file is a published post or an archived Vine | "Couldn't check this clip right now…" — try again later |

On the sending side, every picked clip is checked before the first upload. If
one fails a check that ran and is not an archived Vine, none of them is sent,
and the sender sees "We couldn't confirm this clip was shot with the Divine
camera, so it can't be sent as a clip." When it cannot be told whether a clip
is an archived Vine, it goes out like one whose check could not run. Clips then go out one after another and keep going if the
sender leaves the chat; the outcome is reported wherever they are. If a later
upload fails, the ones before it are already sent and the sender sees how many
went out ("Sent 2 of 3").

The attach menu tells the sender, before they pick anything, that the
recipient can add what they send to their clips and post it, and that they
will be credited. That applies to gallery videos too, since "Add to clips" is
offered on every received video and only the check decides.

C2PA reading exists on Android and iOS only, so clip sharing is offered on
those platforms; elsewhere the attach button still sends a gallery video.

## In the library

`VideoClipImportService.importReceivedClip` copies the decrypted file into the
documents directory, like any other library clip, and stores:

- the sender's pubkey as the clip's first source credit, followed by every
  other account the verified history names except the recipient's own, and
- a proof record naming the verified manifest (`proofManifestJson`).

The file keeps the sender's manifest, so an edit of the clip, and the post it
ends up in, is signed with the whole history as an ingredient.

Saving the same message again returns the clip already in the library, and
restores it when it is in the trash.

The source credit is public once the clip is used. A video the recipient posts
with a received clip in it carries the credited account as a clip-source `p`
tag, so it is named and notified. For footage the sender recorded, that is the
sender, with no `a` tag, since there is no post to point to; anyone reading the
post can therefore tell the footage came from that account directly. The
sender is told about this in the attach menu.

A forwarded post passes the check like any edit, but its signed history does
not say it was published. Its file is the post's exact file, though, so before
importing, the clip's SHA-256 is looked up on
Divine's media server (`GET /<sha256>/provenance`, which names the account that
uploaded it). A match credits whoever published the post, linked to it with an
`a` tag the way a clip imported from a published video is, and not the person
who forwarded it. If the lookup cannot run, nothing is imported and the
recipient is asked to try again rather than credit the wrong person.

The app names a post after its file: the `d` tag is the uploaded file's
SHA-256. So the post is read at the address `34236:<uploader>:<sha256>` (then
`34235:…`), through `VideosRepository.fetchLatestVideoRevision`. That read
ignores the viewer's feed and content filters, and it finds a post however long
after its upload it was edited.

### Archived Vines

An archived Vine was filmed years before Divine existed, so its file carries no
C2PA manifest and fails the check as having no credentials. A Vine the server
verifies can be added to clips from the feed without one, though, so a received
copy of it is let in too, as long as it is the archive's exact file:

- Only a file with no manifest at all is looked at. One whose manifest fails
  is footage claiming a history it cannot show, and stays out.
- Its SHA-256 is looked up on the relays as the `x` tag of a video event
  (`VideosRepository.getVideosByFileHash`). The media server cannot answer
  this: for older Vines it names the archive's importer rather than the viner
  as the owner, so there is no post at the address the forwarded-post lookup
  reads.
- A post that says it is a Vine (`platform` `vine`) and names that file
  identifies it once the server verifies that post as an archived Vine; when
  several do, the oldest is taken. The feed's **Add to clips** relies on the
  same verification, so a Vine let in this way is never one the recipient
  could not have added from the feed.

`VideoClipImportService.importReceivedVine` then stores it the way a feed
import of that post does: credited to the viner and linked to the post,
cropped square, with no proof record. The sender is not credited.

Only the archive's exact file matches. A Vine saved with **Save video** from
the feed is a watermarked re-encode, and an edit that mixes a Vine with other
footage is never signed (see [How a clip is signed](#how-a-clip-is-signed)), so
neither can be told apart from other footage and both stay out. A Vine added
to clips from the feed, sent from the clip library or saved to the gallery
from there, keeps its exact file.

### The credited creator's remix setting

A creator can turn off **Let people remix my videos**, which writes
`divine_allow_video_reuse: false` to their kind 0 (see
`docs/NOSTR_EVENT_TYPES.md`). The feed's **Add to clips** and **Remix this
video** refuse such a creator's videos, and so do both received imports when
someone else forwards that creator's footage: before anything is copied,
`importReceivedClip` checks the account it would credit first — whoever
published a forwarded post — and `importReceivedVine` checks the viner,
through the same `RemixConsentRepository` the feed uses. A blocking account
turns the clip away with "This creator doesn't allow remixes."; an account
whose setting cannot be read turns it away with the retry message the feed
shows. When the file is a published post, that post's own `allow_video_reuse`
answer counts too, read as described under "Divine Reuse Markers" in
[`NOSTR_VIDEO_EVENTS.md`](NOSTR_VIDEO_EVENTS.md#divine-reuse-markers), so a
creator who declined a single video is respected as well. If the search for
the post ends without a match, the account alone is asked; if that search
fails, the clip is turned away with the retry message, because the post may
decline. Footage a creator sends themselves — their own recording, post or
Vine, credited to the sender — is let in whatever their setting says, since
sending it is the creator choosing to share it. Footage crediting the
recipient's own account is never checked either. Only the first credit is
checked; accounts the signed history names after it are not asked.

## Back from the gallery

Saving a clip to the gallery, from the clip library, from a received video's
save button or through the backup of new recordings (see
[Backing up new recordings](#backing-up-new-recordings)), writes the clip's
exact file, so the copy keeps its manifest. The
clips tab's **Add clips from your gallery** action brings such copies back:
it opens the system picker with multiple selection, and every picked video
goes through the same C2PA check before
`VideoClipImportService.importGalleryClip` adds it. A gallery is therefore no
way around the check: a video from another app, a screen recording or a
re-encoded download stays out exactly like an unverified DM clip.

The first time, a sheet explains that only clips shot with the Divine camera
come back and that each is verified with C2PA first; it is shown again until
the user confirms it. After the pick, `GalleryClipImportPage` lists every
picked video with its preview frame. Each row keeps a spinner while it waits
or is checked, then shows a check mark when the clip is in the library, a
prohibition sign when its credential does not prove a Divine capture or its
creator does not allow remixes, or a warning when a check could not run. A video whose footage is already in the
library gets a muted check mark and "Already in your clips".

- **The pickers hand over the original bytes.** Android's photo picker streams
  the file into the app cache unchanged, and iOS's PHPicker is asked for the
  current representation, so it does not transcode. Only MP4 and QuickTime
  files are given to the C2PA reader. The picker's temporary copies are
  deleted once each video is handled; the library keeps its own copy.
- **Credits come from the file alone**, since nobody sent it. A file that is a
  post already published on Divine credits whoever published it, linked with
  an `a` tag, after the same media-server lookup as a received clip. Otherwise
  every account the verified history names is credited except the one whose
  library it goes into, so an own recording comes back without a credit and an
  edit of a friend's clip still credits the friend. The publisher credit
  follows the same rule, so an own post comes back without a credit too. The
  same rule now applies to received clips: nobody is credited as the source of
  their own footage.
- **Someone else's post needs their consent.** A file that is a post another
  account published goes through the same check as a forwarded one (see
  [The credited creator's remix setting](#the-credited-creators-remix-setting)):
  a decline keeps it out, and an answer that cannot be read asks for a retry.
  An own post always comes back.
- **Footage the library already holds is not added twice.** A clip outside
  the trash whose proof record names the same C2PA manifest, such as the
  recording the copy was saved from, a received clip or an earlier import,
  makes the row read "Already in your clips". A manifest's label is unique to
  the signing that wrote it, so the same label means the same signed footage.
- **The id comes from the account and the file's SHA-256**
  (`gallery_clip_<owner pubkey>_<sha256>`). Clips share one table across the
  accounts on a device, so a second account importing the same file gets its
  own clip. An earlier import of the same file that is in this library's trash
  is restored rather than copied again; saving over a trashed row would leave
  it in the trash. Neither import restores another account's trashed clip.
- **The import outlives its page.** `GalleryClipImportCubit` belongs to the
  library, not the page, so leaving the page keeps the check running, each
  clip that passes shows up in the grid as it is added, and the import action
  reopens the page while the import is still running.

The action is offered on Android and iOS only, and not in the library picker
the editor and the DM composer open, which only adds clips already in the
library.

## Backing up new recordings

**Back up recordings to your gallery** in the recorder's camera settings (#10067)
saves a copy of every new camera recording to the gallery, so the phone's own
backup keeps it and the gallery import above can bring it back after a lost
phone, a reinstall or cleared app data. It is off by default: clips are
private until posted, and a copy in the gallery is visible to other apps with
media access and to cloud photo backups, which the switch says. Turning it on
asks for the gallery permission right there, since the copies are written in
the background, where a prompt would come out of nowhere. Like the import, it
is offered on Android and iOS only.

- **A copy on both platforms.** The app keeps its own file and the gallery
  gets a copy (`RecordingGalleryBackupService`), the way WhatsApp's "Save to
  Camera Roll" works on iOS. Storing a recording only once was considered:
  Android could keep the take in a MediaStore folder and the library point at
  it, but iOS has no path into Photos at all, only an asset to export on use.
  Either way the library would depend on files the user can delete or edit in
  another app, and every clip path in the library, drafts and edit sources
  would have to learn about them. The copy costs storage instead: each
  backed-up take is on the device twice.
- **Only signed copies, so they can come back.** The copy is written once the
  take's capture signing settled. A take signed at capture is copied right
  away. One whose signing failed, for example offline, waits as
  `pending` and is signed late, the same way a DM send signs it
  (`NativeProofModeService.signOwnRecordings`, so only a file still matching
  the hash the camera wrote is signed as a capture), then copied. Pending
  backups are finished at startup, when the app comes back to the foreground,
  and after each new take that was signed, once the account's signer can sign
  (a late signature without it would lack the creator binding). One recording
  whose signing still fails ends the pass; the rest wait for the next.
- **Unsignable takes are copied and flagged.** A build that cannot sign, or a
  take without a capture proof, is copied as it is (`savedUnsigned`). The
  gallery import rejects such a copy, so the library marks the clip. A take
  still waiting is marked too.
- **The state lives on the library entry** (`DivineVideoClip.galleryBackup`,
  naming the recording file). Only `ClipLibraryService.setGalleryBackup`
  changes it, and a save of an older copy keeps what the entry holds, so a
  take is never copied twice. A split, duplicate or import of a take is a
  clip of its own and has no backup state. The copy is of the camera's file,
  so a chroma-key bake or any later edit never replaces it, and a chroma-key
  take is backed up as it was shot, without its backdrop.
- **Deleting a clip in Divine leaves its copy.** Trash, the 30-day purge and
  "delete forever" only touch the app's file. A take put in the trash before
  its copy was written waits until it is restored.
- **What is backed up.** New camera recordings only, from the moment the
  setting is on. Stop-motion stills are not: they are never signed and the
  gallery import only takes videos. Received, imported and edited clips are
  not either. The setting is per device, like the gallery; the backups follow
  whichever account recorded them, and a pending one is finished while that
  account is signed in.
- **Where the copy goes.** Through the same `GallerySaveService` as every
  other gallery save: `Pictures/Divine` on Android and the Camera Roll on iOS,
  which keeps the add-only Photos permission.

## Limits

- **Edits need to reach ProofSign.** A library save or merge made offline is
  stored without a manifest and cannot be sent as a clip. It remembers what it
  was made from, so a later edit of it is signed against those sources.
- **Builds without a signing token sign nothing.** Every clip recorded or
  edited in a build without the ProofSign token, such as a local debug build,
  has no manifest and fails the sender's check.
- **Stop-motion has no camera proof.** Its stills are not signed at capture,
  so a video containing stop-motion footage is posted without a C2PA manifest
  and cannot be remixed.
- **Android and iOS only.** Other platforms have no C2PA reader and keep the
  plain gallery attach and save.
- **A gallery copy proves nothing once it changes.** Trimming or editing it in
  the Photos or Gallery app, or exporting it through another app, rewrites the
  file, and it fails the check like any other altered video.
