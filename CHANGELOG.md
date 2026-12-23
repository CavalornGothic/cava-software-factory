# Historia zmian

Format: sekcja na wersję (najnowsza na górze), podział na „Zmiany łamiące”, „Nowe”, „Zmienione”, „Poprawione”. Wersje według [docs/kontrakty.md](docs/kontrakty.md) i zasad wydania w [AGENTS.md](AGENTS.md).

## v0.3.1 — 2026-12-23

### Poprawione

- `cava-next`: goły numer, który na GitHubie jest PR (np. PR sub-issue epika), był czytany jako issue i dawał „issue bez PR”. Teraz numer PR jest rozpoznawany (pole `pull_request` w `issues/<nr>`) i obsługiwany jak `-Pr`.
- `cava-next`: PR spoza 300 ostatnich (duże repo) nie były znajdowane, więc scalone sub-issues epika wyglądały na niezaczęte. Gdy PR nie ma na liście, skrypt szuka go po numerze issue w tytule i opisie.

## v0.3.0 — 2026-12-18

### Nowe

- `cava-review` na epiku: numer epika (albo `epic:<nr>`) przegląda po kolei wszystkie otwarte PR epika — sub-issues do `epic/*` i PR epika na końcu — które nie mają przeglądu dla aktualnego commita; każdy PR dostaje własny komentarz w kontrakcie, raport zbiorczy w tabeli. Drafty i PR przejrzane dla aktualnego sha są pomijane, więc ponowne wywołanie dokończy resztę.
- `cava-review` na zwykłym issue przegląda jego otwarty PR (gałąź `*issue-<nr>-*`).
- `cava-review`: wskazówki dla PR epika (sprawdzenie `APPROVE` sub-issues, integracja, cała specyfikacja).

## v0.2.0 — 2026-12-18

Komplet procesu z tablicy AI SDLC. Specyfikacja: [docs/specs/2026-12-18-komplet-procesu-ai-sdlc.md](docs/specs/2026-12-18-komplet-procesu-ai-sdlc.md). Przed v1.0.0 zmiany kontraktu wchodzą w wersji pomocniczej.

### Zmiany łamiące

- `cava-issue` nie wykonuje już kroków po scaleniu (status `Wdrożona`, zamknięcie issue, sprzątanie worktree i gałęzi) — przejęły je `cava-merge` i `cava-cleanup`. Wywołanie `cava-issue` na scalonym PR kończy się `NO_ACTION_NEEDED`.
- Karta trafia do kolumny QA dopiero po scaleniu (`cava-merge`); przy PR Ready `cava-issue` przesuwa ją do kolumny Review, jeśli istnieje.
- Nagłówek dziennika w PR ma czwarte pole — model: `🤖 cava-issue · <etap> · <sha> · <model>`; nowe etapy `Poprawki` i `Konflikty`.
- `cava-issue` na epiku bez flagi nadal kończy się `NOT_READY`; z `--epic` realizuje sub-issues i otwiera PR epika.

### Nowe

- `cava-spec-review` — przegląd specyfikacji przez inny model, rundy w `.ai/reviews/spec-<nazwa>`.
- `cava-review` — przegląd kodu na PR przez inny model, wynik `🤖 cava-review · APPROVE | CHANGES · <sha> · <model> · runda <n>`.
- `cava-merge` — squash merge uruchamiany wyłącznie przez człowieka (`disable-model-invocation`, `allow_implicit_invocation: false`) i kroki po scaleniu.
- `cava-resolve-conflicts` — scalenie gałęzi docelowej do PR, konflikty w zakresie issue, ponowna bramka.
- `cava-cleanup` — sprzątanie worktree i gałęzi tylko przy scalonym PR (tryb jednego PR i przegląd wszystkich).
- `cava-gate` — tryb setup bramki (`.ai/scripts/gate.ps1` + `gate.config.json`, schemat `cava-gate/1`) i uruchomienie ze statusem `cava-gate`.
- `cava-flow` — `cava-next` (następny krok bez LLM), runner `cava-flow.ps1` (kroki w świeżych procesach, scalanie do `epic/*`), hook `cava-guard` (PreToolUse).
- `cava-spec-writer --fix` — poprawki po przeglądzie; po zakończeniu status `Do review`.
- `cava-issue`: poprawki po `cava-review · CHANGES`, tryb `--epic`, konflikty według `cava-resolve-conflicts`.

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
