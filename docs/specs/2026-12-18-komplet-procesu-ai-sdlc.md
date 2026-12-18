# Komplet procesu AI SDLC: przegląd, scalanie, sprzątanie, bramka i runner

## 0. Metadane

| Pole | Wartość |
|---|---|
| Status | Do review |
| Data | 2026-12-18 |
| Autor | właściciel repozytorium + agent |
| Źródła | Z1: tablica procesu AI SDLC (Miro), Z2: [docs/proces.md](../proces.md), Z3: [docs/kontrakty.md](../kontrakty.md), Z4: istniejące skille v0.1.1 |
| Powiązania | Extends: kontrakty v0.1.0 |
| Moduł | proces |
| Dotyka modułów | `cava-issue`, `cava-spec-writer`, dokumentacja |
| Typ zmiany | Nowa funkcja + zmiana istniejącej |
| Tryb powstania | Autonomiczny |

## 1. TL;DR

Domykamy proces z tablicy: specyfikacja → przegląd specyfikacji innym modelem → issue/epik → implementacja → bramka (i QA UI) → przegląd kodu innym modelem → scalenie przez człowieka → sprzątanie. Powstaje sześć skilli procesu (`cava-spec-review`, `cava-review`, `cava-merge`, `cava-resolve-conflicts`, `cava-cleanup`, `cava-gate`) i skill automatyzacji `cava-flow` ze skryptem `cava-next` (następny krok bez LLM), runnerem i hookiem ochronnym. `cava-issue` traci kroki po scaleniu, zyskuje obsługę poprawek po przeglądzie i tryb `--epic`. Całość opiera się na kontraktach w GitHubie i w repo, więc każdy krok może wykonać inny proces i inny model.

## 2. Opis (kontekst i problem)

Dziś (v0.1.1) istnieją `cava-spec-writer`, `cava-issue-push`, `cava-issue`, `cava-ui-qa` i `cava-initial` [Z4]. Przegląd specyfikacji i kodu, scalanie, rozwiązywanie konfliktów i sprzątanie robi człowiek ręcznie albo `cava-issue` przy ponownym wywołaniu [Z2]. Bramka istnieje tylko jako skrypt w repo projektu, bez skilla, który go zakłada [Z1]. Nie ma sposobu, żeby proces szedł sam od issue do PR gotowego do scalenia — człowiek wpisuje każdy skill po kolei [Z2].

## 3. Cel i miary sukcesu

**Cel:** człowiek wchodzi do procesu tylko w trzech miejscach: zatwierdzenie specyfikacji, scalenie PR do gałęzi bazowej, blokady [Z2].

| Miara | Wartość docelowa | Jak zmierzymy | Źródło |
|---|---|---|---|
| Kroki procesu z tablicy bez skilla | 0 | tabela „Stan prac” w `docs/proces.md` | [Z1] |
| Ręczne wywołania skilli między zatwierdzeniem specyfikacji a STOP dla człowieka | 1 (`cava-flow`) | próbne przejście na repo testowym | [Z2] |

## 4. Zakres i poza zakresem

### W zakresie
- Skille `cava-spec-review`, `cava-review`, `cava-merge`, `cava-resolve-conflicts`, `cava-cleanup`, `cava-gate` [Z1].
- Skill `cava-flow` ze skryptami `cava-next.ps1`, `cava-flow.ps1` (runner), `cava-guard.ps1` (hook `PreToolUse`) [Z1, Z2].
- Zmiany w `cava-issue`: bez kroków po scaleniu, kanban QA dopiero po scaleniu, poprawki po przeglądzie, tryb `--epic`, model w nagłówku dziennika [Z1, Z2].
- Zmiana w `cava-spec-writer`: status `Do review` po zakończeniu i tryb `--fix` (poprawki po przeglądzie) [Z1].
- Aktualizacja `docs/kontrakty.md`, `docs/proces.md`, `README.md`, `CHANGELOG.md`.

### Poza zakresem
- Zmiana nazwy `cava-issue-push` → `cava-spec-push` — tablica nadal używa nazwy `cava-issue-push`; zmiana nazwy zostaje na v1.0.0 [Z1, Z2].
- Obserwowanie kanbanu (karta w kolumnie startowej uruchamia runner) i GitHub Actions [Z2].
- Schemat JSON całego `.ai/agentic.config.json` — opisujemy tylko nowe sekcje `flow` i `models`.

## 6. Aktorzy

| Aktor | Rola |
|---|---|
| Człowiek (właściciel projektu) | zatwierdza specyfikację, scala PR do gałęzi bazowej (`/cava-merge`), zdejmuje blokady |
| Model piszący / implementujący (autor) | `cava-spec-writer`, `cava-issue-push`, `cava-issue`, `cava-resolve-conflicts`, `cava-cleanup`; na tablicy: Claude |
| Model recenzujący (recenzent) | `cava-spec-review`, `cava-review` — zawsze inny model niż autor; na tablicy: Codex |
| Runner `cava-flow.ps1` | uruchamia kroki w świeżych procesach, scala sub-issue do `epic/*` |

## 7. User stories

- **US-01** Jako właściciel chcę, żeby specyfikację przejrzał inny model niż ten, który ją napisał, a poprawki wprowadził autor, żeby błędy wyłapać przed implementacją. [Z1]
- **US-02** Jako właściciel chcę przeglądu kodu na PR przez inny model z wynikiem, który da się odczytać maszynowo, żeby runner wiedział, czy iść dalej. [Z1, Z2]
- **US-03** Jako właściciel chcę jedną komendą scalić gotowy PR i mieć zrobione wszystko po scaleniu: status specyfikacji, zamknięte issue, kartę w QA, posprzątany worktree. [Z1]
- **US-04** Jako autor chcę rozwiązać konflikt z gałęzią docelową bez wychodzenia poza zakres issue. [Z1]
- **US-05** Jako właściciel chcę sprzątać worktree i gałęzie bezpiecznie — tylko po scalonym PR. [Z1]
- **US-06** Jako właściciel chcę założyć bramkę w nowym projekcie skillem, a nie ręcznie. [Z1]
- **US-07** Jako właściciel chcę uruchomić proces raz i dostać STOP dopiero tam, gdzie potrzebna jest moja decyzja. [Z1, Z2]
- **US-08** Jako właściciel chcę, żeby model fizycznie nie mógł scalić PR do gałęzi bazowej ani użyć `--force`. [Z1]

## 9. Kryteria akceptacji

- **AC-01** GIVEN specyfikacja w statusie `Do review` WHEN recenzent uruchamia `cava-spec-review` THEN w `.ai/reviews/spec-<nazwa>.md` jest runda z nagłówkiem `🤖 cava-spec-review · APPROVE | CHANGES · runda <n> · <skrót> · <model>`, a treść specyfikacji jest niezmieniona. [Z1]
- **AC-02** GIVEN ostatnia runda `CHANGES` WHEN autor uruchamia `cava-spec-writer --fix` THEN każda uwaga ma odpowiedź (poprawione / odrzucone z powodem), a status wraca na `Do review`. [Z1]
- **AC-03** GIVEN autor przeglądu = autor kodu (ten sam model) WHEN `cava-review` THEN wynik `NOT_ALLOWED`, bez komentarza z werdyktem. [Z2]
- **AC-04** GIVEN otwarty PR WHEN `cava-review` kończy THEN w PR jest komentarz `🤖 cava-review · APPROVE | CHANGES · <sha> · <model> · runda <n>` dla aktualnego `headRefOid`. [Z2]
- **AC-05** GIVEN PR Ready z zielonym `cava-gate` i `cava-review · APPROVE` dla tego samego sha WHEN człowiek uruchamia `/cava-merge` THEN squash merge, specyfikacja `Wdrożona` (PR do gałęzi bazowej), issue zamknięte, karta w kolumnie QA, worktree tego PR usunięty. [Z1]
- **AC-06** GIVEN model próbuje wywołać `cava-merge` sam WHEN skill jest wywoływany niejawnie THEN harness go nie uruchamia (`disable-model-invocation`, `allow_implicit_invocation: false`), a hook wymaga potwierdzenia `gh pr merge` przez człowieka. [Z2]
- **AC-07** GIVEN konflikt poza zakresem issue WHEN `cava-resolve-conflicts` THEN scalenie przerwane (`git merge --abort`), komentarz Blokada, wynik `BLOCKED`. [Z1]
- **AC-08** GIVEN worktree z niezacommitowanymi zmianami albo PR otwarty WHEN `cava-cleanup` THEN worktree zostaje i jest w raporcie. [Z1]
- **AC-09** GIVEN projekt bez bramki WHEN `cava-gate --setup` THEN powstają `.ai/scripts/gate.ps1` i `.ai/scripts/gate.config.json`, a `gate.ps1 -PublishStatus` na czystym, wypchniętym drzewie ustawia status `cava-gate`. [Z1]
- **AC-10** GIVEN dowolny stan issue/PR WHEN `cava-next` THEN zwraca jeden JSON z krokiem, rolą i argumentami albo `STOP`/`DONE`/`MERGE_EPIC` z powodem, bez zmian w GitHubie i repo. [Z2]
- **AC-11** GIVEN PR sub-issue do `epic/*` z zielonym `cava-gate` i `APPROVE` innego modelu dla tego samego sha WHEN runner THEN runner (skrypt, nie model) scala squashem z `--match-head-commit`. [Z2]
- **AC-12** GIVEN 3 rundy `CHANGES` bez `APPROVE` WHEN runner THEN STOP z podsumowaniem w PR. [Z2]

## 10. Przypadki brzegowe

- **EC-01** Nowy commit po `APPROVE` (np. rozwiązanie konfliktu) → wynik przeglądu nie dotyczy nowego sha; potrzebny przegląd przyrostowy (`cava-review` sprawdza tylko zakres `<sha przeglądu>..HEAD`).
- **EC-02** Brak nagłówka dziennika z modelem (PR sprzed v0.2.0) → `cava-review` pyta o autora w trybie interaktywnym; w runnerze rolę autora zna runner (`CAVA_MODEL`).
- **EC-03** Runner przerwany w połowie → ta sama komenda wznawia, bo stan żyje w GitHubie i repo.
- **EC-04** Epik z sub-issue scalonym ręcznie poza runnerem → `cava-next` liczy je jak scalone.
- **EC-05** Worktree bez `.ai/worktree.json` → `cava-cleanup` rozpoznaje po gałęzi i jej PR.
- **EC-06** Projekt ma własny `gate.ps1` (sprzed skilla) → `cava-gate --setup` nie nadpisuje, sprawdza kontrakt i raportuje braki.

## 12. Projekt rozwiązania

### Kontrakty (nowe i zmienione)

| Element | Kontrakt | Tworzy | Czyta |
|---|---|---|---|
| Model | identyfikator modelu: `CAVA_MODEL` (ustawia runner) albo własna nazwa modelu z harnessu | wszystkie skille | `cava-review`, `cava-spec-review`, `cava-next` |
| Nagłówek dziennika | `🤖 cava-issue · <etap> · <sha> · <model>`; nowy etap `Poprawki` | `cava-issue` | `cava-review`, `cava-next` |
| Wynik przeglądu kodu | komentarz w PR, pierwsza linia `🤖 cava-review · <APPROVE\|CHANGES> · <sha> · <model> · runda <n>` | `cava-review` | `cava-issue`, `cava-merge`, `cava-next`, runner |
| Przegląd specyfikacji | plik `.ai/reviews/spec-<nazwa pliku specyfikacji>`; runda z nagłówkiem `🤖 cava-spec-review · <APPROVE\|CHANGES> · runda <n> · <sha256 specyfikacji, 12 znaków> · <model>` | `cava-spec-review` | `cava-spec-writer --fix`, `cava-next` |
| Odpowiedź autora specyfikacji | w tym samym pliku: `🤖 cava-spec-writer · Poprawki · runda <n> · <skrót po poprawkach> · <model>` | `cava-spec-writer` | `cava-spec-review`, `cava-next` |
| Konfiguracja bramki | `.ai/scripts/gate.config.json`, `"schema": "cava-gate/1"` | `cava-gate` | `gate.ps1` |
| Ustawienia runnera | `.ai/agentic.config.json` → `flow` (`roles.author`, `roles.reviewer`, `maxReviewRounds`) | człowiek / `cava-flow --setup` | `cava-flow.ps1` |
| Kanban | In progress — start `cava-issue`; Review (gdy kolumna istnieje) — PR Ready; QA — po scaleniu do gałęzi bazowej (`cava-merge`) | `cava-issue`, `cava-merge` | — |

### Maszyna stanów `cava-next`

Wejście: ścieżka specyfikacji, numer issue (także epika) albo `--pr <nr>`. Wyjście: JSON `{"action","skill","args","role","reason","target"}`; `action` ∈ `RUN`, `MERGE_EPIC`, `STOP`, `DONE`.

| Stan | Następny krok |
|---|---|
| Specyfikacja `Szkic` | STOP — dokończ specyfikację |
| `Do review`, brak rundy dla bieżącego skrótu | `cava-spec-review` (recenzent) |
| `Do review`, ostatnia runda `CHANGES` bez odpowiedzi | `cava-spec-writer --fix` (autor) |
| `Do review`, `APPROVE` dla bieżącego skrótu | STOP — człowiek zatwierdza |
| `Zatwierdzona` bez issue | STOP — `cava-issue-push` wymaga akceptacji planu przez człowieka |
| Issue bez PR | `cava-issue <nr>` (autor) |
| PR Draft | `cava-issue <nr>` (autor); ostatni wpis dziennika `Blokada` → STOP |
| PR Ready, `cava-gate` brak/nie `success` dla head | `cava-issue <nr>` (autor) |
| PR Ready, konflikt | `cava-resolve-conflicts <pr>` (autor) |
| PR Ready, brak przeglądu dla head | `cava-review <pr>` (recenzent) |
| Ostatni przegląd `CHANGES`, rund < limit | `cava-issue <nr>` (autor, poprawki) |
| Rund ≥ limit | STOP |
| `APPROVE` dla head, baza `epic/*` | `MERGE_EPIC` (runner) |
| `APPROVE` dla head, baza = gałąź bazowa | STOP — człowiek `/cava-merge` |
| Epik | pierwsze sub-issue (kolejność API), którego PR nie jest scalony do `epic/*`; wszystkie scalone i brak PR epika → `cava-issue <epik> --epic` (autor) |

### Hook `cava-guard.ps1`

`PreToolUse` dla narzędzia `Bash` (Claude Code): `deny` dla `--force`/`-f` przy `push`, `--admin`, `git add -A`/`--all`/`.`, `git push` na gałąź bazową bez potwierdzenia; `ask` dla `gh pr merge` (człowiek potwierdza w interfejsie; w `claude -p` oznacza odmowę). Runner scala do `epic/*` własnym wywołaniem `gh`, poza modelem.

## 13. Decyzje i założenia

- **D1** Wynik przeglądu kodu jest komentarzem w PR, nie recenzją GitHuba — oba modele działają z jednego konta [Z2].
- **D2** Przegląd specyfikacji trafia do pliku w `.ai/reviews/`, bo specyfikacja przed `cava-issue-push` nie ma issue ani PR. [A1]
- **D3** `gh pr merge` w hooku dostaje `ask`, nie `deny` — inaczej `cava-merge` uruchomiony przez człowieka nie mógłby scalić. W trybie bez interakcji `ask` działa jak odmowa. [A2]
- **D4** `cava-next`, runner i hook są w PowerShell 7 — projekty i tak potrzebują `pwsh` (bramka, QA UI). [A3]
- **D5** Wersja v0.2.0: zmiany kontraktu przed v1.0.0 idą w wersji pomocniczej z sekcją „Zmiany łamiące”. [A4]
- **D6** `cava-issue <epik> --epic` w jednej sesji realizuje sub-issues po kolei, ale czeka na scalenie poprzedniego do `epic/*` (przegląd robi inny model); pełna automatyzacja epika to runner. [A5]
- **A6** Komendy harnessów w runnerze są konfigurowalne; domyślne: `claude -p` (autor) i `codex exec` (recenzent).

## 15. Plan implementacji

### Faza 1: Skille procesu — realizuje US-01…US-06, AC-01…AC-09
`cava-spec-review`, `cava-review`, `cava-merge`, `cava-resolve-conflicts`, `cava-cleanup`, `cava-gate`; zmiany w `cava-issue` i `cava-spec-writer`. DoD: `pwsh tools/build.ps1 -Check` i `gh skill publish --dry-run` przechodzą.

### Faza 2: Automatyzacja — realizuje US-07, US-08, AC-10…AC-12
`cava-flow` (skill, `cava-next.ps1`, `cava-flow.ps1`, `cava-guard.ps1`). DoD: `cava-next` i hook przetestowane lokalnie na przykładowych danych wejściowych.

## 17. Przypadki niewyjaśnione

- **U1** Składnia wywołania skilli w trybie bez interakcji różni się między wersjami harnessów — dlatego komendy są w konfiguracji, nie w kodzie.

## 18. Pytania otwarte

| Id | Pytanie | Proponowana odpowiedź | Blokuje |
|---|---|---|---|
| Q1 | Czy kolumna „Review” na kanbanie ma być wymagana? | Nie — używana, gdy istnieje | nie |
| Q2 | Czy runner ma sam uruchamiać `cava-cleanup` po scaleniu do `epic/*`? | Tak, rolą autora | nie |
| Q3 | Codex: hook czy reguły `execpolicy`? | Reguły (`.codex/rules`) — do sprawdzenia w wersji Codex używanej w projektach | nie |

## 20. Historia zmian

| Data | Zmiana |
|---|---|
| 2026-12-18 | Utworzono (Do review) |
