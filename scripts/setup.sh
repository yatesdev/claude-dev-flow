#!/bin/sh
has() { command -v "$1" >/dev/null; }
first() { for t in "$@"; do has "$t" && { echo "$t"; return; }; done; }
if [ "${HERDR_ENV:-}" = 1 ]; then mux=herdr
elif [ -n "${TMUX:-}" ]; then mux=tmux
elif [ -n "${ZELLIJ:-}" ]; then mux=zellij
else mux=$(first herdr tmux zellij); mux=${mux:-none}
fi
tabs=
g=$(first lazygit gitui tig); [ -z "$g" ] || tabs="$tabs;git=$g"
e=$(first hx nvim vim); [ -z "$e" ] || tabs="$tabs;$e=$e ."
! has hunk || tabs="$tabs;hunk=hunk diff {mb} --watch"
sync=none; ! has chezmoi || sync=chezmoi
jq -cn --arg mux "$mux" --arg tabs "${tabs#;}" --arg sync "$sync" '{mux: $mux, tabs: $tabs, backup_sync: $sync}'
