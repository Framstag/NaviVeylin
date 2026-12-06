# Proposal — the car map menu carries six rows

## Why

`MapTemplateFactory.buildMenuContent` carries seven rows: free driving, **starred favorites**, all
favorites, POI search, search history, diagnostics, about. The starred row is a second entry point to a
level the all-favourites group level already reaches: the group level is one tap away and the starred
level keeps its own screen, its own stored order and its own hint (issue #1111).

So the menu spends one of its rows on nothing, and the entry it spends it on pages nowhere: the menu is
a fixed list, so unlike every other car list it cannot carry the starred entry to a second page.

## What changes

- `LevelRow` gains a `Starred` kind; `levelRows()` prepends it to the all-favourites group level while
  the stored starred order is non-empty, inside the same ordered sequence `FavoritesScreenMapper.page`
  already partitions at the host's capacity. The starred level's row therefore pages with the groups
  and is reached in one tap from the group level.
- `rowFor` renders it: the starred wording, the count under `plurals/favorite_count` (the group row's
  wording, so the two levels stay at parity by construction), and a tap that pushes
  `FavoritesScreen(starredOnly = true)` through `armScreenPush`.
- `MapTemplateFactory.buildMenuContent` loses the row and the `onStarredFavorites` parameter;
  `MapScreen` loses the wiring. The menu carries six rows, one per destination it opens.

## What does not change

- The starred level itself: same screen, same stored order, same hint, same selection behaviour.
- The capacity read and the overflow page: that is the sibling item #1112 and its change
  `fix-car-menu-row-capacity`. The two land in either order; this one adds no host query.
- The degraded notice: still an entry added on top of the menu (`mapUnavailable`).

## Red cases this change owes

- `auto: MapTemplateFactoryTest.theMenuCarriesSixRowsWithNoStarredEntry` — six rows, every one
  clickable, none of them the starred wording; rewrites `menuHasSevenClickableRowsInOrder`.
- `auto: FavoritesScreenTest.theGroupLevelCarriesTheStarredEntryFirst` — the entry leads the level with
  its count.
- `auto: FavoritesScreenTest.noStarredEntryWhileNothingIsStarred` — no row while nothing is starred.
- `auto: FavoritesScreenTest.theStarredEntryOpensTheStarredLevel` — the tap pushes the starred level.
- `auto: FavoritesScreenTest.theStarredEntryIsPartitionedWithTheGroups` — at a capacity of one the entry
  is page 0's row and the groups follow behind the page row, so a later page still reaches them.