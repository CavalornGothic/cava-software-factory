# Proces docelowy i stan prac

## Proces

```mermaid
flowchart LR
    SW["/cava-spec-writer<br/>model piszący"] --> SR["/cava-spec-review<br/>inny model"]
    SR -. poprawki: model piszący .-> SW
    SR --> SP["/cava-spec-push<br/>issue albo epik"]
    SP --> CI["/cava-issue<br/>pojedyncze issue albo epik"]
    CI -. etap bramki .-> G["/cava-gate"]
    G -. zmiana UI .-> Q["/cava-ui-qa"]
    CI --> R["/cava-review<br/>inny model"]
    R -. poprawki: model implementujący .-> CI
    R --> M["/cava-merge<br/>uruchamia tylko człowiek"]
    M -. konflikt .-> K["/cava-resolve-conflicts"]
    K -. ponowna bramka .-> G
    M --> C["/cava-cleanup"]
```

| Krok | Skill | Uruchamia | Opis |
|---|---|---|---|
| 1 | `cava-spec-writer` | agent | Specyfikacja z dowolnego źródła. |
| 2 | `cava-spec-review` | agent, inny model niż autor | Przegląd specyfikacji; poprawki wprowadza model piszący. Status `Zatwierdzona` nadaje człowiek. |
| 3 | `cava-spec-push` | agent | Issue albo epik z sub-issues; każde issue zaczyna się linią `Spec:` (i `Faza:`). |
| 4 | `cava-issue` | agent | Implementacja; dla epika — kolejne sub-issues. Kanban: In progress na starcie. |
| 4a | `cava-gate` | wywoływany z `cava-issue` i po konfliktach | Bramka projektu (build, testy, pokrycie, integracja, format, check-agents), status `cava-gate`. Tryb setup tworzy bramkę w nowym projekcie. |
| 4b | `cava-ui-qa` | wywoływany z bramki przy zmianie UI | Setup raz na projekt, QA według kryteriów akceptacji. |
| 5 | `cava-review` | agent, inny model niż autor | Przegląd kodu na otwartym PR; poprawki wprowadza model implementujący. |
| 6 | `cava-merge` | **wyłącznie człowiek** | Squash merge, specyfikacja `Wdrożona`, karta do QA (dopiero po scaleniu). |
| 6a | `cava-resolve-conflicts` | `cava-merge` albo człowiek | Scalenie gałęzi docelowej do gałęzi PR, konflikty w zakresie issue, ponowna bramka. |
| 7 | `cava-cleanup` | `cava-merge` albo człowiek | Sprzątanie worktree i gałęzi. |

Na każdym etapie działają też: dziennik zadania (`.ai/runs/`), wnioski (`.ai/lessons/inbox.md`) i `cava-initial` przy przygotowaniu nowego projektu.

## Decyzje

- PR do gałęzi bazowej (`master`/`main`) scala zawsze człowiek, przez `cava-merge`. Skill ma blokadę wywołania przez model: w Claude Code `disable-model-invocation: true`, w Codex `policy.allow_implicit_invocation: false` w `agents/openai.yaml`, plus zasada w treści skilla.
- PR sub-issue do gałęzi `epic/*` scala **runner** `cava-flow`, gdy spełnione są oba warunki: zielony status `cava-gate` dla ostatniego commita i wynik `cava-review · APPROVE` od innego modelu niż autor, dla tego samego commita. Scalenie wykonuje skrypt runnera, nie model.
- Karta trafia do kolumny QA dopiero po scaleniu (w `cava-merge`), nie po oznaczeniu PR jako gotowego.
- Poprawki po przeglądzie wprowadza model, który wykonał pracę: kod — model implementujący, specyfikację — model piszący.
- Przegląd robi inny model niż autor. Konkretne modele nie są wpisane w skille — skill przeglądu rozpoznaje autora po nagłówkach komentarzy w PR.
- `cava-cleanup` ma dwa tryby: z `cava-merge` sprząta tylko worktree tego PR; uruchomiony ręcznie bez argumentu przegląda wszystkie worktree w `.cava-worktrees/<repo>`. Rozpoznaje je po `.ai/worktree.json`, a gdy go brak (worktree spoza issue) — po gałęzi i jej PR. Usuwa worktree oraz lokalną i zdalną gałąź **tylko przy scalonym PR**. Bez `--force`. Zostawia i tylko raportuje: zmiany niezacommitowane lub niewypchnięte, PR otwarty, PR zamknięty bez scalenia, brak PR.
- Bramka i QA UI są częścią procesu; ogólne są skille, a konkretna bramka i konfiguracja QA UI powstają w każdym projekcie.

## Automatyzacja

Żeby nie wpisywać skilli po kolei:

| Element | Co robi |
|---|---|
| `cava-next` | Skrypt bez LLM (tylko odczyt przez `gh`): z kontraktów w [kontrakty.md](kontrakty.md) ustala następny krok i rolę (autor albo recenzent) albo STOP dla człowieka. |
| `cava-flow` | Runner: w pętli pyta `cava-next` i uruchamia krok w świeżym procesie właściwego harnessu (`claude -p`, `codex exec`; przypisanie modeli do ról w `.ai/agentic.config.json`). Kończy na STOP, `BLOCKED`/`NOT_READY` albo po 3 rundach przeglądu bez akceptacji — z podsumowaniem w PR. Epik: sub-issues po kolei, każde w świeżym kontekście; scalanie do `epic/*` według decyzji wyżej. Stan żyje tylko w GitHubie i repo, więc przerwany runner wznawia ta sama komenda. |
| `/cava-flow` | Skill do sesji interaktywnej: wywołuje `cava-next` i proponuje następny krok. |
| Hooki `PreToolUse` | Claude Code i Codex: model nie może wywołać `gh pr merge`, `--force`, `--admin`, push na gałąź bazową (poza zmianami specyfikacji według kontraktu) ani `git add -A` / `git add .`. |

Punkty STOP dla człowieka: zatwierdzenie specyfikacji (`Zatwierdzona`), scalenie PR do gałęzi bazowej (`/cava-merge`), blokady i wyczerpany limit rund przeglądu.

Wynik przeglądu jest kontraktem w komentarzu PR (`🤖 cava-review · APPROVE | CHANGES · <sha>`), a nie recenzją GitHuba — oba modele działają z tego samego konta, a autor nie może zatwierdzić własnego PR.

Na później: obserwowanie kanbanu (karta w kolumnie startowej uruchamia runner). Bez GitHub Actions — bramka potrzebuje lokalnego Dockera.

## Stan prac

| Skill | Stan |
|---|---|
| `cava-initial`, `cava-spec-writer`, `cava-ui-qa` | jest (v0.1.0) |
| `cava-issue` | jest (v0.1.0); do zmiany: bez kroków po scaleniu (przechodzą do `cava-merge` i `cava-cleanup`), karta do QA dopiero po scaleniu, tryb epica z kolejnymi sub-issues |
| `cava-spec-push` | jest jako `cava-issue-push` (v0.1.0); do zmiany nazwy |
| `cava-spec-review`, `cava-review`, `cava-merge`, `cava-resolve-conflicts`, `cava-cleanup`, `cava-gate` | do napisania — każdy zaczyna się od specyfikacji w `docs/specs/` |
| `cava-next`, `cava-flow` (runner i skill), hooki | do napisania |

## Kolejność prac

1. **v0.1.0** — przeniesienie istniejących skilli 1:1, instalacja przez `gh skill` w projektach.
2. Specyfikacje nowych i zmienianych skilli w `docs/specs/`.
3. `cava-merge` i `cava-cleanup` razem z odchudzeniem `cava-issue` (zastępują jego kroki po scaleniu).
4. `cava-review`, `cava-spec-review`, `cava-resolve-conflicts`.
5. `cava-next`, `cava-flow` i hooki (wymagają kontraktu wyniku `cava-review`).
6. `cava-gate` (tryb setup bramki w nowym projekcie), uogólnienie ustawień projektu w `.ai/agentic.config.json` i jego schemat.
7. **v1.0.0** — zmiana nazwy `cava-issue-push` → `cava-spec-push`, komplet procesu.
