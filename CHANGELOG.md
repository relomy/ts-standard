# Changelog

What a consumer gets from each tag, what to set up by hand, and what new
findings to expect. Versions before v0.6.0 are not covered. Newest first. To
skip versions, follow every entry after the one you are on, oldest first.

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
