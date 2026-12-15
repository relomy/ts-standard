import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import test from "node:test";

const read = (path) => readFileSync(new URL(path, import.meta.url), "utf8");
const pkg = JSON.parse(read("../package.json"));
// The preset has a leading comment; strip full-line // comments before parsing.
const preset = JSON.parse(read("../default.json").replace(/^\s*\/\/.*$/gm, ""));

function allowedVersionsByTool() {
  const out = {};
  for (const rule of preset.packageRules) {
    if (rule.allowedVersions === undefined) continue;
    for (const name of rule.matchPackageNames) out[name] = rule.allowedVersions;
  }
  return out;
}

test("renovate preset holds every tool to its peerDependencies pin", () => {
  assert.deepEqual(allowedVersionsByTool(), pkg.peerDependencies);
});

test("renovate preset never automerges", () => {
  const text = JSON.stringify(preset);
  assert.doesNotMatch(text, /automerge/i);
});
