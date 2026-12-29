# Backlog tooling — the checks, its portability, and where an agent runs

The tooling over the backlog: the declared checks that file, reopen and close an item, the boundary that lets
another project use the same mechanism, and where the agent process runs when the loop hands it work. The
backlog itself — what an item is, what the tracker holds and the invariants — is `guidelines/Backlog.md`; who
may write what, the decision queue, the shaping inbox and how an item becomes work are
`guidelines/BacklogWorkflow.md`; the rule that keeps these documents honest is `Backlog.md` §14.

**Read the section that owns your topic, not this whole document.** The section list is
`tools/look.sh '^## ' --path guidelines/BacklogTooling.md`; AGENTS.md's Documentation Map routes a kind of change here.

## 9. Checks

- **Rule: a check is a declared row, not a script.** A check is the command to run, how often, the bound it
  compares against **and the direction that bound is read in** (`comparison` — one of the four the registry
  declares), how many consecutive runs its verdict needs, how many items one run of it may file, the kind
  and area its items carry, the tracker type that class maps to in the registry (a type is the account's own
  name, so no engine may hold it, D12), and whether it owns the item's closure. Adding a check is a row.
- **Rule: a row that names no direction has no bound.** The completeness check refuses a row that omits its
  `comparison` or names a value outside the four, by name and before any run — a bound without its direction was
  read under whichever default the reporting script happened to hold, so a `below-floor` row fired while it was
  healthy and stayed silent while it was not.
- **Rule: a cadence the engine cannot read is refused, not answered not due.** A row's `cron` is read by the
  engine's own reader, and one it cannot read (`row-cron-not-readable`) is refused rather than skipped on every
  tick — a cadence read as numbers made `mon` a day and `*/0` no minute, and a bound that measures nothing was
  reported as a healthy run.
- **Rule: the item a check files carries what its row declares.** The kind, the area and the type the row names — the
  type through the registry's mapping — reach the tracker as the issue's own fields, in the same write as its labels,
  because the finding a filing is built from is where they are stated (`sensors_file` and `sensors_file_record`,
  `tools/sensors/run.sh`). A
  reader asking why a filed item arrived untyped is sent to the payload, not to the registry that already maps one.

The three-value outcome a run of a check writes — a present condition files, reopens or annotates an item; a
cleared one comments the measurement and closes once the consecutive count is met; a failed one writes nothing and
fails the run loudly — is `guidelines/BacklogTooling.recipes.md` §9.

- **Rule: a report that names a stale row ends with a status of its own.** `tools/sensors/report.sh` prints a stale
  line for a row with no measurement on record and for one whose newest measurement is older than `--stale-days`,
  and it ends with `10` — the stale status — when it printed one, so a bound nothing has exercised is a red run and
  not a line a person may read (`a-stale-row-reddens-the-report`). `--allow-stale` asks for the count alone. A
  `workflow_dispatch` with `inputs.apply=true` spends the acknowledgement: it selects every row with no
  measurement on record (`--unmeasured`, whatever its cadence says) and records the first measurements, and that
  is the only thing that clears the red without a fix.


Three rules make a check trustworthy rather than noisy:

- **Rule: identity is finer than the check.** The ownership label says which check owns an item; a condition
  fingerprint says which item it is. The same condition returning reopens; a different cause under the same
  check is a new item. A graveyard of near-duplicate items would lose the one signal that matters — that a
  fix did not hold.
- **Rule: hysteresis in both directions.** A flapping condition churns nothing; and past a recurrence bound
  it escalates instead of reopening forever, because a condition that keeps returning is a specification
  or design problem rather than an implementation one. An escalation the writer refuses — the item carries a
  settled state, which is exactly where a returned condition lands — files the returned condition as a new
  item under the row's filing bound, and is never reported as an escalation that was not written (#780); where
  that bound leaves no room for the filing, the run fails instead, naming the condition nothing recorded.
- **Rule: the issue is the measurement history.** Numbers live as comments; nothing is committed, because a
  check must not become a second committer (I12). The previous measurement *is* the baseline, so growth and
  level are both answerable without a store.

- **Rule: one run of one check files a bounded number of condition items** — `maxFilings` in the registry, or the
  count the row declares in its place. Past it the run files nothing further, and the conditions it did not file
  reach the tracker as one summary item carrying the count, the bound and each condition's identity and measurement
  (at most twenty of them, the rest named by number), so a mis-fitted bound costs one item instead of one per
  condition it happens to hold. The summary is not a condition of the check's — its identity is the engine's own
  and it carries no measurement marker, so it never reads as one of the row's measurements — and the first run
  that leaves nothing over closes it, while a run in which a finding failed closes nothing and a closure a person
  made is annotated instead of reopened. An annotation, a reopen and a comment spend nothing of the bound: none of
  them makes the tracker grow. A refused escalation whose filing the bound leaves no room for writes no summary
  either: a failed run writes none, and it fails naming the condition nothing recorded (#780).

- **Rule: a row's first exercise is reported, not spent.** A row's first exercise is the one run whose blast radius
  nobody has seen, and the state is already printed: the report calls it `stale row=<id> no measurement on record`.
  The unattended tick therefore reports that run — it prints `first exercise: row=<id> findings=<n>` and writes
  nothing at all, no condition, no record issue and no summary — and the first exercise is spent by a dispatch that
  asked to write (`apply=true`), which records the measurement every later run is compared against. The engine reads
  the trigger the pipeline names (`SENSORS_TRIGGER`, GitHub's own `event_name`), so only the scheduled tick prints
  that count line: a run a person started records a measurement only when it asked to write, and a hand run — whose
  mode defaults to `--dry-run` — writes nothing and so leaves the row's first exercise unspent. A dispatch that asked
  to write selects the rows with no measurement on record by `--unmeasured`, whatever their cadence says, so one
  dispatch spends every row's first exercise rather than needing one dispatch per due minute; the
  pipeline runs that selector in a step of its own, gated on the record having been read like the row steps. The
  report is gated on the record too: a tick whose commit has no build artifact skips every row, and an ungated
  report would count rows it could not measure as stale and go red by construction.

- **Rule: a check's own read asks for its own set.** The read a row is decided on — its condition list,
  the record it comments on and the fingerprint lookup that says whether a return is the record or a second filing —
  is scoped by the label the row declares: that label's own count plus one is the window, and the same label scopes
  the list the window is spent on, so a read that comes back as full as its window is refused with
  `issue-set-uncovered`, naming the counted set it could not cover, rather than reported as coverage (#1097). A fixed
  window is a narrowing that fills its window, never a coverage: an item older than the window is invisible to the row
  that owns it, so the row comments on nothing and files a second item beside it (#1091). The label the row declares
  stays the whole of its selection — the read decides which items it can reach, not which it owns — and counting the
  label rather than the tracker is also what keeps a row from reading every issue of the tracker, comments included,
  on every run.

Beside the rows, the same scheduled worker runs the two repairs that are pure functions of the tracker's own
fields, and one report that is deliberately not one: `tools/issues/labels.sh --apply` (a label outside the
closed vocabulary), `tools/issues/resolve-stale.sh --apply` (a citation whose target moved), and
`tools/issues/duplicates.sh` — **a duplicate found by its own fingerprint marker is closed against the older
item**, but only when that item carries the authorisation label: without it the sweep posts one pointer comment
and leaves the closure to a person, because the label that authorises unattended work is never widened to make a
rule fire. An `nvid` collision is reported and never repaired, because which item legitimately carries the
identifier is recorded in the migration table rather than derivable from the tracker. The same run prints, and
never acts on, the items whose number a commit on `main` names: a commit that mentions an id has not necessarily
delivered the item, and today's landing practice cherry-picks, so one message names the id on `main` and on the
item's branch. Its write bound is `--max-items`, what it may write in one run; what it *reads* is the tracker's
own set — its count plus one, refused when the read comes back that full — because a fixed window dropped the
oldest items while the sweep reported a clean tracker (#1096), and `--limit` now only narrows that read, a
narrowed read which fills its window being refused rather than reported as coverage. What needs a judgement —
a merge of two items whose fingerprints differ, a closure of work that is provably done,
a status a run left behind — stays `cleanup-todo`, a skill a person runs.
The checks run in a pipeline of their own, off the change-validation path, triggered only by a schedule or
an explicit dispatch, pinned to the main branch by a check at run time, guarded against overlapping runs, and
reviewed like code. Its credential is one repository secret (`SENSORS_TOKEN`), created with
**Issues: Read and write** plus **Pull requests: Read**, its repository access limited to this repository and
its owner an allowlisted person: Issues is what files, annotates and closes an item, and Pull requests is
what a row listing pull requests needs — a secret without it reports that row as failed on every run. The
identity that files an item is a **concrete allowlisted person**, because the gate's author condition is the
only attributable one (§5, I2).

The declared rows and what each measures — `broken-main`, `broken-scan`, `stale-citations`, `metadata-invariant`, `hotspot`,
`source-size`, `package-extent`, `package-blob`, `package-flat`, `routed-section-size`, `entry-document-size`,
`loop-spend` and `stale-branch` and `libosmscout-lag` — are
`guidelines/BacklogTooling.recipes.md` §9. `libosmscout-lag` declares its own recurrence bound (`k: 100`) because
its condition returns by design after every update, not because a fix failed to hold, so the registry's 3 would hand
ordinary maintenance to a person as a design problem.

## 10. Portability

The mechanism is meant to be used in another project, so the boundary between **the engine** and **the
project** is a decision rather than a later refactor.



Every command answers "which project am I in?" from its own working tree, so the copy needs no arguments
and no configuration pointing at itself. **Rule: an engine names no project value** — not a repository, not an
author, not a vocabulary value, not a path — and `tools/check-portability.sh` fails when one appears,
reading the values it forbids from the profile and the per-tool configs so that it cannot become a stale
list. An explicit `--profile <path>` names an override of keys, not a replacement of the document:
`issues_resolve` lays the override's top-level keys over the working tree's own profile, so a profile naming
only `baseBranch` keeps the default `allowedAuthors` and `roles`, while a key the override names replaces the
default value whole. A value is a leak when an engine **names** it: inside a quote, as a `<namespace>/<value>` label, or
as the argument of a flag. A bare word that happens to be a value and stands before another tool's own
option — GitHub's `--state open`, `awk -v` — is not a name: no scan can tell the two apart, and a rule
that fires on both is a rule nobody keeps (measured: the whole status, class, agent, source and prio
vocabulary, 91 values, over 40 engines). The values the profile's `roles` section declares — which value
of a namespace each engine decision means — are forbidden exactly as the namespaces' are, and the one
read-only constant for the authorisation label is asserted as the single exception and printed.

The engine surface is not only `tools/`: the profile's `portableSkills` key names the skills a copy takes with
it, and their documents (`.pi/skills/<name>/SKILL.md`, `REFERENCE.md`) are read exactly as the tool directories
are — so a project value inside a portable skill is a leak the check names with its file and line (issue #1535).

The rows' file inputs are the one thing a second project adapts beside its configuration: the *producer*
(`tools/build-inputs.sh`) knows which paths this project's rows declare and how to derive them from its
own build outputs, and the *fetcher* (`tools/fetch-build-inputs.sh`) knows the name of its build workflow —
and, since the scan is a pipeline of its own, the name of that workflow and of the artifact it publishes too.
The checks' runner, the guards and the registry's `input` fields are unchanged — a row declares the path,
the producer's manifest is what proves that path exists, and the artifact carries the declared tree as it is
declared.

The proof is a **synthetic project** in the repository's fixtures (`tools/tests/fixtures/foreign-project/`) — a
different repository, a different allowlist, a different vocabulary — on which the whole toolchain runs,
and a porting recipe (`PORTING.md`) whose every command is executed by that same check. Distribution is a
copy per project; sharing the engines from one place stays deferred, and it stays cheap precisely because
the profile boundary already exists.

## 11. Where an agent runs

The loop's script owns everything that touches the project's history and its tracker; an agent process
receives a prepared package and produces a change. That boundary already partitions the system, so running
an agent in an isolated environment — a container, a sandbox, another machine — is a **value in the
configuration**, not a rewrite:

```
LOOP_AGENT_CMD   how a child is started          on the host  |  inside an isolated environment
LOOP_AGENT_CMD_<ROLE>[_<CLASS>]   how one role's child, or one class of item's, is started   empty = the key of the
                                                       role the name qualifies (`WORKER_GATE`, `WORKER_TAIL`,
                                                       `WORKER_REWORK` inherit `WORKER`; `REVIEWER_PRE_GATE`
                                                       inherits `REVIEWER`), then `LOOP_AGENT_CMD`; the most
                                                       specific key wins, so a role's own key beats its head's
                                                       class key (issue #821)
LOOP_GATE_CMD    how this project's gate runs    empty for a project with no build
LOOP_CHILD_MAX_SECONDS   the floor under one child's run   2700 s (45 min); a longer child is ended and blocked
LOOP_CHILD_TURNS_MAX_<ROLE>  the turns one child may spend    one key per role (`WORKER`, `WORKER_GATE`,
                                                       `WORKER_TAIL`, `WORKER_REWORK`, `REVIEWER`,
                                                       `REVIEWER_PRE_GATE`), and no value is repeated here: each
                                                       one is stated beside the measurement that set it in the
                                                       table `guidelines/Backlog.recipes.md` §7b carries, and
                                                       `tools/check-doc-values.sh` compares that table with this
                                                       profile and reports `LOOP-CHILD-TURNS-MAX: <role> prose
                                                       <n> config <n>` when the two drift (issue #843); counted as
                                                       the turns that child added to the item's event stream; a
                                                       child that reaches its role's bound is ended, its item is
                                                       recorded `blocked` with mechanism `bound`, and no decision
                                                       label is written (issues #686, #784, #786); `0` = none. A
                                                       value sits at or above the archive's p95 for its role
LOOP_ITEM_CONTEXT_WARN   the context a child's turn costs    90000; one `LOOP-CONTEXT:` line when the child
                                                       crosses it, at which the item's first worker is split and
                                                       continued (issues #760, #856); the value is the split's own
                                                       measurement, not the p75 it was drawn at (#1003), `0` = none
LOOP_ITEM_CONTEXT_MAX    the context that ends a child    200000; the largest `input + cacheRead` a turn reported,
                                                       read while the child runs, `0` = none (issue #760)
LOOP_ITEM_GATE_SECONDS   what one item's gate owes    3900 s (65 min): two gate rounds and the phases beside them
                                                       (issue #663); it never raises a child's cap (issue #1826)
LOOP_QUOTA_CMD   the command that answers whether another item may start    empty = no such check, and the run's
                                                       own conditions are its whole authority (`tools/loop-quota.sh`
                                                       here). It answers for **one provider's** quota, so it is
                                                       switched per run: `run.sh --no-quota` or a set-but-empty
                                                       `LOOP_QUOTA_CMD` in the environment wins over the file (the
                                                       key is a fill-if-unset expansion), and the header names what
                                                       was armed — `quota=off` when nothing was. The reader answers with its exit status — `0` go,
                                                       `3` hold with its reason and `resume-at <epoch>` on stdout,
                                                       anything else "the reading could not be made", which is not a
                                                       refusal. A hold pauses the run and moves its deadline with the
                                                       wait (`state.sh hold`); `LOOP_QUOTA_SESSION_MIN_PERCENT`,
                                                       `LOOP_QUOTA_WEEKLY_MIN_PERCENT` and
                                                       `LOOP_QUOTA_PACING_RESERVE_PERCENT` are the reader's
                                                       thresholds, and `LOOP_QUOTA_POLL_SECONDS` and
                                                       `LOOP_QUOTA_HOLD_MAX_SECONDS` the wait's poll interval and its
                                                       cap (`0` = no cap; guidelines/Backlog.md §7b)
LOOP_WORKER_SKILLS   which of this project's skills the worker is told to use
```

The chain those keys are read from is **answered by the core**, in one call, and not spelt again by each reader:

```
java -cp <classes> LoopCore agent-command --profile <file> --role <role> [--class <class>] --prefix LOOP_AGENT_CMD
→ {"candidates":[…four keys, in the order they are read…],"key":"<the key that fired>","fired":true}
```

The four candidates are the role refined by the item's class, the role, the role's head refined by the class and the
head; the key is `LOOP_AGENT_CMD` when none of them records a value, and `fired` says which of the two happened
(`tools/loop/core/AgentCommand.java`). A reader keeps the name and the call site it already had and asks
for the key, so the order that decides which model a child runs on is a value a case reads rather than one shell
loop's construction.

Five properties make that true, and each is required by another decision anyway: one injectable child
command (I15); git, labels, state and closure on the script's side (§5); a reviewer that needs no write
access, so a read-only mount can later enforce what a prompt enforces today (I9); work needing a **device**
recorded as a verdict rather than attempted inside the environment, because a device is attached to the
host; and evidence landing on the shared tree, so the script archives it.

Running agents in an isolated environment is **not built here**: no sandbox invocation, no image, no secret
registration, no network policy, no dependency on such an environment existing. The wrapper's own tests must
pass on a machine where none of it is installed.

