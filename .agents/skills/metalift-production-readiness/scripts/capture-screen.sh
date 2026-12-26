#!/usr/bin/env bash
set -euo pipefail
[[ $# -eq 2 ]] || { echo "Usage: $0 SERIAL OUTPUT.png" >&2; exit 2; }
serial=$1; out=$2
[[ "$out" == *.png && ! -e "$out" ]] || { echo 'Choose a new .png output path outside tracked files' >&2; exit 2; }
command -v adb >/dev/null || { echo 'BLOCKED: adb not found' >&2; exit 2; }
[[ $(adb -s "$serial" get-state 2>/dev/null) == device ]] || exit 3
mkdir -p -- "$(dirname -- "$out")"
tmp=$(mktemp "${out}.XXXXXX")
trap 'rm -f -- "$tmp"' EXIT
adb -s "$serial" exec-out screencap -p > "$tmp"
[[ $(od -An -tx1 -N8 "$tmp" | tr -d ' \n') == 89504e470d0a1a0a ]] || { echo 'Invalid PNG from device' >&2; exit 4; }
mv -n -- "$tmp" "$out"
printf '%s\n' "$out"
