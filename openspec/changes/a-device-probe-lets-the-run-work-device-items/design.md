# Design — the device probe

## Open decisions

none

## Decisions taken

**The answer is a command's exit status, not a label.** A device is attached or it is not, and that changes
between passes: the emulator that answered at 12:45 was started by hand. `checks.deviceAttached` is read from the
profile on every pre-screen, and the engine reads nothing but the status — the same shape `checks.changeReady`
already has, one file down.

**The probe, not the engine, decides which slot owns the device.** The engine may not name a slot any more than it
may name a serial, so the probe is told `LOOP_SLOT` and answers `no` for a slot this project keeps away from the
device. `tools/check-device-attached.sh` answers `yes` for slot 2 only, because slot 2 is the one whose categories
hold the app items a device check belongs to. A project that runs one slot sets `NV_DEVICE_SLOTS=1`.

**A missing probe is a refusal, not an error.** An empty key, a path that is not there, or a probe that exits
non-zero all leave the previous rule: the item is a device verdict and no child is spent on it. That is the
compatibility promise — a profile that declares nothing behaves exactly as it did before #1660 — and it is what
the narrowed `prescreen#deviceItemIsAVerdictNotWork` now asserts by deleting the key.

## What the run does with such an item

The pre-screen's verdict stays the queued one, and the probe's line becomes the record's evidence, so the item's
file names `serial=emulator-5554` beside the verdict. The worker's paragraph says the proof is the device's: a
screenshot and a logcat from the flow, taken by the recipe the project's `device-check` skill holds. Nothing in
the engine drives the device, and nothing in the engine judges a screenshot.

## Risks

- **Two slots, one emulator.** Answered by the probe's `LOOP_SLOT` term rather than by a second key, and the case
  `prescreen#aDeviceTheProbeRefusesStaysAVerdict` measures the refusing half of it.
- **A device that is up but wedged.** The probe cannot tell a booted emulator from a working one; the item's pass
  pays for that, and its failure is the run's ordinary cut, not a new class.
- **An item that should have been a device verdict, worked on the host anyway.** The verdict is the project's
  judgement about an item; the probe answers only whether hardware is available, so a project that sets the key
  is saying it wants those items worked when hardware is there.
