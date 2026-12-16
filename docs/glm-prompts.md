# Prompts for the coding model (GLM)

Start every session in the repo root, on an up-to-date `main` (`git checkout main && git pull`).

## Prompt for task 01

```
You are working in the Godot 4.8 GDScript repo "hirtashk" (a Persian mobile card game).

1. Read AGENTS.md completely, then docs/tasks.md (task 01) and docs/content.md. Follow AGENTS.md strictly: Godot 4 syntax only, static typing, pure deterministic core, gdUnit4 tests.
2. Create branch: git checkout -b task/01-core-foundation
3. Before coding, write a short plan: files you will create, class names, the JSON ability format, and the test cases. Then implement it.
4. Implement ONLY task 01:
   - src/core/rng.gd (class_name Pcg32) exactly as specified in task 01, and its test must match the 6 expected numbers given there. Be careful: GDScript int is signed 64-bit, so emulate unsigned 64-bit multiply/shift and mask results to 32 bits.
   - src/core/card_def.gd, location_def.gd, commander_def.gd with to_dict()/from_dict().
   - src/data/content_db.gd that loads and validates data/cards, data/locations, data/commanders and returns readable errors.
   - JSON files for the 12 starter cards, 8 locations and 5 commanders from docs/content.md (ids, name_fa, numbers exactly as in the table).
   - docs/effects.md: the ability JSON format (trigger, effect, target, amount, condition) with each starter card's ability written in it.
   - Tests in test/core/ and test/data/ covering every acceptance point of task 01.
5. Run all tests with the command in AGENTS.md section 4. Fix until 0 failures and no new warnings. If Godot is not on PATH, ask me for its path.
6. Mark task 01 as [x] in docs/tasks.md. Commit with clear messages, push the branch, and open a PR to main using .github/pull_request_template.md (use `gh pr create` if available; otherwise tell me the branch is pushed).
7. Final message: summary of files, test result line, and any assumptions.

Do not modify addons/, .github/workflows/, project.godot plugin settings, or anything outside task 01.
```

## Template for later tasks

Replace NN and NAME.

```
Repo: hirtashk (Godot 4.8 GDScript). Read AGENTS.md fully, then task NN in docs/tasks.md (and docs/content.md / docs/effects.md if relevant). Look at existing src/ and test/ code first and follow its patterns.

Do ONLY task NN:
1. git checkout main && git pull && git checkout -b task/NN-NAME
2. Write a short plan (files, classes, test cases), then implement.
3. Add gdUnit4 tests for every acceptance point. Run the full test command from AGENTS.md; fix until 0 failures and no new warnings.
4. Mark task NN [x] in docs/tasks.md, commit, push, open a PR to main using the PR template.
5. Final message: files changed, test result line, assumptions, follow-ups.

Never touch addons/ or CI. Keep src/core/ pure and deterministic (Pcg32 only, integers only).
```

## Fix prompt after a review

```
Read the review comments on PR #N (or the list I paste below). Fix each one on the same branch, re-run all tests, push, and reply with what you changed per comment. Do not expand the scope.

<paste review here>
```
