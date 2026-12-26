# ts-standard

Shared TypeScript configuration: a strict tsconfig base, an oxlint base, a
prettier config, an opt-in Oxfmt config and opt-in React and Vite oxlint
presets, plus two oxlint rules in `oxlint-plugin.js` and a commit-subject
check (`ts-standard-commit-subject`). There is no build or ratchet in this
package.

All rights reserved. This repository is public so it can be installed without
credentials, but it carries no license and grants no open-source rights.
Contributions are not accepted.

The package is private and is never published to npm. (The unscoped
`ts-standard` name on npm belongs to an unrelated project.)

## Contents

- `tsconfig.json`: the strict options common to the consumer repos. No
  `include` or `files`; the consumer sets those.
- `oxlintrc.json`: the oxlint base (rules below).
- `oxlintrc.react.json`: opt-in React rules, including Rules of Hooks and
  Exhaustive Deps.
- `oxlintrc.react-vite.json`: opt-in Fast Refresh checks for Vite.
- `oxlint-plugin.js`: the oxlint JS plugin the base loads. It needs
  no consumer setup beyond extending the base.
- `commit-subject.js`: the `ts-standard-commit-subject` bin (plain Node ESM).
- `prettier.json`: prettier options pinned to current behavior, including
  `trailingComma: "all"`.
- `oxfmt.json`: opt-in Oxfmt options that preserve the shared style settings.
- `README.md`: install, use and adoption guidance for the shared configs.

## Upgrading and releasing

- [CHANGELOG.md](CHANGELOG.md): what each version adds, what to set up by hand
  and what new findings to expect.
- [docs/rollout.md](docs/rollout.md): how a version is released and rolled out
  to consumers.

## Install

Install as a git dependency pinned to a tag. The lockfile pins the commit.
Upgrades are manual tag bumps.

```
npm install --save-dev "github:relomy/ts-standard#<tag>"
```

Use `npm ci --ignore-scripts`; the package needs no build. The tools are exact,
optional peer dependencies: `typescript`, `oxlint`, `oxlint-tsgolint`,
`prettier`, `oxfmt`. List each tool you use in the consumer's own
`devDependencies` at exactly this version; there is one tested toolchain. A
tool you don't use can be left out, so a Prettier-only consumer needs only
`prettier`. A consumer that uses the tsconfig also needs `@types/node` (the
tsconfig sets `types: ["node"]`). oxlint JS plugins are alpha, so each version
bump is a deliberate change.

Optional does not mean unconstrained. If the consumer already has a different
version of any of these tools installed, for example an older `typescript`,
npm fails with `ERESOLVE` even when the consumer doesn't use that tool's
config. Every listed tool must match the exact pin.

`@nkzw/oxlint-config` is a regular dependency pinned at exactly `4.1.0`, so
the consumer doesn't list it. It is not an optional peer because Node 24's npm
follows its optional peer chain and fails to install any consumer that doesn't
list `oxlint`. Not listing it relies on npm hoisting it to the
consumer's top-level `node_modules`, where the base config resolves it. A pnpm
consumer must list `@nkzw/oxlint-config` at exactly `4.1.0` itself.

## Use

tsconfig, by package specifier:

```json
{ "extends": "ts-standard/tsconfig.json", "include": ["scripts/**/*.ts"] }
```

prettier, by package specifier (in `package.json`):

```json
{ "prettier": "ts-standard/prettier.json" }
```

A repo that needs a different value (for example `trailingComma: "es5"`) uses a
`prettier.config.mjs` that spreads the base and overrides it. Delete any
`.prettierrc`, which takes precedence over the `package.json` key.

oxlint, by relative path (oxlint `extends` accepts only file paths):

```json
{
  "extends": ["./node_modules/ts-standard/oxlintrc.json"],
  "plugins": ["eslint", "typescript", "import", "node", "oxc"],
  "env": { "builtin": true, "node": true }
}
```

`plugins` and `env` are not reliably inherited through `extends`, so repeat
them in the consumer. Type-aware rules need `oxlint-tsgolint` and a
`tsconfig.json` discoverable upward from each linted file (tsgolint ignores
`--tsconfig`). The `@nkzw/oxlint-config` plugin comes with this package, so
the consumer doesn't list it.

A consumer's own top-level `rules` override the base's top-level `rules`, but
not the rules the base or a preset sets in `overrides`, on the files those
entries cover. See
[Changing a rule the shared config sets in `overrides`](#changing-a-rule-the-shared-config-sets-in-overrides).

### React and Vite

React consumers can add the React preset after the base in `extends` and add
`"react"` to the consumer's `plugins` list. Vite consumers can also extend the
Fast Refresh preset:

```json
{
  "extends": [
    "./node_modules/ts-standard/oxlintrc.json",
    "./node_modules/ts-standard/oxlintrc.react.json",
    "./node_modules/ts-standard/oxlintrc.react-vite.json"
  ],
  "plugins": ["eslint", "typescript", "import", "node", "oxc", "react"],
  "env": { "builtin": true, "node": true, "browser": true }
}
```

The React preset enables `react/rules-of-hooks` at error and
`react/exhaustive-deps` at warning for JS, JSX, TS, and TSX. The base's
correctness, suspicious, and perf categories also apply to the React rules, at
error. There are two exceptions. `react/react-in-jsx-scope` is off because
the automatic JSX runtime (React 17+) doesn't need React in scope.
`react/exhaustive-effect-dependencies` is off because it duplicates
`react/exhaustive-deps`, which is deliberately a warning. If CI uses
`--deny-warnings`, Exhaustive Deps failures block it; without that flag they
are reported but don't fail lint.

The Vite preset enables `react/only-export-components` for JSX and TSX and
allows constant exports. Keep framework-specific export exceptions in the
consumer's overrides. When migrating from `eslint-plugin-react-hooks`, expect
hits beyond the two Hooks checks, because the category rules apply as well.

### Oxfmt

Install `oxfmt@0.81.0` as a dev dependency to opt in. Load the
shared file from a root `oxfmt.config.ts`. The consumer's `package.json` needs
`"type": "module"`; without it Node warns and reparses the file on every run:

```ts
import { defineConfig, type OxfmtConfig } from "oxfmt";
import shared from "ts-standard/oxfmt.json" with { type: "json" };

// The JSON import widens string literals, so assert the type.
export default defineConfig(shared as OxfmtConfig);
```

Plain `oxfmt` must give the same result as the repository's format script;
without a root config it uses Oxfmt's defaults and reformats the repository.
Keep the consumer's existing file globs:

```sh
oxfmt --check 'src/**/*.{ts,tsx}'
```

Use the same file scope for the write command and CI. `oxfmt.json` and `-c`
keep working. The shared config sets an 80-column print width and disables
import, Tailwind class, and package.json sorting. Prettier remains available
for existing consumers.

### Commit subjects

One rule for commits and PR titles: `type(scope)?: lowercase imperative
summary`, scope optional, no trailing period, optional ` (#N)` suffixes.
Types: `feat`, `fix`, `perf`, `refactor`, `test`, `docs`, `build`, `ci`,
`chore`. `Merge …`, `Revert …` and `fixup!`/`squash!`/`amend!` subjects pass.

```sh
ts-standard-commit-subject --file .git/COMMIT_EDITMSG   # first non-# line
ts-standard-commit-subject "fix(cli): handle empty input"
```

Exit 0 passes, 1 rejects (reason on stderr), 2 is bad usage. Husky
`.husky/commit-msg`:

```sh
npx --no-install ts-standard-commit-subject --file "$1"
```

CI PR-title check. Pass the title through `env`, never interpolate
`${{ github.event.pull_request.title }}` into the script (shell injection):

```yaml
- env:
    PR_TITLE: ${{ github.event.pull_request.title }}
  run: npx --no-install ts-standard-commit-subject "$PR_TITLE"
```

## Recommended pre-commit (lint-staged)

ts-standard does not ship a lint-staged preset; copy this shape and add
repo-specific steps.

```js
// lint-staged.config.mjs
// lint-staged runs different globs concurrently, so the typecheck sits after the
// formatter in the same array. A function entry returns one command with no file
// list: tsc runs once per commit (filenames make tsc ignore tsconfig.json).
const oxfmt = "oxfmt --no-error-on-unmatched-pattern";
const typescript = /\.[cm]?tsx?$/;

export default {
  "*.{js,mjs,cjs,jsx,ts,mts,cts,tsx}": [
    oxfmt,
    (files) =>
      files.some((file) => typescript.test(file))
        ? "tsc --noEmit -p tsconfig.json"
        : [],
  ],
  "!(*.{js,mjs,cjs,jsx,ts,mts,cts,tsx})": oxfmt,
};
```

For the commit-msg hook, see [Commit subjects](#commit-subjects).

## oxlint base

- `correctness`, `suspicious` and `perf` are all errors.
- Type-aware linting is on. Every type-aware rule outside the nine below is
  explicitly off in the base (enabling them adds many diagnostics).
- The three promise rules `typescript/no-floating-promises`,
  `typescript/no-misused-promises` and `typescript/await-thenable` are errors
  for `**/*.{ts,tsx}`, so a forgotten `await` fails lint. A `node:test` call
  may be left unhandled; see [`node:test` calls](#nodetest-calls).
- The five
  `typescript/no-unsafe-{argument,assignment,call,member-access,return}` are
  errors for `**/*.{ts,tsx}`. A `.tsx` file needs types for what it imports
  (React included): a value without a type is flagged.
- `typescript/no-unnecessary-type-assertion` (an `as` cast or `!` that changes
  nothing) is an error for `**/*.ts`.
- `ts-standard/max-llm-tokens` is an error with a budget of 5,000 estimated
  LLM tokens. It estimates `ceil(L / 4)`, where `L` is the sum of each line's
  JavaScript string length after trimming leading and trailing whitespace.
  Lines split on every JavaScript line terminator: CRLF, CR, LF, U+2028 and
  U+2029. Newlines, blank lines, indentation and trailing spaces do not count;
  comments and whitespace within a line do. The estimate is largely
  independent of formatting and does not depend on a tokenizer.
- `eslint/max-lines-per-function` is an error at 200 lines per function,
  skipping blank lines and comments. It is loose and counts one function, not
  the file (unlike the removed whole-file line limit, which depended on
  formatting).
- `eslint/complexity` is an error at a cyclomatic complexity of 40. The two
  rules find different functions: the line limit catches long functions with
  few branches, and complexity catches shorter ones with many. Both limits are
  a starting point to be lowered in later releases.
- Both size rules are off for test code: `**/*.{test,spec}.*`,
  `**/{test,tests,__tests__,testing,test-support,e2e,fixtures}/**` and
  `**/*{fixture,fixtures,fake,fakes,harness}.*`. Limits for test code are not
  set.
- The nkzw `quality/*` anti-slop plugin is wired in. Six rules are errors and
  six are off, as listed below.

### Anti-slop rules

Errors:

- `quality/no-chained-type-assertions`
- `quality/no-reflect-get`
- `quality/no-reduce-accumulator-copy`
- `quality/no-reflect-apply`
- `quality/no-widen-then-assert`
- `quality/no-object-parameters`: a consumer with existing hits ratchets them
  and names the rule in its local oxlint config.

Off, with the reason:

- `quality/no-array-filter-map`: the filter-then-map form is clear and the
  suggested rewrites are no better.
- `quality/no-conditional-empty-object-spread`: the conditional spread is an
  accepted idiom for optional fields and had the most hits.
- `quality/no-known-value-widening`: too many false positives on
  deliberate widening.
- `quality/no-unknown-returns`: `unknown` returns are legitimate at parsing
  boundaries.
- `quality/no-unsafe-dictionary-type`: string-keyed dictionaries are
  accepted where the key set is open.
- `quality/no-unknown-type-aliases`: aliasing `unknown` to name a boundary
  type is acceptable. (It was an error in v0.1.0.)

### `node:test` calls

`node:test` functions return promises that the test runner waits for, so
`no-floating-promises` allows these names, from `node:test` only: `test`, `it`,
`describe`, `suite`, `skip`, `todo` and `only`. The last three cover `it.skip`,
`test.only` and the like. A function with the same name from anywhere else is
still flagged, and so is a floating promise inside a test body.

A consumer that sets the rule again, for example to add its own wrapper,
replaces the options. It must repeat the `node:test` allowance:

```json
{
  "extends": ["./node_modules/ts-standard/oxlintrc.json"],
  "overrides": [
    {
      "files": ["**/*.{ts,tsx}"],
      "rules": {
        "typescript/no-floating-promises": [
          "error",
          {
            "allowForKnownSafeCalls": [
              {
                "from": "package",
                "package": "node:test",
                "name": [
                  "test",
                  "it",
                  "describe",
                  "suite",
                  "skip",
                  "todo",
                  "only"
                ]
              },
              { "from": "file", "name": "MyTestWrapper" }
            ]
          }
        ]
      }
    }
  ]
}
```

`"error"` with no options in such an entry also drops the allowance.

The entry above covers `.ts` and `.tsx` only. The shared config leaves the rule
off for other files (`.js`, `.mjs`, `.mts` and so on). A repo that lints them
and wants the rule there sets it in top-level `rules`, with the allowance in
that setting too.

### Changing a rule the shared config sets in `overrides`

In oxlint, an `overrides` entry beats top-level `rules`, including a consumer's
top-level rules over the shared entry. A top-level setting for one of these
rules, even `"off"`, is silently ignored on the files listed, and still applies
to every other file:

| Rules | Files |
| --- | --- |
| The three promise rules and five `no-unsafe-*` rules | `**/*.{ts,tsx}` |
| `typescript/no-unnecessary-type-assertion` | `**/*.ts` |
| `eslint/max-lines-per-function`, `eslint/complexity` | test code (turned off) |
| `react/rules-of-hooks`, `react/exhaustive-deps` (React preset) | JS and TS |
| `react/only-export-components` (Vite preset) | `**/*.{jsx,tsx}` |

To change one on the files listed, set it in the consumer's own `overrides`. Do
not delete a top-level setting while lint covers files outside that list: for
those files it may be the only thing that turns the rule on. For example, a
top-level `typescript/no-floating-promises` entry is what checks `.mjs` and
`.mts` scripts.

### Exempting test files

The promise and `no-unsafe-*` rules also check test files. To exempt some, add
an `overrides` entry that lists them:

```json
{
  "extends": ["./node_modules/ts-standard/oxlintrc.json"],
  "overrides": [
    {
      "files": ["src/legacy.test.ts", "src/legacy.test.tsx"],
      "rules": {
        "typescript/no-unsafe-assignment": "off",
        "typescript/no-unsafe-member-access": "off"
      }
    }
  ]
}
```

### Raising a size limit for one file

A consumer sets a higher limit for one file with an `overrides` entry in its
own oxlint config. Repeat the options, because an override replaces them:

```json
{
  "extends": ["./node_modules/ts-standard/oxlintrc.json"],
  "overrides": [
    {
      "files": ["src/generated/parser.ts"],
      "rules": {
        "eslint/max-lines-per-function": [
          "error",
          { "max": 400, "skipBlankLines": true, "skipComments": true }
        ],
        "eslint/complexity": ["error", { "max": 60 }]
      }
    }
  ]
}
```

## Adoption guidance

- Fix straightforward violations. Grandfather only larger backlogs.
- Prefer a file-level exemption (an oxlint `overrides` entry listing files)
  over turning a rule off repo-wide, so the rule stays active everywhere else.
- Exemptions must not grow in ordinary development without justification and
  operator approval. This is a review rule with no mechanism behind it.
- Repos with a ratchet keep it. Shared configuration never replaces a stricter
  local mechanism. Consumer tooling that reads the local oxlint config
  directly (it does not follow `extends`) must repeat rules locally, including
  `ts-standard/max-llm-tokens`, the nine type-aware rules, the two size rules
  (`eslint/max-lines-per-function` and `eslint/complexity`) and the override
  that turns the size rules off for test code.
- Tooling keyed on `eslint/max-lines` or `eslint(max-lines)`, such as a lint
  ratchet, must be updated to use `ts-standard/max-llm-tokens`.
- Every lint-disable comment needs a reason, for example
  `// oxlint-disable-next-line <rule> -- <reason>`. The
  `ts-standard/require-disable-reason` rule enforces this at error for
  `oxlint-disable*` and `eslint-disable*` directives (no native oxlint rule
  does, checked at oxlint 1.94.0). It takes no options.

## Known limit

A grandfathered file can worsen unnoticed. An exemption list is not a
guarantee that the exempted file stays as it was.

## Dependency updates (Renovate)

`default.json` is a shared Renovate preset. A consumer adds a `renovate.json`:

```json
{
  "$schema": "https://docs.renovatebot.com/renovate-schema.json",
  "extends": ["github>relomy/ts-standard"]
}
```

Only ts-standard and the tools it pins (`typescript`, `oxlint`,
`oxlint-tsgolint`, `oxfmt`, `prettier`) are managed; every other dependency is
disabled. They arrive in one grouped PR, and each tool is held to exactly the
version in this package's `peerDependencies`. Renovate never automerges: merge
a green PR yourself and fix a red one on Renovate's branch.

Release rule: change the peer pins and `default.json` in the same commit, then
tag that commit. `test/renovate-preset.test.js` fails if they differ.

Caveat: without a `#tag`, Renovate reads the preset from the default branch, so
a pin change on `main` reaches consumers before its tag exists. Keep `main`
equal to the latest tag for pin changes. The docs also allow pinning the preset
to a tag (`github>relomy/ts-standard#<tag>`), but then the preset's pins only
move when that tag is bumped by hand.

## Smoke CI

`.github/workflows/smoke.yml` runs on GitHub-hosted runners only. It runs
`.github/smoke/with-ci-npm.sh`, which fails if Node 24's bundled npm differs
from the pin in `.github/smoke/ci-npm-version` and otherwise runs
`.github/smoke/run.sh`. Smoke checks
that each config loads in a consumer-shaped directory, that a good sample
passes, and that a deliberately bad sample fails lint (or, for Oxfmt, the
format check). It also packs the
package and installs it into a consumer that lists only `prettier`, which must
succeed without pulling in the other tools, and into an oxlint consumer that
doesn't list `@nkzw/oxlint-config`, where an nkzw rule must still fire on a bad
sample. The React-only preset passes a good sample and one that violates only
the Vite rule; the React and Vite presets also reject a bad sample on
rules-of-hooks, exhaustive-deps and only-export-components. A warn-only
exhaustive-deps sample passes without `--deny-warnings` and fails with it. A
tag is cut only after it is green.

Run smoke locally under both your npm and CI's npm, because a newer local npm
can hide a failure that CI hits:

```
npm ci --ignore-scripts --no-audit --no-fund
.github/smoke/run.sh
.github/smoke/with-ci-npm.sh
```

Outside CI, `with-ci-npm.sh` installs the npm pinned in
`.github/smoke/ci-npm-version` into a temporary prefix, puts it first on
`PATH` and runs `run.sh`. `run.sh` prints the node and npm versions it runs
with.
