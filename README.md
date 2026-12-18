# Cava Software Factory

Skille `cava-*` dla agentów kodujących: proces wytwarzania oprogramowania od specyfikacji, przez przegląd innym modelem, issue i implementację w TDD, po scalenie przez człowieka i sprzątanie. Skille są w formacie otwartej specyfikacji [Agent Skills](https://agentskills.io/specification), więc działają w Claude Code, Codex, GitHub Copilot, Cursor, Gemini CLI i innych harnessach.

Całość (skille, dokumentacja, komunikaty skryptów) jest po polsku.

## Skille

| Skill | Co robi |
|---|---|
| `cava-initial` | Przygotowuje repozytorium do pracy z agentami: `AGENTS.md`, `CLAUDE.md`, `.ai/` (dzienniki, lessons, check-agents), `docs/specs`, `docs/decisions`. |
| `cava-spec-writer` | Pisze specyfikację funkcji lub zmiany z dowolnego źródła (issue, notatka, transkrypcja, opis); `--fix` — poprawki po przeglądzie. |
| `cava-spec-review` | Przegląd specyfikacji przez inny model niż autor; wynik w `.ai/reviews/`. |
| `cava-issue-push` | Wypycha specyfikację na GitHuba: jedno issue albo epik z sub-issues na kanbanie GitHub Projects. |
| `cava-issue` | Realizuje GitHub Issue: worktree, plan, draft PR jako dziennik, TDD (RED → GREEN), bramka, PR gotowy do przeglądu; poprawki po przeglądzie; `--epic` — kolejne sub-issues i PR epika. |
| `cava-gate` | Bramka projektu (build, testy, pokrycie, integracja, format, check-agents): setup w nowym repo i uruchomienie ze statusem `cava-gate`. |
| `cava-review` | Przegląd kodu otwartego PR przez inny model niż autor; wynik `APPROVE`/`CHANGES` w komentarzu PR. Na numerze epika — wszystkie otwarte PR epika po kolei. |
| `cava-resolve-conflicts` | Konflikt PR z gałęzią docelową: scalenie, konflikty w zakresie issue, ponowna bramka. |
| `cava-merge` | **Uruchamia tylko człowiek.** Squash merge po bramce i przeglądzie, specyfikacja `Wdrożona`, issue zamknięte, karta do QA, sprzątanie. |
| `cava-cleanup` | Usuwa worktree i gałęzie scalonych PR; resztę tylko raportuje. |
| `cava-flow` | `cava-next` (następny krok bez LLM), runner uruchamiający kroki w świeżych procesach właściwych modeli, hook `cava-guard`. |
| `cava-ui-qa` | QA UI aplikacji .NET w przeglądarce: setup efemerycznego środowiska (app-up/app-down) i weryfikacja zmiany według kryteriów akceptacji. |

Proces (specyfikacja → przegląd → issue → implementacja → bramka → przegląd kodu → scalenie przez człowieka → sprzątanie) i plan zmian: [docs/proces.md](docs/proces.md).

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
