#!/bin/sh
set -eu
[ $# -eq 2 ] || { echo "usage: build.sh <ASD-STE100.pdf> <out-dir>" >&2; exit 2; }
pdf=$1
out=$2
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir -p "$out"
pdftotext -layout "$pdf" "$tmp/ste.txt"
pdftotext -tsv "$pdf" "$tmp/ste.tsv"
python3 -I "$here/dict.py" "$tmp/ste.tsv" "$out/dictionary.tsv"
python3 -I "$here/rules.py" "$tmp/ste.txt" "$out/rules.md" "$out/rules-detail.md"
