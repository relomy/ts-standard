# Changelog

What a consumer gets from each tag, what to set up by hand, and what new
findings to expect. Versions before v0.6.0 are not covered. Newest first. To
skip versions, follow every entry after the one you are on, oldest first.

## v0.9.0

A forgotten `await` now fails lint, and React files are checked for unsafe
types ([issue](https://github.com/relomy/ts-standard/issues/35),
[PR](https://github.com/relomy/ts-standard/pull/37)). Both are errors in the oxlint base:

- `typescript/no-floating-promises`, `typescript/no-misused-promises` and
  `typescript/await-thenable` for `**/*.{ts,tsx}`. Calls to `test`, `it`,
  `describe`, `suite`, `skip`, `todo` and `only` from `node:test` may be left
  unhandled.
- The five
  `typescript/no-unsafe-{argument,assignment,call,member-access,return}` rules
  now cover `**/*.tsx` as well as `**/*.ts`.

The installed package's `version` field still says `0.6.0`, so check the
upgrade against the tag in `package.json` and the commit in the lockfile.

### By hand

- Point the dependency at the new tag:
  `npm install --save-dev "github:relomy/ts-standard#v0.9.0"`.
- Peer tool versions: no change from v0.8.0 (`typescript` 7.0.2, `oxlint`
  1.94.0, `oxlint-tsgolint` 7.0.2008, `prettier` 3.10.0, `oxfmt` 0.81.0).
- Look in the top-level `rules` of the repo's oxlint config for any of these
  eight: `typescript/no-floating-promises`, `typescript/no-misused-promises`,
  `typescript/await-thenable`, `typescript/no-unsafe-argument`,
  `typescript/no-unsafe-assignment`, `typescript/no-unsafe-call`,
  `typescript/no-unsafe-member-access`, `typescript/no-unsafe-return`. Such a
  setting, even `"off"`, is now silently ignored on `.ts` and `.tsx` files,
  because the shared `overrides` entry beats it. Nothing warns about this. It
  still applies to every other file (`.js`, `.jsx`, `.mjs`, `.cjs`, `.mts`,
  `.cts`), where the shared config leaves these rules off. Delete it only if
  lint covers no such file in the repo; otherwise keep it, or those files stop
  being checked. If `.ts` and `.tsx` files need options that differ from the
  shared ones, also add them in the repo's own `overrides` entry for
  `**/*.{ts,tsx}`.
- Setting a rule again replaces its options. A local
  `typescript/no-floating-promises` entry must repeat the `node:test`
  allowance; `"error"` with no options drops it. The block to copy is under
  [`node:test` calls](https://github.com/relomy/ts-standard/blob/v0.9.0/README.md#nodetest-calls).
- software_factory: its top-level `no-floating-promises` setting with the
  `SeatbeltTest` allowance is one of these, and its test wrappers fail in `.ts`
  files until the options are also in an `overrides` entry. Add one for
  `**/*.{ts,tsx}` with `{ "from": "file", "name": "SeatbeltTest" }` beside the
  `node:test` allowance. Keep the top-level `no-floating-promises`,
  `no-misused-promises` and `await-thenable` entries: lint also covers its
  `.mjs` and `.mts` files. Keep the `no-unsafe-*` entries for `**/*.ts`: its
  ratchet reads the local config.
- dk_dashboard: the five `typescript/no-unsafe-*` entries in the local
  `**/*.tsx` override (added for dk_dashboard#306) can be deleted. Keep
  `react/only-export-components` there, and keep the test-file exemptions.
- A `.tsx` file must be in a `tsconfig.json` and have types for what it
  imports, or its values are flagged as unsafe.
- Only if other tooling reads the local oxlint config directly, such as a lint
  ratchet (it does not follow `extends`): repeat the three promise rules, with
  the allowance, and the five `no-unsafe-*` rules in a local `overrides` entry
  for `**/*.{ts,tsx}`.
- Optional: exempt test files that have a backlog, as in
  [Exempting test files](https://github.com/relomy/ts-standard/blob/v0.9.0/README.md#exempting-test-files).

### Expected findings

New errors from the three promise rules in `.ts` and `.tsx` files, and from the
`no-unsafe-*` rules in `.tsx` files. Measured with oxlint 1.94.0 on each
consumer's `main` on 2026-12-26, with its local config as it was:

| Consumer | Promise rules: production / tests | `no-unsafe-*` in `.tsx`: production / tests |
| --- | --- | --- |
| A private consumer | 0 / 0 | no `.tsx` files |
| software_factory | 0 / 53, and 0 once the override above is added | no `.tsx` files |
| dk_dashboard | 10 / 1 | 0 / 0 (379 in tests are exempted locally) |
| FantasyFootballTracker (`web/`) | 0 / 0 | 0 / 20 |

Other repos: not measured.

Fix straightforward violations. For a larger backlog, list the files in an
`overrides` entry rather than turning a rule off for the whole repo
([adoption guidance](https://github.com/relomy/ts-standard/blob/v0.9.0/README.md#adoption-guidance)).

## v0.8.0

Two size limits for functions in production code, both errors in the oxlint
base ([issue](https://github.com/relomy/ts-standard/issues/33),
[PR](https://github.com/relomy/ts-standard/pull/34)):

- `eslint/max-lines-per-function`: 200 lines, not counting blank lines and
  comments.
- `eslint/complexity`: cyclomatic complexity 40.

Both are off for test code: `**/*.{test,spec}.*`,
`**/{test,tests,__tests__,testing,test-support,e2e,fixtures}/**` and
`**/*{fixture,fixtures,fake,fakes,harness}.*`.

The installed package's `version` field still says `0.6.0`, so check the
upgrade against the tag in `package.json` and the commit in the lockfile.

### By hand

- Point the dependency at the new tag:
  `npm install --save-dev "github:relomy/ts-standard#v0.8.0"`.
- Peer tool versions: no change from v0.7.0 (`typescript` 7.0.2, `oxlint`
  1.94.0, `oxlint-tsgolint` 7.0.2008, `prettier` 3.10.0, `oxfmt` 0.81.0).
- Only if the repo has tooling that reads its local oxlint config directly,
  such as a lint ratchet (such tooling does not follow `extends`): repeat in the
  local config the two size rules and the override that turns them off for test
  code. Copy them from
  [`oxlintrc.json` at v0.8.0](https://github.com/relomy/ts-standard/blob/v0.8.0/oxlintrc.json).
- Optional: give one file a higher limit with an `overrides` entry in the
  repo's own oxlint config, as in
  [Raising a size limit for one file](https://github.com/relomy/ts-standard/blob/v0.8.0/README.md#raising-a-size-limit-for-one-file).
  Repeat every option, because an override replaces them.

### Expected findings

New `max-lines-per-function` and `complexity` errors on long or branchy
production functions. Functions over a limit, measured with oxlint 1.94.0 on
each consumer's `main` on 2026-12-22:

| Consumer | Over 200 lines | Complexity over 40 | Over both | Functions flagged |
| --- | --- | --- | --- | --- |
| A private consumer | 2 | 3 | 0 | 5 |
| software_factory | 21 | 15 | 7 | 29 |
| dk_dashboard | 5 | 0 | 0 | 5 |
| FantasyFootballTracker (`web/`) | 0 | 0 | 0 | 0 |

Other repos: not measured.

Fix straightforward violations. For a larger backlog, list the files in an
`overrides` entry rather than turning a rule off for the whole repo
([adoption guidance](https://github.com/relomy/ts-standard/blob/v0.8.0/README.md#adoption-guidance)).

## v0.7.0

- `typescript/no-unnecessary-type-assertion` is an error for `**/*.ts`: an `as`
  cast or `!` that changes nothing
  ([issue](https://github.com/relomy/ts-standard/issues/30),
  [PR](https://github.com/relomy/ts-standard/pull/31)).
- A shared Renovate preset
  ([PR](https://github.com/relomy/ts-standard/pull/26)).
- The README now recommends a root `oxfmt.config.ts`, so that plain `oxfmt`
  uses the shared config
  ([issue](https://github.com/relomy/ts-standard/issues/27),
  [PR](https://github.com/relomy/ts-standard/pull/28)).
- The README documents a lint-staged shape to copy
  ([PR](https://github.com/relomy/ts-standard/pull/25)).

The installed package's `version` field still says `0.6.0`, so check the
upgrade against the tag in `package.json` and the commit in the lockfile.

### By hand

- Point the dependency at the new tag:
  `npm install --save-dev "github:relomy/ts-standard#v0.7.0"`.
- Peer tool versions: no change from v0.6.0 (`typescript` 7.0.2, `oxlint`
  1.94.0, `oxlint-tsgolint` 7.0.2008, `prettier` 3.10.0, `oxfmt` 0.81.0).
- Only if the repo has tooling that reads its local oxlint config directly,
  such as a lint ratchet (such tooling does not follow `extends`): add
  `typescript/no-unnecessary-type-assertion` as an error for `**/*.ts` in the
  local config.
- Optional, for repos that use Oxfmt: add a root `oxfmt.config.ts`, set
  `"type": "module"` in `package.json`, and drop
  `-c ./node_modules/ts-standard/oxfmt.json` from scripts, hooks and CI. The
  old `-c` form keeps working. Without a root config, plain `oxfmt` uses its
  defaults and reformats the repo. The file and its details are under
  [Oxfmt](https://github.com/relomy/ts-standard/blob/v0.7.0/README.md#oxfmt).
- Optional: let Renovate open the version bumps, by adding a `renovate.json`
  that extends `github>relomy/ts-standard`
  ([Dependency updates](https://github.com/relomy/ts-standard/blob/v0.7.0/README.md#dependency-updates-renovate)).
  The preset disables every dependency except ts-standard and its pinned
  tools, so do not add it unchanged to a repo that already uses Renovate for
  other dependencies.
- Optional: copy the
  [lint-staged shape](https://github.com/relomy/ts-standard/blob/v0.7.0/README.md#recommended-pre-commit-lint-staged)
  for the pre-commit hook.

### Expected findings

New `typescript/no-unnecessary-type-assertion` errors in `**/*.ts` files.
`.tsx`, `.mts` and `.cts` files are not covered. Hits measured on each
consumer's `main` on 2026-12-22:

| Consumer | Production | Tests | Total |
| --- | --- | --- | --- |
| A private consumer | 7 | 11 | 18 |
| software_factory | 35 | 95 | 130 |
| dk_dashboard | 12 | 4 | 16 |
| FantasyFootballTracker (`web/`) | 0 | 0 | 0 |

Other repos: not measured.

## v0.6.0

A commit-subject check, the `ts-standard-commit-subject` bin, for commit
messages and PR titles
([issue](https://github.com/relomy/ts-standard/issues/23),
[PR](https://github.com/relomy/ts-standard/pull/24)). The rule is
`type(scope)?: lowercase imperative summary`, with no trailing period and
optional ` (#N)` suffixes. Types: `feat`, `fix`, `perf`, `refactor`, `test`,
`docs`, `build`, `ci`, `chore`. `Merge`, `Revert`, `fixup!`, `squash!` and
`amend!` subjects pass.

### By hand

- Point the dependency at the new tag:
  `npm install --save-dev "github:relomy/ts-standard#v0.6.0"`.
- Peer tool versions: no change from v0.5.1 (`typescript` 7.0.2, `oxlint`
  1.94.0, `oxlint-tsgolint` 7.0.2008, `prettier` 3.10.0, `oxfmt` 0.81.0).
- Check commit messages in a `commit-msg` hook. All consumers follow this one
  rule. With husky, put this in `.husky/commit-msg`; with another hooks directory,
  put it in that directory's `commit-msg`:

  ```sh
  npx --no-install ts-standard-commit-subject --file "$1"
  ```

  If `package.json` is in a subfolder, run the command from that folder and pass
  the message file as an absolute path: Git gives `$1` relative to the repo root.

- If the repo squash-merges, check PR titles in CI too, because the title becomes
  the commit subject. Use a step that runs after dependencies are installed, and
  add `edited` to the workflow's `pull_request` types
  (`[opened, edited, synchronize, reopened]`) so a title fix
  re-runs it. Pass the title through `env` and never interpolate it into the
  script (shell injection):

  ```yaml
  - env:
      PR_TITLE: ${{ github.event.pull_request.title }}
    run: npx --no-install ts-standard-commit-subject "$PR_TITLE"
  ```

- If the repo has its own commit-subject script, replace each call to it, then
  delete it. Compare the rules first: if the repo needs a type this rule rejects,
  or a required scope, stop and ask its owner.

### Expected findings

None from lint. The hook and the PR-title step reject subjects that do not match
the rule; existing history is not checked.
