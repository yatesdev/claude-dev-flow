import type { ExtensionReviewSnapshotNote as Note, HunkExtensionAPI } from "hunkdiff/extension";

declare const Bun: {
  spawn(cmd: string[], opts: { cwd: string; stdout: "ignore"; stderr: "pipe" }): {
    exited: Promise<number>;
    stderr: ReadableStream;
  };
};

const prompt = `${process.env.XDG_DATA_HOME || `${process.env.HOME}/.local/share`}/claude-dev-flow/bin/prompt.sh`;

export function openNotes(notes: readonly Note[]): Note[] {
  const byId = new Map(notes.map((n) => [n.id, n]));
  return notes.filter((n) => {
    if (n.source !== "user" || n.resolution === "orphaned") return false;
    const parent = n.parentId ? byId.get(n.parentId) : undefined;
    if (n.parentId && (!parent || parent.source === "user" || parent.parentId)) return false;
    return !notes.some((r) => r.parentId === n.id && r.source !== "user");
  });
}

export default function (hunk: HunkExtensionAPI) {
  hunk.registerCommand({ id: "complete", title: "Review complete", key: "alt+c" }, async (ctx) => {
    const snap = ctx.review.snapshot();
    if (!snap) return ctx.notify("Review reloaded. Try again.", "warning");
    const open = openNotes(snap.notes);
    if (open.length === 0) return ctx.notify("No open comments.");
    const ok = await ctx.dialogs.confirm({
      title: "Review complete",
      body: `Send ${open.length} comments to Claude?`,
      confirmLabel: "send",
    });
    if (!ok) return;
    const proc = Bun.spawn(["sh", prompt, ctx.cwd, "/dev-flow-feedback"], { cwd: ctx.cwd, stdout: "ignore", stderr: "pipe" });
    if ((await proc.exited) !== 0) return ctx.notify((await new Response(proc.stderr).text()).trim(), "error");
    ctx.notify(`Sent ${open.length} comments to Claude.`);
  });
}
