#!/bin/sh
set -eu
verb=${1:-}; [ $# -gt 0 ] && shift
pr() { gh pr view --json number --jq .number; }
case $verb in
  check) pr >/dev/null 2>&1 ;;
  list)
    n=$(pr)
    gh api --paginate "repos/{owner}/{repo}/pulls/$n/comments" | jq -s --arg me "$(gh api user --jq .login)" '
      add
      | [.[] | select(.in_reply_to_id != null and .user.login == $me) | .in_reply_to_id] as $done
      | [.[] | select(.in_reply_to_id == null) | select(.id as $i | $done | index($i) | not)
         | {id, path, line, author: .user.login, body}]' ;;
  reply) gh api -X POST "repos/{owner}/{repo}/pulls/$(pr)/comments/$1/replies" -f body="$2" >/dev/null ;;
esac
