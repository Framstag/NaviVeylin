# Let a device the project can answer for be worked by the run

## Why

The shipped requirement sends every item whose remaining evidence needs a device to a device verdict, on the
ground that the run's agent processes may live in an environment the device is not reachable from. That premise
holds for a sandbox and fails for the host this project runs on: `adb devices` answers with an attached phone
emulator, and eight items sat unavailable in the second slot's categories while it did — five of them for the
device alone. Measured 2026-12-24: `prescreen: 0 eligible, 13 excluded`, every exclusion either a device, a hold
or a change the archive had already settled.

The rule is not wrong, it is unqualified. What a project needs is a way to say "this host has a device, and this
slot may drive it", and the answer has to be a probe rather than a label: a device is present per pass or it is
not, and a status label cannot go stale in the same breath.

## What changes

- the profile gains `checks.deviceAttached`, the command that answers the question; its exit status is the answer,
  and its first line is the evidence an item the probe allowed carries;
- the pre-screen asks it before it writes the device verdict, so an item the probe answers is offered like any
  other, and the pre-#1660 behaviour is what a profile that declares nothing keeps;
- the probe is given `LOOP_SLOT`, so a project whose device belongs to one slot answers `no` for the other — two
  runs driving one emulator collide the way two runs working one item did (#135, #707);
- the worker prompt says what such an item's proof is: the device's own screenshot and logcat, and never a wipe,
  a reboot or a reinstall to get a cleaner run.

surface: 1 engine branch over 1 file, 1 profile key, 1 probe script, 1 prompt paragraph, 2 cases added, 1 case
narrowed, 1 mutation record — `tools/look.sh 'device_probe_answers'` prints 3 matches in 1 file.

## What this does not do

It does not decide which items belong on a device: `agent/needs-device` and `status/open-device` keep meaning what
they mean, and an item the probe refuses is excluded exactly as before. It also does not give the run a device
recipe of its own — the recipes stay the project's skills (`device-check`, `pixel-check`).
