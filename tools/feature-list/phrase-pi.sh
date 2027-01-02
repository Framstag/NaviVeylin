#!/usr/bin/env bash
# phrase-pi.sh — the seam's harness: one area's prose, by one one-shot `pi` run.
#
# The tool (`tools/gen-feature-list.sh`) writes a bundle per area that needs prose and pipes that bundle to the
# command `--phrase-cmd` names; the command's stdout is the area's section body, and its exit status is the run's.
# The bundle names the prompt file that describes the section, so this wrapper reads the bundle, hands that prompt
# file to `pi -p` and writes nothing but the prose to stdout.
#
# The model is named by `FEATURE_LIST_MODEL` (a provider and a model id, `pi -p --model <id>`); without it `pi`
# uses the model its own configuration names, which a fresh checkout has none of. The provider's key is read by
# `pi` from its own environment variable (`OPENROUTER_API_KEY` and its siblings), never from this file.
#
# Usage: phrase-pi.sh < bundle.json
# Exit 0 with the section body on stdout, 2 when the bundle names no prompt file this tree carries.
set -uo pipefail

bundle=$(cat)

prompt_file=$(printf '%s' "$bundle" | jq -r '.promptFile // empty' 2>/dev/null)
if [ -z "$prompt_file" ]; then
  printf 'phrase-pi: the bundle names no prompt file\n' >&2
  exit 2
fi
if [ ! -f "$prompt_file" ]; then
  printf 'phrase-pi: no prompt file at %s\n' "$prompt_file" >&2
  exit 2
fi

model=()
if [ -n "${FEATURE_LIST_MODEL:-}" ]; then
  model=(--model "$FEATURE_LIST_MODEL")
fi

exec pi -p "${model[@]}" "Read @${prompt_file} and follow it exactly. Write only the section body it describes to stdout: no heading, no explanation, no closing remark."
