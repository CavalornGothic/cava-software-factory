# Cava Software Factory

Skille `cava-*` dla agentów kodujących: proces wytwarzania oprogramowania od specyfikacji, przez issue i implementację w TDD, po PR gotowy do scalenia przez człowieka. Skille są w formacie otwartej specyfikacji [Agent Skills](https://agentskills.io/specification), więc działają w Claude Code, Codex, GitHub Copilot, Cursor, Gemini CLI i innych harnessach.

Całość (skille, dokumentacja, komunikaty skryptów) jest po polsku.

## Skille

| Skill | Co robi |
|---|---|
| `cava-initial` | Przygotowuje repozytorium do pracy z agentami: `AGENTS.md`, `CLAUDE.md`, `.ai/` (dzienniki, lessons, check-agents), `docs/specs`, `docs/decisions`. |
| `cava-spec-writer` | Pisze specyfikację funkcji lub zmiany z dowolnego źródła (issue, notatka, transkrypcja, opis). |
| `cava-issue-push` | Wypycha specyfikację na GitHuba: jedno issue albo epik z sub-issues na kanbanie GitHub Projects. |
| `cava-issue` | Realizuje GitHub Issue: worktree, plan, draft PR jako dziennik, TDD (RED → GREEN), bramka, PR gotowy do squash merge przez człowieka. |
| `cava-ui-qa` | QA UI aplikacji .NET w przeglądarce: setup efemerycznego środowiska (app-up/app-down) i weryfikacja zmiany według kryteriów akceptacji. |

Docelowy proces i plan zmian: [docs/proces.md](docs/proces.md).

## Instalacja w projekcie

W katalogu głównym repozytorium projektu, bez klonowania tego repo (wymaga GitHub CLI 2.90+):

```powershell
# PowerShell — najnowsza wersja
irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1 | iex
```

```bash
# bash — najnowsza wersja
curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash
```

Skrypt instaluje skille dla Claude Code (`.claude/skills`) i Codex (`.agents/skills`, czytany też przez Copilot, Cursor i Gemini CLI), zawsze z przypiętą wersją. Bramek, testów ani `AGENTS.md` projektu nie rusza i niczego nie commituje.

Szczegóły, inne środowiska, aktualizacja i migracja z ręcznych kopii: [docs/instalacja.md](docs/instalacja.md).

## Dokumentacja

- [docs/instalacja.md](docs/instalacja.md) — instalacja i aktualizacja w różnych środowiskach,
- [docs/kontrakty.md](docs/kontrakty.md) — na czym skille polegają między sobą (zmiana kontraktu = nowa wersja główna),
- [docs/proces.md](docs/proces.md) — docelowy proces i stan prac,
- [docs/specs/](docs/specs/README.md) — specyfikacje skilli,
- [CHANGELOG.md](CHANGELOG.md) — historia wydań.

## Licencja

[MIT](LICENSE)
