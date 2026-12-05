#!/usr/bin/env bash
# Smoke test: each config loads in a consumer-shaped directory, a good sample
# passes, and a deliberately bad sample fails lint. Run from the repo root
# after `npm ci --ignore-scripts`.
set -euo pipefail

echo "unit tests pass"
node --test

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
"$bin/tsc" --showConfig -p tsconfig.json | grep -q '"noUncheckedIndexedAccess": true'

echo "oxlint base loads and the good sample passes"
"$bin/oxlint" --deny-warnings good.ts

echo "prettier config loads and the good sample is formatted"
"$bin/prettier" --check good.ts
"$bin/prettier" --find-config-path good.ts | grep -q package.json

echo "the bad sample must fail lint"
if out="$("$bin/oxlint" --deny-warnings bad/bad.ts 2>&1)"; then
  echo "bad sample passed lint" >&2
  exit 1
fi
for rule in no-unsafe-member-access no-unsafe-assignment no-reflect-apply; do
  grep -q "$rule" <<<"$out" || { echo "expected $rule in output" >&2; echo "$out" >&2; exit 1; }
done
echo "a disable directive without a reason must fail lint"
if out="$("$bin/oxlint" --deny-warnings bad/reasonless.ts 2>&1)"; then
  echo "reasonless directive passed lint" >&2
  exit 1
fi
grep -q "require-disable-reason" <<<"$out" || { echo "expected require-disable-reason in output" >&2; echo "$out" >&2; exit 1; }
echo "the newly enabled anti-slop rules must fail lint"
if out="$("$bin/oxlint" --deny-warnings bad/newly-enabled.ts 2>&1)"; then
  echo "newly enabled sample passed lint" >&2
  exit 1
fi
for rule in no-chained-type-assertions no-object-parameters no-reflect-get; do
  grep -q "$rule" <<<"$out" || { echo "expected $rule in output" >&2; echo "$out" >&2; exit 1; }
done
echo "a file over the LLM-token budget must fail lint"
if out="$("$bin/oxlint" --deny-warnings bad/over-budget.ts 2>&1)"; then
  echo "over-budget sample passed lint" >&2
  exit 1
fi
grep -q "max-llm-tokens" <<<"$out" || { echo "expected max-llm-tokens in output" >&2; echo "$out" >&2; exit 1; }
echo "a consumer budget override must take effect"
if out="$("$bin/oxlint" --deny-warnings -c low-budget.json good.ts 2>&1)"; then
  echo "sample passed lint with a zero budget" >&2
  exit 1
fi
grep -q "budget of 0" <<<"$out" || { echo "expected zero-budget diagnostic" >&2; echo "$out" >&2; exit 1; }
echo "a Prettier-only consumer installs the packed package without the other tools"
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
tarball="$(cd "$root" && npm pack --ignore-scripts --silent --pack-destination "$scratch")"
printf '%s\n' '{ "name": "prettier-only", "private": true, "devDependencies": { "prettier": "3.10.0" } }' >"$scratch/package.json"
(cd "$scratch" && npm install --ignore-scripts --no-audit --no-fund --save-dev "./$tarball")
for tool in typescript oxlint oxlint-tsgolint @nkzw/oxlint-config; do
  if [ -e "$scratch/node_modules/$tool" ]; then
    echo "$tool was installed into a Prettier-only consumer" >&2
    exit 1
  fi
done
echo "smoke ok"
