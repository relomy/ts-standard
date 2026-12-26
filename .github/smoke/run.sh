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
    if ! grep -qF -- "$rule" <<<"$out"; then
      echo "$label: expected $rule in output" >&2
      echo "$out" >&2
      return 1
    fi
  done <<<"$rules"
}

# write_consumer <name> <package.json path> <tool…> writes a scratch consumer
# package.json that pins each tool at the version in this repo's package.json
# (peerDependencies, else devDependencies). A tool with no version is an error,
# so a tool is never installed unpinned.
write_consumer() {
  node -e '
    const fs = require("node:fs");
    const os = require("node:os");
    const [repoPackage, name, out, ...tools] = process.argv.slice(1);
    const p = JSON.parse(fs.readFileSync(repoPackage, "utf8"));
    const devDependencies = {};
    for (const tool of tools) {
      const version = p.peerDependencies?.[tool] ?? p.devDependencies?.[tool];
      if (version === undefined) {
        throw new Error(`no version for ${tool} in peerDependencies or devDependencies of ${repoPackage}`);
      }
      devDependencies[tool] = version;
    }
    fs.writeFileSync(out, JSON.stringify({ name, private: true, devDependencies }, null, 2) + os.EOL);
  ' "$root/package.json" "$@"
}

root="$(pwd)"
consumer="$root/.github/smoke/consumer"
mkdir -p "$consumer/node_modules"
ln -sfn "$root" "$consumer/node_modules/ts-standard"
ln -sfn "$root/node_modules/@nkzw" "$consumer/node_modules/@nkzw"
ln -sfn "$root/node_modules/@types" "$consumer/node_modules/@types"
ln -sfn "$root/node_modules/oxfmt" "$consumer/node_modules/oxfmt"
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

echo "the root oxfmt.config.ts loads and the good sample is formatted"
oxfmt_out="$("$bin/oxfmt" --check good.ts 2>&1)"
if grep -q MODULE_TYPELESS_PACKAGE_JSON <<<"$oxfmt_out"; then
  echo "oxfmt.config.ts needs \"type\": \"module\" in the consumer package.json" >&2
  echo "$oxfmt_out" >&2
  exit 1
fi

# The bad sample is a 90-column line: formatted under Oxfmt's default
# printWidth (100) but not under the shared 80. If the root config were not
# picked up, the check below would pass and this step would fail.
echo "the Oxfmt bad sample passes under defaults and fails under the shared config"
"$bin/oxfmt" --check -c oxfmt-defaults.json bad/unformatted.ts
expect_fail "unformatted sample" -- "$bin/oxfmt" --check bad/unformatted.ts

echo "the bad sample must fail lint"
expect_fail "bad sample" no-unsafe-member-access no-unsafe-assignment no-reflect-apply -- "$bin/oxlint" --deny-warnings bad/bad.ts
echo "a needless type assertion must fail lint and a needed one must pass"
expect_fail "needless assertion" no-unnecessary-type-assertion -- "$bin/oxlint" --deny-warnings bad/needless-assertion.ts
expect_fail "needless non-null assertion" no-unnecessary-type-assertion -- "$bin/oxlint" --deny-warnings bad/needless-non-null.ts
"$bin/oxlint" --deny-warnings needed-assertion.ts
echo "the assertion rule is scoped to **/*.ts: a needless assertion in a .tsx file must pass"
"$bin/oxlint" --deny-warnings needless-assertion-outside-ts.tsx
echo "each promise rule must fail lint in .ts and .tsx files"
for sample in bad/promises.ts bad/promises-react.tsx; do
  for rule in no-floating-promises no-misused-promises await-thenable; do
    expect_fail "$sample" "typescript($rule)" -- "$bin/oxlint" --deny-warnings "$sample"
  done
done
echo "unawaited node:test calls must pass"
"$bin/oxlint" --deny-warnings node-test-calls.ts node-test-calls-react.tsx
echo "the same names from outside node:test must still be floating promises"
out="$("$bin/oxlint" --deny-warnings bad/same-names.ts 2>&1)" && { echo "bad/same-names.ts unexpectedly passed" >&2; exit 1; }
found="$(grep -cF "typescript(no-floating-promises)" <<<"$out")"
[ "$found" -eq 7 ] || { echo "expected 7 floating promises, found $found" >&2; echo "$out" >&2; exit 1; }
echo "a consumer changes these rules from its own overrides entry; a top-level setting is ignored"
expect_fail "top-level off" "typescript(no-floating-promises)" -- "$bin/oxlint" --deny-warnings -c promises-off-top-level.json bad/same-names.ts
"$bin/oxlint" --deny-warnings -c promises-off-override.json bad/same-names.ts
echo "each no-unsafe rule must fail lint in a .tsx file"
for rule in argument assignment call member-access return; do
  expect_fail "unsafe .tsx sample" "typescript(no-unsafe-$rule)" -- "$bin/oxlint" --deny-warnings bad/unsafe.tsx
done
echo "a disable directive without a reason must fail lint"
expect_fail "reasonless directive" require-disable-reason -- "$bin/oxlint" --deny-warnings bad/reasonless.ts
echo "the newly enabled anti-slop rules must fail lint"
expect_fail "newly enabled sample" no-chained-type-assertions no-object-parameters no-reflect-get -- "$bin/oxlint" --deny-warnings bad/newly-enabled.ts
echo "a production function over each size limit must fail lint, and the same functions in test files must pass"
echo "a function of exactly 200 lines passes and one of 201 lines fails, so the limit is pinned"
"$bin/oxlint" --deny-warnings at-limit/long-function.ts
expect_fail "long function" max-lines-per-function -- "$bin/oxlint" --deny-warnings bad/long-function.ts
expect_fail "complex function" complexity -- "$bin/oxlint" --deny-warnings bad/complex-function.ts
"$bin/oxlint" --deny-warnings size-ok/long-function.test.ts size-ok/complex-function.test.ts size-ok/tests/long-function.ts size-ok/tests/complex-function.ts
echo "every test-code glob must switch both size rules off"
exempt="$consumer/size-exempt"
trap 'rm -rf "$exempt"' EXIT
rm -rf "$exempt"
mkdir -p "$exempt"
for sample in long-function complex-function; do
  for name in spec fixture fixtures fake fakes harness; do
    cp "bad/$sample.ts" "$exempt/$sample.$name.ts"
  done
  for dir in test tests __tests__ testing test-support e2e fixtures; do
    mkdir -p "$exempt/$dir/nested"
    cp "bad/$sample.ts" "$exempt/$dir/nested/$sample.ts"
  done
done
"$bin/oxlint" --deny-warnings size-exempt
rm -rf "$exempt"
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
trap 'rm -rf "$scratch" "$exempt"' EXIT
tarball="$(cd "$root" && npm pack --ignore-scripts --silent --pack-destination "$scratch")"
mkdir "$scratch/prettier-only"
write_consumer prettier-only "$scratch/prettier-only/package.json" prettier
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
write_consumer oxlint-consumer "$full/package.json" @types/node oxlint oxlint-tsgolint typescript
cp "$consumer/.oxlintrc.json" "$consumer/tsconfig.json" "$full/"
mkdir "$full/bad"
cp "$consumer/bad/newly-enabled.ts" "$consumer/bad/promises.ts" "$consumer/bad/promises-react.tsx" "$consumer/bad/unsafe.tsx" "$full/bad/"
cp "$consumer/node-test-calls.ts" "$consumer/node-test-calls-react.tsx" "$full/"
(cd "$full" && npm install --ignore-scripts --no-audit --no-fund --save-dev "../$tarball")
expect_fail "installed consumer nkzw rule" no-reflect-get -- bash -c 'cd "$1" && ./node_modules/.bin/oxlint --deny-warnings bad/newly-enabled.ts' _ "$full"
echo "the installed base reports the promise and no-unsafe rules and allows node:test calls"
for sample in bad/promises.ts bad/promises-react.tsx; do
  expect_fail "installed $sample" "typescript(no-floating-promises)" "typescript(no-misused-promises)" "typescript(await-thenable)" -- bash -c 'cd "$1" && ./node_modules/.bin/oxlint --deny-warnings "$2"' _ "$full" "$sample"
done
expect_fail "installed unsafe .tsx sample" "typescript(no-unsafe-argument)" "typescript(no-unsafe-assignment)" "typescript(no-unsafe-call)" "typescript(no-unsafe-member-access)" "typescript(no-unsafe-return)" -- bash -c 'cd "$1" && ./node_modules/.bin/oxlint --deny-warnings bad/unsafe.tsx' _ "$full"
(cd "$full" && ./node_modules/.bin/oxlint --deny-warnings node-test-calls.ts node-test-calls-react.tsx)
echo "smoke ok"
