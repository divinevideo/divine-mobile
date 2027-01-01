# Writing and publishing Divine release notes

Release notes explain what people can do and what works better. Write in Divine’s
voice: direct, human, slightly playful. Follow the brand quick reference and tone
of voice in `brand-guidelines`. Describe benefits, not commit subjects or internal
implementation details.

## Automated native store notes

Protected main-branch release drivers generate notes automatically before they
start a native build. The baseline is the actual previous numbered production
release in the owning store, mapped to its retained source provenance. A previous
beta or an unverified GitHub tag is not a baseline.

One LunaRoute request rewrites the complete app changelog into plain-language
TestFlight instructions and store benefits in Divine's [brand voice](BRAND_VOICE.md).
TestFlight notes welcome people upgrading from the App Store and group the
useful changes across the full release range, with a few concrete things to try.
The request also lists the features the release source ships switched off (from
`BuildConfiguration.getDefault`) and marks the changes whose code checks one of
those flags, so the notes leave them out. A default the script cannot read counts
as off; one that a release setting can also turn on is not listed.
Code checks the build identity, exact language set, nonblank text, store limits
and accidental copies of English before anything is published. Google Play gets
all 23 shipped locales with at most 500 Unicode characters each; Apple gets its
configured locales with at most 4000 each. Notes are never silently cut to fit.

The protected `store-release` environment supplies
`RELEASE_NOTES_LUNAROUTE_API_KEY`. `RELEASE_NOTES_MODEL` accepts `glm-5.3` (the default)
or `deepseek-4.1-flash`. Use the existing managed Lunaroute credential in this protected environment. No model credential
is sent to Codemagic. Generation uses `store:false`.

The completed bundle is retained create-only in the private release ledger. A bundle is bound to platform, exact source, original
production baseline and brand-policy digest. Build uploads and later promotion
reuse it. Android retained-artifact retries preserve their original localized
bundle. Native builds reject missing, malformed or mismatched bundles; there is
no generic English or commit-title fallback. Generation errors stop before a new
native attempt is consumed.

The beta-note update helper changes copy without itself resubmitting Beta App Review;
the public-beta flow calls it before handling review and group assignment.
This does not lift any App Store hold. In particular, 1.0.30+916 is explicitly
excluded from App Store submission after the reported database-startup failure.
A later corrected build needs its own source verification and public exposure.

API references: [Responses structured outputs](https://docs.lunaroute.com/api/responses/),
[Play localized release notes](https://developers.google.com/android-publisher/api-ref/rest/v3/edits.tracks),
[Play's 500-character limit](https://support.google.com/googleplay/android-developer/answer/9859348).

## Automated social release announcements

Once a store confirms a release is publicly live (`READY_FOR_SALE` or
`READY_FOR_DISTRIBUTION` for iOS/macOS when the corresponding release-train
level is `app-store`), the hourly `Store release train` workflow can auto-post
the release to Discord, Bluesky, X, and Nostr using the retained `en-US` store
release notes (falling back to a short release notice and store link if notes
are unavailable). Android announcements remain gated off in the coordinator
until a trusted `PlayAvailability` reader confirms version-specific Google Play
public availability (matching `campaign_drafts.py`).

Each destination is strictly opt-in via the protected `store-release` GitHub
environment. Unconfigured destinations make no network or ledger calls, and
announcement failures never block store operations. Enabling a destination for
the first time will announce whichever store version is currently live on the
next non-dry-run tick if no claim exists yet.

To prevent duplicate public posts across hourly ticks, the announcer writes a
durable create-only claim at
`announcements/{platform}/{channel}/{version}/{destination}.json` in
`divine-release-provenance` **before** sending any post (failing closed without
posting if the ledger cannot be read or the claim cannot be written). Ambiguous
or failed post outcomes (such as timeouts, dropped reads, or HTTP errors) remain
held by that claim for operator verification rather than retrying automatically.
Confirmed post metadata is recorded separately at
`announcements/{platform}/{channel}/{version}/{destination}.receipt.json`.

| Destination | `store-release` secrets | `store-release` variables (optional unless noted) |
| --- | --- | --- |
| Discord | `DISCORD_RELEASE_WEBHOOK_URL` | — |
| Bluesky | `BLUESKY_APP_PASSWORD` | `BLUESKY_HANDLE` (required, e.g. `divine.video`), `BLUESKY_PDS_URL` (defaults to `https://bsky.social`) |
| X (Twitter) | `X_API_KEY`, `X_API_SECRET`, `X_ACCESS_TOKEN`, `X_ACCESS_TOKEN_SECRET` | — |
| Nostr | `NOSTR_RELEASE_NSEC` (`nsec1...` or 64-char hex) | `NOSTR_RELEASE_RELAYS` (comma-separated `wss://` URLs; defaults to `wss://relay.divine.video,wss://relay.damus.io,wss://nos.lol`) |

## Historical release record: 1.0.27

As of October 31, 2026, **1.0.27 was the documented release**. Start with
the [1.0.27 release notes](1.0.27.md) or the
[latest stable GitHub release](https://github.com/divinevideo/divine-mobile/releases/latest)
for downloads. Keep the marketing version prominent in release titles; full
source SHAs belong in the build-provenance line rather than the title.

| Channel | Recorded availability |
| --- | --- |
| Google Play | 1.0.27 publication confirmed by the release owner on October 31; the track, version code and rollout percentage were not independently checked. |
| GitHub | [1.0.27](https://github.com/divinevideo/divine-mobile/releases/tag/1.0.27): 64-bit and 32-bit ARM APKs, promoted from the original production-backend candidate without rebuilding. |
| App Store / macOS | Availability for this version is not verified by this record; this GitHub publication contains Android APKs only. |

The GitHub APK source is
`e7eef34eecc2f1072092c35fa54a100bc370f25a`. The reviewed copy describes that
commit, not later changes on `main`. The Google Play confirmation establishes
the version's publication, not an independently verified store-artifact/source
match. Publication here reuses the candidate's files without rebuilding or
promoting a store track.

Earlier `1.0.26-beta.production.*` entries remain historical testing candidates;
there is no stable `1.0.26` GitHub tag. The earlier 1.0.24 and 1.0.25 beta entries
remain build archives alongside their stable releases. Preserve those tags and
downloads, give the entries short version-first titles, and link their notes
to the stable release rather than leaving generic "early build" copy as the
only explanation.

## Prepare manual GitHub release notes

1. Find the **actual source commit** of the previous shipped build and the next
   candidate. Verify historical tags against build provenance: the original
   `1.0.23` tag predates the binaries uploaded on October 6, 2026. Never move that
   tag or use it blindly as the comparison baseline.
2. From the repository root, generate an editing inventory:

   ```sh
   python3 mobile/scripts/prepare_release_notes.py \
     --base <previous-shipped-source-commit> \
     --head <candidate-source-commit> \
     --output release-notes/<version>.md
   ```

   This uses first-parent history and groups changes into features, fixes, and
   other work to review. It refuses to overwrite an existing file. The output is
   a **working draft**, not automatically publishable copy.
3. Rewrite the inventory into concise, user-facing sections. Check the actual
   diff and feature flags; exclude reverted changes, unavailable features,
   maintenance-only work, and sensitive details. Mention platform restrictions.
   Ask for review through the release-notes PR. Remove `<!-- DRAFT -->` only when
   the copy is ready. Commit the notes before building the production candidate.
4. Keep the filename aligned with the marketing version in `mobile/pubspec.yaml`:
   for example, `release-notes/1.0.24.md`. The publisher adds the exact build SHA.

`1.0.23.md` preserves the reviewed notes already published for that release. It
is not permission to rebuild or replace its existing downloads.

## Choose the Codemagic channel

### Automated Android GitHub and Zapstore publication

Scheduled Android candidates retain the original ARM APKs, their SHA-256
hashes and the validated source-bound notes during the original build. A
candidate qualifies for direct distribution on its own gates: Mobile CI
passed on its exact source on `main`, its original build finished, its
provenance is complete and its original APKs were retained. Google Play
review and publication state are
not consulted. Play rejected every update from 19 November 2026 on a console
declaration form unrelated to the APK, and coupling direct downloads to Play
left GitHub and Zapstore stale for weeks. A Play rejection, Play hold or
unreadable Play state still stops Play promotions and new scheduled Android
builds (and is still reported as a tick failure), but no longer blocks direct
distribution of already-retained candidates or Zapstore catch-up.

Direct distribution keeps Play's soak and cadence without asking Play: a
candidate waits six hours after its build, and a new version goes out at most
once every 48 hours. The newest qualifying candidate newer than GitHub Latest
wins, unless an earlier candidate that is not behind GitHub Latest has a retry
pending: that retry goes first, and the three-attempt cap bounds how long the
newer build waits. The `zapstore-publish` workflow then publishes those original APKs as a
stable GitHub release before signing that exact release for Zapstore. It
reuses the retained English Android notes and identifies their original store
baseline. Because GitHub Latest drives the in-app update prompt for most
install sources, store users can see a prompt before their store has the
version; see the limitation below.

Each tick also reads Divine's releases from the Zapstore relay. Only events
whose NIP-01 id and BIP-340 signature verify for Divine's Zapstore key count,
so a relay can withhold a release but cannot invent one. The tick asks for the
newest releases and, separately, for the exact versions it cares about, so a
truncated newest-first answer cannot make Zapstore look behind. An empty or
unreadable answer is reported as a failure, never read as "not published". When
Zapstore is behind GitHub Latest, the train dispatches `zapstore-publish` for
that exact tag. Catch-up signs only bytes something other than GitHub vouches
for. For a release the train built, the arm64 digest must match the APK
manifest retained in the private provenance ledger, and the version's stable
claim must name the tagged source. A release published before APK manifests
were retained qualifies only through `LEGACY_ZAPSTORE_RELEASES` in
`mobile/scripts/release_train/android_distribution.py`, a reviewed list of
(tag, arm64 SHA-256) pairs; it holds 1.0.29. Creating a new GitHub Latest
release cannot make anything signable. Before the signer runs, Codemagic
repeats that check against the ledger and verifies that the release is stable,
still Latest, tagged at the dispatched commit and serving the trusted arm64
digest. It then downloads the exact arm64 asset, checks its bytes against that
trusted digest, and passes the same local file and GitHub release notes to
`zsp`. Catch-up uses `--overwrite-release` so an asset event left by a failed
attempt cannot prevent publishing the missing release event. The signed
catch-up asset uses the Zapstore mirror as its download URL; GitHub's original
release remains available separately. No APK is rebuilt or uploaded to GitHub.
Unreadable ledger evidence or a malformed retained APK entry disables catch-up
verification without hiding the observed GitHub version or stopping newer
GitHub candidates. This catch-up recovers train-built
releases, and the reviewed legacy releases, whose Zapstore step did not
complete. It does not cover a manually promoted beta: until that release is
published to Zapstore by hand (see below), every run reports that GitHub Latest
is not verified.

Only one signing job runs at a time. A lost dispatch response is reconciled by
its exact provider label; it never triggers a blind second signing job.
Two labelled jobs for the same build or version, source and attempt hold that
channel until someone inspects them and acknowledges the hold.
If a catch-up job is missing from labelled inventory before its result is known, the train checks its Codemagic build ID directly. An unreadable response leaves the job pending and defers other signing jobs, including GitHub candidate publishing, until a readable result arrives. A build Codemagic reports as missing raises a catch-up hold. The train clears that hold when it can reconcile the job again.
Confirmed failed jobs retry the same files up to three attempts. Candidate
distribution and catch-up then hold separately: a held candidate also stops
catch-up, but a held catch-up never stops GitHub candidate publishing, and a
finished catch-up job waiting on the relay does not count as a running one.
A candidate job that finishes without its completion receipt holds
distribution; that hold clears by itself once the matching receipt is read.
Catch-up completes when its signing job succeeds and the relay shows the
version, or when the relay shows a newer release. A failed mirror upload
still counts as a failed attempt even if the relay already shows the release,
and if the newer release that superseded it later goes missing, catch-up holds.
A release the train already confirmed that later leaves the relay also holds
catch-up; that hold clears by itself when the release returns.
No retry rebuilds APKs or replaces GitHub release assets, notes or tag targets.

For a held catch-up, inspect the named signing job before acknowledging it. A plain acknowledgement closes the attempt. The train retries only while the target is still GitHub Latest and has fewer than three attempts. A successful upload whose signed release reappears needs no retry.

To clear the alert after a manual repair, first confirm no signer is running. Download the APK through the repaired Zapstore listing and compare its SHA-256 to the retained ARM64 APK digest (or the reviewed legacy digest). In the Store release train's manual dispatch, set `acknowledge` to `zapstore-catch-up:android:<version>:upload-verified` and turn off `dry_run` to persist the confirmation. This works for a held or already acknowledged operation. The train requires the same trusted GitHub Latest identity and the exact signed Zapstore release in the current relay response. The relay event must remain available for the release to count as current.

The tick fails, naming the channel, when GitHub Latest is behind the newest
qualifying candidate, or Zapstore is behind it or behind GitHub Latest, for
more than 24 hours. A candidate's clock starts once its soak and cadence have
passed. Holds do not silence it.

Older candidates without retained APK evidence are not automatically backfilled.
Manual candidates retain their existing direct-download numbering and remain on
the manual publication path; they do not produce scheduled download evidence.
Their absence is reported rather than repaired with rebuilt files. Dry runs
show the proposed handoff without generating an approval record, dispatching a
job, publishing a release or signing anything. Lowering the Android release
level below `production` stops new automatic distribution.

`PUBLISH_TO_GITHUB=YES` enables GitHub publishing. It remains off by default.
The iOS, Android, and macOS build workflows expose `RELEASE_CHANNEL`:

| Channel | GitHub | Zapstore |
| --- | --- | --- |
| `BETA` (default) | Prerelease, never Latest; tag `<version>-beta.<backend>.<full-source-sha>` | Not published |
| `PRODUCTION` | Stable; GitHub selects Latest automatically by date/version; tag `<version>`; requires finished notes and production backend | Android publishes the stable release |

`DEFAULT_ENV` selects the backend, independently of release readiness. A build
using the production backend can still be a beta. Different beta backends and
source commits get separate tags. iOS and Android from the same source/backend
share the same beta release. Record one full candidate commit SHA before starting
any platform job, and start every platform build from that exact commit. Check
each job’s checked-out SHA before publication; a moving branch name alone does
not identify a candidate. If the build launcher cannot select that commit, stop
and use a launcher that can; do not rebuild from a newer main under the same tag.

### Publish each distribution channel when it is ready

GitHub direct downloads, Zapstore, App Store and Google Play are independent
release channels. A tested production-backend APK can ship as a stable GitHub
release with finished release notes before either store approves or completes
its rollout. Store review, internal testing and staged rollout do not block
GitHub Production publication, promotion or retries. The same independence
applies to macOS direct downloads.

Use `RELEASE_CHANNEL=BETA` while a candidate is still being tested. Once the
release owner accepts that candidate for direct distribution and its notes are
reviewed, promote its original production-backend artifacts on GitHub without
rebuilding. Publish to Zapstore through the signed manual command when that
channel is ready. Independently promote the original store artifacts through
App Store Connect and Play Console and verify each store's rollout there.
GitHub publication does not establish or change store availability.

Record the candidate source SHA, available downloads, and each channel's
verified availability in the release handoff. If a store or platform is still
pending, say so plainly in the release notes; do not describe a direct release
as available in every store. An Android release need not wait for an iOS or
macOS artifact. Add later platform artifacts only from the same candidate,
using the publisher's digest checks.

**Current update-prompt limitation:** stable GitHub publication updates Latest.
App Store and TestFlight installs use the U.S. App Store listing. Availability can vary by storefront. Google Play installs get the prompt only once Play reports an update for them, and Update installs it through Play; Play does not say which version, so the prompt still names the GitHub version, and when Play cannot be asked the GitHub version decides alone. Every other install source gets the GitHub version and then its own download URL, without a check that the store has it. Zapstore and sideloaded users, and iOS and Google Play users on a build older than their store's check, may therefore see a prompt before their store has the update. Record that limitation when channels differ. Direct downloads can still go ahead. Update availability should ultimately be checked per installation channel.

To stop a version with a serious problem, rather than suggest an update, see
[Required App Version](../mobile/docs/REQUIRED_APP_VERSION.md). It is set per
platform and never by a release. Older versions only know the `minimum_version`
marker in the release body, which the train adds from `update-prompt.json`.

Do not start another iOS or Android build merely to promote a tested beta:
iOS preflight rejects a version already live in the store, and Android would
create and upload another build rather than promote the tested artifacts.
Use `--promote-from` below. Publication retries reuse the original files;
they are not new store builds. A new macOS Production build can publish its
own ready artifact independently of the stores.

Production publishing uses GitHub’s automatic Latest selection instead of
forcing its own release over a concurrently published newer version. Latest is
verified to be this version or a higher version.

Production publishing stops if the version’s tag points to another commit,
notes are missing or marked DRAFT, or a newer stable version is already Latest.
Existing downloads are never clobbered: identical bytes are skipped; different
bytes or an unavailable digest cause a failure. A new release stays a draft
until its artifact upload succeeds. Retry a failed upload using the original
files; rebuilding signed binaries may produce different bytes.

All published metadata, source tags, and artifact digests are read back and
verified. Concurrent first uploads can cause one platform job to fail safely;
retry publication with its original artifacts after the other job completes.

This does **not** change store submission: iOS still uploads without submitting
for review, and Play still receives the internal-testing AAB. App Store and
Play promotion remain explicit store operations.

Promote the internal-testing release Codemagic uploaded; do not upload its AAB
again. If an artifact ever has to be attached by hand, use the Shorebird AAB
(`app-release.aab`), never a per-ABI split APK (those are for Zapstore / direct
download only). If Play warns that the release **"no longer supports N
devices"**, stop and inspect the artifact rather than clicking through: it is
almost always a 64-bit-only binary that dropped the 32-bit (`armeabi-v7a`)
slice. The full device-support policy and upload runbook are in
[`mobile/docs/ANDROID_DEVICE_SUPPORT.md`](../mobile/docs/ANDROID_DEVICE_SUPPORT.md).

## Retry publication with the original files

Download and preserve the failed job's original signed artifacts from Codemagic.
Do not run the build again. For a production retry, verify the direct-release
readiness requirements above. In an isolated checkout of that job's **exact
source commit**, with its reviewed notes and the original effective identity
(`build/shorebird/<platform>_release.env`) downloaded from the same job, run:

```sh
python3 mobile/scripts/publish_github_release.py \
  --repo divinevideo/divine-mobile \
  --channel PRODUCTION --backend PRODUCTION \
  --artifacts-dir /absolute/path/to/original-artifacts \
  --release-env /absolute/path/to/original-artifacts/android_release.env
```

Use the matching iOS or macOS identity filename for those artifacts. The identity
must match the checked-out source; never regenerate it from today's pubspec.
For a historical pre-allocator job, use that job's original publisher at its
source revision or promote its verified existing beta tag with `--promote-from`;
those tags preserve their original version, source, artifacts and note mapping.

The directory may contain nested downloads. The same files as a normal publish
are selected: arm64/armeabi APKs, IPAs and DMGs. Other APK variants are excluded;
include only this candidate's original files. The publisher checks
existing asset digests, skips byte-identical assets, uploads missing files, and
refuses to replace anything. It also refuses a tag pointing to another commit.
Use `--channel BETA` and the original backend for a beta retry. Recovery still
applies channel readiness checks; it does not coordinate store rollout.

If GitHub publication succeeded and only Zapstore failed, do not rebuild or
republish GitHub. Retry the signed Zapstore command in the repository's Zapstore
publishing instructions against that verified stable release, including its
existing signing environment and `--skip-certificate-linking` option.

## Promote a tested beta without rebuilding

Once the beta has passed testing for the platforms being published, the release
owner accepts it for direct distribution, and its release notes have been
reviewed and committed, run this from a checkout containing the publisher and
those notes. Store approval and rollout are independent:

```sh
python3 mobile/scripts/publish_github_release.py \
  --repo divinevideo/divine-mobile \
  --promote-from <version>-beta.production.<full-source-sha>
```

The command verifies the beta source tag, downloads its existing assets, checks
all digests, and publishes those exact files under the stable version tag. The
notes must describe **that beta’s source**, even if this checkout is newer.
Verify the artifacts for the platforms being published are present before
promotion. Other platforms need not delay them. Later platforms can be promoted
again from the same beta: identical assets are skipped.

This command promotes GitHub only; it does not require or perform store
promotion. Automatic Zapstore catch-up only signs releases vouched for by a
retained scheduled APK manifest in the provenance ledger (or a reviewed entry
in `LEGACY_ZAPSTORE_RELEASES`), so a promoted manual beta build has no retained
manifest and still requires manual Zapstore publication. To publish to Zapstore
by hand, run Codemagic's manual **Publish existing release to
Zapstore** workflow (`zapstore-publish`) from `main`. It uses the existing
`zapstore_credentials` signing key and publishes only the stable GitHub release
matching `mobile/pubspec.yaml`. Its shared publisher refuses a missing or
different newest stable release, and pins Zapstore's release filter to the exact
version so a missing APK cannot select an older release. This workflow does not
build APKs, upload to GitHub, or submit to Play. Keep the existing APKs; do not rebuild Android merely
to trigger publication. The signed manual Zapstore command remains available
for an already configured local signer. Never promote a staging or POC beta to
production.

No script changes or repairs old tags automatically. If a production tag has
already shipped from a different source, use the next maintainer-approved
version rather than rewriting release history.
