#!/usr/bin/env bash
# check-agents: pilnuje plików dla agentów (AGENTS.md, CLAUDE.md, lessons).
# Uruchomienie z katalogu głównego repo:  bash .ai/scripts/check-agents.sh
# Kod wyjścia: 0 = OK (mogą być ostrzeżenia), 1 = błędy.
set -u

# --- Konfiguracja -----------------------------------------------------------
ROOT_WARN_BYTES=$((10 * 1024))    # główny AGENTS.md: ostrzeżenie
ROOT_FAIL_BYTES=$((24 * 1024))    # główny AGENTS.md: błąd (Codex ucina powyżej 32 KiB)
NESTED_WARN_BYTES=$((6 * 1024))   # zagnieżdżony AGENTS.md: ostrzeżenie
NESTED_FAIL_BYTES=$((12 * 1024))  # zagnieżdżony AGENTS.md: błąd
INBOX_WARN_ENTRIES=30             # lessons/inbox.md: czas na porządki
EXCLUDE_DIRS=(.git node_modules bin obj dist build .next vendor .venv venv target __pycache__)
# ----------------------------------------------------------------------------

ROOT="$(pwd)"
FAILS=()
WARNS=()

find_files() {
  local args=() d
  for d in "${EXCLUDE_DIRS[@]}"; do args+=(-name "$d" -o); done
  unset 'args[${#args[@]}-1]'
  find "$ROOT" \( -type d \( "${args[@]}" \) -prune \) -o -type f -name "$1" -print | LC_ALL=C sort
}

rel() { local p="${1#"$ROOT"}"; echo "${p#/}"; }

candidates() {
  { grep -oE '`[^`]+`' "$1" | sed -E 's/^`//; s/`$//'
    grep -oE '\]\([^) ]+\)' "$1" | sed -E 's/^\]\(//; s/\)$//'; } |
  while IFS= read -r t; do
    t="$(echo "$t" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
    [[ -z "$t" || "$t" =~ [[:space:]] || "$t" == *"://"* ]] && continue
    [[ "$t" =~ ^(mailto:|#|@|-) ]] && continue
    [[ "$t" == *[*?{}\<\>\$\|]* || "$t" == *YYYY* ]] && continue
    t="${t%%#*}"
    t="$(echo "$t" | sed -E 's/:[0-9]+(-[0-9]+)?$//')"
    t="${t#./}"
    [[ -z "$t" ]] && continue
    [[ "$t" == */* || "$t" == *.md ]] || continue
    echo "$t"
  done
}

ref_exists() {
  local p="$1" base="$2"
  if [[ "$p" == /* ]]; then [[ -e "$ROOT/${p#/}" ]]; return; fi
  [[ -e "$base/$p" || -e "$ROOT/$p" ]]
}

kb() { awk -v b="$1" 'BEGIN { printf "%.1f KB", b / 1024 }'; }

# 1. AGENTS.md: istnienie i rozmiar
AGENTS_FILES=()
while IFS= read -r f; do AGENTS_FILES+=("$f"); done < <(find_files AGENTS.md)
[[ -f "$ROOT/AGENTS.md" ]] || FAILS+=("Brak głównego AGENTS.md w katalogu repo.")
for p in ${AGENTS_FILES[@]+"${AGENTS_FILES[@]}"}; do
  size=$(wc -c < "$p" | tr -d ' ')
  if [[ "$p" == "$ROOT/AGENTS.md" ]]; then warn_l=$ROOT_WARN_BYTES; fail_l=$ROOT_FAIL_BYTES
  else warn_l=$NESTED_WARN_BYTES; fail_l=$NESTED_FAIL_BYTES; fi
  if (( size > fail_l )); then
    FAILS+=("$(rel "$p"): $(kb "$size") — powyżej limitu $((fail_l / 1024)) KB. Przenieś treść do plików modułów, ADR lub lessons.")
  elif (( size > warn_l )); then
    WARNS+=("$(rel "$p"): $(kb "$size") — powyżej progu ostrzeżenia $((warn_l / 1024)) KB.")
  fi
done

# 2. Ścieżki wskazane w AGENTS.md muszą istnieć
for p in ${AGENTS_FILES[@]+"${AGENTS_FILES[@]}"}; do
  base="$(dirname "$p")"
  while IFS= read -r c; do
    [[ -z "$c" ]] && continue
    ref_exists "$c" "$base" || FAILS+=("$(rel "$p"): wskazana ścieżka nie istnieje: $c")
  done < <(candidates "$p")
done

# 3. CLAUDE.md zawiera wyłącznie @AGENTS.md
CLAUDE_FILES=()
while IFS= read -r f; do CLAUDE_FILES+=("$f"); done < <(find_files CLAUDE.md)
if [[ ! -f "$ROOT/CLAUDE.md" && ! -f "$ROOT/.claude/CLAUDE.md" ]]; then
  WARNS+=("Brak CLAUDE.md w katalogu repo (Claude Code może nie wczytać AGENTS.md).")
fi
for p in ${CLAUDE_FILES[@]+"${CLAUDE_FILES[@]}"}; do
  content="$(tr -d '\r' < "$p" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//' | grep -v '^$')"
  [[ "$content" == "@AGENTS.md" ]] || FAILS+=("$(rel "$p"): powinien zawierać wyłącznie linię '@AGENTS.md'.")
done

# 4. Lessons: indeks i inbox
LESSONS_DIR="$ROOT/.ai/lessons"
INDEX="$LESSONS_DIR/README.md"
if [[ -d "$LESSONS_DIR" ]]; then
  if [[ ! -f "$INDEX" ]]; then
    WARNS+=(".ai/lessons/README.md: brak indeksu lessons.")
  else
    while IFS= read -r link; do
      [[ -z "$link" || "$link" == *"://"* ]] && continue
      [[ -e "$LESSONS_DIR/$link" ]] || FAILS+=(".ai/lessons/README.md: link do nieistniejącego pliku: $link")
    done < <(grep -oE '\]\([^) #]+' "$INDEX" | sed -E 's/^\]\(//')
    for f in "$LESSONS_DIR"/*.md; do
      [[ -e "$f" ]] || continue
      name="$(basename "$f")"
      [[ "$name" == "README.md" || "$name" == "inbox.md" ]] && continue
      grep -qF "($name)" "$INDEX" || WARNS+=(".ai/lessons/$name: plik nie jest wpisany do indeksu README.md.")
    done
  fi
  if [[ -f "$LESSONS_DIR/inbox.md" ]]; then
    n=$(grep -c '^### ' "$LESSONS_DIR/inbox.md")
    (( n > INBOX_WARN_ENTRIES )) && WARNS+=(".ai/lessons/inbox.md: $n wpisów — czas przenieść powtarzające się do lessons i usunąć resztę.")
  fi
fi

# --- Wynik ------------------------------------------------------------------
for w in ${WARNS[@]+"${WARNS[@]}"}; do echo "WARN  $w"; done
for f in ${FAILS[@]+"${FAILS[@]}"}; do echo "FAIL  $f"; done
echo
echo "check-agents: ${#AGENTS_FILES[@]} plików AGENTS.md, ${#CLAUDE_FILES[@]} CLAUDE.md, ${#WARNS[@]} ostrzeżeń, ${#FAILS[@]} błędów."
(( ${#FAILS[@]} == 0 ))
