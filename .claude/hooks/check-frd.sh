#!/usr/bin/env bash
# PostToolUse: dopo una modifica a *.md in docs/, board-h2o/, board-thunder/ verifica la coerenza dei requisiti.
#  - FRD italiani (docs/frd.md, board-thunder/frd.md): formato **REQ-CAT-NNN** (Priorità, Stato), ID unici, OPEN citati presenti in tabella, REQ citati negli OPEN definiti.
#  - board-h2o/requirements/*.md: righe "| H2O-AAA-NNN | ... | Pri | Stato | ..." con ID unici, priorità MoSCoW, stato Confirmed|Assumed|Open; ogni H2O/AAA-NNN citato è definito; NS-* unici.
input=$(cat)
f=$(printf '%s' "$input" | grep -o '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 | sed 's/^[^:]*:[[:space:]]*"//; s/"$//')
printf '%s' "$f" | grep -Eq '(docs|board-h2o|board-thunder)[\/]+.*\.md$' || exit 0
root="${CLAUDE_PROJECT_DIR:-.}"
err=""
# --- FRD italiani ---
frds=""; for x in docs/frd.md board-thunder/frd.md; do [ -f "$root/$x" ] && frds="$frds $root/$x"; done
idx="$root/board-h2o/requirements/README.md"
if [ -n "$frds" ]; then
  frd=$(mktemp); cat $frds > "$frd"; trap 'rm -f "$frd"' EXIT
  dup=$(grep -o '^\*\*REQ-[A-Z]*-[0-9]*\*\*' "$frd" | sort | uniq -d | tr -d '*')
  [ -n "$dup" ] && err="$err\n- REQ duplicati: $(echo $dup)"
  bad=$(grep '^\*\*REQ-' "$frd" | grep -Ev '\((Must|Should|Could|Won.t), (Confirmed|Assumed|Open)' | grep -o '^\*\*REQ-[A-Z]*-[0-9]*' | tr -d '*')
  [ -n "$bad" ] && err="$err\n- REQ senza (Priorità, Stato): $(echo $bad)"
  # OPEN citati: devono stare in una tabella dei FRD o nella tabella di corrispondenza di board-h2o
  for id in $(grep -o 'OPEN-[0-9][0-9]*' "$frd" | sort -u); do
    grep -Eq "^\| (~~)?$id(~~)? \|" "$frd" $( [ -f "$idx" ] && echo "$idx") || err="$err\n- $id citato ma non presente in nessuna tabella"
  done
  for id in $(grep -E '^\| OPEN-' "$frd" | awk -F'|' '{print $(NF-1)}' | grep -o '[A-Z]\{2,5\}-[0-9]\{3\}' | sort -u); do
    grep -q "^\*\*REQ-$id\*\*" "$frd" || err="$err\n- REQ-$id citato nei punti aperti ma non definito"
  done
fi
# --- board-h2o ---
req="$root/board-h2o/requirements"
if [ -d "$req" ]; then
  defs=$(grep -h '^| H2O-' "$req"/0*.md 2>/dev/null)
  ids=$(printf '%s\n' "$defs" | awk -F'|' '{gsub(/ /,"",$2); print $2}' | grep . | sort)
  dup=$(printf '%s\n' "$ids" | uniq -d)
  [ -n "$dup" ] && err="$err\n- H2O duplicati: $(echo $dup)"
  badp=$(printf '%s\n' "$defs" | awk -F'|' '$4 !~ /^ *(Must|Should|Could|Won.t) *$/ {gsub(/ /,"",$2); print $2}')
  [ -n "$badp" ] && err="$err\n- H2O senza priorità MoSCoW: $(echo $badp)"
  bads=$(printf '%s\n' "$defs" | awk -F'|' '$5 !~ /(Confirmed|Assumed|Open)/ {gsub(/ /,"",$2); print $2}')
  [ -n "$bads" ] && err="$err\n- H2O senza stato: $(echo $bads)"
  for r in $(grep -rhoE '(H2O-)?(PWR|ACT|TNK|NAV|COM)-[0-9]{3}' "$root/board-h2o" --include=*.md | sed 's/^H2O-//' | sort -u); do
    printf '%s\n' "$ids" | grep -qx "H2O-$r" || err="$err\n- $r citato ma non definito in board-h2o/requirements"
  done
  nsd=$(grep -ho '^| NS-[A-Z]*-[0-9]*' "$req"/0*.md | sort | uniq -d | tr -d '| ')
  [ -n "$nsd" ] && err="$err\n- Next step duplicati: $(echo $nsd)"
fi
if [ -n "$err" ]; then
  printf 'Controllo coerenza requisiti fallito:%b\n' "$err" >&2
  exit 2
fi
exit 0
