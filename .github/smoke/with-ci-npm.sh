#!/usr/bin/env bash
# Run the smoke script under the npm that CI's Node 24 ships (11.19.1). A newer
# local npm can hide a failure that CI hits. npm is installed into a temporary
# prefix that is removed afterwards; nothing is installed globally. Run from
# the repo root after `npm ci --ignore-scripts`.
set -euo pipefail

ci_npm="11.19.1"
prefix="$(mktemp -d)"
trap 'rm -rf "$prefix"' EXIT
npm install --prefix "$prefix" --no-audit --no-fund --no-save "npm@$ci_npm" >/dev/null
export PATH="$prefix/node_modules/.bin:$PATH"
actual="$(npm --version)"
if [ "$actual" != "$ci_npm" ]; then
  echo "expected npm $ci_npm on PATH, got $actual" >&2
  exit 1
fi
"$(dirname "$0")/run.sh"
