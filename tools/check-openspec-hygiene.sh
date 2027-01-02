#!/usr/bin/env bash
# check-openspec-hygiene.sh — the eight silent-failure classes of the OpenSpec artifacts, in one script so
# that the pipeline's step and the self-test that mutates each of them run the same code.
#
# All eight are silent in the OpenSpec CLI: the command exits 0 and the artifact is wrong.
#
#   1. a `tasks.md` whose items are bare `1. [x]` lines — the task parser only reads `- [x]` / `- [ ]`, so
#      the change reports `completedTasks: 0, totalTasks: 0, status: "no-tasks"` while `openspec status`
#      simultaneously reports `isPlanningComplete: true`. A change can look stalled, or finished, with no
#      diagnostic (issue #45, TODO.md §17).
#   2. an `operations.*.guidance` list entry containing `: ` that is not quoted — it parses as a YAML
#      mapping, the array fails the array-of-strings check and the CLI drops that operation's whole
#      guidance behind a single warning (it hid the `apply` guidance until 2026-10-04).
#   3. a capability spec whose `## Purpose` is still the sentence `openspec archive` writes for a
#      capability it creates — `openspec validate <id> --type spec` only warns and exits 0, and no delta
#      can repair it, so nothing else would ever report it.
#      The pass is a `find` over `openspec/specs/` because capability specs sit one level deeper as well
#      (`auto/*`, `share/*`) and a flat glob cannot see them.
#   4. a relocation record whose `owner:` line cites a directory listing — a glob such as
#      `.pi/skills/*/SKILL.md` — in place of the owners the removed block named. The record's claim then
#      holds for a set its reader cannot identify, and nothing reports it (issue #732).
#      Only the open changes are read: an archived record is history, and it is neither inspected nor
#      rewritten here. A citation inside a fenced block is a quotation, not a citation.
#   5. two open changes that name one issue (issue #931). Nothing in the tree states the relation *this
#      change is the change for issue #N* — the directory name says it sometimes and mostly does not — so
#      two sessions wrote a change for one item in one afternoon. The second archive replaced the
#      requirement the first modified, and the first then failed `openspec validate --strict` with no
#      sign of why: the CLI refuses only the directory lucky enough to be attempted second. A change
#      declares the item in `x-issue:` of its own `.openspec.yaml` — the `x-` prefix is the CLI's own
#      form for tool metadata, because a bare key is a WARNING that `--strict` counts as a failure —
#      `none` when no item is owed, and a `fix-issue-<N>-` name supplies the number for a directory
#      written before the field existed. A directory that holds no file at all is not an open change: it is
#      skipped and named in one line, because a husk is neither a change nor a refusal (issue #1414).
#   6. a `config.yaml` `context:` block that restates the project's facts instead of pointing at `AGENTS.md`.
#      The CLI injects the block verbatim into `openspec instructions <artifact|apply|archive> --change <name>
#      --json` (`.context`), and nothing compares the two copies — so the copy drifts silently, as it did:
#      the block's `Guidelines:` line priced whole-document reads at figures `AGENTS.md`'s split measurement
#      no longer gives. The facts have one owner (`AGENTS.md`, loaded for every session), so the block is
#      read as a pointer: it must name `AGENTS.md` and stay at most three lines. Absent, it is not a finding.
#   7. a shipped spec requirement whose body is longer than the 500 characters `AGENTS.md` allows. The rule says
#      the bound is read "on the shipped spec after archive", but only the `## Purpose` class above opens
#      `openspec/specs/`, and the validator's own finding is a WARNING a `MODIFIED` block never meets while it is
#      a delta — so a `MODIFIED` block archives text that no pass measures, and each such archive can lengthen
#      it in silence (issue #1235). The count is read against a ratchet baseline that only shrinks, the shape
#      `guidelines/Structure.md` §4 gives the structure ratchet: a requirement at or under the bound is not
#      counted, a count above the baseline names every over-long requirement as `path:index (N characters)`, and
#      the count is printed on every run so a corpus that shrinks is visible before anyone lowers the baseline.
#      No baseline file reads as `0`, so a tree with no recorded baseline refuses every over-long requirement.
#   8. a Git conflict marker left in a scanned file (issue #1912). A marker line is not any artifact's content:
#      every check reads a property, and a marker line has none of them, so a tree that still carried three of
#      them inside a shipped capability spec passed every gate. The class reads every tracked file, plus the
#      untracked ones git would carry, so a marker in a delta is named with its file and line before it is
#      committed; outside a repository (the self-test's fixtures) it reads the plain tree. The pass refuses the
#      marker and names each `path:line`, because the marker has no property to report and the file and line are
#      what its resolver needs.
#
# Usage: tools/check-openspec-hygiene.sh [--root <dir>]
# Exit:  0 every artifact is consistent; 1 findings (each printed as a GitHub `::error` annotation);
#        2 usage, or a root that carries no `openspec/`.
set -uo pipefail

# The day the `x-issue:` field became a requirement: the rule landed with `c7de199f`, and a change directory
# written before it was required has no field to carry. One constant, because the fifth class's refusal and its
# report of the era before it have to name the same day (issue #999).
issue_field_required_since=2026-11-19

root=""
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: %s needs a value\n' "$(basename -- "$0")" "$1" >&2; exit 2; }; root="${2:-}"; shift 2 ;;
    -h|--help) sed -n '2,42p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) echo "$(basename -- "$0"): unknown argument '$1'" >&2; exit 2 ;;
  esac
done
[ -n "$root" ] || root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[ -d "$root/openspec" ] || { echo "$(basename -- "$0"): no $root/openspec" >&2; exit 2; }

fail=0
changes=0

for f in "$root"/openspec/changes/*/tasks.md; do
  [ -e "$f" ] || continue
  changes=$((changes + 1))
  rel="${f#"$root"/}"
  if ! grep -qE '^- \[[ x]\]' "$f"; then
    echo "::error file=$rel::no '- [x]' / '- [ ]' task markers — the parser reports 0 tasks"
    fail=1
  fi
  if grep -qE '^[0-9]+\. \[[ x]\]' "$f"; then
    echo "::error file=$rel::bare numbered task marker — use '- [x] N.M' under a '## N.' heading"
    fail=1
  fi
done

config="$root/openspec/config.yaml"
if [ -f "$config" ]; then
  bad=$(awk '/^  (apply|archive):/{inop=1;next} /^  [a-z-]+:/{inop=0} inop && /^      - /{ line=$0; sub(/^      - /,"",line); if (line !~ /^"/ && line ~ /: /) print line }' "$config")
  if [ -n "$bad" ]; then
    echo "::error file=openspec/config.yaml::unquoted guidance entry containing ': ' (parses as a mapping; the operation's guidance is dropped)"
    printf '%s\n' "$bad"
    fail=1
  fi
fi

# 4. a relocation record that cites its owners as a directory listing (issue #732). The glob is the form a
# listing takes, and it stands in for the set the removed block named, so a reader cannot check the claim for
# that set — the owner lines are read, the archived changes are not, and a citation inside a fenced block is a
# quotation rather than a citation, exactly as `tools/check-doc-routes.sh` reads a quoted section reference.
owner_offenders=""
for change_dir in "$root"/openspec/changes/*/; do
  [ -d "$change_dir" ] || continue
  [ "$(basename "$change_dir")" = "archive" ] && continue
  found=$(find "$change_dir" -type f \( -name '*.md' -o -name '*.txt' \) -exec awk '
    FNR == 1 { fence = 0 }
    /^[[:space:]]*(```|~~~)/ { fence = !fence; next }
    !fence && /^[[:space:]]*owners?:/ && /\*/ { printf "%s:%d\n", FILENAME, FNR }' {} + 2>/dev/null)
  [ -n "$found" ] && owner_offenders="$owner_offenders$found"$'\n'
done
if [ -n "$(printf '%s' "$owner_offenders" | tr -d '[:space:]')" ]; then
  echo "::error::a relocation record cites its owners as a directory listing — name the owners the removed block named, one path per owner, so a reader can check the claim for the set it is about"
  printf '%s' "$owner_offenders" | sed '/^$/d; s|^'"$root"'/||'
  fail=1
fi

# 5. two open changes that name one issue (issue #931). The field is read from the change's own `.openspec.yaml`,
# never from the directory name and never from the proposal's prose: a name carries the change's claim and the
# prose says what its author chose to say. `none` is a declaration — a change that answers no item — and a
# `fix-issue-<N>-` name supplies the number for a directory written before the field existed, and a directory
# whose own `created:` states a day before `2026-11-19` was written in the era before the field was required, so
# it is reported with the date the check read rather than refused (issue #999).
issue_rows=""
era_rows=""
issue_bad=0
for change_dir in "$root"/openspec/changes/*/; do
  [ -d "$change_dir" ] || continue
  change_name=$(basename "$change_dir")
  [ "$change_name" = "archive" ] && continue
  change_rel="openspec/changes/$change_name"
  # A directory that holds no file at all is a husk, not an open change (issue #1414): its files are untracked,
  # so git neither notices nor restores them, and reading it as a change refuses a tree whose changes are all
  # healthy. Name it once, because a directory that once held a change is still worth a reader's attention.
  if [ -z "$(find "$change_dir" -type f -print -quit 2>/dev/null)" ]; then
    echo "Skipped openspec/changes/$change_name: the directory holds no file, so it is not an open change."
    continue
  fi
  change_issue=""
  change_created=""
  if [ -f "$change_dir.openspec.yaml" ]; then
    change_issue=$(sed -n 's/^x-issue:[[:space:]]*//p' "$change_dir.openspec.yaml" | head -1 | tr -d "\"' \t")
    change_created=$(sed -n 's/^created:[[:space:]]*//p' "$change_dir.openspec.yaml" | head -1 | tr -d "\"' \t")
  fi
  if [ -z "$change_issue" ]; then
    if printf '%s' "$change_name" | grep -qE '^fix-issue-[0-9]+-'; then
      change_issue=$(printf '%s' "$change_name" | sed -E 's/^fix-issue-([0-9]+)-.*/\1/')
    elif [ -n "$change_created" ] && [ "$change_created" \< "$issue_field_required_since" ]; then
      era_rows="$era_rows$change_rel=$change_created, "
      continue
    else
      echo "::error file=$change_rel/.openspec.yaml::no 'x-issue:' field and no 'fix-issue-<N>-' name — nothing in the tree says which item this change answers, so a second change for that item is caught only by the archive that makes this one unarchivable; write 'x-issue: <number>', or 'x-issue: none' when no item is owed"
      issue_bad=1
      fail=1
      continue
    fi
  fi
  issue_rows="$issue_rows$change_issue"$'\t'"$change_rel"$'\n'
done
for claimed in $(printf '%s' "$issue_rows" | cut -f1 | sort -u); do
  [ "$claimed" = "none" ] && continue
  claimer_count=$(printf '%s' "$issue_rows" | awk -F'\t' -v n="$claimed" '$1 == n' | wc -l)
  [ "$claimer_count" -ge 2 ] || continue
  claimers=$(printf '%s' "$issue_rows" | awk -F'\t' -v n="$claimed" '$1 == n { printf "%s%s", sep, $2; sep = ", " }')
  echo "::error::$claimers name one issue (#$claimed) — two open changes describe one item, and the archive of the second replaces the requirement the first modified, so the first then fails 'openspec validate --strict' with no sign of why; work one item in one change, and declare 'x-issue: none' for a change that answers no item"
  issue_bad=1
  fail=1
done
if [ "$issue_bad" -eq 0 ]; then
  echo "Every open change names its issue: $(printf '%s' "$issue_rows" | awk -F'\t' '$2 != "" { printf "%s%s=%s", sep, $2, ($1 == "none" ? "none" : "#" $1); sep = ", " }')."
fi
if [ -n "$era_rows" ]; then
  echo "Written before the field was required (created before $issue_field_required_since), reported rather than refused: ${era_rows%, }."
fi

# 6. a `context:` block that restates the project's facts rather than pointing at `AGENTS.md`. The block is
# injected verbatim into `openspec instructions <artifact|apply|archive> --change <name> --json`, nothing
# compares it with the file that owns the facts, and the copy drifted (its `Guidelines:` line priced
# whole-document reads at figures `AGENTS.md`'s split measurement no longer gives). A pointer names
# `AGENTS.md` and fits in three lines; a copy of the stack, the modules and the constraints cannot.
if [ -f "$config" ]; then
  ctx_state=$(awk '
    /^context:[[:space:]]*[|>]/ { inctx = 1; next }
    inctx && /^[^[:space:]#]/ { inctx = 0 }
    inctx { line = $0; sub(/[[:space:]]+$/, "", line); if (line != "") { n++; body = body line "\n" } }
    END { if (n > 3) printf "lines=%d", n; else if (n > 0 && body !~ /AGENTS\.md/) printf "unnamed" }
  ' "$config")
  case "$ctx_state" in
    "") ;;
    unnamed) echo "::error file=openspec/config.yaml::the 'context:' block does not name AGENTS.md — it is a pointer to the project's facts, not a copy of them"; fail=1 ;;
    *) echo "::error file=openspec/config.yaml::the 'context:' block is ${ctx_state#lines=} lines — the project's facts have one owner (AGENTS.md, loaded every session) and a copy here drifts; leave a pointer of at most three lines that names AGENTS.md"; fail=1 ;;
  esac
fi

spec_bad=$(find "$root/openspec/specs" -name spec.md -exec awk '/^## Purpose/{inp=1;next} inp&&/^## /{inp=0} inp&&/TBD - created by archiving/{printf "%s:%d\n", FILENAME, FNR}' {} + 2>/dev/null)
if [ -n "$spec_bad" ]; then
  echo "::error::a capability spec's '## Purpose' is still the archive placeholder — write what the capability is for (a delta's Purpose is read only when the capability is created)"
  printf '%s\n' "$spec_bad" | sed "s|^$root/||"
  fail=1
else
  # The sentence the requirement names (`documentation-ownership` — "A capability spec states what the
  # capability is for"), printed whether or not the other two classes found something: it reports this pass,
  # and the classes below report their own.
  echo "Every capability spec states its Purpose."
fi

# 7. a shipped spec requirement longer than the bound `AGENTS.md` states (issue #1235). A body is the text
# between a `### Requirement:` heading and the next heading, stripped of surrounding whitespace; its length is
# that text's characters, a line break counting one — the measure `openspec validate --specs` reports, so the
# index printed beside the path is the one its `requirements[n]` warning names. The count of over-long bodies is
# read against a baseline that only shrinks, and the count is printed on every run.
spec_long=$(find "$root/openspec/specs" -name spec.md -exec awk '
  function flush(  t) {
    t = body; sub(/^[[:space:]]+/, "", t); sub(/[[:space:]]+$/, "", t)
    if (length(t) > 500) printf "%s:%d %d\n", FILENAME, req - 1, length(t)
  }
  FNR == 1 { req = 0; body = "" }
  /^### Requirement:/ {
    if (req > 0) flush()
    req++; body = ""; inbody = 1; next
  }
  /^#{2,4} / { inbody = 0 }
  inbody { body = (body == "" ? "" : body "\n") $0 }
  END { if (req > 0) flush() }
' {} \; 2>/dev/null)
spec_over=$(printf '%s\n' "$spec_long" | awk 'NF { n++ } END { printf "%d", n + 0 }')
spec_baseline=0
spec_baseline_file="$root/architecture/openspec-requirement-bound.baseline"
if [ -f "$spec_baseline_file" ]; then
  spec_baseline=$(awk 'NF { print $1; exit }' "$spec_baseline_file")
  case "$spec_baseline" in ''|*[!0-9]*) spec_baseline=0 ;; esac
fi
if [ "$spec_over" -gt "$spec_baseline" ]; then
  echo "::error::$spec_over shipped spec requirement(s) are longer than the 500-character bound, above the baseline of $spec_baseline — a requirement's body states the rule, and its examples and edge cases belong in its scenarios"
  printf '%s\n' "$spec_long" | sed "s|^$root/||" | awk '{ printf "%s (%s characters)\n", $1, $2 }'
  fail=1
fi
echo "Shipped spec requirements over the 500-character bound: $spec_over (baseline $spec_baseline)."

# 8. a Git conflict marker left in a scanned file (issue #1912). The file set mirrors
# `tools/check-todo-references.sh`: in a git working tree it is the tracked files plus the untracked ones git would
# carry, so a marker in a new file is refused before its first commit; outside a repository it is the plain tree.
conflict_hits=""
if [ "$(git -C "$root" rev-parse --show-toplevel 2>/dev/null)" = "$root" ]; then
  conflict_hits=$(git -C "$root" ls-files --cached --others --exclude-standard -z | xargs -0 -r grep -nHI -e '^<<<<<<< ' -e '^=======$' -e '^>>>>>>> ' 2>/dev/null)
else
  conflict_hits=$(find "$root" -type f -not -path '*/.git/*' -print0 | xargs -0 -r grep -nHI -e '^<<<<<<< ' -e '^=======$' -e '^>>>>>>> ' 2>/dev/null)
fi
if [ -n "$conflict_hits" ]; then
  echo "::error::a Git conflict marker is left in a scanned file — resolve the conflict and commit the resolution: a marker line is not the artifact's content, so every check that reads a property reads a tree that is wrong"
  printf '%s\n' "$conflict_hits" | sed "s|^$root/||"
  fail=1
fi

if [ "$fail" -eq 0 ]; then
  echo "OpenSpec artifacts are consistent: $changes open change(s) carry task markers, the operation guidance is quoted, every open change names its issue or was written before the field was required, the context block is a pointer, every capability spec states its Purpose, the shipped corpus' over-long requirement count is at or under its baseline, and no scanned file carries a conflict marker."
fi
exit "$fail"
