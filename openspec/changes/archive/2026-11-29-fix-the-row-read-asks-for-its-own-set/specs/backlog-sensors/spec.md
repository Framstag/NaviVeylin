# Spec Delta — backlog-sensors

## ADDED Requirements

### Requirement: The row's own read asks for its own set

Every read a check row is decided on SHALL be taken over the set the row's own label selects: the label's count plus one SHALL be the window, the same label SHALL scope the list, and a read that comes back as full as its window SHALL be refused with `issue-set-uncovered`, naming the counted set it could not cover, rather than reported as the row's set. The label SHALL remain the whole of the row's selection, so the window narrows what the read can reach and never what the row owns.

#### Scenario: A row's condition list reaches an item older than the newest page

- **WHEN** the tracker holds 401 items and the only item carrying a row's label is the oldest of them
- **THEN** the row's condition list returns that item and the fingerprint lookup over it finds the item's own record —
  cases `lib#theRowReadCoversTheWholeSet` and `lib#theRowsItemsAreNotOnlyTheNewestPage`

#### Scenario: A row's read that cannot cover its counted set is refused

- **WHEN** the row's labelled set is counted and the read comes back as full as the window it asked for
- **THEN** the read exits with the `issue-set-uncovered` refusal, names the row's own counted set rather than the
  tracker's, and returns no set — case `lib#theRowsItemsAreNotOnlyTheNewestPage`

## REMOVED Requirements

### Requirement: The row's own read covers the whole tracker

**Reason**: Replaced by "The row's own read asks for its own set". The requirement was added by `#1091`, when the
defect was a fixed window: it ruled that the row's read be sized by the tracker's own count, and that widening the read
must not widen the row's ownership. Widening was the right repair for a constant and the wrong resting point — the
row's selection is a label, so a window over the tracker is a read of every issue, comments included, taken once per
row on every scheduled run (775 items against a registry of 20 rows, measured 2026-11-29), and its refusal names a set
the row never asked for. The rule that survives is the second half of it: the label is the whole of the row's
selection.

**Migration**: Nothing in the tree needs migrating — the requirement constrains `sensors_issues_of_row` and the two
helpers it counts through, and both are rewritten by this change. Every scenario of the removed requirement is carried
over: an item older than the newest page is still reached, and a read that fills its window is still refused. What
changes is the set each is stated over — the row's counted set instead of the tracker's — and the case carrying them
grows a second name, `lib#theRowsItemsAreNotOnlyTheNewestPage`, whose refusal assertion reads the row's count (`1`)
where the tracker's (`401`) stood.
