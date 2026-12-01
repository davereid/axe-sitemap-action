#!/usr/bin/env bash
# Runs the action's script against tests/fixture in a Debian container with
# Chromium, the way CI runs it on GitHub's Ubuntu runner. Needs Docker:
#   bash tests/container.sh
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)

docker run --rm -v "$repo":/action:ro -e CHROMEDRIVER_SKIP_DOWNLOAD=true node:24-trixie bash -euo pipefail -c '
  apt-get update -qq > /dev/null
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xq chromium chromium-driver python3 > /dev/null
  # The same install as action.yml.
  mkdir -p /tmp/axe-cli
  cp /action/package.json /action/package-lock.json /tmp/axe-cli/
  npm ci --prefix /tmp/axe-cli --no-audit --no-fund
  python3 -m http.server 8000 --directory /action/tests/fixture > /dev/null 2>&1 &
  curl -fsS --retry 5 --retry-connrefused http://localhost:8000/ > /dev/null

  # check <expected exit code> <VAR=value>...
  check() {
    expected=$1
    shift
    echo "=== $* (expect exit $expected)"
    status=0
    # Debian Chromium needs its path, and no sandbox as root.
    env URL= SITEMAP_URL= MINIMUM_PRIORITY= TAGS=wcag2a,wcag2aa,wcag21a,wcag21aa \
      AXE_ARGUMENTS="--chrome-path /usr/bin/chromium --chrome-options no-sandbox" \
      AXE_BIN=/tmp/axe-cli/node_modules/.bin/axe "$@" bash /action/run-axe.sh || status=$?
    if [ "$status" != "$expected" ]; then
      echo "FAILED: exit $status"
      exit 1
    fi
  }

  check 0 URL=http://localhost:8000/
  check 0 SITEMAP_URL=http://localhost:8000/sitemap-index.xml MINIMUM_PRIORITY=0.8
  check 1 SITEMAP_URL=http://localhost:8000/sitemap.xml
  check 1 SITEMAP_URL=http://localhost:8000/sitemap.xml "MINIMUM_PRIORITY=1]|//x"
  check 1 SITEMAP_URL=http://localhost:8000/sitemap.xml MINIMUM_PRIORITY=1.5
  check 22 SITEMAP_URL=http://localhost:8000/missing.xml
  check 1
  echo "All checks passed."
'
