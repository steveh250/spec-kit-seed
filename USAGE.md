# Using spec-kit — from constitution to a shipped feature

This is the hands-on guide to *driving* the Spec-Driven Development (SDD) workflow after the
seed is installed in a project. If you haven't installed it yet, do that first
([`INSTALL.md`](INSTALL.md)); if you just want the one-line quick-start, see
[`README.md`](README.md).

Everything here is done by **talking to Claude Code on the web** — you invoke a phase by asking
for its skill by name; Claude runs the scripts, writes the artifacts, and commits. No terminal.

---

## How the workflow is shaped (read this once)

- **One phase per session.** Each phase is a separate Claude Code web session. Run the phase,
  review and commit its artifact, then start a **fresh session** for the next phase. This keeps
  each phase focused and its context clean.
- **Artifacts, not memory, carry state.** Everything a later phase needs is written to files:
  the constitution, then `spec.md` → `plan.md` → `tasks.md` and their companions. A new session
  picks up exactly where the files leave off.
- **Name the feature in each phase prompt** — e.g. *"Use speckit-plan for feature 002"*.
  Features are directories (`specs/features/<NNN-short-name>/`), never git branches, and there
  is no committed "active feature" pointer, so several sessions can work on different features
  at once. If you don't name one, the skill uses the only feature there is, or lists them and
  asks. (`speckit-specify` tells you the new feature's number when it creates one.)
- **Check state any time** by asking Claude to run `bash .specify/scripts/bash/preflight.sh`.
  It prints constitution status (`missing` / `still-template` / `filled`) and every feature
  with **its next valid phase**; `preflight.sh 002` shows one feature's artifacts in detail.
  When you're unsure what to do next, run this.
- **Hard gates you can't skip:**
  - No `plan.md` until the constitution is *filled* (not the template) and `spec.md` has no
    unresolved `[NEEDS CLARIFICATION]` markers.
  - No `tasks.md` without `plan.md`; no implementation without both `plan.md` and `tasks.md`.
  - No implementation without a current readiness report (`readiness.md` with verdict READY
    or PARTIAL and a digest matching `tasks.md`), unless you waive it in the implement
    request (e.g. "skip readiness").
  - Any change in behaviour updates `spec.md` (and `plan.md`/`tasks.md` if affected) **before**
    the code. If a phase stops with a gate message, it's telling you which earlier phase to run.
- **Stay on the current branch.** Cloud sessions only push to the branch they're on; the skills
  never create or switch branches. This holds on the Claude desktop client too: the skills
  commit to whatever branch is checked out when the session starts, so check out the right
  branch *before* invoking a skill. If your repo has no feature branches at all, see the next
  section.

---

## Working without feature branches (e.g. `development` / `hotfix` / `main`)

Many solo or small-team repos use a fixed set of long-lived branches — typically `development`,
`hotfix`, and `main` — and never create per-feature branches. **spec-kit as installed by this
seed works unchanged in that model.** Nothing in the workflow depends on a feature branch
existing:

- **A feature is a directory, not a branch.** Each feature is
  `specs/features/<NNN-short-name>/`, and you pick it by naming it in your prompt; no phase
  looks at the git branch name. Several features can live side by side on the same branch with
  no conflict — each has its own `spec.md` / `plan.md` / `tasks.md`.
- **Run every SDD phase on your integration branch** (`development` in the example above).
  Check it out first (desktop) or open the session on it (web), then invoke the skill. Specs,
  plans, tasks, and code all land there as ordinary commits, and reach `main` however you
  already promote `development` → `main` (merge or PR). Don't run phases directly on `main`.
- **Switching features is just naming a different one** (e.g. *"Use speckit-tasks for
  002-report-export"*). There is nothing to repoint and nothing to commit.
- **Keep the shared branch shippable.** Because implementation lands on the same branch other
  work uses, implement **one user story per session** (the MVP story first) and commit only
  when tests pass. `tasks.md` is organised by story so each increment is independently
  testable; unfinished stories simply stay unchecked. `speckit-converge` tells you what remains.
- **Hotfixes.** The spec-before-code gate still applies: a behaviour change on `hotfix` should
  update the affected feature's `spec.md` (and `plan.md`/`tasks.md` if relevant) in the same
  commit. For a fix too small to deserve a feature directory, just edit the existing spec that
  describes the behaviour.
- **The `Feature Branch` / `Branch` lines in `spec.md` and `plan.md`** are inherited from
  upstream's templates. Without feature branches they carry the feature directory name (e.g.
  `003-user-auth`) — the scripts fall back to it as the identifier. Treat it as a label, not
  as a claim that such a git branch exists.

Record your branch model in `CLAUDE.md` (the `Branch & session rules` block in
`CLAUDE.snippet.md` has a placeholder for it) so every session knows which branch to expect
to be on.

---

## Part 1 — Generate the constitution

The constitution (`.specify/memory/constitution.md`) is your project's non-negotiable
principles. It ships as an **unfilled template**, and the plan/tasks/implement phases stay
**locked** until it's filled — so this is always the first thing you do in a new project.

### 1. Start a session and invoke the skill

Open a Claude Code web session on the repo and say something like:

> Use the **speckit-constitution** skill to draft this project's constitution. It's a
> [brief description: e.g. "a TypeScript CLI that formats config files"]. Principles I care
> about: [e.g. "everything testable, no network calls in the core library, semver for the
> public API"]. Ask me about anything you need to decide.

You don't have to supply principles up front — you can just say "help me write our
constitution" and answer Claude's questions.

The seed ships a **pre-filled baseline**, `.specify/templates/constitution-sample.md`: ten
principles (spec before code, docs as a build artifact, hard tier boundaries behind a
versioned API with logic in code not the database, stateless services with external state,
untrusted input by default, tests with every change, linted and typed code, configuration
over hardcoding, auditable provenance, honest scope) plus stack, database-change (EMC),
ISO 25010 quality, and workflow sections. Only its `[ALL_CAPS]` tokens are project-specific. The skill starts from it
when it exists, so a session mostly confirms the stack, coverage numbers, branch model, and
which optional sections apply. To adopt it by hand instead, copy it over
`.specify/memory/constitution.md` and replace every token; the gates stay locked until none
remain.

### 2. Answer Claude's questions

The skill will:
- Inspect the repo to see what tooling actually exists (linters, formatters, test framework),
  and **raise code-quality/tooling decisions with you** rather than silently assuming a stack —
  e.g. "there's no linter configured; should the constitution require one, or accept its absence
  for now?" Answer these; your answers get encoded (or recorded as a `TODO(...)` if deferred).
- Ask you to confirm the principle set (you can ask for more or fewer than the template's five),
  the ratification date, and anything ambiguous.

### 3. Review what it wrote

Claude fills the template and prepends a **Sync Impact Report** (version change, which
principles were added/modified, any deferred TODOs) for you to review. Read the principles
back — they govern every future spec, plan, and task, so it's worth getting them right now.
Ask for edits in the same session until they read the way you want. The report is temporary.
Before committing, Claude moves anything durable (deferred setup items, `TODO`s) into the
constitution body, deletes the report from the file, and uses it as the commit message body.

### 4. Commit and verify

Ask Claude to commit (it suggests a message like `docs: ratify constitution v1.0.0`, with the
Sync Impact Report as its body) and push.
Then confirm the gate is open:

> Run the preflight script.

You want to see **`Constitution: filled`**. If it still says `still-template`, the file still
has bracketed `[PLACEHOLDERS]`, the template's `<!-- Example: -->` comments, or `TODO` markers —
ask Claude to resolve them. Once it's `filled`, you're ready to build features.

> **Amending later:** to change principles down the road, start a new session and invoke
> `speckit-constitution` again — it versions the change (MAJOR/MINOR/PATCH) and drafts a fresh
> Sync Impact Report for review, which again ends up in the commit message rather than the file.
> Amend on the integration branch from one session at a time: the constitution is a single file
> every feature reads. Principles are only ever changed deliberately, never quietly worked around.

---

## Part 2 — Build a feature the SDD way

A feature moves through phases, each producing an artifact the next one consumes. All feature
artifacts live together under `specs/features/<NNN-short-name>/` (e.g.
`specs/features/001-user-export/`), numbered sequentially and kept separate from any other docs.

The pipeline:

```
specify → clarify (if needed) → plan → tasks → [analyze] [checklist] → readiness → implement → converge
```

`[analyze]` and `[checklist]` are optional sessions (readiness runs analyze's checks anyway).
`readiness` is required before implement. Do one phase per session; commit each artifact
before moving on.

### Phase 1 — `speckit-specify`: what & why (no tech)

**Produces:** `specs/features/<NNN-short-name>/spec.md`. Claude reports the new feature's
number (e.g. `003`) — use it in the prompts for the later phases.

Start a fresh session:

> Use the **speckit-specify** skill to write the spec for a feature: users should be able to
> export their data as a CSV from their account page. [Add whatever context you have — who it's
> for, why, any constraints.]

The spec captures **user scenarios, functional requirements, and measurable success criteria —
deliberately no implementation detail** (no frameworks, no schemas). Where something is
genuinely undecided, the skill inserts a `[NEEDS CLARIFICATION: …]` marker rather than guessing.

Review the requirements and success criteria, ask for edits, then have Claude commit and push
`spec.md`.

### Phase 2 — `speckit-clarify`: resolve the unknowns (run only if needed)

**Requires:** `spec.md`. **Updates:** `spec.md` in place.

If the spec has any `[NEEDS CLARIFICATION]` markers, the plan phase **will not run** until
they're gone. In a fresh session:

> Use the **speckit-clarify** skill to resolve the open questions in the spec for feature 003.

The skill asks up to five targeted questions and writes your answers back into the spec,
removing the markers. Commit the updated `spec.md`. (If the spec had no markers, you can skip
this phase — preflight will send you straight to `plan`.)

### Phase 3 — `speckit-plan`: the technical design

**Requires:** filled constitution + `spec.md` with no unresolved markers.
**Produces:** `plan.md` plus, as relevant, `research.md`, `data-model.md`, `contracts/`, and
`quickstart.md` in the feature directory.

Fresh session:

> Use the **speckit-plan** skill to design the implementation of feature 003. [State any tech constraints you
> have: language, framework, datastore, or "you choose and justify it in research.md".]

This is where technology decisions get made and recorded — the stack, the data model, interface
contracts, and a Constitution Check that reconciles the design against your principles. If the
design would violate a principle, that's surfaced here, to be resolved by changing the design
(or, deliberately, the constitution). Review `plan.md` and the companion files, then commit.

### Phase 4 — `speckit-tasks`: the work breakdown

**Requires:** `plan.md` (+ filled constitution). **Produces:** `tasks.md`.

Fresh session:

> Use the **speckit-tasks** skill to break feature 003's plan into tasks.

You get a dependency-ordered `tasks.md`, grouped by user story, where every task has an ID, an
exact file path, an optional `[P]` (parallelizable) marker, and a `[US#]` story label in the
story phases. It also proposes an MVP scope (usually just User Story 1). Review the breakdown
and commit.

> **Monorepo note:** if your project has more than one deployable, ask Claude to enable the
> optional `[deploy]` tagging documented inside `speckit-tasks`, so each task names which
> deployable it lands in and tasks are grouped by deployable. Single-deployable projects skip
> this — it's off by default.

### Phase 5 (optional) — `speckit-analyze` and `speckit-checklist`

Quality gates before you write code. Both are non-destructive.

- **`speckit-analyze`** (requires spec + plan + tasks): a cross-artifact consistency report —
  finds contradictions, duplication, ambiguities, coverage gaps, and constitution conflicts
  across the three files. Fix anything it flags in the relevant artifact's phase, then re-run.
  Running it on its own is optional: `speckit-readiness` runs the same checks and puts their
  CRITICAL and HIGH findings to you in its question list.

  > Use the **speckit-analyze** skill to check the spec, plan, and tasks for consistency.

- **`speckit-checklist`** (requires plan): generates a domain-specific quality checklist — a
  "unit test for the English" of your spec (e.g. a security, API, or accessibility checklist).
  Repeatable; make as many as you want.

  > Use the **speckit-checklist** skill to create a security checklist for this feature.

### Phase 5b — `speckit-readiness`: the look-ahead

**Requires:** filled constitution + `spec.md` + `plan.md` + `tasks.md`.
**Produces:** `readiness.md` (and `census/<database>.sql` query files when the feature has
rules that refuse or skip on data); may record your answers in `research.md` and make
wording-only fixes to `tasks.md`.

Why it exists: `speckit-analyze` checks the documents against each other. It can't tell
whether the planned code will get through your repo's lint and CI gates, whether real data
breaks a rule, or whether a value the plan relies on exists at all on the real run path.
Implementation sessions, especially long or unattended ones, otherwise stop halfway on things
that were knowable: a gate the planned code fails, a field nothing supplies at run time, a
value a check constraint or closed enum refuses, a rule that errors on data that is common in
production, a step only a human can do in the middle of the task list. The look-ahead finds
these first, by planting the riskiest planned code in a scratch worktree and running the
gates, tracing data end to end, sweeping closed value lists, and counting real data.

Fresh session:

> Use the **speckit-readiness** skill: is feature 003 ready to implement?

It writes `readiness.md` with a verdict — `READY`, `PARTIAL: ends before Tnnn` (everything
before the first task only a human can do), or `NOT READY` — and a digest of `tasks.md`, so
the report goes stale the moment the task list changes (ticking a task doesn't count).

**What you do:**

1. **Answer the question list in one reply.** Analyze's findings and the look-ahead's come as
   one numbered list (Q1, Q2…), each with options, consequences and a recommendation.
2. **Run the census files** it names (`census/<database>.sql`): read-only `SELECT`s that return
   counts only. It never runs them itself.
3. **Re-run it with the answers and counts in the request:**

   > Use the **speckit-readiness** skill for feature 003. Answers: Q1 a, Q2 b, Q3 keep.
   > Census counts: invoices_without_email 412, orders_without_region 0.

   It records your answers in `research.md` (`## Owner answers`) and re-checks. If an answer
   changes the spec, plan or tasks, it tells you which phase to run first (e.g.
   `speckit-tasks` to add a migration task); run that, then readiness again.

**The CI probe.** Local gates always run in a scratch worktree. Pushing a draft probe PR so CI
runs too needs a branch other than the session's, which cloud sessions usually can't push, so
the look-ahead does it only when your request or `CLAUDE.md` allows probe branches. Otherwise
it labels CI-only findings as predictions and gives you the commands to push the probe
yourself.

**On PARTIAL:** implement runs up to the boundary task. Do that human step, tick it, then run
`speckit-readiness` again for the rest.

### Phase 6 — `speckit-implement`: build it

**Requires:** filled constitution + `plan.md` + `tasks.md` + a current `readiness.md` (READY or
PARTIAL, digest matching `tasks.md`).
**Produces:** the actual code, with tasks checked off in `tasks.md` as they're completed.

Fresh session:

> Use the **speckit-implement** skill to build feature 003 from its tasks.md.

Claude works through `tasks.md` phase by phase, following `plan.md` and honouring the
constitution, marking each task `- [x]` as it goes. You can implement the MVP (User Story 1)
first and stop, then do later stories in their own sessions — each story is designed to be an
independently testable increment. Review the code, run the tests, and commit.

### Phase 7 — `speckit-converge`: close the gap to done

**Requires:** `plan.md` + `tasks.md`. **Updates:** `tasks.md`.

If implementation drifted from the plan, or work remains, run this to reconcile:

> Use the **speckit-converge** skill to check feature 003's code against its spec and plan
> and list what's left.

It assesses the codebase against spec/plan/tasks and **appends any remaining unbuilt work back
to `tasks.md`**, so a follow-up `speckit-implement` session can finish it. Appending changes
the task digest, so run `speckit-readiness` for the appended range before that implement
session. Loop readiness → implement → converge until nothing new is appended.

---

## Phase quick reference

| Phase | Skill | Needs first | Produces / updates |
|-------|-------|-------------|--------------------|
| Constitution | `speckit-constitution` | — | `.specify/memory/constitution.md` |
| Specify | `speckit-specify` | filled constitution | `specs/features/<NNN>/spec.md` |
| Clarify | `speckit-clarify` | `spec.md` with markers | `spec.md` (markers resolved) |
| Plan | `speckit-plan` | constitution + clean `spec.md` | `plan.md`, `research.md`, `data-model.md`, `contracts/`, `quickstart.md` |
| Tasks | `speckit-tasks` | `plan.md` | `tasks.md` |
| Analyze | `speckit-analyze` | spec + plan + tasks | consistency report (no file changes) |
| Checklist | `speckit-checklist` | `plan.md` | `checklists/*.md` |
| Readiness | `speckit-readiness` | constitution + spec + plan + tasks | `readiness.md`, `census/*.sql`; answers in `research.md` |
| Implement | `speckit-implement` | constitution + plan + tasks + current `readiness.md` | source code; `tasks.md` checkboxes |
| Converge | `speckit-converge` | spec + plan + tasks | appends remaining work to `tasks.md` |

## Starting a second feature

Just run `speckit-specify` again in a fresh session and describe the new feature. It fetches
every remote branch, finds the highest `NNN-` feature directory on any of them (and in the
working tree), increments the number, and creates the new feature directory. Each feature keeps its own spec, plan, and tasks
side by side; from then on, name the feature you mean in each prompt.

## Several features in parallel (multiple sessions or agents)

Different features can be worked on at the same time — in separate Claude sessions, on the
same branch or on separate branches:

- **Name the feature in every prompt.** Each session works only on the feature it was given;
  the skills pin it on every script call (`SPECIFY_FEATURE_DIRECTORY` +
  `SPECIFY_FEATURE_NO_PERSIST`), so nothing shared is rewritten. There is no "active feature"
  pointer: the skills never write or read `.specify/feature.json`. If preflight reports one,
  it is a leftover and can be deleted.
- **Feature numbers.** `speckit-specify` numbers above the highest feature on *any* remote
  branch and re-checks just before it commits and pushes. Two sessions that both allocate
  before either pushes can still pick, say, `004`. `preflight.sh` then warns about the
  duplicate. Rename the directory merged second to the next free number (ask Claude to do
  it). To rule collisions out entirely, run `speckit-specify` sessions one at a time; only the
  later phases need to run in parallel.
- **One session per feature.** Two sessions on the *same* feature at once will both edit its
  `spec.md` / `tasks.md` and conflict — finish or merge one first. `[P]` markers in
  `tasks.md` mean tasks can be done in either order, not that two agents can share a feature.
- **Shared artifacts have one rule each.** Every file outside `specs/features/` that more
  than one feature changes is listed in the *Shared artifacts* table in `CLAUDE.md` with
  the one way it is changed. That covers the constitution, `CLAUDE.md`, decision logs such
  as `DECISIONS.md`, the `docs/` set and changelogs. Constitution amendments and `CLAUDE.md`
  edits (e.g. `speckit-tasks` documenting `[deploy]` tags) happen one session at a time on
  the integration branch. Documents every change must update suit append-only entries
  tagged with the feature id, so merges are always "keep both". A decision log can stay
  feature-local (`research.md`) with only cross-cutting decisions copied in, or become one
  file per decision. `speckit-plan`, `speckit-tasks` and `speckit-implement` follow the
  table. An agent that needs an unlisted shared file appends only, tags the entry, and
  lists the file in its report. Add a row for it before the next parallel run.
- **Cloud sessions** are separate clones, so nothing on disk is shared. Sessions on the same
  branch just need to pull when a push is rejected.
- **Local agents (desktop or CLI) need one `git worktree` each — never one shared checkout.**
  In a shared checkout one agent's `git pull` (which `speckit-specify` runs) rewrites files
  under the others mid-edit, and their commits interleave. Git won't check the same branch
  out in two worktrees. So in a repo without feature branches, give each agent its own
  short-lived branch off the integration branch before starting its session, and merge it
  back when the phase is done (e.g. `git worktree add ../app-004 -b agent/004 development`).
  The skills themselves never create or switch branches. If your constitution or `CLAUDE.md`
  branch model forbids such branches, run parallel agents as cloud sessions instead.
- **Readiness is per feature, the census is not.** Each feature's `readiness.md` covers only
  its own tasks, but its real-data census counts every feature that uses a shared rule, so a
  rule that one feature tightens is counted where the others rely on it too.
- Code-level conflicts between features are ordinary merge conflicts; keep features that touch
  the same files in sequence rather than in parallel.

## When in doubt

Run preflight — it always tells you the constitution status, every feature, and each one's
next valid phase:

> Run `bash .specify/scripts/bash/preflight.sh`.
