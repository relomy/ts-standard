#!/usr/bin/env bash
# Smoke test: each config loads in a consumer-shaped directory, a good sample
# passes, and a deliberately bad sample fails lint. Run from the repo root
# after `npm ci --ignore-scripts`.
set -euo pipefail

echo "node $(node --version), npm $(npm --version)"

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
if out="$("$bin/oxfmt" --check -c node_modules/ts-standard/oxfmt.json bad/unformatted.ts 2>&1)"; then
  echo "unformatted sample passed the Oxfmt check" >&2
  exit 1
fi
grep -q "Format issues found" <<<"$out" || { echo "expected an Oxfmt format issue" >&2; echo "$out" >&2; exit 1; }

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
echo "React and Vite presets compose with the base"
"$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/good.tsx
if out="$("$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/bad.tsx 2>&1)"; then
  echo "bad React sample passed lint" >&2
  exit 1
fi
for rule in rules-of-hooks exhaustive-deps only-export-components; do
  grep -q "$rule" <<<"$out" || { echo "expected $rule in output" >&2; echo "$out" >&2; exit 1; }
done
echo "exhaustive-deps is a warning: it passes without --deny-warnings and fails with it"
out="$("$bin/oxlint" -c react.oxlintrc.json react/warn-only.tsx 2>&1)" || { echo "exhaustive-deps failed lint without --deny-warnings" >&2; echo "$out" >&2; exit 1; }
grep -q "exhaustive-deps" <<<"$out" || { echo "expected exhaustive-deps in output" >&2; echo "$out" >&2; exit 1; }
if out="$("$bin/oxlint" -c react.oxlintrc.json --deny-warnings react/warn-only.tsx 2>&1)"; then
  echo "exhaustive-deps sample passed lint with --deny-warnings" >&2
  exit 1
fi
grep -q "exhaustive-deps" <<<"$out" || { echo "expected exhaustive-deps in output" >&2; echo "$out" >&2; exit 1; }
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
mkdir "$scratch/prettier-only"
printf '%s\n' '{ "name": "prettier-only", "private": true, "devDependencies": { "prettier": "3.10.0" } }' >"$scratch/prettier-only/package.json"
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
cat >"$full/package.json" <<'JSON'
{
  "name": "oxlint-consumer",
  "private": true,
  "devDependencies": {
    "@types/node": "24.19.2",
    "oxlint": "1.94.0",
    "oxlint-tsgolint": "7.0.2008",
    "typescript": "7.0.2"
  }
}
JSON
cp "$consumer/.oxlintrc.json" "$consumer/tsconfig.json" "$full/"
mkdir "$full/bad"
cp "$consumer/bad/newly-enabled.ts" "$full/bad/"
(cd "$full" && npm install --ignore-scripts --no-audit --no-fund --save-dev "../$tarball")
if out="$(cd "$full" && ./node_modules/.bin/oxlint --deny-warnings bad/newly-enabled.ts 2>&1)"; then
  echo "bad sample passed lint in the installed consumer" >&2
  exit 1
fi
grep -q "no-reflect-get" <<<"$out" || { echo "expected nkzw no-reflect-get in output" >&2; echo "$out" >&2; exit 1; }
echo "smoke ok"
