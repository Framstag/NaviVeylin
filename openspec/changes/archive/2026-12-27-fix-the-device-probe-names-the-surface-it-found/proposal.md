# Proposal — the device probe names the surface it found

- LOOP-ROUTE: guidelines/BacklogTooling.md §11

## Why

**Root cause.** `tools/check-device-attached.sh:60` printed only `serial=<s> kind=<k>`, and the pre-screen's device
branch (`tools/loop/prescreen.sh:657`) accepted that answer on its exit status alone, so one attached device was a
device for every category. A phone AVD therefore answered for a `category/car` item and the child spent a cycle
before skipping `needs-device` — `#40` skipped after 177 s on 2026-12-26, issue #1748.

**Evidence, verified against the tree (issue #1748).** On base `62e2245b26cfb2d3d14979b5ff576366971a45a7`, the red
case `prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork` fails with `loop-selftest: 1 of 1 cases failed` — XML
`tests="1" failures="1"` (`2026-12-27T02:08:17Z`), kept at `evidence/red-on-HEAD.log` and `evidence/red-on-HEAD.xml`,
produced by `evidence/device-surface-probe.sh`. The reproduction is one command:
`bash evidence/device-surface-probe.sh --root . --out /dev/stdout` on the base, and the same command on this tree
returns `tests="1" failures="0"`.

**Owning capability and guideline.** `openspec/specs/agent-issue-loop/spec.md` requirement "Running an agent
elsewhere is a configuration, not a rewrite" owns the device verdict and its "Work needing a device stays on the
host" scenario; `guidelines/BacklogTooling.md` section 11 carries the property the fix refines
(`guidelines/BacklogTooling.md:235`). The section states that device work is a verdict and never in-environment work;
the surface is the surface a device *offers*, so the fix refines the engine's reading of the probe, not the
property, and the section owes no text edit.

**Surface counted before the plan.** surface: 1 case added, 1 case-index row added, 1 fixture added, 1 profile key
added, 2 engine files edited, 1 mutation record added — `tools/look.sh 'device_surface_serves|deviceSurfaces'
--path tools` (4 matches in 2 files), `tools/look.sh 'aDeviceWithoutTheItemsSurfaceIsNoWork' --path tools`
(3 matches in 2 files).

**The single fix.** The probe reports the surface it found as `surface=<token>` on its own line; the profile names,
per category, the surface that category's items need (`deviceSurfaces.byCategory`); and the pre-screen offers a
device item only when the reported surface serves every category the item carries.

## What Changes

- `tools/check-device-attached.sh` — read `ro.build.characteristics` and print `surface=automotive|phone|unknown`;
  a read that returns nothing is `unknown`, which serves no category the profile ties to a surface.
- `tools/tooling.json` — the `deviceSurfaces.byCategory` key, `car → automotive`; a category absent from it needs
  no particular surface.
- `tools/loop/prescreen.sh` — read `deviceSurfaces.byCategory`, keep the `surface=` token the probe printed, and
  require `device_surface_serves` before a device answer makes an item workable.
- `tools/loop/tests/cases/prescreen.sh`, `tools/loop/tests/loop-case-index.sh` — the case
  `prescreen#aDeviceWithoutTheItemsSurfaceIsNoWork` and its index row.
- `tools/loop/tests/fixtures/scenarios/device-surface/issues.json` — the two-item fixture the case drives.
- `tools/loop/tests/loop-mutations.sh` — the `1748.1` mutation record for the new invariant.

## Impact

Additive and compatible. No compiled file changes, so no build is owed and the change is verified by the loop's own
shell suite. The profile gains one optional key; a profile that omits it — or a probe written before the key, which
prints no `surface=` — keeps serving every item it served before. Rollback is the revert of the six files and the
one key. The previous specification touched is `agent-issue-loop`'s "Running an agent elsewhere is a configuration,
not a rewrite"; the change adds a requirement that refines its device verdict without rewriting it.
