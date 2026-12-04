#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
out=${1:-"$PWD/builds/revision-visual-r02"}
if [[ $# -gt 0 ]]; then shift; fi
method=${R02_RENDERER:-gl_compatibility}
profile=${R02_PROFILE:-2}
mkdir -p "$out"
out=$(cd "$out" && pwd)
"$godot_bin" --headless --path game --editor --import --quit
"$godot_bin" --path game --rendering-method "$method" --audio-driver Dummy   --resolution "${R02_RESOLUTION:-1600x900}" --script res://tests/visual_review.gd --   --output="$out" --profile="$profile" "$@"
