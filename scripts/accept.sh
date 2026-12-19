#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/.."

scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
export HOME="$scratch" XDG_DATA_HOME="$scratch/data" XDG_CONFIG_HOME="$scratch/config" XDG_CACHE_HOME="$scratch/cache"
check_godot() {
  godot --headless --path . "$@" > "$scratch/output" 2>&1 || { cat "$scratch/output"; exit 1; }
  cat "$scratch/output"
  if grep -Eq 'SCRIPT ERROR:|ERROR:' "$scratch/output"; then exit 1; fi
}
check_godot --import
check_godot --fixed-fps 60 --script res://tests/handling.gd
check_godot --fixed-fps 60 --script res://tests/rollover.gd
check_godot --fixed-fps 60 --script res://tests/smoke.gd
check_godot --fixed-fps 60 --script res://tests/recovery.gd
check_godot --fixed-fps 60 --script res://tests/mission.gd
for test in equipment routes job_save weekend event_records; do
  check_godot --fixed-fps 60 --script "res://tests/$test.gd"
done
for phase in save resume; do
  check_godot --fixed-fps 60 --script res://tests/county.gd -- "$phase" "$scratch"
done
for phase in save check; do
  check_godot --fixed-fps 60 --script res://tests/events.gd -- "$phase" "$scratch"
done
check_godot --fixed-fps 60 --script res://tests/granite.gd -- "$scratch"
check_godot --quit-after 3
echo "accept: ok"
