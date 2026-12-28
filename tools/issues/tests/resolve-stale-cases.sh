#!/usr/bin/env bash
# The stale-citation resolver's cases: the classifier's definition of a citation, the repair ladder, the
# quarantine, the bounds and the two pipeline facts (`stale-citation-resolution` D1–D7).
#
# Sourced by `tools/issues/tests/resolve-stale-selftest.sh`, which provides the environment:
#   RESOLVE_ROOT   the repository under test        RESOLVE_TMP    a scratch directory under `.pi/tmp/`
#   ISSUES_CORE_CLASSES  the issue tooling's Java core, already compiled by the driver
# and puts the stub `gh` first on PATH.
#
# A case runs in a subshell; it prints nothing on success and a reason on failure, exiting non-zero.
set -uo pipefail

RESOLVE_CASES=(
  'classifier#fragmentIsNotACitation'
  'classifier#bareHeaderIsNotAPath'
  'classifier#externalLibraryPathIsNotAPath'
  'classifier#bareSourceNameResolvesBySuffix'
  'classifier#submodulePathResolves'
  'classifier#generatedArtefactIsNotMissing'
  'classifier#runArtefactGlobIsNotMissing'
  'classifier#bracketedGrepIdiomIsNotACitation'
  'classifier#absentIsTheOnlyStale'
  'prescreen#missingCitationIsReportedNotRefused'
  'resolver#suffixedCitationIsCanonicalised'
  'resolver#doubledPrefixIsCollapsed'
  'resolver#basenameRepairLeavesALongerPathAlone'
  'resolver#repairWithoutAChangeIsNotReported'
  'resolver#titleSuffixBesideItsCanonicalPathIsSettled'
  'resolver#titleAbsentCitationIsReportedWhereItStands'
  'resolver#repairIsVerifiedByReclassification'
  'resolver#renamedFileIsFollowed'
  'resolver#removedSymbolIsReAnchored'
  'resolver#markersSurviveTheRepair'
  'resolver#repairPostsOneComment'
  'resolver#anOldItemsCitationIsStillNominated'
  'resolver#unrepairableCitationIsReportedNotWritten'
  'resolver#ambiguityIsReportedNotRepaired'
  'resolver#ambiguityLineNamesTheAmbiguity'
  'resolver#neverWritesTheAuthorisation'
  'resolver#boundHoldsAndReportsTheRest'
  'resolver#ambiguityDoesNotConsumeTheBound'
  'resolver#secondRunChangesNothing'
  'resolver#parkedItemWithoutTheFlagIsUntouched'
  'resolver#cleanParkedItemIsReopened'
  'resolver#personsHoldIsNotReopened'
  'resolver#anUnlistedParkingMarkerIsIgnored'
  'resolver#parkedItemStaysWhenACitationIsStillAbsent'
  'resolver#parkedTombstoneKeepsItsSettledState'
  'resolver#tombstoneRestoreNeedsASettledState'
  'pipeline#scheduledRunRepairs'
  'pipeline#residueIsADeclaredRow'
)

resolve_shell_cases() { printf '%s\n' "${RESOLVE_CASES[@]}"; }

resolve_run_case() {
  case "$1" in
    'classifier#fragmentIsNotACitation') case_classifier_fragmentIsNotACitation ;;
    'classifier#bareHeaderIsNotAPath') case_classifier_bareHeaderIsNotAPath ;;
    'classifier#externalLibraryPathIsNotAPath') case_classifier_externalLibraryPathIsNotAPath ;;
    'classifier#bareSourceNameResolvesBySuffix') case_classifier_bareSourceNameResolvesBySuffix ;;
    'classifier#submodulePathResolves') case_classifier_submodulePathResolves ;;
    'classifier#generatedArtefactIsNotMissing') case_classifier_generatedArtefactIsNotMissing ;;
    'classifier#runArtefactGlobIsNotMissing') case_classifier_runArtefactGlobIsNotMissing ;;
    'classifier#bracketedGrepIdiomIsNotACitation') case_classifier_bracketedGrepIdiomIsNotACitation ;;
    'classifier#absentIsTheOnlyStale') case_classifier_absentIsTheOnlyStale ;;
    'prescreen#missingCitationIsReportedNotRefused') case_prescreen_missingCitationIsReportedNotRefused ;;
    'resolver#suffixedCitationIsCanonicalised') case_resolver_suffixedCitationIsCanonicalised ;;
    'resolver#doubledPrefixIsCollapsed') case_resolver_doubledPrefixIsCollapsed ;;
    'resolver#basenameRepairLeavesALongerPathAlone') case_resolver_basenameRepairLeavesALongerPathAlone ;;
    'resolver#repairWithoutAChangeIsNotReported') case_resolver_repairWithoutAChangeIsNotReported ;;
    'resolver#titleSuffixBesideItsCanonicalPathIsSettled') case_resolver_titleSuffixBesideItsCanonicalPathIsSettled ;;
    'resolver#titleAbsentCitationIsReportedWhereItStands') case_resolver_titleAbsentCitationIsReportedWhereItStands ;;
    'resolver#repairIsVerifiedByReclassification') case_resolver_repairIsVerifiedByReclassification ;;
    'resolver#renamedFileIsFollowed') case_resolver_renamedFileIsFollowed ;;
    'resolver#removedSymbolIsReAnchored') case_resolver_removedSymbolIsReAnchored ;;
    'resolver#markersSurviveTheRepair') case_resolver_markersSurviveTheRepair ;;
    'resolver#repairPostsOneComment') case_resolver_repairPostsOneComment ;;
    'resolver#anOldItemsCitationIsStillNominated') case_resolver_anOldItemsCitationIsStillNominated ;;
    'resolver#unrepairableCitationIsReportedNotWritten') case_resolver_unrepairableCitationIsReportedNotWritten ;;
    'resolver#ambiguityIsReportedNotRepaired') case_resolver_ambiguityIsReportedNotRepaired ;;
    'resolver#ambiguityLineNamesTheAmbiguity') case_resolver_ambiguityLineNamesTheAmbiguity ;;
    'resolver#neverWritesTheAuthorisation') case_resolver_neverWritesTheAuthorisation ;;
    'resolver#boundHoldsAndReportsTheRest') case_resolver_boundHoldsAndReportsTheRest ;;
    'resolver#ambiguityDoesNotConsumeTheBound') case_resolver_ambiguityDoesNotConsumeTheBound ;;
    'resolver#secondRunChangesNothing') case_resolver_secondRunChangesNothing ;;
    'resolver#parkedItemWithoutTheFlagIsUntouched') case_resolver_parkedItemWithoutTheFlagIsUntouched ;;
    'resolver#cleanParkedItemIsReopened') case_resolver_cleanParkedItemIsReopened ;;
    'resolver#personsHoldIsNotReopened') case_resolver_personsHoldIsNotReopened ;;
    'resolver#anUnlistedParkingMarkerIsIgnored') case_resolver_anUnlistedParkingMarkerIsIgnored ;;
    'resolver#parkedItemStaysWhenACitationIsStillAbsent') case_resolver_parkedItemStaysWhenACitationIsStillAbsent ;;
    'resolver#parkedTombstoneKeepsItsSettledState') case_resolver_parkedTombstoneKeepsItsSettledState ;;
    'resolver#tombstoneRestoreNeedsASettledState') case_resolver_tombstoneRestoreNeedsASettledState ;;
    'pipeline#scheduledRunRepairs') case_pipeline_scheduledRunRepairs ;;
    'pipeline#residueIsADeclaredRow') case_pipeline_residueIsADeclaredRow ;;
    *) printf 'no such shell case: %s\n' "$1" >&2; exit 2 ;;
  esac
}

# --------------------------------------------------------------------------- helpers

fail() { printf '  %s\n' "$*" >&2; exit 1; }
assert_eq() { [ "$1" = "$2" ] || fail "$3: expected '$1', got '$2'"; }
assert_contains() { case "$1" in *"$2"*) ;; *) fail "$3: '$2' not found in: $1" ;; esac; }
assert_not_contains() { case "$1" in *"$2"*) fail "$3: '$2' unexpectedly present in: $1" ;; *) ;; esac; }
assert_empty() { [ -z "$1" ] || fail "$2: expected nothing, got: $1"; }

scratch() { mktemp -d "$RESOLVE_TMP/case.XXXXXX"; }

git_init() { # <dir>
  git -C "$1" init -q -b main >/dev/null 2>&1 || fail "could not create the throwaway repository"
  git -C "$1" add -A >/dev/null 2>&1
  git -C "$1" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm init >/dev/null 2>&1 ||
    fail "could not commit in the throwaway repository"
}
git_commit() { # <dir> <message>
  git -C "$1" add -A >/dev/null 2>&1
  git -C "$1" -c user.email=selftest@example.invalid -c user.name=selftest commit -qm "$2" >/dev/null 2>&1
}

# Every tree the resolver runs in carries the project profile: the resolver discovers it the way every other
# tool does, from `<root>/tools/tooling.json`, and reads its bands, its vocabulary and its separator there.
plant_profile() { # <tree>
  mkdir -p "$1/tools"
  cp "$RESOLVE_ROOT/tools/tooling.json" "$1/tools/tooling.json" || fail "could not copy the profile"
}

# A tree with one source file, so a bare class-file name resolves by suffix and the full path is `exact`.
tree_with_file() { # [<path>] → the tree
  local d p="${1:-app/src/main/java/com/example/Foo.kt}"
  d=$(scratch); plant_profile "$d"; mkdir -p "$d/$(dirname "$p")"
  printf 'class Foo\n' > "$d/$p"
  git_init "$d"
  printf '%s\n' "$d"
}

# The classifier, asked with an index over the tree — the same call the pre-screen and the resolver make.
classify() { # <tree> <token> → the class
  local tree="$1" tok="$2" idx
  idx=$(mktemp "$RESOLVE_TMP/idx.XXXXXX")
  (
    set -uo pipefail
    # shellcheck source=tools/issues/lib.sh
    source "$RESOLVE_ROOT/tools/issues/lib.sh"
    ISSUES_CITATION_ROOT="$tree" ISSUES_CITATION_INDEX="$idx"
    issues_citation_index_build "$tree" "$idx" || true
    issues_citation_class "$tok"
  )
  rm -f "$idx"
}

# The tokens of a text the tree does not hold — what the pre-screen refuses and a reader calls "still stale".
# Asked of a *written* body, it is the re-classification a repair owes before it may be reported (#200).
absent_in() { # <tree> <text> → the absent citations, one per line, and nothing when all of them resolve
  local tree="$1" text="$2" idx
  idx=$(mktemp "$RESOLVE_TMP/idx.XXXXXX")
  (
    set -uo pipefail
    # shellcheck source=tools/issues/lib.sh
    source "$RESOLVE_ROOT/tools/issues/lib.sh"
    ISSUES_CITATION_ROOT="$tree" ISSUES_CITATION_INDEX="$idx"
    issues_citation_index_build "$tree" "$idx" || true
    issues_stale_citations_of "$text"
  )
  rm -f "$idx"
}

candidates_of() { # <tree> <text> → every citation-shaped token, before the path rules filter them
  local tree="$1" text="$2" idx
  idx=$(mktemp "$RESOLVE_TMP/idx.XXXXXX")
  (
    set -uo pipefail
    # shellcheck source=tools/issues/lib.sh
    source "$RESOLVE_ROOT/tools/issues/lib.sh"
    ISSUES_CITATION_ROOT="$tree" ISSUES_CITATION_INDEX="$idx"
    issues_citation_index_build "$tree" "$idx" || true
    printf '%s\n' "$text" | issues_citation_candidates
  )
  rm -f "$idx"
}

citations_of() { # <tree> <text> → the citation tokens, then the stale ones
  local tree="$1" text="$2" idx
  idx=$(mktemp "$RESOLVE_TMP/idx.XXXXXX")
  (
    set -uo pipefail
    # shellcheck source=tools/issues/lib.sh
    source "$RESOLVE_ROOT/tools/issues/lib.sh"
    ISSUES_CITATION_ROOT="$tree" ISSUES_CITATION_INDEX="$idx"
    issues_citation_index_build "$tree" "$idx" || true
    issues_citations_of "$text"
    issues_stale_citations_of "$text"
  )
  rm -f "$idx"
}

# A tracker for the stub `gh`: the fixture files the engine reads, plus one issue per body given.
tracker() { # <dir> <number> <title> <body> [extra-labels-json] [state]
  local d="$1" n="$2" title="$3" body="$4" extra="${5:-[]}" state="${6:-OPEN}"
  mkdir -p "$d"
  cp "$RESOLVE_ROOT/tools/issues/tests/fixtures/repo.txt" "$d/repo.txt"
  cp "$RESOLVE_ROOT/tools/issues/tests/fixtures/login.txt" "$d/login.txt"
  printf '[]\n' > "$d/labels.json"
  printf '[]\n' > "$d/prs.json"
  jq -nc --argjson n "$n" --arg t "$title" --arg b "$body" --argjson extra "$extra" --arg state "$state" \
    '[{number: $n, title: $t, state: $state, stateReason: "",
       body: $b, author: {login: "Framstag"},
       labels: ([{name: "class/bug"}, {name: "category/car"}, {name: "status/open"},
                 {name: "source/agent"}] + $extra),
       comments: []}]' > "$d/issues.json"
  printf '%s\n' "$d"
}

# A tracker whose one item is parked the way this tool parks one: on-hold, the loop's stale refusal beside it,
# *no* `status/open` — two states on one item is the contradiction `update.sh` refuses to resolve — and the
# parking comment this tool posts, which is what says the park is its own rather than a person's hold.
parked_tracker() { # <dir> <number> <title> <body>
  local d
  d=$(tracker "$1" "$2" "$3" "$4" '[{"name":"status/on-hold"},{"name":"agent/excluded-stale"}]')
  jq '.[0].labels |= map(select(.name != "status/open"))
      | .[0].comments = [{author: {login: "Framstag"}, body: "unresolved citation — parked so the pre-screen stops re-deciding this item:\n\n- `Ghost.kt` — no tracked file"}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  printf '%s\n' "$d"
}

resolver() { # <tree> [args…] — the real resolver, in the tree
  local tree="$1"; shift
  ( cd "$tree" && bash "$RESOLVE_ROOT/tools/issues/resolve-stale.sh" "$@" )
}

# The body the stub recorded for an `issue edit --body-file`, decoded from the write log.
recorded_body() { # <log> <n> → the body of the n-th recorded write that carried one
  local log="$1" n="${2:-1}" file
  file="$log.bodies/$n"
  [ -f "$file" ] || fail "no recorded body at $file (log: $(cat "$log" 2>/dev/null))"
  cat "$file"
}
recorded_count() { # <log> <pattern>
  local count
  if [ ! -f "$1" ]; then printf '0\n'; return 0; fi
  count=$(grep -c -- "$2" "$1" 2>/dev/null)
  printf '%s\n' "${count:-0}"
}
recorded_text() { # <log> — the log's lines without the stub's shell quoting
  [ -f "$1" ] || return 0
  sed "s/'//g" "$1"
}

# A citation whose directory prefix is repeated names its own answer: `app/src/main/app/src/main/java/…` is
# `app/src/main/java/…` with the first three segments said twice. Nothing on disk resolves the doubled form, so
# the classifier answers `absent` — correctly — and before this rule the ladder fell through to `otherwise` and
# the item was excluded on every run without ever being parked (#189).
case_resolver_doubledPrefixIsCollapsed() {
  # The tree deliberately holds a file whose name is *not* a symbol in its own content (a shell script), so the
  # ladder's symbol step cannot answer this one: only the collapse can.
  local tree d
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/tools/alpha"
  printf '#!/bin/sh\n' > "$tree/tools/alpha/alpha.sh"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the write is in `tools/alpha/tools/alpha/alpha.sh`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_contains "$(recorded_body "$d/writes.log" 1)" '`tools/alpha/alpha.sh`' \
    "the repeated prefix is collapsed to the tracked path"
  assert_contains "$(recorded_text "$d/writes.log")" "repeats its own directory" \
    "and the comment says why the collapsed path is the right one"
}


# A basename repair may not rewrite an occurrence that stands inside a longer path (#200). The suffix loop used
# to rewrite `alpha.sh` everywhere, the doubled token included — giving it a third copy of its directory — and the
# absent loop then collapsed the doubled token, which now stood inside that triple, so the two rewrites
# cancelled each other and the item was counted repaired, and commented, while its body was unchanged.
case_resolver_basenameRepairLeavesALongerPathAlone() {
  local tree d after
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/tools/alpha"
  # A shell script whose content carries no symbol: the ladder's symbol step cannot answer this one, only the
  # collapse can.
  printf '#!/bin/sh\n' > "$tree/tools/alpha/alpha.sh"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" \
    'the writer is `tools/alpha/tools/alpha/alpha.sh` and the bare name is `alpha.sh`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  after=$(recorded_body "$d/writes.log" 1)
  assert_contains "$after" 'the bare name is `tools/alpha/alpha.sh`' "the bare citation is canonicalised"
  assert_contains "$after" 'the writer is `tools/alpha/alpha.sh`' \
    "and the doubled citation is collapsed, not re-doubled by the basename repair"
  assert_not_contains "$after" 'tools/alpha/tools/alpha' "no citation stands inside a longer path in the written body"
  assert_eq "" "$(absent_in "$tree" "$after")" "every citation in the written body resolves"
}

# A repair is a change to the record, not an attempt at one (#200): the rewritten body must differ from the old
# one before the item counts as repaired and before any comment claims it. A basename occurrence that stands
# inside a longer path is not rewritten (that is the rule above), so this body comes out of the two loops
# byte-identical — and nothing was repaired, so nothing may be reported as repaired.
case_resolver_repairWithoutAChangeIsNotReported() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/tools/alpha"
  printf '#!/bin/sh\n' > "$tree/tools/alpha/alpha.sh"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the writer is `/alpha.sh`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.repaired' <<< "$out")" "no repair is counted when the body did not change"
  assert_eq "1" "$(jq -r '.unresolved' <<< "$out")" "the citation is reported unresolved"
  assert_contains "$(jq -r '[.items[] | select(.issue == 7) | .reasons] | join("\n")' <<< "$out")" \
    "the rewrite changed nothing" "and the reason names the no-op"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue edit')" "nothing is written for it (#281)"
}

# The matrix is asked of the title *and* the body — the pair the pre-screen asks — but the resolver writes the
# body only, so a token that stands in the title alone is not repairable by it. #201, #182 and #181 are exactly
# that shape: a title naming `create.sh`, `update.sh`, `close.sh` beside the body's full `tools/issues/<name>.sh`.
# The suffix loop rewrote the body for the title's token, changed nothing, and the no-op landed in the same
# accumulator a genuine failure feeds — so a body that had *just been repaired* was reported unresolved on the
# next run, and the header's idempotence claim was false (#226).
case_resolver_titleSuffixBesideItsCanonicalPathIsSettled() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/tools/alpha"
  printf '#!/bin/sh\n' > "$tree/tools/alpha/alpha.sh"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 'the writer is `alpha.sh`' 'the writer is `tools/alpha/alpha.sh`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.unresolved' <<< "$out")" "an item whose body already holds the canonical path is not reported unresolved"
  assert_eq "0" "$(jq -r '.due' <<< "$out")" "and its title's bare token does not make it due"
  assert_eq "0" "$(jq -r '.writes' <<< "$out")" "nothing is written for it"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'status/on-hold')" "the item keeps the state it had"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue comment')" "and no comment claims anything about it"
}

# The other half of the same rule: a citation the tree does not hold is reported wherever it stands, and this
# tool cannot rewrite a title, so it is reported with a reason that names where the citation is. Skipping it as
# "nothing to do" would leave an item nothing accounts for with nothing saying why (#163).
case_resolver_titleAbsentCitationIsReportedWhereItStands() {
  local tree d out reasons
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 'the writer is `Ghost.kt:3`' 'the case lives in `Foo.kt:12`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.unresolved' <<< "$out")" "a citation the tree does not hold is reported"
  reasons=$(jq -r '[.items[] | select(.issue == 7) | .reasons] | join("\n")' <<< "$out")
  assert_contains "$reasons" "the citation is in the title" "and the reason names where it is"
  assert_not_contains "$reasons" "the rewrite changed nothing" "not a no-op that was never attempted"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue edit')" "and nothing is written for it (#281)"
}

# The other half of the same verification: a repair counts only when its target re-classifies as a citation the
# tree holds (#200). The rename map is history, so it can name a path that was deleted afterwards — the old
# token then leaves the body while the citation stays stale, which is not a repair either.
case_resolver_repairIsVerifiedByReclassification() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/old" "$tree/new"
  printf 'class Place\n' > "$tree/old/Place.kt"
  git_init "$tree"
  git -C "$tree" mv old/Place.kt new/Place.kt >/dev/null 2>&1 || fail "could not move the file"
  git_commit "$tree" "move Place.kt"
  git -C "$tree" rm -q new/Place.kt >/dev/null 2>&1 || fail "could not delete the file"
  git_commit "$tree" "drop Place.kt"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the case lives in `old/Place.kt:4`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.repaired' <<< "$out")" \
    "a target the history names but the tree does not hold is not a repair"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'citation repaired')" "and no comment claims one"
  assert_eq "1" "$(jq -r '.unresolved' <<< "$out")" "the citation is reported unresolved"
  assert_contains "$(jq -r '[.items[] | select(.issue == 7) | .reasons] | join("\n")' <<< "$out")" \
    "the target is not a tracked path" "and the reason names it"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue edit')" "nothing is written for it (#281)"
}

case_classifier_fragmentIsNotACitation() {
  local tree out candidates
  tree=$(tree_with_file)
  out=$(citations_of "$tree" 'gradle.properties carries `-Dorg.gradle.java.home=/usr/lib/jvm` and the tail is `it.sh`')
  assert_not_contains "$out" "org.gradle.java.h" "the tail of a longer token is not a citation"
  # …and the extractor never offered them: the boundary is checked where the match is found, not afterwards.
  # Both shapes are real: `abcSomeTest.kt` is a citation glued to a word, and `it.showDetailsSheet` is a
  # sentence whose `.sh` looks like an extension (#78's verdict was `it.sh`).
  candidates=$(candidates_of "$tree" 'await the state (`uiState.first { it.showDetailsSheet })')
  assert_not_contains "$candidates" "it.sh" "a match followed by a word is dropped"
}

case_classifier_bareHeaderIsNotAPath() {
  local tree
  tree=$(tree_with_file)
  assert_eq "not-a-path" "$(classify "$tree" "jni.h")" "a bare header name is a mention"
  assert_eq "not-a-path" "$(classify "$tree" "dagger.h")" "and so is another"
  # …while the same name written as a path stays a citation
  mkdir -p "$tree/native" && printf '#pragma once\n' > "$tree/native/thing.h"
  assert_eq "exact" "$(classify "$tree" "native/thing.h")" "a header written as a path is a citation"
}

case_classifier_externalLibraryPathIsNotAPath() {
  local tree
  tree=$(tree_with_file)
  assert_eq "not-a-path" "$(classify "$tree" "androidx/car/app/utils/RemoteUtils.java")" \
    "a library namespace is not this repository's citation"
}

case_classifier_bareSourceNameResolvesBySuffix() {
  local tree
  tree=$(tree_with_file)
  assert_eq "suffix" "$(classify "$tree" "Foo.kt")" "exactly one tracked path ends with the name"
  assert_eq "exact" "$(classify "$tree" "app/src/main/java/com/example/Foo.kt")" "the full path is exact"
  assert_eq "not-a-path" "$(classify "$tree" "app/src/test/.../Foo.kt")" "an abbreviation with an ellipsis is a mention"
}

case_classifier_submodulePathResolves() {
  local tree sub sha
  tree=$(tree_with_file)
  sub="$tree/third_party/client"
  mkdir -p "$sub"; printf 'void f();\n' > "$sub/OSMScoutClient.cpp"
  git_init "$sub"
  sha=$(git -C "$sub" rev-parse HEAD)
  git -C "$tree" update-index --add --cacheinfo "160000,$sha,third_party/client" >/dev/null 2>&1 ||
    fail "could not register the gitlink"
  git_commit "$tree" "a submodule"
  assert_eq "submodule" "$(classify "$tree" "OSMScoutClient.cpp")" "a file inside the submodule resolves by name"
  assert_eq "submodule" "$(classify "$tree" "third_party/client/OSMScoutClient.cpp")" "and by path"
}

case_classifier_generatedArtefactIsNotMissing() {
  local tree
  tree=$(tree_with_file)
  assert_eq "generated" "$(classify "$tree" "RELEASE-NOTES.md")" "an artefact the project produces is not missing"
  assert_eq "not-a-path" "$(classify "$tree" "files/favorites.json")" "a runtime path is a mention, not a citation"
}

case_classifier_absentIsTheOnlyStale() {
  local tree out
  tree=$(tree_with_file)
  assert_eq "absent" "$(classify "$tree" "Ghost.kt")" "a name no file carries is absent"
  out=$(citations_of "$tree" 'cites `Foo.kt`, `jni.h` and `Ghost.kt`')
  assert_contains "$out" "Foo.kt" "the resolvable citation is reported"
  assert_contains "$out" "Ghost.kt" "the absent one is too"
  assert_not_contains "$out" "jni.h" "and the mention is not"
  # the stale filter keeps exactly the absent one
  assert_eq "Ghost.kt" "$(printf '%s\n' "$out" | tail -1)" "only the absent citation is stale"
}

# A run's own record is regenerated by the next run, so its absence from the tree is not staleness — and the
# entries are globs, because the loop writes one report and one prompt per item per round (#227, #244, #247).
case_classifier_runArtefactGlobIsNotMissing() {
  local tree
  tree=$(tree_with_file)
  assert_eq "generated" "$(classify "$tree" "reviewer-report-1.md")" "a review round's report is not a missing file"
  assert_eq "generated" "$(classify "$tree" "items/88/reviewer-prompt-2.md")" "nor the prompt it was written from"
  assert_eq "generated" "$(classify "$tree" "worker-prompt.md")" "nor a worker's prompt"
  assert_eq "absent" "$(classify "$tree" "worker-prompt.kt")" "the glob does not swallow a source file"
}

# The bracketed-grep idiom elides a path's first character so the command's own text does not match itself:
# `ps … | grep '[t]ools/loop/run.sh'`. The extractor took the tail after the bracket as a citation, so a body that
# cites its own measurement command looked stale and was parked (#233). A glob and a scoped package name are the
# same shape — the token starts inside a word that is not a path (#155, #94).
case_classifier_bracketedGrepIdiomIsNotACitation() {
  local tree text
  tree=$(tree_with_file)
  text="measured with \`ps -eo args | grep '[t]ools/loop/run.sh'\`"
  assert_empty "$(candidates_of "$tree" "$text")" "the bracketed form yields no candidate at all"
  assert_empty "$(citations_of "$tree" "$text")" "so nothing is reported as a stale citation"
  assert_empty "$(citations_of "$tree" 'enumerate all `*Test.kt` under app/src/test/java')" \
    "nor does a glob's tail become a citation"
  assert_empty "$(citations_of "$tree" 'the manifest of `@luan.sh/pi-view-image`')" \
    "nor a scoped package's tail"
  # …and a path written straight after a closing bracket is still a citation
  assert_eq "exact" "$(classify "$tree" "app/src/main/java/com/example/Foo.kt")" \
    "the rule is the character before the token, not the neighbour"
}

# --------------------------------------------------------------------------- the pre-screen (D1, requirement 2)

# The requirement this case was written for — a citation refusal visible in the tracker — is gone (#281): a
# citation the tree does not hold no longer refuses an item, so there is nothing to carry on the tracker. What
# remains is the report: the pre-screen still resolves the citation it can, and names the one it cannot.
case_prescreen_missingCitationIsReportedNotRefused() {
  local tree d out status
  tree=$(scratch); mkdir -p "$tree/tools" "$tree/app"
  cp -a "$RESOLVE_ROOT/tools/issues" "$tree/tools/" || fail "could not copy the issue tooling"
  cp -a "$RESOLVE_ROOT/tools/loop" "$tree/tools/" || fail "could not copy the loop"
  plant_profile "$tree"
  printf 'class Foo\n' > "$tree/app/Foo.kt"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "the resolvable item" 'cites `Foo.kt:12`' '[{"name":"agent/eligible"}]')
  jq '. + [{number: 8, title: "the unresolvable item", state: "OPEN", stateReason: "",
             body: "cites `Ghost.kt:3`", author: {login: "Framstag"},
             labels: [{name: "class/bug"}, {name: "category/car"}, {name: "status/open"},
                      {name: "source/agent"}, {name: "agent/eligible"}], comments: []}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  out=$( cd "$tree" && GH_STUB_DIR="$d" bash tools/loop/state.sh init --items 2 --minutes 30 >/dev/null 2>&1; \
         cd "$tree" && GH_STUB_DIR="$d" bash tools/loop/prescreen.sh --json 2>"$tree/prescreen.err" ); status=$?
  assert_eq "0" "$status" "the pre-screen ran: $out / $(cat "$tree/prescreen.err" 2>/dev/null)"
  assert_eq "eligible" "$(jq -r '.[] | select(.issue == 7) | .verdict' <<< "$out")" \
    "a citation that resolves by suffix is not refused"
  assert_eq "eligible" "$(jq -r '.[] | select(.issue == 8) | .verdict' <<< "$out")" \
    "nor is a citation nothing accounts for (#281)"
  assert_eq "Ghost.kt" "$(jq -r '.[] | select(.issue == 8) | .absentCitation' <<< "$out")" \
    "and the record names the citation"
}

# --------------------------------------------------------------------------- the ladder (D4)

case_resolver_suffixedCitationIsCanonicalised() {
  local tree d
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the case lives in `Foo.kt:12`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_contains "$(recorded_body "$d/writes.log" 1)" "app/src/main/java/com/example/Foo.kt:12" \
    "the citation is rewritten to its full path"
}

case_resolver_renamedFileIsFollowed() {
  local tree d
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/old" "$tree/new"
  printf 'class Place\n' > "$tree/old/Place.kt"
  git_init "$tree"
  git -C "$tree" mv old/Place.kt new/Place.kt >/dev/null 2>&1 || fail "could not move the file"
  git_commit "$tree" "move Place.kt"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the case lives in `old/Place.kt:4`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_contains "$(recorded_body "$d/writes.log" 1)" "new/Place.kt" "the citation follows the rename"
  assert_contains "$(recorded_text "$d/writes.log")" "new/Place.kt" "and the comment records it"
}

case_resolver_removedSymbolIsReAnchored() {
  local tree d
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/src"
  printf 'class Widget\n' > "$tree/src/Widget.kt"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'the widget lives in `ui/Widget.kt:1`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_contains "$(recorded_body "$d/writes.log" 1)" "src/Widget.kt" \
    "a gone path whose symbol survives in one file is re-anchored"
}

case_resolver_markersSurviveTheRepair() {
  local tree d body before after
  tree=$(tree_with_file)
  before='the case lives in `Foo.kt:12`

<!-- nvid: 903 -->
<!-- fingerprint: 0123456789abcdef -->'
  d=$(tracker "$tree/fixture-gh" 7 "an item" "$before")
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  after=$(recorded_body "$d/writes.log" 1)
  assert_contains "$after" "<!-- nvid: 903 -->" "the source marker survives"
  assert_contains "$after" "<!-- fingerprint: 0123456789abcdef -->" "the fingerprint marker survives"
  assert_contains "$after" "app/src/main/java/com/example/Foo.kt:12" "and the citation was rewritten"
  assert_contains "$after" "the case lives in" "the prose around it is untouched"
}

# The resolver reads the backlog, not a window (#1096): 405 items, and the one whose citation is stale is the
# oldest — outside the 400 newest a windowed read covered. A windowed run nominated nothing and reported the backlog
# clean, so the case asserts the old item is nominated and that the whole backlog was read.
case_resolver_anOldItemsCitationIsStillNominated() {
  local tree d out
  tree=$(tree_with_file)
  d="$tree/fixture-gh"; mkdir -p "$d"
  cp "$RESOLVE_ROOT/tools/issues/tests/fixtures/repo.txt" "$d/repo.txt"
  cp "$RESOLVE_ROOT/tools/issues/tests/fixtures/login.txt" "$d/login.txt"
  printf '[]\n' > "$d/labels.json"; printf '[]\n' > "$d/prs.json"
  # One stale item, dated below the 400 newer ones: only the whole-set read reaches it.
  jq -n '[ range(1; 406) as $n
           | {number: $n, title: "item \($n)", state: "OPEN", stateReason: "",
              createdAt: (if $n == 1 then "2019-01-01T00:00:00Z" else "2026-01-01T00:00:00Z" end),
              body: (if $n == 1 then "the writer is `Ghost.kt:3`" else "no citation here" end),
              author: {login: "Framstag"},
              labels: [{name: "class/bug"}, {name: "category/car"}, {name: "status/open"},
                       {name: "source/agent"}],
              comments: []}]' > "$d/issues.json"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "405" "$(jq -r '.read' <<< "$out")" "the whole backlog is read"
  assert_eq "1" "$(jq -r '.unresolved' <<< "$out")" "the old item's stale citation is reported"
  assert_eq "1" "$(jq -r '[.items[].issue] | join(" ")' <<< "$out")" "and it is the item below the window"
}

case_resolver_repairPostsOneComment() {
  local tree d
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt` and `Foo.kt` again')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_eq "1" "$(recorded_count "$d/writes.log" 'issue comment')" "exactly one comment per item per run"
  assert_contains "$(recorded_text "$d/writes.log")" "citation repaired" "and it says what it did"
}

# Report-only (#281): an unrepairable citation is named in the run's own report and the item's body, labels
# and status are untouched, so the item is reachable for a repair the moment the record states a successor.
case_resolver_unrepairableCitationIsReportedNotWritten() {
  local tree d out
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Ghost.kt:3`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) || fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.unresolved' <<< "$out")" "the citation is reported unresolved"
  assert_eq "0" "$(jq -r '.writes' <<< "$out")" "and nothing is written for it"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue edit')" "no state and no body"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue close')" "nothing is closed"
}

case_resolver_ambiguityIsReportedNotRepaired() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/a" "$tree/b"
  printf 'class Dup\n' > "$tree/a/Dup.kt"; printf 'class Dup\n' > "$tree/b/Dup.kt"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Dup.kt:1`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) || fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.ambiguous' <<< "$out")" "the ambiguity is counted"
  assert_eq "0" "$(jq -r '.repaired' <<< "$out")" "nothing is repaired"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue edit')" "and no body is written"
  assert_eq "1" "$(jq -r '[.items[] | select(.ambiguous > 0)] | length' <<< "$out")" "the item reports it"
}

# The per-item line is what a reader of the scheduled run sees, and a line that names a write may not
# contradict the summary that counts the writes (#258). An item the ladder only found *ambiguous* is visited
# and written for nowhere, so its line says so — before this it fell through the label chain to `repaired`,
# which is what the Sensors run of 2026-10-22 printed for five items beside `repaired=0`.
case_resolver_ambiguityLineNamesTheAmbiguity() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/a" "$tree/b"
  printf 'class Dup\n' > "$tree/a/Dup.kt"; printf 'class Dup\n' > "$tree/b/Dup.kt"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Dup.kt:1`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply 2>&1) ||
    fail "the resolver failed: $out"
  assert_contains "$out" "#7 AMBIGUOUS" "the item line names the ambiguity"
  assert_not_contains "$out" "#7 repaired" "and not a write that never happened"
  assert_contains "$out" "repaired=0" "beside a summary that counts no write"
}

case_resolver_neverWritesTheAuthorisation() {
  local tree d
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt` and `Ghost.kt`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the resolver failed"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'agent/eligible')" "it never writes the authorisation"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'agent/')" "nor any other agent verdict"
  assert_eq "0" "$(recorded_count "$d/writes.log" '--add-label class/')" "nor a kind"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'issue close')" "and it closes nothing"
  # the closed vocabulary applies to it exactly as to a person
  out=$( cd "$tree" && bash "$RESOLVE_ROOT/tools/issues/update.sh" 7 --status nonsense --profile "$tree/tools/tooling.json" 2>&1 )
  assert_contains "$out" "label-opaque" "an unknown status is refused by the tooling's own gate"
}

case_resolver_boundHoldsAndReportsTheRest() {
  local tree d out
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "first" 'cites `Foo.kt`')
  jq '. + [{number: 8, title: "second", state: "OPEN", stateReason: "", body: "cites `Foo.kt`",
             author: {login: "Framstag"},
             labels: [{name: "class/bug"}, {name: "category/car"}, {name: "status/open"}], comments: []}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json --max-items 1) ||
    fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.due' <<< "$out")" "the bound holds"
  assert_eq "1" "$(jq -r '.waiting' <<< "$out")" "and the rest is reported as waiting"
}

# The bound exists so a run changes the tracker. An item the ladder can only *report* — an ambiguous suffix,
# which is never guessed (D4) — writes nothing, so counting it as due spends a slot of the bound on a
# non-action and the item behind it never gets one (#199). Tracker order decides nothing here: the ambiguous
# item is first and the writable one is second, exactly as the live tracker had them.
case_resolver_ambiguityDoesNotConsumeTheBound() {
  local tree d out
  tree=$(scratch); plant_profile "$tree"; mkdir -p "$tree/a" "$tree/b" "$tree/app/src"
  printf 'class Dup\n' > "$tree/a/Dup.kt"; printf 'class Dup\n' > "$tree/b/Dup.kt"
  printf 'class Foo\n' > "$tree/app/src/Foo.kt"
  git_init "$tree"
  d=$(tracker "$tree/fixture-gh" 7 "the reported one" 'cites `Dup.kt:1`')
  jq '. + [{number: 8, title: "the writable one", state: "OPEN", stateReason: "", body: "cites `Foo.kt`",
             author: {login: "Framstag"},
             labels: [{name: "class/bug"}, {name: "category/car"}, {name: "status/open"}], comments: []}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json --max-items 1) ||
    fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.repaired' <<< "$out")" \
    "the one slot the bound allowed went to the item a run can write"
  assert_eq "1" "$(jq -r '.due' <<< "$out")" "and the bound still holds at one"
  assert_eq "0" "$(jq -r '.waiting' <<< "$out")" "nothing waits behind the item that can only be reported"
  assert_eq "1" "$(jq -r '.ambiguous' <<< "$out")" "the ambiguity is still counted, and nothing is written for it"
  assert_contains "$(recorded_body "$d/writes.log" 1)" "app/src/Foo.kt" "the writable citation is the one written"
}

case_resolver_secondRunChangesNothing() {
  local tree d first second
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt` and `Ghost.kt`')
  GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply >/dev/null || fail "the first run failed"
  before=$(recorded_count "$d/writes.log" 'issue comment')
  # The second state is what the tracker would look like after that run: the item carries the parked label and
  # its citation is still the one nothing accounts for. The *guard* is what keeps the second run off a park a
  # previous run of this tool wrote — the citation alone cannot, so this case is sensitive to the guard and
  # nothing else.
  jq '.[0].labels += [{"name":"status/on-hold"}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  second=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json) ||
    fail "the second run failed: $second"
  assert_eq "0" "$(jq -r '.due' <<< "$second")" "a parked item is not due again"
  assert_eq "0" "$(jq -r '.writes' <<< "$second")" "and nothing is written"
  assert_eq "$before" "$(recorded_count "$d/writes.log" 'issue comment')" "no comment is posted by the second run"
}

# The park was permanent, and that is what #281 measured: nothing re-reads a parked item, so a body repaired by
# hand, a file the tree gained or a rule that stopped calling a word a citation left the item unavailable to the
# loop with nothing on the tracker to say why. Without the flag the guard is unchanged — the residue is not
# re-decided by a run that did not ask for it.
case_resolver_parkedItemWithoutTheFlagIsUntouched() {
  local tree d out
  tree=$(tree_with_file)
  d=$(parked_tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt:12`')
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" resolver "$tree" --apply --json 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.reopened' <<< "$out")" "a parked item is not reopened unless the run asks"
  assert_eq "0" "$(jq -r '.writes' <<< "$out")" "and nothing is written for it"
  assert_eq "0" "$(recorded_count "$d/writes.log" 'status/open')" "its state is unchanged"
}

# The guard the first draft of this mode lacked, and the reason it is a case: `status/on-hold` is the loop's
# general "not workable" state — most of the tracker's held items are held for a person's decision, a device or a
# missing design — so a reversal that keyed on the state alone would re-queue all of them. Only the record that
# says this tool parked the item is reversed.
case_resolver_personsHoldIsNotReopened() {
  local tree d out log
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `app/src/main/java/com/example/Foo.kt:12`' \
    '[{"name":"status/on-hold"},{"name":"agent/needs-decision"}]')
  jq '.[0].labels |= map(select(.name != "status/open"))
      | .[0].comments = [{author: {login: "Framstag"}, body: "held: the owner decides whether this is worth the round"}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.reopened' <<< "$out")" "a person's hold is not this tool's to reverse"
  assert_eq "0" "$(jq -r '.writes' <<< "$out")" "and nothing is written for it"
}

# A comment on the tracker is anyone's to write, so a park marker by an unlisted author does not make a hold
# this tool's own: the item stays held and is not reopened.
case_resolver_anUnlistedParkingMarkerIsIgnored() {
  local tree d out log
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `app/src/main/java/com/example/Foo.kt:12`' \
    '[{"name":"status/on-hold"},{"name":"agent/needs-decision"}]')
  jq '.[0].labels |= map(select(.name != "status/open"))
      | .[0].comments = [{author: {login: "outsider"}, body: "parked so the pre-screen stops re-deciding this item"}]' \
    "$d/issues.json" > "$d/issues.tmp" && mv "$d/issues.tmp" "$d/issues.json"
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.reopened' <<< "$out")" "an unlisted parking marker does not reopen a held item"
  assert_eq "0" "$(jq -r '.writes' <<< "$out")" "and nothing is written for it"
}

# `--revisit-parked`: an item this script parked, whose citations all resolve again, returns to the profile's
# open state and loses the loop's stale refusal in the same write. It never gains `agent/eligible` — the
# authorisation is a person's, and a reopened item is a candidate for the next pre-screen, not a queued one.
case_resolver_cleanParkedItemIsReopened() {
  local tree d out log
  tree=$(tree_with_file)
  d=$(parked_tracker "$tree/fixture-gh" 7 "an item" 'cites `app/src/main/java/com/example/Foo.kt:12`')
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.reopened' <<< "$out")" "the clean parked item is reopened"
  assert_eq "1" "$(jq -r '.due' <<< "$out")" "and the reopen spends the run's bound, because it is a write"
  assert_eq "1" "$(recorded_count "$log" 'issue edit')" "one edit carries the state and the refusal label"
  assert_contains "$(recorded_text "$log")" "--add-label status/open" "the item returns to the open state"
  assert_contains "$(recorded_text "$log")" "--remove-label status/on-hold" "and leaves the parked one"
  assert_contains "$(recorded_text "$log")" "--remove-label agent/excluded-stale" "the stale refusal is cleared"
  assert_eq "0" "$(recorded_count "$log" 'agent/eligible')" "the authorisation is never written"
  assert_eq "1" "$(recorded_count "$log" 'issue comment')" "one comment says why"
  assert_contains "$(recorded_text "$log")" "citations resolve again" "and names the reversal"
  assert_eq "0" "$(recorded_count "$log" '--body-file')" "a body with nothing to repair is not rewritten"
}

# The other half: a parked item that still cites something absent keeps its park, and is not parked a second
# time for the same verdict — the comment explaining it is already on the item.
case_resolver_parkedItemStaysWhenACitationIsStillAbsent() {
  local tree d out log before
  tree=$(tree_with_file)
  d=$(parked_tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt:12` and `Ghost.kt:3`')
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "0" "$(jq -r '.reopened' <<< "$out")" "an item with an absent citation is not reopened"
  assert_eq "1" "$(jq -r '.stillParked' <<< "$out")" "it is reported as still held"
  assert_eq "0" "$(jq -r '.unresolved' <<< "$out")" "and its citation is not counted as a fresh report"
  assert_eq "0" "$(recorded_count "$log" '--status on-hold')" "no second park is written"
  assert_eq "0" "$(recorded_count "$log" 'status/open')" "and its state is untouched"
}

# A tombstone a park erased is not work (#681): the park's status write replaced the `status/retired` the
# migration gave a tombstone, and the reopen then wrote `status/open` back, so the pre-screen read a settled
# entry as eligible and a loop run spent a phase concluding `stale` on #147. `update.sh --status` replaces the
# status namespace (`tools/issues/update.sh`), so by the time the park is reversed the state is gone from the
# labels; the only place it survives is the body's own record, and that record is what the reopen restores.
case_resolver_parkedTombstoneKeepsItsSettledState() {
  local tree d out log body
  tree=$(tree_with_file)
  body='## 80. A rule a cleanup removed

- **Observed** ✗: the entry this citation proved is gone; the rule is not.

- **Retired** ℹ: removed from the backlog by commit `7a6935a` (2026-09-15, "A cleanup").  The issue exists so
  that a live citation of `§80` still resolves after the file was deleted; it is not work to be done.

The rule is still cited by `app/src/main/java/com/example/Foo.kt:12`.'
  d=$(parked_tracker "$tree/fixture-gh" 7 "§80 a retired entry" "$body")
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1) ||
    fail "the resolver failed: $out"
  assert_eq "1" "$(jq -r '.restored' <<< "$out")" "the reversal restores the settled state the body keeps"
  assert_eq "0" "$(jq -r '.reopened' <<< "$out")" "and is not counted as a reopen into the queue"
  assert_eq "0" "$(recorded_count "$log" 'status/open')" "a tombstone is not reopened into the queue"
  assert_contains "$(recorded_text "$log")" "--add-label status/retired" "its own recorded state is written back"
  assert_eq "1" "$(recorded_count "$log" 'issue edit')" "one edit carries the state and the refusal label"
  assert_contains "$(recorded_text "$log")" "--remove-label status/on-hold" "and the park's state leaves it"
  assert_contains "$(recorded_text "$log")" "--remove-label agent/excluded-stale" "the stale refusal is cleared"
  assert_eq "0" "$(recorded_count "$log" 'agent/eligible')" "and it is still not authorised for the loop"
  assert_contains "$(recorded_text "$log")" "record settles it" "the comment says why it is not queued again"
}

# A restore target that is not a settled state would leave the item as readable as the queue state does, so a
# profile that declares the record's marker must declare a settled `retiredStatus` — and the run refuses before
# it writes anything, rather than reversing an item into a state the pre-screen reads as work (#681).
case_resolver_tombstoneRestoreNeedsASettledState() {
  local tree d out status log
  tree=$(tree_with_file)
  # the marker stays declared: only the restore target leaves the settled set
  jq '.roles.retiredStatus = "unverified"' "$tree/tools/tooling.json" > "$tree/tools/tooling.json.new" &&
    mv "$tree/tools/tooling.json.new" "$tree/tools/tooling.json" || fail "could not adapt the profile"
  d=$(parked_tracker "$tree/fixture-gh" 7 "§80 a retired entry" 'cites `app/src/main/java/com/example/Foo.kt:12`')
  log="$d/writes.log"
  out=$(GH_STUB_DIR="$d" GH_STUB_RECORD="$log" resolver "$tree" --apply --json --revisit-parked 2>&1); status=$?
  assert_eq "2" "$status" "the run refuses a restore target that is not settled: $out"
  assert_contains "$out" "roles.retiredStatus (unverified) is not one of roles.settledStatuses" \
    "and the refusal names the state and the set it must belong to"
  assert_eq "0" "$(recorded_count "$log" 'issue edit')" "nothing is written for the item"
}

# --------------------------------------------------------------------------- the pipeline (D6)

case_pipeline_scheduledRunRepairs() {
  local tree d out
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Foo.kt:9`' '[{"name":"agent/eligible"}]')
  # the step's command, from `.github/workflows/sensors.yml`
  out=$( cd "$tree" && GH_STUB_DIR="$d" GH_STUB_RECORD="$d/writes.log" \
    bash "$RESOLVE_ROOT/tools/issues/resolve-stale.sh" --apply --max-items 25 2>&1 ) ||
    fail "the scheduled command failed: $out"
  assert_contains "$(recorded_body "$d/writes.log" 1)" "app/src/main/java/com/example/Foo.kt:9" \
    "the scheduled run repairs the citation, so the item is eligible again"
}

case_pipeline_residueIsADeclaredRow() {
  local row cmd tree d out
  row=$(jq -c '.rows[] | select(.id == "stale-citations")' "$RESOLVE_ROOT/tools/sensors/sensors.json")
  [ -n "$row" ] || fail "the registry declares no stale-citations row"
  cmd=$(jq -r '.cmd' <<< "$row")
  [ -f "$RESOLVE_ROOT/$cmd" ] || fail "the row's command does not exist: $cmd"
  assert_eq "greater-than" "$(jq -r '.comparison' <<< "$row")" "the row compares the count against a bound"
  assert_eq "kind" "$(jq -r '.fingerprint.fields | join(",")' <<< "$row")" "and its identity is the finding's kind"
  # the command reports the resolver's own residue — run it with one unresolvable item in the tracker
  tree=$(tree_with_file)
  d=$(tracker "$tree/fixture-gh" 7 "an item" 'cites `Ghost.kt`')
  out=$( cd "$tree" && GH_STUB_DIR="$d" SENSORS_THRESHOLD=0 SENSORS_ROOT="$RESOLVE_ROOT" \
    bash "$RESOLVE_ROOT/$cmd" 2>/dev/null ) || fail "the row's command failed"
  assert_eq "violation" "$(jq -r '.verdict' <<< "$out")" "a residue above the bound is a violation"
  assert_eq "1" "$(jq -r '.measurement' <<< "$out")" "and the measurement is the count"
}
