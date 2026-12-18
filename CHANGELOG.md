# Historia zmian

Format: sekcja na wersję (najnowsza na górze), podział na „Zmiany łamiące”, „Nowe”, „Zmienione”, „Poprawione”. Wersje według [docs/kontrakty.md](docs/kontrakty.md) i zasad wydania w [AGENTS.md](AGENTS.md).

## v0.1.1 — 2026-12-18

### Nowe

- Instalacja jednym poleceniem prosto z GitHuba, bez klonowania: `irm …/install.ps1 | iex` (PowerShell 7 i 5.1) oraz `curl -fsSL …/install.sh | bash`.
- Wersja w `install.ps1` / `install.sh` jest opcjonalna — bez niej skrypt wybiera najwyższy tag `vX.Y.Z` i przypina go.

## v0.1.0 — 2026-12-18

Przeniesienie istniejących skilli do osobnego repozytorium, bez zmiany ich procedur.

### Nowe

- Skille `cava-initial`, `cava-spec-writer`, `cava-issue-push`, `cava-issue`, `cava-ui-qa`.
- Instalacja w projektach przez `gh skill install` oraz skrypty `install.ps1` / `install.sh`.
- `shared/` ze wspólnym skryptem `set-project-status.sh` i kontrola repo `tools/build.ps1`.
- Dokumentacja: instalacja, kontrakty między skillami, docelowy proces.

### Poprawione

- `cava-issue/agents/openai.yaml` (Codex) i `cava-issue/assets/copilot/cava-issue.prompt.md` (Copilot) kazały scalać PR od razu po bramce, sprzecznie z `SKILL.md`. Teraz: PR gotowy (Ready), squash merge robi człowiek.
- Opisy `cava-initial` i `cava-spec-writer` w całości po polsku.
- Opis `cava-issue` skrócony do 913 znaków — specyfikacja Agent Skills dopuszcza najwyżej 1024 (było 1079). Treść skilla bez zmian.
- Pole `license: MIT` we frontmatterze wszystkich skilli.
- Przykłady w `cava-issue/references/worktree.md` i `cava-ui-qa/references/database.md` z ogólnymi nazwami projektu.
