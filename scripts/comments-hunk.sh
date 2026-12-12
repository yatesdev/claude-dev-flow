#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
case $verb in
  check) command -v hunk >/dev/null && hunk session comment list --repo . --type user --json >/dev/null 2>&1 ;;
  list) hunk session comment list --repo . --type user --json ;;
  reply) hunk session comment add --repo . --reply-to "$1" --summary "$2" ;;
  add) hunk session comment add --repo . --file "$1" --new-line "$2" --summary "$3" --author claude ${4:+--rationale "$4"} ;;
esac
