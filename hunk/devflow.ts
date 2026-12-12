import type { HunkExtensionAPI } from "hunkdiff/extension";

declare const Bun: {
  spawn(cmd: string[], opts: { cwd: string; stdout: "ignore"; stderr: "pipe" }): {
    exited: Promise<number>;
    stderr: ReadableStream;
  };
};

const prompt = `${process.env.XDG_DATA_HOME || `${process.env.HOME}/.local/share`}/claude-dev-flow/bin/prompt.sh`;

export default function (hunk: HunkExtensionAPI) {
  hunk.registerCommand({ id: "complete", title: "Review complete", key: "alt+c" }, async (ctx) => {
    const snap = ctx.review.snapshot();
    if (!snap) return ctx.notify("Review reloaded. Try again.", "warning");
    const open = snap.notes.filter(
      (n) => n.source === "user" && !snap.notes.some((r) => r.parentId === n.id && r.source !== "user"),
    );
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
