#!/usr/bin/env bash
# install.sh — instaluje lub aktualizuje skille cava-* w repozytorium projektu.
# Uruchomienie z katalogu głównego repozytorium PROJEKTU (nie tego repo):
#   bash <ścieżka>/install.sh v0.1.0                  # Claude Code i Codex
#   bash <ścieżka>/install.sh v0.1.0 claude-code      # wybrane harnessy
# Wymaga GitHub CLI (gh) 2.90 lub nowszego z poleceniem `gh skill` (preview).
#
# Nadpisuje wyłącznie katalogi skilli cava-* w .claude/skills (Claude Code) i .agents/skills
# (Codex, Copilot, Cursor, Gemini CLI i inne). Bramek, QA UI, testów ani AGENTS.md nie rusza.
# Nic nie commituje: przejrzyj `git diff` i zrób commit sam.
set -euo pipefail

REPO="${CAVA_REPO:-CavalornGothic/cava-software-factory}"
VERSION="${1:-}"
if [ -z "$VERSION" ]; then
  echo "Użycie: install.sh <wersja, np. v0.1.0> [harness ...]" >&2
  exit 2
fi
shift
AGENTS=("$@")
[ ${#AGENTS[@]} -eq 0 ] && AGENTS=(claude-code codex)

command -v gh >/dev/null || { echo "Brak GitHub CLI (gh). Zainstaluj gh 2.90 lub nowszy." >&2; exit 1; }
gh skill --help >/dev/null 2>&1 || { echo "Twoja wersja gh nie ma polecenia 'gh skill'. Zaktualizuj gh do 2.90 lub nowszego." >&2; exit 1; }
git rev-parse --show-toplevel >/dev/null 2>&1 || { echo "Uruchom skrypt w katalogu repozytorium projektu (git)." >&2; exit 1; }

for agent in "${AGENTS[@]}"; do
  echo "==> $agent: instalacja $REPO@$VERSION"
  gh skill install "$REPO" --all --agent "$agent" --scope project --pin "$VERSION" --force
done

echo
echo "Gotowe. Sprawdź zmiany przed commitem:"
echo "  git status --short -- .claude/skills .agents/skills"
echo "  git diff -- .claude/skills .agents/skills"
