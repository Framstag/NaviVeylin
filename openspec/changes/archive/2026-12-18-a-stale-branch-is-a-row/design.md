# Design — a stale branch is a row

## The shape, in one paragraph

One reader walks the branches the run keeps and, for each, answers four questions — how old is it, which item does it
name, is that item still open, does the base already carry its patch — and files one issue per stale branch, closing it
when the branch is gone or its patch has landed.

## Decisions

### D1 — one issue per branch, and the cost stated

The row's subject is the branch and the action is per branch: land it or delete it. A census issue would be one act for
a list of forty decisions, which is the shape this project has learned to avoid (a report line nobody acts on). The
first iteration therefore files **up to one issue per stale branch** — measured today: 26 remote branches, 14
`fix/issue-*` — and each is a person's to process, because a sensor-filed issue carries no authorisation label.

### D2 — the sensor reports; the writer keeps writing

`worktree.sh prune-landed` removes a landed branch and releases the tree; the sensor never deletes a branch. A reader
that also deleted would be the second writer over the same refs, and the first to be wrong when its reading is stale.

### D3 — the row closes without a person

A branch that is gone, or whose patch the base now carries (`loop_unlanded_commits`, the same reading `prune-landed`
takes), closes the row it filed. The `lifecycle: file` row's identity is the branch, so the closure is the sensor's own
and no one has to remember it.

### D4 — a branch naming no item is still a row

`loop/leftover/issue-…` and a hand branch parse differently from `fix/issue-<N>-…`. A branch with no parseable number is
filed naming that fact; it is not skipped, because a branch nobody can attribute is exactly the one worth reading.

### D5 — the bound is a recorded figure

The age bound lives in the registry beside the row, with the measurement that chose it (the median age of a landed
branch's ref, and the age at which a kept branch has never been the one that landed). A project that keeps work longer
raises the figure in one line.

## Alternatives eliminated

- **Fold it into `pr-conflicts`.** That condition's subject is an open request; most kept branches have none, and a
  branch is not a request.
- **Let `prune-landed` report it.** It already does — into a log line at a run's exit — and that is the state the item
  measured: a number nothing reads twice.
- **A census issue.** It compresses forty decisions into one row nobody can act on in one step.

## Risks and their bounds

- **A first iteration that files forty issues** is forty person-acts; that is D1's cost, stated, and it falls to one per
  branch afterwards.
- **A branch deleted and recreated at the same name** is the same identity to the fingerprint, which is intended: it is
  the same ref and the same item.
- **An unread tracker** (the item's state cannot be asked) is a row that says so rather than a row that guesses, the
  same rule `pr-conflicts` follows for an unread list.

## Open decisions

none
