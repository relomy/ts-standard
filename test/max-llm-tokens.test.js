import assert from "node:assert/strict";
import test from "node:test";
import plugin from "../oxlint-plugin.js";

function runRule(text, max) {
  const reports = [];
  const visitor = plugin.rules["max-llm-tokens"].createOnce({
    options: [{ max }],
    report: (report) => reports.push(report),
    sourceCode: { text },
  });
  visitor.Program({ type: "Program" });
  return reports;
}

test("passes exactly at the configured budget and fails one token over", () => {
  assert.equal(runRule("x".repeat(40), 10).length, 0);
  const [report] = runRule("x".repeat(41), 10);
  assert.match(report.message, /11 LLM tokens/);
  assert.match(report.message, /budget of 10/);
});

test("passes an empty file", () => {
  assert.equal(runRule("", 1).length, 0);
});

test("ignores indentation", () => {
  assert.equal(runRule(" ".repeat(500) + "x", 1).length, 0);
});

test("ignores blank lines", () => {
  assert.equal(runRule("\n \t\n\n x \n", 1).length, 0);
});

test("counts comments and sums trimmed lines before rounding", () => {
  const [report] = runRule(" // a  \r\n  // b\r// c\n", 2);
  assert.match(report.message, /3 LLM tokens/);
});

test("reads the budget for each file after the visitor is created", () => {
  const reports = [];
  const context = {
    options: null,
    report: (report) => reports.push(report),
    sourceCode: { text: "12345" },
  };
  const visitor = plugin.rules["max-llm-tokens"].createOnce(context);
  context.options = [{ max: 1 }];
  visitor.Program({ type: "Program" });
  assert.equal(reports.length, 1);
  context.options = [{ max: 2 }];
  visitor.Program({ type: "Program" });
  assert.equal(reports.length, 1);
});

test("trims each line for all JavaScript line terminators", () => {
  for (const separator of ["\n", "\r", "\r\n", "\u2028", "\u2029"]) {
    assert.equal(
      runRule(` x  ${separator}  y `, 1).length,
      0,
      `separator ${JSON.stringify(separator)}`,
    );
  }
});

test("counts comments and whitespace within a line", () => {
  assert.equal(runRule("// xyz", 1).length, 1, "comments count toward the budget");
  assert.equal(runRule("//  x", 1).length, 1);
});
