#!/bin/sh
[ $# -eq 1 ] && [ -n "$1" ] || { echo "usage: repo-id.sh <ROOT>" >&2; exit 2; }
printf '%s-%s\n' "$(basename "$1")" "$(printf %s "$1" | { sha1sum 2>/dev/null || shasum; } | cut -c1-8)"
