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
set --
while IFS= read -r d; do
  [ -d "$d" ] && set -- "$@" "$d"
done <<EOF
$(command -v claude >/dev/null && claude plugin list --json 2>/dev/null | jq -r '.[] | select(.enabled or .projectEnabled) | .installPath + "/dev-flow/profiles"')
EOF
sel=$root
[ -n "$key" ] && sel=key=$key
file=$(sh "$here/profile.sh" "$sel" "$profiles" "$@")
front() { awk -v k="$1:" '/^---$/ { n++; next } n == 1 && $1 == k { sub(/^[^:]*: */, ""); gsub(/^"|"$/, ""); print }' "$file"; }
contract=$(front contract)
[ "${contract:-1}" = 1 ] || { echo "$file has contract $contract. This plugin knows contract 1." >&2; exit 1; }
style=$(front writing-style)
dict=$(front dictionary)
repo_id=$([ -n "$root" ] && sh "$here/repo-id.sh" "$root")
repo_tabs=$([ -n "$data" ] && [ -n "$repo_id" ] && head -1 "$data/$repo_id/tabs" 2>/dev/null)
profile_tabs=$(front tabs)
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
remote=$(front remote)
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
tickets=$(front tickets)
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
knowledge=$(front knowledge)
case $knowledge in \~/*) knowledge=$HOME/${knowledge#??} ;; esac
echo "KNOWLEDGE=$knowledge"
