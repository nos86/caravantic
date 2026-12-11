#!/usr/bin/env bash
# SessionStart: riassume i punti aperti dei FRD (comune, board-h2o, board-thunder) nel contesto della sessione.
root="${CLAUDE_PROJECT_DIR:-.}"
files=""
for f in docs/frd.md board-h2o/frd.md board-thunder/frd.md; do [ -f "$root/$f" ] && files="$files $root/$f"; done
[ -n "$files" ] || exit 0
echo "Caravantic — punti aperti nei FRD docs/, board-h2o/, board-thunder/ (gli ID barrati sono chiusi):"
grep -hE '^\| (OPEN|NEW)-[0-9]+' $files | awk -F'|' '{gsub(/^ +| +$/,"",$2); gsub(/^ +| +$/,"",$3); gsub(/^ +| +$/,"",$4); printf "- %s [%s]: %s\n", $2, $4, substr($3,1,160)}'
n=$(cat $files | grep -c '^\*\*REQ-')
a=$(cat $files | grep '^\*\*REQ-' | grep -c 'Assumed')
o=$(cat $files | grep '^\*\*REQ-' | grep -c ', Open)')
echo "Requisiti: $n totali, $a Assumed, $o Open."
exit 0
