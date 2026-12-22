import assert from "node:assert/strict";
import { execFileSync, spawnSync } from "node:child_process";
import { mkdtempSync, symlinkSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import test from "node:test";
import { TYPES, main, problem } from "../commit-subject.js";

const script = new URL("../commit-subject.js", import.meta.url).pathname;

test("every allowed type passes scoped and unscoped", () => {
  for (const type of TYPES) {
    assert.equal(problem(`${type}: do a thing`), null);
    assert.equal(problem(`${type}(core): do a thing`), null);
  }
});

test("accepts", () => {
  for (const subject of [
    "fix(ruff-rules): skip gitignored paths",
    "chore: bump ruff to 0.17.7",
    "feat(cli): add `--local` flag (#12)",
    "feat: add thing (#1) (#2)",
    "docs: update README.md",
    "Merge pull request #3 from x/y",
    "Merge branch 'main' into feature",
    'Revert "feat: add thing"',
    "fixup! fix(cli): handle empty input",
    "squash! fix: handle empty input",
    "amend! fix: handle empty input",
  ]) {
    assert.equal(problem(subject), null, subject);
  }
});

test("rejects", () => {
  for (const subject of [
    "",
    "add a thing",
    "feature: add a thing",
    "Fix: add a thing",
    "fix(): add a thing",
    "fix(a b): add a thing",
    "fix(a)(b): add a thing",
    "fix:add a thing",
    "fix:  add a thing",
    "fix: Add a thing",
    "fix: add a thing.",
    "fix: add a thing. (#4)",
    "fixup! add a thing",
    "fixup! fixup! fix: add a thing",
    "merge: add a thing",
    "fix: add a thing\nsecond line",
  ]) {
    assert.notEqual(problem(subject), null, JSON.stringify(subject));
  }
});

test("rejection message lists types", () => {
  const message = problem("nope");
  for (const type of TYPES) assert.ok(message.includes(type), type);
});

test("main checks a subject argument", () => {
  assert.equal(main(["fix: ok"]), 0);
  const error = console.error;
  console.error = () => {};
  try {
    assert.equal(main(["nope"]), 1);
    assert.equal(main([]), 2);
    assert.equal(main(["--file"]), 2);
  } finally {
    console.error = error;
  }
});

test("--file uses the first non-comment line", () => {
  const dir = mkdtempSync(join(tmpdir(), "commit-subject-"));
  const msg = join(dir, "COMMIT_EDITMSG");
  writeFileSync(msg, "# comment\nfix(cli): ok\n\nbody line.\n");
  assert.equal(main(["--file", msg]), 0);
  writeFileSync(msg, "# comment\r\nfix(cli): ok\r\n");
  assert.equal(main(["--file", msg]), 0);
  writeFileSync(msg, "Fix the thing\n");
  const error = console.error;
  console.error = () => {};
  try {
    assert.equal(main(["--file", msg]), 1);
  } finally {
    console.error = error;
  }
});

test("the executable sets the exit code, also through a symlink", () => {
  execFileSync(process.execPath, [script, "fix: ok"]);
  const link = join(mkdtempSync(join(tmpdir(), "commit-subject-")), "bin-link");
  symlinkSync(script, link);
  const result = spawnSync(process.execPath, [link, "nope"], { encoding: "utf8" });
  assert.equal(result.status, 1);
  assert.match(result.stderr, /allowed types/);
});
