# Shorebird Code Push

Shorebird ships Dart-only fixes to already-released builds over the air. A
patch reaches users on their next app launch without a store submission.

Read this before changing anything in `codemagic.yaml` that touches a store
artifact, and before shipping a patch.

## The one rule that matters

**A build is patchable only if it was produced by `shorebird release`.** That
command links the Shorebird updater into the engine; a plain `flutter build`
does not. If a store-bound artifact is ever built with `flutter build`, that
version is permanently unpatchable — there is no way to fix it after the fact
short of shipping a new store release.

This is why the Play AAB and App Store IPA steps in `codemagic.yaml` call
`shorebird release`. Do not "simplify" them back to `flutter build`.

## What can and cannot be patched

| Change | Patchable |
|---|---|
| Dart code — logic, UI, strings | Yes |
| Native code (Kotlin/Swift, plugins with native parts) | No |
| Assets bundled at build time | No |
| Adding or upgrading a dependency with native code | No |
| Flutter or engine version | No |

Divine's patch workflow rejects changes to native and asset sources. Keep the
CLI's artifact checks enabled by leaving `--allow-native-diffs` and
`--allow-asset-diffs` unset. Fixes that need native or bundled asset changes
require a store release.

Shorebird 1.6.159 can [ship changed Flutter assets](https://docs.shorebird.dev/code-push/assets/).
Even a Dart icon change can alter the generated font. For Flutter 3.50.3,
the patch workflow first runs the signed command in dry-run mode and rejects
any changed or excluded asset, including empty files. The release configuration
excludes every Flutter asset from upload and sets a zero-byte cap so the
subsequent staging build cannot bundle assets. The dry-run report omits removed
assets and generated registry files such as `FontManifest.json`; the patch
source check covers those by rejecting asset and pubspec changes. Keep these
settings when
upgrading the CLI and verify the dry-run report format against the new pin.

## How Divine is set up

The app is `mobile/shorebird.yaml` → `app_id`, owned by the **Divine**
organization in Shorebird (not an individual's account).

### Privacy disclosure

Shorebird checks for patches when the app launches. The request includes a
random identifier unique to that app installation, the app, release, and patch
versions, update channel, platform, and device architecture. Shorebird also
records patch download, installation, and failure status. This information is
used to deliver updates, diagnose update failures, and produce aggregated
update and active-install analytics. The installation identifier is not an
advertising identifier and is not used for advertising or cross-app tracking.

Keep the public privacy policy and store disclosures aligned with this
behavior. In App Store Connect, disclose Device ID, Product Interaction, and
Other Diagnostic Data for App Functionality and Analytics, without tracking.
Mark them as not linked only while neither Divine nor Shorebird joins the
installation identifier to Divine account data. In Google Play, disclose Device
or other IDs, App interactions, and Diagnostics as required collection for App
functionality and Analytics. Mark the Google Play data as not shared only while
Shorebird is contractually acting as Divine's service provider or processor.
Do not finalize that answer until the DPA is executed and the privacy review
confirms that its terms cover data relating to every intended user, including
minor users.

| Artifact | Built by | Patchable |
|---|---|---|
| Play AAB | `shorebird release android` (Shorebird Flutter fork) | Yes |
| App Store IPA | `shorebird release ios` (Shorebird Flutter fork) | Yes |
| Zapstore / GitHub per-ABI APKs | `flutter build apk --split-per-abi` (stock Flutter engine) | **No** — deliberate |
| macOS DMG | `flutter build macos` | No — not wired |

The Zapstore APKs are an intentional exception: Shorebird has no
`--split-per-abi`, and its universal APK would inflate the download for every
sideload user. Those installs cannot receive patches. Play and App Store
installs can.

Because the Play AAB and direct-download APKs use different Flutter engines,
engine-specific behavior can differ even when both artifacts come from the same
Codemagic run. Their build numbers can differ too: the APK uses
`PROJECT_BUILD_NUMBER`, while the AAB uses the higher of that value and the next
available Play build number. If Google Play can't report its latest build
number, the build stops before signing instead of guessing, as the iOS lookup
does.

Shorebird's native `auto_update` is disabled because it always checks `stable`
and would race the staged-patch validation relaunch. The app replaces it during
startup, before `runApp`, so a Dart-side failure mid-launch does not strand the
check: ordinary installations check `stable`, while a tester who has
downloaded a staged patch stays subscribed to `staging` until they explicitly
return to stable updates in Developer Options.
`shorebird_code_push` is a runtime dependency. Startup also records patch availability and the current
patch number in logs and Crashlytics custom keys. Use those values when
triaging crashes that may be patch-specific.

### Third-party attribution

`shorebird release` statically links Shorebird's Rust updater into the Flutter
engine. Flutter's license collector does not discover that native dependency:
it assembles `NOTICES` from Flutter, `sky_engine`, and packages in the Dart
package configuration. Divine therefore registers the updater's MIT and
Apache-2.0 license choices from `assets/licenses/` during app startup so both
appear under **Shorebird updater** in Settings → Legal → Open Source Licenses.
The updater is offered under either license at the recipient's option; showing
both documents records the available choices, rather than asserting that both
licenses must be satisfied simultaneously.

The bundled texts were copied from `shorebirdtech/updater` at commit
`1f85c4ab1ee5b540269b9859c75e1bffbb9050c7`, with one trailing newline added
to each local text asset (upstream license blob ids
`6802bc4b80c0f8df1413d55b16267c0969e352c9` and
`a7e77cb28d386ec6eddeaabf441f91473ddefa1e`). The store engine paired with the
current Flutter 3.50.3 pin is `26b7396d823ab8bd335f435ab4100534d11e6358`.

When Flutter or Shorebird changes, re-check attribution without producing a
store artifact:

1. Read `bin/internal/engine.version` from the Flutter SDK selected by
   Shorebird.
2. Compare the Shorebird fork's root `LICENSE` and cached
   `bin/cache/pkg/sky_engine/LICENSE` with the corresponding stock Flutter
   files.
3. Search those files for `shorebird` and `updater`, and inspect the fork's
   `flutter_tools` asset collector changes.
4. Compare the immutable upstream updater license blobs above with the current
   updater license files. Update the bundled assets and this provenance only
   when the canonical texts change.

### Flutter version

Shorebird ships its own Flutter, so `FLUTTER_VERSION` in `codemagic.yaml`
duplicates the workflow's `flutter:` setting and is passed to
`shorebird release --flutter-version`. **Keep the two in sync**, and when
bumping Flutter, confirm the target is in `shorebird flutter versions list`
first — Shorebird supports a subset.

Codemagic pins each supported Flutter version to a specific Shorebird CLI
release and source revision. New store builds use Flutter 3.50.3.

| Flutter | Shorebird CLI | CLI revision |
|---|---|---|
| 3.50.3 | 1.6.159 | `4a9958649e6c997fdfe07ac296de44894446beb8` |
| 3.47.9 | 1.6.138 | `86b9685a87ba8945ddca2d1dfcd20b6828233f59` |

Move the app, CI, and store build pins together. During the Flutter 3.44
release train, Shorebird's 3.44.0 engine crashed at launch in the Dart async
FFI path used by `cupertino_http`. Recovery required moving every build pin
to the refreshed 3.44.9 engine. Add new pairs to the installer and its
configuration tests, and retain every pair still needed by a patchable release.

For a patch, `PATCH_FLUTTER_VERSION` selects the SDK and its pinned CLI on the
build machine. Both platforms check the Flutter version, CLI version, and full
CLI revision against private release provenance before checking out the patch
branch. Shorebird resolves the patch engine from the release itself, so the
patch command takes no `--flutter-version`.

## Public community Rooms configuration

`CONCORD_INVITE_URL` and its paired secure `CONCORD_RELAY_URL` are optional
build configuration available to the workflow, not command-line arguments or
values stored in this repository. When supplied,
the iOS/Android release jobs merge the pair into the private mode-0600 defines file
before the normal Shorebird build and authenticated provenance record. BETA and
PRODUCTION channels use the same path. macOS direct-download builds merge the pair into
their existing private defines file. None of these steps prints the value.

A configured invitation enables Rooms through the existing feature-flag default;
no separate `FF_CONCORD_CHAT` or device developer switch is needed. Account and
protected-minor restrictions still apply, and invalid configured membership shows
an error instead of opening POC rooms. Without an invitation, the existing explicit
reviewer `FF_CONCORD_CHAT` opt-in remains available.

Patch jobs authenticate the original release record before deciding whether the
pair belongs in their compile configuration. An older release without either
key keeps both absent, even if today's workflow environment contains one. A release
that recorded both requires the original values, and the existing fingerprint check
rejects drift. This does not permit native/asset changes or bypass patch source,
key, or provenance validation; a changed community configuration needs a new
release. An invite-only original or a wrong compiled backend requires a full
build. Both variables arm subsequent beta, production, and direct macOS builds
until removed from the workflow environment.

## Cutting a release

Use `main` in either service. In Codemagic, choose **Start new build** and
pick the request workflow in the middle column. In GitHub Actions, run the
workflow in the last column directly.

| Platform | Codemagic | GitHub Actions |
| --- | --- | --- |
| iOS | Start iOS TestFlight Release | [iOS TestFlight Release](https://github.com/divinevideo/divine-mobile/actions/workflows/ios_testflight_release.yml) |
| Android | Start Android Store Release | [Android Store Release](https://github.com/divinevideo/divine-mobile/actions/workflows/android_store_release.yml) |
| macOS | Start macOS TestFlight Release | [macOS TestFlight Release](https://github.com/divinevideo/divine-mobile/actions/workflows/macos_testflight_release.yml) |

A green request means GitHub accepted the handoff. Open the linked Actions
workflow and follow its run for the actual build and upload. GitHub checks the source and Mobile CI,
refreshes scoped credentials, and starts a separate Codemagic job marked
**Automated only**. Never restart that job from its play button. If a request
times out, check Actions and Codemagic for a matching build before trying again.
See [store operations](../../docs/superpowers/release-train-implementation-20261117.md)
for token lifetime and partial-result recovery limits.

All platforms use the same marketing version. The allocator advances it once
when iOS goes to App Store review, including while it is waiting for approval.
For example, submitting 1.0.52 opens 1.0.53 for subsequent builds. Keep using
1.0.53 with increasing build numbers until iOS submits 1.0.53. TestFlight,
macOS, Play, and GitHub releases do not advance the version. Stable GitHub
tags remain immutable, so publish at most one stable release per version.

The version in `mobile/pubspec.yaml` sets a minimum for deliberate major or
minor changes. The ledger retains iOS submission claims after withdrawal or
rejection. If a store already closed a version, wait for the next shared
version and check the ledger against App Store Connect.

iOS publishing uploads the Shorebird IPA and requests automatic external TestFlight
distribution (`submit_to_testflight: true`, `submit_to_app_store: false`).
Codemagic assigns the build to the external groups named in `ios-build`'s
`beta_groups`, then submits it for Beta App Review when Apple requires it.
These are the existing groups read from App Store Connect on 2026-11-16:
**OpenVineTesters**, **VIP Testers**, **Testflight Expansion from Waitlist**,
and **friends-of-rabble**. Preserve their exact names when configuring publishing.

Before each build, agents update the reviewed tester description in
`release-notes/<marketing-version>-testflight.json`. The workflow copies that
version's file to `mobile/release_notes.json`, which Codemagic uploads as
TestFlight's **What to Test** text during post-processing. A missing file stops
the build rather than reusing another version's description. These notes do not
submit an App Store version or replace its public description.

App Store Connect provides automatic internal TestFlight distribution separately.
This depends on configuration outside this repository.

There is exactly one internal tester group: **Divine Internal**. It must have
**Automatic Distribution** enabled, and it must contain no external testers —
the group is managed separately from external testing. Codemagic does not name
the internal group in `beta_groups`, so nothing in this repository fails if its
automatic-distribution toggle is turned off or the group is renamed. Manage
membership in App Store Connect.

Because it is a single group, it is also a single point of failure: if its
Automatic Distribution is off, no internal tester receives any build, and
every Codemagic run still reports success.

A green Codemagic build confirms the IPA upload, not completed post-processing,
Apple review or tester distribution. After each iOS build, agents verify:

1. The build finishes processing and its **What to Test** text matches the notes.
2. The build is available to **Divine Internal** and assigned to all four external groups.
3. **Automatically notify testers** is enabled (`autoNotifyEnabled: true`), so
   Apple approval releases the build without another manual promotion.
4. The external state reaches **Testing** (`IN_BETA_TESTING`) and testers can
   access the build. Report **Waiting for Review** or **In Review** accurately
   until Apple clears it; an upload is not external delivery.

A build that uploaded but never reached testers looks identical to a healthy
one from Codemagic alone, which is why this is a checklist rather than a
closing remark.

Internal sign-off is not a gate for external TestFlight submission. Existing
usable builds are not expired automatically to replace a build awaiting review.
After the external cohort passes, an agent can perform an authorized manual
App Store promotion by selecting that exact build for the marketing version and
submitting it for App Store Review. Do not rebuild between those gates; the
binary reviewed for public release must be the Shorebird binary exercised by
both tester cohorts. Android uploads the same Shorebird-enabled release to
Play's internal testing track first. After internal testing passes, promote
that exact Play artifact to broader testing and then production manually; do
not rebuild between gates.

Release commands pass `--public-key-path`, so every new store binary only
accepts signed Shorebird patches. A release built without the public key cannot
be retrofitted later; cut a new store release instead.

After `shorebird release` succeeds, CI writes a create-only record to the
private `divinevideo/divine-release-provenance` repository. It binds the
platform and complete release version to the build commit, source tree, patch
baseline, Flutter version, exact Shorebird CLI revision, and keyed fingerprints
of every dart-define. The record contains no dart-define values. If recording
fails, treat the release build as incomplete and do not patch that release.

### Headless iOS TestFlight release

A cloud agent can trigger and monitor `ios-build` through GitHub Actions without
controlling a laptop or browser. Configure the repository Actions secret
`CODEMAGIC_API_TOKEN` with a Codemagic API token that can read team builds,
update app-scoped secure variables, and start builds for this app. The main-only
`store-release` environment must hold `PROVENANCE_APP_ID` and
`PROVENANCE_APP_PRIVATE_KEY`; the repository variable
`DIVINE_PUBLIC_PEOPLE_LIST_EXCLUDED_D_TAGS` supplies the native public-list policy.
The workflow fails before submission when required configuration is absent.
Never put the token in a command, issue, or chat.

From a cloud shell with GitHub access:

```bash
gh workflow run ios_testflight_release.yml --ref main -f source_sha=FULL_LOWERCASE_40_CHARACTER_SHA
gh run list --workflow ios_testflight_release.yml --event workflow_dispatch --limit 5
gh run watch RUN_ID --exit-status
```

Omit `-f source_sha=...` to select current `main`. The selected commit must equal
current `main` and the workflow checkout, with its own successful main-push or
merge-queue Mobile CI workflow and matching `Mobile CI` check. If `main` moved
since dispatch, dispatch again from current `main`. Codemagic also compares its fetched checkout against
`RELEASE_EXPECTED_SHA` before any Shorebird or store operations.

The driver selects `DEFAULT_ENV=PRODUCTION`, `RELEASE_CHANNEL=BETA`, and
`PUBLISH_TO_GITHUB=NO`. It records the Codemagic build ID, URL, source SHA, and
status in the Actions logs and step summary. Success requires the fetched commit
to match and both the build and App Store Connect processing to finish. This
submits the beta via the existing `ios-build` publishing configuration; it does
not submit a public App Store release. Apple Beta App Review and external group
availability still need separate verification in App Store Connect.

GitHub release requests run serially. The driver refuses to start alongside a
visible active iOS build, including builds started manually, and follows a
matching build when retrying the same GitHub run. Codemagic offers no atomic
idempotency key or cross-client lock: do not start manual iOS builds while this
workflow is submitting. An ambiguous submission is never automatically retried;
reconcile the recorded GitHub run label in Codemagic first. A rerun with no
visible matching build stops rather than submitting again. A timeout stops only
the monitor; inspect the recorded build URL before starting another request.

Pending App Store Connect processing blocks another build even when Codemagic
reports the earlier build failed or was canceled. Historical upload-only builds
can have no App Store Connect task status after a successful upload. The driver
checks their publishing configuration at the exact source commit with Ruby's
safe YAML parser (available on the Ubuntu runner), and permits only verified
upload-only builds without asynchronous submissions, group assignment or notes.
An unreported status for a beta-submitting or unknown configuration stays blocked.

### Release identity ledger

The release identity ledger lives in the `allocations/` tree of
`divinevideo/divine-release-provenance`:

- `allocations/builds/<platform>/<n>.json` reserves build number `n` for a platform.
- `allocations/keys/...` is the key index for those reservations.
- `allocations/claims/<version>/<channel>.json` claims a version for a channel.
- `allocations/bootstrap.json` marks that the ledger has been seeded.

The allocator makes create-only writes: it never overwrites an existing file.
That arbitrates reservations made under different keys. A retry under the same
key intentionally reuses its unspent number, so callers must ensure only one
build runs under that key at a time. These are application guarantees, not
credential restrictions: the token may still have update and delete permission.
`mobile/scripts/release_train/ledger.py` defines these paths.

Before builds start allocating from the ledger (a later pull request), seed it
once from the live store data with the manual Codemagic workflow
`release-identity-bootstrap`. It defaults to `DRY_RUN=YES`, which writes
nothing. Run it as a dry run first, check the output, then run it again with
`DRY_RUN=NO` from `main`; a write run from any other branch is refused before
store lookups. It fails closed if either store lookup (App Store Connect
versions, Google Play production track) errors or Play has no submitted codes.
iOS claims include waiting, in-review and rejected versions; only
`PREPARE_FOR_SUBMISSION` and `READY_FOR_REVIEW` are excluded. Once claimed,
a version stays claimed even if its submission is rejected. Play drafts do not
claim a marketing version.

The dry run lists the ledger files a real run would create (`would create:`);
the real run prints the same list under `created:`. `ledger already
bootstrapped; nothing to create` means nothing is missing. If a Play
production version code cannot be mapped to a version, the run stops before
writing anything and names the code; add
`allocations/builds/android/<code>.json` with a verified `"version"` string,
then rerun. Never manufacture or edit patch provenance under `releases/` to
repair an allocation mapping.

Before builds use this allocator, add conflict backoff, atomic output writes,
and enforcement of one active builder per scheduled platform/source key, as
tracked in the allocator implementation plan's review corrections.

## Shipping a patch

Shorebird is an emergency repair path, not a second feature-delivery channel.
Do not freeze `main` after a store release and do not build a patch from the
current `main` tree. Build it from a release-specific patch line rooted at the
immutable provenance baseline instead. That keeps unrelated work merged after
the release out of the production payload.

### Patch eligibility

| Situation | Action |
|---|---|
| Small, understood Dart-only production regression | Shorebird candidate |
| Native, Flutter/engine, plugin-native, or bundled-asset change | Store release |
| Broad refactor, feature, or behavior expansion | Store release |
| Database or persistent-data migration | Store release unless mobile and platform owners explicitly establish backward compatibility |
| Fix needs substantial post-release architecture | Backport a smaller fix or cut a store release |
| Cannot reproduce against the released baseline | Do not patch |
| Cannot validate the exact release plus patch | Do not promote |
| Zapstore APK or macOS build | Not patchable in the current setup |

The preflight deliberately rejects every `pubspec.yaml` and `pubspec.lock`
change even though some pure-Dart dependency changes can be patchable. That is
a conservative operational boundary, not a claim about Shorebird's technical
capability. Cut a store release unless this policy is deliberately revised and
test-backed.

### Prepare the release patch line

1. Confirm the incident meets the eligibility policy and identify the exact
   live release with `shorebird releases list` or the Shorebird console.
1. Reproduce the failure against that release or explain why reproduction is
   impossible. Establish the failing layer before changing code.
1. Land the minimal fix and its regression test on `main` through the normal PR
   process. The release line is a backport destination, never the source of a
   product fix and never something merged back into `main`.
1. Read the private provenance and create the remote branch at its recorded
   `patch_baseline_commit`:

   ```text
   shorebird-patch/<platform>/<release-version>
   ```

   For example, iOS release `1.2.3+456` uses
   `shorebird-patch/ios/1.2.3+456`. Create this operational worktree from the
   recorded baseline, not `origin/main`; this is the sole exception to the
   normal task-worktree rule. The authenticated record lives at
   `releases/<platform>/<release-version>.json` in the private
   `divinevideo/divine-release-provenance` repository. After reading its full
   40-character baseline, create the line explicitly:

   ```bash
   git fetch origin
   git worktree add \
     .worktrees/shorebird-<platform>-<release-version> \
     -b shorebird-patch/<platform>/<release-version> \
     <patch-baseline-commit>
   ```
1. Cherry-pick the already-reviewed `main` fix onto the patch line. Do not add
   cleanup, refactors, features, merge commits, or unrelated generated output.
   If a backport needs adaptation, revise and review the portable fix on `main`
   first, then backport it. Use plain `git cherry-pick <sha>`, never
   `--ff` or a fast-forward merge: those put `main`'s own commit object on the
   line, and the patch-source validator correctly refuses any line containing
   a commit that is already on `main`.
1. If the release already has a patch, start from its existing patch line and
   add the next fix. A Shorebird patch replaces the release's Dart program and
   only one patch is active at a time, so every later patch must retain all
   fixes from the currently active patch. Never recreate a later patch directly
   from the bare release baseline.
1. Push the exact patch branch. Its contents were reviewed through the `main`
   PR; it is not a second product PR and must not be merged to `main`. Keep the
   branch until the release is no longer supported so cumulative patches remain
   reproducible. Repository rules prohibit deletion and non-fast-forward
   updates under `shorebird-patch/**`; never bypass that protection. Before
   pushing, compare the complete patch line and confirm every commit is an
   intentional backport:

   ```bash
   git log --oneline <patch-baseline-commit>..HEAD
   git diff --stat <patch-baseline-commit>..HEAD
   git push -u origin shorebird-patch/<platform>/<release-version>
   ```

   Config trust is shared across git worktrees, so a patch worktree is
   already trusted whenever the main checkout's `mobile/mise.toml` is — the
   normal case, and why this step is usually a no-op. It bites on a machine
   whose main checkout was never trusted (a clone cut fresh for the drill),
   under `paranoid` mode, or on mise older than `2026.7.5`, which predates
   that sharing. Then every `mise exec` step in the hook aborts, and because
   the analyze step sends stderr to `/dev/null` the trust error never reaches
   the terminal: the hook prints a bare `Analysis failed!` with nothing above
   it. Check with `mise trust --show` from the patch worktree's `mobile/`
   directory and run `mise trust` there if it reports `untrusted`. Then run
   `flutter pub get` explicitly and confirm `git status --short` is clean so
   no lockfile churn joins the patch payload — `flutter analyze` would
   resolve dependencies itself, but a `pubspec.lock` change is a blocked path
   and would fail the patch-source validator. The hook also warns that
   `shorebird` is not a semantic branch prefix; that warning is expected on a
   patch line, which never becomes a PR. Never reach for `--no-verify`.

### Build, validate, and promote

1. Start `ios-patch` or `android-patch` manually **from `main`** in Codemagic.
   `main` supplies the current trusted workflow; `PATCH_BRANCH` supplies the
   isolated app source. Use:
   - `CONFIRM_PATCH` = `YES` (defaults to `NO`; the build aborts otherwise)
   - `RELEASE_VERSION` = the exact release string, e.g. `1.0.9+247`
   - `PATCH_FLUTTER_VERSION` = the Flutter version in the original release
     build log. The default is `3.50.3`. Select `3.47.9` for releases made
     with Shorebird 1.6.138. If verification rejects the pair, check the
     release record before retrying.
   - iOS only: `XCODE_VERSION` = the Xcode version in the original release
     build log; it defaults to the version `ios-build` pins. Releases recorded
     with an Xcode build ID in provenance reject a patch built with any other.
     Older releases carry none: verification prints a NOTE and accepts
     whatever you select, so read the version from the release log yourself,
     for example `26.5`.
   - `PATCH_BRANCH` = `shorebird-patch/<platform>/<RELEASE_VERSION>`
   - `RELEASE_COMMIT` = optional source assertion; normally leave it empty
   - `DEFAULT_ENV` = **the same value the release was built with**
1. The workflow authenticates provenance and configuration before fetching the
   exact remote patch branch. When the invite validator needs Dart packages,
   it resolves them in a temporary copy of `main` so the selected SDK cannot
   rewrite the checkout's lockfile. The workflow then verifies the branch
   name, release ancestry, linear history, that no patch commit is already on
   main, blocked paths, and non-empty Dart diff. It resolves dependencies with
   `flutter pub get --enforce-lockfile` on the verified patch source. It
   prints every included commit and Dart file. The incident owner and a mobile
   reviewer must read that complete output before proceeding; the relevant iOS
   or Android platform owner must approve promotion.
1. The workflow publishes to `staging`, never directly to `stable`. Validate
   the exact release plus staged patch on the affected platform using the
   **Shorebird Patches** section in Settings → Developer Options (see
   [Validating a staged patch](#validating-a-staged-patch) below). Verify the
   regression, adjacent behavior, startup, and the current patch number.
1. Record the incident owner, mobile reviewer, platform owner, release version,
   patch number, validation evidence, and rollback decision in the incident or
   patch issue. Then promote the exact approved patch:

   ```
   shorebird patches set-track --release <version> --patch <n> --track stable
   ```

   `shorebird patches promote --release-version <version> --patch-number <n>`
   is the deprecated legacy shorthand in the pinned CLI. Do not use it in new
   automation. After promotion, tap **Return to stable updates** in Settings →
   Developer Options → **Shorebird Patches**. Do not switch the validation
   device back before promotion: its next launch would check `stable` and could
   roll back the staged patch.
1. Monitor patch installation/failure diagnostics and the original production
   signal after promotion. If the patch regresses behavior, roll it back first
   and investigate second; rollback is emergency recovery, not validation.
1. iOS and Android have independent releases, provenance, patch branches,
   approvals, and patch runs. Never assume success on one proves the other.

The patch workflow fingerprints the regenerated dart-defines with the same
key used by the release and fails before compiling when any key differs. It
prints key names only, never values or mismatched fingerprints. Restore the
release configuration when the intended patch should preserve behavior; cut a
new store release when the configuration change is intentional.

Missing, malformed, overwritten, differently keyed, or explicitly unpatchable
provenance fails closed. Do not recreate a missing record from current values.
Recover it only from trustworthy release-build evidence; otherwise cut a new
store release.

The iOS `1.0.21+849` release predates automatic provenance. Its actual build
commit is `a46851e924b183fa0cb2ce6c6cfaae7ed02cc189`; the equivalent reachable
`main` baseline is `2504f4d871a9c1790e3e39f8398027bdc5105d04`. Both have tree
`a17e0660a782e439c5d405c2d06dd49e5b7fbc81`, which CI verifies. Its private
record is deliberately marked unpatchable because the historical dart-defines
cannot be established from source control.

### Validating a staged patch

An ordinary installed build polls `stable`. A patch published to `staging` is
invisible until a tester explicitly subscribes the installation through
Developer Options; promoting first would defeat the validation gate.

`shorebird preview` cannot close that gap on iOS. It downloads the release
artifact and tries to install it, but our IPA is signed for App Store
distribution: `get-task-allow` is false, `beta-reports-active` is true, and
the profile carries no `ProvisionedDevices`. `ideviceinstaller` rejects it
with `0xe800801f`. That is a property of the artifact we ship, not a
misconfiguration — an installable preview would need a development- or
ad-hoc-signed build, which is a different binary from the one under test.

So the affordance lives in the app. Settings → Developer Options →
**Shorebird Patches** shows the running patch number. Its check and apply
actions call `ShorebirdUpdater` with `UpdateTrack.staging` explicitly:

- **Check staging track** — reports whether a staged patch is waiting.
- **Apply staged patch** — downloads and installs it; relaunch to run it.
- **Return to stable updates** — selects `stable` for the next launch; it does
  not immediately remove the downloaded or running staging patch. Use it only
  after that exact patch is promoted to `stable`, then relaunch so the app can
  check the stable track and reconcile the installed patch.

Install the TestFlight build of the exact release under test, run the patch
workflow, then pull the patch through this section. The build number shown in
Settings must match the release version you patched. The section reports
"Not available in this build" on a plain `flutter run` — the updater
is only linked by `shorebird release`, so a debug build can never validate a
patch.

Promotion to `stable` happens only after this validation succeeds.

### A patch targets a release version, not a channel

TestFlight build `1.0.9+247` and App Store build `1.0.9+247` are the same
Shorebird release. There is no way to patch "just the TestFlight build". If
that version was promoted to the App Store, patching it reaches production
users too once the patch is promoted to `stable`, within about one app launch,
with no store review.

Treat every patch as a production deploy.

### Rollback is recovery, not validation

Shorebird supports patch rollback and on-device rollback from failed patches.
That reduces the worst-case blast radius, but it does not make patching casual:
users can still receive the bad patch before rollback, and rollback does not
replace review, staging validation, signing, or source-diff checks.

## Credentials

CI authenticates with `SHOREBIRD_TOKEN`, held in the `shorebird_credentials`
environment variable group in Codemagic and marked Secret. It is an API key
from the Shorebird console (**Account → API Keys**); `shorebird login:ci` no
longer exists.

The same group holds patch-signing key material:

- `SHOREBIRD_PATCH_PUBLIC_KEY` — public PEM passed to `shorebird release` and
  `shorebird patch`
- `SHOREBIRD_PATCH_PRIVATE_KEY` — secure private PEM passed to `shorebird patch`
- `SHOREBIRD_PROVENANCE_HMAC_KEY` — secure random key for dart-define
  fingerprints
- `SHOREBIRD_PROVENANCE_HMAC_KEY_ID` — non-secret key identifier

Store both patch-signing keys as single-line values with literal `\n` sequences
between PEM lines. CI decodes and validates that envelope before invoking
Shorebird. Release jobs materialize only the public key; patch jobs materialize
both keys.

### The signing key is bound to the release

Shorebird links the public key into the release binary and the installed app
verifies every patch signature against *that* key. Sign a patch with a rotated
private key and the app rejects it — on device, after download, with nothing in
the build log to explain it.

So provenance records `patch_public_key_sha256`, a plain SHA-256 of the
normalized public PEM, and the patch workflow aborts when the key it is about
to sign with is not the key the release was built with:

```
ERROR: patch signing key does not match the key this release was built with
```

The digest is deliberately not the keyed HMAC used for `config_fingerprints` —
the key is public, so a value anyone can recompute is worth more than
concealment. It covers the PEM with surrounding whitespace stripped, so
recompute it as:

```
printf '%s' "$(openssl pkey -pubin -in key.pem)" | shasum -a 256
```

The `$( )` is load-bearing: it drops the trailing newline `openssl` emits, and
`shasum` on the file directly returns a different digest.

When that error appears, restore the release's key pair rather than editing the
record; provenance is create-only.

Releases recorded before this field existed verify with a note on stderr rather
than an abort. Nothing can be checked for them, which is the reason to prefer
patching a release cut under the current scheme.

**Rotating the patch-signing pair strands every release built with the old
one**, exactly as moving the CLI pin does. Rotate immediately after a store
release, never while a shipped release is the only thing standing between
production and a hot fix, and retain the retired pair for as long as any
release signed with it can still be patched.

Native store jobs use the private-ledger-only `PROVENANCE_TOKEN` refreshed by
the GitHub driver in `store_release_credentials`; public publishing keeps its
separate existing credential. Held patch jobs retain their legacy
`github_credentials` token, which needs read/write access to the private
`divinevideo/divine-release-provenance` repository. Provenance writes are
create-only. Never delete or replace a record
for a release that may still be patched. The workflow accepts one HMAC key and
identifier at a time. When patching an older release after rotation, temporarily
replace both Codemagic values with that release's retained key pair, run only
the intended patch workflow, then restore the current pair. Do not run a store
release while the older pair is selected. Retain each pair securely until every
release fingerprinted with it is no longer patchable.

The legacy patch token is generated from an individual's account. Moving it to a
Divine service identity is tracked in #7200.

## Local setup

Installing the CLI:

```
EXPECTED_SHOREBIRD_REVISION=4a9958649e6c997fdfe07ac296de44894446beb8
git init "$HOME/.shorebird"
git -C "$HOME/.shorebird" remote add origin https://github.com/shorebirdtech/shorebird.git
git -C "$HOME/.shorebird" fetch --depth 1 origin "$EXPECTED_SHOREBIRD_REVISION"
git -C "$HOME/.shorebird" checkout --detach FETCH_HEAD
"$HOME/.shorebird/bin/shorebird" --version
```

CI deliberately does not use the upstream installer because it clones and
immediately runs the mutable `stable` branch. It installs the exact reviewed CLI
revision directly and checks both its git revision and friendly version output
on every cache hit.

To upgrade Shorebird, review a tagged CLI revision, update the 40-character CLI
SHA and expected version together, then run the CI configuration tests. Never
replace the revision pin with a branch or tag.

**Keep each supported release's patch pin.** New store releases can move to a
newer toolchain while older releases keep their recorded Flutter version,
Shorebird CLI version and revision. Removing a pair prevents patching its
releases. Never rewrite an existing provenance record to match a newer pin.

**Retiring an Xcode image strands iOS releases recorded under it.** Provenance
records the Xcode build ID an iOS release was archived with, and patch
verification rejects any other build. Once Codemagic stops offering that
Xcode version, the release can no longer be patched; cut a new store release
under a supported Xcode before relying on a patch.

Then `shorebird login`. You need access to the Divine organization; membership
is managed in the Shorebird console.

`shorebird doctor` from `mobile/` reports one known issue —
`ios/Podfile.lock` is not tracked in source control (`mobile/.gitignore`).
It is worth revisiting, since patches cannot change native code and a release
and its patches should resolve identical pods.

You cannot run `shorebird release android` or `shorebird patch android` on a
machine without a JDK and a complete Android SDK. Android release and patch
builds run on Codemagic, which provisions both. That is also the correct place
for them: a patch should be compiled in the same environment as the release it
targets.

### Known gotchas

**A release build is not idempotent after `shorebird release` succeeds.** If a
later upload or symbol step fails, the store build-number lookup can derive the
same version again, but Shorebird will refuse to create it twice. The preflight
stops that retry before the long build. Delete the failed Shorebird release or
bump the store build number before rerunning; do not bypass the preflight.

**App Store Connect rejects builds for an approved marketing version.** Once
Apple approves a version such as `1.0.20`, its pre-release train is closed and
a higher build number does not reopen it. Check the iOS submission claim in
the release identity ledger before retrying the build.

**`shorebird init` needs a JDK.** It calls `android/gradlew` directly for
flavor detection, so a machine set up only for iOS work will not have the JDK
that call needs; `mise install` provides one (pinned in `mobile/mise.toml`).
The wrapper itself is tracked as of #7201, so a fresh worktree no longer needs
a `flutter build` first — see
[ANDROID_LOCAL_SETUP.md](ANDROID_LOCAL_SETUP.md).

**The patch-source validator does not exist on older patch lines.** A release
whose baseline predates #7844 has no `mobile/scripts/shorebird_patch_source.rb`
in its tree, which is the design: the patch workflow copies the script from
`main` into `build/shorebird/` *before* checking out the patch branch, so the
rules that gate a patch always come from current trusted `main` rather than
from the release being patched. To dry-run the same checks locally, invoke
`main`'s copy against the patch worktree rather than looking for the script
inside it:

```bash
cd <patch-worktree>/mobile && ruby <main-checkout>/mobile/scripts/shorebird_patch_source.rb \
  --baseline <patch-baseline-commit> \
  --platform <platform> \
  --release-version <release-version> \
  --branch shorebird-patch/<platform>/<release-version>
```

It reads `refs/remotes/origin/main`, so fetch `main` first.

**`shorebird init` invents a `divineuitests` release flavor.** Its iOS detection
treats every shared Xcode scheme that is not `Runner` as a product flavor, and
picks up the `DivineUITests` test target. That scheme now intentionally has a
matching `Debug-DivineUITests` configuration solely to include screenshot asset
fixtures. It is not a shipping flavor. If a re-init ever writes a `flavors:`
block into `shorebird.yaml`, delete it.

**Android release builds warn about `libapp.so.sym`, and the suggested fix does
not apply.** Shorebird's Flutter fork still runs `gen_snapshot` with `--strip`
on Android; upstream stopped doing that in 3.44 (flutter/flutter#181275) and
leaves the stripping to AGP. AGP's `extractReleaseNativeSymbolTables` skips a
library it finds already stripped, so the AAB carried no
`BUNDLE-METADATA/com.android.tools.build.debugsymbols/<abi>/libapp.so.sym` and
the fork printed this on every `shorebird release android`:

```
libapp.so.sym or libapp.so.dbg not present when checking final appbundle for debug symbols.
Play Console will not receive Dart crash symbols for this build. To enable, remove
`packaging.jniLibs.keepDebugSymbols.add("**/libapp.so")` from android/app/build.gradle.kts.
```

The remediation it names is the *other* way to land here — a legacy
`keepDebugSymbols` exclusion — and this repo never had one. The release step
instead forwards `--extra-gen-snapshot-options=--no-strip` to `flutter build`,
so AGP strips `libapp.so` and writes the `.sym`. Verified on Shorebird 1.6.120
/ Flutter 3.47.2: the `libapp.so` inside the AAB is byte-identical with and
without the flag, so patching is unaffected. The AAB grows by the `.sym`,
roughly 45 MB per ABI, which Play keeps server-side and never ships to a
device. To confirm a release carries it:

```bash
apkanalyzer files list build/app/outputs/bundle/release/app-release.aab | grep libapp.so.sym
```

What the sidecar buys is narrow: Play Console can name the Dart function in a
**native** crash (a signal, not a Dart exception) whose stack passes through
`libapp.so`. Dart exceptions already reach Crashlytics with function, file and
line, because release builds use neither `--split-debug-info` nor
`--obfuscate`. Crashlytics does not see native crashes on Android at all —
`firebase_crashlytics` ships without `firebase-crashlytics-ndk` — so Play
Console is the only place they appear, which is why the sidecar is worth
emitting (#7990).

**Patch builds still print that warning, and that is expected.** `shorebird
patch android` does not carry the flag: its `libapp.so` comes out the same
bytes either way, and Play never symbolicates patched code.

## Reference

- [Shorebird docs](https://docs.shorebird.dev)
- [Codemagic integration](https://docs.shorebird.dev/code-push/ci/codemagic/)
- `codemagic.yaml` — release and patch workflows, setup steps in the header
