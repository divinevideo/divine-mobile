# Divine's own sounds

Divine lists its own sounds in the app's manifest (`assets/sounds/sounds_manifest.json`). This document describes how those sounds, and any Divine adds later, are published to the network, and what the app does with them. The 22 manifest sounds whose licence allows it were published with the imported library on 2026-11-24 (see [Sources](#sources)), and the app no longer ships their files: it plays the published copies (see [Sounds the app no longer ships](#sounds-the-app-no-longer-ships)). The other 69 have no licence or an unknown one; the app ships them and they are not published.

## Why publish them

A video credits the sound it uses with an `['e', <sound event id>, <relay>, 'audio']` tag, and Funnelcake ranks the picker's Popular list by counting those references. A shipped sound has no event, so a video made with it references nothing: its reuse is never counted, it can never reach Popular, and when the poster allows reuse the app publishes the rendered audio as the poster's own "Original sound". Publishing each Divine sound once as a Kind 1063 event fixes all three, and lets the library grow beyond what fits in the app.

## What counts as a Divine sound

`AudioEvent.isDivine` (`lib/extensions/divine_sound_extensions.dart`) is true for:

- a sound the app ships (`isBundled`), and
- a Kind 1063 event signed by an account in `kDivineSoundPublisherPubkeys` (`lib/config/official_accounts.dart`) that carries no `a` tag.

The signer is the marker because nobody can forge it; a tag would not do, since anyone can set one. The `a` tag rule matters: such an account may also post videos, and the sound of one of those videos is an ordinary post, not part of the library. Divine HQ, the configured account, already has 26 such video sounds, all carrying `a` tags, and the app leaves them alone.

Divine sounds rank with the Divine boost in For You and in search, and show without the community mark.

## Event shape

One NIP-94 Kind 1063 event per sound:

| Tag | Value | Notes |
|---|---|---|
| `url` | Blossom URL of the audio | `media.divine.video`, like every other sound |
| `m` | MIME type | Must be one of `SoundsRepository.audioMimeTypes`. Prefer `audio/mpeg` or `audio/mp4`; iOS cannot play Ogg |
| `x` | SHA-256 of the file | |
| `size` | Bytes | |
| `duration` | Seconds | |
| `title` | Display title | Not "Original sound" or "Original sound - …": without a `source` credit, either marks an unnamed video sound, which the New list leaves out until another account uses it |
| `t` | Search tags, including `music` or `sfx` | `music` or `sfx` decides whether the sound shows under Music or Effects. Publish `sfx`; the app also reads `effect`, `soundeffect` and `soundeffects` as Effects (`SoundKind.effectTags`) |
| `allow_audio_reuse` | `true` | Required. A sound without a source video is reusable only on its own signed terms |
| `source`, `creator`, `license`, `license_url` | As the manifest has them | Credit for third-party recordings (Freesound and the like) |
| `image`, `blurhash` | Optional cover | Must be on Divine's media server (`media.divine.video`, `cdn.divine.video` or `blossom.divine.video`, see `SoundCover.isScreenedHost`), which screens every image; the app ignores a cover stored elsewhere. A `thumb` tag stands in for a missing `image`. Without either it shows a colour tile |
| `divine_sound` | Manifest id, for a sound the app ships | `AudioEvent.divineSoundTag`; ties the event to the shipped file |

No `a` tag: that is what marks a video's sound.

## How the app uses them

- `SoundsRepository.fetchDivineSounds` loads the configured accounts' standalone audio events.
- `linkDivineSounds` ties each event with a `divine_sound` tag to the shipped sound of that manifest id. The shipped sound keeps its local file, for instant and offline playback, and takes the event id as its `linkedEventId`. `attributionEventId` falls back to it, so posting references the event and the editor stops offering to republish the audio. When one id was published more than once, the newest event wins.
- Published Divine sounds the app does not ship appear in For You beside the shipped ones.
- Each Divine sound shows once in For You, also for a viewer who follows the sound account: the followed accounts' sounds leave Divine's own out.
- With nothing published, the app behaves exactly as before, so a release can ship before the events exist.
- A sound the app no longer ships is listed and tied to its event the same way, from the app itself rather than from a lookup: see [Sounds the app no longer ships](#sounds-the-app-no-longer-ships).

## Sounds the app no longer ships

The manifest lists such a sound without an `assetPath`, and `movedBundledSounds` (`packages/models/lib/src/moved_bundled_sounds.dart`) names, by its manifest id, the published copy it plays and the event that publishes it. All 22 are the library account's copies.

- The sound keeps its `bundled_<id>` identity, so it stays among Divine's own sounds in For you, a page opened by that id still finds it, and its kind and search words still come from the manifest. `AudioEvent.fromBundledSound` gives it the published copy's URL and the event's id as its `linkedEventId`, so a video made with it references the event, Popular counts it, and its page shows the videos that use it.
- It plays from the network like any published sound, but only from its published copy: `fromJson` reads any other web address it names as that copy, and `resolvedSource` gives no source for a bundled sound at any other address. Bundled sounds skip the reuse check and are credited as Divine's, so their audio has to be Divine's.
- Drafts, saved sounds and backups store the old `asset://` address. `AudioEvent.fromJson` reads such an address of a moved sound as the published copy, also as the source a voice effect is remade from, and takes the copy's duration. Where the library trimmed edge silence, the copy is up to 0.7 s shorter and starts up to 0.7 s earlier; the start the user set is kept, unless it would leave less than 0.5 s of the copy to play, the least the timing editor allows, and is then pulled back to that point. The table is Dart rather than manifest data because `fromJson` runs synchronously, before the manifest has loaded.
- The library's own event for it, a copy with `isPublishedCopyOfShippedSound` (`lib/extensions/divine_sound_extensions.dart`), is left out of For you, which lists the shipped entry instead. Elsewhere, in New, Popular and search, the event shows as a library sound.
- The manifest's `edited` key says the copy played was changed from the recording. The library trims edge silence and normalizes loudness, and writes an `Edited:` line in the event for it. Under a CC BY licence, the sound's page then says "edited".

To move another sound: publish it, add its manifest id, URL, event id and duration to `movedBundledSounds`, drop its `assetPath` from the manifest and delete the file. In the same change, set `durationMs` to the published copy's and `edited` where the event says so. `test/services/sound_library_service_test.dart` checks that every manifest sound ships its file or has a moved copy, and that both list a moved sound at the same length.

To publish one of these again, for instance to replace its file, update its URL, event id and duration in `movedBundledSounds` in the same release. The newest-event rule in [Publishing](#publishing) does not reach them: until the table changes, the app keeps playing the old copy and referencing the old event, For you hides the new event by its `divine_sound` id, and New and search offer it as a separate library sound, so Popular splits the sound's count between the two events.

## Publishing

No Divine sound account publishes the shipped sounds. The 22 whose licence allows it went out with the imported library on 2026-11-24: the importer's `app` source (`tools/sound_import/app_sounds.dart`) read them from the manifest and the library account signed them, each with its manifest id as the `divine_sound` tag (see [The imported library](#the-imported-library)). The other 69 have no licence or an unknown one and are not published at all.

To publish a sound that should rank with the shipped ones, sign it with an account in `kDivineSoundPublisherPubkeys` and give it the event shape above. The key never goes into the app. Check in the app that the sound plays and that a test video referencing it is counted, on a staging environment, not with production posts. Publishing a sound again with the same `divine_sound` id replaces the link; the app takes the newest event.

## Rollout notes

- Older app versions show the published events in New and in search as ordinary community sounds, beside their shipped copies.
- Popular counts only videos posted by versions that reference the events.
- Saved sounds sync between a viewer's devices. A saved sound the app moved is read with its new address and synced once more with it. An older app version on another device may then not play it everywhere, since its code expects a shipped sound to name its file.

## The imported library

Besides the curated sounds above, Divine publishes a library of freely licensed effects and music, thousands of sounds at once. It is signed by its own account, in `kSoundLibraryPublisherPubkeys` (`lib/config/official_accounts.dart`), not by a Divine sound account, so its thousands of sounds are not among the Divine sounds For you lists for every viewer:

- `AudioEvent.isLibrary` (`lib/extensions/divine_sound_extensions.dart`) marks it, by signer and without an `a` tag, as `isDivine` does.
- It shows in every list the community's sounds do: New, Popular, search, and For you for a viewer who follows the library account. It shows without the community mark.
- A library sound picked for every viewer's For you is published again by a Divine sound account.
- The library account is `npub1n0dqg6d7t8ejzcc0awlhz4sgxxsrg28q37dp5ktxze0t9hs8s9jqncrx0a` (hex `9bda0469be59f321630febbf71560831a03428e08f9a1a5966165eb2de078164`, `kSoundLibraryPubkeyHex`). An app version from before it was added shows the library with the community mark.
- Funnelcake's search boost (`SEARCH_DIVINE_SOUND_PUBKEYS`) lists the library account beside Divine HQ (divinevideo/divine-iac-coreconfig#2880), so its sounds rank first among equally good search matches, except in the sound picker's New tab, which puts the newest of them first. Funnelcake writes the boost into each sound's search document, and its nightly backfill re-indexes every sound, so a change to the list applies from the next run.

### Sources

Only sources whose terms allow publishing the sounds as a library:

- CC0 effects from `lavenderdotpet/CC0-Public-Domain-Sounds`, only from packs whose own licence file names the original author: Kenney (`kenney_*`, `sci-fi-sounds`), Ben Burnes (`BB_*`, `bb - *`, `Micro Pack - *`), The Motion Monkey (`MMRetroArcadeSoundsPack1_0_5`) and Team Forbidden (`warfork-cc0`, without its trailer voice-overs). Folders without a licence file are left out. `tools/sound_import/cc0_packs.dart` lists the packs, their credits and kinds.
- Music by Kevin MacLeod from incompetech (`pieces.json`), CC BY 4.0. Its credit is the one incompetech asks for: the title, "Kevin MacLeod (incompetech.com)", "Licensed under Creative Commons: By Attribution 4.0 License" and the licence link.
- Music by Komiku and Loyalty Freak Music, two names of one artist, from the artist's own site (loyaltyfreakmusic.com), CC0. Each album is a zip; `tools/sound_import/loyalty_freak_music.dart` lists the 43 albums checked on 2026-11-30 and why some tracks are left out: the two "Fuzzy Trip in Remixland" albums (samples of old records whose status the artist could not confirm), the tracks made for a brand's commercials, two remixes of a CC BY-SA track, and two Halloween tracks named after film themes. The artist's other names are not read.
- Music by HoliznaCC0 from its OpenGameArt collections, CC0, each one or more zips holding every track as MP3 and OGG (the MP3 is read). `tools/sound_import/holizna.dart` lists the 21 collections and two single tracks checked on 2026-11-30. Left out: one game soundtrack whose page carries an attribution notice, and two titles that match tracks on the artist's sample-based or band albums on Free Music Archive. Free Music Archive itself is not a source: its terms forbid scripted downloads, and its API is shut down.
- The app's own sounds (`assets/sounds/sounds_manifest.json`, read at the revision `appSoundsCommit` in `tools/sound_import/app_sounds.dart` pins) that carry CC0, CC BY 4.0 or CC BY 3.0 and name their Freesound page: 22 of the 91. Each is credited to its Freesound user and carries the `divine_sound` tag with its manifest id. The six under CC BY are credited with the recording's Freesound title, and the two the app ships as excerpts say so. Like the app, the importer files a sound tagged `music` as music and every other one as an effect. The others have no licence or an unknown one and stay in the app only.
- Not Freesound as a source, nor Pixabay or the Sonniss bundles. Freesound's API terms forbid copying its database, and the others' terms forbid this use. The app's own Freesound sounds above are single files, shared under their own licences.

`linkDivineSounds` ties a looked-up event to a shipped sound only when a Divine sound account signed it. The library's copies of those 22 are tied from the app instead: their event ids are in `movedBundledSounds`, and the app plays them rather than the files it no longer ships (see [Sounds the app no longer ships](#sounds-the-app-no-longer-ships)).

The CC0 catalog tree and all audio/source URLs are pinned to the verified
revision `f2b6264f9ab89fabc266914c3654685d68c5a39b`, not upstream `main`.
Changing `cc0VerifiedCommit` requires checking the pack licence policy again;
new files on upstream `main` do not automatically inherit the verified terms.

### Event shape

As in the table above, with these values:

| Tag | Value |
|---|---|
| `m` | `audio/mp4` (AAC) |
| `source` | The track's incompetech page, its album or collection page, or the file in the CC0 repository at the commit it was read from |
| `creator`, `creator_url` | The original author |
| `license`, `license_url` | `CC0 1.0` or `CC BY 4.0`, with the Creative Commons URL |
| `t` | `music` or `sfx`, then pack and folder words, incompetech's feel and instruments, or the album's genres or collection's theme (at most five). Pure speech gets no kind tag |
| `i`, `k` | `isrc:<ISRC>` and `isrc` for incompetech music, in NIP-73's shape for external ids; ISRC is not in its table yet |
| `summary` | incompetech's description |
| `alt` | `Sound: <title>` |

`content` holds the readable credit, in English, and, when preparing changed the file, a line `Edited: …` naming what it changed (edge silence trimmed; cut to the first 5 minutes with a fade-out, for a sound longer than `--max-duration 300`; loudness normalized), as CC BY 4.0 asks for an adapted file. The encoded file carries the title, artist and credit in its own metadata too.

The app reads that line, or `Excerpt of the original recording` (`AudioEvent.isChangedFromOriginal`), and the sound's page then says "edited" after a CC BY licence. A shipped sound the manifest marks `"excerpt": true` (`VineSound.isExcerpt`) gets the same note on its bundled page. Where `source` is only a link, the picker's rows and player bar, under the title, and the editor's sound chip, beside it, name the `creator` instead (`AudioEvent.sourceForDisplay`); the link stays on the sound's page as "View source". A video made with a CC BY sound carries its own credit line ending in "(edited)" (`soundCreditLine`).

### Importing

`tools/import_free_sounds.dart` runs the import in five steps, from `mobile/`. Each keeps its state in the work directory and resumes where it stopped:

```bash
dart run tools/import_free_sounds.dart catalog --work-dir <dir>
dart run tools/import_free_sounds.dart prepare --work-dir <dir> --limit 20
dart run tools/import_free_sounds.dart events --work-dir <dir> --blossom <server> --created-at <unix seconds>
dart run tools/import_free_sounds.dart upload --work-dir <dir> --blossom <server> --dry-run
dart run tools/import_free_sounds.dart publish --work-dir <dir> --relay <url> --expect-pubkey <hex> --dry-run
```

1. `catalog` reads the listings (`--source cc0`, `incompetech`, `app`, `loyaltyfreakmusic` or `holizna` reads one); nothing is downloaded. For the albums shipped as zips it reads only each zip's directory, with HTTP range requests, ten seconds apart on OpenGameArt as its robots.txt asks.
2. `prepare` downloads, one file every two seconds (ten on OpenGameArt), and a whole album zip once, for its first track, and uses ffmpeg to trim edge silence (below -60 dBFS, keeping 50 ms before and 200 ms after the sound), bring the sound to -16 LUFS without lifting its true peak above -1.5 dBTP, and encode AAC (192 kbps for music, 128 kbps otherwise; mono stays mono). A silent file is rejected. With `--max-duration <seconds>`, a longer sound keeps only its start, faded out over 3 seconds, and its credit says so: Divine's media server takes at most 16 MiB in one upload, which 192 kbps AAC reaches after about 11 minutes, so the first import cut incompetech's 12- to 59-minute ambient tracks to 5 minutes. A sound an earlier run prepared longer than the limit is prepared again as long as it is neither uploaded nor published. It prepares 20 per run unless `--limit` or `--all` says otherwise: the full sources are about 12.5 GB from incompetech plus the CC0 packs, and about 5.2 GB of album zips (3.2 GB from loyaltyfreakmusic.com, 2 GB from OpenGameArt), so a full run needs the maintainers' go and runs once. The zips stay in the work directory's `src` folder beside the tracks read from them.
3. `events` writes the unsigned events to `events.jsonl`. A Blossom URL is the server and the file's SHA-256, so the events can be built before the upload. `--created-at` is the newest timestamp: each subsequent unique output in catalog order is one second older. Duplicate outputs consume no timestamp. This allows `until`/`limit` relay pagination to reach the entire import. A base too small to keep every timestamp at or after the Unix epoch is rejected without replacing the events file. The base decides where the import lands in New, which lists sounds newest first: a base of now puts the whole import ahead of every community sound until newer ones push it down, and a base in the past files it among the sounds of that time. Repeating with the same catalog, state and base produces the same events.
4. `upload` asks the server for each file and uploads the missing ones with a BUD-02 authorization signed by the key in `SOUND_IMPORT_UPLOAD_NSEC`. Divine's own media servers need `--confirm-production`. Staging builds use the production media server too, so trying the library on staging needs that go as well.
5. `publish` signs each event with the key in `SOUND_IMPORT_PUBLISHER_NSEC`, which must belong to `--expect-pubkey`, and sends the events the account has not published yet, found by their `x` tags. Each event is signed once and kept in `signed.json`, so every relay and every later run gets the same event.

Publication requires the event's full content-addressed URL to match a server
recorded in `uploadedTo` for that exact output SHA-256. An upload to another
server does not qualify. This check also applies in dry runs and to the actual
cached signed event, not just a regenerated unsigned event. A cached event
for another account or file stops publication before connecting to any relay;
use separate work directories for separate accounts. Regenerating unsigned
events does not rewrite previously cached signatures or change retry event IDs.

Keys come from the environment of the maintainer who runs the step and never go into the app, the repository or the work directory. `--dry-run` needs no key: `upload` only asks the server, `publish` only asks the relays.

## Open decisions

- **Signing account.** HQ is configured. A dedicated sound account keeps HQ's own posts apart; changing it is one line in `official_accounts.dart` and needs a release, like the other official sets. The imported library has its own account, decided 2026-11-04 and created 2026-11-24; its pubkey is in `kSoundLibraryPublisherPubkeys`, and it is the `--expect-pubkey` for `publish`.
- **Tag schema.** `divine_sound` and the use of `music`/`sfx` should be confirmed before the first publish. The app also reads the effect synonyms above.
- **The shipped set.** Decided 2026-12-16: the 22 published sounds play from the network, and the app ships only the 69 that cannot be published. Whether those stay in the app at all is a separate decision.
