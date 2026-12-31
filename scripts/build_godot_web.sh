#!/usr/bin/env bash
# Reproducible Godot 4 web export for the Cinderborn vertical slice.
# Single-threaded so the build needs no COOP/COEP headers.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"
PROJECT="$ROOT/godot"
OUT="$PROJECT/export"
mkdir -p "$OUT"

if [[ ! -d "$HOME/.local/share/godot/export_templates/4.8.stable" ]]; then
  echo "Godot 4.8 export templates are missing. Install Godot_v4.8-stable_export_templates.tpz into ~/.local/share/godot/export_templates/4.8.stable" >&2
  exit 1
fi

"$GODOT_BIN" --headless --path "$PROJECT" --import
"$GODOT_BIN" --headless --path "$PROJECT" --export-release "Web" "$OUT/index.html"
python3 "$ROOT/scripts/patch_web_html.py" "$OUT/index.html"
find "$OUT" -name "*.import" -delete
echo "Web export written to $OUT"
ls -lh "$OUT"
