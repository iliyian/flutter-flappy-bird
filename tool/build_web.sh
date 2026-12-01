#!/usr/bin/env bash
set -euo pipefail

# Cloudflare caches .js for a day. Version the loader URLs so a new build is
# picked up immediately without purging the edge cache.
VERSION="${1:-$(date +%Y%m%d-%H%M%S)}"

flutter build web --release --base-href /

python3 - "$VERSION" <<'PY'
import sys
from pathlib import Path

version = sys.argv[1]
root = Path('build/web')

index = root / 'index.html'
html = index.read_text()
html = html.replace(
    '<script src="flutter_bootstrap.js" async></script>',
    '<script>\n'
    "  if ('serviceWorker' in navigator) {\n"
    '    navigator.serviceWorker.getRegistrations().then(function (items) {\n'
    '      items.forEach(function (item) { item.unregister(); });\n'
    '    });\n'
    '  }\n'
    '  if (window.caches) {\n'
    '    caches.keys().then(function (keys) {\n'
    '      keys.forEach(function (key) { caches.delete(key); });\n'
    '    });\n'
    '  }\n'
    '</script>\n'
    f'<script src="flutter_bootstrap.js?v={version}" async></script>',
)
index.write_text(html)

bootstrap = root / 'flutter_bootstrap.js'
js = bootstrap.read_text().replace('main.dart.js', f'main.dart.js?v={version}')
bootstrap.write_text(js)
PY

echo "Built build/web with cache-bust version ${VERSION}"
