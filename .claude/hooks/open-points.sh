#!/usr/bin/env bash
# SessionStart: riassume i punti aperti (docs/, board-thunder/) e i next step necessari di board-h2o.
root="${CLAUDE_PROJECT_DIR:-.}"
files=""
for f in docs/frd.md board-thunder/frd.md; do [ -f "$root/$f" ] && files="$files $root/$f"; done
if [ -n "$files" ]; then
  echo "Caravantic — punti aperti in docs/ e board-thunder/ (gli ID barrati sono chiusi):"
  grep -hE '^\| (OPEN|NEW)-[0-9]+' $files | awk -F'|' '{gsub(/^ +| +$/,"",$2); gsub(/^ +| +$/,"",$3); gsub(/^ +| +$/,"",$4); printf "- %s [%s]: %s\n", $2, $4, substr($3,1,160)}'
  n=$(cat $files | grep -c '^\*\*REQ-'); a=$(cat $files | grep '^\*\*REQ-' | grep -c 'Assumed'); o=$(cat $files | grep '^\*\*REQ-' | grep -c ', Open)')
  echo "Requisiti (docs + thunder): $n totali, $a Assumed, $o Open."
fi
req="$root/board-h2o/requirements"
if [ -d "$req" ]; then
  echo "board-h2o — next step necessari:"
  for f in "$req"/0*.md; do
    awk '/^### Necessary/{s=1;next} /^### /{s=0} s && /^\| NS-/' "$f" | awk -F'|' '{gsub(/^ +| +$/,"",$2); gsub(/^ +| +$/,"",$3); gsub(/^ +| +$/,"",$4); printf "- %s [%s]: %s\n", $2, $4, substr($3,1,140)}'
  done
  d=$(grep -h '^| H2O-' "$req"/0*.md)
  echo "Requisiti board-h2o: $(printf '%s\n' "$d" | grep -c .) totali, $(printf '%s\n' "$d" | grep -c Assumed) Assumed, $(printf '%s\n' "$d" | grep -c 'Open |') Open."
fi
exit 0
