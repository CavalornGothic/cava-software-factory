# Szablony issue

## Kontrakt z `cava-issue` (nie zmieniaj)

- **Pierwsza linia treści** każdego issue: `Spec: `<ścieżka>`` — ścieżka względna od katalogu głównego repo, w backtickach, dokładnie ta sama co w repozytorium.
- **Druga linia** w issue fazy: `Faza: <N>` — liczba, lista (`2, 3`) albo zakres (`2-3`), gdy fazy scalono w jedno issue. Issue pojedyncze i epik — bez tej linii.
- Oba wiersze muszą być w pierwszych 10 niepustych liniach. Nic przed nimi (żadnych nagłówków, emoji, komentarzy HTML).
- Link do pliku na GitHubie jest dodatkiem dla ludzi — `cava-issue` i tak bierze ścieżkę z linii `Spec:`.

Bez etykiet, assignee i milestone'ów — tylko tytuł i treść.

## Tytuły

| Rodzaj | Tytuł |
|---|---|
| Pojedyncze | `[<moduł>] <tytuł specyfikacji>` |
| Epik | `[<moduł>] <tytuł specyfikacji> (epik)` |
| Faza | `[<moduł>] <tytuł specyfikacji> — Faza <N>: <nazwa fazy>` |

`<moduł>` = slug katalogu w `docs/specs/`. Tytuł skróć do ok. 90 znaków (tnij nazwę specyfikacji, nie numer fazy).

## Issue fazy (sub-issue epica)

```markdown
Spec: `docs/specs/<moduł>/<plik>.md`
Faza: <N>
Epik: #<nr-epica>

📄 [Specyfikacja w repozytorium](https://github.com/<owner>/<repo>/blob/<BASE>/docs/specs/<moduł>/<plik>.md) — źródło prawdy dla tego zadania.

## Cel fazy
<1–2 zdania z planu implementacji: co ta faza dostarcza>

## Zakres
- User stories: US-01, US-02
- Kryteria akceptacji:
  - [ ] AC-01 — <tytuł kryterium>
  - [ ] AC-02 — <tytuł kryterium>

## Definition of Done
<DoD fazy ze specyfikacji, skrótowo>

## Zależności
- Wymaga: #<nr> (Faza <N-1>) | brak

## Uwagi
- <pytania otwarte blokujące tę fazę (Q#) albo ostrzeżenie o statusie specyfikacji — pomiń sekcję, gdy pusta>

---
Reguły biznesowe, przypadki brzegowe i projekt rozwiązania są w specyfikacji — nie powielamy ich tutaj.
Implementacja: `cava-issue <nr tego issue>`.
```

## Epik

```markdown
Spec: `docs/specs/<moduł>/<plik>.md`

📄 [Specyfikacja w repozytorium](https://github.com/<owner>/<repo>/blob/<BASE>/docs/specs/<moduł>/<plik>.md)

> To jest epik — kontener na fazy. Nie implementuj go bezpośrednio; implementacja idzie przez sub-issues.

## Cel
<TL;DR specyfikacji, 2–3 zdania>

## Fazy
- [ ] Faza 1: <nazwa> — #<nr>
- [ ] Faza 2: <nazwa> — #<nr>

## Gałąź epica
`epic/<nr-epica>-<slug>` — sub-issues są scalane do tej gałęzi, a do `<BASE>` trafia całość. | brak — każda faza trafia do `<BASE>` osobnym PR.
```

Listę faz uzupełnij numerami po utworzeniu sub-issues (`gh issue edit <epik> --body-file …`). Pole „Gałąź epica” wpisz zgodnie z decyzją z bramki.

## Pojedyncze issue

```markdown
Spec: `docs/specs/<moduł>/<plik>.md`

📄 [Specyfikacja w repozytorium](https://github.com/<owner>/<repo>/blob/<BASE>/docs/specs/<moduł>/<plik>.md) — źródło prawdy dla tego zadania.

## Cel
<TL;DR specyfikacji>

## Kryteria akceptacji
- [ ] AC-01 — <tytuł kryterium>
- [ ] …

## Uwagi
- <pytania otwarte / ostrzeżenia — pomiń, gdy puste>

---
Szczegóły w specyfikacji. Implementacja: `cava-issue <nr tego issue>`.
```

## Zasady treści

- Kryteria akceptacji: identyfikator + krótki tytuł (do ~12 słów). Pełna treść GIVEN/WHEN/THEN zostaje w specyfikacji.
- Nie kopiuj reguł biznesowych, modelu danych, kontraktów API ani przypadków brzegowych.
- Jeśli specyfikacja jest w statusie `Szkic`/`Do review`, dodaj w „Uwagach”: „Specyfikacja nie jest jeszcze zatwierdzona”.
- Gdy specyfikacja nie jest jeszcze na `<BASE>` (wariant A lub C bramki), dodaj w „Uwagach”: „Specyfikacja czeka na publikację na `<BASE>` (PR #<nr>)” — żeby było jasne, dlaczego `cava-issue` może zgłosić `NOT_READY`.
