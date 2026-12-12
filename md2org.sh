#!/usr/bin/env bash
# Convert every Markdown file under the given directory (default: .) to Org via pandoc.
# Usage: ./md2org.sh [-d] [dir]   (-d deletes the .md after a successful conversion)
set -euo pipefail

delete=0
[[ "${1:-}" == "-d" ]] && { delete=1; shift; }
root="${1:-.}"

command -v pandoc >/dev/null || { echo "pandoc not found" >&2; exit 1; }

# MkDocs tabs (=== "Name") indent their content, which makes pandoc treat fenced
# code as indented code. Turn the tab header into a bold label and dedent the body.
untab() {
  perl -ne '
    if (/^(\s*)=== "(.*)"\s*$/) { $n = length $1; $in = 1; print "$1**$2**\n"; next }
    if ($in) {
      if (/^\s*$/) { print; next }
      /^(\s*)/;
      if (length($1) > $n) { s/^ {1,4}//; print; next }
      $in = 0;
    }
    print;'
}

find "$root" -type f -iname '*.md' -not -path '*/.git/*' -print0 |
while IFS= read -r -d '' f; do
  out="${f%.*}.org"
  if untab < "$f" | pandoc -f gfm -t org --wrap=none -o "$out"; then
    echo "converted: $f -> $out"
    (( delete )) && rm -- "$f"
  else
    echo "FAILED: $f" >&2
  fi
done
