import assert from "node:assert/strict";
import { choices, findings, findingsAt, hasReplies, inDiff, markOf, openNotes, upsert } from "./notes.ts";

const n = (id: string, source: "user" | "agent", o: { parentId?: string; author?: string; resolution?: string; hunk?: number; file?: string } = {}) =>
  ({
    id,
    source,
    parentId: o.parentId,
    author: o.author ?? (source === "agent" ? "claude" : undefined),
    resolution: o.resolution ?? "active",
    fileKey: o.file ?? "a.ts",
    anchor: { intersectingHunkIndices: [o.hunk ?? 0] },
    summary: id === "u5" ? " Fix " : id,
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
  n("f5", "agent", { hunk: 2 }),
  n("u5", "user", { parentId: "f5" }),
];
const ids = (xs: readonly { id: string }[]) => xs.map((x) => x.id);
assert.deepEqual(ids(openNotes(notes)), ["u-fix", "u-top", "m2", "u5"]);
assert.deepEqual(ids(findings(notes)), ["f1", "f2", "f3", "f5"]);
assert.equal(markOf(notes, "f2")?.id, "m2");
assert.equal(markOf(notes, "f1"), undefined);
assert.equal(markOf(notes, "f5")?.id, "u5");
assert.deepEqual(ids(findingsAt(notes, "a.ts", 1)), ["f2"]);
assert.deepEqual(ids(openNotes(inDiff(notes, new Set(["b.ts"])))), []);
assert.deepEqual(ids(findings(inDiff(notes, new Set(["b.ts"])))), ["f3"]);
const dup = [n("d1", "agent"), n("d2", "agent")];
assert.deepEqual(choices(dup), ["1. ?: d1", "2. ?: d2"]);
assert.equal(hasReplies(notes, "m3"), true);
assert.equal(hasReplies(notes, "m2"), false);
const edited = { ...(notes[0] as object), summary: "new" } as never;
assert.deepEqual(ids(upsert(notes, "updated", edited)), ids(notes));
assert.equal((upsert(notes, "updated", edited)[0] as { summary: string }).summary, "new");
assert.deepEqual(ids(upsert(notes, "removed", notes[0])), ids(notes.slice(1)));
assert.deepEqual(ids(upsert(dup, "created", notes[0])), ["d1", "d2", "f1"]);
console.log("ok");
