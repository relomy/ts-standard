import { test } from "node:test";

export const save = () => Promise.resolve();

export function floating() {
  save();
}

// A forgotten await inside a test still fails: only the node:test call is safe.
void test("floating inside a test", () => {
  save();
});

declare function onDone(callback: () => void): void;
export const misused = () => onDone(async () => await save());

export const thenable = async () => await 1;
