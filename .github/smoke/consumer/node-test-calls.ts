import { describe, it, suite, test } from "node:test";

suite("suite", () => {
  it("it", async () => {});
});
describe("describe", () => {
  it.skip("it.skip", () => {});
  it.todo("it.todo");
});
test("test", async (t) => {
  await t.test("subtest", () => {});
});
test.skip("test.skip", () => {});
test.only("test.only", () => {});
describe.only("describe.only", () => {});

test("unawaited subtest", (t) => {
  t.test("subtest", () => {});
});
