#!/usr/bin/env bash
# gate-arm.sh — the gate phase's own arm, sourced by the entry the way `worktree-arm.sh` and
# `prescreen-arm.sh` are: the tally this item's gate wrote, and the gate field the record carries.
#
# The gate child itself is `gate.sh`; what lives here is what the *entry* does around that child — it reads
# the tally directory and composes the field, and prints the one `progress gate` site between the two steps.
# It is a file of its own because the entry sources these (issue #1285): `gate.sh` runs its own body, so a
# function appended to it is not callable from the run.
here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
# shellcheck source=tools/loop/lib.sh
source "$here/lib.sh"
# ── the item's gate field (issue #849, lifted by issue #1285) ──────────────────────────────────────────────
#
# The gate's evidence is the tally this item's gate wrote, and one directory holds them: the path the profile
# names (`LOOP_GATE_TALLY_DIR`), which the worker's own start clears and the gate clears once more before its
# first step — so what it holds now is this item's and nothing else. Reading every XML under any `test-results`
# path in the worktree instead counted what stood before the item (measured 2026-11-11: 24 such files, so the
# no-evidence arm below could never fire). The entry keeps the `progress gate` site the phase table names, between
# the reading and the field: that is why the two are two functions and not one.
gate_tally_read() { # <worktree> → sets $gate_tally, $gate_tally_dir, $gate_xmls and $gate_found
  local worktree="${1:-}"
  gate_tally=$(loop_conf_value LOOP_GATE_TALLY_DIR)
  case "$gate_tally" in
    /*) gate_tally_dir="$gate_tally" ;;
    '') gate_tally_dir="" ;;
    *) gate_tally_dir="$worktree/$gate_tally" ;;
  esac
  gate_xmls=""
  if [ -n "$gate_tally_dir" ] && [ -d "$gate_tally_dir" ]; then
    gate_xmls=$(find "$gate_tally_dir" -maxdepth 1 -name '*.xml' 2>/dev/null | head -20)
  fi
  gate_found=$(printf '%s' "$gate_xmls" | grep -c . || true)
  return 0
}

gate_field_of() { # <the child's gate claim> → sets $gate_field
  # The child's claim when it made one, what the run found otherwise, and "skipped" when the project configured no
  # gate at all (a project with no build still runs). An item that claims a tally and left none in that directory
  # carries **no** gate result: the empty field is the fact the caller reads as the gate a caller is owed, while
  # `0 xml` — what a tree-wide count wrote — recorded an item as one that ran a gate and measured nothing.
  local gate_claim="${1:-}"
  if [ -z "${LOOP_GATE_CMD:-}" ]; then
    gate_field="skipped (no gate configured)"
  elif [ -n "$gate_claim" ]; then
    gate_field="$gate_claim"
  elif [ "${gate_found:-0}" -gt 0 ]; then
    gate_field="$gate_found xml"
  else
    gate_field=""
  fi
  return 0
}
