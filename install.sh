#!/usr/bin/env bash
# install.sh — instaluje lub aktualizuje skille cava-* w repozytorium projektu.
# Uruchomienie z katalogu głównego repozytorium PROJEKTU (nie tego repo), bez klonowania:
#   curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash -s -- v0.1.1
#   curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash -s -- v0.1.1 claude-code
# albo z lokalnej kopii:  bash <ścieżka>/install.sh [wersja] [harness ...]
# Bez wersji instaluje najnowszą (najwyższy tag vX.Y.Z) i przypina ją. Domyślne harnessy: claude-code, codex.
# Wymaga GitHub CLI (gh) 2.90 lub nowszego z poleceniem `gh skill` (preview).
#
# Nadpisuje wyłącznie katalogi skilli cava-* w .claude/skills (Claude Code) i .agents/skills
# (Codex, Copilot, Cursor, Gemini CLI i inne). Bramek, QA UI, testów ani AGENTS.md nie rusza.
# Nic nie commituje: przejrzyj `git diff` i zrób commit sam.
set -euo pipefail

REPO="${CAVA_REPO:-CavalornGothic/cava-software-factory}"
VERSION=""
if [ $# -gt 0 ] && [[ "$1" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
  VERSION="$1"
  shift
fi
AGENTS=("$@")
[ ${#AGENTS[@]} -eq 0 ] && AGENTS=(claude-code codex)

command -v gh >/dev/null || { echo "Brak GitHub CLI (gh). Zainstaluj gh 2.90 lub nowszy." >&2; exit 1; }
gh skill --help >/dev/null 2>&1 || { echo "Twoja wersja gh nie ma polecenia 'gh skill'. Zaktualizuj gh do 2.90 lub nowszego." >&2; exit 1; }
git rev-parse --show-toplevel >/dev/null 2>&1 || { echo "Uruchom skrypt w katalogu repozytorium projektu (git)." >&2; exit 1; }

if [ -z "$VERSION" ]; then
  # Najwyższy tag semver vX.Y.Z — wersja jest zawsze przypięta, także przy instalacji „najnowszej”.
  VERSION=$(gh api "repos/$REPO/tags" --paginate --jq '.[].name' | grep -E '^v[0-9]+\.[0-9]+\.[0-9]+$' | sort -V | tail -n 1 || true)
  [ -n "$VERSION" ] || { echo "Repozytorium $REPO nie ma tagów wersji vX.Y.Z." >&2; exit 1; }
  echo "Najnowsza wersja: $VERSION"
fi

for agent in "${AGENTS[@]}"; do
  echo "==> $agent: instalacja $REPO@$VERSION"
  gh skill install "$REPO" --all --agent "$agent" --scope project --pin "$VERSION" --force
done

echo
echo "Gotowe. Sprawdź zmiany przed commitem:"
echo "  git status --short -- .claude/skills .agents/skills"
echo "  git diff -- .claude/skills .agents/skills"
