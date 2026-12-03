#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p asset_factory/vendor
revision=d9648f3257a0b9712281d466245f30d656250154
base="https://raw.githubusercontent.com/makehumancommunity/mpfb2/$revision/src/mpfb/data"
cd asset_factory/vendor
for source in 3dobjs/base.obj rigs/standard/rig.game_engine.json rigs/standard/weights.game_engine.json; do
  curl -fLsS --retry 2 "$base/$source" -o "${source##*/}.download"
  mv "${source##*/}.download" "${source##*/}"
done
sha256sum --check ../sources/mpfb.sha256
