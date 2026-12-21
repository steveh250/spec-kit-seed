# Readiness report: [NNN-short-name]

- Verdict: [READY | PARTIAL: ends before Tnnn | NOT READY]
- Range: [T001-T020, T021-T034]
- Tasks digest: sha256:[64 hex characters from tasks-digest.sh]
- Written at: [commit sha] ([branch])

<!--
  Written by the speckit-readiness skill (the look-ahead). Replace every [bracketed]
  value and delete these guidance comments from the finished report.

  HEADER BLOCK: keep the four fields above as the first lines after the title, one per
  line, in this order. Scripts read them (check-readiness.sh, preflight.sh), so keep each
  label exactly as written.

  - Verdict: exactly one of
      READY
      PARTIAL: ends before Tnnn   (Tnnn is the first task in Range marked `stays` in section 8)
      NOT READY
  - Range: the task range or ranges this report covers. Implementation may run them in one
    session or several. After speckit-converge appends tasks, a re-run covers the appended
    range too.
  - Tasks digest: the output of
      bash .specify/scripts/bash/tasks-digest.sh <FEATURE>/tasks.md
    computed LAST, after any wording fixes this run made to tasks.md. Ticking a task leaves
    it unchanged; adding, removing, rewording or reordering a task changes it, and the
    report then counts as stale.
  - Written at: the commit the look-ahead read (`git rev-parse --short HEAD` before any
    edit), and the current branch.

  EVERY SECTION BELOW STAYS, in this order, with exactly these headings. A section that
  cannot apply says so in one line: `n/a — <reason>` (e.g. "n/a — the feature reads and
  writes no database"). Never fill a section with invented content to make it look done.

  Findings that rest on something the look-ahead could not probe (no database, no CI
  access, no production data) are labelled `(prediction)` and the unprobed thing is named.
-->

## 1. Scope check

<!--
  Quote the owner's original request: the spec's Input line, and the owner's own answers
  in spec.md's Clarifications section. Quote, don't paraphrase.

  Then one row per planned change set: each implement range, and any change to spec.md,
  plan.md or contracts/ made after the request. "Within request?" is yes / no / ambiguous.
  Every `no` row gets a Mark of `keep` or `drop`, with a reason. A `no` row with no mark
  makes the verdict NOT READY.

  Ambiguous words in the request ("option", "add", "allow", "show", "support"...) are put
  back to the owner as a question in section 2, not guessed.
-->

> [Owner's request, quoted]

| Change set | What it changes | Within request? | Mark |
|------------|-----------------|-----------------|------|
| [T001-T020] | [e.g. adds the invoice export route and its storage] | [yes] | |
| [T021-T034] | [e.g. adds a per-customer export schedule] | [no] | [keep — owner answer A2 / drop — not asked for] |

## 2. Predicted stop-class decisions

### The questions for the owner (one reply)

<!--
  ONE numbered list combining the analyze findings (CRITICAL and HIGH at least) and every
  finding below that is not already settled. Each question has at least two options, the
  consequence of each, and a recommendation. Number them Q1, Q2... so the owner can reply
  "Q1 a, Q2 b". Say when a recommendation rests on something unchecked.

  If there are no questions, write "None."
-->

1. **Q1 — [question]** (from [analyze C1 / section 5, row 2 / T014 lens (b)])
   - a) [option] — [consequence]
   - b) [option] — [consequence]
   - **Recommendation:** [a], because [reason].

### Per-task entries

<!--
  One entry per task, in task order. A task touches a lens when it creates, changes or
  reads what the lens names:

    (a) Storage and file kinds: stores, buckets, upload kinds, closed lists of accepted
        file types, the tables a store writes.
    (b) Audit and history tables: tables that record who did what, and their check
        constraints; a new value written into one; whether a migration must widen a
        constraint.
    (c) Recorded responses: fixtures, snapshots and golden files a test or CI step
        compares byte for byte, and which job or recorder can regenerate each (including
        ones only CI can produce).
    (d) Census tests: any count or list a test asserts that the task changes: expected
        module lists, route counts, migration counts, generated API documents.
    (e) Owner-held lists: the constitution, CLAUDE.md, protected-path lists, and anything
        a decision reserves to the owner.
    (f) Existing decisions: every decision, answered question and open question the
        task's area cites; whether the task contradicts one, stretches one, or depends on
        one still open.

  Two traces run through every lens; report what they find under the lens it lands in:
    - Every new served or recorded field, to where it is stored: name the table and
      column that keeps it between the write and the read, and whether that column
      exists. A field with nowhere to be stored needs a migration, which is a decision.
    - Every reader of a key whose cardinality changes: if the feature changes how many of
      something a key has (e.g. one invoice per customer becoming several), search every
      module and service for readers of that key and judge each: unaffected, or a
      finding. Code that assumed one would pay, count or match twice.

  Each entry is one of:
    - `none` — naming the lenses checked;
    - `no decision` — saying why for each hit;
    - one or more findings, each with: the lens; the question; options with
      consequences; a recommendation; and `Covered by:` citing the decision or answer
      that settles it (e.g. `research.md: Owner answers A3`), or `uncovered`.

  Consecutive tasks that are all `none` may share one entry ("T001-T006: none, a-f
  checked"). Any `uncovered` finding makes the verdict NOT READY.
-->

- **T001-T006:** none (a-f checked)
- **T007:** no decision — (a) writes to the existing export store, whose accepted kinds already include CSV.
- **T008:**
  - Lens (b): [question]
    - a) [option] — [consequence]
    - b) [option] — [consequence]
    - Recommendation: [a]
    - Covered by: [research.md: Owner answers A1 | uncovered]

## 3. The code gates

<!--
  For each task, every local pre-push gate and every CI source-text step its planned code
  will meet: linters, formatters, type checks, "no literal X in code" scans, path or
  allow-list gates, expected-list and census tests, API-document drift checks, migration
  ledgers.

  PROBE, DON'T REASON. Plant the riskiest planned code (new constructs, names, routes,
  migrations, seed or config entries) where it will actually live, in a scratch worktree
  (`git worktree add --detach`), never on the working branch, and run every local gate.

  CI probe (optional, where the session allows it): push the scratch worktree's HEAD to a
  remote `probe/<NNN>-<short>` ref as a draft PR, without creating or switching a local
  branch, levelled with the base first. Read CI job by job (the failing step in each job,
  not the summary), then close the PR unmerged and delete the remote ref. Cite the PR and
  run id. If the push is refused, don't work around it: record "CI not probed", list the
  commands the owner can run to push the probe, and label CI-only findings `(prediction)`.

  If the feature touches a database, the probe runs through CI's real database jobs:
  constraints, NULL handling, precision, collation and locking are only proven there.

  Each red goes into the task that will meet it (the Fix column) or into a finding.
-->

Probes: [local gates run in a scratch worktree at <sha>; CI probe PR <link>, run <id> | CI not probed — <reason>]

| Task | Gate | Where it runs | Probed? | Result | Fix carried by |
|------|------|---------------|---------|--------|----------------|
| [T012] | [lint: no literal SQL in handlers] | [pre-push] | [yes] | [red: 2 hits] | [T012 (rewording added)] |

## 4. The end-to-end probe

<!--
  In a scratch copy (nothing committed), run the planned behaviour through the system's
  real entry point: the app's startup, its routes and its real configuration, with the
  planned config and seed changes in place.

  List every refusal or error in the order it is met, and which task carries the fix for
  each. Anything no task carries is a finding (add it to section 2's question list).

  Plant edge values in every data range the feature reads: a blank start, a blank end,
  zero, empty, and the boundary dates. Follow each through every hop, and name any hop
  that drops, refuses, renames or narrows it.
-->

Entry point used: [e.g. app startup + POST /invoices/export with the planned config]

| # | Refusal or error met | Where | Fix carried by |
|---|----------------------|-------|----------------|
| 1 | [config key `export.max_rows` unknown] | [startup] | [T003] |

| Edge value | Range | Hop that drops, refuses, renames or narrows it | Fix carried by |
|------------|-------|-----------------------------------------------|----------------|
| [blank end date] | [invoice period] | [reader → service: treated as today] | [uncovered → Q2] |

## 5. The real-data census

<!--
  For EVERY rule that refuses, errors, skips or holds on a missing or unusual value,
  count from real production data how often it would fire, in every feature and every
  customer or tenant group that uses the rule, not only the one being built.

  If the system replaces a legacy system, also state what the legacy system does with the
  same case, read from its code (both its calculation and its output or report code).

  Queries are files, one per database, in <FEATURE>/census/<database>.sql. Each query is an
  independent read-only SELECT with a `-- name` comment, ending in `;`. The owner runs
  them; the skill never runs anything that writes, and never executes a legacy system's
  stored procedures (reading their definitions is fine). Record counts only, never row
  contents or identifiers.

  A count still pending makes the verdict NOT READY, unless the row says why no possible
  count would change the recommendation. A count that changes a recommendation goes back
  to the owner as a question.
-->

Query files: [census/main.sql, census/legacy.sql | none]

| Rule | What the new code does | What the legacy system does | Real count |
|------|------------------------|-----------------------------|------------|
| [invoice with no customer email] | [holds the export row] | [skips the row silently] | [pending — census/main.sql `-- name: invoices_without_email`] |

## 6. The input trace

<!--
  For every value each task reads, compares, prices, prints or matches on, name the field
  that carries it ON THE REAL RUN PATH, and where that field comes from: which contract,
  reader, config, seed or record.

  A value with no source is a decision before implementation (e.g. a matching rule that
  needs a name the runtime never receives). Never leave it for implementation to discover.
-->

| Task | Value | Field on the run path | Comes from | Source exists? |
|------|-------|-----------------------|------------|----------------|
| [T015] | [customer display name] | [`order.customer_name`] | [orders reader] | [no → Q3] |

## 7. The closed-values sweep

<!--
  For every NEW value the feature writes or passes on (status codes, template or type
  names, enum members, cause or error keys, file-name parts, config keys), list every
  place that admits only fixed values:
    - database check constraints and enum columns, in every migration and schema file;
    - language enums, literal types, validation patterns and allow-lists;
    - API-document enums;
    - registries, template maps and routing tables;
    - file-name and path patterns;
    - the gates and CI steps that read any of these.
  For each, say whether it already admits the new value, is changed by a named task, or
  needs a change no task makes (a finding).
-->

| New value | Closed place | Admits it? |
|-----------|--------------|------------|
| [status `exported`] | [check constraint on `invoice_history.status`] | [needs a change no task makes → Q4] |

## 8. Attended steps

<!--
  Every task that needs a human: a credential, a host step, a recording only CI can
  produce, a decision. Disposition is one of:
    - `removed by rewording` — a false positive, fixed in tasks.md before this report was
      written (wording only: never a task's ID, order, file path or scope);
    - `removed by pre-recording` — the human does it before implementation starts;
    - `stays` — with the reason.

  The first `stays` task in Range is the boundary: with one, the verdict is at best
  `PARTIAL: ends before Tnnn`, naming it. Once the owner has done it and ticked it, run
  speckit-readiness again for the rest of the range.

  If no task needs a human, write "None."
-->

| Task | What needs a human | Disposition | Reason |
|------|--------------------|-------------|--------|
| [T030] | [record the payment provider's sandbox response] | [stays] | [only CI holds the sandbox credential] |

Wording fixes made to tasks.md: [T011: "ask the owner to confirm the column name" → "use the column named in data-model.md" | none]

## 9. Verdict

<!--
  Repeat the header's verdict.
  - READY: one line.
  - Otherwise list every blocker, naming the section and row it comes from.
  - `PARTIAL: ends before Tnnn` requires: no unmarked scope item (section 1), no
    uncovered finding (section 2), no pending census count that could change a
    recommendation (section 5), and Tnnn the first `stays` task in section 8.
  - Anything else that blocks is NOT READY.
-->

Verdict: [READY | PARTIAL: ends before Tnnn | NOT READY]

[READY: every section clear; no questions outstanding.]
[Otherwise: - section 2, T008 lens (b): uncovered — Q1]
