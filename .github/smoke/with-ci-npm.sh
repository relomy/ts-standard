#!/usr/bin/env bash
# Run the smoke script under the pinned CI npm. In CI, first verify that Node
# 24 still bundles that npm version so a Node update cannot silently go stale.
# npm is installed into a temporary prefix that is removed afterwards; nothing
# is installed globally. Run from the repo root after `npm ci --ignore-scripts`.
set -euo pipefail

script_dir="$(cd "$(dirname "$0")" && pwd)"
ci_npm="$(<"$script_dir/ci-npm-version")"
if [ "${GITHUB_ACTIONS:-}" = "true" ]; then
  bundled_npm="$(npm --version)"
  if [ "$bundled_npm" != "$ci_npm" ]; then
    echo "CI Node bundled npm is $bundled_npm; expected $ci_npm from $script_dir/ci-npm-version" >&2
    exit 1
  fi
fi
prefix="$(mktemp -d "${TMPDIR:-/tmp}/ts-standard-ci-npm.XXXXXX")"
trap 'rm -rf "$prefix"' EXIT
npm install --prefix "$prefix" --no-audit --no-fund --no-save "npm@$ci_npm" >/dev/null
export PATH="$prefix/node_modules/.bin:$PATH"
actual="$(npm --version)"
if [ "$actual" != "$ci_npm" ]; then
  echo "expected npm $ci_npm on PATH, got $actual" >&2
  exit 1
fi
"$script_dir/run.sh"
