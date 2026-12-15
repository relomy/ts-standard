#!/usr/bin/env node
// Commit subject rule: `type(scope)?: lowercase imperative summary`.
// No trailing period; optional ` (#N)` suffixes; scope optional. Subjects git
// generates (`Merge`, `Revert`) and autosquash prefixes pass.
import { readFileSync, realpathSync } from "node:fs";
import { pathToFileURL } from "node:url";

export const TYPES = ["feat", "fix", "perf", "refactor", "test", "docs", "build", "ci", "chore"];

const SUFFIX = /( \(#\d+\))+$/;
const SUBJECT = new RegExp(
  `^(${TYPES.join("|")})(\\([^()\\s]+\\))?: [a-z0-9\`./_-]\\S*( \\S+)*$`,
);
const AUTOSQUASH = ["fixup! ", "squash! ", "amend! "];

/** Return why `subject` is rejected, or null if it passes. */
export function problem(subject) {
  if (subject.startsWith("Merge ") || subject.startsWith("Revert ")) return null;
  for (const prefix of AUTOSQUASH) {
    if (subject.startsWith(prefix)) {
      subject = subject.slice(prefix.length);
      break;
    }
  }
  const body = subject.replace(SUFFIX, "");
  if (SUBJECT.test(body) && !body.endsWith(".") && !subject.includes("\n")) return null;
  return (
    `bad subject ${JSON.stringify(subject)}: use \`type(scope): lowercase summary\`, ` +
    "e.g. `fix(cli): handle empty input`; scope optional, " +
    "optional ' (#N)' suffix, no trailing period\n" +
    `allowed types: ${TYPES.join(", ")}`
  );
}

const USAGE = "usage: ts-standard-commit-subject (--file <path> | <subject>)";

export function main(argv) {
  const [first, second, ...rest] = argv;
  let subject;
  if (first === "--file" && second !== undefined && rest.length === 0) {
    const lines = readFileSync(second, "utf8").split(/\r\n|\r|\n/);
    subject = lines.find((line) => !line.startsWith("#")) ?? "";
  } else if (first !== undefined && first !== "--file" && second === undefined) {
    subject = first;
  } else {
    console.error(USAGE);
    return 2;
  }
  const message = problem(subject);
  if (message) {
    console.error(message);
    return 1;
  }
  return 0;
}

// npm runs bins through a symlink, so compare real paths.
if (process.argv[1] && import.meta.url === pathToFileURL(realpathSync(process.argv[1])).href) {
  process.exitCode = main(process.argv.slice(2));
}
