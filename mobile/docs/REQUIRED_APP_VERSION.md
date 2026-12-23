# Required App Version

Status: Current

Use this to stop a version of the Android or iOS app that has a serious
problem. While the installed version is below the required one, the app shows
only a full-screen notice with **Update** and **Contact support**. Nothing in
the app is reachable until it is updated or the requirement is lifted.

For everything less than that, or for versions released before this feature, use
the [update prompt](#versions-released-before-this-feature): a dialog people
can close. If the problem is in Dart code, a
[Shorebird patch](SHOREBIRD_CODE_PUSH.md) may fix it without stopping anybody.

## Who decides

A maintainer who owns the release decides, and says so on the pull request
before it is merged. The value is set by a pull request to this repository, so
it is reviewed, tested, and visible in the history like any other change.
GitHub does not enforce the approval, so do not merge one of these without it.

## Where the value lives

[`mobile/web/required_app_version.json`](../web/required_app_version.json) is
part of the web app. `Mobile Web Production Deploy` publishes it to
<https://app.divine.video/required_app_version.json> after each merge to
`main` that touches `mobile/`.

```json
{
  "schema_version": 1,
  "android": null,
  "ios": null
}
```

`null` means no version is required on that platform. That is the normal state.
Each platform is set and lifted on its own.

## Soft or hard

Every requirement says how strict it is, in `enforcement`:

| Value | Who is blocked |
|---|---|
| `soft` | Only people whose own store offers a version that is new enough and installs on their device. Nobody is left without a way forward. |
| `hard` | Everybody on an older version, whether they can update or not. |

With `hard`, people without an update read that there is none for their device
yet, and that deleting the app would delete their drafts and clips. They cannot
reach those until an update appears or the requirement is lifted. The notice
offers the update by itself as soon as their store has it.

Start with `soft`. Change it to `hard` once every store has had the update for
a while and the old version must not run anywhere anymore. Use `hard` at once
only when running the old version is worse for people than having no app.

## Switch it on

### 1. Check that the stores already have the update

With `soft`, setting the value too early is harmless, but it does nothing. With
`hard`, it closes the app for everybody whose store is not ready. Check each
store, with `X.Y.Z` as the version you want to require:

**App Store and TestFlight.** `version` must be `X.Y.Z` or newer:

```bash
curl -s 'https://itunes.apple.com/lookup?id=6747959501' | jq '.results[0] | {version, minimumOsVersion}'
```

**Google Play.** In Play Console, open the production release. It must be live
at 100%. Note its **version code**: Play names updates by code only, so the
value needs it. During a staged rollout, only people the rollout reached are
blocked.

**GitHub download.** `version` must be `X.Y.Z` or newer, with both APKs listed:

```bash
gh release view --repo divinevideo/divine-mobile --json tagName,assets --jq '{version: .tagName, files: [.assets[].name]}'
```

**Zapstore.** Run it from `mobile/scripts`. `version` must be `X.Y.Z` or newer:

```bash
python3 -c 'from release_train.zapstore import observe; print(observe())'
```

### 2. Set the value

Open a pull request against `main` that changes only the platform you need:

```json
{
  "schema_version": 1,
  "android": {
    "minimum_version": "1.2.3",
    "enforcement": "soft",
    "google_play_version_code": 1234,
    "minimum_android_sdk": 28
  },
  "ios": {
    "minimum_version": "1.2.3",
    "enforcement": "soft"
  }
}
```

| Field | Value |
|---|---|
| `minimum_version` | The oldest version that may still run, as `X.Y.Z`. That version itself is not blocked. |
| `enforcement` | `soft` or `hard`, see above. |
| `google_play_version_code` | The version code of `minimum_version` in Play Console. |
| `minimum_android_sdk` | `minSdk` from `mobile/android/app/build.gradle.kts`. People on an older Android cannot install the update, so `soft` does not block them. |

Do not copy `google_play_version_code` from the APKs on GitHub or Zapstore:
theirs is higher, because there is one APK per processor type.

`test/startup/required_update_setup_test.dart` fails when the app could not
read the file. Run it from `mobile/` before you push:

```bash
flutter test test/startup/required_update_setup_test.dart
```

### 3. Check that it is live

After the merge, wait for `Mobile Web Production Deploy`, then compare:

```bash
curl -s https://app.divine.video/required_app_version.json
```

Then open an old version on a phone and check that the notice appears and that
**Update** leads to a version that starts.

## Lift it

Set the platform back to `null` in a second pull request and wait for the same
deployment. Apps that show the notice go back to normal on their own.

Do not delete the file. The web server answers a missing file with the web app
itself, which the app treats as a broken answer, not as "nothing required".

To raise a requirement, first check the stores again as above. A `soft`
requirement that no store can satisfy yet lifts the block instead of tightening
it.

## How fast it arrives

| Step | Usual time |
|---|---|
| Pull request checks and merge queue | 15 to 20 minutes |
| Deployment | 4 to 7 minutes |
| App in use picks up a new requirement | up to 16 minutes, or on its next start |
| App showing the notice picks up that it was lifted | up to 6 minutes, or on its next start |

If the change cannot wait for the checks, ask the platform team.

## What the app does

- It asks right after its first frame, whenever it comes back to the
  foreground, and while it is on screen. It never delays the start.
- It blocks only after it read the requirement. A `soft` one also needs the
  store this install came from to offer a version that satisfies it and
  installs on this device. An APK can only replace an app signed with the same
  key, so the app checks that too.
- It waits while someone records, edits, exports or uploads, types, has a
  dialog open, or is on a screen with unsaved work. It shows the notice as soon
  as that ends, at the latest on the next start.
- Drafts, clips and keys are not touched. Uploads that already run in the
  background go on behind the notice.
- When it cannot reach or read the value, nothing changes, and with `soft` the
  same goes for the store: people who were not blocked stay unblocked, and people who were stay
  blocked. A block that was not confirmed for 24 hours ends by itself, so an
  old answer cannot close the app for good.

## Versions released before this feature

They ignore the required version. What they do read is the `minimum_version`
marker in the body of the latest GitHub release. Below that version, they show a
dialog that important fixes are missing, with **Update** and **Not now**, at
most once a day when the app starts.

[`release-notes/update-prompt.json`](../../release-notes/update-prompt.json)
holds that version. The release train adds the marker to every Android release
that is at least that version, so it survives the next release:

```json
{
  "schema_version": 1,
  "minimum_version": "1.2.3"
}
```

- Merge it once the App Store and Google Play offer that version. Otherwise
  older apps ask for an update their store does not have yet.
- It counts from the next automatic release. For the current one, edit the
  release on GitHub and add `<!-- minimum_version: 1.2.3 -->` on its own line at
  the end. Change nothing else in the text: the release train compares it.
- A release promoted by hand takes its text from the notes file, so add the
  same line there.
- Set it back to `null` to stop asking. Remove the line from the current
  release as well.
- Versions before 1.0.20 cannot open the dialog, and the marker also hides the
  small update banner they show otherwise. They get no prompt while it is set.

## Limits

- Versions released before this feature do not know the value and ignore it.
- The web and desktop apps are not covered.
- `soft` never blocks installs that no store can update, such as an iOS app
  that came from neither the App Store nor TestFlight.
- The App Store check reads the U.S. listing. Other countries can get a new
  version a few hours later.
- Google Play decides itself when a phone learns about an update. Until then,
  `soft` does not block that phone, and `hard` tells it that there is no update
  yet. **Update** opens the Play listing, where it may already be.
- The app enforces this itself, so it is not a security boundary. A server that
  must not accept something from an old version has to refuse it.

## Try it locally

Debug and profile builds never read the live value. They read the document
named with `REQUIRED_APP_VERSION_URL`, and none without it. A local build
counts as an install its store can update, so you only need a required version
above the one in `mobile/pubspec.yaml` that the App Store and GitHub have
already passed.

1. Write a file like the one above to an empty folder and serve it from there:

   ```bash
   python3 -m http.server 8787 --bind 127.0.0.1
   ```

2. Run the app against it. Android needs `adb reverse tcp:8787 tcp:8787` first,
   so that `localhost` on the phone reaches your computer:

   ```bash
   flutter run --dart-define=REQUIRED_APP_VERSION_URL=http://localhost:8787/required_app_version.json
   ```

3. Change the file to lift or raise the requirement. Restart the app to see it
   at once, or wait for the next check.

An iPhone cannot reach `localhost` on your computer. Serve with
`--bind 0.0.0.0` on a trusted network and use `http://<your-mac>.local:8787`
in the URL.
