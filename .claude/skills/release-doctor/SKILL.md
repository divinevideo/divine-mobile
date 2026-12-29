---
name: release-doctor
description: Use when a Divine app release is stuck, delayed or rejected on the App Store, TestFlight, Google Play, GitHub or Zapstore; when submitting or adding builds to TestFlight groups fails with an App Store Connect validation error; when an issue labelled release-train-rejection is open; when someone asks why users have an old version; or when the Store release train is red.
---

# Release doctor

Find every reason a release channel is stuck, fix what the task authorizes, and check that the release moved. One blocker often hides the next: in December 2026 the Mac app sat behind four in a row, and each fix only revealed another.

## 1. See the state before changing anything

Run these together from the repository root:

```bash
gh issue list --label release-train-rejection --state open
gh run list --workflow release_train.yml --limit 5
gh run view <newest completed run id> --log | sed -n '/Release train tick/,/Lowering/p'
python3 mobile/scripts/release_status.py
```

`release_status.py` reads App Store Connect through its API and changes nothing, including external TestFlight group coverage (`MISSING: ...`) and `autoNotify: OFF`. It needs `APP_STORE_CONNECT_ISSUER_ID` and `APP_STORE_CONNECT_KEY_ID`; the script header says where it finds the private key. Use the API, not the web app or mobile app — UI dialogs hide the real error code. Never print keys, sign-in details or contacts.

When diagnosing cadence waits or partial group fan-out, also inspect `coordinator/state-v1.json` in `divinevideo/divine-release-provenance` to see the exact last public release and build operations.

A green run does not mean releases are moving, and a red one does not say which platform is stuck. Read the lines for the platform.

## 2. Match what you see

| What you see | What it means | What to do |
|---|---|---|
| `stalled for N days` | Nothing new reached users, whatever the reason | Work through every line for that platform, not just the first |
| `MISSING: ...` external groups, or App Store Connect `"Validation Error"` adding groups while `WAITING_FOR_BETA_REVIEW` | Adding the first external group submits the build for Beta App Review; the App Store Connect iOS app then tries to resubmit when adding more groups | Never pull the build out of review. Run `python3 mobile/scripts/repair_testflight_groups.py --platform ios` (dry-run), then use the previewed platform and `--build NUMBER --apply` when authorized, and verify with `release_status.py` |
| `autoNotify: OFF` on an external build | Apple approval will not notify testers automatically | `repair_testflight_groups.py --platform ios --build NUMBER --apply` enables `autoNotifyEnabled` and verifies it live |
| `waiting on Apple beta review`, `WAITING_FOR_REVIEW` | Apple has it — still check `MISSING:` external groups and `autoNotify` first | Once all external groups are attached and `autoNotify` is on, wait. After six days, ask the release owner to contact Apple |
| `beta review rejected` | The next build from new source goes to review by itself | Check that the fix is in that build: `git merge-base --is-ancestor <fix> <build sha>` |
| `rejection N in a row` | New builds are going up without the fix | Get Apple's reason from the release owner before another build goes up |
| `REJECTED` App Store version | Apple is waiting for an answer | Prepare the answer with `mobile/docs/APPLE_REVIEW_RESPONSE.md`, then acknowledge the hold |
| `UNRESOLVED_ISSUES` with item `READY_FOR_REVIEW` | Someone fixed the listing but never sent it | The train sends its newest build: on the next run if that build is attached, otherwise 24 hours after the version or build last changed. If the tick reports a mismatch, the listing holds a later version or a newer build |
| review details `MISSING` | Reviewers cannot sign in | Fill in the TestFlight review details |
| `Queue held` | A store write had an unknown result | Check the store first, then acknowledge the exact hold |
| `consecutive scheduled builds failed` | Builds are broken | Fix the Codemagic failure on `main` |

The API cannot read Apple's rejection message or reply in its thread. Ask the release owner for the text, and put the answer in the review notes (`appStoreReviewDetails` for a version, `betaAppReviewDetails` for TestFlight).

## 3. Change only what the task authorizes

Diagnosing is always fine. Submitting to a store, attaching external groups, acknowledging a hold, or editing review notes needs the user's request. An App Store approval releases to everyone automatically.

When the user asks you to fix a release or TestFlight block, fix it directly through the API rather than bouncing them back to the App Store Connect UI:

1. Preview with a read-only check or dry-run (`release_status.py`, `repair_testflight_groups.py`).
2. Match the platform and build number to the authorized preview. A repair needs at least one configured external group already attached. Apply only the narrow missing mutation (for example `repair_testflight_groups.py --platform ios --build NUMBER --apply`, which never creates a duplicate `/betaAppReviewSubmissions` call and refuses unsubmitted, rejected, expired, or internal targets).
3. Verify the resulting state directly from the store API — never treat an HTTP `200`/`204` response alone as proof.
4. Fix the train when it could have recovered by itself, and add the state you found to `.github/scripts/tests/test_release_train_stalls.py` or `.github/scripts/tests/test_release_train_cadence.py`. A manual fix alone leaves the same trap for next time.

## 4. Check that it moved

Read the store state again, then read the next hourly tick. The train closes its own issue once the blocker is gone. If the issue stays open, something is still in the way.

Keep Apple's and Google's wording, screenshots and account details out of public issues and pull requests.
