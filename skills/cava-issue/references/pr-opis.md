# Opis PR

Treść zapisuj do pliku tymczasowego poza repo (`mktemp`) i przekazuj przez `--body-file`.

Tytuł: `<typ>(<moduł>): <opis> (#<nr>)` — typ: `fix`, `feat`, `refactor`, `chore`, `docs`.

## Wersja Draft (etap 2)

```markdown
Closes #<nr>            <!-- tryb epica: Refs #<nr> · Część epica #<PARENT> -->

**Cel:** <jedno zdanie>
**Specyfikacja:** `<ścieżka>` (faza <n>)   <!-- albo: brak — wymagania z issue -->
**Plan:** `.ai/runs/YYYY-MM-DD-issue-<nr>-<slug>.md`

> 🚧 W trakcie realizacji przez agenta. Przebieg pracy jest w komentarzach `🤖 cava-issue` poniżej — każdy commit ma swój komentarz.
```

## Wersja końcowa (etap 6)

```markdown
Closes #<nr>            <!-- tryb epica: Refs #<nr> · Część epica #<PARENT> -->

## Co i dlaczego
<2–4 zdania: problem i rozwiązanie>

## Źródło wymagań
- Specyfikacja: `<ścieżka>` (faza <n>) — spełnione kryteria: AC-01, AC-02 …
- albo: issue #<nr> + komentarze

## Zmiany
- `<plik / obszar>` — <co>

## Testy i bramka
| Krok | Wynik |
|---|---|
| build | PASS |
| unit | PASS (n/n) |
| … | … |

## Odstępstwa od specyfikacji
<lista albo „brak”>

## Na co zwrócić uwagę w review
- …

## Miejsca, w których zgadywałem
- …

Log przebiegu: `.ai/runs/YYYY-MM-DD-issue-<nr>-<slug>.md`
```
