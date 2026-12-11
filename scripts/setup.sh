#!/bin/sh
if [ "${HERDR_ENV:-}" = 1 ]; then mux=herdr
elif [ -n "${TMUX:-}" ]; then mux=tmux
elif command -v herdr >/dev/null; then mux=herdr
elif command -v tmux >/dev/null; then mux=tmux
else mux=none
fi
jq -cn --arg mux "$mux" '{mux: $mux}'
