#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot_bin=${GODOT_BIN:-godot}
test_dir=$(mktemp -d)
host_pid=
cleanup() {
  if [[ -n "$host_pid" ]]; then kill "$host_pid" 2>/dev/null || true; wait "$host_pid" 2>/dev/null || true; fi
  rm -rf "$test_dir"
}
trap cleanup EXIT
export XDG_CACHE_HOME="$test_dir/cache" XDG_CONFIG_HOME="$test_dir/config" XDG_DATA_HOME="$test_dir/data"
mkdir -p "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME"
python3 asset_factory/validators/glb.py game/assets/models/*.glb game/assets/models/naval/*.glb
"$godot_bin" --headless --path game --editor --import --quit > "$test_dir/import.log" 2>&1
if grep -E 'ERROR|SCRIPT ERROR' "$test_dir/import.log"; then exit 1; fi
timeout 25 "$godot_bin" --headless --path game --script res://tests/smoke.gd
timeout 20 "$godot_bin" --headless --path game --script res://tests/art_contracts.gd
timeout 25 "$godot_bin" --headless --path game --script res://tests/shipyard.gd
export XDG_DATA_HOME="$test_dir/host"
mkdir -p "$XDG_DATA_HOME"
"$godot_bin" --headless --path game -- --dedicated --port=24631 > "$test_dir/host.log" 2>&1 &
host_pid=$!
for attempt in {1..80}; do
  if grep -q 'host UDP 24631' "$test_dir/host.log"; then break; fi
  if ! kill -0 "$host_pid" 2>/dev/null || [[ "$attempt" == 80 ]]; then cat "$test_dir/host.log"; exit 1; fi
  sleep .15
done
timeout 20 "$godot_bin" --headless --path game --script res://tests/network_probe.gd
if grep -E 'ERROR|SCRIPT ERROR' "$test_dir/host.log"; then exit 1; fi
