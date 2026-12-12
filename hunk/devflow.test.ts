import assert from "node:assert/strict";
import { openNotes } from "./devflow.ts";

const n = (id: string, source: "user" | "agent", parentId?: string, resolution = "active") =>
  ({ id, source, parentId, resolution }) as never;

const notes = [
  n("f1", "agent"),
  n("u-fix", "user", "f1"),
  n("u-top", "user"),
  n("u-done", "user"),
  n("c-done", "agent", "u-done"),
  n("u-sub", "user", "u-top"),
  n("c-reply", "agent", "u-top2"),
  n("u-thanks", "user", "c-reply"),
  n("u-gone", "user", undefined, "orphaned"),
];
assert.deepEqual(openNotes(notes).map((x: { id: string }) => x.id), ["u-fix", "u-top"]);
console.log("ok");
