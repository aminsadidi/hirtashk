# COLLAB.md — two people, two Claude accounts, one repo

Read `AGENTS.md` and `docs/tasks.md` first. Every task is a GitHub issue labeled with a lane.

## Lanes (never touch the other lane's files)

| Lane | Owner | Area | Tasks |
|---|---|---|---|
| **lane:A** | Amir's Claude | Rules engine (`src/core/`, `src/data/`, `data/`, `test/core`, `test/golden`), chests logic, Myket/platform, server | 03–10, M3-d, M3-e, M3-f |
| **lane:B** | Friend's Claude | UI/scenes (`src/game/`, `scenes/`), bots (`src/ai/`), menus, saves, story UI, fonts/art | 11–15, M3-a, M3-b, M3-c |

Shared files (`docs/tasks.md`, `AGENTS.md`): change only your own task's checkbox, or via a small separate PR. If you need a change in the other lane's files, open an issue for them; don't edit.
Lane B needs the engine API from lane A (tasks 03/04). Until it is merged, build against a small fake in `src/game/` and swap later.

## Workflow

1. Pick the next open issue in your lane (dependencies are listed in each issue). **Claim it by commenting "claiming" before starting.** Never take an issue already claimed.
2. `git pull origin main`, then branch `task/<NN>-<short-name>` (e.g. `task/12-board-scene`).
3. One task = one branch = one PR. Keep PRs small. PR title `Task NN: ...`, body includes `Closes #<issue>`.
4. Tests must be green (gdUnit4 in CI). Tick the task in `docs/tasks.md` in the same PR.
5. Pull `main` again before opening the PR; resolve conflicts on your side.
6. Review: the other lane's Claude or Amir reviews; Amir merges. Squash merge.

## Merge order
Follow task numbers and the issue "Depends on" line. Currently open stacked PRs merge in order 3, 4, 5, 6 (PRs 1–2 are included in 3); then task PRs by number.

## Rules
- **Never commit secrets** (tokens, keystores, Myket keys, `.env`). Server code goes in the separate private repo, not here.
- Follow Myket contract rules in `AGENTS.md` (only Myket billing, no rewards for reviews, contact info visible, minimal permissions).
- Don't force-push shared branches or `main`. Don't rewrite others' PRs.
- Each person uses their own Claude account; no shared logins.
- If something in a task is unclear, ask in the issue instead of guessing.
