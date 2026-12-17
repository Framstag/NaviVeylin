#!/usr/bin/env bash
# The stopped-step probe (item #948): builds a throwaway repository, starts the real gate over one suite that stops
# itself, and prints the gate's console. The bound is 10 s so the probe is cheap; the stopped line must appear once,
# long before the bound, and the bound must still end the step.
set -u
root=${1:?usage: probe-stopped.sh <root> <engine>}
engine=${2:?usage: probe-stopped.sh <root> <engine>}
d="$root/probe"
rm -rf "$d"
mkdir -p "$d/repo/notes"
cd "$d/repo" || exit 2
git init -q .
git config user.name probe
git config user.email probe@example.invalid
printf 'scaffold\n' > README.md
git add -A >/dev/null 2>&1
git commit -qm 'scaffold' >/dev/null 2>&1
printf 'a note\n' > notes/a.md
git add -A >/dev/null 2>&1
git commit -qm 'a note' >/dev/null 2>&1
base=$(git rev-parse HEAD~1)
cp "$engine/loop.conf" "$d/gate.conf"
{
  printf 'LOOP_GATE_COMPILED_CMD=""\n'
  printf 'LOOP_GATE_COMPILED_PATTERNS=""\n'
  printf 'LOOP_GATE_SUITES="notes/*|bash %s/suite.sh"\n' "$d"
  printf 'LOOP_GATE_TALLY_DIR="%s/tally"\n' "$d"
  printf 'LOOP_GATE_STEP_MAX_SECONDS=10\n'
} >> "$d/gate.conf"
printf 'notes: a case that stops itself\nkill -STOP "$$"\n' > "$d/suite.sh"
LOOP_CONF="$d/gate.conf" bash "$engine/gate.sh" --base "$base" 2>&1
printf 'probe: gate exit=%s\n' "$?"
