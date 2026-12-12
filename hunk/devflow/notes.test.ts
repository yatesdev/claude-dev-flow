import assert from "node:assert/strict";
import { findings, findingsAt, markOf, openNotes } from "./notes.ts";

const n = (id: string, source: "user" | "agent", o: { parentId?: string; author?: string; resolution?: string; hunk?: number; file?: string } = {}) =>
  ({
    id,
    source,
    parentId: o.parentId,
    author: o.author ?? (source === "agent" ? "claude" : undefined),
    resolution: o.resolution ?? "active",
    fileKey: o.file ?? "a.ts",
    anchor: { intersectingHunkIndices: [o.hunk ?? 0] },
    summary: id,
  }) as never;

const notes = [
  n("f1", "agent"),
  n("u-fix", "user", { parentId: "f1" }),
  n("u-top", "user"),
  n("u-done", "user"),
  n("c-done", "agent", { parentId: "u-done" }),
  n("u-sub", "user", { parentId: "u-top" }),
  n("c-reply", "agent", { parentId: "u-top2" }),
  n("u-thanks", "user", { parentId: "c-reply" }),
  n("u-gone", "user", { resolution: "orphaned" }),
  n("f2", "agent", { hunk: 1 }),
  n("m2", "agent", { parentId: "f2", author: "fix" }),
  n("f3", "agent", { hunk: 1, file: "b.ts" }),
  n("m3", "agent", { parentId: "f3", author: "fix" }),
  n("c3", "agent", { parentId: "m3" }),
  n("f4", "agent", { resolution: "orphaned" }),
];
const ids = (xs: readonly { id: string }[]) => xs.map((x) => x.id);
assert.deepEqual(ids(openNotes(notes)), ["u-fix", "u-top", "m2"]);
assert.deepEqual(ids(findings(notes)), ["f1", "f2", "f3"]);
assert.equal(markOf(notes, "f2")?.id, "m2");
assert.equal(markOf(notes, "f1"), undefined);
assert.deepEqual(ids(findingsAt(notes, "a.ts", 1)), ["f2"]);
console.log("ok");
