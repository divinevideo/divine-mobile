# Starter tutorial feed implementation plan

**Goal:** Mix one unwatched tutorial after every five classics during new-account warmup.

**Architecture:** A package page mixer composes filtered tutorials with a Home Classics page. Home owns account enrollment and source configuration, and injects the same mixer into adaptive and archive reads.

**Tech stack:** Dart, Flutter, VideosRepository, ClassicFeedSession, VideoFeedBloc.

**Spec:** docs/superpowers/specs/2026-12-08-onboarding-tutorial-feed-design.md

## Constraints and review focus

Retain source pagination and adaptive eligibility, filter tutorials with current policy and warmup history, recheck enrollment after awaits, and fall back to classics when tutorial reads fail. No new preferences or dependencies. Synthetic identifiers in tests.

## Task 1: Mix and wire tutorial pages

- [ ] Add failing behavior tests for five-classic spacing, short/empty pages, deduplication, disabled enrollment, late completion, and read failures.
- [ ] Implement TutorialFeedMixer.decorate(HomeFeedResult) in videos_repository and export it.
- [ ] Add Home-only source configuration and inject the decorator into both adaptive and archive Classics reads.
- [ ] Add integration coverage for watched history and Home paging; run affected tests, package coverage, flutter analyze, relevant guards, and golden verification.
- [ ] Review the final diff independently, commit, rebase onto origin/main, push, open a main-targeting PR, request mapped reviewers once, and inspect completed checks.
