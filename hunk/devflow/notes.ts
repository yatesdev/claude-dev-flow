import type { ExtensionReviewSnapshotNote as Note } from "hunkdiff/extension";

// Notes added through the hunk CLI always get source "agent", so the alt+f mark is known by its author.
export const MARK = "fix";

const isUserNote = (n: Note) => n.source === "user" || n.author === MARK;

export function openNotes(notes: readonly Note[]): Note[] {
  const byId = new Map(notes.map((n) => [n.id, n]));
  return notes.filter((n) => {
    if (!isUserNote(n) || n.resolution === "orphaned") return false;
    const parent = n.parentId ? byId.get(n.parentId) : undefined;
    if (n.parentId && (!parent || isUserNote(parent) || parent.parentId)) return false;
    return !notes.some((r) => r.parentId === n.id && !isUserNote(r));
  });
}

export const findings = (notes: readonly Note[]) =>
  notes.filter((n) => !isUserNote(n) && !n.parentId && n.resolution !== "orphaned");

export const markOf = (notes: readonly Note[], id: string) =>
  notes.find((n) => n.parentId === id && isUserNote(n) && (n.author === MARK || n.summary.trim().toLowerCase() === MARK));

export const findingsAt = (notes: readonly Note[], fileKey: string, hunkIndex: number) =>
  findings(notes).filter((n) => n.fileKey === fileKey && n.anchor.intersectingHunkIndices.includes(hunkIndex));

// A note on a file that left the diff stays "active" in the snapshot, but Hunk refuses replies to it.
export const inDiff = (notes: readonly Note[], fileKeys: ReadonlySet<string>) => notes.filter((n) => fileKeys.has(n.fileKey));

export const lineOf = (n: Note) => n.anchor.newRange?.[0] ?? n.anchor.oldRange?.[0];

export const choices = (cands: readonly Note[]) => cands.map((f, i) => `${i + 1}. ${lineOf(f) ?? "?"}: ${f.summary}`);

export const hasReplies = (notes: readonly Note[], id: string) => notes.some((n) => n.parentId === id);

export function upsert(notes: readonly Note[], kind: "created" | "updated" | "removed", note: Note): Note[] {
  if (kind === "removed") return notes.filter((n) => n.id !== note.id);
  const i = notes.findIndex((n) => n.id === note.id);
  return i < 0 ? [...notes, note] : notes.map((n, j) => (j === i ? note : n));
}
