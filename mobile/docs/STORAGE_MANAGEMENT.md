# Storage management

What Settings → Storage measures, what each of its actions removes, and — just
as important — what each one deliberately leaves alone. The screen is
`lib/screens/settings/storage/storage_management_page.dart`, driven by
`StorageCubit` over `StorageManagementService`
(`lib/services/storage_management_service.dart`). The last-resort reset is
`CacheRecoveryService`.

## Where the app's footprint lives

| Root | What sits there | Who reclaims it |
|---|---|---|
| Temporary (`getTemporaryDirectory`) | Feed video cache, image cache, animated sticker cache, the working renders Clear cache matches by name (`TempRenderPatterns`: `trimmed_*`, `cropped_*`, `normalized_*`, `speed_*`, `merged_*`, `merged_audio_*`, `watermarked_*`, `extracted_audio_*`, `strip_*`), the `speed_clips/` cache, the `divine_player_*` scratch directories and unfinished `sound_recordings/`. Split-screen speed intermediates (`split_layout_<clipId>_*.mp4`) and the `voice_effect_audition/` directory are normally cleaned up by their owners, but an interrupted operation can leave them behind; Clear cache does not match them | Clear cache (the named files and directories); Reset app data |
| Documents (`getApplicationDocumentsDirectory`) | Recordings, imports, `divine_<micros>.mp4` renders, finished split-screen layouts (`split_layout_<micros>.mp4`), stop-motion stills, thumbnails, ghost frames, chroma-key and transform outputs, the sound library (`library_audio_imports/`), voice-overs (`voice_over_recordings/`), extracted clip audio (`extracted_clip_audio/`), the regenerable `transition_seams/` and `transition_frames/` previews and, on iOS, the ProofMode folders (`<sha256>/`) | Remove leftover files (unreferenced media other than recordings); Delete unclaimed recordings; Clear cache (the two preview directories); deleting clips, drafts or the account |
| Application Support | The durable SQLite database (`openvine/database/`; on a Mac that replaced the iPad app it stays in that app's `openvine/database/`, one level above this root), the durable Hive boxes, Windows sign-in storage, the Cashu wallets (`wallet/<pubkey>.enc`, when present), the disposable `cache_sync` database and hashtag/people-list boxes and, on Android, the ProofMode folders (`proofmode/<sha256>/`) | Reset app data (everything except the durable database, boxes, Windows sign-in storage and wallets); a ProofMode folder also goes with its file |
| Caches (`getApplicationCacheDirectory`) | Platform cache directory; on Android and iOS the same directory as Temporary | Reset app data |
| iOS `tmp/` (`NSTemporaryDirectory`) | What native code writes there, such as the player's `divine-loop-*.mp4` downloads and `divine_eq_*` copies. Not what `getTemporaryDirectory` returns on iOS, so no action on this screen and no footprint measurement covers it | The player, for its own two kinds: when it stops using a file, and at the next run for one left by an app that was killed |

The screen opens on what Divine uses in total, split in a bar and its legend:
**Your clips and drafts** is what the app cannot re-create, including camera
recordings no row points at, and **Cache** is what *Free up space* removes —
the caches plus the leftover files below. Before
#7641 only the cache figure existed, so an install the OS reported at tens of
gigabytes could show a couple of gigabytes in the app with nothing to do about
the rest. On Android and iOS the bar spans the whole phone, adding **Other
apps and system** and the empty **Free space** from `DeviceStorageService`;
Divine's parts keep a minimum width so they stay visible on a large disk. Web
and desktop report no disk figures and show Divine's two parts alone.

Below it sit one button and up to five rows. *Free up space* runs Clear cache
and Remove leftover files together, after one confirmation that names the total.
A row names the deleted clips still in the trash, when there are any, and
empties it. Another warns about broken clips, found by a check that runs when
the screen opens, and only appears when there are some. *Video cache* opens the
size setting, *Back up or restore* (Android and iOS only) opens the library
backup, and *Fix problems* opens the library check, the removal of unclaimed
recordings and Reset app data.

Before the app opens, interrupted library-restore staging is removed without
requiring a signed-in account. Cleanup only removes directories with the exact
reserved UUID names created for a restore; saved clips and drafts, symbolic
links, ordinary files and similarly named directories remain untouched. A
storage error does not prevent the existing library from opening.

## Actions

### Clear cache

`StorageManagementService.clearCaches()` — routine, safe to run any time. The
first half of *Free up space*.

Removes:

- the feed video download cache (`temp/openvine_video_cache`), the image cache
  (`temp/openvine_image_cache`) and the animated sticker cache
  (`temp/openvine_sticker_cache`, which the screen counts as images), including
  files the cache database lost track of;
- every temp render matching `TempRenderPatterns.all` directly under the
  temporary directory, and the whole of each `TempRenderDirectories.all`
  subtree (`speed_clips/`, `divine_player_assets/`, `divine_player_memory/`,
  `divine_player_audio_assets/`, `divine_player_audio_memory/`);
- the transition previews under the documents directory:
  `transition_seams/` and `transition_frames/`.

Leaves alone: a temp render that is the input of an unfinished upload of any
account (protected by path), and every temp render directly under the temporary
directory when the upload list cannot be read; everything else under the
documents directory; Application Support; the database; preferences. The
**Cache** figure is exactly the set this action and Remove leftover files
delete, so it goes to zero afterwards unless something is protected.

### Remove leftover files

`StorageManagementService.removeOrphanedFiles()` — the second half of *Free up
space*, skipped when the measurement found nothing to remove. The sweep for renders that
were abandoned, interrupted, or failed and left a full-size file nothing points
at. Such a file is invisible in the Library and absent from every draft, so
this is the only place it can be reclaimed short of reinstalling.

A file is removed when **all** of these hold:

1. It sits directly in the documents root — subdirectories are never
   descended, so the sound library, voice-overs, extracted audio and the
   database's legacy location are out of reach.
2. Its extension is one the app writes for media (`.mp4`, `.mov`, `.m4v`,
   `.webm`, `.jpg`, `.jpeg`, `.png`, `.webp`, `.wav`, `.m4a`, `.aac`,
   `.mp3`), or it is the `.old` twin of a video whose signed replacement
   sits beside it (`C2paDebrisJanitor.isRedundantUnsignedOriginal`, e.g.
   `VID_*.mp4.old` next to a non-empty `VID_*.mp4`; see
   [Background janitors](#background-janitors)). A `.hive`, `.lock` or `.db`
   file left by an old build is counted as content and never touched.
3. No clip row references its basename — checked against **every** row in
   the database, every account and the trash included, through
   `ClipsDao.referencedFilenames`, which also reads the stills, ghost frames,
   reverse caches and chroma-key sources stored inside the clip JSON.
4. No draft row references its basename — `DraftsDao.referencedDraftFilenames`
   covers the rendered file, both thumbnails and the layer manifest (the
   media of detached clips and the full-size animated stickers,
   `animated_sticker_*.webp`).
5. No unfinished upload of any account names it as its video or thumbnail
   (matched by basename, because iOS moves the container on update and the
   upload stored the old absolute path). A failed upload counts as unfinished.
   When the upload list cannot be read, nothing is removed. It rarely comes to
   that: when the list does not open, for any reason and not only damage,
   `UploadInitializationHelper` deletes it and starts an empty one, which
   protects nothing. The list counts as unreadable only when that fails too.
6. It was last modified more than `StorageManagementService.orphanGraceAge`
   ago (one hour, the same as `TempRenderJanitor.staleRenderAge`). A render
   writes its output before any row exists for it, and the camera holds a
   fresh recording in memory until the session is saved — the modification
   time is what keeps an in-flight render safe.
7. It is not a camera recording: a take (`VID_*.mp4`, matched by
   `ClipRecoveryService.isRecordingFileName`) or the second camera's file of a
   dual-camera take (`VID_*_second.mp4`). Those are counted apart as
   unclaimed recordings; see [Delete unclaimed recordings](#delete-unclaimed-recordings).

References are re-checked at the moment of deletion, not at the moment the
number was shown, so a file that gained a row in between is kept.

A camera recording (`VID_*`) whose row was lost is *not* removed here. From
the user's side that recording is already gone, since nothing in the app can
show it, but Developer Options → Clip recovery can rebuild rows for the takes.
Until #11853 this sweep removed them too, and once it became half of a one-tap
*Free up space* that meant permanently deleting recordings the app could still
recover. The second camera's file of a dual-camera take is kept as well:
Clip recovery does not restore it, but it is original footage like the take.

### Delete unclaimed recordings

`StorageManagementService.removeUnclaimedRecordings()`, under *Fix problems*.
The row appears only when the documents scan finds camera recordings that pass
every rule of [Remove leftover files](#remove-leftover-files) except the last:
old enough, unprotected, and named by no clip, draft or pending upload. The
confirmation names the count and the size, says the recordings are still the
user's videos, and is marked destructive, because nothing brings them back
afterwards. References are re-checked at the moment of deletion, as for the
leftover files. When a support case is about a missing library rather than a
full disk, run Clip recovery instead.

### Empty trash

`StorageManagementService.emptyTrash()`, the *deleted clips* row. A deleted clip
stays in the trash for 30 days and takes up space until then, as part of **Your
clips and drafts**. The library shows only the signed-in account's trash, and
the startup purge clears only that one, so what other accounts deleted was
counted here and found nowhere.

The row counts and deletes the trashed clips of **every** account on the device
(`ClipLibraryService.trashUsage()`, `emptyTrashOfAllAccounts()`), and the
confirmation says so when some belong to another account. The size it names is
what emptying frees: a file that a draft or a clip outside the trash still uses
is neither counted nor deleted.

### Remove broken clips

`findBrokenClips()` / `removeBrokenClips()` — the mirror image of the sweep:
library rows whose media is gone. Checked when the screen opens and again
from *Fix problems*; either place offers the removal. Removes the rows (and, through the library's
hard delete, any files they still own). Scoped to the signed-in account. A
stop-motion set with at least one readable still is salvageable and is not
reported.

### Reset app data

`CacheRecoveryService.clearAllCaches()` — the repair for a corrupted install,
under *Fix problems*.
Wipes the disposable Hive boxes, the disposable `personal_events` table,
Application Support minus the durable database directory, the durable boxes,
Windows sign-in storage and the Cashu wallets, the whole temporary directory,
and the cache directory. Sign-in is preserved. The app needs a restart afterwards.

Leaves alone: **the entire documents directory**. Recordings, drafts, renders,
sounds and the leftover files above all survive a reset, which is why a large
footprint that survives "Reset app data" is a documents-directory footprint.
On iOS so do the ProofMode folders; on Android they are in Application Support
and go.

The people-list box stays disposable even though it mirrors the people lists
an account follows. Only the *copies* of those lists live there, and the next
sync refetches them; which lists are followed is kept in preferences
(`PrefsFollowedPeopleListsStore`), which a reset does not touch. Anything that
cannot be refetched from a relay does not belong in that box.

## What goes with a clip, a draft or an account

A file goes when the last clip or draft that names it is deleted for good.
Deleting an account does that for everything the account has.

**ProofMode folders.** ProofMode writes a folder for each file it proves, named
by the SHA-256 the file had at that moment. Signing changes a file's bytes, so
one file can have several folders and none has to match it as it is now.
`FileCleanupService.deleteFilesIfUnreferenced` finds them with
`ProofModeFolderCleanupService` and deletes them right before the files. A
folder is found by the file name recorded in it (`<sha256>.proof.json`), or by
the hash in a proof that the deleted clip or draft stores. A folder names no
file when the app was stopped while ProofMode wrote it; only while there is such
a folder are the files that go hashed, which takes seconds for a long video. A
folder stays while the file it names is still there, or while the documents root
holds a copy of the file that goes; to find one, files of the same length are
hashed. When the file is gone already, as after a deletion that was interrupted,
its length is unknown and every file left there is hashed, so a folder the first
try kept for a copy stays. Remove leftover files and Delete unclaimed recordings
delete their files directly and leave the folders.

**Accounts.** Only an account's own rows say which files are its files, so
`AccountMediaCleanupService` runs before the account deletion deletes the rows.
It deletes the files of the account's clips (the trash included), drafts, My
Sounds and waiting uploads, which it stops first. It runs only on the device
that asked for the deletion, because only there did the app say that the
recordings go too. That device stores its request
(`submittedAccountDeletionAttemptProvider`), and the files go only when that
request is the one that finished: it may have been cancelled on another device,
which asked again later. Any other device where the account is signed in keeps
the files, even when it deletes the keys and rows. Signing out, switching
accounts and removing an account from the device keep all of these files too.

A file that a clip, a draft or a saved sound of another account, or one without
an owner, still uses stays. The waiting uploads of other accounts are not
checked; a draft of theirs names the same file. The video behind a green screen
on a draft's layer counts as used, although the draft's file list leaves it out
because another clip owns it: `DraftsDao.referencedDraftFilenames` looks it up
in the draft's editor history. A clip of the deleted account in a draft that the
account does not own stays in that draft and goes to the draft's owner
(`ClipsDao.deleteAllForUser`).

The two preview directories are emptied for every account, because nothing says
whose footage a preview shows. An editor renders the ones it needs again when it
opens, but one that is open goes on using the files it knows. So on the device
that asked for the deletion they go when the account signs out after asking, and
once more when it is deleted, unless another account is signed in by then.

A file or ProofMode folder that cannot be deleted is logged and does not stop
the deletion. Once the rows are gone nothing else names it, so its path goes into
a list in the preferences (`AccountMediaCleanupService.undeletedFilesKey`). Every
app start tries the list again (`retryUndeletedFiles`), also while nobody is
signed in. The same checks apply, so a file that something uses by then stays. An
entry is dropped once its file is gone. When the list cannot be saved, the rows
stay and the deletion tries again.

A failed lookup does stop the deletion: when the app cannot find out which files
are the account's, for example because the upload list does not open, or who
else uses them, the rows stay and the retry starts there. Damaged data does not
stop it: files that only a damaged clip, draft, My Sounds list or upload list
names may stay. When any other draft or My Sounds list on the device is damaged,
all of the deleted account's sounds stay, because it may use one of them.

While this cleanup runs, signing in to another account waits: both go through
the storage queue of `AccountActivationCoordinator`.

Files that no row names when the account is deleted stay behind, such as the one
an imported clip played before its original replaced it. So do the files of
accounts deleted before #9704 was fixed, and of accounts whose deletion another
device asked for. Remove leftover files and Delete unclaimed recordings remove
the ones directly in the documents root; nothing removes the sounds, which sit
in subdirectories.

## Diagnosing a report

1. Developer Options → Storage Footprint walks all four roots and lists the
   largest entries per root (`StorageManagementService.measureFootprint`).
   Ask for that output first; it says which root the bytes are in.
2. Documents root, files with no row → Free up space (Remove leftover files). That includes
   `VID_*.mp4.old` twins, which the startup janitor also removes. Camera
   recordings with no row are the exception: Clip recovery restores the takes,
   and *Fix problems* deletes them, second-camera files included, on request.
3. Documents root, files with rows → the user's library; delete clips.
4. Documents subdirectories → sounds and voice-overs are content; the two
   `transition_*` directories are cache; on iOS a name of 64 hex characters is a
   ProofMode folder.
5. Application Support, `openvine/database/` → the SQLite file. Its retention
   and `VACUUM` are tracked in #6987 and nothing on this screen shrinks it. On
   a Mac that replaced the iPad app the file sits one level above the
   Application Support root, which this screen does not walk.

## Background janitors

Independent of the screen, these sweeps run on their own:

- `TempRenderJanitor.deleteStaleTempRenders` — called before a new watermark
  render and before a merged upload render, for that pattern only, older than
  one hour, never the input of any account's unfinished upload. When the upload
  list cannot be read, the merged renders stay.
- `C2paDebrisJanitor` — at startup, deletes from the documents and temporary
  directories, when older than one hour: *empty* `c2pa_signed_*.mp4` files
  left by failed signs, and the unsigned originals builds up to 1.0.19 renamed
  to `<video>.mp4.old` before moving the signed copy into place. Nothing ever
  read or removed those, so each recording signed then occupies its space
  twice; #7395 stopped writing them in 1.0.20. A `.old` file is deleted only
  when its replacement (the same name without `.old`) exists and is not empty:
  a failure between the two renames was never rolled back, leaving the `.old`
  file as the only copy of the recording. Logs the bytes it freed.
- `ClipLibraryService.purgeOrphanedDraftClips` — after sign-in, deletes clip
  rows whose draft no longer exists (`ClipsDao.deleteOrphanedDraftClips`),
  across all accounts, then their files through `FileCleanupService`, which
  keeps any file another row or draft still names. From 1.0.6 through 1.0.16
  deleting a draft removed only its row, so its clips stayed behind: invisible
  in the Library, yet counted as references, so neither this screen nor any
  cleanup could free their recordings. Rows of the autosave draft
  (`VideoEditorConstants.autoSaveId`) are kept, because the Library lists them
  as clips with or without their draft row; trashed rows are left to the trash
  purge.
- The media caches enforce their own byte budgets (`kSeamCacheLimitBytes` for
  the seams, `kStickerCacheMaxSizeBytes` for the animated stickers, whatever
  the disk). The video, image and Android player caches are sized to the
  disk by `automaticMediaCacheBudget` (`media_cache_budget.dart`):
  `MediaCacheBudgetService` applies it to the video and image caches, and
  `startupPlayerCacheBudgetBytes` to the Android player cache at launch, the
  only time it can be sized. Each sits between a usable floor (128 MB in total
  on Android, 96 MB where there is no player cache) and its ceiling
  (`kCacheLimitDefaultBytes` for video), at whatever point leaves
  `kAutoCacheReservedDiskFraction` (15%) of the disk free. Free means
  `DeviceStorageSpace.unusedBytes`, what nothing occupies right now. On iOS that
  is `volumeAvailableCapacity`, not the larger figure the screen shows as free
  space: that one counts what iOS would purge on demand (14 GB more on a 128 GB
  test iPhone), so sizing by it can keep the caches large on a nearly full
  phone. What the video and image caches already hold counts as space they may
  keep, so a full cache on a roomy disk does not shrink; until a sweep has measured them
  (`hasMeasuredCacheBytes`) — the startup sweep, or a forced sweep after a
  clear — a reading can grow the budgets but not shrink them below their
  current size, only down to their ceilings. The budget is applied after the
  startup sweep, when the user changes the setting, when Settings → Storage's
  *Free up space* empties and re-measures both caches (the image-cache clears on
  sign-out and the 18+ toggle, and the Developer Options format switch,
  re-measure without re-reading the disk), and on return to the foreground at
  most every five minutes. The player limit
  Settings and bug reports show is the one configured at launch
  (`playerCacheBudgetBytesProvider`). On this screen
  "Size it automatically" is the default; turning it off fixes the video
  cache to the slider (`kCacheLimitPrefKey`), and the image and player caches
  keep following the disk. On Android each applied budget is recorded as
  coarse labels (disk tier, free-space band, mode, video-budget band) on
  Firebase Analytics user properties and Crashlytics keys. iOS reads disk
  space under required reasons E174.1 and 85F4.1 (shown on this screen), which
  forbid sending it, or anything derived from it, off the device: there only the mode is recorded, bug
  reports omit the video and image budgets, and log lines carry no budget or
  disk figures (`diskSpaceMayLeaveDevice`; macOS is gated the same way).

Apart from those two legacy leftovers, none of them touch a non-empty file
under the documents root — that is what the sweep on this screen is for.
