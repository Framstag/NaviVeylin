#!/usr/bin/env bash
# Shared helpers for the issue tooling.
#
# Two rules are implemented here for every script, because a rule re-implemented per script is a rule that
# drifts (design D8, D11):
#
#   * the exit codes are the contract — 0 acted or a deliberate no-op, 2 usage/malformed input,
#     3 policy refusal, 4 a duplicate or an already-present marker (reported, not an error),
#     75 the tracker could not be reached, so no answer exists (#231);
#   * the project is discovered, never told: the root from the working tree, the repository from the
#     authenticated `gh` (with a git fallback), the profile from `<root>/tools/tooling.json`. No script
#     takes a project name, a repository or a path as a required argument, and `--profile <path>` is the
#     only override: it layers its own top-level keys over the working tree's profile rather than replacing
#     the document (#1814), so a profile naming only `baseBranch` keeps the default allowlist and roles. The
#     environment never decides the project.
#
# `issues_resolve` is called once, at the top of a script, and *not* inside a command substitution: a
# failure inside `$( )` would exit a subshell and be swallowed, leaving an empty root that silently
# resolves to `/`. Discovery therefore writes globals and dies in the caller's own shell.
#
# Usage: `source lib.sh`, or run `lib.sh discover` to see what the discovery rule resolves.
set -uo pipefail

ISSUES_EXIT_OK=0
ISSUES_EXIT_USAGE=2
ISSUES_EXIT_POLICY=3
ISSUES_EXIT_DUPLICATE=4

# The engine's own directory — where the Java core lives. The project facts are resolved from the working
# tree instead, so the engine can run inside somebody else's project.
ISSUES_LIB_DIR=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
ISSUES_CORE_DIR="$ISSUES_LIB_DIR/core"

ISSUES_ROOT=""
ISSUES_REPO=""
ISSUES_PROFILE=""
ISSUES_PROFILE_SOURCE=""

issues_die() {
  printf '%s\n' "$*" >&2
  exit "$ISSUES_EXIT_USAGE"
}

# need_value FLAG [VALUE...] — a flag arm's own argv, passed as `need_value "$@"` before the arm reads "$2".
#
# A value whose flag was written without it is a usage error, and it is one *before* the arm consumes the two
# words. The shape it replaces was `--push) push="${2:-}"; shift 2 ;;`: `shift 2` with one word left fails,
# leaves `$#` unchanged and re-enters the same iteration for ever, so the parser never returns and the
# validation after the loop that would have refused the empty value is never reached (issue #190: `run.sh
# --items 100 --minutes 480 --push` printed nothing, stdout and stderr both empty, until it was killed by
# hand). A word that is itself a flag is refused as a value too, so `--items --minutes 30` names `--items`
# instead of reading `--minutes` as the count; no flag of this tooling takes a value that begins with `--`.
# Nothing is shifted here — the arm keeps its own `shift` — and the tool is named as `$0` names it, so one
# message shape serves every script that sources this library and the ones that source `loop/lib.sh` or
# `sensors/lib.sh` through it.
need_value() {
  local flag="${1:-}" tool
  if [ $# -lt 2 ] || [ "${2#--}" != "$2" ]; then
    tool=${0##*/}
    issues_die "${tool%.sh}: $flag needs a value"
  fi
}

issues_note() {
  printf '%s\n' "$*" >&2
}

# A failure that is the transport's, not the tracker's answer: the request never arrived, or its reply was
# cut off. What `gh` prints for those — a TCP timeout, a DNS failure, a reset or refused connection, a TLS
# or response timeout, a 5xx, GitHub's secondary rate limit — is retried. Everything else (400, 401, 403
# policy, 404, a validation refusal) is the tracker *answering*, and retrying it would only repeat the
# answer, so it is passed straight through (issue #231).
ISSUES_GH_TRANSIENT_RE='i/o timeout|dial tcp|no such host|temporary failure in name resolution|network is unreachable|connection reset|connection refused|unexpected EOF|TLS handshake timeout|timeout awaiting response|context deadline exceeded|HTTP 50[0-9]|502 Bad Gateway|503 Service Unavailable|504 Gateway Timeout|secondary rate limit'

issues_gh_transient() { # <the failed call's stderr>
  printf '%s' "$1" | grep -qE "$ISSUES_GH_TRANSIENT_RE"
}

# Every `gh` call the tooling makes goes through this one seam (issue #231). A transient failure is retried
# with the backoff `ISSUES_GH_RETRY_DELAYS` names — three retries after the first attempt by default (5 s,
# 20 s, 60 s) — and a failure that survives them is reported as *unknown*: exit `ISSUES_EXIT_UNREACHABLE`
# with `tracker-unreachable` on stderr, which a caller can branch on, rather than the empty answer a caller
# used to read as "the tracker says no" (that is what turned one 182-minute run's timeout into a policy
# verdict about an item).
#
# It is a shell *function* named `gh`, so no existing call site had to be edited; the real CLI is reached by
# `command gh`, which skips functions. A *new* call site can still bypass the seam by writing `command gh`
# itself, so the tooling keeps the rule rather than a mechanism: no call site does, and the self-test's
# `lib#onlyTheSeamCallsTheRealCli` is what notices a new one that does.
#
# Two calls are exempt because each one is an *append*: the tracker may have accepted it before the socket
# died, so a retry would file the same finding or post the same comment a second time. Their failure is
# therefore passed straight to the caller, which must not read it as "nothing happened".
ISSUES_GH_RETRY_DELAYS="${ISSUES_GH_RETRY_DELAYS-5 20 60}"
ISSUES_EXIT_UNREACHABLE=75

gh() {
  local errfile status err delay attempt=1
  case " $* " in
    *" issue comment "*|*" issue create "*) command gh "$@"; return $? ;;
  esac
  errfile=$(mktemp) || { command gh "$@"; return $?; }
  while :; do
    if command gh "$@" 2>"$errfile"; then
      rm -f "$errfile"
      return 0
    else
      status=$?
    fi
    err=$(cat "$errfile")
    if ! issues_gh_transient "$err"; then
      printf '%s\n' "$err" >&2
      rm -f "$errfile"
      return "$status"
    fi
    delay=$(printf '%s\n' $ISSUES_GH_RETRY_DELAYS | sed -n "${attempt}p")
    if [ -z "$delay" ]; then
      printf 'tracker-unreachable: gh %s did not answer after %s attempt(s) — %s\n' \
        "${1:-}" "$attempt" "${err##*$'\n'}" >&2
      rm -f "$errfile"
      return "$ISSUES_EXIT_UNREACHABLE"
    fi
    printf 'tracker: gh %s failed transiently, retrying in %ss — %s\n' \
      "${1:-}" "$delay" "${err##*$'\n'}" >&2
    sleep "$delay"
    attempt=$((attempt + 1))
  done
}

# The repository: asked of `gh`, with `git remote get-url origin` as the fallback, so the tooling works
# with no network and no token for everything that does not need GitHub.
issues_repo_of() {
  # The tree answers first (issue #1312): `git remote get-url origin` is a few milliseconds and offline, while
  # `gh repo view` is a network round trip paid by **every** tooling call — the entry's start makes several, and the
  # preflight alone pays two (the repo read and the identity read). The forge is asked only when the remote names no
  # repository, which is the case the old order could not tell apart from a remote it simply had not read yet.
  local repo url
  url=$(git remote get-url origin 2>/dev/null) || url=""
  case "$url" in
    git@*:*) repo=${url#*:} ;;
    *://*/*) repo=${url#*://*/} ;;
    *) repo="" ;;
  esac
  repo=${repo%.git}
  if [ -z "$repo" ]; then
    repo=$(gh repo view --json nameWithOwner --jq .nameWithOwner 2>/dev/null) || repo=""
  fi
  printf '%s\n' "$repo"
}

# Resolve the project once: root from the working tree, repo from `gh`, profile from the root.
issues_resolve() {
  local override="${1:-}"
  local root default
  root=$(git rev-parse --show-toplevel 2>/dev/null) || {
    printf 'issues: not inside a git working tree — run this from the project you mean to act on\n' >&2
    exit "$ISSUES_EXIT_USAGE"
  }
  ISSUES_ROOT="$root"
  ISSUES_REPO=$(issues_repo_of)
  if [ -n "$override" ]; then
    [ -f "$override" ] || issues_die "issues: --profile $override does not exist"
    ISSUES_PROFILE_SOURCE="$override"
    default="$ISSUES_ROOT/tools/tooling.json"
    if [ -f "$default" ] && [ "$override" != "$default" ]; then
      ISSUES_PROFILE=$(issues_layer_profile "$default" "$override") || exit "$ISSUES_EXIT_USAGE"
    else
      ISSUES_PROFILE="$override"
    fi
  else
    ISSUES_PROFILE="$ISSUES_ROOT/tools/tooling.json"
    ISSUES_PROFILE_SOURCE="$ISSUES_PROFILE"
  fi
}

# The profile an explicit `--profile <path>` resolves to: the override's top-level keys laid over the working
# tree's own profile (#1814). `--profile` names an override of one project fact or a few, not a replacement of
# the whole document, so a document carrying only `baseBranch` keeps the default allowlist and roles — while a
# key the override does name (`allowedAuthors`, `roles`) replaces the default value whole.
issues_layer_profile() { # <default> <override> → the layered profile path
  local default="$1" override="$2" cache_dir key merged tmp
  cache_dir="${ISSUES_CORE_CACHE:-${TMPDIR:-/tmp}/issues-core}/profile-layer"
  key=$( (sha256sum "$default" "$override" 2>/dev/null || cksum "$default" "$override") \
    | (sha256sum 2>/dev/null || cksum) | tr -d ' ' | cut -c1-16 )
  merged="$cache_dir/$key.json"
  if [ -f "$merged" ]; then
    printf '%s\n' "$merged"
    return 0
  fi
  mkdir -p "$cache_dir" 2>/dev/null || true
  tmp=$(mktemp "$cache_dir/.layer.XXXXXX" 2>/dev/null) || tmp=$(mktemp) || {
    printf 'issues: cannot write the layered profile for --profile %s\n' "$override" >&2
    return 1
  }
  if ! jq -s '.[0] + .[1]' "$default" "$override" > "$tmp" 2>/dev/null; then
    rm -f "$tmp"
    printf 'issues: --profile %s is not a JSON object that can be layered over %s\n' "$override" "$default" >&2
    return 1
  fi
  if ! mv "$tmp" "$merged" 2>/dev/null; then
    if ! cat "$tmp" > "$merged" 2>/dev/null; then
      rm -f "$tmp"
      printf 'issues: cannot write the layered profile for --profile %s\n' "$override" >&2
      return 1
    fi
    rm -f "$tmp"
  fi
  printf '%s\n' "$merged"
}

# The identity the tooling runs as — the attributable term of the gate. It has three outcomes, and the
# first two used to be the same empty string: a login (the tracker answered), an empty string with status 0
# (the tracker answered and names no identity — a refusal), and `ISSUES_EXIT_UNREACHABLE` (the read failed, so
# no policy verdict may be given). `issues_preflight` and `policy.sh` read the third (#231); a call site that
# captures the login itself would fold it back into the first, so none does (#1822).
issues_login() {
  local login status
  login=$(gh api user --jq .login 2>/dev/null)
  status=$?
  if [ "$status" -eq 0 ]; then
    printf '%s\n' "$login"
    return 0
  fi
  # Every failure of the read — the transport's, and the tracker's own answer the retry seam passes straight
  # through — means no identity was read, so no policy verdict may be given: the status of its own, 75, that
  # no path reads as allow or as refuse (#1822). An empty login with status 0 stays the tracker's answer
  # that names no identity, and that one is a refusal.
  return "$ISSUES_EXIT_UNREACHABLE"
}

# The issue types the account declares, one name per line, enabled ones only (`guidelines/Backlog.md` §3,
# capability `issue-backlog`). This is **not** a vocabulary this repository may spell: a type is GitHub's,
# account-scoped configuration, so the writer asks the tracker which names it may use instead of keeping a copy
# that drifts. The read exists because `gh --type` is not safe on its own — measured 2026-11-12: `gh issue create
# --type Bogus` filed issue #874 *and then* printed `type "Bogus" not found; available types: Task, Bug, Feature`,
# so a typo leaves an untyped item behind. A read that cannot be made returns the seam's status rather than an
# empty list, because "this account declares no types" and "the tracker did not answer" are different facts and
# only the first may refuse a name (`Backlog.md` I17).
issues_declared_types() {
  local repo="${ISSUES_REPO:-}" owner name status=0
  [ -n "$repo" ] || return 1
  owner="${repo%%/*}"; name="${repo#*/}"
  gh api graphql \
    -f query='query($owner: String!, $name: String!) { repository(owner: $owner, name: $name) { issueTypes(first: 25) { nodes { name isEnabled } } } }' \
    -f owner="$owner" -f name="$name" \
    --jq '.data.repository.issueTypes.nodes[]? | select(.isEnabled) | .name' || status=$?
  return "$status"
}

# Rewrite one comment in place (issue #1306): the write a rolling status comment needs — one body edited at the
# id it was posted under, so six transitions of one item are one record and not six. The comment is read first and
# the call is refused when it hangs on a different issue, because the id is a number a person copies and rewriting
# another item's record is the one failure this verb must not have. `issues_refuse` names the refusal the way every
# other write refusal does, and nothing is written when it fires.
issues_edit_comment() { # <issue-number> <comment-id> <body> → 0 written, or the refusal's status
  local number="${1:-}" id="${2:-}" body="${3:-}" repo owner name found status=0
  repo="${ISSUES_REPO:-}"
  [ -n "$repo" ] || return 1
  owner="${repo%%/*}"; name="${repo#*/}"
  found=$(gh api "repos/$owner/$name/issues/comments/$id" --jq '[(.issue_url // ""), (.body // "")] | @tsv' 2>/dev/null) || status=$?
  if [ "$status" -ne 0 ]; then
    issues_refuse comment-unread "the tracker did not answer for comment $id, so nothing was rewritten"
    return $?
  fi
  case "${found%%$'\t'*}" in
    */issues/"$number") ;;
    *)
      issues_refuse comment-elsewhere "comment $id does not hang on #$number — it belongs to ${found%%$'\t'*}, which is another item, and nothing was rewritten"
      return $?
      ;;
  esac
  gh api -X PATCH "repos/$owner/$name/issues/comments/$id" -f body="$body" >/dev/null 2>&1 || {
    issues_refuse comment-unwritten "the tracker did not take the rewrite of comment $id"
    return $?
  }
  printf 'edited comment %s on #%s\n' "$id" "$number"
}

# An issue's node id: the handle every mutation that changes one item takes (they speak `ID!`, never a number).
# A read that fails prints nothing and returns non-zero, so the caller decides what an unread handle means.
issues_issue_node_id() { # <number> → the id, or nothing
  gh issue view "$1" --json id --jq .id 2>/dev/null
}

# The tracker's own classification reads (#911): the type name an issue carries and its parent's number. Both
# print nothing when the tracker carries no value or cannot answer, so the caller decides what an empty answer
# means — a missing type on a child of a container is the invariant, an unreadable parent leaves the check alone.
issues_issue_type() { # <number> → the issue type name, or nothing
  gh issue view "$1" --json issueType --jq '.issueType.name? // ""' 2>/dev/null
}

issues_issue_parent() { # <number> → the parent issue number, or nothing
  gh issue view "$1" --json parent --jq '.parent.number? // ""' 2>/dev/null
}

# Write one dependency edge. The tracker holds it natively — `Issue.blockedBy` reads it and `addBlockedBy` writes
# it — so nothing in the item's body carries the relation and nothing has to parse prose (#919).
issues_blocked_by_add() { # <issue-id> <blocking-issue-id>
  gh api graphql \
    -f query='mutation($issue: ID!, $blocking: ID!) { addBlockedBy(input: { issueId: $issue, blockingIssueId: $blocking }) { clientMutationId } }' \
    -f issue="$1" -f blocking="$2" >/dev/null
}

# Run one of the core's classes. The core is Java with no Gradle source set and no build system (design D1),
# but it is **compiled once and then run from the class path**, never handed to the single-file source
# launcher: `java core/Foo.java` resolves Foo's siblings only on some JDKs — JDK 27 finds them, JDK 21 does
# not, so every script that ran fine on the author's machine failed in CI with `cannot find symbol Json`
# (measured 2026-10-17: 13 of 33 self-test cases red under JDK 21, 0 under JDK 27). `javac` is the JDK the
# caller already has, and the build is cached by the sources' own digest, so it costs one compile.
# The cache directory's name carries no project value — the engine may not name one
# (`lib#noProjectValueInTheEngine` caught the first attempt); the sources' digest is what keys it.
ISSUES_CORE_CACHE="${ISSUES_CORE_CACHE:-${TMPDIR:-/tmp}/issues-core}"

issues_core_classes() { # print the class directory for the current sources, compiling at most once
  # a caller that has already compiled the core (the self-test does) hands its directory in, so nothing is
  # compiled twice and the tooling runs exactly the classes the caller verified
  if [ -n "${ISSUES_CORE_CLASSES:-}" ]; then
    printf '%s\n' "$ISSUES_CORE_CLASSES"
    return 0
  fi
  local digest dir staging
  if command -v sha256sum >/dev/null 2>&1; then
    digest=$(cat "$ISSUES_CORE_DIR"/*.java | sha256sum | cut -c1-16)
  else
    digest=$(cat "$ISSUES_CORE_DIR"/*.java | cksum | tr -d ' ' | cut -c1-16)
  fi
  # `--release 17` makes the class files loadable by any JDK that can run the selftest, and the key carries
  # the release, so a cache built by a newer JDK can never be handed to an older one (measured 2026-10-17:
  # a JDK-27 build left class-file v71 in a shared cache and every JDK-21 run died on LinkageError)
  dir="$ISSUES_CORE_CACHE/17-$digest"
  if [ ! -d "$dir" ]; then
    staging="$ISSUES_CORE_CACHE/.staging.$$"
    mkdir -p "$staging" || return 1
    javac --release 17 -d "$staging" "$ISSUES_CORE_DIR"/*.java >&2 || { rm -rf "$staging"; return 1; }
    # a parallel invocation may have won the race: then its directory is the one to use
    mv "$staging" "$dir" 2>/dev/null || rm -rf "$staging"
  fi
  [ -d "$dir" ] || return 1
  printf '%s\n' "$dir"
}

issues_core() {
  local class="$1"; shift
  local classes
  classes=$(issues_core_classes) ||
    issues_die "issues: the Java core does not compile — JDK 17 or newer (javac) is required to run these scripts"
  java -cp "$classes" "$class" "$@"
}

# Read one section of the resolved profile — once per file content and section, not once per process (issue #1312).
#
# The core is what validates a profile: a namespace the tooling does not know, a value outside `[a-z0-9-]`, a missing
# namespace. That reading costs a JVM boot, and a start made **24** of them for the same sections of the same file
# (measured 2026-12-14: 47 boots in one item walk, 24 of them `Profile`). Nothing about a profile changes between two
# processes that run in the same tree, so the validated answer is kept beside the tree it was read from, keyed by the
# file's own digest: the first call of a fresh profile pays the boot and every later one reads the answer.
#
# The cache is a file, not a variable, because the processes that read it are separate: a start is a chain of
# `bash tools/issues/*.sh`, and a variable would die with the process that set it. A stale key is impossible — the key
# *is* the content — and a partially written file is impossible: the answer is written under a name of its own and
# renamed, which is the same shape the class cache uses.
issues_profile_value() {
  local section="$1" cache key tmp
  # No cache when the profile or the tree cannot be named: an engine that guessed a path would be reading a file it
  # did not choose. The boot is then the old behaviour, which is correct and merely slow.
  if [ -n "${ISSUES_PROFILE:-}" ] && [ -f "$ISSUES_PROFILE" ] && [ -n "${ISSUES_ROOT:-}" ] && [ -d "$ISSUES_ROOT" ]; then
    key=$(cat "$ISSUES_PROFILE" 2>/dev/null | (sha256sum 2>/dev/null || cksum) | tr -d ' ' | cut -c1-16)
    # Beside the class cache, not inside the project: the key is the profile's own content, so two projects that carry
    # the same profile share one answer and two that differ never do — and a throwaway project (every case of the
    # suite builds one) does not re-pay a boot the previous case already paid.
    cache="${ISSUES_CORE_CACHE:-${TMPDIR:-/tmp}/issues-core}/profile/$key.$section"
    if [ -f "$cache" ]; then
      cat "$cache"
      return 0
    fi
    mkdir -p "${cache%/*}" 2>/dev/null || true
    if tmp=$(mktemp "${cache%/*}/.profile.XXXXXX" 2>/dev/null); then
      if issues_core Profile "$ISSUES_PROFILE" "$section" > "$tmp" 2>/dev/null; then
        mv "$tmp" "$cache" 2>/dev/null || rm -f "$tmp"
        cat "$cache" 2>/dev/null
        return 0
      fi
      rm -f "$tmp"
    fi
    # A profile the core refuses is refused the same way it always was: the boot ran, and its refusal is printed.
    issues_core Profile "$ISSUES_PROFILE" "$section"
    return $?
  fi
  issues_core Profile "$ISSUES_PROFILE" "$section"
}

# Print a refusal with its reason code and stop with the policy exit code.
issues_refuse() {
  local reason="$1" detail="${2:-}"
  if [ -n "$detail" ]; then
    printf '%s: %s\n' "$reason" "$detail"
  else
    printf '%s\n' "$reason"
  fi
  exit "$ISSUES_EXIT_POLICY"
}

# Check a label set against the profile: a reserved label, then the closed vocabulary. Callers pass the
# labels a write is about to set, whatever flag or field produced them.
issues_check_labels() {
  local profile="$1"; shift
  [ "$#" -gt 0 ] || return 0
  local out status
  out=$(issues_core Policy labels --profile "$profile" "$@" 2>&1)
  status=$?
  if [ "$status" -eq 3 ]; then
    printf '%s: %s\n' "${out%%:*}" "${out#*: }"
    exit "$ISSUES_EXIT_POLICY"
  fi
  [ "$status" -eq 0 ] || issues_die "issues: policy check failed: $out"
}

# The gate's preflight: refuse to run at all when the identity is not on the allowlist.
#
# The login is read *here*, not by the caller, because this is the one path where the read has a policy
# meaning: an assignment in the caller (`login=$(issues_login)`) captures the empty string of an outage and
# discards the status that says so, and every write path then reported `author-not-allowlisted` for a network
# failure (#231). Reading it here makes the distinction unlosable by a call site.
issues_preflight() {
  local profile="$1" login out status
  login=$(issues_login)
  status=$?
  if [ "$status" -eq "$ISSUES_EXIT_UNREACHABLE" ]; then
    printf 'tracker-unreachable: the tracker API did not answer — no identity could be read, so no policy verdict is available\n' >&2
    exit "$ISSUES_EXIT_UNREACHABLE"
  fi
  out=$(issues_core Policy preflight --profile "$profile" --login "$login" 2>&1)
  status=$?
  if [ "$status" -eq 3 ]; then
    printf '%s: %s\n' "${out%%:*}" "${out#*: }"
    exit "$ISSUES_EXIT_POLICY"
  fi
  [ "$status" -eq 0 ] || issues_die "issues: preflight failed: $out"
}

# How many items the tracker holds: the set a whole-tracker read has to cover (#1093). `all` counts every state,
# `open` the backlog the repairs walk (#1096). A second argument scopes the count to one label's set — the set one
# reader owns: the label a check row declares is the whole selection, so the window the row's read asks for is the
# row's own set rather than the tracker's (#1097).
issues_set_count() { # [open|all] [label] → how many items the set holds
  local scope="${1:-all}" label="${2:-}" states query repo="${ISSUES_REPO:-}" owner name set
  case "$scope" in
    all) states='[OPEN, CLOSED]' ;;
    open) states='[OPEN]' ;;
    *) issues_die "issues_set_count: unknown scope '$scope' — it counts all or open" ;;
  esac
  [ -n "$repo" ] ||
    issues_die "the tooling could not resolve the repository — the issue set cannot be counted"
  owner="${repo%%/*}"; name="${repo#*/}"
  # The label is a declared variable and a passed one, and both halves have to follow it: a query that names no
  # `$label` refuses the variable it does not declare.
  if [ -n "$label" ]; then
    query='query($owner: String!, $name: String!, $label: String!) { repository(owner: $owner, name: $name) { issues(states: '"$states"', labels: [$label]) { totalCount } } }'
    set=$(gh api graphql \
      -f query="$query" \
      -f owner="$owner" -f name="$name" -f label="$label" \
      --jq '.data.repository.issues.totalCount') || return $?
  else
    query='query($owner: String!, $name: String!) { repository(owner: $owner, name: $name) { issues(states: '"$states"') { totalCount } } }'
    set=$(gh api graphql \
      -f query="$query" \
      -f owner="$owner" -f name="$name" \
      --jq '.data.repository.issues.totalCount') || return $?
  fi
  case "$set" in
    ''|*[!0-9]*)
      issues_die "the tracker did not answer how many issues it holds (got '$set') — there is no set to cover" ;;
  esac
  printf '%s\n' "$set"
}

# The live issue list, as the dedup and selection queries read it.
#
# The window is the tracker's own count plus one unless the caller names one (#1093): `gh issue list` answers
# newest-created first, so the fixed 400 asked for here dropped the oldest items while every caller reported the
# set as read. The one item beyond the count is what makes a full read visible — `issues_page_records` refuses a
# read that comes back that full, and a caller that counts for itself passes the window it counted.
#
# `state` and `issueType` are asked for beside the fields the dedup reads, because `tools/issues/list.sh` answers its
# closed and untyped selectors from this same answer rather than paying a second read of its own (#1095).
issues_issue_list() { # [<window>] → the issue list
  local window="${1:-}" count
  if [ -z "$window" ]; then
    count=$(issues_set_count) || exit $?
    window=$((count + 1))
  fi
  gh issue list --state all --limit "$window" --json number,title,labels,body,author,state,issueType
}

# The same list over the set the tracker counts, for a caller that answers with items rather than with a page
# (#1095): the window is `issues_set_window all`, and an answer that comes back that full is refused as
# `issue-set-uncovered` by `issues_set_covered` instead of being reported as the set. `issues_page_records` keeps
# its own read because it decodes every body into a scratch directory, which a listing does not.
issues_issue_list_whole() { # → the counted set's issue list
  local window issues count
  window=$(issues_set_window all) || return $?
  issues=$(issues_issue_list "$window") || return $?
  count=$(printf '%s' "$issues" | jq 'length')
  # A diagnostic on stderr, for the reason `issues_page_records` gives: the read is taken inside a command
  # substitution, and a refusal on stdout would be answered as if it were the list.
  issues_set_covered "$((window - 1))" "$window" "$count"
  printf '%s\n' "$issues"
}

# The window a whole-set read asks for: the counted set plus one, so that a read which comes back that full is
# visible to `issues_set_covered` (#1093). `open` scopes it to the backlog, `all` to every state (#1096); a label
# scopes it to that label's set, which is the set the read that follows is scoped by too (#1097).
issues_set_window() { # [open|all] [label] → the counted set plus one
  local set
  set=$(issues_set_count "${1:-all}" "${2:-}") || exit $?
  printf '%s\n' "$((set + 1))"
}

# The refusal a whole-set read owes when the tracker answered as full as the window it was asked for (#1093): `gh
# issue list` answers newest-created first, so a read that fills its own window proves nothing about the items
# below it, and a caller that reported it would report a set it did not cover. One implementation, because the
# pass's reader and the three readers that decide on the set (#1096) must refuse in one voice.
issues_set_covered() { # <counted set> <window> <items read>
  local set="$1" window="$2" count="$3"
  case "$count" in
    ''|*[!0-9]*) issues_die "the tracker answer is not a countable issue array" ;;
  esac
  [ "$count" -lt "$window" ] ||
    issues_refuse "issue-set-uncovered" \
      "the tracker reports $set issue(s) and the read came back full at $count — refusing a set the read could not cover" >&2
}

# --------------------------------------------------------------------------- the state namespace
#
# A state write replaces the namespace's value: two `status/*` labels on one issue make every status query
# answer twice, so the write that sets a state is also the write that removes the value it displaces. The scan
# lives here because it has two writers — `update.sh` and `reopen.sh` — and two copies of it would drift; the
# namespace *name* is the contract, which is why the portability check reads the names and forbids only the
# project's values (`check-portability.sh`, "the vocabulary"). A settled value is not displaced by a routine
# write at all (`issues_status_settled_guard`, below), which is the second half of the same rule.
ISSUES_STATUS_NAMESPACE="status"

# issues_status_prefix → the status namespace as a label prefix, e.g. `status/`. Reading the profile starts a
# JVM, so a writer resolves it once into a variable and passes it on; the function refuses to answer before
# `issues_resolve`, because a prefix without its separator (`status` instead of `status/`) would silently make
# the scan match nothing at all.
issues_status_prefix() {
  [ -n "${ISSUES_PROFILE:-}" ] ||
    issues_die "issues: the profile is not resolved — call issues_resolve before issues_status_prefix"
  printf '%s%s\n' "$ISSUES_STATUS_NAMESPACE" "$(issues_profile_value namespaceSeparator)"
}

# The profile's author allowlist as a compact JSON array. Every reader of an issue's comments filters through it:
# only a comment an allowlisted author wrote may influence the tooling or the loop, and no other comment reaches a
# script, a queue or a work package. One reader, so the rule cannot drift between the queue, the package and the
# sensors.
issues_allowed_authors_json() { # [<profile>] → ["…"]
  local profile="${1:-${ISSUES_PROFILE:-}}"
  [ -n "$profile" ] && [ -f "$profile" ] || return 1
  jq -c '.allowedAuthors // []' "$profile" 2>/dev/null
}

# An issue (or an array of issues) with every comment from an author outside the profile's allowlist removed. The
# author is the comment's own `author.login`: an object that names no author is dropped too, like an unlisted one,
# because attribution is the condition of trust and an unattributed comment has none.
issues_filter_comments() { # <issue-or-issues-json> [<profile>] → the same JSON, comments filtered
  local json="${1:-}" authors
  authors=$(issues_allowed_authors_json "${2:-${ISSUES_PROFILE:-}}") || return 1
  printf '%s' "$json" | jq -c --argjson allowed "$authors" '
    def allowed_comments:
      if type == "object" then
        .comments = [ (.comments // [])[]?
                      | select((.author.login // "") as $a | $allowed | index($a) != null) ]
      else . end;
    if type == "array" then map(allowed_comments) else allowed_comments end'
}

# issues_labels_of <issue-json> → the issue's labels, one per line. Both spellings are accepted: the API
# returns objects with a `name`, and a fixture may carry the bare string.
issues_labels_of() {
  jq -r '[.labels[]? | if type == "string" then . else .name end] | .[]' <<< "${1:-}"
}

# The question a comment carries (issue #243). The run's escalation comment opens with its verdict word
# (`needs-decision`), then a blank line, then the sentence — so "the first non-empty line" is the verdict, and an
# answer quoting it binds to `<!-- answers: needs-decision -->`. The sentence is the line the run marks
# `**The decision:**`, and only a comment without that marker falls back to its first non-empty line.
#
# One program, read by the queue and the answer path below; `tools/issues/core/WorkPackage.java` restates it, because
# the core is standalone Java — the two are held together by asserting the same fixture in
# `decisions#theQuestionIsNotTheVerdictWord` and `WorkPackage#questionIsNotTheVerdictWord`.
ISSUES_QUESTION_JQ='split("\n")
  | map(select(test("\\S")))
  | (map(select(startswith("**The decision:**"))) | .[0]) // .[0] // ""'

issues_question_of() { # <comment-json> → the question it carries, one line
  local json="${1:-}"
  [ -n "$json" ] || json='{}'
  printf '%s' "$json" | jq -r '.body // "" | '"$ISSUES_QUESTION_JQ"
}

# The two halves an answer is made of (issue #845): the line the decision is recorded on, and the marker that binds
# that line to the question it answers. `answer.sh` writes them, `decisions.sh` reads them and `tools/issues/create.sh`
# writes a tier-B finding's recorded answers from them (issue #859), so every writer and the queue's reader keep one
# copy of the shape rather than two. `core/WorkPackage.java` restates the marker only because that core is standalone
# Java, exactly as it restates the question program above.
ISSUES_ANSWER_PREFIX='Decision: '
ISSUES_ANSWER_MARKER='<!-- answers: '

# The mark only a park writes (issue #859). The shape above says what a comment is, not who wrote it: the filing path
# records a tier-B finding's answered forks in exactly that shape, so a statement of the shape is not evidence of a
# park — and the decision label can reach such an item afterwards, so it is not evidence either. `answer.sh --park`
# appends this line to the comment it writes, in the same body, because a park is still one answer.
ISSUES_PARK_MARKER='<!-- park -->'

# The shadow line (issue #1170): what the fork's own recommendation would have answered, beside what the person did.
# `answer.sh` appends the three to the answer comment — `yes` and the outcome when the caller states the outcome its
# recommendation implies, `no` and `none` when it states none — so the disagreement between the two is read off the
# tracker rather than regenerating a sheet, which is a session artifact archived nowhere. Nothing reads them back: no
# label, status, queue listing or work package changes because of a shadow line, and the sample is the answers that
# carried one. The four outcomes are the answer verb's own, not the sheet's `full|recounts|partial|no` brackets: a
# threshold is set against which answer a rule would have given, not against how well an option closes an observation.
ISSUES_SHADOW_FIRED='Shadow-would-have-fired: '
ISSUES_SHADOW_ANSWER='Shadow-would-have-answered: '
ISSUES_SHADOW_ANSWERED='Shadow-answered: '

# The marker a fork's own escalation carries when it records the outcome its recommendation names (issue #1170): the
# recommendation is written where the fork is made, and the answer path transcribes it from there, so the item's
# record holds both halves without the answerer retyping a verdict. Only the four outcomes an answer performs are
# values: a marker naming anything else is not a recommendation this record can compare, and `answer.sh` reads it as
# none rather than as a fifth outcome.
ISSUES_RECOMMEND_MARKER='<!-- recommend: '
ISSUES_RECOMMEND_JQ='split("\n")
  | map(select(startswith("<!-- recommend: ")))
  | (last // "")
  | sub("^<!-- recommend: "; "")
  | sub("-->$"; "")
  | gsub("^\\s+|\\s+$"; "")'

issues_recommendation_of() { # <comment-json> → the outcome its recommendation names, or the empty string
  local json="${1:-}" value
  [ -n "$json" ] || json='{}'
  value=$(printf '%s' "$json" | jq -r '.body // "" | '"$ISSUES_RECOMMEND_JQ")
  case "$value" in
    continue|device|park|retire) printf '%s' "$value" ;;
  esac
}

# The mark a retirement writes (issue #1210), for the reason one line up: the shape says what a comment is and never
# who wrote it, and `Decision: retired: the change … is archived …` has exactly the shape a filed finding's recorded
# answer has. `answer.sh` appends this line to the comment a `retire` outcome writes — typed or derived, because a
# retirement is the same outcome whichever path reached it — and a derived one carries `ISSUES_DERIVED_MARKER` beside
# it. Nothing keys on the mark: an item a retire closes leaves the queue in the same write. It exists so the item's
# last statement before the closure says which outcome it was, and so a reader of the closed item owes no guess.
ISSUES_RETIRE_MARKER='<!-- retire -->'

# The mark a continue writes (issue #1211), for the reason one line up: the shape says what a comment is and never
# who wrote it, and a resumed item's `Decision: the blocker …` has exactly the shape a filed finding's recorded
# answer has. `answer.sh` appends this line to the comment a `continue` outcome writes — typed or derived, because
# a continue is the same outcome whichever path reached it — and a derived one carries `ISSUES_DERIVED_MARKER`
# beside it. Nothing keys on the mark: the transition that clears the decision label is the same write. It exists
# so the item's last statement before the item leaves the queue says which outcome it was.
ISSUES_CONTINUE_MARKER='<!-- continue -->'

# The line a derived answer carries, recording the verdicts it was reached by (issue #1208) — `park=held
# retire=unheld continue=unheld`. It rides beside the answer's own shape and never replaces it, and a derived park
# writes `ISSUES_PARK_MARKER` too, so the queue's reader prints `parked: …` off the two marks it reads today and owes
# no third one. A reader that wants to know why *that* outcome rather than another reads this line; nothing keys on
# its absence, so an answer a person typed is read exactly as before.
ISSUES_DERIVED_MARKER='<!-- derived: '

# The wait a record states (issue #1209): the condition the item waits behind, on a line of its own in the comment
# the escalation writes, rather than a sentence a person types into `answer.sh --park --decision`. The clause
# `ISSUES_DERIVE_PREDICATES` names for a park is what a marker has to carry to settle one, and the marker is the
# shape only a writer that looked the condition up can produce: measured 2026-12-05 over the 10 open
# `agent/needs-decision` items, 4 name a `#N` and every one is a cross-reference rather than a wait, so a predicate
# over bare mentions would park those items wrongly. The comment is where it lives because the record the answer
# path reads is the item's comments and body (`answer.sh`: `gh issue view … --json number,labels,state,comments,body`),
# which is
# also where the escalation writes today. One reader, `issues_wait_of`, so a later writer and this path cannot drift
# about where the condition is.
ISSUES_WAIT_MARKER='<!-- wait: '

# The number a wait marker names, or the empty string when the comment states none (issue #1209). The whole line
# has to be the shape: `<!-- wait: #<n> -->`, one item, no prose around it. Anything else answers nothing, which is
# what makes the row fail closed — a marker naming a range, a word or two items is not a condition the tracker can
# be asked to still hold open. It reads `$waitMarker`, which the caller binds with `--arg` from the constant above.
ISSUES_WAIT_JQ='split("\n")
  | ([.[] | select(startswith($waitMarker))] | .[-1] // "") as $line
  | ($line[($waitMarker | length):] | sub("\\s*-->\\s*$"; "")) as $item
  | if ($line != "" and ($item | test("^#[0-9]+$"))) then ($item | ltrimstr("#")) else "" end'

issues_wait_of() { # <comment-json> → the item the comment states a wait for, or nothing
  local json="${1:-}"
  [ -n "$json" ] || json='{}'
  printf '%s' "$json" | jq -r --arg waitMarker "$ISSUES_WAIT_MARKER" '.body // "" | '"$ISSUES_WAIT_JQ"
}

# The question an answer binds to itself (issue #859): the payload of the `answers` marker, or the empty string when
# the statement carries none. It is what the queue prints for an answer-shaped statement that carries no park's mark —
# the fork that answer names is still open, and its own first line would print `Decision: …` where a question stands.
# It reads `$answerMarker`, which the caller binds with `--arg` from the constant above.
ISSUES_ANSWER_BOUND_JQ='split("\n")
  | (map(select(startswith($answerMarker))) | .[0] // "")
  | ltrimstr($answerMarker)
  | sub("\\s*-->\\s*$"; "")'

# What a parked item's queue entry says (issue #845, #859). A park is an answer that changes no label, so the item
# stays in the queue — and its last statement is then the answer, whose own first line read back as a question would
# say the fork is still open. The program takes a comment body and answers `parked: <the decision's first clause>`, or
# the empty string when the body is not a park; a park is both halves of the shape above *and* the mark only a park
# writes, so a statement of the shape alone — a filed finding's recorded answer — is not one (issue #859). The first
# clause is the decision up to its first `,`, `;` or `.`, so the entry is one line and is the condition the park waits
# for. It reads `$answerPrefix`, `$answerMarker` and `$parkMarker`, which the caller binds with `--arg` from the three
# constants above.
ISSUES_PARKED_JQ='split("\n") as $lines
  | ($lines | map(select(test("\\S")))) as $text
  | ($text[0] // "") as $first
  | ([$text[] | select(startswith($answerMarker))] | length) as $marks
  | ([$text[] | select(. == $parkMarker)] | length) as $parks
  | if (($first | startswith($answerPrefix)) and ($marks > 0) and ($parks > 0))
    then "parked: " + (($first | ltrimstr($answerPrefix)) | sub("[,;.][\\s\\S]*$"; "") | sub("[[:space:]]+$"; ""))
    else "" end'

# The statement a *shaping* comment carries (capability `shaping-inbox`). The run writes it from
# `tools/loop/labels.sh`: the verdict word on the first line, then `**The shaping:**` and the clause that produced
# it — the same two-part shape the escalation uses for its question, so a writer and a reader cannot drift about
# where the verdict is. The program takes a comment body and answers `{verdict, clause}`; an item with no
# comment, or one whose comment states no verdict, answers two empty strings, and the queue names that rather
# than presenting it as a finding. One home, embedded by `tools/issues/shaping.sh`, exactly as `ISSUES_QUESTION_JQ`
# is embedded by `decisions.sh` and restated once in `core/WorkPackage.java`.
ISSUES_SHAPING_JQ='split("\n")
  | map(select(test("\\S")))
  | { verdict: (.[0] // ""),
      clause: ((map(select(startswith("**The shaping:**"))) | .[0] // "") | sub("^\\*\\*The shaping:\\*\\*[[:space:]]*"; "")) }'

issues_shaping_of() { # <comment-json> → the verdict and the clause, tab-separated
  local json="${1:-}"
  [ -n "$json" ] || json='{}'
  printf '%s' "$json" | jq -r '.body // "" | '"$ISSUES_SHAPING_JQ"' | [.verdict, .clause] | @tsv'
}

# issues_status_displaced <issue-json> <target-label> <prefix> → one label per line: every value of the
# status namespace the issue carries other than the target. The prefix is the caller's, so this stays a pure
# filter: it reads the issue the caller already has and makes no `gh` call and no profile read of its own.
issues_status_displaced() {
  local issue="$1" target="$2" prefix="$3"
  jq -r --arg prefix "$prefix" --arg target "$target" \
    '[.labels[]? | if type == "string" then . else .name end]
     | .[] | select(startswith($prefix)) | select(. != $target)' <<< "$issue"
}

# issues_records_settled_state <body> <marker> → success when the body keeps a settled state of its own: it
# carries the record whose text the profile declares as `roles.settledRecordMarker`. Two readers ask this — the
# reversal in `resolve-stale.sh` (which restores the state the record keeps instead of the queue) and
# `check-metadata.sh` (which reports an item whose record and label disagree) — so the reading lives here and
# the marker stays the caller's, resolved once from the profile. An empty marker means the project has no
# tombstones and no body is one.
issues_records_settled_state() { # <body> <marker>
  local body="${1:-}" marker="${2:-}"
  [ -n "$marker" ] || return 1
  printf '%s' "$body" | grep -qF -- "$marker"
}

# A *settled* state is a different claim from a state: it says the item's premise is settled — the defect
# shipped, the entry was retired — while a hold says something about a run's capacity to take the item, and the
# second must not erase the first by accident. One write turned #146's `status/retired` into `status/on-hold`
# and the tombstone was queueable work two days later (#684), so the write path asks which values carry that
# claim. Which values those are is the project's fact and lives in the profile's `roles.settledStatuses`, read
# here so every writer asks the same question through one home (the pre-screen reads the same role,
# `tools/loop/prescreen.sh`, to drop a settled item from the queue). The values are printed qualified with the
# status prefix, the spelling every writer handles, so a comparison against a displaced label is exact.
issues_settled_statuses() {
  [ -n "${ISSUES_PROFILE:-}" ] ||
    issues_die "issues: the profile is not resolved — call issues_resolve before issues_settled_statuses"
  jq -e '(.roles // {}) | has("settledStatuses")' "$ISSUES_PROFILE" >/dev/null 2>&1 ||
    issues_die "issues: the profile's roles section declares no settledStatuses — declare it empty when this project records no settled state"
  local prefix
  prefix=$(issues_status_prefix)
  jq -r --arg prefix "$prefix" '.roles.settledStatuses // [] | .[] | $prefix + .' "$ISSUES_PROFILE"
}

# The settled values the last guard call found on the write it allowed: one list, filled in the caller's own
# shell, so a writer can say what it removed instead of only what the caller named.
ISSUES_SETTLED_DISPLACED=()

# issues_status_settled_guard <issue-number> <named 0|1> <displaced-label>… → refuses the write, naming the
# settled states it would remove, unless the caller named the transition (exit 3, `status-settled`). The labels
# are the ones the caller is about to displace, so this is a predicate over an already-read item: no `gh` call
# and no second scan. `<named>` is 1 for a verb whose own purpose is the transition — a closure that records a
# settled state, a reopen that reverses one — and 0 for a routine writer, which must pass the flag instead.
issues_status_settled_guard() {
  ISSUES_SETTLED_DISPLACED=()
  local number="$1" named="$2"; shift 2
  local settled label
  settled=$(issues_settled_statuses) || exit $?
  [ -n "$settled" ] || return 0
  for label in "$@"; do
    [ -n "$label" ] || continue
    grep -Fxq -- "$label" <<< "$settled" && ISSUES_SETTLED_DISPLACED+=("$label")
  done
  [ "${#ISSUES_SETTLED_DISPLACED[@]}" -gt 0 ] || return 0
  [ "$named" -eq 1 ] && return 0
  issues_refuse "status-settled" "#$number carries ${ISSUES_SETTLED_DISPLACED[*]}, a settled state of the project profile — pass --displace-settled to name the transition"
}

# --------------------------------------------------------------------------- the priority marker
#
# The marker is written by `prioritise.sh`, read by `check-metadata.sh` and by `list.sh`/`triage-todo`, and
# its grammar lives here — one home, so a writer and a reader cannot disagree about the shape
# (`issue-metadata-loop`, D1). The value is the ticket's own vocabulary spelling, lowercase, exactly as the
# `prio/<band>` label carries it.
ISSUES_PRIO_MARKER_OPEN="<!-- prio:"
ISSUES_PRIO_MARKER_CLOSE="-->"
ISSUES_PRIO_FIELDS="band score sev reach conf occ basis at"

# issues_prio_marker_line <body>  → the 1-based line number of the marker, or nothing
#
# The marker's *shape* has the same one home as its grammar, and a reader that searched the body for the
# delimiters instead of for the line the pass writes let an item's prose decide whether it carries a marker
# (issue #293: #292's own body quoted the grammar, and the check reported three violations against it). The
# shape is: a line of its own, at column 0, closing at its end, and not inside a fenced code span — every other
# occurrence is a quotation of the grammar, a guideline excerpt pasted into a body, or a comment copied in.
#
# The fence is not an extra exemption, it is the boundary of the same rule: a fenced line renders as code rather
# than as a comment, so a body that shows the grammar in a fence is quoting it rather than recording one.
# Leading indentation is therefore not trimmed (it changes the block the line belongs to), while trailing
# whitespace is (it changes no rendering). An unterminated fence swallows what follows it, as a renderer does.
issues_prio_marker_line() {
  printf '%s\n' "${1:-}" | awk -v mo="$ISSUES_PRIO_MARKER_OPEN" -v mc="$ISSUES_PRIO_MARKER_CLOSE" '
    function is_fence(line,   t) {
      t = line
      sub(/^[ \t]+/, "", t)
      return t ~ /^(```|~~~)/
    }
    function is_marker(line,   t) {
      t = line
      sub(/\r$/, "", t)
      sub(/[ \t]+$/, "", t)
      return length(t) >= length(mo) + length(mc) && index(t, mo) == 1 &&
             substr(t, length(t) - length(mc) + 1) == mc
    }
    { if (is_fence($0)) { infence = !infence; next }
      if (infence) next
      if (is_marker($0)) { print NR; exit } }'
}

# issues_prio_marker <body>  → the marker's line, or nothing
issues_prio_marker() {
  local line
  line=$(issues_prio_marker_line "${1:-}")
  [ -n "$line" ] || return 0
  printf '%s' "${1:-}" | sed -n "${line}p" | sed -e 's/[[:space:]]*$//'
}

# issues_prio_field <marker> <name>  → the field's value, or nothing
issues_prio_field() {
  local marker="$1" name="$2"
  printf '%s' "$marker" | grep -o "\b${name}=[^ ]*" | head -1 | cut -d= -f2-
}

# --------------------------------------------------------------------------- the band pair
#
# The pair is the label and the body's marker, and it is written together (`issue-priority`, "A band label is
# written only with the body that carries its marker"). The rule lives here because a writer is not one script:
# `prioritise.sh` writes through `update.sh`, and a person or a skill writes through the same one — a rule kept
# in the pass alone would leave the other writer free to make the drift the `metadata-invariant` row only
# reports (issue #671; `guidelines/BacklogTooling.md` §9).

# issues_band_label_values <profile> <label>… → the band values among them, one per line
#
# The namespace is the profile's, read through the core, so this names no band of its own and a project that
# declares no bands answers nothing — the gate below then refuses nothing, which is what
# `tooling-portability` asks of the engine.
issues_band_label_values() { # <profile> <label>…
  local profile="$1" namespace separator label
  shift || true
  [ "$#" -gt 0 ] || return 0
  namespace=$(issues_core Bands meta --profile "$profile" 2>/dev/null | sed -n 's/^namespace=//p')
  [ -n "$namespace" ] || return 0
  separator=$(issues_profile_value namespaceSeparator)
  separator="${separator:-/}"
  for label in "$@"; do
    case "$label" in
      "$namespace$separator"*) printf '%s\n' "${label#"$namespace"$separator}" ;;
    esac
  done
}

# issues_band_pair_gate <profile> <body|""> <added label>… -- <removed label>…
#
# Refuses, before any write and with the two reason codes the drift is stated in from the other side:
#
#   band-label-unpaired   a band label named with no body — nothing records the band it asserts
#   band-label-disagrees  the body's marker records another band than the label added, or the call removes the
#                         item's band label and adds none, so a body that records a band would leave the item
#                         with a marker and no label
#
# The two shapes are the two the call decides by itself. Which half is wrong when the tracker is already
# drifted stays a judgement (`guidelines/BacklogTooling.md` §9), and a body-only write is not gated: seeing that the
# marker it carries disagrees with the item's stored label needs a read of the item, which this gate does not
# buy (`design.md`, "Alternatives the evidence eliminated").
#
# An empty body is the one a caller has no body for (a created item's), so every band label is unpaired there.
issues_band_pair_gate() { # <profile> <body> <added label>… -- <removed label>…
  local profile="$1" body="$2"
  shift 2 || true
  local namespace separator label first marker marker_band
  local added=() removed=() added_values=() removed_values=()
  while [ "$#" -gt 0 ] && [ "$1" != "--" ]; do added+=("$1"); shift; done
  if [ "$#" -gt 0 ]; then shift; fi
  while [ "$#" -gt 0 ]; do removed+=("$1"); shift; done

  namespace=$(issues_core Bands meta --profile "$profile" 2>/dev/null | sed -n 's/^namespace=//p')
  [ -n "$namespace" ] || return 0
  separator=$(issues_profile_value namespaceSeparator)
  separator="${separator:-/}"

  if [ "${#added[@]}" -gt 0 ]; then
    while IFS= read -r label; do
      [ -n "$label" ] || continue
      added_values+=("$label")
    done < <(issues_band_label_values "$profile" "${added[@]}")
  fi
  if [ "${#removed[@]}" -gt 0 ]; then
    while IFS= read -r label; do
      [ -n "$label" ] || continue
      removed_values+=("$label")
    done < <(issues_band_label_values "$profile" "${removed[@]}")
  fi
  if [ "${#added_values[@]}" -eq 0 ] && [ "${#removed_values[@]}" -eq 0 ]; then
    return 0
  fi

  first=""
  if [ "${#added_values[@]}" -gt 0 ]; then first="${namespace}${separator}${added_values[0]}"; fi
  [ -n "$first" ] || first="${namespace}${separator}${removed_values[0]}"

  if [ -z "$body" ]; then
    issues_refuse "band-label-unpaired" \
      "$first is written with no body — a band label and the marker recording it are one write, and a band label alone is the drift check-metadata.sh reports"
  fi

  marker=$(issues_prio_marker "$body")
  marker_band=""
  [ -z "$marker" ] || marker_band=$(issues_prio_field "$marker" band)

  if [ "${#added_values[@]}" -gt 0 ]; then
    for label in "${added_values[@]}"; do
      [ "$label" != "$marker_band" ] || continue
      issues_refuse "band-label-disagrees" \
        "${namespace}${separator}${label} is written with a body whose marker records '${marker_band:-no band}'"
    done
  fi
  if [ "${#removed_values[@]}" -gt 0 ]; then
    # A removal that adds no band decides the item's other half by itself: whatever the body's marker records,
    # the item is left with a marker and no band label (`marker-without-label`), because the label the body
    # agrees with is the one being taken off. Round 1 asked only whether the removed band was still the recorded
    # one, so `--remove-label prio/p1 --body <marker band=p3>` passed the gate and wrote the pair apart in the
    # direction #305 is not (issue #671, review round 1).
    if [ "${#added_values[@]}" -eq 0 ] && [ -n "$marker_band" ]; then
      issues_refuse "band-label-disagrees" \
        "${namespace}${separator}${removed_values[0]} is removed, no band is added, and the body's marker records '${marker_band}' — the item would keep a marker and no band label"
    fi
    for label in "${removed_values[@]}"; do
      [ "$label" != "$marker_band" ] && continue
      issues_refuse "band-label-disagrees" \
        "${namespace}${separator}${label} is removed while the body's marker still records it"
    done
  fi
  return 0
}

# --------------------------------------------------------------------------- the body record
#
# The body record is the block of `<!-- key: value -->` markers `create.sh` already writes
# (`<!-- fingerprint: … -->`, `<!-- nvid: … -->`). Two keys matter to the metadata pass: its own priority
# marker above, and the sensor lifecycle's `occurrence` count, whose absence means one — so the pass works
# whether or not `sensor-registry-and-metric-issues` has been applied (task 5.2).

# issues_body_field <body> <key>  → the value, or nothing
issues_body_field() {
  printf '%s' "${1:-}" | grep -o "<!--[[:space:]]*${2}:[[:space:]]*[^>]*-->" | head -1 |
    sed -e "s/^<!--[[:space:]]*${2}:[[:space:]]*//" -e 's/[[:space:]]*-->$//' -e 's/[[:space:]]*$//'
}

# The recurrence count the sensor lifecycle keeps in the body record; no record means one.
issues_occurrence() {
  local value
  value=$(issues_body_field "${1:-}" occurrence)
  value=$(printf '%s' "$value" | grep -oE '[0-9]+' | head -1)
  printf '%s\n' "${value:-1}"
}

# The shape a finding was filed in (`backlog-source-of-truth`, "A finding is filed in one of two shapes"), as the
# body record carries it: `a` or `b` — the tier keys of the writer — or nothing on an item filed before the keys
# existed. The marker itself is composed by `issues_body_set` alone, so a reader here cannot meet a second
# spelling of it.
issues_tier_of() {
  issues_body_field "${1:-}" tier
}

# The change a tier-B finding named, or nothing. Read beside the tier because the two are one claim: a shape
# without its change is a name nobody can open.
issues_change_of() {
  issues_body_field "${1:-}" change
}
# The change an item is a **task of**, as its own prose states it (issue #1883): `- **Change** ⊨: `some-slug`,
# task 2.3.` — a different thing from the change a tier-B finding will be worked as, and the difference is the
# task number. Nothing reads this as a marker: these items were filed by a person reading a change's `tasks.md`,
# so the shape they share is the line, not a `<!-- … -->` record.
issues_named_change() {
  printf '%s' "${1:-}" | grep -oE '\*\*Change\*\*[^`]*`[a-z0-9][a-z0-9-]*`' | head -1 |
    grep -oE '`[a-z0-9][a-z0-9-]*`' | tr -d '`'
}
# The task of that change the item names, or nothing. Absent in a finding that names a change as its plan, which
# is what keeps this reading from deferring tier-B work.
issues_named_task() {
  printf '%s' "${1:-}" | grep -oE '^[[:space:]]*-?[[:space:]]*\*\*Change\*\*.*\btasks?[[:space:]]+[0-9]+(\.[0-9]+)+' |
    head -1 | grep -oE '[0-9]+(\.[0-9]+)+$'
}

# The blocker a record states (issue #1211): the one token the item's body names as the thing whose absence would
# prove the condition over, on a line of its own beside the body record's `change` — the shape a writer that looked
# the blocker up can produce, and one prose does not imitate. It is asked of the record and never of the prose,
# because an absent citation has several legitimate causes the class vocabulary cannot tell apart (#281; measured
# 2026-10-24: of the 35 items a prose-based park held, 18 had no stale citation left at all), while the marker
# names one token as the condition itself. The whole line has to be the shape: `<!-- blocker: <token> -->`, one
# token, no prose around it. A marker naming a sentence, a word or two tokens names nothing, so the row that reads
# it fails closed.
ISSUES_BLOCKER_MARKER='<!-- blocker: '
ISSUES_BLOCKER_JQ='split("\n")
  | ([.[] | select(startswith($blockerMarker))] | .[-1] // "") as $line
  | ($line[($blockerMarker | length):] | sub("\\s*-->\\s*$"; "")) as $token
  | if ($line != "" and ($token | test("^[A-Za-z0-9_][A-Za-z0-9_./-]*$"))) then $token else "" end'

issues_blocker_of() { # <body> → the blocker token the body names, or nothing
  local body="${1:-}"
  printf '%s' "$body" | jq -Rsr --arg blockerMarker "$ISSUES_BLOCKER_MARKER" "$ISSUES_BLOCKER_JQ"
}

# What exempted a finding from the shape, or nothing: the one caller that files without a cause or a change is the
# check registry's path (`--sensor <id>`), whose cause is the failing case the registry already names (design D4).
issues_exempt_of() {
  issues_body_field "${1:-}" exempt
}

# Set one record entry, or append it: the writer of a record entry and its reader share this one home, so
# a body record the metadata pass reads cannot be spelled differently by the pass that writes it.
issues_body_set() { # <body> <key> <value> → the body with that entry set
  local body="$1" key="$2" value="$3"
  if printf '%s' "$body" | grep -q "<!--[[:space:]]*${key}:"; then
    printf '%s' "$body" |
      sed -E "s|<!--[[:space:]]*${key}:[^>]*-->|<!-- ${key}: ${value} -->|"
  else
    printf '%s\n<!-- %s: %s -->' "$body" "$key" "$value"
  fi
}

# --------------------------------------------------------------------------- the sensor registry
#
# The `sensor` namespace is *declared* in the profile and its *values* are the check registry's rows
# (`sensor-registry-and-metric-issues`, D9/D12), so the vocabulary keeps one owner and a project without
# a registry has no sensor labels at all rather than the same list written twice. The lookup lives here,
# beside the label gate it is used by, and the path is resolved from the working tree like every other
# project fact.
issues_sensor_registry() {
  printf '%s\n' "${ISSUES_SENSOR_REGISTRY:-$ISSUES_ROOT/tools/sensors/sensors.json}"
}

# The OpenSpec changes directory a finding's tier-B shape names (`backlog-source-of-truth`, "A tier-B finding
# names a change that is ready"): the layout is OpenSpec's own and not this project's, and a caller that keeps its
# changes elsewhere — the self-test, a worktree — overrides it, exactly as the registry above is overridable.
issues_changes_dir() {
  printf '%s\n' "${ISSUES_CHANGES_DIR:-$ISSUES_ROOT/openspec/changes}"
}

issues_sensor_namespace() {
  local registry
  registry=$(issues_sensor_registry)
  [ -f "$registry" ] || return 0
  jq -r '.namespace // empty' "$registry" 2>/dev/null || true
}

issues_sensor_ids() {
  local registry
  registry=$(issues_sensor_registry)
  [ -f "$registry" ] || return 0
  jq -r '.rows[]?.id' "$registry" 2>/dev/null || true
}

# The label the registry's id owns, or nothing when the registry declares no such id: the caller refuses
# with `label-opaque`, so a label outside the vocabulary stays refused.
issues_sensor_label() { # <id>
  local namespace separator
  namespace=$(issues_sensor_namespace)
  [ -n "$namespace" ] || return 0
  issues_sensor_ids | grep -qx -- "$1" || return 0
  separator=$(issues_profile_value namespaceSeparator)
  printf '%s%s%s\n' "$namespace" "${separator:-/}" "$1"
}

# --------------------------------------------------------------------------- the basis (D3)
#
# basis = sha256( the labels the score depended on · the body's digest · the citations' existence flag ·
#                 the recurrence count · the freshness bucket )
#
# Five inputs, one digest, in this order, one per line — so the digest changes exactly when one of the five
# moves, and `prioritise.sh --json` can print the inputs beside the digest. Two of them are not raw text:
# the body is hashed *normalised and without the priority marker*, because a reflow is not a context change
# (spec, "A surface edit is not a context change") and because writing the marker must not change the basis
# it records (that is idempotence, task 2.4); and the freshness bucket is measured against the marker's own
# date, never a clock reading taken during the run (task 8.4's mutation).

# base64 is used wherever a field must survive a newline, a tab or a quote — an issue body does all three.
# `-w0` is GNU's flag, so the wrapping is removed with `tr` instead, and a decode of nothing is nothing
# rather than an error.
issues_b64_encode() { # stdin → one unwrapped base64 line
  base64 | tr -d '\n'
}

issues_b64_decode() { # <base64> → the text (nothing when the input is empty or not base64)
  [ -n "${1:-}" ] || return 0
  printf '%s' "$1" | base64 -d 2>/dev/null || true
}

# Wall time in milliseconds. `%3N` is GNU's; the fallback is whole seconds, so the measurement is exact
# where the host can give it and honest where it cannot.
issues_now_ms() {
  local value
  value=$(date -u +%s%3N 2>/dev/null || true)
  case "$value" in
    ''|*[!0-9]*) printf '%s000\n' "$(date -u +%s)" ;;
    *) printf '%s\n' "$value" ;;
  esac
}

issues_sha256() { # stdin → a hex digest (sha256sum, shasum, cksum — in that order)
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 | cut -d' ' -f1
  else
    cksum | tr -d ' '
  fi
}

# Days since 1970-01-01, from pure shell arithmetic — the calendar formula is used instead of `date -d`,
# which is GNU-only, so the TTL works on every host the tooling runs on. All divisions are on positive
# integers, so shell truncation is the floor here.
issues_day_number() { # <YYYY-MM-DD> → days since the epoch, or nothing when the date is not a date
  local date="${1:-}" a y m d
  case "$date" in
    [0-9][0-9][0-9][0-9]-[0-9][0-9]-[0-9][0-9]) ;;
    *) return 1 ;;
  esac
  y=$((10#${date%%-*}))
  m=${date#*-}; m=$((10#${m%%-*}))
  d=$((10#${date##*-}))
  [ "$m" -ge 1 ] && [ "$m" -le 12 ] && [ "$d" -ge 1 ] && [ "$d" -le 31 ] || return 1
  a=$(((14 - m) / 12))
  printf '%s\n' "$((d + (153 * (m + 12 * a - 3) + 2) / 5 + 365 * (y + 4800 - a) + (y + 4800 - a) / 4 \
    - (y + 4800 - a) / 100 + (y + 4800 - a) / 400 - 32045 - 2440588))"
}

# The freshness bucket: how many whole TTL periods the item's stored score has been alive for. It is one of
# the basis's inputs, so a score nobody revisits invalidates itself, and a run an hour after the previous
# one computes the same bucket (spec, "An old value is revisited").
issues_ttl_bucket() { # <at-date> <today> <ttl-days>
  local at today ttl from now
  at="${1:-}"; today="${2:-}"; ttl="${3:-180}"
  case "$ttl" in ''|*[!0-9]*) ttl=180 ;; esac
  [ "$ttl" -ge 1 ] || ttl=1
  from=$(issues_day_number "$at") || { printf '0\n'; return 0; }
  now=$(issues_day_number "$today") || { printf '0\n'; return 0; }
  [ "$now" -ge "$from" ] || { printf '0\n'; return 0; }
  printf '%s\n' "$(((now - from) / ttl))"
}

# The claim's own digest: the body with the priority marker's line removed and every whitespace run collapsed,
# so a reflow, a re-indent or a blank line does not read as a change of claim — while an edit to a *quotation* of
# the grammar does, because a quotation is part of the claim (issue #293).
issues_body_hash() { # <body> → the digest
  local line
  line=$(issues_prio_marker_line "${1:-}")
  if [ -n "$line" ]; then
    printf '%s' "${1:-}" | awk -v n="$line" 'NR != n'
  else
    printf '%s' "${1:-}"
  fi |
    tr -s '[:space:]' ' ' | sed -e 's/^ //' -e 's/ $//' | issues_sha256
}

# The extensions a cited path can end in. One home: the extractor, the flag and the documentation read the
# same list, and a language added to the repo is added here.
ISSUES_ANCHOR_EXTENSIONS='kt|java|cpp|hpp|h|sh|kts|gradle|json|xml|yml|yaml|md|py|pro|sql|toml|properties|conf'

# The code the item cites: `path`, `path:Symbol` and `path#anchor` tokens in its prose. A URL's host would
# look like a path, so URLs go first; the set is deduplicated and sorted, so the flag is deterministic.
issues_cited_anchors() { # <body> → one citation per line
  printf '%s' "${1:-}" |
    sed -e 's#https\?://[^][()<>[:space:]]*##g' -e 's#`##g' |
    grep -oE "[A-Za-z0-9_][A-Za-z0-9_./@-]*\.($ISSUES_ANCHOR_EXTENSIONS)(:[A-Za-z0-9_.<>#/-]+)?" |
    sed -e 's#^\./##' | sort -u
}

# Whether the cited code still exists. One `git ls-files` call covers the whole set — the tracked tree is
# the authority, not the working directory's strays — and a named symbol is looked up inside its file with
# `git grep`, so `path` gone and `path:Symbol` gone are both a change (`task 2.1`). The result is a
# comma-separated token per citation, in the same sorted order, or `none` when the item cites nothing.
issues_anchor_flag() { # <body> → the flag
  local citations=() paths=() citation path symbol state tracked flag=""
  mapfile -t citations < <(issues_cited_anchors "${1:-}")
  if [ "${#citations[@]}" -eq 0 ]; then
    printf 'none\n'
    return 0
  fi
  for citation in "${citations[@]}"; do
    paths+=("${citation%%:*}")
  done
  tracked=$(git -C "$ISSUES_ROOT" ls-files -- "${paths[@]}" 2>/dev/null || true)
  for citation in "${citations[@]}"; do
    path="${citation%%:*}"
    symbol=""
    case "$citation" in *:*) symbol="${citation#*:}" ;; esac
    state="absent"
    if printf '%s\n' "$tracked" | grep -qxF "$path"; then
      if [ -n "$symbol" ]; then
        if git -C "$ISSUES_ROOT" grep -qF -- "$symbol" -- "$path" 2>/dev/null; then
          state="symbol"
        else
          state="symbol-gone"
        fi
      else
        state="present"
      fi
    fi
    flag="${flag:+$flag,}$state"
  done
  printf '%s\n' "$flag"
}

# The basis itself. `label-pattern` is built by the caller from the profile's `bands.basisNamespaces`, so the
# engine names no namespace of its own (`lib#noProjectValueInTheEngine`).
issues_basis() { # <labels: one per line> <body> <occurrence> <ttl-bucket> <label-pattern>
  local labels="${1:-}" body="${2:-}" occ="${3:-1}" bucket="${4:-0}" pattern="${5:-}"
  local label_key body_key anchor_key
  label_key=$(printf '%s\n' "$labels" | grep -E "^(${pattern})/" | sort -u | paste -sd, -)
  body_key=$(issues_body_hash "$body")
  anchor_key=$(issues_anchor_flag "$body")
  printf 'labels=%s\nbody=%s\nanchors=%s\nocc=%s\nttl=%s\n' \
    "$label_key" "$body_key" "$anchor_key" "$occ" "$bucket" | issues_sha256
}

# --------------------------------------------------------------------------- reading the tracker
#
# Both halves of the pass read the tracker through this function, so "we examined every issue" is one rule
# with one implementation: the count the tracker reports, then the whole page set in one call, then a refusal if
# the read came back as full as the window it was asked for or if any issue failed to arrive — skipping an item
# that had changed would leave a wrong band in place indefinitely, so the selection is by *basis*, never by
# sampling or an early exit (spec "Selection never samples"; design D3, D9).
#
# The set is counted first (#1093). The window used to be a fixed 400 and the guard compared the read to the
# length of that same answer, so on a tracker larger than the constant the oldest items were never examined and
# the pass reported success. One more than the counted set is asked for, so a read that comes back that full is a
# read the tracker overran — refused, never reported as coverage.
#
# The answer lands in `<dir>/page.tsv` as number, labels, title (base64), body (base64) — base64 because
# an issue body contains newlines, tabs and quotes — with the decoded bodies under `<dir>/bodies/<number>`.
issues_page_records() { # <scratch dir> → the number of issues read
  local dir="$1" issues set window count read_count
  set=$(issues_set_count) || exit $?
  window=$((set + 1))
  issues=$(issues_issue_list "$window") || issues_die "the tooling could not read the tracker"
  printf '%s' "$issues" | jq -e 'type == "array"' >/dev/null 2>&1 ||
    issues_die "the tracker answer is not an issue array"
  count=$(printf '%s' "$issues" | jq 'length')
  # The refusal is a diagnostic, so it goes to stderr: this read is taken inside a command substitution, and a
  # refusal on stdout would be captured as the number the caller thinks it was handed.
  issues_set_covered "$set" "$window" "$count"
  mkdir -p "$dir/bodies"
  : > "$dir/page.tsv"
  printf '%s' "$issues" |
    jq -r '.[] | [ (.number | tostring),
                    ([(.labels // [])[] | if type == "string" then . else .name end] | join(",")),
                    ((.title // "") | @base64),
                    ((.body // "") | @base64) ] | join("|")' |
    while IFS='|' read -r number labels_csv title_b64 body_b64; do
      [ -n "$number" ] || continue
      issues_b64_decode "$body_b64" > "$dir/bodies/$number"
      printf '%s|%s|%s|%s\n' "$number" "$labels_csv" "$title_b64" "$body_b64" >> "$dir/page.tsv"
    done
  read_count=$(grep -c . "$dir/page.tsv" || true)
  [ "$read_count" = "$count" ] ||
    issues_die "read $read_count of $count issues — refusing to work on a partial page set"
  printf '%s\n' "$read_count"
}

# --------------------------------------------------------------------------- the pass's writers

# The marker's text, exactly as the grammar declares it: the fields in their declared order.
issues_prio_marker_text() { # band score sev reach conf occ basis at
  printf '%s band=%s score=%s sev=%s reach=%s conf=%s occ=%s basis=%s at=%s %s\n' \
    "$ISSUES_PRIO_MARKER_OPEN" "$1" "$2" "$3" "$4" "$5" "$6" "$7" "$8" "$ISSUES_PRIO_MARKER_CLOSE"
}

# The body this pass stores: the marker replaced in place when the body already carries one, appended
# below a blank line when it does not. Composed here so the writer and the `--body-of` view cannot differ,
# and so exactly one marker is ever in a body — and so a body that quotes the grammar keeps its quotation
# instead of having that line overwritten (issue #293).
issues_body_with_marker() { # <body> <marker> → the new body
  local body="${1:-}" marker="$2" line
  line=$(issues_prio_marker_line "$body")
  if [ -n "$line" ]; then
    printf '%s' "$body" | awk -v n="$line" -v marker="$marker" '
      NR == n { print marker; next }
      { print }'
  else
    printf '%s\n\n%s\n' "$body" "$marker"
  fi
}

# The pass's write log: one line per *successful* write, in the same argument shape the tooling takes, so
# `check-metadata.sh --write-log` can assert what the pass wrote instead of trusting it (D7). A write that
# was refused is not logged — the log is a record, not an intention.
issues_write_log() { # <file|-> <logical-write> <args…>
  local file="${1:-}"; shift || true
  [ -n "$file" ] || return 0
  local logical="${1:-}"; shift || true
  {
    printf '%s' "$logical"
    for a in "$@"; do printf ' %q' "$a"; done
    printf '\n'
  } >> "$file"
}

# --------------------------------------------------------------------------- the pass's report

# One line, the same shape from either entry point, because `prioritise.sh` and `classify.sh` are two halves
# of one pass (D4/D5): a reader does not have to know which one ran. The eight fields are the measurement;
# `waiting` and `unclassified` are the two queues a run leaves behind (D9).
issues_report_line() { # read skipped due scored classified transitions batches wall-ms waiting unclassified
  printf 'metadata: read=%s skipped=%s due=%s scored=%s classified=%s transitions=%s batches=%s wall_ms=%s waiting=%s unclassified=%s\n' \
    "$1" "$2" "$3" "$4" "${5:-0}" "${6:-0}" "${7:-0}" "${8:-0}" "${9:-0}" "${10:-0}"
}

# --------------------------------------------------------------------------- the model handoff
#
# An issue's title and body are *data*. They arrive in one fenced block per issue, and the fence is what the
# skill's untrusted-input rule points at (`issue-metadata-loop` task 4.2; the same boundary
# `github-issue-tooling` D7 fixed for a third-party issue). A body that carries the fence token itself is
# refused rather than escaped, because a fence that can be closed from inside is not a fence.
ISSUES_PLAN_FENCE_OPEN='<<<ISSUE-DATA'
ISSUES_PLAN_FENCE_CLOSE='ISSUE-DATA>>>'

issues_plan_block() { # <number> <title> <labels-comma> <body>
  printf -- '--- issue %s\n' "$1"
  printf 'labels: %s\n' "$3"
  printf '%s\n' "$ISSUES_PLAN_FENCE_OPEN"
  printf 'title: %s\n' "$2"
  printf '%s\n' "$4"
  printf '%s\n' "$ISSUES_PLAN_FENCE_CLOSE"
}

issues_plan_refuses() { # <body> → 0 when the body cannot be placed in a fence
  case "${1:-}" in
    *"$ISSUES_PLAN_FENCE_OPEN"*|*"$ISSUES_PLAN_FENCE_CLOSE"*) return 0 ;;
    *) return 1 ;;
  esac
}

# --------------------------------------------------------------------------- citations
#
# **What a citation is, in one home** (`stale-citation-resolution`, D1–D3). The loop's pre-screen and
# `tools/issues/resolve-stale.sh` both ask these functions, so the two cannot disagree about the same body —
# which is exactly what went wrong when each extracted tokens for itself (#164: 44 of 49 staleness verdicts
# were prose, and the extraction cut `Dorg.gradle.java.h` out of `-Dorg.gradle.java.home`).
#
# The rules are data (`tools/issues/citations.json`): the extensions that make a token look like a source file,
# the header extensions that only count when the token is written as a path, and the artefacts the project
# *generates* rather than tracks. The classes:
#
#   exact       <root>/<token> exists
#   suffix      exactly one tracked path ends with the token (a bare class-file name is a citation, not a bug)
#   submodule   it resolves inside a submodule, whose contents the superproject does not track
#   generated   it names an artefact the project produces, so its absence from the tree is not staleness
#   not-a-path  the token is not a citation at all (a bare header name)
#   absent      no file of that name anywhere — the only class that is staleness
#
# The index is built once per run by the caller (`issues_citation_index_build`), because the suffix test needs
# the tracked file list and a per-token `git ls-files` would fork per citation.
ISSUES_CITATIONS_FILE="$ISSUES_LIB_DIR/citations.json"
ISSUES_CITATIONS_AWK="$ISSUES_LIB_DIR/citations.awk"

issues_citations_rules() { # <jq path> → one value per line; fails loudly, because the rules are data
  [ -f "$ISSUES_CITATIONS_FILE" ] ||
    issues_die "issues: no $ISSUES_CITATIONS_FILE — the citation rules are data and the file ships with the engine"
  jq -r "$1" "$ISSUES_CITATIONS_FILE" 2>/dev/null ||
    issues_die "issues: $ISSUES_CITATIONS_FILE does not parse — expected a JSON object with the citation rules"
}

issues_citation_extensions() { issues_citations_rules '.extensions[]?'; }
issues_citation_header_extensions() { issues_citations_rules '.headerExtensions[]?'; }
issues_citation_mention_only_extensions() { issues_citations_rules '.mentionOnlyExtensions[]?'; }
issues_citation_external_prefixes() { issues_citations_rules '.externalPrefixes[]?'; }
issues_citation_generated() { issues_citations_rules '.generated[]?'; }

# `generated` entries are names, and a name may carry a shell glob where the project produces the artefact once
# per run — `reviewer-report-*.md`, `items/*/reviewer-review-1.md`. Matched against the token and against its
# basename, so `items/88/reviewer-prompt-1.md` is the same artefact as `reviewer-prompt-1.md`: a run's own
# record is regenerated by the next run, so its absence from the tree is not staleness (#227, #244, #247).
issues_citation_is_generated() { # <token> → 0 when the token names an artefact the project produces
  local tok="$1" pat
  while IFS= read -r pat; do
    [ -n "$pat" ] || continue
    # Unquoted, because the entry may be a glob: quoting it would make every pattern an exact name.
    # shellcheck disable=SC2254
    case "$tok" in $pat) return 0 ;; esac
    # shellcheck disable=SC2254
    case "${tok##*/}" in $pat) return 0 ;; esac
  done < <(issues_citation_generated)
  return 1
}

# The candidate tokens of a text: boundary-checked, still including the ones that turn out not to be paths.
issues_citation_candidates() { # <text> → one token per line
  local exts pattern
  exts=$(issues_citation_extensions | paste -sd '|' -)
  [ -n "$exts" ] || return 0
  pattern="[A-Za-z0-9_][A-Za-z0-9_./-]*[.]($exts)"
  awk -v pattern="$pattern" -f "$ISSUES_CITATIONS_AWK" | sort -u
}

issues_citation_is_path() { # <token> → 0 when it is a path rather than a mention
  local tok="$1" ext
  [ -n "$tok" ] || return 1
  # An abbreviated mention is not a path: `app/src/test/.../XTest.kt` names no file, and nor does a token
  # that ends in a separator.
  case "$tok" in *..*) return 1 ;; esac
  case "$tok" in */|*//*) return 1 ;; esac
  case "$tok" in *.*) ext="${tok##*.}" ;; *) return 1 ;; esac
  issues_citation_extensions | grep -qxF -- "$ext" || return 1
  if issues_citation_header_extensions | grep -qxF -- "$ext"; then
    case "$tok" in */*) return 0 ;; *) return 1 ;; esac
  fi
  return 0
}

issues_citation_matrix_of() { # <text> → `<class>\t<token>` per citation-shaped token, in text order
  local tok
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    printf '%s\t%s\n' "$(issues_citation_class "$tok")" "$tok"
  done < <(printf '%s\n' "$1" | issues_citation_candidates)
}

# The path-shaped tokens: what a consumer asks about. `not-a-path` tokens are dropped here and are still
# *reported* by `issues_citation_matrix_of`, so a reader can see why a name was ignored.
issues_citations_of() { # <text> → one path-shaped token per line
  local text="$1" tok
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    issues_citation_is_path "$tok" && printf '%s\n' "$tok"
  done < <(printf '%s\n' "$text" | issues_citation_candidates)
  return 0
}

issues_citation_index_build() { # <root> <file> — the tracked paths, once per run; prints nothing
  local root="$1" file="$2" r sub
  ( cd "$root" && git ls-files --cached --others --exclude-standard ) | sort > "$file" || return 1
  # A submodule's files are not in the superproject's index, and a citation of one is perfectly good: a
  # `OSMScoutClient.cpp` inside `libosmscout-client` resolves. They join the same index, prefixed by their
  # gitlink root, so one suffix test covers both and the class tells them apart.
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    sub="$root/$r"
    [ -d "$sub" ] || continue
    ( cd "$sub" && git ls-files ) 2>/dev/null | sed "s|^|$r/|" >> "$file" || true
  done < <(issues_citation_submodule_roots "$root")
  sort -u "$file" -o "$file"
}

issues_citation_submodule_roots() { # <root> → the gitlink roots, one per line
  ( cd "$1" && git ls-files --stage ) 2>/dev/null | awk '$1 == "160000" { print $4 }'
}

# A citation whose own directory is said twice — `tools/issues/tools/issues/close.sh` — names its answer: the
# collapsed form is the tracked path. Nothing on disk resolves the doubled form, so the classifier answers
# `absent` (correctly, and it must: the token does not exist), while the author meant the path inside it (#189).
issues_citation_collapsed() { # <token> → the token with its repeated leading directory removed, or nothing
  local tok="$1" segments k prefix rest
  segments=$(printf '%s' "$tok" | awk -F/ '{print NF}')
  k=1
  while [ "$k" -le $((segments / 2)) ]; do
    prefix=$(printf '%s' "$tok" | cut -d/ -f1-"$k")
    rest="${tok#"$prefix"/}"
    case "$rest" in
      "$prefix"/*) printf '%s\n' "$rest"; return 0 ;;
    esac
    k=$((k + 1))
  done
  return 0
}

# The canonical path a citation denotes, when the repository states it uniquely: the tracked path itself, or a
# path inside a submodule. Nothing here guesses — an ambiguous suffix prints nothing and is reported.
issues_citation_resolve() { # <token> → the path, or nothing
  local tok="$1" root="${ISSUES_CITATION_ROOT:-$ISSUES_ROOT}" idx="${ISSUES_CITATION_INDEX:-}" roots r found="" n=0
  issues_citation_is_path "$tok" || return 0
  [ -e "$root/$tok" ] && { printf '%s\n' "$tok"; return 0; }
  roots=$(issues_citation_submodule_roots "$root")
  while IFS= read -r r; do
    [ -n "$r" ] || continue
    if [ -e "$root/$r/$tok" ]; then printf '%s\n' "$r/$tok"; return 0; fi
  done <<< "$roots"
  if [ -n "$idx" ] && [ -f "$idx" ]; then
    while IFS= read -r found; do n=$((n + 1)); [ "$n" -eq 1 ] && first="$found"; done \
      < <(awk -v t="$tok" -v s="/$tok" '$0 == t || substr($0, length($0) - length(s) + 1) == s' "$idx")
    [ "$n" -eq 1 ] && printf '%s\n' "$first"
  fi
  return 0
}

issues_citation_class() { # <token> → exact|suffix|submodule|generated|not-a-path|absent
  local tok="$1" root="${ISSUES_CITATION_ROOT:-$ISSUES_ROOT}" idx="${ISSUES_CITATION_INDEX:-}" ext="${1##*.}" prefix r roots n=0 hits=0 first="" match=""
  issues_citation_is_path "$tok" || { printf 'not-a-path\n'; return 0; }
  while IFS= read -r prefix; do
    [ -n "$prefix" ] || continue
    case "$tok" in "$prefix"*) printf 'not-a-path\n'; return 0 ;; esac
  done < <(issues_citation_external_prefixes)
  if [ -n "$idx" ] && [ -f "$idx" ]; then
    while IFS= read -r match; do n=$((n + 1)); [ "$n" -eq 1 ] && first="$match"; done \
      < <(awk -v t="$tok" -v s="/$tok" '$0 == t || substr($0, length($0) - length(s) + 1) == s' "$idx")
    if [ "$n" -gt 0 ]; then
      roots=$(issues_citation_submodule_roots "$root")
      while IFS= read -r r; do
        [ -n "$r" ] || continue
        case "$first" in "$r"/*) printf 'submodule\n'; return 0 ;; esac
      done <<< "$roots"
      [ "$tok" = "$first" ] && { printf 'exact\n'; return 0; }
      printf 'suffix\n'
      return 0
    fi
  fi
  [ -e "$root/$tok" ] && { printf 'exact\n'; return 0; }
  if issues_citation_is_generated "$tok"; then
    printf 'generated\n'
    return 0
  fi
  # An unresolvable token with a data or a property extension is a runtime path or a property name —
  # `db.json`, `files/favorites.json`, `org.gradle.java.home` — not a source citation.
  if issues_citation_mention_only_extensions | grep -qxF -- "$ext"; then
    printf 'not-a-path\n'
    return 0
  fi
  printf 'absent\n'
}

issues_stale_citations_of() { # <text> → the tokens whose class is absent, one per line
  local tok
  while IFS= read -r tok; do
    [ -n "$tok" ] || continue
    [ "$(issues_citation_class "$tok")" = "absent" ] && printf '%s\n' "$tok"
  done < <(issues_citations_of "$1")
  return 0
}

# --------------------------------------------------------------------------- the derived answer (issue #1208)

# An outcome the item's own record settles must not be asked of a person: the worker that escalated wrote the fork
# into the item's comment and whoever answered wrote the verdict beside it, so repeating the outcome in a verb is the
# folklore #194 and the state-without-its-reason #192 in one call. `answer.sh --derive` takes the outcome from this
# class instead of from its caller.
#
# A row is one predicate: the outcome it derives, and the clause a refusal quotes for it — what the record would have
# had to name for it to hold, never "the predicate failed". The rows are answered in this order and the first that
# holds is the outcome, so a record that settles two of them settles the earlier one: a wait outranks a closure,
# because the item is still waiting then.
#
# A predicate is the function `issues_derive_<name>` over the item's issue JSON, and a name with no such function does
# not hold. #1209 fills `park`, #1210 `retire` and #1211 `continue`, so a half-landed sibling cannot derive an
# outcome by existing, and a record a predicate cannot settle is refused with its clause.
ISSUES_DERIVE_PREDICATES=(
  'park|the record names a wait the tracker still answers as unresolved'
  'retire|the record names a change the archive holds with a green tally'
  'continue|the record names a blocker the tree no longer holds'
)

# The verdict a derived answer writes when its predicate holds (issue #1208): the project's word, declared as the
# profile's `roles.heldVerdict` beside the namespaces it belongs to and read here so every predicate and the caller
# agree on it. A word an engine spelled itself would be a second copy of the vocabulary — `tools/check-portability.sh`
# refuses one — and the refusal is what caught this call site printing a literal. The negation is the engine's own
# (`unheld`), because a project declares what it writes and not every word a refusal is phrased with.
issues_held_verdict() {
  [ -n "${ISSUES_PROFILE:-}" ] ||
    issues_die "issues: the profile is not resolved — call issues_resolve before issues_held_verdict"
  jq -e '(.roles // {}) | has("heldVerdict")' "$ISSUES_PROFILE" >/dev/null 2>&1 ||
    issues_die "issues: the profile's roles section declares no heldVerdict — the derived answer writes it, so declare the word even when nothing derives"
  local word
  word=$(jq -r '.roles.heldVerdict // ""' "$ISSUES_PROFILE")
  [ -n "$word" ] ||
    issues_die "issues: the profile's roles.heldVerdict is empty — an outcome that holds has no word to write"
  printf '%s\n' "$word"
}

# The park a record states (issue #1209): the item's last comment carries the wait marker `issues_wait_of` reads, and
# the item it names is still open in the tracker. Held answers the decision the park records — the wait itself, so the
# queue prints `parked: wait for #<n>` the way it does for a person's typed park — and no proof, because a park closes
# on nothing. Everything else answers nothing and the row does not hold: no marker, a marker `issues_wait_of` refuses,
# a number the tracker does not resolve, an item the tracker has closed. A read that fails is the tracker not
# answering, which settles nothing here either — the clause names a condition the tracker *holds*, so a condition it
# could not be asked about is not one.
issues_derive_park() { # <issue-json> → held<TAB>decision<TAB>proof, or anything else and it does not hold
  local issue="${1:-}" waited state word
  issue=$(issues_filter_comments "$issue") || issue=""
  waited=$(issues_wait_of "$(printf '%s' "$issue" | jq -c '(.comments // []) | last // {}')")
  case "$waited" in ''|*[!0-9]*) return 0 ;; esac
  state=$(gh issue view "$waited" --json state --jq .state 2>/dev/null) || return 0
  [ "$state" = "OPEN" ] || return 0
  word=$(issues_held_verdict)
  printf '%s\twait for #%s, the wait the record states and the tracker answers as unresolved\t\n' "$word" "$waited"
}

# The archive directory a record's change name points at (issue #1210): the one directory the name resolves to,
# `--ambiguous` when more than one does, or nothing. The archive spells a landed change `<date>-<name>`, so the name
# resolves by one glob and never by a scan of the archive — 848 directories live there (measured 2026-12-05), and
# reading them all would make a derived retirement cost the archive's size. Two matches is a refusal and not the
# first hit, because the two carry different evidence and picking one would be picking the proof.
issues_archived_change_dirs() { # <name> → the one archive directory | --ambiguous | nothing
  local name="${1:-}" hit found="" count=0
  for hit in "$(issues_changes_dir)/archive/"*"-$name"; do
    [ -d "$hit" ] || continue
    found="$hit"
    count=$((count + 1))
  done
  case "$count" in
    0) return 0 ;;
    1) printf '%s\n' "$found" ;;
    *) printf '%s\n' "--ambiguous" ;;
  esac
}

# The last gate tally an archived change's evidence carries (issue #1210), as `<file><TAB><line>`, or
# `<file><TAB>!unreadable` for a file the reader could not open, or nothing when there is no tally at all.
#
# "Last" is the last line beginning `LOOP-GATE: tests=` in the file whose *name* sorts last, under `LC_ALL=C`, and it
# is name order rather than modification time on purpose: a checkout does not preserve mtime, so two readers of the
# same archive could disagree about which run was last, while the names the gate writes (`gate.log`, `<case>.log`)
# sort the same everywhere. A line is read only when it begins with the marker, so a sentence in a note or a case's
# assertion that quotes a tally is not a tally.
issues_gate_tally() { # <evidence-dir> → <file><TAB><line> | <file><TAB>!unreadable | nothing
  local dir="${1:-}" file line
  for file in $(find "$dir" -type f 2>/dev/null | LC_ALL=C sort -r); do
    [ -r "$file" ] || { printf '%s\t!unreadable\n' "$file"; return 0; }
    line=$(grep -F 'LOOP-GATE: tests=' "$file" 2>/dev/null | tail -1)
    [ -n "$line" ] || continue
    printf '%s\t%s\n' "$file" "$line"
    return 0
  done
}

# What one gate tally line states (issue #1210): `green` when the three counts are numbers and failures and errors are
# zero, `red` when they are numbers and either is above zero, and `placeholder` for anything else. The placeholder is
# not green: on 2026-12-05, 30 of the 638 tallies the archive carries are the literal `tests=<n> failures=<n> errors=<n>`
# — a template no run filled in — and a parse that read it as zero failures would close an item on a gate that never
# ran. A count this reader cannot parse is a tally it cannot vouch for, and it is the same "not green".
issues_tally_verdict() { # <line> → green | red | placeholder
  local line="${1:-}" tests failures errors
  tests=$(printf '%s' "$line" | sed -nE 's/^LOOP-GATE: tests=([^ ]*) failures=.*/\1/p')
  failures=$(printf '%s' "$line" | sed -nE 's/^LOOP-GATE: .*failures=([^ ]*) errors=.*/\1/p')
  errors=$(printf '%s' "$line" | sed -nE 's/^LOOP-GATE: .*errors=([^ ]*).*/\1/p')
  case "$tests$failures$errors" in
    ''|*[!0-9]*) printf '%s\n' 'placeholder' ;;
    *) if [ "$failures" -eq 0 ] && [ "$errors" -eq 0 ]; then
         printf '%s\n' 'green'
       else
         printf '%s\n' 'red'
       fi ;;
  esac
}

# The retirement a record settles (issue #1210): the item's body names a change (`issues_change_of`), the archive holds
# exactly one directory for that name, and the last tally in its evidence is green (`issues_gate_tally`,
# `issues_tally_verdict`). Held answers the closure the record settles and the evidence directory as its proof — which
# is why neither the outcome nor `--evidence` is typed: the change landed, and what it measured is what the item is
# closed on.
#
# It reads the record's name, the archive directory that name points at, and that directory's evidence. Nothing else:
# not the change's `tasks.md` or `verification.md`, neither its spec deltas nor its design — those state what was
# planned and what a person said was verified, while the tally is what a run measured. Every arm it cannot answer
# says why, so a refusal names the condition met and not only the clause: no name in the record, a name the archive
# does not hold, a name it holds twice, no evidence directory, no tally, a tally it could not read, a red tally, the
# placeholder. Each of those settles nothing, and a retirement that cannot name its proof settles nothing either.
issues_derive_retire() { # <issue-json> → held<TAB>decision<TAB>proof<TAB>why, or a non-held first field
  local issue="${1:-}" name dir proof tally file line verdict word
  name=$(issues_change_of "$(printf '%s' "$issue" | jq -r '.body // ""')")
  [ -n "$name" ] || { printf 'unheld\t\t\tthe record names no change, so there is nothing to retire\n'; return 0; }
  dir=$(issues_archived_change_dirs "$name")
  case "$dir" in
    '') printf 'unheld\t\t\tthe archive holds no *-%s directory, so the change never landed\n' "$name"; return 0 ;;
    '--ambiguous') printf 'unheld\t\t\tthe archive holds more than one *-%s directory, so the evidence is not settled\n' "$name"; return 0 ;;
  esac
  proof="$dir/evidence"
  [ -d "$proof" ] || { printf 'unheld\t\t\tthe archived change %s carries no evidence directory, so it states no tally\n' "$(basename "$dir")"; return 0; }
  tally=$(issues_gate_tally "$proof")
  [ -n "$tally" ] || { printf 'unheld\t\t\tthe evidence of %s carries no LOOP-GATE tally\n' "$(basename "$dir")"; return 0; }
  file=${tally%%$'\t'*}
  line=${tally#*$'\t'}
  [ "$line" != '!unreadable' ] || { printf 'unheld\t\t\tthe evidence file %s could not be read, so its tally is not the last one known\n' "$(basename "$file")"; return 0; }
  verdict=$(issues_tally_verdict "$line")
  case "$verdict" in
    placeholder) printf 'unheld\t\t\tthe last tally is the placeholder `%s`, which records no measurement\n' "$line"; return 0 ;;
    red) printf 'unheld\t\t\tthe last tally is red: %s\n' "$line"; return 0 ;;
  esac
  word=$(issues_held_verdict)
  printf '%s\tretired: the change %s is archived and the last gate tally it carries is green\t%s\t\n' \
    "$word" "$name" "${proof#"$ISSUES_ROOT"/}"
}

# The continue a record settles (issue #1211): the item's body names its blocker (`issues_blocker_of`) and that one
# token classifies `absent` through `issues_citation_class` — the classifier `issues_stale_citations_of` already
# asks, so this predicate and the stale-citation repair cannot disagree about a path — then the condition the item
# waited behind has left the tree and the item resumes. Held answers the decision the continue records and no
# proof, because a continue closes on nothing; the answer performs the transition a typed `--continue` does.
#
# It reads the marked token and the classifier's verdict on it, and it reads nothing else: not the prose, whose
# absent paths have legitimate causes the vocabulary cannot tell apart (#281; 18 of the 35 items the prose-based
# park held had no stale citation left at all). The index the suffix test needs is built here when the caller has
# not built one, so a bare class name that resolves by suffix outranks absence and a resolving token is never
# called gone.
#
# Every verdict but absent is an unheld arm that names what it met: `exact`, `suffix` and `submodule` still resolve
# the token; `generated` is an artefact the run produces, so its absence proves nothing; `not-a-path` is not a
# citation at all; and no marker, a malformed marker, a token the classifier answers nothing for all leave the row
# unheld and the item untouched.
issues_derive_continue() { # <issue-json> → held<TAB>decision<TAB>proof<TAB>why, or a non-held first field
  local issue="${1:-}" token verdict idx root word
  token=$(issues_blocker_of "$(printf '%s' "$issue" | jq -r '.body // ""')")
  [ -n "$token" ] || { printf 'unheld\t\t\tthe record names no blocker, so there is nothing whose absence proves the wait over\n'; return 0; }
  if [ -z "${ISSUES_CITATION_INDEX:-}" ] || [ ! -f "$ISSUES_CITATION_INDEX" ]; then
    idx=$(mktemp 2>/dev/null) || idx=""
    if [ -n "$idx" ]; then
      root="${ISSUES_CITATION_ROOT:-$ISSUES_ROOT}"
      ISSUES_CITATION_INDEX="$idx"
      trap "rm -f \"$idx\"" EXIT
      issues_citation_index_build "$root" "$idx" || true
    fi
  fi
  verdict=$(issues_citation_class "$token")
  word=$(issues_held_verdict)
  case "$verdict" in
    absent) printf '%s\tthe blocker %s the record names is absent from the tree\t\t\n' "$word" "$token"; return 0 ;;
    exact|suffix|submodule) printf 'unheld\t\t\tthe blocker %s still resolves in the tree (%s), so the wait it states is not over\n' "$token" "$verdict"; return 0 ;;
    generated) printf 'unheld\t\t\tthe blocker %s is generated, so its absence from the tree proves nothing\n' "$token"; return 0 ;;
    not-a-path) printf 'unheld\t\t\tthe blocker %s is not a path, so the class vocabulary cannot say the tree lost it\n' "$token"; return 0 ;;
    *) printf 'unheld\t\t\tthe classifier answered no verdict for the blocker %s, so its absence is not proven\n' "$token"; return 0 ;;
  esac
}

# issues_derive_answer <issue-json> → one row per predicate, tab-separated: the name, `held` or `unheld`, the clause,
# the decision the outcome records, the proof a closure closes on, and — for a predicate that did not hold — the
# condition it met, which the caller prints beside the clause so a refusal names what the record states rather than
# only what it would have had to state. Exits 0 when a predicate holds, 1 when none does — a caller writes nothing on
# 1 and names every row's clause. A predicate answers its own fields as `held<TAB>decision<TAB>proof`, or as
# `unheld<TAB><TAB><TAB>why`, or says anything else and does not hold, so a predicate that breaks fails closed.
issues_derive_answer() {
  local issue="${1:-}" row name clause verdict decision proof why holds=0 row_out rest word
  # Resolved in this shell, not inside the substitution that prints it: a profile that declares no `heldVerdict`
  # must stop the answer loudly instead of writing an empty verdict into a comment.
  word=$(issues_held_verdict)
  [ -n "$word" ] ||
    issues_die "issues: the profile's roles section declares no heldVerdict — the derived answer writes it, so declare the word even when nothing derives"
  for row in "${ISSUES_DERIVE_PREDICATES[@]}"; do
    name=${row%%|*}
    clause=${row#*|}
    verdict=""
    decision=""
    proof=""
    why=""
    if declare -F "issues_derive_$name" >/dev/null 2>&1; then
      row_out=$("issues_derive_$name" "$issue")
      # The row is split by parameter expansion rather than by `IFS=$'\\t' read`: a tab is IFS whitespace, so `read`
      # collapses a run of them and an empty decision or proof would shift the `why` into its field.
      verdict=${row_out%%$'\t'*}
      if [ "$verdict" = "$word" ]; then
        rest=${row_out#*$'\t'}
        decision=${rest%%$'\t'*}
        rest=${rest#*$'\t'}
        proof=${rest%%$'\t'*}
      else
        # A row that says anything else carries one field that is ever non-empty, the condition it met; a row with no
        # field at all met none it can name.
        why=${row_out##*$'\t'}
        [ "$why" != "$row_out" ] || why=""
      fi
    fi
    if [ "$verdict" = "$word" ]; then holds=1; why=""; else verdict="unheld"; decision=""; proof=""; fi
    printf '%s\t%s\t%s\t%s\t%s\t%s\n' "$name" "$verdict" "$clause" "$decision" "$proof" "$why"
  done
  [ "$holds" -eq 1 ]
}

# --------------------------------------------------------------------------- discovery, for the self-test

issues_discover() {
  issues_resolve "${1:-}"
  printf 'root=%s\n' "$ISSUES_ROOT"
  printf 'repo=%s\n' "$ISSUES_REPO"
  printf 'profile=%s\n' "${ISSUES_PROFILE_SOURCE:-$ISSUES_PROFILE}"
}

if [ "${BASH_SOURCE[0]}" = "$0" ]; then
  case "${1:-discover}" in
    discover) shift || true; issues_discover "${1:-}" ;;
    *) issues_die "usage: lib.sh [discover] [--profile <path>]" ;;
  esac
fi
