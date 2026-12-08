#!/usr/bin/env bash
# Builds the installable web version (for GitHub Pages) into build/pages.
# Same game as build/web, but plain files (no text packing) plus an app manifest and a
# service worker, so phones can "Add to Home Screen" and it loads from the device after the first time.
# Usage: GODOT=/path/to/godot4.3 scripts/export_pages.sh
set -euo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
rm -rf build/pages && mkdir -p build/pages
"$GODOT" --headless --export-release "WebInstall" build/pages/index.html
python3 - <<'PY'
p = "build/pages/index.html"
h = open(p).read()
js = open("scripts/audio_unlock.js").read() + "\n" + open("scripts/dpr_cap.js").read()
h = h.replace("<head>", "<head>\n<script>\n" + js + "\n</script>", 1)
h = h.replace("</title>", "</title>\n<meta name=\"apple-mobile-web-app-capable\" content=\"yes\">\n<meta name=\"apple-mobile-web-app-status-bar-style\" content=\"black\">\n<meta name=\"apple-mobile-web-app-title\" content=\"DEAD PERIOD\">", 1)
# Godot only installs its service worker when threads are missing; we don't use threads, so register it
# ourselves: after the first visit the game files are cached and it starts from the device (and offline).
sw = "<script>if ('serviceWorker' in navigator) { setTimeout(() => navigator.serviceWorker.register('index.service.worker.js').catch(() => {}), 3000); }</script>"
h = h.replace("</body>", sw + "\n</body>", 1)
open(p, "w").write(h)
PY
# no threads = no index.worker.js; leaving it in the cache list makes the worker's install fail
sed -i 's/"index.worker.js",//; s/const ENSURE_CROSSORIGIN_ISOLATION_HEADERS = true;/const ENSURE_CROSSORIGIN_ISOLATION_HEADERS = false;/' build/pages/index.service.worker.js
cp assets/icon/icon_180.png build/pages/index.apple-touch-icon.png
touch build/pages/.nojekyll
echo "Installable build ready in build/pages"
