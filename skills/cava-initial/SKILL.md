---
name: cava-initial
description: Przygotowuje repozytorium do pracy z agentami kodującymi — tworzy lub porządkuje AGENTS.md (jako mały router), CLAUDE.md, katalog .ai (runs, lessons z indeksem i inboxem, maintenance, skrypt check-agents) oraz docs/specs i docs/decisions. Działa na pustym i na istniejącym repo (scala, nie nadpisuje). Używaj zawsze, gdy użytkownik chce "zainicjować repo pod agentów", "przygotować projekt pod AI", "dodać AGENTS.md", "zrobić strukturę .ai", "setup pod Claude Code/Codex", "bootstrap repo", "init pod agentów", zaczyna nowy projekt i chce pracować z agentami, albo pyta, jak ustawić repozytorium, żeby agenty miały kontekst — nawet jeśli nie użyje słowa "skill" ani "init".
license: MIT
---

# Cava Initial

Skill stawia w repozytorium **szkielet wiedzy dla agentów**: miejsce na instrukcje, specyfikacje, decyzje, dzienniki zadań i wnioski, plus check, który pilnuje, żeby to się nie rozjechało. Jedna sesja agenta to mniej więcej dzień pracy programisty — ta struktura jest po to, żeby wiedza z każdej sesji gdzieś osiadała, a następna sesja nie zaczynała od zera.

**Czego ten skill NIE robi** (to zadania osobnych skilli): nie ustala engineering standards ani architektury, nie konfiguruje CI/CD, nie instaluje skilli, nie commituje. Jeśli użytkownik o to prosi przy okazji — zrób szkielet i zasugeruj osobny krok.

## Zasady nadrzędne

1. **AGENTS.md to budżet, nie dokumentacja.** Płaci się za niego w każdej sesji i każdej turze. Do każdej linijki stosuj test: *czy bez tej linijki agent zrobiłby zadanie inaczej?* Jeśli nie — linijka wylatuje. Przechodzą: komendy, konwencje niewyczytywalne z kodu, granice, routing, wzorcowe pliki. Nie przechodzą: opis architektury widoczny w kodzie, ogólniki („pisz czysty kod”), historia projektu (to idzie do ADR).
2. **Nie zgaduj faktów o projekcie.** Komendy, ścieżki i konwencje bierz z plików repo (`*.sln`, `*.csproj`, `package.json`, `Makefile`, workflowy CI, README). Czego nie da się ustalić — zapytaj w kroku 3 albo pomiń i wypisz w raporcie. Wymyślona komenda jest gorsza niż brak komendy.
3. **Scalaj, nie nadpisuj.** Istniejących plików użytkownika nigdy nie kasuj ani nie zastępuj w całości. Dopisuj brakujące sekcje, a konflikty pokazuj i rozstrzygaj z użytkownikiem.
4. **Najpierw plan, potem pliki.** Zanim cokolwiek zapiszesz, pokaż listę zmian i poczekaj na akceptację.
5. **Jedna konwencja w repo.** Jeśli repo ma już inne miejsce na specyfikacje czy decyzje (np. `.ai/specs/`, `docs/adr/`), nie twórz drugiego — zapytaj, którego używać, i dostosuj szablony.

## Docelowa struktura

```
AGENTS.md                      ← router: komendy, zasady pracy, granice, routing, wzorce
CLAUDE.md                      ← wyłącznie: @AGENTS.md
docs/
├── specs/
│   └── README.md              ← lista modułów; specyfikacje w docs/specs/{modul}/
└── decisions/
    └── README.md              ← indeks ADR; pliki YYYY-MM-DD-slug.md
.ai/
├── runs/
│   └── YYYY-MM-DD-cava-initial.md   ← pierwszy dziennik (ten setup)
├── lessons/
│   ├── README.md              ← indeks: plik + kiedy go czytać
│   └── inbox.md               ← bufor nowych wniosków (nie czytany na starcie sesji)
├── maintenance/
│   └── .gitkeep               ← raporty z przyszłych audytów
└── scripts/
    └── check-agents.{ps1|mjs|py|sh}
```

Opcjonalnie: zagnieżdżone `AGENTS.md` przy modułach/projektach (krok 4.3).

## Proces

### Krok 1. Discovery

Ustal stan repozytorium. Czytaj pliki, nie zgaduj.

**Tryb:**
- *Nowe repo* — brak kodu albo tylko szablon frameworka.
- *Istniejące repo* — jest kod, historia, być może już jakieś instrukcje dla agentów.

**Stack i komendy** — szczegółowa tabela wykrywania i źródeł komend: `references/discovery.md`. Krótko:
- `.sln`/`.slnx`/`*.csproj` → .NET (build/test/run z `dotnet`, migracje EF Core, jeśli jest `DbContext`),
- `package.json` → Node/TS (komendy ze `scripts`, menedżer pakietów z lockfile),
- `pyproject.toml`/`requirements.txt` → Python,
- workflowy w `.github/workflows/`, `azure-pipelines.yml`, `Makefile`, `justfile`, README — źródła komend, które naprawdę są używane.

**Istniejące instrukcje dla agentów:** `AGENTS.md` (także zagnieżdżone), `CLAUDE.md`, `.claude/`, `.cursorrules`, `.cursor/rules/`, `.github/copilot-instructions.md`, `.ai/`, `docs/`. Zanotuj, co już jest, jaki ma rozmiar i czy coś koliduje z docelową strukturą.

**Kandydaci na wzorcowe pliki:** 1–3 pliki, które dobrze pokazują, jak w tym repo pisze się typowy element (serwis, komponent, endpoint, test). Wybieraj aktualne i reprezentatywne. Nieaktualny przykład jest gorszy niż brak przykładu — agent mocno za nim podąża.

**Moduły:** główne projekty/pakiety/obszary funkcjonalne — kandydaci na zagnieżdżone `AGENTS.md` i na katalogi w `docs/specs/`.

### Krok 2. Wybór wariantu skryptu check-agents

Wybierz implementację według stacku repo — szczegóły w `references/check-agents.md`:

| Stack | Skrypt | Uruchomienie |
|---|---|---|
| .NET | `check-agents.ps1` | `pwsh .ai/scripts/check-agents.ps1` |
| Node / TypeScript | `check-agents.mjs` | `npm run check:agents` (dodaj wpis do `scripts` w `package.json`) |
| Python | `check-agents.py` | `python .ai/scripts/check-agents.py` |
| Inny / mieszany / brak | `check-agents.sh` | `bash .ai/scripts/check-agents.sh` |

W repo mieszanym wybierz język **głównej** aplikacji. Skopiuj skrypt z `scripts/` tego skilla bez zmian logiki — wszystkie cztery warianty sprawdzają to samo.

### Krok 3. Plan i pytania — bramka akceptacji

Pokaż użytkownikowi zwięzły plan:

1. **Wykryte:** tryb, stack, komendy (ze wskazaniem źródła, np. „z `.github/workflows/ci.yml`”), istniejące pliki agentów.
2. **Do utworzenia:** lista plików.
3. **Do zmiany:** dla istniejących plików — co dopiszesz (sekcje), bez przepisywania całości.
4. **Konflikty:** np. istniejące `.ai/specs/` vs `docs/specs/`, `CLAUDE.md` z własną treścią, `AGENTS.md` powyżej limitu.

Razem z planem zadaj tylko pytania, których nie rozstrzyga discovery (każde z proponowaną odpowiedzią):
- język plików dla agentów (domyślnie: język, w którym pisze użytkownik; nazwy techniczne w oryginale),
- komendy, których nie udało się ustalić,
- czy zatwierdza wzorcowe pliki,
- które moduły dostają własny `AGENTS.md` (w nowym repo — żadne),
- granice: czego agentowi nie wolno ruszać bez zgody (propozycja: schemat bazy i migracje już wdrożone, zależności, CI, pliki generowane, sekrety),
- rozstrzygnięcie konfliktów.

Nie twórz plików, dopóki użytkownik nie zaakceptuje planu.

### Krok 4. Utworzenie struktury

Twórz według szablonów z `references/templates.md`. Kolejność:

**4.1. `AGENTS.md`** — według szablonu routera. Wypełnij wyłącznie faktami z discovery i odpowiedzi. Sekcja, dla której nie masz treści, nie wchodzi do pliku (żadnych „TBD”). Cel: główny plik mieści się w kilku ekranach; próg ostrzeżenia skryptu to 10 KB.

Jeśli `AGENTS.md` już istnieje:
- dopisz brakujące sekcje (zasady pracy, dziennik, wiedza projektu, routing) w jego stylu,
- nie usuwaj ani nie przenoś treści użytkownika samodzielnie,
- jeśli plik jest za duży albo zawiera treści, które nie przechodzą testu z zasady 1 — **wypisz je w raporcie jako propozycję** przeniesienia do zagnieżdżonych `AGENTS.md`, ADR lub lessons. Przebudowa na router to osobna, świadoma praca.
- treść z `.cursorrules` / `copilot-instructions.md` nie jest automatycznie przenoszona — zaproponuj w raporcie.

**4.2. `CLAUDE.md`** — dokładnie jedna linia `@AGENTS.md`. Jeśli istnieje z inną treścią: zaproponuj przeniesienie tej treści do `AGENTS.md` (z akceptacją) i zostaw sam import. Bez zgody nie usuwaj.

**4.3. Zagnieżdżone `AGENTS.md`** (tylko zatwierdzone moduły) — krótkie: czego dotyczy moduł, jego komendy (jeśli inne niż globalne), lokalne konwencje i granice, wzorcowy plik modułu. Dodaj wiersz do tabeli routingu w głównym `AGENTS.md`.

**4.4. `docs/specs/README.md`** i **`docs/decisions/README.md`** — indeksy według szablonów. W `docs/specs/` nie twórz katalogów modułów na zapas — powstają razem z pierwszą specyfikacją (robi to `cava-spec-writer`).

**4.5. `.ai/lessons/README.md`** i **`.ai/lessons/inbox.md`** — według szablonów. Mechanizm opisany w `references/templates.md` (sekcja Lessons).

**4.6. `.ai/maintenance/.gitkeep`**.

**4.7. Skrypt** z kroku 2 do `.ai/scripts/`. Dla Node dodaj `"check:agents": "node .ai/scripts/check-agents.mjs"` do `package.json` (scal z istniejącymi `scripts`). Dla pozostałych wpisz komendę do tabeli komend w `AGENTS.md`.

**4.8. Pierwszy dziennik** `.ai/runs/YYYY-MM-DD-cava-initial.md` — opisz w nim ten setup według formatu dziennika. To jednocześnie wzór dla kolejnych zadań.

Sprawdź też `.gitignore`: `.ai/` i `docs/` **muszą być wersjonowane**. Jeśli są ignorowane, zgłoś to w raporcie (nie zmieniaj bez pytania).

### Krok 5. Weryfikacja

Uruchom skrypt check-agents. Jeśli nie da się go uruchomić w tym środowisku (np. brak `pwsh`), sprawdź te same reguły ręcznie według `references/check-agents.md` i zaznacz to w raporcie.

Popraw wszystko, co skrypt zgłasza jako błąd w plikach, które sam utworzyłeś. Błędy w istniejących treściach użytkownika — tylko zgłoś.

Na koniec przeczytaj główny `AGENTS.md` od góry do dołu i przy każdym akapicie zadaj pytanie: *dla ilu procent zadań to jest potrzebne?* To, co jest potrzebne rzadko, przenieś do zagnieżdżonego pliku lub usuń.

### Krok 6. Raport

Krótko:
- co utworzono i co zmieniono (lista ścieżek),
- wynik check-agents (rozmiar głównego `AGENTS.md` w KB),
- czego nie udało się ustalić i co użytkownik powinien uzupełnić,
- propozycje dla istniejących treści (przeniesienia, skrócenia),
- następne kroki: podpięcie check-agents do CI, engineering standards, specyfikacje (`cava-spec-writer`) — jako osobne zadania,
- proponowany commit message, np. `chore: przygotowanie repozytorium pod agentów (AGENTS.md, .ai, docs)`.

## Pliki referencyjne

- `references/discovery.md` — wykrywanie stacku, źródła komend, typowe granice per stack.
- `references/templates.md` — szablony wszystkich plików: AGENTS.md (główny i zagnieżdżony), CLAUDE.md, dziennik runs, lessons (indeks, inbox, plik tematyczny), ADR, indeksy docs. **Czytaj przed krokiem 4.**
- `references/check-agents.md` — co sprawdza skrypt, progi, jak zmienić konfigurację, jak sprawdzić ręcznie.
- `scripts/check-agents.{ps1,mjs,py,sh}` — cztery równoważne implementacje.
