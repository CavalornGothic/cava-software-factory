# Kontrakty między skillami

Skille nie wywołują się bezpośrednio — przekazują sobie pracę przez pliki w repozytorium projektu, GitHuba i konwencje nazw. Ten dokument zbiera te konwencje w jednym miejscu. **Zmiana kontraktu jest zmianą łamiącą**: aktualizacja tego pliku, wpis w `CHANGELOG.md` („Zmiany łamiące”) i nowa wersja główna.

Stan: wersja v0.2.0 (komplet procesu: przegląd, scalenie, sprzątanie, bramka, runner). Szczegóły — w plikach skilli wskazanych w kolumnie „Źródło”.

## Specyfikacje

| Element | Kontrakt | Tworzy | Czyta | Źródło |
|---|---|---|---|---|
| Ścieżka | `docs/specs/<moduł>/YYYY-MM-DD-<slug>.md` + wiersz w `docs/specs/<moduł>/README.md` | `cava-spec-writer` | `cava-spec-review`, `cava-issue-push`, `cava-issue`, `cava-merge`, `cava-next` | `cava-spec-writer/SKILL.md` |
| Status | `Szkic` → `Do review` → `Zatwierdzona` → `W implementacji` → `Wdrożona`; albo `Odrzucona`. Status w metadanych specyfikacji i w indeksie modułu | `cava-spec-writer` (Szkic, Do review), człowiek (Zatwierdzona), `cava-issue` (W implementacji), `cava-merge` (Wdrożona) | wszystkie | `cava-spec-writer/references/spec-template.md` |
| Identyfikatory | `US-01`, `BR-01`, `AC-01`, `EC-01`, `NFR-01`, `D1`, `A1`, `R1`, `Q1`, `U1`; fazy planu: `### Faza N: <nazwa>` | `cava-spec-writer` | `cava-issue-push` (fazy), `cava-issue` (AC w testach) | `cava-spec-writer/SKILL.md` |
| Relacje | `Extends` / `Supersedes`; wdrożonej specyfikacji nie poprawiamy — piszemy nową | `cava-spec-writer` | `cava-issue` | `cava-spec-writer/SKILL.md` |
| Przegląd | plik `.ai/reviews/spec-<nazwa pliku specyfikacji>`; runda: pierwsza linia `🤖 cava-spec-review · <APPROVE\|CHANGES> · runda <n> · <skrót> · <model>`; odpowiedź autora: `🤖 cava-spec-writer · Poprawki · runda <n> · <skrót> · <model>`; skrót = 12 znaków SHA-256 treści z końcami linii LF | `cava-spec-review`, `cava-spec-writer --fix` | `cava-next` | `cava-spec-review/references/runda.md` |

## Issue i epiki

| Element | Kontrakt | Tworzy | Czyta | Źródło |
|---|---|---|---|---|
| Linia specyfikacji | w pierwszych 10 niepustych liniach treści issue: `Spec: <ścieżka>` (także `Specyfikacja:` / `Specification:`) | `cava-issue-push` | `cava-issue` | `cava-issue/SKILL.md`, etap 1 |
| Faza | `Faza: <n>` / `2, 3` / `2-3` — ogranicza zakres do faz planu | `cava-issue-push` | `cava-issue` | jw. |
| Epik | sub-issues podpięte przez API GitHuba (nie tylko lista w treści); gałąź `epic/<nr-epika>-<slug>` z gałęzi bazowej | `cava-issue-push` (albo `cava-issue --epic`, gdy jej brak) | `cava-issue`, `cava-next` | `cava-issue-push/references/github-api.md` |
| Zajęcie issue | assignee `@me` + komentarz `🤖 cava-issue: claim issue #<nr> (…)`; zwolnienie: komentarz `🤖 cava-issue: <status> #<nr>` | `cava-issue` | `cava-issue` (cudze zajęcie → BLOCKED) | `cava-issue/SKILL.md` |
| Etykiety | skille nie nadają ani nie zmieniają etykiet; `cava-issue` je czyta (typ, moduł, sygnały stopu) | człowiek | `cava-issue` | jw. |

## Gałęzie, worktree, PR

| Element | Kontrakt | Źródło |
|---|---|---|
| Gałąź issue | `<typ>/issue-<nr>-<slug>`, typ: `fix`, `feat`, `chore`, `refactor`, `docs`; slug ASCII, maks. 40 znaków | `cava-issue/SKILL.md`, etap 1 |
| Worktree | `<katalog nadrzędny repo>/.cava-worktrees/<repo>/issue-<nr>` (PR epika: `epic-<nr>`); usuwa wyłącznie `cava-cleanup` | `cava-issue/references/worktree.md` |
| Metadane worktree | `.ai/worktree.json`, `"schema": "cava-worktree/1"`, wykluczony z gita przez `info/exclude`; pola: issue, gałąź, target, tryb, spec, PR, stan PR, status, wynik | `cava-issue/references/worktree.md` |
| Draft PR jako dziennik | komentarz po każdym commicie, nagłówek `🤖 cava-issue · <Plan \| RED \| GREEN \| Bramka \| Publikacja \| Poprawki \| Konflikty \| Blokada> · <sha> · <model>` — model jest kontraktem (rozpoznanie autora) | `cava-issue/references/pr-dziennik.md` |
| PR gotowy | Ready, zielony status `cava-gate` dla ostatniego commita, `mergeable` | `cava-issue/SKILL.md`, etap 6 |
| Wynik przeglądu kodu | komentarz w PR, pierwsza linia `🤖 cava-review · <APPROVE\|CHANGES> · <pełny sha> · <model> · runda <n>`; uwagi `R<n>-<k>`; nie recenzja GitHuba (jedno konto dla obu modeli) | `cava-review/references/komentarz.md` |
| Scalenie | squash z `--match-head-commit`, tylko przy zielonym `cava-gate` i `APPROVE` innego modelu dla tego samego sha; do gałęzi bazowej — **człowiek** przez `cava-merge`; sub-issue do `epic/*` — runner `cava-flow` (skrypt, nie model) albo człowiek | `cava-merge/SKILL.md`, `cava-flow/SKILL.md` |
| Po scaleniu | `cava-merge`: specyfikacja `Wdrożona`, issue zamknięte (epik: z sub-issues), karta do QA, `cava-cleanup <pr>`; runner po scaleniu do `epic/*`: tylko `cava-cleanup <pr>` | `cava-merge/references/po-scaleniu.md` |
| Kanban | In progress — start `cava-issue`; Review (gdy kolumna istnieje) — PR Ready; QA — `cava-merge` po scaleniu do gałęzi bazowej | `cava-issue/references/kanban.md` |

## Bramka i QA UI

| Element | Kontrakt | Źródło |
|---|---|---|
| Skrypt bramki | `.ai/scripts/gate.ps1` (parametry `-Steps`, `-PublishStatus`, `-Target`) + `.ai/scripts/gate.config.json` (`"schema": "cava-gate/1"`); gdy istnieje — skille uruchamiają tylko jego | `cava-gate/SKILL.md` |
| Status commita | kontekst `cava-gate`: `success` (PASS), `failure` (FAIL), `error` (INCOMPLETE); ustawiany tylko z `-PublishStatus` na czystym, wypchniętym drzewie | jw. |
| Raport | `.ai/gate/last-run.md`; wynik kroku: `PASS` / `FAIL` / `NOT_RUN` + przyczyna (`NOT_RUN` nigdy nie jest `PASS`) | jw. |
| QA UI | `.ai/ui-qa/config.json`, `.ai/ui-qa/README.md`, `.ai/scripts/app-up.ps1` / `app-down.ps1`; wiersz `ui-qa` w tabeli bramki | `cava-ui-qa/SKILL.md` |

## Pliki projektu czytane przez skille

| Plik | Rola |
|---|---|
| `AGENTS.md` (główny i modułów) | komendy, konwencje, granice, routing; przy konflikcie z skillem wygrywa projekt |
| `.ai/agentic.config.json` | `project`: kanban GitHub Projects (`owner`, `number`, `statusField`, `statuses.claim`, `statuses.prOpened`); `validation`: polecenia bramki, gdy projekt nie ma skryptu bramki; `flow`: role, modele i komendy harnessów runnera (`cava-flow/references/konfiguracja.md`) |
| `CODE_REVIEW.md` | lista kontrolna przeglądu |
| `.ai/runs/YYYY-MM-DD-<slug>.md` | dziennik zadania, wpis przy każdym commicie |
| `.ai/lessons/README.md`, `.ai/lessons/inbox.md` | indeks wniosków; nowe wnioski tylko do inboxa |

## Automatyzacja

| Element | Kontrakt | Źródło |
|---|---|---|
| Wynik `cava-next` | jedna linia JSON: `action` (`RUN`, `MERGE_EPIC`, `STOP`, `DONE`, `ERROR`), `skill`, `args`, `role` (`author`, `reviewer`, `human`, `runner`), `reason` + kontekst (`issue`, `epic`, `pr`, `sha`, `spec`) | `cava-flow/scripts/cava-next.ps1` |
| Zmienne środowiskowe kroku | `CAVA_ROLE` (`author`/`reviewer`), `CAVA_MODEL` (identyfikator modelu do nagłówków), `CAVA_FLOW=1` (proces runnera — hook zamienia `ask` na `deny`) | `cava-flow/SKILL.md` |
| STOP runnera | komentarz w PR `🤖 cava-flow · STOP` z powodem | jw. |
| Hook | `cava-guard.ps1` (PreToolUse, Bash/PowerShell): `deny` — force push, `--admin`, `git add -A`/`--all`/`.`; `ask` — `gh pr merge`, push na gałąź bazową | `cava-flow/references/konfiguracja.md` |
