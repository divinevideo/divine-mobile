---
name: release-doctor
description: Use when a Divine app release is stuck, delayed or rejected on the App Store, TestFlight, Google Play, GitHub or Zapstore; when an issue labelled release-train-rejection is open; when someone asks why users have an old version; or when the Store release train is red.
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

`release_status.py` reads App Store Connect through its API and changes nothing. It needs `APP_STORE_CONNECT_ISSUER_ID` and `APP_STORE_CONNECT_KEY_ID`; the script header says where it finds the private key. Use the API, not the web app. Never print keys, sign-in details or contacts.

A green run does not mean releases are moving, and a red one does not say which platform is stuck. Read the lines for the platform.

## 2. Match what you see

| What you see | What it means | What to do |
|---|---|---|
| `stalled for N days` | Nothing new reached users, whatever the reason | Work through every line for that platform, not just the first |
| `waiting on Apple beta review`, `WAITING_FOR_REVIEW` | Apple has it | Nothing to fix. After six days, ask the release owner to contact Apple |
| `beta review rejected` | The next build from new source goes to review by itself | Check that the fix is in that build: `git merge-base --is-ancestor <fix> <build sha>` |
| `rejection N in a row` | New builds are going up without the fix | Get Apple's reason from the release owner before another build goes up |
| `REJECTED` App Store version | Apple is waiting for an answer | Prepare the answer with `mobile/docs/APPLE_REVIEW_RESPONSE.md`, then acknowledge the hold |
| `UNRESOLVED_ISSUES` with item `READY_FOR_REVIEW` | Someone fixed the listing but never sent it | The train sends its newest build: on the next run if that build is attached, otherwise 24 hours after the version or build last changed. If the tick reports a mismatch, the listing holds a later version or a newer build |
| review details `MISSING` | Reviewers cannot sign in | Fill in the TestFlight review details |
| `Queue held` | A store write had an unknown result | Check the store first, then acknowledge the exact hold |
| `consecutive scheduled builds failed` | Builds are broken | Fix the Codemagic failure on `main` |

The API cannot read Apple's rejection message or reply in its thread. Ask the release owner for the text, and put the answer in the review notes (`appStoreReviewDetails` for a version, `betaAppReviewDetails` for TestFlight).

## 3. Change only what the task authorizes

Diagnosing is always fine. Submitting to a store, acknowledging a hold, or editing review notes needs the user's request. An App Store approval releases to everyone automatically.

Fix the train when it could have recovered by itself, and add the state you found to `.github/scripts/tests/test_release_train_stalls.py`. A manual fix alone leaves the same trap for next time.

## 4. Check that it moved

Read the store state again, then read the next hourly tick. The train closes its own issue once the blocker is gone. If the issue stays open, something is still in the way.

Keep Apple's and Google's wording, screenshots and account details out of public issues and pull requests.
