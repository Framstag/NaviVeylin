#!/usr/bin/env bash
# Self-test for check-branch-protection.sh: one case per judgement the check makes, each with a stub `gh` that
# answers the one endpoint it reads, and a workflow written into a throwaway tree.
#
#   branch-protection#theContextIsTheJobThatRunsTheStructureCheck   the workflow's own job name, not a literal
#   branch-protection#anUnprotectedBranchIsReported                 a 404 is a report (exit 0), not a refusal
#   branch-protection#aProtectedBranchWithoutTheCheckIsRefused      a protected branch omitting it is red
#   branch-protection#aProtectedBranchWithTheCheckPasses            a required context is green
#   branch-protection#aWorkflowThatRunsNoStructureCheck             no job to watch is a layout error (exit 2)
#
# Runs offline: the stub `gh` is first on PATH and answers from a file the case writes.
set -uo pipefail

here=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$here/../.." && pwd)
check="$root/tools/check-branch-protection.sh"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

pass=0; failed=0
scratch() { mktemp -d "$work/case.XXXXXX"; }
ok() { printf 'PASS %s\n' "$1"; pass=$((pass + 1)); }
bad() { printf 'FAIL %s\n  %s\n' "$1" "$2"; failed=$((failed + 1)); }

# A stub gh: `api <path>` answers what the case wrote to `$answer`, `repo view` answers the repository.
stub() { # <dir> <answer-file>
  local dir="$1" answer="$2"
  mkdir -p "$dir/bin"
  {
    printf '#!/usr/bin/env bash\n'
    printf 'case "$1" in\n'
    printf '  repo) printf "%%s\\n" "example/repo" ;;\n'
    printf '  api) if [ -s "%s" ]; then cat "%s"; else printf "%%s\\n" "gh: Branch not protected (HTTP 404)" >&2; exit 1; fi ;;\n' "$answer" "$answer"
    printf '  *) printf "stub gh: unsupported %%s\\n" "$*" >&2; exit 1 ;;\n'
    printf 'esac\n'
  } > "$dir/bin/gh"
  chmod +x "$dir/bin/gh"
}

workflow_with() { # <file> <job-name>
  printf 'name: build\non:\n  push:\njobs:\n  build:\n    name: %s\n    runs-on: ubuntu-24.04\n    steps:\n      - run: ./gradlew build\n      - uses: actions/upload-artifact@v4\n        with:\n          path: architecture/build/test-results/test\n' "$2" > "$1"
}

case_theContextIsTheJobThatRunsTheStructureCheck() {
  local d answer out
  d=$(scratch); answer="$d/protection.json"; : > "$answer"
  workflow_with "$d/build.yml" 'Build debug APK (all ABIs)'
  stub "$d" "$answer"
  out=$(PATH="$d/bin:$PATH" bash "$check" --repo example/repo --workflow "$d/build.yml" 2>&1)
  case "$out" in
    *'Build debug APK (all ABIs)'*) ok 'branch-protection#theContextIsTheJobThatRunsTheStructureCheck' ;;
    *) bad 'branch-protection#theContextIsTheJobThatRunsTheStructureCheck' "$out" ;;
  esac
}

case_anUnprotectedBranchIsReported() {
  local d answer out status
  d=$(scratch); answer="$d/protection.json"; : > "$answer"
  workflow_with "$d/build.yml" 'Build debug APK (all ABIs)'
  stub "$d" "$answer"
  out=$(PATH="$d/bin:$PATH" bash "$check" --repo example/repo --workflow "$d/build.yml" 2>&1); status=$?
  if [ "$status" -eq 0 ] && printf '%s' "$out" | grep -q 'carries no protection'; then
    ok 'branch-protection#anUnprotectedBranchIsReported'
  else
    bad 'branch-protection#anUnprotectedBranchIsReported' "exit $status: $out"
  fi
}

case_aProtectedBranchWithoutTheCheckIsRefused() {
  local d answer out status
  d=$(scratch); answer="$d/protection.json"
  printf '{"required_status_checks":{"contexts":["some other check"]}}\n' > "$answer"
  workflow_with "$d/build.yml" 'Build debug APK (all ABIs)'
  stub "$d" "$answer"
  out=$(PATH="$d/bin:$PATH" bash "$check" --repo example/repo --workflow "$d/build.yml" 2>&1); status=$?
  if [ "$status" -eq 1 ] && printf '%s' "$out" | grep -q 'does not require'; then
    ok 'branch-protection#aProtectedBranchWithoutTheCheckIsRefused'
  else
    bad 'branch-protection#aProtectedBranchWithoutTheCheckIsRefused' "exit $status: $out"
  fi
}

case_aProtectedBranchWithTheCheckPasses() {
  local d answer out status
  d=$(scratch); answer="$d/protection.json"
  printf '{"required_status_checks":{"contexts":["Build debug APK (all ABIs)"]}}\n' > "$answer"
  workflow_with "$d/build.yml" 'Build debug APK (all ABIs)'
  stub "$d" "$answer"
  out=$(PATH="$d/bin:$PATH" bash "$check" --repo example/repo --workflow "$d/build.yml" 2>&1); status=$?
  if [ "$status" -eq 0 ] && printf '%s' "$out" | grep -q 'the structure check holds the merge'; then
    ok 'branch-protection#aProtectedBranchWithTheCheckPasses'
  else
    bad 'branch-protection#aProtectedBranchWithTheCheckPasses' "exit $status: $out"
  fi
}

case_aWorkflowThatRunsNoStructureCheck() {
  local d answer out status
  d=$(scratch); answer="$d/protection.json"; : > "$answer"
  printf 'name: build\non:\n  push:\njobs:\n  build:\n    name: Build\n    steps:\n      - run: ./gradlew assembleDebug\n' > "$d/build.yml"
  stub "$d" "$answer"
  out=$(PATH="$d/bin:$PATH" bash "$check" --repo example/repo --workflow "$d/build.yml" 2>&1); status=$?
  if [ "$status" -eq 2 ] && printf '%s' "$out" | grep -q 'runs no job that names the architecture module'; then
    ok 'branch-protection#aWorkflowThatRunsNoStructureCheck'
  else
    bad 'branch-protection#aWorkflowThatRunsNoStructureCheck' "exit $status: $out"
  fi
}

case_theContextIsTheJobThatRunsTheStructureCheck
case_anUnprotectedBranchIsReported
case_aProtectedBranchWithoutTheCheckIsRefused
case_aProtectedBranchWithTheCheckPasses
case_aWorkflowThatRunsNoStructureCheck

printf 'check-branch-protection-selftest: %s passed, %s failed\n' "$pass" "$failed"
[ "$failed" -eq 0 ]
