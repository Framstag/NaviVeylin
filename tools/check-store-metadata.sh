#!/usr/bin/env bash
# check-store-metadata.sh — can the Play listing under app/src/main/play be uploaded as it stands?
#
# The Gradle Play Publisher (GPP) tree `app/src/main/play/` is the source of truth for the listing. Play
# rejects an over-long text field at upload time with the field's own limit and no hint of which character is
# the last one, and GPP fails late (or after an API round trip) on a graphic that does not resolve; this check
# reads the committed tree and refuses both before an upload does.
#
# What it reads, and from where:
#   app/src/main/play/default-language.txt                   the listing's default language, e.g. en-US
#   app/src/main/play/listings/<lang>/title.txt               Play's app title,            at most 30 chars
#   app/src/main/play/listings/<lang>/short-description.txt   Play's short description,    at most 80 chars
#   app/src/main/play/listings/<lang>/full-description.txt    Play's full description,     at most 4000 chars
#   app/src/main/play/listings/<lang>/graphics/<type>/*       symlinks into `store/` (`tools/store/slots.tsv`)
#   app/src/main/play/release-notes/<lang>/*.txt              Play's "What's new",         at most 500 chars
#
# The rules:
#   - the limits are Play's own field limits, not this project's taste; a trailing newline is not counted, and
#     a field that is empty, only whitespace, or carries leading/trailing whitespace or a trailing blank line
#     is refused because Play trims or rejects it silently;
#   - a listing language carries the three text fields and the five required graphic directories
#     (`icon`, `feature-graphic`, `phone-screenshots`, `tablet-screenshots`, `large-tablet-screenshots`), and
#     GPP does not inherit graphics across languages;
#   - every graphic is a symlink that resolves into `store/` — the bytes live there once, checked by
#     `tools/check-store-assets.sh`, and a copied file is a second source of truth;
#   - a release note's filename is a track name or `default` (GPP's convention), not a number.
#
# Usage: check-store-metadata.sh [--root <dir>] [--lang <tag>...] [--json] [--help]
# Exit:  0 every rule holds; 1 a refusal (the verdict line, one detail line per refusal); 2 usage, or no
#        play tree at all.
#
# The verdict is one line, whatever the counts, because a reader scans for `ok` or `refused` first:
#   STORE-METADATA: ok lang=en-US=29/77/2349,de-DE=29/80/2197 notes=0 graphics=34
#   STORE-METADATA: refused fields=2 graphics=1 notes=0
set -uo pipefail

me=check-store-metadata
script_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=$(cd "$script_dir/.." && pwd)
json=0
langs=()
while [ $# -gt 0 ]; do
  case "$1" in
    --root) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: --root needs a value\n' "$me" >&2; exit 2; }; root=$(cd "${2:-}" 2>/dev/null && pwd) || { printf '%s: --root %s is not a directory\n' "$me" "${2:-}" >&2; exit 2; }; shift 2 ;;
    --lang) [ $# -ge 2 ] && [ "${2#--}" = "$2" ] || { printf '%s: --lang needs a value\n' "$me" >&2; exit 2; }; langs+=("$2"); shift 2 ;;
    --json) json=1; shift ;;
    -h|--help) sed -n '2,33p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) printf '%s: unknown argument %s\n' "$me" "$1" >&2; exit 2 ;;
  esac
done

play="$root/app/src/main/play"
[ -d "$play" ] || { printf '%s: no play tree at %s\n' "$me" "${play#"$root"/}" >&2; exit 2; }

fields_bad=0; graphics_bad=0; notes_bad=0
detail() { [ "$json" = 1 ] || printf '  %s\n' "$*" >&2; }
refuse_field() { fields_bad=$((fields_bad+1)); detail "field-$1 $2"; }
refuse_graphic() { graphics_bad=$((graphics_bad+1)); detail "graphic-$1 $2"; }
refuse_note() { notes_bad=$((notes_bad+1)); detail "note-$1 $2"; }

default_lang=""
if [ -f "$play/default-language.txt" ]; then
  default_lang=$(cat "$play/default-language.txt")
  default_lang=${default_lang//$'\n'/}
  [ -n "$default_lang" ] || refuse_field missing "default-language.txt is empty"
else
  refuse_field missing "app/src/main/play/default-language.txt"
fi

if [ ${#langs[@]} -eq 0 ]; then
  for d in "$play/listings"/*/; do
    [ -d "$d" ] || continue
    langs+=("$(basename "$d")")
  done
fi
[ ${#langs[@]} -gt 0 ] || { printf '%s: no listing language under app/src/main/play/listings\n' "$me" >&2; exit 2; }

# The five graphic directories GPP reads, each with its minimum file count (icon and feature graphic are 1).
required_graphics="icon:1 feature-graphic:1 phone-screenshots:2 tablet-screenshots:2 large-tablet-screenshots:2"
graphic_count=0

# A field's character count is its content without the one trailing newline a text file carries; any other
# leading or trailing whitespace is a defect the upload would trim or refuse.
check_field() { # <path> <limit> <label> <outvar>
  local f="$1" limit="$2" label="$3" outvar="$4" raw content len first last
  if [ ! -f "$f" ]; then
    refuse_field missing "${f#"$root"/}"
    printf -v "$outvar" '%s' ""
    return
  fi
  raw=$(cat "$f" && printf x) || { refuse_field unreadable "${f#"$root"/}"; printf -v "$outvar" '%s' ""; return; }
  content=${raw%x}
  # Strip exactly one trailing newline; a trailing blank line stays and is refused below.
  if [ "${content%$'\n'}" != "$content" ]; then content=${content%$'\n'}; fi
  case "$content" in
    *$'\n') refuse_field blank-line "$label: trailing blank line" ;;
  esac
  first=$(printf '%s' "$content" | head -n1)
  last=$(printf '%s' "$content" | tail -n1)
  case "$first" in
    ' '*) refuse_field whitespace "$label: leading space on the first line" ;;
  esac
  case "$last" in
    *' ') refuse_field whitespace "$label: trailing space on the last line" ;;
  esac
  len=${#content}
  if [ -z "${content//[[:space:]]/}" ]; then
    refuse_field empty "$label: empty"
  elif [ "$len" -gt "$limit" ]; then
    refuse_field over-limit "$label: $len chars, Play allows $limit"
  fi
  printf -v "$outvar" '%s' "$len"
}

check_graphics() { # <dir> <lang>
  local g="$1" lang="$2" spec type min count f resolved
  for spec in $required_graphics; do
    type=${spec%%:*}; min=${spec##*:}
    count=0
    if [ ! -d "$g/$type" ]; then
      refuse_graphic missing "app/src/main/play/listings/$lang/graphics/$type"
      continue
    fi
    for f in "$g/$type"/*; do
      [ -e "$f" ] || [ -L "$f" ] || continue
      graphic_count=$((graphic_count+1)); count=$((count+1))
      if [ ! -L "$f" ]; then
        refuse_graphic not-symlink "${f#"$root"/}: a graphic is a symlink into store/"
        continue
      fi
      if [ ! -f "$f" ]; then
        refuse_graphic broken "${f#"$root"/}: symlink does not resolve"
        continue
      fi
      resolved=$(readlink -f "$f")
      case "$resolved" in
        "$root"/store/*) ;;
        *) refuse_graphic outside-store "${f#"$root"/}: resolves to ${resolved#"$root"/}, not under store/" ;;
      esac
    done
    if [ "$count" -lt "$min" ]; then
      refuse_graphic below-minimum "graphics/$type: $count file(s), needs at least $min"
    fi
  done
}

lang_report=""
for lang in "${langs[@]}"; do
  dir="$play/listings/$lang"
  if [ ! -d "$dir" ]; then
    refuse_field missing "app/src/main/play/listings/$lang is not a directory"
    continue
  fi
  t_len=""; s_len=""; f_len=""
  check_field "$dir/title.txt" 30 "title[$lang]" t_len
  check_field "$dir/short-description.txt" 80 "short-description[$lang]" s_len
  check_field "$dir/full-description.txt" 4000 "full-description[$lang]" f_len
  lang_report="${lang_report}${lang_report:+,}$lang=${t_len:-?}/${s_len:-?}/${f_len:-?}"
  check_graphics "$dir/graphics" "$lang"
done

note_count=0
notes="$play/release-notes"
if [ -d "$notes" ]; then
  for ch in "$notes"/*/*.txt; do
    [ -f "$ch" ] || continue
    note_count=$((note_count+1))
    base=$(basename "$ch"); track=${base%.txt}
    case "$track" in
      ''|*[!a-zA-Z0-9_-]*) refuse_note name "${ch#"$root"/}: filename is not a track name" ;;
    esac
    if [ -z "$(tr -d '[:space:]' <"$ch")" ]; then
      refuse_note empty "${ch#"$root"/}: empty"
      continue
    fi
    content=$(cat "$ch" && printf x); content=${content%x}
    if [ "${content%$'\n'}" != "$content" ]; then content=${content%$'\n'}; fi
    len=${#content}
    if [ "$len" -gt 500 ]; then
      refuse_note over-limit "${ch#"$root"/}: $len chars, Play allows 500"
    fi
  done
fi

if [ "$fields_bad" -eq 0 ] && [ "$graphics_bad" -eq 0 ] && [ "$notes_bad" -eq 0 ]; then
  if [ "$json" = 1 ]; then
    printf '{"verdict":"ok","langs":["%s"],"lang_report":"%s","graphics":%s,"notes":%s}\n' \
      "$(printf '%s' "${langs[*]}")" "$lang_report" "$graphic_count" "$note_count"
  else
    printf 'STORE-METADATA: ok lang=%s notes=%s graphics=%s\n' "$lang_report" "$note_count" "$graphic_count"
  fi
  exit 0
fi

if [ "$json" = 1 ]; then
  printf '{"verdict":"refused","fields_bad":%s,"graphics_bad":%s,"notes_bad":%s}\n' \
    "$fields_bad" "$graphics_bad" "$notes_bad"
else
  printf 'STORE-METADATA: refused fields=%s graphics=%s notes=%s\n' "$fields_bad" "$graphics_bad" "$notes_bad"
fi
exit 1
