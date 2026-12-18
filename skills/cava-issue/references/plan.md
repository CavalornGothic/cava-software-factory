# Log przebiegu i plan

Plik: `.ai/runs/YYYY-MM-DD-issue-<nr>-<slug>.md`. Format zgodny z konwencją `.ai/runs` (stały nagłówek + wpis 2–5 linii przy każdym commicie). Plan jest częścią logu — także dla feature ze specyfikacją (specyfikacji nie przepisuj, tylko odwołuj się do jej identyfikatorów).

Oznaczaj stwierdzenia: `potwierdzone` (sprawdzone w kodzie), `założenie`, `do weryfikacji`. Nie wpisuj wyników testów przed ich uruchomieniem.

```markdown
# Issue #<nr>: <tytuł>

- Cel: <1–2 zdania>
- Issue: <url>
- Specyfikacja: `<ścieżka>` (faza <n>) | brak
- Status: in-progress            <!-- in-progress | done | blocked -->
- Typ: bug | feature | refactor | chore | docs   (źródło: etykieta `<label>` | założenie)
- Moduł: <moduł>   (źródło: etykieta `<label>` | specyfikacja | założenie)
- Etykiety: <wszystkie, jako kontekst>
- Tryb: pojedyncze issue | epic #<PARENT>; gałąź docelowa: <TARGET>
- Gałąź: <typ>/issue-<nr>-<slug>; worktree: <rodzic repo>/.cava-worktrees/<repo>/issue-<nr>
- PR: #<pr> (<url>)              <!-- uzupełnij po utworzeniu draftu -->
- Kanban: In progress | pominięto (<powód>)

## Analiza
- Pliki i symbole (potwierdzone): …
- Bug: przyczyna i scenariusz odtworzenia.
- Feature: zachowanie; przy specyfikacji — których AC/BR/EC dotyczy ta realizacja.

## Kryteria akceptacji
- [ ] AC-01 … (ze specyfikacji) | kryterium z issue

## Implementation Plan
1. [ ] RED: `<Projekt.Testów>` · `<Klasa>.<Test>` — sprawdza AC-01
2. [ ] GREEN: `<plik>` (`<symbol>`) — co i dlaczego
3. [ ] Bramka: build `<cmd>` · unit `<cmd>` · integration `<cmd>` | NOT_RUN (<powód>) · lint `<cmd>` · QA UI: tak (scenariusze z AC, użytkownicy testowi: <…>) | nie dotyczy | NOT_RUN (<brak setupu cava-ui-qa / Dockera>)
   Źródło poleceń: .ai/agentic.config.json | AGENTS.md modułu | AGENTS.md | CI

## Odstępstwa od specyfikacji
- brak | <co, dlaczego, wpływ>

## Ryzyka i założenia

## Postęp i weryfikacja
- Stan bazowy unit: …
- RED: polecenie → wynik
- GREEN: polecenie → wynik
- Bramka: krok → PASS/FAIL/NOT_RUN

## Miejsca, w których zgadywałem

## Wnioski
<!-- nowe lessons trafiają też do .ai/lessons/inbox.md -->

---

## YYYY-MM-DD
- Commit: docs(ai): plan for #<nr>
- Decyzje / pułapki: …
- Zostało: RED
```

Kolejne commity dopisują na końcu kolejne wpisy `## YYYY-MM-DD` (2–5 linii). Wcześniejszych wpisów nie zmieniaj; nagłówek i sekcje planu aktualizuj.
