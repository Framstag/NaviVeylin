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
# shellcheck source=tools/loop/evidence.sh
source "$here/evidence.sh"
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

# ── the refusal a red tally earns (issues #811, #853, #861; lifted by issue #1188) ──────────────────────────
#
# The silence over a red gate is refused here, at the one moment before the branch is merged and the item is
# closed on the tracker: an item whose tally carries a non-zero `failures=` or `errors=` and whose child recorded
# no waiver is blocked, rather than closed, because the close would fail the state write after the tracker was
# already told. Which tree fails the case the red tally names (issue #853) is taken first, since #861: `flaked`
# is the one answer that stands in the waiver clause place, so the refusal is the line that reads it.
#
# The same refusal has a reverse side (issue #811): a clause written beside a tally that *passed*, or a suite
# named with no clause, comes from the child report and would fail the closed arm write — after the tracker was
# closed — so both are dropped here, where the outcome is still the run to decide.
gate_red_refusal() { # <gate field> <tally dir> <worktree> <base> <outcome> <waived> <waived suite>
  # → sets $gate_attribution, $attribution_args, $gate_waived and $gate_waived_suite, and blocks the item when
  #   a red tally carries no clause and no `flaked` answer to stand in its place.
  # `outcome` is not `local`: `block` assigns it (and `blocked_reason`), and a local here would take that assignment
  # into the function's own scope so the entry's outcome stayed `closed` — measured on this very lift, where the item
t  # closed over a red tally instead of being blocked.
  local gate_field="${1:-}" gate_tally_dir="${2:-}" worktree="${3:-}" base="${4:-}"
  local want_outcome="${5:-}"
  gate_waived="${6:-}"
  gate_waived_suite="${7:-}"
  gate_attribution=""
  [ "$(gate_tally_state "$gate_field")" = red ] &&
    gate_attribution=$(attribute_red_gate "$gate_field" "$gate_tally_dir" "$worktree" "$base")
  attribution_args=()
  [ -z "$gate_attribution" ] || attribution_args+=(--gate-attribution "$gate_attribution")
  if [ "$want_outcome" = "closed" ] && [ "$(gate_tally_state "$gate_field")" = red ] && [ -z "$gate_waived" ] \
    && [ "$gate_attribution" != "flaked" ]; then
    block refused "the gate did not pass ($gate_field) and the close records no waiver — LOOP-GATE-WAIVED is the one clause that stands in its place, and a tally the child recorded no waiver for is refused rather than defaulted"
  fi
  if [ -n "$gate_waived" ] && [ "$(gate_tally_state "$gate_field")" = green ]; then
    gate_waived=""
    gate_waived_suite=""
  fi
  if [ -n "$gate_waived_suite" ] && [ -z "$gate_waived" ]; then gate_waived_suite=""; fi
  return 0
}
