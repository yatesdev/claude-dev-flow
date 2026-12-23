#!/bin/sh
here=$(cd "$(dirname "$0")" && pwd)
mux='' tabs='' data='' profiles='' key='' dir=.
for a; do
  case $a in *user_config.*) continue ;; esac
  case $a in
    mux=*) mux=${a#*=} ;;
    tabs=*) tabs=${a#*=} ;;
    data=*) data=${a#*=} ;;
    profiles=*) profiles=${a#*=} ;;
    key=*) key=${a#*=} ;;
    root=*) dir=${a#*=} ;;
  esac
done
profiles=${profiles:-${XDG_CONFIG_HOME:-$HOME/.config}/dev-flow/profiles}
case $profiles in \~/*) profiles=$HOME/${profiles#??} ;; esac
case $dir in \~/*) dir=$HOME/${dir#??} ;; esac
root=$(git -C "$dir" rev-parse --path-format=absolute --git-common-dir 2>/dev/null | sed 's|/\.git$||')
cfg=${CLAUDE_CONFIG_DIR:-$HOME/.claude}/plugins
# `claude plugin list` takes about 0.4 s. Call it only if an installed plugin has a dev-flow/profiles folder.
may_have_packs() {
  set -- "$cfg"/synced/*/*/dev-flow/profiles
  [ -d "$1" ] && return 0
  paths=$(jq -r '.plugins[][].installPath' "$cfg/installed_plugins.json" 2>/dev/null) || return 0
  while IFS= read -r p; do [ -d "$p/dev-flow/profiles" ] && return 0; done <<EOF
$paths
EOF
  return 1
}
set --
while IFS= read -r d; do
  [ -d "$d" ] && set -- "$@" "$d"
done <<EOF
$(command -v claude >/dev/null && may_have_packs && claude plugin list --json 2>/dev/null | jq -r '.[] | select(.enabled or .projectEnabled) | .installPath + "/dev-flow/profiles"')
EOF
sel=$root
[ -n "$key" ] && sel=key=$key
file=$(sh "$here/profile.sh" "$sel" "$profiles" "$@")
eval "$(awk -v q="'" 'BEGIN {
  split("contract=contract writing-style=style dictionary=dict tabs=profile_tabs remote=remote tickets=tickets knowledge=knowledge", kv, " ")
  for (i in kv) { split(kv[i], p, "="); want[p[1] ":"] = p[2] }
}
/^---$/ { n++; next }
n == 1 && ($1 in want) { k = $1; sub(/^[^:]*: */, ""); gsub(/^"|"$/, ""); v[k] = (k in v) ? v[k] "\n" $0 : $0 }
END {
  for (k in want) {
    c = split(v[k], a, q); s = a[1]
    for (i = 2; i <= c; i++) s = s q "\\" q q a[i]
    print want[k] "=" q s q
  }
}' "$file")"
[ "${contract:-1}" = 1 ] || { echo "$file has contract $contract. This plugin knows contract 1." >&2; exit 1; }
repo_id=$([ -n "$root" ] && sh "$here/repo-id.sh" "$root")
repo_tabs=$([ -n "$data" ] && [ -n "$repo_id" ] && head -1 "$data/$repo_id/tabs" 2>/dev/null)
if [ -n "$repo_tabs" ]; then tabs=$repo_tabs
elif [ -n "$profile_tabs" ]; then tabs=$profile_tabs
elif [ -n "$tabs" ]; then :
else tabs="git=lazygit;hx=hx .;hunk=hunk diff {mb} --watch"
fi
echo "ROOT=$root"
echo "PROFILE=$(basename "$file" .md)"
echo "PROFILE_FILE=$file"
echo "PROFILES_DIR=$profiles"
echo "REPO_ID=$repo_id"
echo "STYLE=${style:-none}"
echo "SHARED_TERMS=${dict:+$(dirname "$file")/$dict}"
echo "REMOTE=${remote:-origin}"
echo "MUX=$mux"
case $mux in
  ''|none) echo "MUX_OK=1" ;;
  *) echo "MUX_OK=$(sh "$here/mux-$mux.sh" check 2>/dev/null && echo 1 || echo 0)" ;;
esac
echo "TABS=$tabs"
need="git jq $(printf %s "$tabs" | tr ';' '\n' | sed -n 's/^[^=]*= *\([^ ]*\).*/\1/p')"
case $mux in ''|none) ;; *) need="$mux $need" ;; esac
missing=''
for t in $need; do command -v "$t" >/dev/null || missing="$missing $t"; done
echo "MISSING=${missing# }"
echo "PKG=$(for p in brew apt-get dnf pacman apk; do command -v "$p" >/dev/null && { echo "$p"; break; }; done)"
case $tickets in \~/*) tickets=$HOME/${tickets#??} ;; esac
echo "TICKETS=$tickets"
# Briefs are outside ~/.claude, because Claude Code asks permission for each write under it.
briefs=${XDG_DATA_HOME:-$HOME/.local/share}/claude-dev-flow/briefs
if [ -n "$data" ] && [ -d "$data" ]; then
  for f in "$data"/*/*.md; do
    [ -f "$f" ] || continue
    case $f in
      *.pr.md|*.review.md) ;;
      *) grep -q '^Worktree: ' "$f" || continue ;;
    esac
    to=$briefs/$(basename "$(dirname "$f")")
    mkdir -p "$to"
    [ -e "$to/$(basename "$f")" ] || mv "$f" "$to/"
  done
fi
echo "BRIEFS=$briefs"
case $knowledge in \~/*) knowledge=$HOME/${knowledge#??} ;; esac
echo "KNOWLEDGE=$knowledge"
