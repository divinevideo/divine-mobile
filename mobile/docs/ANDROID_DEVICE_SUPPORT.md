# Android device support

Status: Current

Divine ships **one Google Play AAB that must reach every device the previous
release reached**. This doc records the device-support policy and the Play
upload guardrail, so the two ways we have lost device support — a config change
and a wrong upload — do not recur.

## Policy

| Lever | Value | Why |
|---|---|---|
| `minSdk` | **28 (Android 9.0)** | The lowest `c2pa_flutter` (ProofMode/C2PA) allows; its own `minSdk` is 28. It is **not** a Google requirement, and Google does not ask us to raise it. Our own telemetry (Nov 2026) puts only ~0.5% of active users on Android 9 and under 2% on Android 9–10, but we keep the floor as low as the C2PA dependency allows. |
| ABIs | **`armeabi-v7a` (32-bit) + `arm64-v8a` (64-bit) + `x86_64`** | 64-bit is a Google requirement; 32-bit is ours, to keep low-end/budget devices. `flutter build appbundle` ships all three by default — we do not restrict them. |
| `targetSdk` / `compileSdk` | **36 (Android 16)** via Flutter's default | Google requires app updates to target a recent API (API 36 since 31 Aug 2026). Raising `targetSdk` is a behavioral/compliance change and **drops no devices**. We track `flutter.targetSdkVersion`; do not pin a lower value. |
| Delivery | AAB, Play splits per device | Each device downloads only its ABI/density slice. |

The two axes are independent: **supporting new Android (raise `targetSdk`) never
drops old devices; keeping old devices (keep `minSdk` + all ABIs) never blocks
new ones.** There is no trade-off to make here.

## What narrows device support (and the guard that blocks it)

Two static checks freeze the three config-level regressions:

- `mobile/scripts/check_android_device_support.sh` (Mobile CI `Guards` job)
  reads `android/app/build.gradle.kts`:
  1. `minSdk` rising above 28.
  2. Any `abiFilters` setting. Flutter's Gradle plugin already sets all three
     ABIs, so the app's Gradle file has no reason to touch them.
- `test_android_shorebird_builds_target_every_abi` in
  `.github/scripts/tests/test_codemagic_shorebird_config.py` (Mobile CI
  `CI Configuration Tests` job) reads `codemagic.yaml`:
  3. `--target-platform` on a `shorebird release android` or
     `shorebird patch android` command, which drops Flutter's engine and app
     code from the omitted ABIs (see below).

The third lives in the Python suite because that job runs on every pull
request, while the `Guards` job skips a change that touches only
`codemagic.yaml`.

For every scheduled Android build, the train waits for a CI-passing source
revision whose publisher calls `verify_flutter_libraries`. Codemagic runs
the publisher from that revision, which can lag behind the coordinator.

Before recording a Play-bound AAB or uploading it, `publish_play_bundle.py`
checks for `libflutter.so` and `libapp.so` under each `base/lib/<abi>/`.
It checks ELF header length, architecture, word size, byte order and shared
object type. This does not test loadability on a phone. Promotion of a build
already on Play does not download or recheck its contents. A build
previously rejected by the library check remains ineligible for promotion,
even after acknowledgement or if it appears on the internal track.
Before accepting or rejecting a build, the publisher binds its number to
one identity in `artifacts/android-identities/<number>.json`. Concurrent
publishers must match the same source, version, build ID, filename and
bundle digest. Existing artifacts, upload receipts and APK manifests must
agree on their shared identity fields, even after a partial ledger restore.
The train rechecks all six identity fields before a retry can download,
reject or submit the bundle. A conflict stops the retry without marking the
number invalid. Legacy builds without an identity record still use the
retained artifact and retry evidence.

An APK manifest alone cannot establish whether the original build skipped
Play. Replaying with `SKIP_PLAY_UPLOAD=true` cannot grant retry eligibility.
Restore the original evidence before replaying. For a build with an
identity record, both the planner and a queued retry require its original
skip decision before offering a skipped bundle to Play. The queued action
retains that requirement. After download, the train rereads the evidence
before rejecting the build or recording an upload attempt. A deferred retry
requires its matching deferral receipt. A skipped retry requires its APK
manifest and no upload receipt. If a rejected identity still has a deferred
receipt, the train restores the rejection hold and excludes that number
before selecting another retry.

If only a receipt survives, the publisher restores its original release notes
and timestamp so the six-hour wait does not restart.

Only the publisher that creates both the identity and artifact records
submits to Play. The publisher obtains authorization before creating either
record, so the original job can retry after a token failure. A second
invocation reuses the uploaded or deferred receipt. The release train
reconciles deferred uploads against Play and owns their retries.

If an identity, artifact or APK manifest survives without a receipt for a
Play-bound build, check the original job and Play tracks before replaying it.
An upload may still be in flight. A restored APK manifest must be backed by
a record with the original AAB digest before a replay can record a rejection.

An initial Play-bound rejection saves the identity and failure record.
The publisher stores the library failure in the identity. If the failure
record is missing, the train reads the rejected identity before dispatch
and restores the failure record in a live tick. If that write fails, the
recording hold pauses Android builds until a later tick can complete it.
The final promotion check also reads the identity to exclude the rejected
build.

When `SKIP_PLAY_UPLOAD=true`, the publisher still records the separately
built ARM APKs and their matching release identity. It records any AAB
rejection before checking the APKs, even if an APK is missing. If both
APKs pass their checks, the artifact record for a rejected AAB contains
`play_bundle_error` and no Play retry flag. The APKs remain eligible for
direct distribution. If the separate AAB identity cannot be read, the
train pauses Play retries that depend on it. APK distribution still
requires the original build and the matching APK manifest and artifact
record. Retention checks that both expected files are nonempty regular
files. Distribution checks their recorded hashes.
Neither step tests the APKs on a device.

On retry the train verifies the retained digest and repeats the library check
before refreshing upload authorization. A rejected build stays excluded
from retries while the resolved build numbers are preserved. The release train's Android
hold blocks its uploads, promotions and ordinary builds. Scheduled direct
builds can continue at the `production` level. A separate manual Android
Store Release can still start a fresh build and checks its own bundle
before uploading.

The train saves the resolved build number and writes a separate failed
upload record at `uploads/android/<number>.invalid.json`. This preserves
the original deferred record. The current runner restores the upload hold
after a direct build dispatch timeout. It reads
these rejections before choosing a deferred upload, so restoring older
coordinator state cannot requeue a rejection recorded in the ledger.
If the coordinator's retry rejection write is interrupted,
`android-recording:<number>` temporarily
blocks new direct builds too. Distribution of previously verified APKs
continues under its own checks. Let the current runner retry the write
before rolling back. A local read error during library validation leaves
the upload available for retry.

If `invalid_android_uploads` in coordinator state lists a rejection with
no ledger record, active Android ticks retry the missing write even after
acknowledgement. A failed backfill reports
an error without reopening the acknowledged hold. Until that write succeeds,
preserve the coordinator state as the only record of the rejection.
If newer production superseded the rejection without acknowledgement,
a failed write still blocks Android planning for that tick. It does not
reopen the retired hold.

### Inspecting and acknowledging a rejected bundle

If a direct build dispatch timed out, wait for the train to discover the
job or resolve the dispatch hold first. Once the upload hold is visible,
inspect the failed library and dispatch the Store release train with
`acknowledge` set to `android-upload:<build number>`, `dry_run` off and
Android at `build` or `production`. With Android at `dry-run`, even a live
Apple release leaves Android acknowledgements and recovered jobs unsaved.
A live Apple tick still records Play track observations. Leaving internal
restarts an unfinished six-hour test period on return. A build that already
completed testing can be promoted on its first tick back if it meets the
other release checks. A global dry run saves nothing.
Acknowledgement clears the hold so another eligible build can proceed. It
does not make the rejected bundle eligible again. Preserve the signed
artifact and build number for diagnosis.

### Before rolling back the coordinator

**Keep Android production promotion disabled on the previous runner**
while a rejected build can qualify on the internal track. It ignores
rejection records when selecting promotions. Before rollback, set Android
to `off`. Only restore `production` after removing or superseding all
rejected internal builds and verifying the track, or after returning to
a coordinator that enforces the exclusions. This also applies to initial
publisher failures and direct builds with a `play_bundle_error`.

Keep the current coordinator active until any timed-out direct dispatch
is reconciled and the upload hold has been reviewed and acknowledged.
The previous runner skips failure records for resolved numbers. If it
clears a dispatch hold, it can start a fresh build without restoring the
upload hold. It still skips the rejected upload. Verify that no dispatch
or upload hold remains before switching runners.

The previous runner treats the highest resolved number as a successful
upload. If a rejected bundle has a higher number than a valid direct build
waiting for Play, the previous runner will skip that lower build. Let the
current train at the `production` level finish eligible lower uploads first.
If you already rolled back, restore the current runner to resume selection.
Keep the rejected number resolved throughout.

If you restored coordinator state from before the rejection, keep the
previous runner disabled. Run the current train with Android at `build`
and dry run off so it can read the rejection records and save the repaired
state. For each `.invalid.json` record, verify that its number is in
`resolved_android_uploads` and
absent from `deferred_android` before enabling the previous runner or
acknowledging an upload hold. Check that the rejection record exists and
the train reported no ledger errors. The previous runner reads the hold
but cannot rebuild the exclusion from the ledger. Acknowledging it too
early can send the rejected bundle back to Play without a library check.

A direct artifact with `play_bundle_error` but no matching `.invalid.json`
is incomplete. The publisher saves the rejection first. Stop rollback and
restore missing ledger records from verified evidence before resuming.
The scanner cannot infer missing rejection files from APK manifests.
With incomplete records, eight rejected builds can hide an older retry.

### Diagnosing a release that stopped

Check which step failed. During APK selection, the train needs the original
artifact record to verify eligibility. An unreadable record can block an
older candidate and prevent a lag alert for the unreadable build. The
train reports the missing evidence instead. An error reconciling production
version claims can also stop the tick before distribution planning.

Once the train has verified the APK evidence, an error reading the retained
artifact again to prepare or execute a Play retry leaves independent APK
distribution eligible. The retry checks the digest and libraries in memory
and sends those same bytes to Play. A local read failure leaves the retry
pending. HTTP 401, 403 and server errors also leave the upload retryable.
Check artifact access if authorization errors persist. HTTP 404 or 410
and a digest mismatch prevent upload. For a deferred Play upload, resolve
the operation hold after investigating the original artifact. For direct
builds with `play_upload_skipped`, the train leaves the queue open and
can retry the same artifact without an acknowledgement.

## Play upload runbook

The repo builds **two different Android artifacts**, and mixing them up is how
the Nov 2026 1.0.29 release lost ~16,000 devices:

- **Per-ABI split APKs** (`flutter build apk --split-per-abi`, e.g.
  `app-arm64-v8a-release.apk`) → for **Zapstore / direct download only**.
- **The Shorebird AAB** (`app-release.aab`, from `shorebird release android`
  in the "Build Android AAB (Shorebird release)" Codemagic step) → for
  **Google Play**.

Uploading a split APK to Play gives Play a 64-bit-only artifact, which drops
every 32-bit device. Play warns about that one (below).

An AAB built with `--target-platform android-arm64` is worse, because Play does
not warn. Flutter's Gradle plugin keeps `abiFilters` at all three ABIs whatever
`--target-platform` says; the flag only leaves out `libflutter.so` and
`libapp.so`. Third-party native libraries, such as C2PA's, still fill
`base/lib/armeabi-v7a/`, so Play keeps serving 32-bit devices a build that
crashes on launch.

### Check an AAB's ABIs

From the repository root, run the same header check as the publisher.
It exits successfully without output when all six headers pass.

```sh
PYTHONPATH=mobile/scripts python3 -c 'from release_train.providers import verify_flutter_libraries; verify_flutter_libraries("app-release.aab")'
```

To inspect the filenames separately, list the entries with this command.

```sh
unzip -l app-release.aab | grep -E 'base/lib/[^/]+/lib(flutter|app)\.so'
```

Expect `libflutter.so` and `libapp.so` under each of `armeabi-v7a/`,
`arm64-v8a/` and `x86_64/`. A missing pair is the regression; a directory that
holds only other libraries does not count.

### Test the delivered APKs

The AAB's `base/lib/` directory is an input to Play's per-device splits.
On a phone the libraries normally live in a separate ABI APK. Installing
only `base.apk` can fail at install time or leave Flutter unable to launch.
To test delivery, install from the internal track or use `bundletool install-apks`
with the full APK set. For direct installs, use the standalone APK for the
device's ABI.

### When Play warns

When Play Console shows **"This release no longer supports N devices"**:

1. **Do not click through.** Proceeding drops those devices and cuts off updates
   for existing installs on them.
2. Open the warning's **"Check changes to your supported devices"** link and read
   the per-device **reason** (ABI / API level / required feature / OpenGL).
3. If the reason is ABI, run the [ABI check](#check-an-aabs-abis) on the
   draft's artifact.
4. Replace the draft's artifact with the **Shorebird AAB** Codemagic already
   sent to the internal track: promote that internal-testing release, or attach
   its bundle with **Add from library** in the release editor. Do not upload the
   file again; Play has already used its `versionCode`. The companion error
   **"You cannot remove all production APKs and App Bundles"** just means the
   draft is empty — it clears once the correct AAB is attached. Confirm
   `versionCode` is higher than the live release.
5. The device-support warning should then disappear. If it persists, run the
   ABI check on the attached AAB before shipping.
