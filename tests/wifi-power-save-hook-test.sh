#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
HOOK="$ROOT/overlay/wifi-power-save/60-wifi-power-save"
[ -x "$HOOK" ]
tmp="$(mktemp -d)"
trap 'rm -rf -- "$tmp"' EXIT

driver="$tmp/sys/bus/pci/drivers/ath12k_wifi7_pci"
chip="$driver/0000:01:00.0"
run_hook() { ARMADA_SYSFS_ROOT="$tmp/sys" bash "$HOOK" "$@" 2>"$tmp/hook.log"; }

# No Wi-Fi driver, then a driver without a chip: the sleep goes on, nothing is said.
run_hook pre suspend
mkdir -p "$driver"
run_hook pre suspend
[ ! -s "$tmp/hook.log" ]

mkdir "$chip"
printf '0\n' >"$chip/power_save_allowed"
run_hook pre suspend
[ "$(cat "$chip/power_save_allowed")" = 1 ]
run_hook post suspend
[ "$(cat "$chip/power_save_allowed")" = 0 ]

# A chip that takes no write does not hold up the sleep.
rm "$chip/power_save_allowed"
mkdir "$chip/power_save_allowed"
run_hook pre suspend
grep -q 'not written' "$tmp/hook.log"

printf 'wifi power save hook test passed\n'
