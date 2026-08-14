#!/usr/bin/env bash
# Push the current prototype live. The site dir is a read-only volume mount, so
# copying the file is the whole deploy — no container restart needed.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
src="$root/app-demo.html"
dst="$root/site/index.html"

[ -f "$src" ] || { echo "missing $src" >&2; exit 1; }

cp "$src" "$dst"
echo "published $(wc -c < "$dst") bytes -> $dst"

if docker ps --format '{{.Names}}' | grep -qx domblendz-demo; then
  code=$(docker exec domblendz-demo wget -qS --spider http://127.0.0.1/ 2>&1 | awk '/HTTP\//{print $2; exit}')
  echo "live check: HTTP $code"
else
  echo "container not running — start it with:"
  echo "  docker compose -f $root/deploy/docker-compose.yml up -d"
fi
