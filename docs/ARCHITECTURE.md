# App Architecture: Layers & Dependency Direction

Status: Current
Validated against: current mobile architecture direction on 2026-07-20.

This is the map a contributor needs to place new code correctly: the app's
layers, the one direction dependencies may point, and how CI enforces it.

**Source of truth:** the full contract — per-layer responsibilities, the
dependency graph, dependency injection, barrel files, and package-extraction
guidance, with worked good/bad examples — lives in
[`.claude/rules/architecture.md`](../.claude/rules/architecture.md). This page
summarizes and links it; it never restates the code examples, so the two cannot
drift. For Nostr SDK internals (the innards of the `Client` layer) see
[docs/NOSTR_SDK_ARCHITECTURE.md](NOSTR_SDK_ARCHITECTURE.md).

## The layered flow

New feature work flows `UI → BLoC/Cubit → Repository → Client`. A layer may only
depend on the layer directly beneath it; data flows back up. Nothing above the
repository decides *where* data comes from.

```mermaid
graph TD
    UI["UI / Presentation<br/>screens · widgets · views"]
    BLOC["BLoC / Cubit<br/>feature state · UI side effects"]
    REPO["Repository<br/>composition · fallback · domain rules"]
    CLIENT["Client / Data<br/>API · relay · local DB · device"]

    UI -->|"dispatches events, reads state"| BLOC
    BLOC -->|"calls"| REPO
    REPO -->|"calls"| CLIENT

    CLIENT -.->|"data flows back up"| REPO
    REPO -.-> BLOC
    BLOC -.-> UI
```

Solid arrows are the allowed dependency direction; dashed arrows are the data
returning upward.

## What each layer owns

| Layer | Owns | Must **not** |
|-------|------|--------------|
| **UI** (`screens`, `widgets`, `view(s)`) | Building widgets; reading state; dispatching events | Filtering, sorting, conditional fetching, retry/fallback; importing `services/` directly (go through a BLoC/Cubit) |
| **BLoC / Cubit** | Feature UI state; loading/success/failure status; UI side effects | Depending on another BLoC; depending on Flutter UI types; holding mutable instance fields; storing error strings/exceptions in state (use status enums + `addError`) |
| **Repository** | Composing one or more clients; applying domain rules; **owning fallback and source-selection** between sources | Importing Flutter; depending on another repository |
| **Client** | Retrieving raw data from one external source (REST API, relay, local DB, device) | Feature/domain logic; choosing between sources |

## The rule people miss: the repository owns fallback

When data can come from more than one source — try the API, fall back to a relay
or local cache — **the repository decides the strategy.** BLoCs and UI never
implement source-selection or fallback logic; a widget doing more than reading
state and dispatching events is a layering violation. See
[`.claude/rules/architecture.md`](../.claude/rules/architecture.md) for the
worked good/bad examples.

State management specifics (BLoC-first for new UI; Riverpod is legacy migration
glue) live in [docs/STATE_MANAGEMENT.md](STATE_MANAGEMENT.md) and the migration
policy in [docs/BLOC_UI_MIGRATION_PRD.md](BLOC_UI_MIGRATION_PRD.md).

## How CI enforces it

Four scripts under `mobile/scripts/` guard these boundaries. They are **not the
same kind of check**, and all four run **only in CI** — in the `Guards` job of
[`.github/workflows/mobile_ci.yaml`](../.github/workflows/mobile_ci.yaml) — so a
local `--no-verify` or a machine without the git hooks installed is caught only
on the PR.

| Script | Guards | Kind |
|--------|--------|------|
| [`check_ui_service_boundary.sh`](../mobile/scripts/check_ui_service_boundary.sh) | A UI-layer file (`mobile/lib/**/{screens,widgets,view,views}/**`) importing the service layer directly, bypassing BLoC/Cubit | **Shrink-only baseline ratchet** vs `origin/main` — the allowed set is frozen in [`mobile/scripts/baseline/ui_service_imports.txt`](../mobile/scripts/baseline/ui_service_imports.txt) and may only shrink; regenerate after fixing a file with `UPDATE_BASELINE=1 bash mobile/scripts/check_ui_service_boundary.sh` |
| [`check_repository_dependencies.sh`](../mobile/scripts/check_repository_dependencies.sh) | A repository depending on another repository: a `*_repository` package on another, or a `*Repository` class in `mobile/lib/` that names or builds another one | **Shrink-only baseline ratchet** vs `origin/main`, frozen in [`mobile/scripts/baseline/repository_dependencies.txt`](../mobile/scripts/baseline/repository_dependencies.txt); see [below](#when-a-repository-needs-another-one-issue-12167) |
| [`check_riverpod_boundary.sh`](../mobile/scripts/check_riverpod_boundary.sh) | A new `@riverpod`/`@Riverpod(` annotation or `StateProvider(` in `mobile/lib/` outside the allowed provider directories | Hardcoded directory-exclude guard — **no baseline file** |
| [`check_changenotifier_boundary.sh`](../mobile/scripts/check_changenotifier_boundary.sh) | A new `ChangeNotifier` subclass (`extends`/`with`) in `mobile/lib/` outside the sanctioned allowlist | Hardcoded allowlist guard — **no baseline file**; adding a sanctioned class requires editing both the script's allowlist and the "Sanctioned Riverpod (STAYS)" table in [docs/BLOC_UI_MIGRATION_PRD.md](BLOC_UI_MIGRATION_PRD.md) |

The riverpod and changenotifier guards scan `mobile/lib/` only (packages are out
of scope); the ui-service guard is further narrowed to the presentation
subtrees, and the repository guard also reads `mobile/packages/`. The full ratchet policy is in
[docs/BLOC_UI_MIGRATION_PRD.md](BLOC_UI_MIGRATION_PRD.md).

### When a repository needs another one (issue #12167)

A repository does not hold another repository. It declares what it needs, and
the provider passes that in:

- **One call:** a function type, such as `CuratedListVideosReader` or
  `NotificationProfilesReader`. The provider passes the other repository's
  method, for example `fetchProfiles: profileRepository.fetchBatchProfiles`.
- **Several members:** a small interface outside the other repository, such as
  `ProfilePlaybackHistory`, which `ProfileVisitsRepository` implements.
- **An interface that several packages need:** a package of its own.
  `account_state` holds the `AccountState` interface that `badge_repository`
  and `dm_repository` use and `account_state_repository` implements.

In `mobile/lib/`, importing a repository library for a value type or a constant
is allowed. The guard checks classes named `*Repository` or `*RepositoryImpl`.
List what it finds with
`cd mobile && dart scripts/lib/repository_dependency_detector.dart . --detail`.

Three dependencies are left in the baseline:

| Entry | What removes it |
|-------|-----------------|
| `curation_repository:likes_repository` | #12465, which deletes the `curation_repository` package |
| `lib/repositories/remix_consent_repository.dart:ProfileReader` | Passing in `readRawProfileFromRelays` as a function |
| `lib/repositories/subtitle_repository.dart:VideosRepository` | Passing in `fetchLatestVideoRevision` as a function |

### Which packages may depend on Flutter (issue #3338)

A package under `mobile/packages/` may declare a runtime Flutter SDK
dependency when it is one of:

- a **native plugin** — it ships a `flutter: plugin:` block and talks over a
  `MethodChannel` (`background_uploader`, `caption_generator`,
  `divine_device_attestation`, `divine_quick_actions`,
  `image_metadata_stripper`, `publishing_suggestions`), or wraps one
  (`keycast_flutter`, `nostr_key_manager`, `media_cache`,
  `permissions_service`, `sound_service`);
- a **presentation-layer package** — it exports widgets (`divine_ui`,
  `infinite_video_feed`, `tv_static_effect`, plus `divine_camera` and
  `divine_video_player`, which are both plugin and widget);
- a consumer of a **Flutter-only API with no pure-Dart substitute** —
  `unified_logger` (`kDebugMode`/`kIsWeb`/`debugPrint`), `blurhash_service`
  (`dart:ui` — `ui.Image`, `ui.Color`), `iap_repository`
  (`defaultTargetPlatform`), `analytics` (`NavigatorObserver`,
  `WidgetsBinding`), `nostr_sdk` (Android NIP-55 external signer).

Every other package should be pure Dart, with nothing in its runtime
dependency graph reaching Flutter. Many are not yet: a package reaches Flutter
without declaring it when it depends on a Flutter plugin such as
`shared_preferences`, or on a workspace package that needs Flutter, as
`models` does through `nostr_sdk`. The guard measures dependencies at the
package level. A library whose imports use Flutter APIs needs the Flutter
engine, while self-contained libraries in the same package can still load in
the Dart VM. Four dependencies account for most of it, and #3338
tracks taking Flutter out of each: `nostr_sdk`, which many repositories reach
through `models` (#7752); `shared_preferences`, held directly by many
repositories and clients; `unified_logger`; and `path_provider` in
`cache_sync` and `db_client`. `divine_text_looks` reaches Flutter through
`pro_image_editor` and stays, as presentation code for the video editor.

**CI enforces it.** `mobile/scripts/check_package_flutter_boundary.sh` reads
the resolved graph in `mobile/.dart_tool/package_graph.json` and freezes how
each package reaches Flutter in
`mobile/scripts/baseline/package_flutter_reach.txt`, one `package:kind` line
per package:

| Kind | The package |
|------|-------------|
| `sdk` | declares `flutter`, `flutter_web_plugins`, or `sky_engine` itself |
| `plugin` | depends on a package from outside the workspace that pulls Flutter in, usually a Flutter plugin |
| `via` | reaches Flutter only through other workspace packages |

An entry may only disappear or weaken, in the order `sdk` > `plugin` > `via`.
The guard identifies packages by directory. It fails when a package in an
existing directory starts reaching Flutter or moves to a stronger kind. A new
package directory fails as `plugin`, or as `sdk` without a
`flutter: plugin:` block of its own. A new
package may join as `via`, so new repositories are not blocked while
`nostr_sdk` is in the way, and a newly created first-party native plugin may
join as `sdk`.

The guard has three known limits:

- The key records only a package's strongest kind, so a listed package can
  add dependencies of that kind or a weaker one without the guard noticing:
  an `sdk` package anything, a `plugin` package another plugin or a
  Flutter-bound workspace package, and a `via` package another Flutter-bound
  workspace package.
- It fails closed when the graph is missing or no longer matches the
  pubspecs, but it does not compare the graph with `pubspec.lock`, so run
  `flutter pub get` after pulling.
- Nothing re-checks an entry's reason, and regenerating drops the reason of an
  entry whose kind changed, so
  `cd mobile && dart scripts/lib/package_flutter_reach_detector.dart . --detail`
  is the live list of what pulls each package in.

The baseline file, not this page, is the machine-checked list. Regenerate
after a package stops reaching Flutter or weakens its kind, or to add a new
package the rules above allow, then give any entry whose kind changed a new
reason:

```bash
UPDATE_BASELINE=1 bash mobile/scripts/check_package_flutter_boundary.sh
```

`dev_dependencies:` are **not** counted: the guard freezes what a package's
`lib/` pulls into the packages that depend on it. A package whose tests import
`flutter_test` still needs `flutter test` to run them.

`dm_repository` used to be in the API group and no longer is: it needed only
`compute` and `kReleaseMode`, both now pure-Dart shims in its own `lib/src/`
(`compute.dart` ports Flutter's implementation, conditional import and all;
`build_mode.dart` reuses Flutter's exact `kReleaseMode` definition so the
`_classifyDiagnostics` const still folds away under AOT product mode). That is
the worked example for the rest of the group. The logging value types now live
in the pure-Dart `logging_types` leaf, so `unified_logger` no longer depends on
the `models`/`nostr_sdk` cone. Making the logger itself pure Dart is the next
candidate — it needs an injected console sink, since `debugPrint`'s throttling
has no drop-in replacement. The others are genuinely bound: `dart:ui`,
`defaultTargetPlatform`, and `NavigatorObserver` have no pure-Dart substitute
at all. None of these decouples anything at runtime while `nostr_sdk` is still
in the way, which is the second point below.

Two things are worth knowing before doing more of this work:

- **Removing a `flutter: sdk: flutter` entry changes nothing at build time,
  but it is not cosmetic — it turns the boundary into a gate.** Nothing about
  the build moves: `pubspec.lock` is bit-identical across the removal, and no
  native plugin is deregistered (`flutter` has no `plugin:` key, so it is
  never a plugin). What changes is what the package is *allowed to import*.
  Every package under `mobile/packages/` includes `very_good_analysis`, which
  enables `depend_on_referenced_packages`; with the entry gone, a
  `package:flutter/...` import anywhere in that package's `lib/` becomes an
  analyze failure, and each package's own CI workflow runs `flutter analyze`.
  So re-opening the boundary costs a pubspec edit that shows up in review,
  rather than an import nobody notices. (A package with no workflow of its
  own would get the local guard but no CI gate; as of #3347 every package
  under `mobile/packages/` carries one.)
- **Libraries that import Flutter through `nostr_sdk` need the Flutter engine.**
  `nostr_sdk` declares the Flutter SDK, four Flutter plugins
  (`android_content_provider`, `device_info_plus`, `path_provider`,
  `sqflite`) and the Flutter-only `flutter_socks_proxy`, and many packages
  reach it — `models` included, via `models -> nostr_sdk`. So a package with
  no `flutter:` line is not necessarily pure Dart; the guard's `plugin` and
  `via` kinds are what show it. Splitting out the Android NIP-55 signer
  (4 files, 806 lines) is not enough on its own: 8 of its `lib/` files import
  Flutter or `flutter_socks_proxy`, 7 of them outside the signer. #7752
  tracks making it pure Dart.

## Go deeper

- [`.claude/rules/architecture.md`](../.claude/rules/architecture.md) — the full contract (per-layer responsibilities, dependency graph, DI, barrel files, when to extract a package). **Source of truth.**
- [docs/BLOC_UI_MIGRATION_PRD.md](BLOC_UI_MIGRATION_PRD.md) — Riverpod→BLoC migration policy and the CI ratchet reference.
- [docs/STATE_MANAGEMENT.md](STATE_MANAGEMENT.md) — current state-management direction.
- [docs/NOSTR_SDK_ARCHITECTURE.md](NOSTR_SDK_ARCHITECTURE.md) — Nostr SDK internals (the `Client` layer's innards).
