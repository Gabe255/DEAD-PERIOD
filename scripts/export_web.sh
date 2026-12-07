#!/usr/bin/env bash
# Builds the phone/browser playtest into build/web.
# Usage: GODOT=/path/to/godot4.3 scripts/export_web.sh
# The engine and game data are packed as base64 text (see inject_wasm_shim.py)
# so they can be hosted where only common file types under 32 MB are served.
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
rm -rf build/web && mkdir -p build/web
"$GODOT" --headless --export-release "Web" build/web/index.html
python3 scripts/inject_wasm_shim.py build/web
echo "Web build ready in build/web"
