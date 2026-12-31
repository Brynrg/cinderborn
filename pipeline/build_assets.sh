#!/usr/bin/env bash
# Rebuild every generated asset for the Godot slice.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

python3 pipeline/textures/generate_textures.py
python3 pipeline/audio/synthesize.py
blender --background --python pipeline/blender/build_characters.py
blender --background --python pipeline/blender/build_environment.py
echo "Assets rebuilt into godot/assets/"
