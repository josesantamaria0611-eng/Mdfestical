#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
output=${1:-"$PWD/builds/revision-astillero"}
mkdir -p "$output"
output=$(cd "$output" && pwd)
"$godot_bin" --headless --path game --editor --import --quit
"$godot_bin" --path game --rendering-method "${R02_RENDERER:-gl_compatibility}" --audio-driver Dummy   --resolution "${R02_RESOLUTION:-1600x900}" --script res://tests/shipyard_review.gd --   --output="$output"
