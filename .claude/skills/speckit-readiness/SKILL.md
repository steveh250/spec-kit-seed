---
name: speckit-readiness
description: Run the look-ahead for the active feature before implementation - probe the planned code against the repo's real lint, test and CI gates, trace every value end to end, sweep closed value lists, count how often each refusing rule fires on real data, and find steps only a human can do - then write readiness.md, whose verdict gates speckit-implement. Use when asked to run the look-ahead, do a readiness check, or ask whether a feature (e.g. "is feature 004 ready to implement") is ready to build. Requires spec.md, plan.md, and tasks.md; writes readiness.md.
---

# Spec Kit — Readiness phase (the look-ahead)

## Preflight — run before anything else

You are in a **Claude Code cloud session**: all work stays on the **current git branch**. Never run `git checkout -b`, `git switch -c`, or `git branch`. The feature is never inferred from the branch name.

**Resolve the feature first.** Several sessions may work on different features in parallel, so there is no shared "active feature". Take the first rule that applies:

1. The user's request names a feature (`002`, `002-report-export`, or `specs/features/002-report-export`) → the single matching `NNN-*` directory under `specs/features/`. If nothing or more than one matches, **STOP** and list the feature directories.
2. `SPECIFY_FEATURE_DIRECTORY` is already set in the environment → use it.
3. This conversation already created or resolved a feature (e.g. `speckit-specify` ran earlier in this same session) → use that one. Never pick a feature from `.specify/feature.json`: the seed no longer writes it, so a copy on disk is a stale leftover or belongs to another agent sharing this checkout.
4. `specs/features/` holds exactly one `NNN-*` directory → use it.
5. Otherwise **STOP**: run `bash .specify/scripts/bash/preflight.sh` (it lists every feature and its next phase) and ask the user which feature to work on.

Call the result `FEATURE` (repo-relative, e.g. `specs/features/002-report-export`) and state it at the start of your reply. Run **every** `.specify/scripts/bash/` command in this skill with the feature pinned — e.g. `SPECIFY_FEATURE_DIRECTORY=<FEATURE> SPECIFY_FEATURE_NO_PERSIST=1 bash .specify/scripts/bash/check-prerequisites.sh --json` — because shell variables do not persist between commands, and the pin stops the scripts rewriting `.specify/feature.json`.

1. Run `bash .specify/scripts/bash/preflight.sh <FEATURE>` to print the feature's artifacts and its next valid phase.
2. Gate on all three artifacts: `bash .specify/scripts/bash/check-prerequisites.sh --json --require-spec --require-tasks --include-tasks`. If it exits non-zero or prints an ERROR, **STOP** and run the named prerequisite skill (**speckit-specify** for a missing spec, **speckit-plan** for a missing plan, **speckit-tasks** for missing tasks). Do not produce a partial report.
3. **Constitution gate:** if `.specify/memory/constitution.md` is missing, or `grep -qE '\[[A-Z][A-Z0-9_]+\]|<!-- Example:|TODO' .specify/memory/constitution.md` matches — meaning it still holds bracketed template placeholders, the template's `<!-- Example: -->` guidance, or `TODO` markers — **STOP** with: "The constitution is still a template — run speckit-constitution first."

Do not proceed past this Preflight until the gate above is satisfied.

---

## User Input

```text
$ARGUMENTS
```

You **MUST** consider the user input before proceeding (if not empty).

## Why this phase exists

`speckit-analyze` checks the documents against each other. It cannot tell whether the planned
code will get through the repository's gates, whether real data breaks a rule, or whether a
value the plan relies on exists at all on the real run path. Implementation sessions,
especially long or unattended ones, otherwise stop halfway on things that were knowable
beforehand: a lint or CI gate the planned code fails; a field nothing supplies at run time; a
value refused by a check constraint or a closed enum; a rule that errors on data that turns out
to be common in production; a step only a human can do, in the middle of the task list.

The look-ahead finds these first, by planting code and running the gates, tracing data end to
end, and counting real data. It writes `readiness.md`, whose verdict gates `speckit-implement`.
Analyze's findings and the look-ahead's reach the owner **together, as one set of questions
with a recommended answer for each**, so the owner answers once.

## What it may change

- **Writes** `FEATURE/readiness.md` (from `.specify/templates/readiness-template.md`), and the
  census query files `FEATURE/census/<database>.sql`.
- **Records owner answers** in `FEATURE/research.md` under `## Owner answers` (see step 2).
- **May make wording-only fixes to `tasks.md`** that remove a false "needs a human" reading
  (section 8 of the report), recording each in the report. Wording only: never a task's ID,
  order, file path or scope, and never adding or removing a task.
- **Changes no code on the working branch.** Probes run in a scratch worktree, outside the
  repository directory, and are removed afterwards. It writes no shared artifact (nothing
  outside `FEATURE`).
- It never runs anything that writes to a database, and never executes a legacy system's
  stored procedures.

## Standing rules

- **Verify, don't assume.** Before writing any conditional conclusion ("if X then…"), check X:
  read the code, or run the query. A recommendation that rests on an unchecked assumption says
  so.
- **Don't defer a flagged downstream risk.** If a probe or trace shows that another feature or
  existing behaviour could be affected, check it in this phase.
- **Never make something pass by weakening it.** If a gate, test or rule would have to change
  for the plan to work, that is a finding for the owner, not a fix.
- **Say what could not be probed.** With no database, no CI access or no production data, say
  so plainly, name what went unprobed, and label those findings `(prediction)`.
- **Proportion.** A section that cannot apply says `n/a — <reason>` in one line. Never invent
  content to fill one.

## Inputs

Read: `spec.md`, `plan.md`, `tasks.md`, `research.md`, `data-model.md`, `contracts/`, the
constitution, `CLAUDE.md`, the previous `readiness.md` if one exists, and the code, config,
migrations, schema files, tests, fixtures and CI configuration the tasks touch.

**Analyze's findings.** Phases run one per session, so an analyze report is normally not in
this conversation. If the request includes one, or this conversation holds one, use it.
Otherwise run analyze's checks yourself: follow steps 2–5 of
`.claude/skills/speckit-analyze/SKILL.md` (load, model, detection passes, severity) without
writing its report. Either way, every CRITICAL and HIGH finding becomes a question in section 2.

## Procedure

1. **Record where you start.** Note `git rev-parse --short HEAD` and the current branch for the
   `Written at:` field. Copy the template to `FEATURE/readiness.md` (overwrite a previous
   report only after reading it).

2. **Record the owner's answers first.** If the request answers a previous report's questions
   (e.g. "Q1 a, Q2 b"), append each to `FEATURE/research.md` under `## Owner answers` (create
   the heading, or the file, if missing), numbered across runs:
   `- **A3** (readiness Q1, YYYY-MM-DD): <question> → <answer, in the owner's words>`.
   Findings they settle cite them: `Covered by: research.md: Owner answers A3`. If an answer
   changes what the spec, plan or tasks say (a new requirement, a new task, a dropped story),
   don't make that change here: it is a blocker naming the phase to run (`speckit-clarify`,
   `speckit-plan` or `speckit-tasks`), after which readiness runs again.

3. **Fill sections 1–9 of the template, in order.** Each section's guidance comment says what
   to do and what counts as a blocker. On a re-run after `speckit-converge` appended tasks,
   ticked tasks from earlier ranges are listed as `done — not re-probed`, and the appended
   range gets every section; the cardinality trace still searches the whole codebase.

   **Probes (sections 3 and 4).** Work in a scratch worktree, never on the working branch:

   ```bash
   SCRATCH="${TMPDIR:-/tmp}/readiness-<NNN>"
   git worktree add --detach "$SCRATCH" HEAD
   ```

   Plant the planned code there and run every local gate: the commands in `CLAUDE.md`'s *Build,
   test & lint* table, the repository's pre-commit or pre-push hooks, and the source-text steps
   in its CI configuration that can run locally. A detached worktree creates no branch.

   **The CI probe is optional.** Run it only when the owner's request or `CLAUDE.md` allows
   probe branches. Level the scratch worktree with the base (`git fetch origin <base>` then
   `git merge --no-edit FETCH_HEAD`), push it with `git push origin HEAD:refs/heads/probe/<NNN>-<short>`,
   and open a draft PR from that ref. Read CI job by job, the failing step in each job, not the
   summary. Then close the PR unmerged, delete the ref (`git push origin --delete probe/<NNN>-<short>`),
   and cite the PR and run id. If probe branches aren't allowed or the push is refused, don't
   retry or work around it: write "CI not probed" in section 3, give the owner the commands
   that would push the probe, and label CI-only findings `(prediction)`. If the feature touches
   a database, the CI probe is the only proof of constraints, NULL handling, precision,
   collation and locking; without it those findings are predictions.

   **Clean up** before writing the verdict: `git worktree remove --force "$SCRATCH"`, and
   confirm `git worktree list` and `git status` show nothing left from the probe.

   **Census (section 5).** Write one file per database, `FEATURE/census/<database>.sql`. Each
   query is an independent, read-only `SELECT` with a `-- name: <what it counts>` comment line
   above it, ending in `;`, and returning counts only (no row contents, no identifiers). Count
   every feature and every customer or tenant group that uses the rule. Leave the count
   `pending` until the owner supplies it; a re-run copies supplied counts into the table.

4. **Set the verdict** (header and section 9 agree):
   - `NOT READY` if any of: a `no` scope row with no mark (section 1); an `uncovered` finding
     (section 2); a gate red, refusal or closed place no task carries (sections 3, 4, 7); a
     value with no source (section 6); a pending census count that could change a
     recommendation (section 5); an owner answer that needs another phase to run (step 2).
   - Otherwise `PARTIAL: ends before Tnnn` if section 8 has a `stays` row in Range, where
     Tnnn is the first of them in task order.
   - Otherwise `READY`.

5. **Compute the digest last**, after any wording fixes to `tasks.md`:

   ```bash
   bash .specify/scripts/bash/tasks-digest.sh <FEATURE>/tasks.md
   ```

   Put its output in the `Tasks digest:` field, delete the template's guidance comments, then
   check the result: `SPECIFY_FEATURE_DIRECTORY=<FEATURE> SPECIFY_FEATURE_NO_PERSIST=1 bash .specify/scripts/bash/check-readiness.sh --status`
   must print the verdict you wrote (not `invalid` or `stale`).

6. **Commit** `readiness.md`, `census/*.sql`, and any `research.md` answers and `tasks.md`
   wording fixes on the current branch, and push.

## Report

- **The verdict**, and for anything but READY, the blockers from section 9.
- **The questions for the owner**, in one numbered list (Q1, Q2…), each with its options, their
  consequences and a recommendation, so the owner can answer in one reply. Tell the owner to
  put the answers in the request of the next `speckit-readiness` run.
- **Every probe PR or ref**, with its CI run id, and confirmation that each was closed and
  deleted; or "CI not probed" and why.
- **The census files** the owner must run, by file name, and that only counts come back.
- **Next phase:** `speckit-implement` on READY (or up to Tnnn on PARTIAL); otherwise answer the
  questions and run `speckit-readiness` again. On PARTIAL, after the owner does Tnnn and ticks
  it, run `speckit-readiness` again for the rest of the range.

## Done When

- [ ] `readiness.md` has every section, a verdict, and a digest matching the current `tasks.md`
- [ ] Owner answers given in the request are recorded in `research.md`
- [ ] No scratch worktree, probe ref or probe PR is left open
- [ ] The report, census files and any wording fixes are committed and pushed on the current branch
- [ ] The verdict, the question list, the probes and the census files are reported to the owner
