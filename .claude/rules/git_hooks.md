# Git Hooks

The repo has pre-commit and pre-push hooks that mirror CI checks locally. The checks live in `scripts/hooks/pre-commit` and `scripts/hooks/pre-push`, are installed by `scripts/install-hooks.sh`, and use `mise exec --` for the pinned Flutter version.

## Installation

```bash
cd mobile && mise run setup_hooks
```

What `.git/hooks` holds is a **thin shim**, not the checks. The hooks directory is shared by every worktree of a clone, so at run time the shim finds the worktree git invoked it from (`git rev-parse --show-toplevel`) and execs that worktree's tracked `scripts/hooks/<name>`. So:

- Each worktree runs the checks its own branch carries, and no worktree rewrites the hooks another is using.
- An edit to `scripts/hooks/*` takes effect on the next commit or push, with no re-install. Only a change to the shim itself in `scripts/install-hooks.sh` needs `mise run setup_hooks` again; say so in that PR's description.
- A worktree whose branch has no `scripts/hooks/<name>` (a branch older than #9447) gets a warning and the commit or push goes ahead unchecked — it fails open rather than making old branches uncommittable. Bring the branch up to date with `origin/main`, by a rebase or a merge as `agent_workflow.md` §2 describes, to get the checks back.

Most recent change: the hooks became shims that run each worktree's tracked `scripts/hooks/` (#9447). Hooks installed before that are full generated copies that never update, so re-run `mise run setup_hooks` once.

Before that: the pre-push untested-services check now invokes its Dart detector through the pinned SDK. Re-run `mise run setup_hooks` to pick up the change; a stale hook can fail with `dart: command not found` when a service or test file changes.

Earlier: the pre-push merge-conflict check moved into `scripts/check_branch_mergeable.sh`, so future fixes to it apply without re-running `mise run setup_hooks`. Re-run it once to pick up the delegation; a stale hook keeps reporting a shallow clone as a merge conflict (see below).

Earlier still: the pre-push hook skips changed files under `mobile/test/goldens/`. Without re-running `mise run setup_hooks`, a golden change is unpushable on macOS — the stale hook runs the image goldens against Ubuntu-rendered references and fails every time.

When a developer reports CI failures on format, analyze, or codegen that they didn't catch locally, FIRST check whether hooks are installed (`ls .git/hooks/pre-commit .git/hooks/pre-push`) before analyzing the failure itself. If hooks are missing, that is likely the root cause — suggest `mise run setup_hooks`. Do not skip this check.

## What the hooks check

**Pre-commit** (staged `.dart` files only):
- `dart format --output=none --set-exit-if-changed`
- build_runner codegen verification (if codegen inputs changed)

**Pre-push**:
- Merge conflict check against `origin/main` for each pushed branch tip (`scripts/check_branch_mergeable.sh`): known remote SHA baselines allow pushes outside conflicted paths with a warning; pushes touching a conflicted file, new branches, and unavailable baselines still block on genuine conflicts. Deletions and tags are skipped.
- `flutter analyze lib test integration_test`
- build_runner codegen verification
- Runs tests for changed files; a package's tests run from that package's directory, as its CI workflow runs them

## The merge-conflict check cannot always answer

`git merge-tree --write-tree` reports three outcomes, not two: exit 0 clean,
exit 1 conflicts, and exit 128 a fatal error. The hook used to treat every
non-zero exit as conflicts, which mislabels the third case.

The third case is mostly **shallow clones**. With `origin/main` and the branch
grafted at different boundaries there is no common ancestor, so merge-tree
exits 128 with `refusing to merge unrelated histories`. That is not a conflict,
and the advice for one — merge or rebase — cannot fix it. Deepen instead:

```bash
git fetch --deepen=500 origin main
```

`git fetch --unshallow` also works but downloads the entire history, and on a
repo this size it can run for many minutes and die on a connection reset.
Watch its exit code rather than its output: piping it (`git fetch --unshallow |
tail`) reports the *pipe's* status, so a failed fetch looks like success.

An unanswerable check now warns and continues rather than blocking, since it is
not evidence of a conflict and GitHub reports mergeability on the pull request.
The surrounding hook already takes that stance for a failed `git fetch`.
Genuine conflicts block unless a known remote SHA baseline shows the push
changes no conflicted paths. Paths are compared exactly, including both sides
of a rename; changing an unrelated section of a conflicted file still blocks.
The hook reads every ref update from Git's stdin and checks its local SHA,
so it also handles multi-branch pushes and branches other than HEAD. A manual
invocation without stdin retains the strict HEAD check.

The warning permits an authorized reviewer to push a narrowly scoped review
fix onto an existing conflicted branch under `agent_workflow.md`. Conflicts
still need resolution before merging or final handoff. The hook does not
establish reviewer authority; the existing takeover gates still apply.
