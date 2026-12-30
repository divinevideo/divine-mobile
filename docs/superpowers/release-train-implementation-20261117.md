# Scheduled store release operations

Implements the approved November 3 release design (revision 7), tracking #10709.
Both levels default to `off`; merging this implementation does not enable it.
Patches and livestreams remain under their existing holds.

The main-only `Store release train` workflow runs hourly at :17 UTC and accepts
manual dispatch. Automatic iOS builds are spaced at least twelve hours apart,
including retries, and require app-affecting changes. The hourly tick still
observes testing exposure and store reviews; it is not an hourly native build.
The explicit manual iOS release workflow remains an operator-triggered path.
The coordinator uses exact-source Mobile CI results, immutable
candidate tags, platform-specific Codemagic builds, the private allocation and
operational ledger, and provider observations. The scheduled iOS lane uploads
internally; manual iOS retains its four external groups. Scheduled public
selection also retains all four existing external groups. OpenVineTesters is the
designated public cohort for external TestFlight distribution. App Store
submission uses the newest processed, CI-verified build without a mandatory
TestFlight waiting period. New betas never replace an in-flight store review.

## Approved Android direct distribution

At the `production` Android level the coordinator also observes GitHub/Zapstore
distribution. Native candidates retain their original ARM APK digests and notes
in `artifacts/android-downloads/<number>.json`. A scheduled candidate qualifies
on its own gates — Mobile CI passed on its exact source on `main`, its original
build finished, and its provenance and original APKs were retained — after a
6-hour soak and a 48-hour cadence, without consulting Google Play review or
publication state. A Play rejection or `android-upload:*` hold still stops Play uploads and
promotions, while allowing scheduled Android builds at the `production` level to
continue with `SKIP_PLAY_UPLOAD=true` on a 12-hour cadence so fresh CI-verified
APKs keep flowing to GitHub Releases and Zapstore. Once Play clears, the train
can upload the newest eligible retained AAB without rebuilding it. Number
allocation still needs readable Play tracks and working build-side credentials.
An unreadable Play state or non-upload Play hold still stops new scheduled
Android builds while direct
distribution of already-retained candidates and Zapstore catch-up continue.
Missing historical evidence is reported; do not rebuild it.

The coordinator records an immutable, short-lived approval observation and a
durable `android-distribution` operation before dispatching the existing
`zapstore-publish` workflow on main. Its non-secret inputs name the exact build,
version, source, attempt and approval observation. The existing scoped ledger
credential is refreshed securely in `store_release_credentials`; public GitHub
and Zapstore signing credentials stay in their existing groups.

That workflow verifies the original completed build and provenance, downloads
the original retained APKs, verifies hashes, publishes/verifies stable GitHub
metadata and assets, and only then signs the exact GitHub tag for Zapstore.
Successful signer exit and a final GitHub read-back produce an immutable receipt
at `distributions/android/<number>.json`. This receipt records successful CLI
publication; it does not independently attest every downstream relay/cache.

The next observation reconciles provider status and the exact receipt. A
dispatch response alone does not mean distribution completed. Confirmed terminal
failures permit at most three automatic attempts with the same original files;
unknown acceptance, conflicting jobs, a finished job whose completion receipt is
missing and exhausted retries create an `android-distribution` hold without
changing native attempt counts or store cadence. A receipt that conflicts with
its build creates no hold: it makes that build's evidence unreadable (see below). Play store holds (`android`) do not stop direct distribution of
already-retained candidates, and Play rejections or `android-upload:*` holds still allow `SKIP_PLAY_UPLOAD=true` direct-distribution builds at `production` while keeping Google Play uploads and promotions stopped. Zapstore catch-up has its own `zapstore-catch-up` hold. GitHub candidate publishing continues during that hold once no catch-up job may still be signing. If Codemagic cannot read a journaled job's status, the train names the build and waits for the next successful lookup before dispatching another signer. A candidate job publishes to GitHub and then signs for Zapstore, so a Zapstore failure inside it counts against that candidate's attempts.
Acknowledging a distribution or catch-up hold closes the held attempt. Below three attempts, an eligible release can be retried. Catch-up only retries GitHub Latest, and a finished upload whose event reappears needs no retry. At three attempts, the train stops retrying that identity so newer releases can proceed. A plain acknowledgement leaves any Zapstore lag alert active while the download remains unconfirmed.

To recover a held or previously acknowledged catch-up by hand, follow the [Zapstore publication runbook](../../release-notes/README.md#automated-android-github-and-zapstore-publication). An unreadable candidate evidence record blocks distribution only when it outranks the candidate or carries a pending retry. Reconciliation waits for the record to become readable. Dry runs propose the handoff without writes, and the Android kill switch still controls it.

## Credentials and configuration

The `store-release` GitHub Environment must allow only `main`. No PR or tag
workflow receives release credentials. It holds:

- `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_KEY_ID`, and
  `APP_STORE_CONNECT_PRIVATE_KEY`: dedicated store release API credentials.
- `GOOGLE_PLAY_SERVICE_ACCOUNT_JSON`: a dedicated service account with release
  access to `co.openvine.app` only.
- `PROVENANCE_APP_ID` and `PROVENANCE_APP_PRIVATE_KEY`: dedicated GitHub App
  installed on the mobile and private provenance repositories only. The workflow
  mints separate repository-limited tokens; the private ledger token cannot
  write the mobile repository, and the tag token cannot read the private ledger.
- `CODEMAGIC_API_TOKEN`: existing repository secret is inherited by the
  environment. Signing and Shorebird secrets remain in Codemagic.

Before starting each store build, the GitHub driver refreshes the existing
application-scoped Codemagic `store_release_credentials` group with a secure,
private-ledger-scoped App token. Native store workflows and the main-only
approved Android distribution workflow import this group;
shared credentials used by other manual workflows remain unchanged.
`PROVENANCE_TOKEN` can access only the private release ledger. Native public
publishing retains the existing `github_credentials` credential, with its
separate permissions and lifetime. The candidate-tag App token stays in GitHub
Actions, is revoked when the coordinator exits, and is never copied into native
builds. Any obsolete `GH_TOKEN`/`GITHUB_TOKEN` entries in the scoped ledger group
are deleted and their absence verified before dispatch. Ledger operations
select that private token without changing the public publisher's environment.
The repository public-list policy is forwarded into the same secure group,
so native builds do not need Actions-variable access. Token values are not placed in build request variables or printed in summaries.
The App private key remains in the main-only GitHub Environment and Secret Manager.

Delegated tokens are not revoked when the dispatch job exits, because Codemagic
continues independently. GitHub's one-hour token expiration still applies:
queued or unusually long builds can outlive it. There is no in-build refresh,
and the native workflow's 60-minute duration does not include provider queue
time or guarantee completion before expiry. Native operations fail when their
scoped token expires; use the partial-result recovery procedure below before
any new dispatch. Token refresh does not repair a previous external mutation.

Start a [manual release](../../mobile/docs/SHOREBIRD_CODE_PUSH.md#cutting-a-release)
on `main` from GitHub Actions or a Codemagic **Start** workflow. Each launcher
uses the existing `github_credentials` group for GitHub repository dispatch
(contents write permission). Only the request build ID travels in the payload.
The GitHub driver reads that build from Codemagic and verifies the app,
platform workflow, main commit and selected inputs. Repeated deliveries of the
same request use the same build label. A new launcher run is a new request.

Only GitHub starts signing workers. Do not supply an expected SHA manually or
retry workers from Codemagic. The scheduled coordinator remains the Android
production-promotion entry point.

Repository variables:

- `RELEASE_TRAIN_IOS`: `off`, `dry-run`, `build`, `testflight`, `app-store`.
- `RELEASE_TRAIN_ANDROID`: `off`, `dry-run`, `build`, `production`.
- `RELEASE_STORE_REVIEW_MODE`: `advisory` (default) or `strict`. Deterministic
  hard stops (`2.5.4` unsupported `UIBackgroundModes`, missing provenance,
  non-ancestor production baseline, unreadable `Info.plist`) always block store
  submission in both modes. In `advisory` mode, path-based review checklist
  findings are surfaced in the run summary without halting automated store
  submissions, including the first Mac App Store submission. Restoring Mac App
  Store distribution after a previous release requires confirmation. In `strict` mode,
  each flagged checklist requires an exact manual `approve_store_review`
  dispatch token.
- `TESTFLIGHT_PUBLIC_GROUP_ID`: defaults to the existing OpenVineTesters ID.
- `TESTFLIGHT_GROUP_IDS`: JSON array of the four existing external group IDs;
  defaults preserve every existing audience. The coordinator never changes a
  group's public link, audience, or access policy.
- `PLAY_MANAGED_PUBLISHING`: `off` or `on`, recorded after checking Play Console.
  The selected edit/track API does not expose this console setting. Unknown
  state holds the production queue; `on` names the remaining console publish
  step and never changes it. Recheck this attestation after console changes.

GitHub rejects a tag creation ruleset bypass for its built-in Actions integration.
The provider-supported adjustment is a dedicated mobile-scoped App token for
candidate tag creation. Configure a creation restriction allowing that App only,
and a separate no-bypass update/deletion ruleset for `release-candidate/*`.
The normal workflow token has contents read, actions read, checks read,
deployments write, and issues write for release-train tracking issues (beta
rejections, App Store rejections, Google Play rejections, queue holds, and
consecutive build failure streaks). Third-party Actions are pinned to commit SHAs.

## Production store review preflight

When the train selects a production candidate, it compares that build’s
verified source commit with the currently published build on the same store.
The Actions summary names the checks to run before App Store submission or
Play production promotion. A dry run reports the same source findings without
submitting. TestFlight and Play internal testing stay available to test fixes.

- **Apple** blocks the return of unsupported audio or Bluetooth background
  modes, which caused review trouble before. Changes to supported devices or
  store assets prompt an iPad screenshot check. Permission purpose strings, App
  Transport Security, entitlements, privacy manifests, export declarations and
  dependency or Flutter upgrades prompt a review of the applicable App Store
  Connect answers. Use the documented past
  [Apple review resolutions](../../mobile/docs/APPLE_REVIEW_RESPONSE.md#appendix-a-historical-review-resolutions)
  and the [App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/).
- **Google Play** flags Android manifest, app Gradle, fastlane configuration,
  dependency lockfile and Flutter version changes for checking the merged
  bundle’s permissions, target API and App content declarations. The
  production track edit must pass the
  [Android Publisher edit validation](https://developers.google.com/android-publisher/api-ref/rest/v3/edits/validate)
  before the coordinator commits it. A refused validation discards the edit and
  leaves the build available for retry after the issue is fixed. Check Play Console’s
  [pre-review checks](https://support.google.com/googleplay/android-developer/answer/14807773)
  when reviewing the listing and the candidate.
- **Both stores** flag changes to the screens and code behind moderation
  (filtering, reporting and blocking), reviewer access, account deletion,
  consent and legal/support flows. Exercise the affected flows on the selected
  build and update reviewer access instructions or disclosures as needed.

Fix confirmed problems before submitting. In `advisory` mode (the default),
deterministic hard stops still block submission while path-based checklist
findings are printed in the summary without halting automated submission. In
`strict` mode, when the flagged flows and store listing are ready, copy the
summary’s `approve_store_review` value into a manual `Store release train`
dispatch with `dry_run=false`. The confirmation applies to one platform, build,
production baseline and set of findings. The coordinator keeps it until that
store accepts the build, so a deferred or refused attempt is retried by later
ticks without another dispatch. A different candidate, baseline or set of
findings needs its own report. Scheduled runs and dry runs never accept a new
value. Missing provenance, a production commit outside the candidate’s history,
other comparison failures and known regressions offer no value to confirm: they
stop that store’s submission in both modes until fixed, while builds, betas and
the other store continue.

Check screenshots, reviewer login and declarations changed directly in the
store consoles as part of the console change. Exercise remotely enabled
features and live moderation on the candidate when applicable.

## Bootstrap and activation

Dispatch with `setup_codemagic=true`, `dry_run=true` to preview, then
`dry_run=false` to securely upsert the inherited API token into the existing
Codemagic `github_credentials` group. The v3 API uses `secure:true`. The script
verifies encryption metadata and never prints values. Subscription output is
restricted to plan category, pricing model and status; confirm three concurrent
builds and M4 coverage with the provider before activation.

Dispatch with `bootstrap=true`, first dry and then live, to reconcile existing
store versions, every Play track's identities, and existing GitHub stable tags.
Unmapped or conflicting Play identities stop bootstrap. Existing provenance
remains immutable.

After both complete paths have merged: observe `dry-run` for both platforms,
then `build` and one actual internal availability on each store, then
`testflight` and one public availability, then `app-store`/`production`.
Record the Android rejection-email operator at activation. Use the Play
lifecycle hold, rejection emails and the Android kill switch to stop and
investigate a rejected release.

Scheduled iOS builds, including retries, are spaced at least twelve hours apart.
Public TestFlight releases also require twelve-hour spacing and fewer than two
beta review submissions in the trailing 24 hours. The durable operation journal
preserves that spacing when an already-approved build needs no new review or an
accepted request is recovered after interruption. First public group attachment
uses the same budget whether it is fresh or recovered, with at most one build
starting public distribution per tick. Completing missing groups for an
already-public build preserves its original cadence clock.

App Store submissions must be at least 48 hours apart. The coordinator checks
App Store Connect for the prior version's state and leaves pending review or
publication alone. If the prior version becomes available after 48 hours, the
next eligible build can submit on that tick. If it becomes available earlier,
the next submission waits until the interval from the prior submission ends.
Google Play promotions require at least 48 hours since the preceding promotion
or newly observed production availability. Accepted operations preserve the
cadence across recovery and acknowledgement on both stores.
App Store submission has no additional TestFlight soak requirement and leaves
an existing review queued unless a real bug requires withdrawal. The coordinator
keeps polling hourly and crash monitoring/fix work continues independently.
These limits govern automated actions: they do not recall accepted reviews,
control store approval timing, or prevent direct manual console releases.
Android replacement preserves the current internal candidate's
full continuous six hours, including when a manual build supersedes a
scheduled candidate.

### Google Play review and availability

The controller and release-note baseline reader use the documented
`applications.tracks.releases.list` lifecycle API through protected service-account
credentials. These observation reads do not create or invalidate publishing edits.
Only `PUBLISHED` releases count as available or start internal testing exposure;
a configured track's `completed` rollout status does not prove publication.
Pending review/publication is preserved, and current rejections or incomplete
lifecycle reads stop Android release actions. Published, pending, and rejected
states are reflected separately in deployment audit statuses. A superseded
rejection stays in the audit when its build has a provenance record.

The first complete lifecycle read initializes versioned publication evidence.
Published internal builds start a fresh six-hour exposure period. The highest
published production build starts the 48-hour wait, preserving any later recorded
promotion time. A later observation of the same or an older production build
preserves that clock. Incomplete lifecycle reads leave both timers untouched.

An API error requiring review submission through Play Console is a provider
restriction, not successful publication. The controller does not silently stage
changes with `changesNotSentForReview=true`, acknowledge failures, or rebuild
retained signed artifacts to conceal that restriction.

## Recovery

### Native credential expiry and partial results

A native failure is not proof that nothing was published. Do not rerun an old
Codemagic job with its captured credentials, or treat fresh credentials as a
recovery mechanism. Inspect the exact Codemagic build and its allocated
`<platform>_release.env`, Shorebird release list, App Store Connect build or
Play internal track, any requested GitHub release publication, and private
ledger before starting another build.

- Before identity allocation or external mutation, a new GitHub dispatch can
  retry after the failed provider build is terminal.
- After Shorebird registration, that release identity is spent even if the
  provenance write failed. Preserve the signed native artifacts and retained
  `<platform>_provenance.json`; never rebuild or overwrite that identity.
- An allocated store build without completed provenance is observation-only,
  excluded from promotion and CI eligibility. Its presence does not block
  later eligible candidates; existing cadence/exposure rules still apply.
  A conflicting record holds the queue for reconciliation. Restore only the
  original authenticated record through the
  existing private provenance create-only procedure, with its original source,
  version, and HMAC verification. Never reconstruct it from current settings.
  If the original record is unavailable or cannot be authenticated, recovery of
  that release is unsupported: leave it unpromoted, resolve its store/provider
  state, and create a new identity through GitHub dispatch. Do not enable
  patching for that orphan release.
- If Play accepted an upload before the ledger receipt failed, verify the exact
  version code on its track first. The artifact identity and digest are recorded
  before upload; the coordinator observes actual track membership and does not
  upload an already-present candidate again. If acceptance is unknown, leave it
  held until resolved. A failed receipt is not permission to upload or rebuild.
  The publisher recovers a bundle upload itself in two cases, before any track
  update or commit. If Google's response to the upload is lost, it continues
  when the Play draft holds the exact version code and digest; if the bundle is
  absent, it discards the draft and sends the same bytes once more in a new one.
  If Google rejects the upload because the draft expired, it also sends them
  once more in a new draft. Any other upload error, a conflicting or unreadable
  inventory, a failed discard or a second failed upload still stops and holds
  the queue.

For a retained original record, `shorebird_provenance.rb policy-required`
authenticates its HMAC without needing raw dart-defines. Run it in the trusted
environment containing the original provenance HMAC key and key ID, verify its
source and version against the recorded build and native artifact, then use
`shorebird_provenance_store.sh create`. The existing create-only history guard
still applies. Do not replace an existing record or place either key into an
artifact, command argument, or log.

There is no automatic restoration of missing provenance or ambiguous store
receipts in this credential repair. An operator must reconcile those partial
results. Expiry may require a new native build after reconciliation; neither
token renewal nor a successful controller run proves that an earlier release
completed. Preserved artifacts remain subject to Codemagic retention.

Dispatch `acknowledge` with the exact item from the run summary: an
`ios-build:<store-id>` or `macos-build:<store-id>` beta rejection,
`ios-version:<store-id>` store rejection, or a failed operation identity.
Set `dry_run=false`: a dry run does not save the acknowledgement.
Resolve the provider failure before acknowledging. The train files deduplicated
`release-train-rejection` issues for TestFlight beta rejections, App Store
version rejections, Google Play rejections, active queue holds, and streaks of
two or more consecutive scheduled build failures. A beta rejection clears itself
once Apple passes a newer build of that platform, so acknowledge one only to
clear it without that, for example after Apple reverses its decision, or to let
rebuilds of the rejected source back into review. Rebuilds of a source stay out
until every beta rejection of it is acknowledged. When the train sees a rebuild,
the run summary lists the outstanding acknowledgements. For an ordinary
upload failure, an `android-upload:<n>` hold clears when a complete Play
read with no rejection shows build n on internal or production at n or higher.
A Flutter library rejection uses the same hold key. Seeing that build on
Play cannot clear it. Follow the [inspection and acknowledgement steps](../../mobile/docs/ANDROID_DEVICE_SUPPORT.md#inspecting-and-acknowledging-a-rejected-bundle)
or verify a healthy Play read shows a strictly newer production build.
The rejected number stays excluded after the hold clears.
For an App Store rejection, use the [App Review reply template](../../mobile/docs/APPLE_REVIEW_RESPONSE.md#replying-to-a-rejection)
to address each finding and tell the reviewer how to verify the fix. Reply in
App Store Connect before acknowledging a rejection that requires resubmission.

The acknowledgement is durable and recorded in the deployment history. Version
acknowledgements are bound to the observed marketing version as well as the store
record ID. Positive submission acceptance consumes the grant, and a newer review
submission timestamp invalidates an older acknowledgement, so a later rejection
requires a new acknowledgement even when the record and version are reused.
A repeated provider failure creates a new hold even after an earlier acknowledgement.

An acknowledged App Store rejection resolves only its exact existing review item
and resubmits that submission. It never removes unrelated items or cancels a
review. Interrupted draft/item creation is resumed using the same resources;
only positive accepted-review evidence completes the mutation journal. When an
error stopped after version edits, acknowledge the current rejected version and
the named operation hold after checking the provider state. A manual accepted
submission of the same or a newer version supersedes an older interrupted intent,
so the old artifact is not replayed. The train never resubmits the live App Store
build, or any build numbered at or below it, even after an acknowledgement. A
rejection fix can attach a build whose marketing version is newer than the
listing's, so the live build is matched by its App Store Connect id.

A failed build is retried once. The shared allocator reuses only an unspent
identity and verifies the previous scheduled builder is terminal; spent
Shorebird/provenance/store identities receive a new reservation. An ambiguous
build start is located by its durable provider label before anything is retried.
An unresolved start holds the queue instead of sending another POST.

Every Play commit, including manual internal publishing and retained-artifact
retries, uses `ERROR_IF_IN_REVIEW`. A refused upload retains the signed AAB,
original digest, source, build number, artifact name and Codemagic build ID in
private state. Retries authenticate artifact retrieval and verify the
build-recorded digest before upload; expired bytes stop the queue and are never
replaced by a rebuild of that identity. Preserve Codemagic artifact retention
longer than pending-review intervals.

Set iOS to `build` to stop public/store submissions. A Play rejection needs no
level change: while Play reports it, the train stops Play uploads and promotions
on its own while continuing `SKIP_PLAY_UPLOAD=true` direct-distribution builds
and GitHub/Zapstore publishing. Setting Android to `build` stops Play promotion
and also GitHub/Zapstore distribution, Zapstore catch-up and the direct-download
lag alert; use it only to stop every Android channel. `off` stops new work. Lowering a
level cannot recall a submission already accepted by a store; use the owning
store console when an accepted release must be stopped.

Public deployment payloads contain only version, build number, source SHA and
store ID. Artifact URLs and private ledger state never enter public payloads.
