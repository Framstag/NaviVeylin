# Design — the device probe names the surface it found

- LOOP-ROUTE: guidelines/BacklogTooling.md §11

## Root cause

`tools/check-device-attached.sh:41` derived `kind` from the serial alone (`emulator-*` → `emulator`, else
`device`) and line 60 printed `serial=<s> kind=<k>`; the pre-screen's device branch
(`tools/loop/prescreen.sh:657`) read that line for its exit status and the item's labels alone. So the probe's
answer meant *a device is present*, never *a device of the surface this item needs is present*, and a phone AVD
answered for a `category/car` item (issue #1748).

## The single fix

Four edits, one chain:

1. `tools/check-device-attached.sh:52` reads `adb -s "$serial" shell getprop ro.build.characteristics` and maps it
   to `surface=automotive` when it contains `automotive`, `surface=phone` for any other non-empty answer, and
   `surface=unknown` when the read returns nothing.
2. `tools/tooling.json:14` gains `deviceSurfaces.byCategory`, this project's `car → automotive`; a category absent
   from it needs no particular surface.
3. `tools/loop/prescreen.sh:137` reads that map into `device_surfaces`, `:199` keeps the `surface=` token from the
   probe's first line in `device_probe_surface`, and `:204`'s `device_surface_serves` asks whether every category
   the item carries that the profile ties to a surface is served by the token.
4. `tools/loop/prescreen.sh:657` requires `device_surface_serves "$labels"` in the branch that makes a device item
   workable, so an item whose surface the answer does not serve keeps its device verdict.

## Blast radius

Two engine files (`tools/check-device-attached.sh`, `tools/loop/prescreen.sh`), one profile file
(`tools/tooling.json`), the case and its index row, the new `device-surface` fixture and the `1748.1` mutation
record. No compiled file, no guideline section, no other change. A profile that names no `deviceSurfaces` keeps
today's behaviour exactly: `device_surfaces` is `{}`, `device_surface_serves` sees no wanted surface and answers
true.

## Rollback

Revert the six files. The only stateful surface is the profile key: removing `deviceSurfaces.byCategory` restores
presence-alone answering for every category, and an old probe that prints no `surface=` is read as serving every
category (an empty token is never in the wanted set).

## Alternatives the evidence eliminated

- **Booting the automotive AVD instead of comparing surfaces.** It makes this host able to work car items but does
  not stop the probe answering `yes` on a phone-only host, which is the mechanism (issue #1748, "Not the fix").
- **Deriving the surface from the AVD name or the serial.** The engine may not name a project value, and a serial is
  a project value; the surface must come from the device itself.
- **A second profile key per category.** `deviceSurfaces.byCategory` is the one key that names the surface an item's
  category needs; a second key would be the same map in two places.

## Open decisions

none
