#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
mkdir -p builds/r02/{windows,android,server}
"$godot_bin" --headless --path game --editor --import --quit
"$godot_bin" --headless --path game --export-release Windows
"$godot_bin" --headless --path game --export-debug Android
"$godot_bin" --headless --path game --export-release 'Dedicated Linux'
