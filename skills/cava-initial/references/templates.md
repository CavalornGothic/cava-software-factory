# Szablony plików

Instrukcje w blokach `> …` są dla Ciebie — nie przepisuj ich do plików. `{…}` to miejsca do wypełnienia faktami z discovery. Sekcji bez treści nie wstawiaj.

## Spis

1. AGENTS.md (główny, router)
2. AGENTS.md (zagnieżdżony, moduł)
3. CLAUDE.md
4. Dziennik zadania `.ai/runs/`
5. Lessons: indeks, inbox, plik tematyczny
6. ADR i indeks decyzji
7. Indeks specyfikacji

---

## 1. AGENTS.md — główny (router)

> Cel: kilka ekranów. Każda linijka przechodzi test „czy bez niej agent zrobiłby to inaczej?”. Sekcje „Zasady pracy”, „Dziennik zadań” i „Lessons” wstaw zawsze — to one sprawiają, że system sam się utrwala.

```markdown
# AGENTS.md — {Nazwa projektu}

{1–2 zdania: czym jest projekt i dla kogo. Stack w jednej linii: np. .NET 9, Blazor Server, EF Core, SQL Server.}

## Komendy

| Cel | Komenda |
|---|---|
| Build | `{komenda}` |
| Testy | `{komenda}` |
| Uruchomienie lokalne | `{komenda}` |
| Format / lint | `{komenda}` |
| Migracje | `{komenda}` |
| Check plików agentów | `{komenda check-agents}` |

## Zasady pracy

- Złożone zadanie (wiele plików, zmiana zachowania, nowy moduł, zmiana schematu) — najpierw przedstaw plan i poczekaj na akceptację.
- Nowa funkcja zaczyna się od specyfikacji w `docs/specs/{modul}/`. Jeśli jej nie ma — zaproponuj jej napisanie przed kodem.
- Każdą zmianę zweryfikuj: build i testy muszą przechodzić. Po zmianie plików agentów uruchom check-agents. Nie zgłaszaj ukończenia z czerwonymi testami.
- Wymaganie niejasne lub sprzeczne — zapytaj, nie zgaduj.
- Po naprawie błędu albo po korekcie od użytkownika dopisz wniosek do `.ai/lessons/inbox.md`.
- Trwałą decyzję techniczną (wybór biblioteki, wzorca, odstępstwo od konwencji) zapisz jako ADR w `docs/decisions/`.

## Konwencje

> Tylko to, czego agent nie wyczyta z kodu — zwłaszcza tam, gdzie w kodzie współistnieją dwa wzorce, a obowiązuje jeden.

- {konwencja}

## Granice

Bez zgody człowieka nie wolno:
- {np. edytować wdrożonych migracji — zawsze nowa migracja}
- {np. dodawać ani aktualizować zależności}
- {np. zmieniać CI/CD, konfiguracji produkcyjnej, sekretów}

Nie edytuj nigdy: {pliki generowane, konkretne ścieżki}.

## Dziennik zadań (`.ai/runs/`)

- Jeden plik na zadanie: `.ai/runs/YYYY-MM-DD-slug.md`, tworzony przy pierwszym commicie zadania. Data = dzień rozpoczęcia. Nie zmieniaj nazwy i nie twórz nowego pliku w kolejnej sesji.
- Nagłówek pliku: cel zadania, link do specyfikacji (jeśli jest), `Status: in-progress` / `Status: done`. Aktualizuj nagłówek; `done` dopiero po ukończeniu.
- Przy każdym commicie dopisz na końcu wpis 2–5 linii: data, co obejmuje commit, decyzje i pułapki, co zostało. Wpis należy do tego samego commita. Nie zmieniaj wcześniejszych wpisów.
- Przy wznowieniu lub przejęciu zadania najpierw przeczytaj jego dziennik i kontynuuj w tym samym pliku.

## Lessons

- Na starcie zadania przeczytaj indeks `.ai/lessons/README.md` i doczytaj tylko pliki pasujące do zadania.
- Nowe wnioski zapisuj wyłącznie do `.ai/lessons/inbox.md` (format w nagłówku pliku). Nie czytaj inboxa na starcie sesji.
- Jeśli wniosek, który chcesz zapisać, już jest w inboxie — zwiększ licznik powtórzeń zamiast dodawać duplikat.

## Gdzie co jest

| Co | Gdzie |
|---|---|
| Specyfikacje | `docs/specs/` — katalog per moduł, indeks w `docs/specs/README.md` |
| Decyzje (ADR) | `docs/decisions/README.md` |
| Lessons | `.ai/lessons/README.md` |
| Dzienniki zadań | `.ai/runs/` |
| Raporty utrzymaniowe | `.ai/maintenance/` |

## Routing zadań

| Typ zadania | Doczytaj | Nie potrzebujesz |
|---|---|---|
| Naprawa błędu | indeks lessons, AGENTS.md modułu, testy obszaru | specyfikacji innych modułów |
| Nowa funkcja | specyfikację z `docs/specs/{modul}/`, AGENTS.md modułu, wzorcowy plik | dzienników innych zadań |
| Zmiana istniejącej funkcji | indeks modułu w `docs/specs/{modul}/README.md`, starsze specyfikacje modułu, testy obszaru | — |
| Refaktor | wzorcowe pliki, testy obszaru | kontekstu biznesowego |
| Review | diff, sekcje Zasady pracy i Granice | instrukcji uruchomienia |
| Kontynuacja zadania | jego dziennik w `.ai/runs/` | — |
| {moduł X} | `{ścieżka}/AGENTS.md` | — |

## Wzorcowe pliki

> 1–3 aktualne przykłady. Jedna ścieżka działa lepiej niż akapit opisu.

- Nowy {element, np. serwis domenowy}: wzoruj się na `{ścieżka}`.
```

## 2. AGENTS.md — zagnieżdżony (moduł)

```markdown
# AGENTS.md — {moduł}

{1 zdanie: za co odpowiada moduł.}

## Komendy
> Tylko jeśli inne niż globalne (np. testy tylko tego projektu).

## Konwencje modułu
- {…}

## Granice modułu
- {…}

## Wzorzec
- {element}: `{ścieżka w module}`

## Specyfikacje
- `docs/specs/{modul}/README.md`
```

## 3. CLAUDE.md

Dokładnie jedna linia:

```markdown
@AGENTS.md
```

## 4. Dziennik zadania — `.ai/runs/YYYY-MM-DD-slug.md`

```markdown
# {Tytuł zadania}

- Cel: {1–3 zdania}
- Specyfikacja: {ścieżka albo „brak”}
- Status: in-progress

---

## YYYY-MM-DD
- Commit: {co obejmuje}
- Decyzje / pułapki: {…}
- Zostało: {…}
```

Pierwszy dziennik tworzony przez ten skill (`YYYY-MM-DD-cava-initial.md`): cel = przygotowanie repo pod agentów; wpis opisuje wykryty stack, utworzone pliki, wybrany wariant check-agents i rzeczy do uzupełnienia; `Status: done`, jeśli wszystko gotowe.

## 5. Lessons

**Mechanizm.** Lessons rosną szybciej niż AGENTS.md, bo agent zapisuje je sam. Dlatego dwa poziomy:
- `inbox.md` — bufor. Agent dopisuje tu każdy nowy wniosek. **Nie jest czytany na starcie sesji**, więc nie kosztuje kontekstu.
- pliki tematyczne + `README.md` (indeks) — wnioski potwierdzone. Agent czyta indeks i doczytuje tylko pasujące pliki.

Wniosek trafia z inboxa do pliku tematycznego, gdy powtórzył się (licznik ≥ 2) albo człowiek uznał go za ważny. Przenoszenie robi człowiek lub agent na wyraźne polecenie / w ramach utrzymania. Przy przenoszeniu: wpis z inboxa usuń, plik tematyczny uzupełnij, indeks zaktualizuj. Przy okazji usuwaj lekcje nieaktualne (problem już nie istnieje w kodzie) i duplikaty.

### `.ai/lessons/README.md`

```markdown
# Lessons — indeks

Czytaj ten indeks na starcie zadania i doczytuj tylko pliki pasujące do zadania.
Nowe wnioski zapisuj w `inbox.md`, nie tutaj.

| Plik | Kiedy czytać |
|---|---|
| — | (brak — pierwsze lekcje pojawią się po przeniesieniu z inboxa) |
```

> Gdy dojdą pliki, wiersze wyglądają tak: `| [ef-core.md](ef-core.md) | zmiany modelu danych, migracje, zapytania |`.

### `.ai/lessons/inbox.md`

```markdown
# Lessons — inbox

Bufor nowych wniosków. Nie czytaj na starcie sesji.
Dopisuj na końcu. Jeśli taki wniosek już jest — zwiększ licznik zamiast dodawać nowy wpis.

Format wpisu:

### YYYY-MM-DD — {krótki tytuł}
- Kontekst: {przy jakim zadaniu, gdzie w kodzie}
- Wniosek: {co robić / czego unikać — jedno konkretne zdanie}
- Powtórzenia: 1

---
```

### Plik tematyczny `.ai/lessons/{temat}.md`

```markdown
# Lessons — {temat}

- **{zasada w trybie rozkazującym}** — {dlaczego, 1 zdanie}. Źródło: {data / zadanie}.
```

## 6. ADR

### `docs/decisions/README.md`

```markdown
# Decyzje architektoniczne (ADR)

Jeden plik na decyzję: `YYYY-MM-DD-slug.md`. Nie edytuj zaakceptowanych decyzji — nowa decyzja zastępuje starą (`Zastępuje: …`), a stara dostaje status `Zastąpiona`.

| Data | Decyzja | Status |
|---|---|---|
```

### `docs/decisions/YYYY-MM-DD-slug.md`

```markdown
# {Decyzja — zdanie oznajmujące, np. „Używamy MudBlazor jako biblioteki UI”}

- Status: Proponowana / Zaakceptowana / Zastąpiona przez {plik}
- Data: YYYY-MM-DD
- Zastępuje: {plik albo „—”}

## Kontekst
{Jaki problem lub sytuacja wymusza decyzję.}

## Decyzja
{Co postanowiliśmy.}

## Rozważane alternatywy
- {opcja} — {dlaczego nie}

## Konsekwencje
{Co się ułatwia, co utrudnia, czego od teraz pilnować.}
```

## 7. `docs/specs/README.md`

```markdown
# Specyfikacje

Specyfikacje leżą w katalogach modułów: `docs/specs/{modul}/YYYY-MM-DD-slug.md`.
Każdy moduł ma własny indeks `README.md` ze statusami specyfikacji.
Nie poprawiamy starych specyfikacji — nowa zmiana to nowa specyfikacja z relacją `Extends` / `Supersedes`.

| Moduł | Opis | Indeks |
|---|---|---|
```
