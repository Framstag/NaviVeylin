#!/usr/bin/env bash
# check-device-attached.sh — is there a device on this host that a child of the loop can drive?
#
# The engine may not name a device, a serial or a platform tool (the profile carries every project fact), so the loop
# asks this script and reads its exit status: 0 = a device is attached and this slot may use it, anything else = no
# device. The verdict line is quoted into the item's record when the answer is yes.
#
# One device, one slot. Two runs driving one emulator collide the way two runs working one item did (#135, #707): the
# probe is told `LOOP_SLOT` and answers `no` for every slot but the ones this project lets near the device. Measured
# 2026-12-24: the phone AVD answers `adb devices` as `emulator-5554`, and the second slot is the one whose categories
# hold the app items a device check belongs to.
set -u

slot="${LOOP_SLOT:-1}"
# The slots that may take a device item, comma-separated. `2` because slot 1 screens the engine's own categories and
# slot 2 the app's; a project that runs one slot sets this to `1`.
device_slots="${NV_DEVICE_SLOTS:-2}"

case ",${device_slots}," in
  *",${slot},"*) ;;
  *)
    printf 'LOOP-DEVICE-ATTACHED: none — slot %s does not own the device (NV_DEVICE_SLOTS=%s)\n' "$slot" "$device_slots"
    exit 1
    ;;
esac

# The device a slot may drive, by serial kind: `any` accepts an emulator as readily as a handset, because the loop
# measures screenshots and logcat output, and both come from either. `physical` refuses `emulator-*`, for a project
# whose evidence must be a real device. Measured 2026-12-24: this host's emulator answers `adb devices` as
# `emulator-5554  device`, which is a device to `adb` and to the loop.
device_kinds="${NV_DEVICE_KINDS:-any}"

# The tool, not a serial: a project that names a serial would answer `yes` for a device it no longer has.
serial=$(adb devices 2>/dev/null | awk 'NR > 1 && $2 == "device" { print $1; exit }')
if [ -z "$serial" ]; then
  printf 'LOOP-DEVICE-ATTACHED: none — adb reports no attached device\n'
  exit 1
fi

kind=device
case "$serial" in
  emulator-*) kind=emulator ;;
esac
if [ "$device_kinds" = "physical" ] && [ "$kind" = "emulator" ]; then
  printf 'LOOP-DEVICE-ATTACHED: none — only %s answers (NV_DEVICE_KINDS=%s)\n' "$serial" "$device_kinds"
  exit 1
fi

# The surface the device offers, so the profile can decide per item which surface its category needs (#1748).
# `ro.build.characteristics` answers `automotive` on an AAOS image and not on a handset or the phone AVD this host
# keeps, and a read that fails is `unknown`, which serves no item whose category names a surface. The engine never
# reads this word: it compares the token the profile names for a category against the one printed here.
characteristics=$(adb -s "$serial" shell getprop ro.build.characteristics 2>/dev/null | tr -d '\r' | head -1)
case "$characteristics" in
  *automotive*) surface=automotive ;;
  '') surface=unknown ;;
  *) surface=phone ;;
esac

printf 'LOOP-DEVICE-ATTACHED: attached serial=%s kind=%s surface=%s\n' "$serial" "$kind" "$surface"
exit 0
