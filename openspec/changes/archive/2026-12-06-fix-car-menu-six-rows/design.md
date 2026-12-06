# Design — the starred entry moves into the group level's sequence

## D1 — The entry is the sequence's first row, not a header

`FavoritesScreenMapper.page(levelRows(), capacity, page)` partitions one ordered list; a header built
outside it would appear on page 0 and vanish on page 2 and later, which loses the only affordance to the
starred level on a short host. So `levelRows()` prepends `LevelRow.Starred(starredOrder.size)` to the
group rows and the entry pages like any other row. Rejected: a fixed header above the list (lost past
page 0), and the `ItemList` header slot (the header row is the screen's title and back action).

## D2 — The row's wording is the group row's wording

`groupRow` shows `plurals/favorite_count`; `starredRow` uses the same plural so a host that renders
"3 favorites" for a group renders the same for the starred level, and the phone's group card stays the
one wording both surfaces copy. The title is `R.string.starred_favorites`, which is the starred level's
own title, so the entry names the destination rather than paraphrasing it.

## D3 — The push goes through `armScreenPush`

Every menu push already does (spec: `car-host-fault-isolation` — no fault escapes the host path). The new
row keeps that shape: a failing push is a logged no-op, and the click handler does not construct the
screen on the host's answering path.

## D4 — The menu keeps six rows rather than asking the host for a capacity

The menu's capacity read is #1112's work (`fix-car-menu-row-capacity`), and this change does not touch it:
with the starred row gone the menu is exactly its six destinations, and the degraded notice is still added
on top in the `mapUnavailable` state. Landing #1111 first makes #1112's menu sequence a single constant
list, which is what its mapper partitions; landing #1112 first leaves this change a one-row deletion.

## Falsification

1. Re-add the starred row to `buildMenuContent` → `theMenuCarriesSixRowsWithNoStarredEntry` red with
   `expected:<6> but was:<7>`; restore byte-for-byte (`sha256` recorded), green.
2. Drop the prepend from `levelRows()` → `theGroupLevelCarriesTheStarredEntryFirst` red with
   `expected:<[Starred favorites, Group1, Group2]> but was:<[Group1, Group2]>` and
   `theStarredEntryIsPartitionedWithTheGroups` red with `expected:<[Starred favorites, More (2)]> but
   was:<[Group1, More (1)]>`; restore byte-for-byte, green.

## Risks

- A host that shows a single row now shows the starred entry alone on page 0; the groups are behind the
  page row, which is the same loss any paged level has and is covered by the partition case.
- While nothing is starred the level has no new row, so the empty state's ordering
  (`favoritesData.isEmpty() && starredOrder.isEmpty()`) is unchanged.