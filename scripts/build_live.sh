#!/usr/bin/env bash
# Live portal build: Godot web export at dist/, previous Canvas game at dist/classic/.
# Single-threaded Godot export. No COOP/COEP headers required.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

GODOT_VERSION="4.8-stable"
GODOT_TAG="4.8.stable"
CACHE="${GODOT_CACHE:-$HOME/.cache/cinderborn-godot}"
mkdir -p "$CACHE"

need_godot=0
if ! command -v godot >/dev/null 2>&1; then
  need_godot=1
elif ! godot --version 2>/dev/null | grep -q "^4.8"; then
  need_godot=1
fi

if [[ "$need_godot" == "1" ]]; then
  ZIP="$CACHE/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
  if [[ ! -x "$CACHE/godot" ]]; then
    echo "Downloading Godot ${GODOT_VERSION}"
    curl -fsSL -o "$ZIP" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_linux.x86_64.zip"
    unzip -qo "$ZIP" -d "$CACHE"
    mv "$CACHE/Godot_v${GODOT_VERSION}_linux.x86_64" "$CACHE/godot"
    chmod +x "$CACHE/godot"
  fi
  export PATH="$CACHE:$PATH"
  export GODOT_BIN="$CACHE/godot"
else
  export GODOT_BIN="${GODOT_BIN:-godot}"
fi

TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_TAG}"
if [[ ! -f "$TEMPLATE_DIR/web_release.zip" && ! -f "$TEMPLATE_DIR/web_nothreads_release.zip" ]]; then
  TPZ="$CACHE/Godot_v${GODOT_VERSION}_export_templates.tpz"
  echo "Downloading Godot ${GODOT_VERSION} export templates"
  curl -fsSL -o "$TPZ" "https://github.com/godotengine/godot/releases/download/${GODOT_VERSION}/Godot_v${GODOT_VERSION}_export_templates.tpz"
  rm -rf "$CACHE/templates-unpack"
  mkdir -p "$CACHE/templates-unpack" "$TEMPLATE_DIR"
  unzip -qo "$TPZ" -d "$CACHE/templates-unpack"
  if [[ -d "$CACHE/templates-unpack/templates" ]]; then
    cp -a "$CACHE/templates-unpack/templates/." "$TEMPLATE_DIR/"
  else
    cp -a "$CACHE/templates-unpack/." "$TEMPLATE_DIR/"
  fi
fi

echo "Using $($GODOT_BIN --version)"
npm run build
bash "$ROOT/scripts/build_godot_web.sh"

STAGE="$ROOT/.live-stage"
rm -rf "$STAGE"
mkdir -p "$STAGE/classic"
# Canvas fallback. Vite base "./" keeps these URLs relative under /classic/.
cp -a "$ROOT/dist/." "$STAGE/classic/"
# Godot slice at the site root.
cp -a "$ROOT/godot/export/." "$STAGE/"
find "$STAGE" -name "*.import" -delete

python3 - "$STAGE" <<'PY'
from pathlib import Path
import sys
stage = Path(sys.argv[1])
godot = stage / "index.html"
html = godot.read_text(encoding="utf-8")
link = (
    '<a id="classic-link" href="./classic/" '
    'style="position:fixed;right:12px;bottom:10px;z-index:20;'
    'font:13px sans-serif;color:#e8d7b0;background:rgba(20,16,12,.72);'
    'padding:6px 10px;border:1px solid #8a7048;text-decoration:none">'
    "Classic version</a>\n"
)
if "classic-link" not in html:
    html = html.replace("</body>", link + "</body>")
    # Touch play already has a Classic version button on the title screen.
    # Keep the floating link off the ability buttons on phones.
    hide = (
        "<script>if (window.matchMedia('(pointer: coarse)').matches) {"
        "var n=document.getElementById('classic-link'); if(n) n.style.display='none';"
        "}</script>\n"
    )
    html = html.replace("</body>", hide + "</body>")
    godot.write_text(html, encoding="utf-8")

classic = stage / "classic" / "index.html"
if classic.exists():
    text = classic.read_text(encoding="utf-8")
    back = (
        '<a href="../" style="position:fixed;left:12px;bottom:10px;z-index:20;'
        'font:13px sans-serif;color:#e8d7b0;background:rgba(20,16,12,.72);'
        'padding:6px 10px;text-decoration:none">Godot version</a>'
    )
    if 'href="../"' not in text:
        text = text.replace("</body>", back + "</body>")
        classic.write_text(text, encoding="utf-8")
PY

rm -rf "$ROOT/dist"
mv "$STAGE" "$ROOT/dist"
# Netlify reads _headers from the published files when present. Godot needs
# application/wasm for instantiateStreaming. Compression is handled by the CDN.
cat > "$ROOT/dist/_headers" <<'EOF'
/index.wasm
  Content-Type: application/wasm
  Cache-Control: public, max-age=0, must-revalidate
/index.pck
  Content-Type: application/octet-stream
  Cache-Control: public, max-age=0, must-revalidate
/classic/*
  Cache-Control: public, max-age=0, must-revalidate
EOF

test -f "$ROOT/dist/index.html"
test -f "$ROOT/dist/index.wasm"
test -f "$ROOT/dist/index.pck"
test -f "$ROOT/dist/classic/index.html"
echo "Live dist ready:"
ls -lh "$ROOT/dist/index.html" "$ROOT/dist/index.wasm" "$ROOT/dist/index.pck" "$ROOT/dist/classic/index.html"
