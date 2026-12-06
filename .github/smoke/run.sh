#!/usr/bin/env bash
# Smoke test: each config loads in a consumer-shaped directory, a good sample
# passes, and a deliberately bad sample fails lint. Run from the repo root
# after `npm ci --ignore-scripts`.
set -euo pipefail

echo "node $(node --version), npm $(npm --version)"

echo "unit tests pass"
node --test

expect_fail() {
  local label="$1"
  shift
  local rules=""
  while [ "$1" != "--" ]; do
    rules+="$1"$'\n'
    shift
  done
  shift

  local out
  if out="$("$@" 2>&1)"; then
    echo "$label unexpectedly passed" >&2
    echo "$out" >&2
    return 1
  fi
  while IFS= read -r rule; do
    [ -n "$rule" ] || continue
    if ! grep -q -- "$rule" <<<"$out"; then
      echo "$label: expected $rule in output" >&2
      echo "$out" >&2
      return 1
    fi
  done <<<"$rules"
}

root="$(pwd)"
consumer="$root/.github/smoke/consumer"
mkdir -p "$consumer/node_modules"
ln -sfn "$root" "$consumer/node_modules/ts-standard"
ln -sfn "$root/node_modules/@nkzw" "$consumer/node_modules/@nkzw"
ln -sfn "$root/node_modules/@types" "$consumer/node_modules/@types"
ln -sfn "$root/node_modules/oxlint" "$consumer/node_modules/oxlint"
ln -sfn "$root/node_modules/prettier" "$consumer/node_modules/prettier"
ln -sfn "$root/node_modules/typescript" "$consumer/node_modules/typescript"
cd "$consumer"
bin="$root/node_modules/.bin"

echo "tsconfig loads and the good sample typechecks"
"$bin/tsc" --noEmit -p tsconfig.json
# Capture before grepping: under pipefail, `| grep -q` can exit 141 (SIGPIPE)
# when grep quits before the writer finishes.
showconfig="$("$bin/tsc" --showConfig -p tsconfig.json)"
grep -q '"noUncheckedIndexedAccess": true' <<<"$showconfig"

echo "oxlint base loads and the good sample passes"
"$bin/oxlint" --deny-warnings good.ts

echo "prettier config loads and the good sample is formatted"
"$bin/prettier" --check good.ts
prettier_config="$("$bin/prettier" --find-config-path good.ts)"
grep -q package.json <<<"$prettier_config"

echo "Oxfmt config loads and the good sample is formatted"
"$bin/oxfmt" --check -c node_modules/ts-standard/oxfmt.json good.ts

# The bad sample is a 90-column line: formatted under Oxfmt's default
# printWidth (100) but not under the shared 80. If the shared config loaded but
# were ignored, the check below would pass and this step would fail.
echo "the Oxfmt bad sample passes under defaults and fails under the shared config"
"$bin/oxfmt" --check -c oxfmt-defaults.json bad/unformatted.ts
expect_fail "unformatted sample" -- "$bin/oxfmt" --check -c node_modules/ts-standard/oxfmt.json bad/unformatted.ts

echo "the bad sample must fail lint"
expect_fail "bad sample" no-unsafe-member-access no-unsafe-assignment no-reflect-apply -- "$bin/oxlint" --deny-warnings bad/bad.ts
echo "a disable directive without a reason must fail lint"
expect_fail "reasonless directive" require-disable-reason -- "$bin/oxlint" --deny-warnings bad/reasonless.ts
echo "the newly enabled anti-slop rules must fail lint"
expect_fail "newly enabled sample" no-chained-type-assertions no-object-parameters no-reflect-get -- "$bin/oxlint" --deny-warnings bad/newly-enabled.ts
echo "the React-only preset loads without Vite rules"
"$bin/oxlint" -c react-only.oxlintrc.json --deny-warnings react/good.tsx
"$bin/oxlint" -c react-only.oxlintrc.json --deny-warnings react/only-export-bad.tsx
echo "React and Vite presets compose with the base"
"$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/good.tsx
expect_fail "bad React sample" rules-of-hooks exhaustive-deps only-export-components -- "$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/bad.tsx
expect_fail "only-export-components sample with Vite" only-export-components -- "$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/only-export-bad.tsx
echo "exhaustive-deps is a warning: it passes without --deny-warnings and fails with it"
out="$("$bin/oxlint" -c react.oxlintrc.json react/warn-only.tsx 2>&1)" || { echo "exhaustive-deps failed lint without --deny-warnings" >&2; echo "$out" >&2; exit 1; }
grep -q "exhaustive-deps" <<<"$out" || { echo "expected exhaustive-deps in output" >&2; echo "$out" >&2; exit 1; }
expect_fail "exhaustive-deps with --deny-warnings" exhaustive-deps -- "$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/warn-only.tsx
echo "a file over the LLM-token budget must fail lint"
expect_fail "over-budget sample" max-llm-tokens -- "$bin/oxlint" --deny-warnings bad/over-budget.ts
echo "a consumer budget override must take effect"
expect_fail "zero-budget override" "budget of 0" -- "$bin/oxlint" --deny-warnings -c low-budget.json good.ts
echo "a Prettier-only consumer installs the packed package without the other tools"
scratch="$(mktemp -d "${TMPDIR:-/tmp}/ts-standard-smoke.XXXXXX")"
trap 'rm -rf "$scratch"' EXIT
tarball="$(cd "$root" && npm pack --ignore-scripts --silent --pack-destination "$scratch")"
mkdir "$scratch/prettier-only"
node -e 'const fs = require("node:fs"); const p = JSON.parse(fs.readFileSync(process.argv[1], "utf8")); fs.writeFileSync(process.argv[2], JSON.stringify({ name: "prettier-only", private: true, devDependencies: { prettier: p.peerDependencies.prettier } }, null, 2) + "\n")' "$root/package.json" "$scratch/prettier-only/package.json"
(cd "$scratch/prettier-only" && npm install --ignore-scripts --no-audit --no-fund --save-dev "../$tarball")
for tool in typescript oxlint oxlint-tsgolint oxfmt; do
  if [ -e "$scratch/prettier-only/node_modules/$tool" ]; then
    echo "$tool was installed into a Prettier-only consumer" >&2
    exit 1
  fi
done
echo "an oxlint consumer that doesn't list @nkzw/oxlint-config gets its rules from a real install"
full="$scratch/oxlint-consumer"
mkdir "$full"
node -e 'const fs = require("node:fs"); const p = JSON.parse(fs.readFileSync(process.argv[1], "utf8")); const names = ["@types/node", "oxlint", "oxlint-tsgolint", "typescript"]; const versions = Object.fromEntries(names.map((name) => [name, p.peerDependencies[name] ?? p.devDependencies[name]])); fs.writeFileSync(process.argv[2], JSON.stringify({ name: "oxlint-consumer", private: true, devDependencies: versions }, null, 2) + "\n")' "$root/package.json" "$full/package.json"
cp "$consumer/.oxlintrc.json" "$consumer/tsconfig.json" "$full/"
mkdir "$full/bad"
cp "$consumer/bad/newly-enabled.ts" "$full/bad/"
(cd "$full" && npm install --ignore-scripts --no-audit --no-fund --save-dev "../$tarball")
expect_fail "installed consumer nkzw rule" no-reflect-get -- bash -c 'cd "$1" && ./node_modules/.bin/oxlint --deny-warnings bad/newly-enabled.ts' _ "$full"
echo "smoke ok"
