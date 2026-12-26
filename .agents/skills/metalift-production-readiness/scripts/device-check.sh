#!/usr/bin/env bash
set -euo pipefail
if ! command -v adb >/dev/null 2>&1; then echo 'BLOCKED: adb not found' >&2; exit 2; fi
if [[ $# -gt 1 ]]; then echo "Usage: $0 [serial]" >&2; exit 2; fi
adb devices -l
serial=${1:-}
if [[ -z "$serial" ]]; then
  mapfile -t devices < <(adb devices | awk '$2=="device" {print $1}')
  if [[ ${#devices[@]} -ne 1 ]]; then echo 'BLOCKED: select exactly one authorized test device serial' >&2; exit 3; fi
  serial=${devices[0]}
fi
[[ $(adb -s "$serial" get-state 2>/dev/null) == device ]] || { echo 'BLOCKED: device offline or unauthorized' >&2; exit 3; }
qemu=$(adb -s "$serial" shell getprop ro.kernel.qemu | tr -d '\r')
if [[ "$serial" == emulator-* || "$qemu" == 1 ]]; then echo 'BLOCKED: emulator, not a physical device' >&2; exit 4; fi
printf 'SERIAL=%s\n' "$serial"
for prop in ro.product.manufacturer ro.product.model ro.build.version.release; do printf '%s=' "$prop"; adb -s "$serial" shell getprop "$prop"; done
adb -s "$serial" shell wm size
adb -s "$serial" shell date
printf 'auto_time='; adb -s "$serial" shell settings get global auto_time
printf 'auto_time_zone='; adb -s "$serial" shell settings get global auto_time_zone
printf 'timezone='; adb -s "$serial" shell getprop persist.sys.timezone
printf '%s\n' 'Device connected; confirm it is the authorized physical test device before interacting.'
