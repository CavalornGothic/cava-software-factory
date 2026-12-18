# Runda przeglądu i odpowiedź autora

Plik `.ai/reviews/spec-<nazwa pliku specyfikacji>` zbiera wszystkie rundy, najnowsza na końcu. Pierwsze linie wpisów są kontraktem (czyta je `cava-next`) — format bez zmian.

## Runda przeglądu (pisze `cava-spec-review`)

```markdown
---

🤖 cava-spec-review · CHANGES · runda 1 · 9e1f0c7a2b3d · gpt-5-codex

**Data:** 2026-11-19
**Werdykt:** CHANGES — 1 blokująca, 2 ważne, 1 drobna.
**Status specyfikacji w chwili przeglądu:** Do review

| # | Waga | Miejsce | Problem | Propozycja |
|---|---|---|---|---|
| S1-1 | blokująca | AC-04 | „system odpowiednio reaguje” — brak obserwowalnego wyniku | THEN komunikat „…” i zapis nie powstaje |
| S1-2 | ważna | sekcja 10 | brak EC dla pustej listy ładunków | dodać EC i AC |
| S1-3 | ważna | Faza 2 | zależy od tabeli z fazy 3 | zamienić kolejność albo przenieść migrację |
| S1-4 | drobna | sekcja 5 | „naczepa” i „przyczepa” zamiennie | jedno pojęcie |

**Pytania do autora:** …
**Założenia przeglądu:** …
```

Przy kolejnej rundzie dodaj przed tabelą nowych uwag tabelę stanu poprzednich (`załatwiona / nie / częściowo / odrzucona — uzasadnienie przyjęte|nieprzyjęte`).

## Odpowiedź autora (pisze `cava-spec-writer --fix`)

```markdown
---

🤖 cava-spec-writer · Poprawki · runda 1 · 4c7d2e9f1a0b · claude-opus-5-5

| # | Odpowiedź |
|---|---|
| S1-1 | poprawione: AC-04 ma komunikat i brak zapisu |
| S1-2 | poprawione: EC-07, AC-12 |
| S1-3 | odrzucone: tabela powstaje w fazie 1 (sekcja 15) — recenzent pomylił fazy |
| S1-4 | poprawione: słownik + zamiana w sekcjach 7, 8 |
```

Skrót w odpowiedzi autora to skrót specyfikacji **po** poprawkach — kolejna runda przeglądu musi mieć ten sam skrót.
