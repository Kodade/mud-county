#!/bin/bash
# From a clean release commit, run scripts/build-desktop.sh /path/to/new-stage
# Requires official Godot 4.8, matching desktop templates and curl.
set -euo pipefail
unset CDPATH

fail() { echo "$*" >&2; exit 1; }
[[ $# == 1 && -n $1 ]] || fail "Usage: $0 NEW_OUTPUT_DIRECTORY"
output=$1
[[ $output == /* ]] || output="$PWD/$output"
cd -P "$(dirname "$0")/.."
root=$PWD
parent=$(cd -P "$(dirname "$output")" && pwd)
output="$parent/$(basename "$output")"
[[ $output != "$root" && $output != "$root/"* ]] || fail "Stage outside the repository."
status=$(git status --porcelain --untracked-files=all)
[[ -z $status ]] || fail "Start with a clean checkout."
commit=$(git rev-parse HEAD)
[[ $(godot --version) == 4.8.stable.official.6b1d9928d ]] || fail "Use standard Godot 4.8 stable."
mkdir "$output" || fail "Choose a new output directory."
mkdir "$output/macOS" "$output/Windows" "$output/Linux"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
engine=6b1d9928daae3867beddb1110a99468b4b09cf34
notice() {
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/godotengine/godot/$engine/$1" \
    -o "$scratch/$1"
  (cd "$scratch" && printf '%s  %s\n' "$2" "$1" | shasum -a 256 -c -)
}
notice LICENSE.txt b0435e3b3e4e55238f05f4b306f30524a1b2e20147810d436eaa554fa6855c80
notice COPYRIGHT.txt 6acd88cfabbcdca0e435cb90b2f90145e06bdd84231b63a420a9ee3585f1a07a

# Godot can log errors even when the process exits successfully.
run_godot() {
  godot --headless "$@" 2>&1 | tee "$scratch/output"
  if grep -q 'ERROR:' "$scratch/output"; then fail "Godot reported errors."; fi
}
app="$output/macOS/Mud County.app"
windows="$output/Windows/Mud County.exe"
linux="$output/Linux/Mud County.x86_64"
run_godot --path . --import
run_godot --path . --export-release macOS "$app"
run_godot --path . --export-release "Windows Desktop" "$windows"
run_godot --path . --export-release Linux "$linux"

resources="$app/Contents/Resources"
for file in "$app/Contents/MacOS/Mud County" "$resources/Mud County.pck" \
  "$windows" "$output/Windows/Mud County.pck" "$linux" "$output/Linux/Mud County.pck"; do
  [[ -f $file && -s $file ]] || fail "Missing or empty export file: $file"
  if [[ $file == *.pck ]]; then
    echo "Smoke testing $file"
    (cd "$scratch" && HOME="$scratch" run_godot --main-pack "$file" --quit-after 5)
  fi
done
chmod +x "$linux"
mkdir "$resources/LICENSES"
cat > "$scratch/README.txt" <<EOF
Mud County

Open Mud County.app on macOS, Mud County.exe on Windows or Mud County.x86_64
on Linux. Keep the game and its data files together.

Drive with W/S, steer with A/D and brake with Space. Tap F twice for low
range. At the flags, face the pickup, hook with E and reel with Q while
braking. Reverse onto the marked sand to deliver it.

M opens the map. Stop and detach before saving with K. Load with J on the
map. R resets the job. Press V at Start for Weekend events. Esc pauses
or resumes play.

Source and full controls
https://github.com/Kodade/mud-county/tree/$commit

Godot 4.8 notices are in LICENSE.txt and COPYRIGHT.txt.
EOF
for dest in "$resources/LICENSES" "$output/Windows" "$output/Linux"; do
  cp LICENSE CREDITS.md "$scratch/"*.txt "$dest/"
done
echo "Staged $commit in $output"
