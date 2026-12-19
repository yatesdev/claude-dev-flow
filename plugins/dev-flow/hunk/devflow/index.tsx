import { useSyncExternalStore } from "react";
import type {
  ExtensionCommandContext,
  ExtensionPaneProps,
  ExtensionReviewSnapshotNote as Note,
  HunkExtensionAPI,
} from "hunkdiff/extension";
import { MARK, choices, findings, findingsAt, hasReplies, inDiff, lineOf, markOf, openNotes, upsert } from "./notes.ts";

declare const Bun: {
  spawn(cmd: string[], opts: { cwd: string; stdout: "ignore"; stderr: "pipe" }): {
    exited: Promise<number>;
    stderr: ReadableStream;
  };
};

const bin = `${process.env.XDG_DATA_HOME || `${process.env.HOME}/.local/share`}/claude-dev-flow/bin`;
const prompt = `${bin}/prompt.sh`;

type FileRef = { path: string };
type Store = { notes: readonly Note[]; files: ReadonlyMap<string, FileRef>; stale: boolean };

let store: Store = { notes: [], files: new Map(), stale: false };
const listeners = new Set<() => void>();
const publish = (next: Store) => {
  store = next;
  for (const l of listeners) l();
};

function refresh(ctx: ExtensionCommandContext) {
  const snap = ctx.review.snapshot();
  if (!snap) return null;
  publish({ notes: snap.notes, files: new Map(snap.files.map((f) => [f.fileKey, { path: f.path }])), stale: false });
  return snap;
}

async function run(cmd: string[], cwd: string) {
  const proc = Bun.spawn(cmd, { cwd, stdout: "ignore", stderr: "pipe" });
  const code = await proc.exited;
  return code === 0 ? "" : (await new Response(proc.stderr).text()).trim() || `${cmd[0]} exited ${code}`;
}

let toggling = false;
let startCwd = "";

function FixQueue({ theme, width, actions, files }: ExtensionPaneProps) {
  const s = useSyncExternalStore(
    (l) => {
      listeners.add(l);
      return () => listeners.delete(l);
    },
    () => store,
  );
  const list = findings(inDiff(s.notes, new Set(s.files.keys())));
  const marked = list.filter((f) => markOf(s.notes, f.id)).length;
  const row = (t: string) => ` ${t}`.slice(0, Math.max(width, 1));
  return (
    <scrollbox width="100%" height="100%" focused={false} scrollY={true}>
      <box style={{ width: "100%", flexDirection: "column", backgroundColor: theme.panel }}>
        <text content={row(`Fix queue: ${marked}/${list.length} marked${s.stale ? " (reloaded: alt+q)" : ""}`)} style={{ fg: theme.accent, bg: theme.panel }} />
        {list.length === 0 ? (
          <text content={row("No Claude findings. alt+q refreshes.")} style={{ fg: theme.muted, bg: theme.panel }} />
        ) : null}
        {list.map((f) => {
          const file = s.files.get(f.fileKey);
          const mark = markOf(s.notes, f.id) ? "[x]" : "[ ]";
          const go = () => {
            const id = file && files.find((x) => x.path === file.path)?.id;
            if (!id || s.stale) return actions.notify("Refresh with alt+q.", "warning");
            const line = f.anchor.newRange?.[0];
            if (line !== undefined) actions.revealLine(id, "new", line);
            else actions.selectHunk(id, f.anchor.ownerHunkIndex ?? f.anchor.intersectingHunkIndices[0] ?? 0);
          };
          return (
            <text
              key={f.id}
              content={row(`${mark} ${file?.path ?? f.fileKey}:${lineOf(f) ?? "?"} ${f.summary}`)}
              style={{ fg: theme.text, bg: theme.panel }}
              onMouseDown={go}
            />
          );
        })}
      </box>
    </scrollbox>
  );
}

async function toggleFix(ctx: ExtensionCommandContext) {
  const snap = refresh(ctx);
  if (!snap) return ctx.notify("Review reloaded. Try again.", "warning");
  const { file, hunkIndex, currentLine } = ctx.selection;
  if (!file || hunkIndex === null) return ctx.notify("Select a hunk with a Claude finding.", "warning");
  const fileKey = snap.files.find((f) => f.runtimeId === file.id)?.fileKey;
  let cands = fileKey ? findingsAt(snap.notes, fileKey, hunkIndex) : [];
  if (cands.length > 1 && currentLine?.side === "new") {
    const atLine = cands.filter((f) => f.anchor.newRange?.[0] === currentLine.line);
    if (atLine.length === 1) cands = atLine;
  }
  if (cands.length === 0) return ctx.notify("No Claude finding in this hunk.");
  let target = cands[0];
  if (cands.length > 1) {
    const labels = choices(cands);
    const pick = await ctx.dialogs.select({ title: "Toggle fix", options: labels });
    if (pick === null) return;
    target = cands[labels.indexOf(pick)];
  }
  const mark = markOf(snap.notes, target.id);
  if (mark && hasReplies(snap.notes, mark.id)) return ctx.notify("Claude already did this fix.");
  const err = mark
    ? await run(["hunk", "session", "comment", "rm", "--repo", ctx.cwd, mark.id], ctx.cwd)
    : await run(["hunk", "session", "comment", "add", "--repo", ctx.cwd, "--reply-to", target.id, "--summary", MARK, "--author", MARK], ctx.cwd);
  if (err) return ctx.notify(err, "error");
  ctx.notify(mark ? "Fix mark removed." : "Marked for fix.");
}

export default function (hunk: HunkExtensionAPI) {
  hunk.registerPane({ id: "fixQueue", title: "Fix queue", placement: "right", component: FixQueue });

  hunk.on("session_reload", () => publish({ ...store, stale: true }));

  // A deleted note is gone from Hunk, so keep it next to the brief. dev-flow-done moves it to the ticket folder.
  hunk.on("startup", ({ cwd }) => {
    startCwd = cwd;
  });

  hunk.on("note_changed", ({ kind, note }) => {
    if (kind === "removed") {
      const cwd = startCwd || process.cwd();
      const line = JSON.stringify({ event: "removed", at: new Date().toISOString(), path: store.files.get(note.fileKey)?.path, note });
      void run(["sh", `${bin}/notes-archive.sh`, cwd, line], cwd);
    }
    publish({ ...store, notes: upsert(store.notes, kind, note) });
  });

  hunk.registerCommand({ id: "queue", title: "Fix queue", key: "alt+q" }, (ctx) => {
    refresh(ctx);
    ctx.panes.toggle("fixQueue");
  });

  hunk.registerCommand({ id: "toggleFix", title: "Toggle fix on Claude finding", key: "alt+f" }, async (ctx) => {
    if (toggling) return;
    toggling = true;
    try {
      await toggleFix(ctx);
    } finally {
      toggling = false;
    }
  });

  hunk.registerCommand({ id: "back", title: "Back to Claude", key: "alt+b" }, async (ctx) => {
    const err = await run(["sh", `${bin}/hunk.sh`, ctx.cwd, "back"], ctx.cwd);
    if (err) ctx.notify(err, "error");
  });

  hunk.registerCommand({ id: "complete", title: "Review complete", key: "alt+c" }, async (ctx) => {
    const snap = refresh(ctx);
    if (!snap) return ctx.notify("Review reloaded. Try again.", "warning");
    const open = openNotes(inDiff(snap.notes, new Set(snap.files.map((f) => f.fileKey))));
    const ok = await ctx.dialogs.confirm({
      title: "Review complete",
      body: open.length ? `Send ${open.length} comments to Claude?` : "No comments. Tell Claude that the review is complete?",
      confirmLabel: "send",
    });
    if (!ok) return;
    const err = await run(["sh", prompt, ctx.cwd, "/dev-flow-feedback"], ctx.cwd);
    if (err) return ctx.notify(err, "error");
    ctx.notify(open.length ? `Sent ${open.length} comments to Claude.` : "Told Claude that the review is complete.");
  });
}
