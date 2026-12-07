# Coding-Box Rules for `divine-mobile`

Follow these repository rules when editing `divinevideo/divine-mobile` from a coding-box run:

## Formatting, Analysis & Headers
- Run `dart format` on all touched Dart files (`mobile/lib`, `mobile/test`, `mobile/packages/...`).
- Run `flutter analyze --no-pub` with zero infos, warnings, or errors (`--fatal-infos --fatal-warnings` in `mobile/packages/divine_ui`).
- Every new Dart file (`.dart`) and shell script (`.sh`) must start with two `// ABOUTME:` (or `# ABOUTME:`) header lines describing what the file does.

## Testing & Coverage Gates
- **`mobile/packages/divine_ui` enforces 100% line coverage** (`package_coverage_floors.txt`) and `bloc_lint` in `Divine UI CI`. Every added or modified branch in `divine_ui` must have unit/widget tests covering 100% of executable lines.
- Run package tests with `--no-pub --test-randomize-ordering-seed random`.
- Run app tests under `mobile/` with `--no-pub --exclude-tags integration --dart-define=DIVINE_STRICT_CHANNELS=true --dart-define=DIVINE_STRICT_HIVE_BOXES=true --test-randomize-ordering-seed random`.
- Write a failing regression test before fixing a bug so the test fails on the parent commit and passes on the candidate commit.
- Never weaken a check to make it pass. For that purpose, do not edit or add a `flutter_test_config.dart`, `dart_test.yaml`, `analysis_options.yaml`, `pubspec.yaml` or `pubspec_overrides.yaml`, and do not edit the helpers `mobile/test/flutter_test_config.dart` loads or the guard scripts under `mobile/scripts/`. A baseline under `mobile/scripts/baseline/` may only shrink.

## Architecture & State Management
- Follow `docs/STATE_MANAGEMENT.md`: prefer BLoC (`flutter_bloc`) for new feature state and keep UI widgets decoupled from repositories/services.
- Do not introduce direct network calls in unit/widget tests; use mocks or fakes.
- If localization (`.arb`) files change, run `test/l10n` with the app-test flags above.

## Pull Requests
- Use Conventional Commit PR titles (`fix(divine_ui): ...`, `feat(apps): ...`, `chore(ci): ...`) and link the target issue (`Closes #<N>` or `Refs #<N>`).
