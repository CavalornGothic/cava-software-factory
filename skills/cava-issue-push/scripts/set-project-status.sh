#!/usr/bin/env bash
# set-project-status: przesuwa kartę issue w GitHub Projects (v2) do kolumny Status.
#
# Użycie (z katalogu repozytorium):
#   bash set-project-status.sh <nr-issue> "<Kolumna 1>" ["<Kolumna 2>" ...]
# Kolumny to kandydaci w kolejności preferencji, porównywani bez rozróżniania wielkości liter
# i białych znaków na brzegach. Pierwsza istniejąca w danym projekcie wygrywa.
#
# Zmienne środowiskowe:
#   CAVA_STATUS_FIELD  nazwa pola single-select (domyślnie "Status")
#
# Wyjście (stdout, jedna linia na projekt):
#   MOVED <projekt>: <stara> -> <nowa>
#   SAME  <projekt>: już w <kolumna>
#   SKIP  <projekt>: brak kolumny (<kandydaci>)
#   NONE  issue #<nr> nie jest w żadnym projekcie
# Kod wyjścia: 0 = przesunięto lub karta już była na miejscu w co najmniej jednym projekcie,
#              3 = nic do zrobienia (brak projektu lub kolumny) — to nie jest błąd pracy,
#              1 = błąd gh/API (np. brak zakresu "project": gh auth refresh -s project),
#              2 = złe argumenty.
# Zgodny z bash 3.2 (macOS). Wymaga tylko gh (jq wbudowany w gh --jq).
set -u

FIELD="${CAVA_STATUS_FIELD:-Status}"

if [ $# -lt 2 ]; then
  echo "Użycie: $0 <nr-issue> \"<Kolumna>\" [\"<Kolumna>\" ...]" >&2
  exit 2
fi
NR="$1"; shift
if ! printf '%s' "$NR" | grep -Eq '^[1-9][0-9]*$'; then
  echo "Numer issue musi być dodatnią liczbą całkowitą: $NR" >&2
  exit 2
fi

norm() { printf '%s' "$1" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//' | tr '[:upper:]' '[:lower:]'; }

CANDIDATES_LABEL="$(printf '%s, ' "$@" | sed 's/, $//')"

OWNER="$(gh repo view --json owner --jq .owner.login 2>/dev/null)" || { echo "Błąd: gh repo view (autoryzacja lub brak repo GitHub)." >&2; exit 1; }
REPO="$(gh repo view --json name --jq .name 2>/dev/null)" || { echo "Błąd: gh repo view." >&2; exit 1; }

ITEMS_Q='query($o:String!,$r:String!,$n:Int!,$f:String!){
  repository(owner:$o,name:$r){ issue(number:$n){ projectItems(first:20){ nodes{
    id
    project{ id title }
    fieldValueByName(name:$f){ ... on ProjectV2ItemFieldSingleSelectValue{ name } }
  } } } } }'

ITEMS="$(gh api graphql -f o="$OWNER" -f r="$REPO" -F n="$NR" -f f="$FIELD" -f query="$ITEMS_Q" \
  --jq '.data.repository.issue.projectItems.nodes[] | [.id, .project.id, .project.title, (.fieldValueByName.name // "-")] | @tsv' 2>&1)" || {
  echo "Błąd odczytu projektów issue #$NR: $ITEMS" >&2
  echo "Wskazówka: token może nie mieć zakresu 'project' (gh auth refresh -s project)." >&2
  exit 1
}

if [ -z "$ITEMS" ]; then
  echo "NONE  issue #$NR nie jest w żadnym projekcie"
  exit 3
fi

FIELD_Q='query($p:ID!,$f:String!){ node(id:$p){ ... on ProjectV2{
  field(name:$f){ ... on ProjectV2SingleSelectField{ id options{ id name } } } } } }'

DONE=0
ERR=0
TAB="$(printf '\t')"
while IFS="$TAB" read -r ITEM_ID PROJ_ID PROJ_TITLE CURRENT; do
  [ -z "$ITEM_ID" ] && continue
  OPTIONS="$(gh api graphql -f p="$PROJ_ID" -f f="$FIELD" -f query="$FIELD_Q" \
    --jq '.data.node.field as $fl | ($fl.options // [])[] | [$fl.id, .id, .name] | @tsv' 2>&1)" || {
    echo "Błąd odczytu pola '$FIELD' w projekcie '$PROJ_TITLE': $OPTIONS" >&2
    ERR=1; continue
  }

  FIELD_ID=""; OPT_ID=""; OPT_NAME=""
  for CAND in "$@"; do
    C="$(norm "$CAND")"
    while IFS="$TAB" read -r F_ID O_ID O_NAME; do
      [ -z "$O_ID" ] && continue
      if [ "$(norm "$O_NAME")" = "$C" ]; then FIELD_ID="$F_ID"; OPT_ID="$O_ID"; OPT_NAME="$O_NAME"; break; fi
    done <<EOF
$OPTIONS
EOF
    [ -n "$OPT_ID" ] && break
  done

  if [ -z "$OPT_ID" ]; then
    echo "SKIP  $PROJ_TITLE: brak kolumny ($CANDIDATES_LABEL)"
    continue
  fi
  if [ "$(norm "$CURRENT")" = "$(norm "$OPT_NAME")" ]; then
    echo "SAME  $PROJ_TITLE: już w $OPT_NAME"
    DONE=1; continue
  fi
  OUT="$(gh project item-edit --id "$ITEM_ID" --project-id "$PROJ_ID" --field-id "$FIELD_ID" \
    --single-select-option-id "$OPT_ID" 2>&1)" || {
    echo "Błąd zmiany kolumny w projekcie '$PROJ_TITLE': $OUT" >&2
    echo "Wskazówka: gh auth refresh -s project" >&2
    ERR=1; continue
  }
  echo "MOVED $PROJ_TITLE: $CURRENT -> $OPT_NAME"
  DONE=1
done <<EOF
$ITEMS
EOF

if [ "$DONE" -eq 1 ]; then exit 0; fi
if [ "$ERR" -eq 1 ]; then exit 1; fi
exit 3
