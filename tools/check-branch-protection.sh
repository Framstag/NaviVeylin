#!/usr/bin/env bash
# The structure check's other half: the merge. `:architecture:test` reddens the gate, and the gate is what a
# person reads — but nothing on `main` *requires* it, so a deliberately red branch can be merged by anyone who
# ignores the red. The hole is closed by a required status check, which is an owner's repository setting, and
# this script is the only way to see whether that setting is in place (issue #1279, epic #838's task 5.2).
#
# What it reads, and why each group is its own assertion:
#
#   * the **context** the check must require — derived from the workflow that runs the structure check, never
#     spelled here: `--workflow` is searched for the job whose steps name the architecture module (its Gradle
#     task or its results directory), and that job's `name:` (or its key when it has none) is the status context
#     GitHub reports. A literal in this script would be a second copy of a name the workflow owns, red from the
#     day somebody renames the job;
#   * the branch's **protection** — `gh api repos/<owner>/<name>/branches/<branch>/protection`;
#   * the **required status checks** — the set the protection carries, compared against that context.
#
# A branch that carries no protection at all is *reported*, not refused: the finding is real (nothing enforces
# the check) but it is an owner's setting rather than a defect in this tree, and a check that reddens the gate
# for a setting nobody can commit would be red for everyone until somebody with admin rights acts. Exit 0 with
# the line that says so, so the report names the gap. A protected branch whose required set omits the context
# **is** refused — that is a setting that exists and is wrong, and it can be fixed in one click.
#
# Reads the workflow and one API endpoint: no build, no device. Exit 0 when the context is required or the branch
# is unprotected, 1 when a protected branch omits it, 2 on a usage error, 3 when the tracker cannot be read.
#
# Usage: check-branch-protection.sh [--repo <owner/name>] [--branch <name>] [--workflow <path>] [--required <context>]
set -uo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
repo=""
branch="main"
workflow="$root/.github/workflows/build.yml"
required=""
while [ $# -gt 0 ]; do
  case "$1" in
    --repo) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf 'check-branch-protection: %s needs a value\n' "$1" >&2; exit 2; }
            repo="$2"; shift 2 ;;
    --branch) [ $# -ge 2 ] || { printf 'check-branch-protection: %s needs a value\n' "$1" >&2; exit 2; }
            branch="$2"; shift 2 ;;
    --workflow) [ $# -ge 2 ] || { printf 'check-branch-protection: %s needs a value\n' "$1" >&2; exit 2; }
            workflow="$2"; shift 2 ;;
    --required) [ $# -ge 2 ] || { printf 'check-branch-protection: %s needs a value\n' "$1" >&2; exit 2; }
            required="$2"; shift 2 ;;
    -h|--help) sed -n '2,29p' "${BASH_SOURCE[0]}"; exit 0 ;;
    *) printf 'check-branch-protection: unknown argument %s\n' "$1" >&2; exit 2 ;;
  esac
done

# The status context, read off the workflow that runs the structure check: the job whose steps name
# `:architecture`, and the name GitHub reports for it. A workflow carrying no such job is a layout error —
# the check this script exists for is not run anywhere, so there is nothing for a required status to watch.
derive_context() { # <workflow path> → the context, or nothing
  local file="$1"
  [ -f "$file" ] || return 1
  awk '
    # a job starts at two spaces of indent under `jobs:`; its `name:` is the status context when it has one
    /^jobs:/ { in_jobs = 1; next }
    in_jobs && /^  [A-Za-z0-9_-]+:/ {
      if (job_key != "" && runs != "") { print (job_name != "" ? job_name : job_key); exit }
      job_key = $1; sub(/:$/, "", job_key); job_name = ""; runs = ""
      next
    }
    in_jobs && /^    name:/ { job_name = $0; sub(/^    name:[ ]*/, "", job_name); next }
    in_jobs && /architecture\// { runs = "yes"; next }
    END { if (job_key != "" && runs != "") print (job_name != "" ? job_name : job_key) }
  ' "$file" 2>/dev/null | head -1
}

if [ -z "$required" ]; then
  required=$(derive_context "$workflow")
  [ -n "$required" ] || {
    printf 'check-branch-protection: the workflow runs no job that names the architecture module (%s), so there is no structure check for a required status to watch\n' "$workflow" >&2
    exit 2
  }
fi

if [ -z "$repo" ]; then
  repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null)
  [ -n "$repo" ] || { printf 'check-branch-protection: no repository — pass --repo, or authenticate gh\n' >&2; exit 3; }
fi

protection=$(gh api "repos/$repo/branches/$branch/protection" 2>&1)
status=$?
if [ "$status" -ne 0 ]; then
  case "$protection" in
    *'Branch not protected'*|*'HTTP 404'*)
      printf 'branch-protection: %s/%s carries no protection — nothing on the branch requires "%s", so a red gate can be merged by anyone who ignores it (issue #1279)\n' \
        "$repo" "$branch" "$required"
      exit 0
      ;;
  esac
  printf 'check-branch-protection: the tracker did not answer for %s/%s (%s)\n' "$repo" "$branch" "$protection" >&2
  exit 3
fi

# The set of contexts the protection requires, one per line: `/required_status_checks/contexts`.
set_list=$(printf '%s' "$protection" | jq -r '.required_status_checks.contexts // [] | .[]' 2>/dev/null)
if printf '%s\n' "$set_list" | grep -Fxq -- "$required"; then
  printf 'branch-protection: %s/%s requires "%s" — the structure check holds the merge\n' "$repo" "$branch" "$required"
  exit 0
fi

printf 'check-branch-protection: %s/%s is protected but does not require "%s" — the required set is [%s], so the structure check is enforced by nothing (issue #1279)\n' \
  "$repo" "$branch" "$required" "$(printf '%s' "$set_list" | tr '\n' ' ' | sed -e 's/ $//')" >&2
exit 1
