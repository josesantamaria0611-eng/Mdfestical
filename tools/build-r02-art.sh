#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
blender_bin=${BLENDER_BIN:-blender}
model_dir=game/assets/models
"$blender_bin" --python-use-system-env --background --threads 2 --python-exit-code 1   --python asset_factory/blender_scripts/humanoid.py --   --output "$model_dir/mariner_r02.glb"
"$blender_bin" --python-use-system-env --background --threads 2 --python-exit-code 1   --python asset_factory/blender_scripts/naval_r02.py -- --output "$model_dir/naval"
"$blender_bin" --python-use-system-env --background --threads 2 --python-exit-code 1   --python asset_factory/blender_scripts/ecosystem_r02.py -- --output "$model_dir"
"$blender_bin" --python-use-system-env --background --threads 2 --python-exit-code 1   --python asset_factory/blender_scripts/cove_r02.py -- --output "$model_dir"
python3 asset_factory/validators/glb.py "$model_dir"/*.glb "$model_dir"/naval/*.glb
