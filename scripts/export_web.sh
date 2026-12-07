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
# phone sound unlock goes in first, before the engine makes its audio context
python3 - <<'PY'
p = "build/web/index.html"
h = open(p).read()
js = open("scripts/audio_unlock.js").read() + "\n" + open("scripts/dpr_cap.js").read()
h = h.replace("<head>", "<head>\n<script>\n" + js + "\n</script>", 1)
h = h.replace("</title>", "</title>\n<link rel=\"artifact-thumbnail\" href=\"thumb.jpg\">", 1)
open(p, "w").write(h)
PY
cp web/thumb.jpg build/web/thumb.jpg
# the zombie icon: browser tab + iPhone home screen
cp assets/icon/icon_180.png build/web/index.apple-touch-icon.png
cp assets/icon/icon.png build/web/index.icon.png
echo "Web build ready in build/web"
