#!/usr/bin/env bash
# The `adapter#` cases — bodies only (issue #1130). the external CLI adapter.
# The declared set and the arm table are `tools/loop/tests/loop-case-index.sh`'s, read once by
# `tools/loop/tests/loop-cases.sh`; this file answers no row of its own (`loop_shell_cases` prints
# nothing), so the suite's order is the declared set's order.

loop_shell_cases() { :; }

# The adapter the configuration names (`tools/pi-child-events.sh`) is the one place this project's agent and
# its output mode are a fact, and it appends that flag immediately before the prompt. The child has to see it
# as **words of its own** — `--mode`, then `json` — because that is what an option parser reads. Handed over as
# one quoted string the agent rejects the whole argv, exits in seconds, and the run records an item it never
# worked: measured 2026-10-20, every child of a run died with `Error: Unknown option: --mode json`, two in a
# row, and the run stopped after 3 min of an 8 h budget with nothing merged (its state: `.pi/issue-loop/run.json`).
#
# The case drives the real adapter against a child that only records its argv, so the assertion is on the
# adapter and not on an agent, a model or a token. A project that has no adapter — the porting recipe deletes
# it and names a plain command — has nothing to assert here.
case_adapter_modeFlagIsItsOwnArgument() {
  # files: tools/pi-child-events.sh tools/pi-shell-refusal.mjs tools/pi-trim-result.mjs
  local d prompt recorder got
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  assert_eq "$(printf -- '-e\n%s\n-e\n%s\n--mode\njson\n--no-context-files\n%s' \
    "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs" "$prompt")" "$got" \
    "the child sees the bound's extension, the shell policy's extension, the mode flag as two arguments, then the context switch, then the prompt"
  return 0
}
# The child inherits the run's environment and nothing between the two guarantees it carries the directory this
# project's agent keeps its own tools in (issue #796): 36 of 36 `ctx_grep` calls a child made on 2026-11-06 answered
# `zsh:1: command not found: rg` although the binary is in that directory (`evidence/ctx-grep-census.py`: 282 of 482
# `ctx_grep` calls over this archive), and a run started from a context whose `PATH` lacks it hands every worker no
# `rg` — the binary `ctx_grep` and the agent's own subprocesses look for. The adapter is the one place a fact about
# this project's agent may live (design D16), so the directory is prepended there — idempotent, and only when it
# exists.
case_adapter_theChildIsStartedWithItsToolDirectoryOnPath() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got first
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  mkdir -p "$d/agent/bin"
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$PATH" > "$RECORD"'
  } > "$recorder"
  # The inherited `PATH` is the one a run started from a bare shell has: the standard directories and not this
  # project's agent directory, which is what the child has to gain.
  PI_CODING_AGENT_DIR="$d/agent" RECORD="$d/path.txt" PATH="/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/path.txt" 2>/dev/null || true)
  [ -n "$got" ] || fail "the child recorded no PATH: $(head -3 "$d/out")"
  first=${got%%:*}
  assert_eq "$d/agent/bin" "$first" "the child's PATH begins with the agent's own tool directory (issue #796)"
  assert_contains "$got" "/usr/bin" "and the PATH it inherited is kept behind it"

  # A directory that is not there changes nothing: the two candidates are the agent's own (which this case moved) and
  # the home directory's, so a tree with neither keeps the PATH it was given — and no child is started with a path
  # that does not exist.
  PI_CODING_AGENT_DIR="$d/absent" HOME="$d/nohome" RECORD="$d/path-absent.txt" PATH="/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-absent" 2>&1 ||
    fail "the adapter exited non-zero with no tool directory: $(head -3 "$d/out-absent")"
  assert_eq "/usr/bin:/bin" "$(cat "$d/path-absent.txt" 2>/dev/null || true)" \
    "a directory that does not exist is not added to the child's PATH"

  # …and a PATH that already carries it gains no second copy: a run whose own environment has the directory must not
  # hand its children a PATH that grows by one entry per hop.
  PI_CODING_AGENT_DIR="$d/agent" RECORD="$d/path-twice.txt" PATH="$d/agent/bin:/usr/bin:/bin" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-twice" 2>&1 ||
    fail "the adapter exited non-zero with the directory already on PATH: $(head -3 "$d/out-twice")"
  got=$(cat "$d/path-twice.txt" 2>/dev/null || true)
  assert_eq "1" "$(printf '%s' "$got" | tr ':' '\n' | grep -cx -- "$d/agent/bin")" \
    "a PATH that already carries the directory gains no second copy of it"
  return 0
}
# What the adapter keeps is bounded (issue #802). The stream it writes grew for the item's whole life and across
# attempts, with no bound of any kind — measured 2026-11-06, 254 streams held 3 483 MiB and one file 63 MiB — so a
# stream past `LOOP_CHILD_EVENTS_MAX_BYTES` drops its oldest half and records the drop: the first line says how many
# lines, bytes and `turn_end`s went, and the newest event survives. A reader that counts turns adds what the record
# says it dropped (`run.sh`'s `child_turns` does), which is the invariant the `run#` case beside this group drives
# through a child.
case_adapter_theKeptStreamIsBoundedAndItsRotationIsRecorded() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f short aged kept summarised turns size aged_before aged_after line delta_bytes
  local aged_summarised aged_deltas_before aged_deltas_after
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
# A turn is three deltas, a tool record and a turn record: the deltas are the bulk and the records are what a rotation
# keeps, so a fixture of records alone has nothing for the delta pass to trim (issue #971).
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  j=0
  while [ "$j" -lt 3 ]; do
    j=$((j + 1))
    printf '{"type":"message_update","usage":{"input":10,"output":1},"assistantMessageEvent":{"type":"text_delta","delta":"%s"}}\n' "$pad$pad"
  done
  printf '{"type":"tool_execution_end","toolCallId":"t%s","toolName":"bash","durationMs":5}\n' "$i"
  # The `usage` on every `turn_end` is what lets the delta pass go: the rotation drops `message_update` only when every
  # turn record of the stream carries the usage those updates hold (`state.sh` reads a turn's spend from either), so a
  # fixture without it would exercise only the summarise pass and leave the payload standing.
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":10,"output":1}},"n":%s,"pad":"%s"}\n' "$i" "0000000000000000000000000000000000000000000000000000000000000000"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=2048 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the newest event survives the rotation"
  assert_eq "1" "$(grep -c '"type":"stream_rotation"' "$f" || true)" \
    "one record stands for every rotation the stream went through"
  # A rotation summarises the oldest turns instead of removing them (issue #971): the record names the turns it
  # summarised and the turns it kept, and the stream carries one `turn_end` per turn — the summarised ones marked, so
  # the count of turns is the count of `turn_end` lines and not the residue of a deletion.
  summarised=$(head -n 1 "$f" | jq -r '.turns_summarised // 0')
  kept=$(head -n 1 "$f" | jq -r '.turns_kept // 0')
  turns=$(grep -c '"type":"turn_end"' "$f" || true)
  [ "$summarised" -gt 0 ] || fail "the record says it summarised no turn, on a stream that held 40: $summarised"
  assert_eq "40" "$(( summarised + kept ))" \
    "what the record summarised plus what it kept is every turn the child took"
  assert_eq "$turns" "$(( summarised + kept ))" \
    "and the stream carries one record per turn, so the two sides agree with the lines a reader counts"
  # The bound is the payload's and not the turns' (issue #971): a rotation summarises the oldest turns and keeps one
  # record per turn, so what the bound still holds is the delta lines — the payload — and the records stand above it,
  # one per turn plus the tool records a turn wrote. What the bound still forbids is the thing
  # `aStreamStillOverItsBoundAfterTheDeltaPass` reads: a stream the delta pass leaves over it is cut and recorded, not
  # left whole.
  line=$(bash "$emitter" </dev/null | LC_ALL=C awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }')
  delta_bytes=$(grep -E '^\{"type": *("message_update"|"tool_execution_update")' "$f" | wc -c)
  size=$(wc -c < "$f")
  [ "$delta_bytes" -le "$(( 2048 + line + 1 ))" ] ||
    fail "the kept stream carries more payload than its bound: $delta_bytes B of delta lines in $size B"
  assert_eq "40" "$(grep -c '"type":"tool_execution_end"' "$f" || true)" \
    "and every tool record the turns wrote stands beside them"

  # A stream that was *already* past its bound when the child started is rotated by the first event appended to it:
  # the count is seeded from the file's own size, so a child that appends less than a bound still brings an aged file
  # down. Without the seed the bound only ever caps what one child adds, and a file that outgrew its bound — the
  # archive's largest stream, 63.47 MiB — stays whole for the item's whole life, which is the defect this case is for.
  # A rotation summarises the aged turns rather than dropping them (issue #971), so what it takes off an aged file is its
  # payload: the turns stand as records while the deltas the aged turns carried are what the bound reclaims.
  aged="$d/aged.jsonl"
  bash "$emitter" </dev/null > "$aged"
  aged_before=$(wc -c < "$aged")
  aged_deltas_before=$(grep -c '"type":"message_update"' "$aged" || true)
  [ "$aged_before" -gt 2048 ] || fail "the stream written before the child is not past the bound: $aged_before B"
  [ "$aged_deltas_before" -gt 100 ] || fail "the aged stream is not delta-heavy: $aged_deltas_before payload lines"
  LOOP_CHILD_EVENTS="$aged" LOOP_CHILD_EVENTS_MAX_BYTES=2048 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out-aged" 2>&1 ||
    fail "the adapter exited non-zero on a stream already past its bound: $(head -3 "$d/out-aged")"
  assert_eq "stream_rotation" "$(head -n 1 "$aged" | jq -r '.type // ""' 2>/dev/null)" \
    "a stream already past its bound is rotated by the first event appended to it"
  assert_eq "message_end" "$(tail -n 1 "$aged" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives that rotation"
  aged_summarised=$(head -n 1 "$aged" | jq -r '.turns_summarised // 0')
  [ "$aged_summarised" -ge 40 ] ||
    fail "the aged stream's own 40 turns were not summarised at the first append: $aged_summarised"
  aged_after=$(wc -c < "$aged")
  aged_deltas_after=$(grep -c '"type":"message_update"' "$aged" || true)
  [ "$aged_deltas_after" -le "$aged_deltas_before" ] ||
    fail "the aged stream's payload was not reclaimed: $aged_deltas_before → $aged_deltas_after payload lines, $aged_after B"
  assert_eq "80" "$(grep -c '"type":"turn_end"' "$aged" || true)" \
    "and both children's turns stand as records: the aged 40 and the 40 this one took"

  # A stream under the bound is kept whole and carries no record: the bound is a bound on the tail, not a rewrite of
  # every item's history (the recorded value is above the median item's whole stream).
  short="$d/short.jsonl"
  LOOP_CHILD_EVENTS="$short" LOOP_CHILD_EVENTS_MAX_BYTES=1048576 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out-short" 2>&1 ||
    fail "the adapter exited non-zero under the bound: $(head -3 "$d/out-short")"
  assert_eq "0" "$(grep -c '"type":"stream_rotation"' "$short" || true)" \
    "a stream under its bound is not rotated"
  assert_eq "40" "$(grep -c '"type":"turn_end"' "$short" || true)" \
    "and keeps every line it was given"
  return 0
}
# A rotation keeps the records the spend is computed from (issue #840). Keeping the newest half of the lines dropped
# whatever happened to be old, and the old lines are where `turn_end` and `tool_execution_end` live — the records
# `state.sh`'s `child_usage_json` sums an item's `turns`, `tokens`, `phases`, `roles` and `afterGate` from. Measured on
# the run started 2026-11-09T21:42:41Z: nine of fifteen item streams rotated and dropped 1 697 `turn_end` records
# against the 1 372 turns the state recorded. What fills a stream is not records but deltas — 16 662 of the ~17 400
# lines surviving in `items/833/events.jsonl` are `message_update` — so a rotation drops those first and keeps every
# record line. A stream still over its bound after that pass is cut at all, which is what the case beside this one
# pins (`adapter#aStreamStillOverItsBoundAfterTheDeltaPassIsCutAndRecorded`).
case_adapter_aRotatedStreamKeepsEveryTurnEnd() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f pristine prefix single deltas kept_deltas dropped_lines dropped_bytes record_bytes
  local delta_re line
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  delta_re='"type": *("message_update"|"tool_execution_update")'
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  # A stream of the shape a child's is: three deltas and a streamed tool output per turn, a turn record and the two
  # tool records. The deltas are the bulk — about 1.4 kB per turn against 250 B of records — so a bound that trims
  # the deltas brings the file under itself, which is what makes "no turn was dropped" the whole-line path's absence
  # and not a coincidence of where the bound fell.
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 30 ]; do
  i=$((i + 1))
  printf '{"type":"turn_start","n":%s}\n' "$i"
  j=0
  while [ "$j" -lt 3 ]; do
    j=$((j + 1))
    printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$((i * 1000 + j))" "$pad" "$pad"
  done
  printf '{"type":"tool_execution_update","toolCallId":"c%s","output":"%s%s"}\n' "$i" "$pad" "$pad"
  printf '{"type":"tool_execution_start","toolCallId":"c%s","toolName":"ctx_read"}\n' "$i"
  printf '{"type":"tool_execution_end","toolCallId":"c%s","toolName":"ctx_read","durationMs":5}\n' "$i"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[]}}\n' "$((i * 1000 + 3))"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  deltas=$(grep -cE "$delta_re" "$pristine" || true)
  [ "$deltas" -gt 100 ] || fail "the fixture is not delta-heavy: $deltas delta lines beside 30 turns"
  assert_eq "30" "$(grep -cE '"type": *"turn_end"' "$f" || true)" \
    "every turn_end the child wrote survives the rotation"
  assert_eq "30" "$(grep -cE '"type": *"tool_execution_end"' "$f" || true)" \
    "and every tool_execution_end, the other record the spend is summed from"
  assert_eq "0" "$(head -n 1 "$f" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "so the record says it dropped no turn at all"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives as it did before"
  # Every record line of the stream is in the rotation's result, once and in its own order: what a rotation may remove
  # is the deltas, and this is the whole of what "keeps every record" means — a count of one type would not notice the
  # other three going.
  assert_eq "$(grep -vE "$delta_re" "$pristine" | cksum)" "$(tail -n +2 "$f" | grep -vE "$delta_re" | cksum)" \
    "every record line of the stream survives the rotation, in order and once"
  dropped_lines=$(head -n 1 "$f" | jq -r '.dropped_lines // 0' 2>/dev/null)
  [ "$dropped_lines" -gt 0 ] || fail "the rotation of a delta-heavy stream dropped nothing: $dropped_lines lines"
  kept_deltas=$(grep -cE "$delta_re" "$f" || true)
  [ "$(( dropped_lines + kept_deltas ))" -le "$deltas" ] ||
    fail "the rotation dropped more lines than the stream has deltas: $dropped_lines + $kept_deltas of $deltas"
  line=$(LC_ALL=C awk '{ if (length($0) > n) n = length($0) } END { print n + 0 }' "$pristine")
  [ "$(wc -c < "$f")" -le "$(( 16384 + line + 1 ))" ] ||
    fail "the rotated stream is not bounded by its 16384 B plus one line: $(wc -c < "$f") B"

  # …and the record says what it dropped, exactly (issue #840, "dropped_bytes must describe what was actually
  # dropped"). One rotation, made by handing the child the first prefix of the stream that crosses the bound and
  # nothing after it: the file it is handed is over its bound on its last line, so a single rotation runs, and then
  # the arithmetic is exact — the bytes it dropped plus the record lines that survived are the file it was handed.
  prefix="$d/prefix.jsonl"
  awk -v bound=16384 '{ n += length($0) + 1; print; if (n > bound) exit }' "$pristine" > "$prefix"
  single="$d/single.jsonl"
  LOOP_CHILD_EVENTS="$single" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash -c "cat '$prefix'" "$prompt" </dev/null >"$d/out-single" 2>&1 ||
    fail "the adapter exited non-zero on a stream that crosses its bound once: $(head -3 "$d/out-single")"
  assert_eq "stream_rotation" "$(head -n 1 "$single" | jq -r '.type // ""' 2>/dev/null)" \
    "a stream handed over already past its bound is rotated on its first event"
  assert_eq "0" "$(tail -n +2 "$single" | grep -cE "$delta_re" || true)" \
    "and one rotation takes every delta line of it, the bound being crossed once"
  dropped_lines=$(head -n 1 "$single" | jq -r '.dropped_lines // 0' 2>/dev/null)
  dropped_bytes=$(head -n 1 "$single" | jq -r '.dropped_bytes // 0' 2>/dev/null)
  record_bytes=$(head -n 1 "$single" | wc -c | tr -d ' ')
  assert_eq "$(wc -c < "$prefix" | tr -d ' ')" "$(( dropped_bytes + $(wc -c < "$single") - record_bytes ))" \
    "the bytes the record says it dropped are the bytes of the lines it dropped, never the record it is written in"
  assert_eq "$(grep -cE "$delta_re" "$prefix" || true)" "$dropped_lines" \
    "and the lines it says it dropped are the delta lines of the file it was handed"
  return 0
}
# An update-only stream keeps the usage records it has (issue #840). The delta pass drops `message_update` only when
# every `turn_end` of the stream carries a usage for the turn to fall back on, and on a stream that holds **no**
# `turn_end` that condition is vacuously true — so the pass dropped every update a 57-line update-only stream had and
# `state.sh`'s `turns` read 1 → 0 for it, where the parent stream kept 28 updates. No turn record means no fallback: the
# updates are the only usage the stream reports, and they stay.
case_adapter_anUpdateOnlyStreamKeepsItsUpdates() {
  # files: tools/pi-child-events.sh
  local d prompt emitter pristine f updates prefix
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 40 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":1000,"output":10,"cacheRead":20000,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$pad" "$pad"
  printf '{"type":"tool_execution_update","toolCallId":"c%s","output":"%s%s"}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  pristine="$d/pristine.jsonl"
  bash "$emitter" </dev/null > "$pristine"
  [ "$(grep -cE '^\{"type": *"turn_end"' "$pristine" || true)" -eq 0 ] ||
    fail "the fixture holds a turn_end, so its precondition is not the vacuous one"
  # One rotation and no whole-line cut: the child is handed the first prefix of the stream that crosses the 16 KiB bound
  # and nothing after it, so the delta pass is the only pass that runs and what survives it is the stream's own updates.
  prefix="$d/prefix.jsonl"
  awk -v bound=16384 '{ n += length($0) + 1; print; if (n > bound) exit }' "$pristine" > "$prefix"
  updates=$(grep -cE '^\{"type": *"message_update"' "$prefix" || true)
  [ "$updates" -gt 0 ] || fail "the handed-over prefix holds no update: $updates"
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=16384 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash -c "cat '$prefix'" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream is rotated, its size being past the 16384 B bound"
  assert_eq "$updates" "$(grep -cE '^\{"type": *"message_update"' "$f" || true)" \
    "every update of an update-only stream survives the rotation, the only usage record it has"
  assert_eq "0" "$(grep -cE '^\{"type": *"tool_execution_update"' "$f" || true)" \
    "while the streamed tool output, which nothing reads, goes either way"
  assert_eq "0" "$(head -n 1 "$f" | jq -r '.dropped_turn_ends // 0' 2>/dev/null)" \
    "and the record says it dropped no turn, there being none to drop"
  return 0
}
# The whole-line pass is the fallback, not the rule (issue #840): a stream the delta pass cannot bring under its
# bound — the records alone outgrow it — has its oldest half passed again, and since issue #971 that pass
# **summarises** the turns instead of cutting them: one `turn_end` per turn survives, carrying what the spend is
# counted in and not the payload it was counted from. What this case pins is the fallback's own trigger and its
# cumulative shape — the stream is rotated, it still answers every turn of the item, and the record accounts for both
# sides of the pass. The case that reads the figures off the summary itself is `run#aRotatedStreamKeepsEveryTurn`
# beside this one; the name here is the one the shipped spec points at.
case_adapter_aStreamStillOverItsBoundAfterTheDeltaPassIsCutAndRecorded() {
  # files: tools/pi-child-events.sh
  local d prompt emitter f summarised kept
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  emitter="$d/emitter.sh"
  cat > "$emitter" <<'EMITTER'
#!/usr/bin/env bash
pad='................................................................'
i=0
while [ "$i" -lt 60 ]; do
  i=$((i + 1))
  printf '{"type":"message_update","usage":{"input":%s,"output":1,"cacheRead":0,"cacheWrite":0},"assistantMessageEvent":{"type":"text_delta","contentIndex":0,"delta":"%s%s"}}\n' "$i" "$pad" "$pad"
  printf '{"type":"turn_end","message":{"role":"assistant","usage":{"input":%s,"output":2,"cacheRead":0,"cacheWrite":0},"durationMs":10,"content":[{"type":"thinking","thinking":"%s%s"}]}}\n' "$i" "$pad" "$pad"
done
printf '{"type":"message_end","message":{"role":"assistant","content":"OK"}}\n'
EMITTER
  f="$d/events.jsonl"
  LOOP_CHILD_EVENTS="$f" LOOP_CHILD_EVENTS_MAX_BYTES=4096 \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$emitter" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  [ -s "$f" ] || fail "the adapter kept no stream: $(head -3 "$d/out")"
  assert_eq "stream_rotation" "$(head -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "the stream's first line records the rotation"
  assert_eq "message_end" "$(tail -n 1 "$f" | jq -r '.type // ""' 2>/dev/null)" \
    "and the newest event survives the cut"
  assert_eq "0" "$(grep -cE '"type": *"message_update"' "$f" || true)" \
    "the delta pass ran first: no delta line survives a rotation of this stream"
  summarised=$(grep -c '"summarised":true' "$f" || true)
  kept=$(grep -cE '"type": *"turn_end"' "$f" || true)
  [ "$summarised" -gt 0 ] ||
    fail "the records alone outgrew the bound, so the fallback owes a summarised turn: the stream carries none"
  assert_eq "60" "$kept" \
    "one record per turn survives the fallback, the summarised ones in it"
  assert_eq "60" "$(( summarised + $(head -n 1 "$f" | jq -r '.turns_kept // 0' 2>/dev/null) ))" \
    "and the rotation accounts for every turn of the item: summarised plus kept"
  assert_eq "1" "$(grep -c '"type":"stream_rotation"' "$f" || true)" \
    "one record stands for every rotation the stream went through"
  return 0
}
# The child is started in the project, so the agent would turn the `AGENTS.md` it discovers there into a
# `project_context` section of its system prompt — 25 624 of the 33 088 characters of the system prompt on the
# stream of one item (probe `sections-probe.py`), re-read on every turn of a child whose whole work is one
# item (issue #661). The adapter therefore starts it with `--no-context-files`, and with nothing else that
# would move the policy the flag must not take with it: the start directory is what resolves this project's
# tool policy, so a word that changes the trust (`-a`, `-na`), replaces the prompt (`--system-prompt`) or
# narrows the tools (`-t`, `-ns`) is the defect this case exists for. That the children still start in the
# project is `run#childStartsInTheProjectRoot`, which this flag must leave green.
case_adapter_theChildIsStartedWithoutContextFiles() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got extra
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  assert_contains "$got" "--no-context-files" \
    "the child is started without the project's context files (issue #661)"
  extra=$(printf '%s\n' "$got" |
    grep -xE -- '-a|--approve|-na|--no-approve|--system-prompt|--append-system-prompt|-t|--tools|-ns|--no-skills' || true)
  assert_eq "" "$extra" "no word the child is started with moves its trust, its prompt or its tools"
  return 0
}
# The bound reaches a child only if the process that starts it loads the extension (issue #660): the adapter is
# the one place this project's agent flags live, and every child goes through it, so the word is asserted there
# and not in a phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). What
# the child is handed as the bound is the recorded value, not a second copy of it: the adapter reads it from
# `tools/loop/loop.conf`, and a number that drifts from that file is a red case. The record of a trim is a fact of
# the item and not of the child's memory, so the second half asserts where it lands: the adapter names
# `<item dir>/tool-result-trims.log` beside the event stream the run gave that child, and names nothing when it was
# started by hand. That export was the one line no case and no mutation touched in the first round — deleting it
# left all four other cases green while every trim record silently vanished (review of #660).
case_adapter_theChildIsStartedWithTheResultBound() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/loop.conf tools/loop/ tools/pi-child-events.sh tools/pi-trim-result.mjs
  local d prompt recorder got ext line next recorded handed recorded_age
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  ext="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$ext" ] \
    || fail "the adapter loads the result bound, and $ext is not in the tree (issue #660)"
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
    printf '%s\n' 'printf "%s\n" "$LOOP_TOOL_RESULT_MAX_CHARS" > "$RECORD.bound"'
    printf '%s\n' 'printf "%s\n" "$LOOP_TOOL_RESULT_AGE_TURNS" > "$RECORD.age"'
    printf '%s\n' 'printf "%s\n" "${LOOP_TOOL_RESULT_TRIM_RECORD:-}" > "$RECORD.record"'
  } > "$recorder"
  # The stream is unset explicitly: the suite may itself run inside a child whose run exported one, and a "started by
  # hand" assertion that inherited it would measure the run's stream rather than the adapter's silence. The trim
  # record is unset with it, for the same reason: a run exports one into every child it starts, and a hand-started
  # child that inherited it would name the run's record instead of none (review of #320).
  env -u LOOP_CHILD_EVENTS -u LOOP_TOOL_RESULT_TRIM_RECORD RECORD="$d/argv.txt" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  line=$(printf '%s\n' "$got" | grep -n -x -- '-e' | head -1 | cut -d: -f1)
  [ -n "$line" ] || fail "the child is started without the result bound: no -e in $got"
  next=$(printf '%s\n' "$got" | sed -n "$((line + 1))p")
  assert_eq "$ext" "$next" "the word after -e is the file that applies the bound"
  assert_contains "$(cat "$ext")" 'tool_result' \
    "and that file is a hook on the tool result, not a flag that happens to be accepted"
  recorded=$(sed -n 's/^LOOP_TOOL_RESULT_MAX_CHARS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded" ] || fail "the project records no LOOP_TOOL_RESULT_MAX_CHARS in tools/loop/loop.conf"
  handed=$(cat "$d/argv.txt.bound" 2>/dev/null || true)
  assert_eq "$recorded" "$handed" "the bound the child is handed is the number the project recorded"
  # …and the age a result leaves the request after (issue #1002) is the number the project recorded too, read from the
  # same file by the same adapter: a child started with a rule of its own would age results a run did not ask it to.
  recorded_age=$(sed -n 's/^LOOP_TOOL_RESULT_AGE_TURNS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' \
    "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" | tail -1)
  [ -n "$recorded_age" ] || fail "the project records no LOOP_TOOL_RESULT_AGE_TURNS in tools/loop/loop.conf"
  assert_eq "$recorded_age" "$(cat "$d/argv.txt.age" 2>/dev/null || true)" \
    "the age the child is handed is the number the project recorded"
  # …and a configuration that records no age hands `0`, the arm that leaves every request as the session holds it: no
  # child may lose a result by a key nobody wrote.
  mkdir -p "$d/tools/loop"
  cp "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" "$d/tools/" \
    || fail "the adapter's own file is not in the tree: tools/pi-child-events.sh cannot be copied"
  sed '/^LOOP_TOOL_RESULT_AGE_TURNS=/d' "$LOOP_PROJECT_ROOT/tools/loop/loop.conf" > "$d/tools/loop/loop.conf"
  env -u LOOP_CHILD_EVENTS -u LOOP_TOOL_RESULT_TRIM_RECORD -u LOOP_TOOL_RESULT_AGE_TURNS RECORD="$d/noage.txt" \
    bash "$d/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out-noage" 2>&1 \
    || fail "the adapter exited non-zero against a configuration that records no age: $(head -3 "$d/out-noage")"
  assert_eq "0" "$(cat "$d/noage.txt.age" 2>/dev/null || true)" \
    "a configuration that records no age hands the child 0, the arm that cannot drop a result"
  assert_eq "" "$(cat "$d/argv.txt.record" 2>/dev/null || true)" \
    "a child started by hand, with no event stream, names no record file and writes nothing into the project"
  RECORD="$d/events-argv.txt" LOOP_CHILD_EVENTS="$d/events.jsonl" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out-events" 2>&1 ||
    fail "the adapter exited non-zero with an event stream: $(head -3 "$d/out-events")"
  assert_eq "$d/tool-result-trims.log" "$(cat "$d/events-argv.txt.record" 2>/dev/null || true)" \
    "the trim is recorded beside the child's own event stream, in the item's directory"
  return 0
}
# The bound cuts every result but one class: `guidelines/BuildEvidence.md` §4d's diagnosis reads a gate log and the
# suite XMLs whole — the failing case's `file:line`, the JUnit `timestamp` order a failing set is bisected in, the
# failed step and the flake line — and a cut there withholds the fact the next round attributes the run with. So
# the trimmer holds gate/evidence output to `GATE_EVIDENCE_BOUND` (4 000) instead of the recorded bound, by content
# (`LOOP-GATE` line, `<testsuite` root) or by path (`gate.log`, `.xml`), which are the two things a hook event
# carries — and it keeps both ends of the exempt class, because §4d reads the verdict line at the head and the failed
# step at the tail. The cases below drive the trimmer's own CLI, so the rules they prove are the hook's
# (issue #660, #1044).
case_adapter_theResultBoundExemptsGateEvidence() {
  # files: tools/loop/tests/loop-cases.sh tools/loop/tests/loop-selftest.sh tools/pi-trim-result.mjs
  local d trim plain small gate xml big out
  trim="$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs"
  [ -f "$trim" ] || fail "nothing bounds a tool result: $trim is not in the tree (issue #660)"
  d=$(scratch)

  # (a) a normal result over the bound arrives cut at it — 6 000 characters against a bound of 4 000.
  plain="$d/plain.txt"
  { head -c 5989 /dev/zero | tr '\0' 'a'; printf 'PLAIN-TAIL\n'; } > "$plain"
  out="$d/plain.out"
  node "$trim" --bound 4000 --tool ctx_shell < "$plain" > "$out" \
    || fail "the bound exited non-zero: $(head -3 "$out")"
  assert_eq "$(head -c 4000 "$plain")" "$(head -c 4000 "$out")" \
    "a normal result above 4 000 arrives cut at its first 4 000 characters"
  assert_contains "$(cat "$out")" 'the first 4000 are shown' "and the cut is named: $(cat "$out")"
  assert_not_contains "$(cat "$out")" 'PLAIN-TAIL' "the tail past the bound is not handed over"

  # (b) gate/evidence output above the 2 000 the project records is not cut at it: the LOOP-GATE verdict line §4d
  # reads whole, held at the class's own 4 000 instead.
  gate="$d/gate.txt"
  {
    printf 'LOOP-GATE: tests=558 failures=0 errors=0 (tools/loop/tests/loop-selftest.sh --from-git abc1234 240s)\n'
    head -c 2980 /dev/zero | tr '\0' 'g'
    printf 'GATE-TAIL\n'
  } > "$gate"
  out="$d/gate.out"
  node "$trim" --bound 2000 --tool ctx_shell < "$gate" > "$out" \
    || fail "the trimmer exited non-zero on gate output: $(head -3 "$out")"
  assert_eq "$(wc -c < "$gate" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "gate/evidence output above 2 000 is not cut at the recorded bound"
  assert_not_contains "$(cat "$out")" 'LOOP-TRIMMED' "and nothing says it was cut: $(cat "$out")"
  assert_contains "$(cat "$out")" 'GATE-TAIL' "the tail §4d's diagnosis reads whole is still there"

  # …the same by content for a suite XML, and by path for both, since a read tool is what carries a path.
  xml="$d/suite.xml"
  {
    printf '<?xml version="1.0" encoding="UTF-8"?>\n<testsuite name="tools_loop_tests" tests="558" failures="0">\n'
    head -c 2880 /dev/zero | tr '\0' 'x'
    printf 'XML-TAIL\n</testsuite>\n'
  } > "$xml"
  out="$d/suite.out"
  node "$trim" --bound 2000 --tool ctx_read < "$xml" > "$out" \
    || fail "the trimmer exited non-zero on a suite XML: $(head -3 "$out")"
  assert_eq "$(wc -c < "$xml" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "a suite XML above 2 000 is not cut at the recorded bound"
  small="$d/small.txt"
  { head -c 2989 /dev/zero | tr '\0' 'p'; printf 'SMALL-TAIL\n'; } > "$small"
  out="$d/gatepath.out"
  node "$trim" --bound 2000 --tool ctx_read --path "items/816/gate.log" < "$small" > "$out" \
    || fail "the trimmer exited non-zero on a gate log path: $(head -3 "$out")"
  assert_eq "$(wc -c < "$small" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "a plain result read from a gate log path is held as gate evidence"
  out="$d/xmlpath.out"
  node "$trim" --bound 2000 --tool ctx_read --path "build/test-results/test/TEST-tools.xml" < "$small" > "$out" \
    || fail "the trimmer exited non-zero on a suite XML path: $(head -3 "$out")"
  assert_eq "$(wc -c < "$small" | tr -d ' ')" "$(wc -c < "$out" | tr -d ' ')" \
    "and a plain result read from a suite XML path the same"

  # (c) …and the exempt class is bounded at 4 000, not exempt from every bound (issue #1044): a 5 000-character
  # gate log read at the recorded 2 000 arrives cut at 4 000 — both ends kept, because §4d's diagnosis reads the
  # verdict line at the head and the failed step at the tail, while the middle it withholds is named.
  big="$d/gate-big.txt"
  {
    printf 'LOOP-GATE: tests=558 failures=0 errors=0\n'
    head -c 1959 /dev/zero | tr '\0' 'g'
    printf 'GATE-MIDDLE\n'
    head -c 2978 /dev/zero | tr '\0' 'h'
    printf 'GATE-DEEP\n'
  } > "$big"
  assert_eq "5000" "$(wc -c < "$big" | tr -d ' ')" "the arm's fixture is a 5 000-character gate log"
  out="$d/gate-big.out"
  node "$trim" --bound 2000 --tool ctx_shell < "$big" > "$out" \
    || fail "the trimmer exited non-zero on oversized gate output: $(head -3 "$out")"
  { head -c 2000 "$big"; tail -c 2000 "$big"; } > "$d/gate-big.kept"
  assert_eq "$(cat "$d/gate-big.kept")" "$(head -c 4000 "$out")" \
    "gate/evidence above 4 000 keeps its first 2 000 characters and its last 2 000"
  assert_contains "$(head -c 4000 "$out")" 'LOOP-GATE: tests=558' \
    "the verdict line §4d attributes with stands at the head"
  assert_contains "$(cat "$out")" 'GATE-DEEP' "and the failed step at the tail survives the cut"
  assert_not_contains "$(cat "$out")" 'GATE-MIDDLE' "while the middle of the log is withheld"
  assert_contains "$(cat "$out")" 'the first 2000 and last 2000 are shown' "and the cut names both ends it kept"
  return 0
}
# The policy reaches a child only if the process that starts it loads the extension (issue #687): the adapter is the one
# place this project's agent flags live, and every child goes through it, so the word is asserted there and not in a
# phase — a phase under `tools/loop/**` may name no agent flag (`run#engineNamesNoProjectFact`). The refusal is the
# *second* extension, so it must not move the first: `adapter#theChildIsStartedWithTheResultBound` reads the first `-e`.
case_adapter_theChildIsStartedWithTheShellPolicy() {
  # files: tools/pi-child-events.sh tools/pi-shell-refusal.mjs
  local d prompt recorder got line next ext
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  ext="$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs"
  [ -f "$ext" ] || fail "the adapter loads no shell policy, and $ext is not in the tree (issue #687)"
  d=$(scratch)
  prompt="$d/prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'for a in "$@"; do printf "%s\n" "$a"; done > "$RECORD"'
  } > "$recorder"
  env -u LOOP_CHILD_EVENTS RECORD="$d/argv.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" \
    bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 ||
    fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/argv.txt" 2>/dev/null || true)
  line=$(printf '%s\n' "$got" | grep -n -x -- '-e' | sed -n 2p | cut -d: -f1)
  [ -n "$line" ] || fail "the child is started with one extension only, so nothing refuses a shell tree search: $got"
  next=$(printf '%s\n' "$got" | sed -n "$((line + 1))p")
  assert_eq "$ext" "$next" "the second file the child is started with is the shell policy"
  assert_contains "$(cat "$ext")" 'tool_call' \
    "and that file is a hook on the tool call, not a flag that happens to be accepted"
  return 0
}
# The arm a child applies has one home (issue #925): `LOOP_REPEAT_READ` in `tools/loop/loop.conf` — `refuse`, the
# recorded value since #976, or `measure` — and the adapter exports it into every child it starts, the way it exports the
# result bound: read, never sourced, so the value a run applied is the value a person can find. A key this rule does not declare,
# or none at all, hands the child `measure`, because the arm that serves the read is the one that cannot break a child.
# The case copies the three files the adapter stands on into a scratch tree so it can edit that tree's own configuration:
# the recorded arm and the missing key are the same export's two halves.
case_adapter_theChildIsStartedWithTheRepeatReadArm() {
  # files: tools/pi-child-events.sh tools/loop/loop.conf tools/pi-trim-result.mjs tools/pi-shell-refusal.mjs
  local d tree recorder got recorded
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  tree="$d/tools"
  mkdir -p "$tree/loop"
  cp "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" \
    "$LOOP_PROJECT_ROOT/tools/pi-shell-refusal.mjs" "$tree/" 2>/dev/null \
    || fail "the adapter's own files are not in the tree: tools/pi-child-events.sh needs them beside it"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$LOOP_REPEAT_READ" > "$RECORD"'
  } > "$recorder"
  printf 'Reply with OK.\n' > "$d/prompt.md"
  # The recorded value itself, forced to `refuse` in the scratch configuration: a case that pinned the child to whatever
  # `loop.conf` happens to record could not tell an adapter that follows the file from one that hard-codes the default.
  recorded=$(sed -n 's/^LOOP_REPEAT_READ=["]\{0,1\}\([A-Za-z]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  case "$recorded" in measure|refuse) ;; *) fail "loop.conf records ${recorded:-nothing}, which is neither arm the rule declares" ;; esac
  sed 's/^LOOP_REPEAT_READ=[A-Za-z]*/LOOP_REPEAT_READ=refuse/' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  assert_eq "refuse" "$(cat "$d/env.txt" 2>/dev/null || true)" \
    "the child applies the arm the configuration records, not one the adapter chose"
  # …and a value the rule does not declare is `measure`: the fallback is the arm that serves the read.
  sed 's/^LOOP_REPEAT_READ=[A-Za-z]*/LOOP_REPEAT_READ=refused?/' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env-word.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero on a word the rule does not declare: $(head -3 "$d/out")"
  assert_eq "measure" "$(cat "$d/env-word.txt" 2>/dev/null || true)" \
    "a word this rule does not declare hands the child measure, never the arm that withholds"
  # …and a configuration that records none leaves the child `measure`: no run may be broken by a key nobody wrote.
  sed '/^LOOP_REPEAT_READ=[A-Za-z]*$/d' "$LOOP_CONF" > "$tree/loop/loop.conf"
  RECORD="$d/env-none.txt" bash "$tree/pi-child-events.sh" bash "$recorder" "$d/prompt.md" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero against a configuration that records no arm: $(head -3 "$d/out")"
  assert_eq "measure" "$(cat "$d/env-none.txt" 2>/dev/null || true)" \
    "a configuration that records no arm hands the child measure, the arm that cannot break it"
  return 0
}
# The value the file records is the arm that withholds (issue #976). `measure` was the recorded arm while the arm
# itself existed, and the archive's own number held anyway: 25 to 76 % of every item's file reads were a second read,
# a median of 66 %, so two thirds of the text a child is handed is text that item already had. A re-read that is
# needed is not lost — one whose content changed is the child's own edit and is answered with the changed region, and
# an unchanged one is answered with the earlier turn and line range the notice names — and the arm still gates nothing:
# it decides what a result is *answered with*, never a verdict. So the recorded value is `refuse`, and `measure`
# remains the fallback for a value nobody declares and for a project that records none.
case_adapter_theRecordedRepeatArmIsRefuse() {
  # files: tools/loop/loop.conf
  local recorded
  recorded=$(sed -n 's/^LOOP_REPEAT_READ=["]\{0,1\}\([A-Za-z]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  assert_eq "refuse" "${recorded:-}" \
    "loop.conf records ${recorded:-nothing} for LOOP_REPEAT_READ, so a second read of a path a child was handed is served by default and the 66 % the rule measured keeps being paid (issue #976)"
  return 0
}
# What a repeat is measured against is the item, so one file has to be named for it (issue #858). The adapter is where
# the item's own paths are named — the trim record already lands beside the child's event stream — so the ledger does
# too, and the child is named by the prompt the run handed it: the line a repeat is replaced by has to say which session
# read the path, and "this session" is false for every child but the first.
case_adapter_theChildIsStartedWithTheItemsLedger() {
  # files: tools/pi-child-events.sh
  local d prompt recorder got
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" ] || return 0
  d=$(scratch)
  mkdir -p "$d/items/858"
  prompt="$d/items/858/worker-gate-prompt.md"
  printf 'Reply with OK.\n' > "$prompt"
  recorder="$d/recorder.sh"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n%s\n" "$LOOP_TOOL_RESULT_LEDGER" "$LOOP_CHILD_SESSION" > "$RECORD"'
  } > "$recorder"
  LOOP_CHILD_EVENTS="$d/items/858/events.jsonl" RECORD="$d/env.txt" \
    bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$recorder" "$prompt" </dev/null >"$d/out" 2>&1 \
    || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  got=$(cat "$d/env.txt" 2>/dev/null || true)
  assert_eq "$d/items/858/tool-result-ledger.tsv" "$(printf '%s\n' "$got" | sed -n '1p')" \
    "the child is handed the ledger beside the item's event stream, so its item's earlier reads are its own"
  assert_eq "worker-gate-prompt" "$(printf '%s\n' "$got" | sed -n '2p')" \
    "and it is named by the prompt it was handed, which is the session a repeat's line names"
  return 0
}
# The arm bounds what a repeat is answered **with**, and nothing bounded how often one path may be asked (issue #989):
# `#943` asked for `.pi/issue-loop/items/943/gate.log` 2 372 times over 245 turns and was ended at the context bound with
# that one path as the cause, because the characters the rule withheld were paid for again as turns. So a path is refused
# after its repeat bound whatever arm the run records, and the notice names the count and the turn of the result the child
# may quote instead. The bound is the run's (`LOOP_REPEAT_READ_REFUSALS`, read here out of `loop.conf` and handed over by the
# adapter, never pinned), so a configuration that records `0` — the mutation — refuses nothing and this case is red.
case_adapter_aPathIsRefusedAfterItsRepeatBound() {
  # files: tools/loop/tests/loop-cases.sh tools/pi-trim-result.mjs tools/pi-child-events.sh tools/loop/loop.conf
  local d harness file other record bound exported got i
  [ -f "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" ] \
    || fail "nothing bounds the reads of one path: tools/pi-trim-result.mjs is not in the tree (issue #989)"
  d=$(scratch)
  bound=$(sed -n 's/^LOOP_REPEAT_READ_REFUSALS=["]\{0,1\}\([0-9][0-9]*\)["]\{0,1\}[[:space:]]*$/\1/p' "$LOOP_CONF" | tail -1)
  [ -n "$bound" ] && [ "$bound" -gt 0 ] \
    || fail "loop.conf records ${bound:-nothing} for LOOP_REPEAT_READ_REFUSALS, so one path may be asked for without end (issue #989)"
  # The adapter hands the value over, so the bound this case applies is the bound a run applies: read, never pinned.
  printf 'Reply with OK.\n' > "$d/prompt.md"
  {
    printf '%s\n' '#!/usr/bin/env bash'
    printf '%s\n' 'printf "%s\n" "$LOOP_REPEAT_READ_REFUSALS" > "$RECORD"'
  } > "$d/recorder.sh"
  RECORD="$d/env.txt" bash "$LOOP_PROJECT_ROOT/tools/pi-child-events.sh" bash "$d/recorder.sh" "$d/prompt.md" \
    </dev/null >"$d/out" 2>&1 || fail "the adapter exited non-zero: $(head -3 "$d/out")"
  exported=$(cat "$d/env.txt" 2>/dev/null || true)
  assert_eq "$bound" "$exported" "the child is handed the count bound the configuration records, not one the adapter chose"
  # One process, one path asked for again and again, and an edit between the reads so the #685 content rule — which converts
  # a repeat under the `measure` arm this case drives — never answers one: this case is about the count, not about the content.
  harness="$d/hook.mjs"
  {
    printf '%s\n' 'import { appendFileSync, readFileSync, writeFileSync } from "node:fs";'
    printf '%s\n' 'import { pathToFileURL } from "node:url";'
    printf '%s\n' 'const [, , file, other, extension, out, reads] = process.argv;'
    printf '%s\n' 'const ext = (await import(pathToFileURL(extension).href)).default;'
    printf '%s\n' 'const handlers = new Map();'
    printf '%s\n' 'ext({ on: (name, fn) => { handlers.set(name, fn); } });'
    printf '%s\n' 'async function read(path) {'
    printf '%s\n' '  await handlers.get("turn_start")();'
    printf '%s\n' '  const text = readFileSync(path, "utf8");'
    printf '%s\n' '  const out = await handlers.get("tool_result")({ toolName: "ctx_read", input: { path }, content: [{ type: "text", text }] });'
    printf '%s\n' '  const blocks = out && out.content ? out.content : [{ type: "text", text }];'
    printf '%s\n' '  return blocks.map((b) => b.text).join("");'
    printf '%s\n' '}'
    printf '%s\n' 'const n = Number.parseInt(reads, 10);'
    printf '%s\n' 'for (let i = 1; i <= n; i += 1) {'
    printf '%s\n' '  writeFileSync(`${out}/path-${i}.txt`, await read(file));'
    printf '%s\n' '  appendFileSync(file, `EDITED-${i}\\n`);'
    printf '%s\n' '}'
    printf '%s\n' 'writeFileSync(`${out}/other-1.txt`, await read(other));'
    printf '%s\n' 'appendFileSync(other, "OTHER-EDITED\\n");'
    printf '%s\n' 'writeFileSync(`${out}/other-2.txt`, await read(other));'
  } > "$harness"
  file="$d/asked-again.md"
  other="$d/another.md"
  printf 'FIRST-LINE\nMIDDLE-LINE\nLAST-LINE\n' > "$file"
  printf 'OTHER-FIRST\nOTHER-LAST\n' > "$other"
  record="$d/refusals.log"
  LOOP_TOOL_RESULT_MAX_CHARS=8000 LOOP_REPEAT_READ=measure LOOP_REPEAT_READ_REFUSALS="$bound" \
    LOOP_TOOL_RESULT_TRIM_RECORD="$record" \
    node "$harness" "$file" "$other" "$LOOP_PROJECT_ROOT/tools/pi-trim-result.mjs" "$d" $((bound + 2)) \
    || fail "the extension exited non-zero on the reads of one path: $(head -3 "$d/path-1.txt")"
  i=1
  while [ "$i" -le "$bound" ]; do
    assert_not_contains "$(cat "$d/path-$i.txt")" 'LOOP-REPEAT-READ' \
      "read $i of $bound of one path is served: the read refused is the one past the bound, not the one at it"
    i=$((i + 1))
  done
  got=$(cat "$d/path-$((bound + 1)).txt")
  assert_contains "$got" '[LOOP-REPEAT-READ' "the read past the bound is refused whatever arm the run records"
  assert_contains "$got" "read ${bound} of it" "and the notice says how many times the child has asked"
  assert_contains "$got" 'turn 1' "and the turn the result it may quote instead came in at"
  assert_not_contains "$got" 'MIDDLE-LINE' "while the text itself is not sent again"
  [ "$(grep -c . "$d/path-$((bound + 1)).txt")" -eq 1 ] \
    || fail "the refused read carried more than its one line: $got"
  assert_contains "$(cat "$d/path-$((bound + 2)).txt")" '[LOOP-REPEAT-READ' \
    "and it stays refused: the count keeps rising while the child keeps asking"
  # …and the bound is the path's, not the session's: another path is served its own second read.
  assert_not_contains "$(cat "$d/other-2.txt")" 'LOOP-REPEAT-READ' "a second path is not caught by the first path's count"
  assert_contains "$(cat "$d/other-2.txt")" 'OTHER-EDITED' "it is handed the file as it stands, edit and all"
  return 0
}
