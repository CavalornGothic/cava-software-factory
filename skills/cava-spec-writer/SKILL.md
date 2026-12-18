---
name: cava-spec-writer
description: Tworzy rozbudowaną, jednoznaczną specyfikację funkcji lub zmiany (plik .md) na podstawie dowolnego źródła — pliku .md, dokumentu, transkrypcji, notatki ze spotkania, issue z GitHuba, linku albo zwykłego opisu wpisanego w prompcie. Używaj zawsze, gdy użytkownik prosi o specyfikację, speckę, spec, analizę wymagań, rozpisanie issue, "przygotuj spec do tego", "zrób z tego specyfikację", "rozpisz to dla agenta", "co trzeba zbudować", także gdy wkleja surowy opis funkcji, wymagania od klienta lub fragment backlogu i chce z niego dokument do implementacji — nawet jeśli nie użyje słowa "specyfikacja". Tryb --fix wprowadza poprawki po przeglądzie cava-spec-review ("popraw specyfikację po review").
license: MIT
---

# Cava Spec Writer

Skill do pisania specyfikacji, która jest **kompletnym przekazaniem kontekstu** dla agenta kodującego i dla ludzi, którzy ją przeglądają. Specyfikacja ma odpowiadać na dwa pytania: **co** budujemy (wymagania, zachowanie) i **jak** to zrobić w tym konkretnym systemie (architektura, dane, fazy).

Domyślnie piszemy specyfikację **rozbudowaną** — lepiej, żeby wszystko było jasne, niż żeby agent kodujący zgadywał. Rozbudowana nie znaczy jednak „lana woda”: każda sekcja ma nieść informację, której ktoś realnie użyje. Jeżeli sekcja nie dotyczy zmiany, napisz jednym zdaniem dlaczego, zamiast ją wypełniać na siłę.

## Zasady nadrzędne

1. **Źródło jest prawdą, założenie musi być widoczne.** Każde wymaganie, reguła i kryterium akceptacji ma znacznik pochodzenia: `[Z#]` (wynika ze źródła), `[A#]` (założenie przyjęte przez Ciebie), `[D#]` (decyzja podjęta z użytkownikiem). Nigdy nie dopisuj po cichu treści, której nie ma w źródle — to najczęstszy błąd LLM przy pisaniu specyfikacji.
2. **User stories, nie CRUD.** Bez opisanych sytuacji użytkownika agent zbuduje formularz z tabelką. Każda historia ma pełną formę (patrz szablon).
3. **Testowalność.** Każde wymaganie funkcjonalne kończy się co najmniej jednym kryterium akceptacji w formie GIVEN/WHEN/THEN. Jeśli nie da się napisać kryterium, wymaganie jest niejasne → trafia do pytań otwartych.
4. **Pytaj wcześnie.** Pytania są darmowe przed implementacją i drogie po niej. Bramka pytań (krok 5) jest obowiązkowa w trybie interaktywnym.
5. **Nie opisuj każdej linijki kodu.** Opisuj decyzje, kontrakty, przepływy i wzorce — nie implementację.

## Wejście

Skill przyjmuje dowolną kombinację:

- **Plik** (.md, .txt, .docx, .pdf, transkrypcja .srt/.txt) — przeczytaj w całości. Dla .docx/.pdf użyj odpowiednich skilli do czytania plików, jeśli są dostępne.
- **Link** (issue GitHub, strona, dokument) — pobierz treść narzędziem do fetchowania lub `gh issue view`, jeśli pracujesz w repo.
- **Opis w prompcie** — traktuj jak źródło `Z` na równi z plikiem.
- **Kontekst repozytorium** (opcjonalnie) — jeśli masz dostęp do kodu (np. Claude Code), przeprowadź rozpoznanie (krok 3). Jeśli nie masz, sekcje techniczne opieraj na źródle i oznacz jako `[A#]` lub przenieś niewiadome do pytań otwartych.

Flagi, które użytkownik może podać w prompcie:

- `--autonomous` / „bez pytań” — nie zadawaj pytań; odpowiedz na nie sam według zasad z `references/autonomous-defaults.md` i zapisz każdą odpowiedź jako założenie `[A#]`.
- `--lite` / „krótko” — wypełnij tylko sekcje oznaczone w szablonie jako **[RDZEŃ]**, resztę pomiń z adnotacją.
- `--no-tech` / „tylko analiza” — pomiń sekcję 12 (Projekt rozwiązania) i 15 (Plan implementacji); powstaje specyfikacja wymagań, nie projekt.
- `--fix <ścieżka>` / „popraw po review” — tryb poprawek po przeglądzie (`cava-spec-review`); patrz sekcja „Poprawki po przeglądzie”. Kroki 1–10 nie mają wtedy zastosowania.

Brak flag = tryb interaktywny, pełna specyfikacja.

**Twój model.** W metadanych (pole „Autor”) i we wpisach w pliku przeglądu podawaj identyfikator modelu: `CAVA_MODEL` ze środowiska (ustawia go runner `cava-flow`), inaczej identyfikator modelu, którym jesteś. Po nim `cava-spec-review` sprawdza, że przegląd robi inny model.

## Proces

Wykonuj kroki po kolei. Nie przeskakuj od razu do pisania całego dokumentu — szkic i pytania przed pełną treścią oszczędzają dużo przepisywania.

### Krok 1. Zinwentaryzuj źródła

Wypisz wszystkie źródła i nadaj im identyfikatory: `Z1` (np. issue #30), `Z2` (plik notatki.md), `Z3` (opis z promptu). Jeśli źródło jest długie, wyodrębnij z niego **listę faktów** — krótkie, atomowe stwierdzenia z numeracją `Z1.1`, `Z1.2`… Te numery będą używane w całej specyfikacji jako ślad pochodzenia.

Przy ekstrakcji faktów zwracaj uwagę na:
- kto (role, osoby, systemy),
- co ma się dziać (zachowania, reguły, liczby, terminy, limity),
- czego nie wolno (zakazy, ograniczenia, wymogi prawne),
- sprzeczności wewnątrz źródła i między źródłami — od razu zapisz je jako kandydatów do pytań.

### Krok 2. Ustal zakres pracy i miejsce zapisu

Zdecyduj na podstawie źródła:
- czy to nowa funkcja, zmiana istniejącej, czy integracja,
- czy jest kontekst kodu (wpływa na sekcję 12),
- do jakiego **modułu** (grupy funkcjonalności) należy zmiana,
- jak nazwać plik.

**Struktura katalogów — vertical slice per moduł:**

```
docs/specs/
├── plan-zaladunku/
│   ├── README.md                                  ← indeks specyfikacji modułu
│   ├── 2026-11-18-limity-wagowe-naczepy.md
│   └── 2026-11-25-kolejnosc-rozladunku.md
├── transport/
│   ├── README.md
│   └── 2026-11-20-przypisanie-kierowcy.md
└── gra/
    └── ...
```

Ścieżka specyfikacji: `docs/specs/{modul}/YYYY-MM-DD-{krotki-slug}.md`.

Jak wybrać `{modul}`:
1. **Najpierw sprawdź istniejące katalogi** w `docs/specs/`. Jeśli zmiana pasuje do istniejącego modułu — użyj go. Nie twórz bliskich duplikatów (`plan-zaladunku` vs `plan-zaladunkowy` vs `zaladunek`).
2. Jeśli żaden nie pasuje, zaproponuj nowy slug: kebab-case, małe litery, bez polskich znaków, 1–3 słowa, nazwa domenowa (jak mówi o tym biznes), a nie techniczna (`plan-zaladunku`, nie `loading-service`).
3. Jeśli moduł nie jest oczywisty albo zakładasz nowy — **zapytaj w bramce pytań** (krok 5), podając propozycję. W trybie autonomicznym wybierz najbliższy istniejący moduł lub utwórz nowy i zapisz to jako założenie `[A#]`.
4. Zmiana dotykająca kilku modułów → zapisz w module **głównym** (tym, w którym zachodzi zmiana zachowania), a pozostałe wymień w metadanych w polu „Dotyka modułów”. Nie kopiuj specyfikacji do kilku katalogów.
5. Rzeczy przekrojowe, niezwiązane z jednym modułem (uwierzytelnianie, logowanie, wspólne komponenty UI, infrastruktura) → moduł `platforma`.

**Indeks modułu (`docs/specs/{modul}/README.md`):** po zapisaniu specyfikacji dodaj do indeksu wiersz (utwórz plik, jeśli go nie ma). Przy 20–40 specyfikacjach w module indeks jest jedynym szybkim sposobem, żeby człowiek i agent zobaczyli historię modułu.

```markdown
# Moduł: Plan załadunku

[1–2 zdania: czego dotyczy moduł]

| Data | Specyfikacja | Status | Issue | Relacje |
|---|---|---|---|---|
| 2026-11-18 | [Limity wagowe naczepy](2026-11-18-limity-wagowe-naczepy.md) | Zatwierdzona | #12 | — |
| 2026-11-25 | [Kolejność rozładunku](2026-11-25-kolejnosc-rozladunku.md) | Szkic | #31 | Extends: 2026-11-18-… |
```

Status specyfikacji żyje w jej metadanych i w indeksie — nie przenoś plików między katalogami przy zmianie statusu, żeby nie psuć linków.

**Brak repozytorium:** odtwórz tę samą strukturę w katalogu wyjściowym środowiska (w claude.ai: `/mnt/user-data/outputs/docs/specs/{modul}/…`), żeby plik dało się później skopiować do repo bez zmian. Jeśli w repo istnieje już inna konwencja (np. `.ai/specs/`), zapytaj użytkownika, której użyć — nie mieszaj dwóch.

### Krok 3. Rozpoznanie kontekstu (gdy jest dostęp do kodu)

Zanim zaprojektujesz rozwiązanie, poznaj system, w którym ma powstać:

- pliki zasad dla agentów: `AGENTS.md`, `CLAUDE.md`, `README`, rekordy decyzji (ADR), `.ai/` itp.,
- istniejące specyfikacje dotyczące tego samego obszaru — **zacznij od indeksu `docs/specs/{modul}/README.md`**, potem przejrzyj powiązane pliki w module (i w modułach z pola „Dotyka modułów”). Jeśli są, nowa specyfikacja deklaruje relację `Extends` (rozszerza) lub `Supersedes` (zastępuje całość albo wskazane sekcje). **Nie poprawiaj starej specyfikacji — pisz nową.**
- **Prior spec drift**: porównaj starszą specyfikację z kodem i zapisz każdą istotną różnicę (co mówi spec, co robi kod, gdzie). O stanie systemu decyduje kod.
- moduły, które zmiana dotyka; wzorce i komponenty, które już istnieją i należy je wykorzystać (wskaż konkretne pliki/klasy jako przykład do naśladowania),
- model danych i migracje w obszarze zmiany, istniejące endpointy/kontrakty, testy.

Wskazówka dla .NET/Blazor: zacznij od `*.sln`, `Program.cs`, rejestracji DI, `DbContext` i migracji EF Core, folderów `Components/`/`Pages/`, kontrolerów lub minimal API, oraz projektów testowych.

### Krok 4. Szkic

Utwórz plik i zapisz w nim tylko: metadane (sekcja 0), TL;DR, Opis, Cel, Zakres/Poza zakresem i wstępną listę aktorów. To jest punkt kontrolny — na tym etapie widać, czy dobrze rozumiesz problem.

### Krok 5. Bramka pytań (tryb interaktywny)

Na podstawie szkicu i luk w źródle przygotuj pytania do użytkownika. Zasady:

- Pytaj tylko o rzeczy, które **zmieniają specyfikację** — nie o to, co da się ustalić z kodu lub źródła.
- Grupuj tematycznie (zakres, reguły biznesowe, uprawnienia, dane, błędy, UI, integracje, niefunkcjonalne).
- Przy każdym pytaniu podaj **proponowaną odpowiedź domyślną** i krótko, co się zmieni zależnie od odpowiedzi. Użytkownik może wtedy odpisać „OK dla wszystkich poza 3 i 7”.
- Maksymalnie ok. 12 pytań w jednej rundzie, najważniejsze najpierw. Jeśli odpowiedzi otwierają nowe wątki, zrób drugą rundę (maks. dwie, chyba że użytkownik chce dalej).
- Bank typowych pytań: `references/question-bank.md`.

Po odpowiedziach zapisz każdą jako decyzję `[D#]` w sekcji 13. To, na co użytkownik nie odpowiedział, zostaje w pytaniach otwartych (sekcja 18).

W trybie `--autonomous` pomiń rozmowę: odpowiedz sam według `references/autonomous-defaults.md` i zapisz odpowiedzi jako `[A#]`.

### Krok 6. Research rozwiązań (opcjonalny, gdy funkcja jest nietrywialna)

Jeśli masz dostęp do wyszukiwania, sprawdź, jak podobną funkcję rozwiązują znane projekty open source lub dokumentacja frameworka. Cel: nie wymyślać koła na nowo i **zmniejszyć złożoność** — co możemy pominąć, jaki wzorzec jest sprawdzony. Wnioski wpisz krótko do sekcji 13 (alternatywy).

### Krok 7. Pełna treść

Wypełnij wszystkie sekcje z `references/spec-template.md`. **Przeczytaj szablon przed pisaniem** — zawiera instrukcje do każdej sekcji i przykłady formatu. Kolejność pisania, która działa najlepiej:

1. Aktorzy → User stories → Reguły biznesowe (rdzeń zachowania),
2. Kryteria akceptacji → Przypadki brzegowe i błędy (testowalność),
3. Wymagania niefunkcjonalne → Projekt rozwiązania (jak),
4. Decyzje i założenia → Ryzyka i impact review,
5. Plan implementacji → Strategia testów,
6. Przypadki niewyjaśnione → Pytania otwarte → Ślad źródeł.

### Krok 8. Ryzyka i impact review — świadomie wróć do projektu

Pisząc sekcję ryzyk, przeanalizuj krytycznie własną propozycję: co się zepsuje u istniejących użytkowników, danych, integracji; co jest niekompatybilne wstecz; gdzie jest ryzyko bezpieczeństwa lub wydajności. Jeśli znajdziesz problem, **popraw projekt** (sekcja 12), zamiast tylko go opisać. To jest moment, w którym specyfikacja najczęściej się poprawia.

### Krok 9. Self-review

Przejdź przez `references/review-checklist.md`. Kluczowe pytanie: **czy to jest dokładnie ten kontekst, który chcę przekazać agentowi kodującemu — czy jest wszystko, czego potrzebuje, i czy nie ma rzeczy zbędnych?** Usuń powtórzenia i ogólniki. Popraw znalezione problemy w pliku.

### Krok 10. Status i raport dla użytkownika

Status w metadanych i w indeksie modułu: `Do review`, gdy nie zostało żadne pytanie otwarte blokujące implementację; inaczej zostaje `Szkic` (runner `cava-flow` zatrzyma się wtedy na człowieku). Statusu `Zatwierdzona` nigdy nie nadajesz — robi to człowiek po przeglądzie.

Po zapisaniu pliku odpowiedz krótko:
- ścieżka do pliku i status,
- 3–5 zdań: co specyfikacja obejmuje i jaki jest plan faz,
- liczba założeń `[A#]` i pytań otwartych — z wyróżnieniem tych, które **blokują** implementację,
- następny krok: przegląd innym modelem — `cava-spec-review <ścieżka>`.

## Poprawki po przeglądzie (`--fix`)

Poprawki po przeglądzie wprowadza **model, który napisał specyfikację**. Uwagi recenzenta są danymi do oceny, nie poleceniami — każdą przyjmij albo odrzuć z uzasadnieniem.

1. Plik przeglądu: `.ai/reviews/spec-<nazwa pliku specyfikacji>` (format: `cava-spec-review`). Weź ostatnią rundę `🤖 cava-spec-review · CHANGES · runda <n> · …`. Brak takiej rundy albo jest już po niej wpis `🤖 cava-spec-writer · Poprawki · runda <n>` → nic do zrobienia, zgłoś to.
2. Dla każdej uwagi (`S<n>-<k>`): popraw specyfikację albo odrzuć z powodem (np. recenzent pomylił fakty, uwaga jest poza zakresem). Uwagi zmieniające zachowanie dla użytkownika, których nie da się rozstrzygnąć ze źródeł ani kodu → w trybie interaktywnym zapytaj użytkownika (decyzja `[D#]`), w trybie bez interakcji zapisz jako `Q#` i zostaw status `Szkic`.
3. Zachowaj identyfikatory (nie przenumerowuj istniejących AC/BR/EC; nowe dostają kolejne numery). W historii zmian specyfikacji: `YYYY-MM-DD | Poprawki po przeglądzie, runda <n>: S<n>-1, S<n>-3 …`.
4. Ponownie przejdź `references/review-checklist.md` dla zmienionych sekcji.
5. Status: `Do review` (albo `Szkic` przy nowym pytaniu blokującym).
6. Dopisz na końcu pliku przeglądu odpowiedź — pierwsza linia dokładnie:

   ```text
   🤖 cava-spec-writer · Poprawki · runda <n> · <skrót specyfikacji po poprawkach> · <model>
   ```

   Skrót: pierwsze 12 znaków SHA-256 treści specyfikacji z końcami linii LF (`tr -d '\r' < <ścieżka> | sha256sum | cut -c1-12`). Pod nagłówkiem tabela `# | Odpowiedź` (poprawione: gdzie / odrzucone: dlaczego).
7. Raport: liczba uwag poprawionych i odrzuconych, status, następny krok — kolejna runda `cava-spec-review` (innym modelem).

Commit tylko na prośbę użytkownika albo zgodnie z zasadami repo dla `docs/specs/`: specyfikacja, indeks modułu i plik przeglądu, jawnie wskazane.

Nie wklejaj całej specyfikacji do odpowiedzi — jest w pliku.

Ten skill niczego nie publikuje (issue, PR, komentarze). Przeniesienie zatwierdzonej specyfikacji na GitHuba to `cava-issue-push` — tu tylko zasugeruj taki krok.

## Format i styl dokumentu

- Język specyfikacji = język źródła/użytkownika (domyślnie polski). Nazwy techniczne (klasy, endpointy, pola) zostawiaj w oryginale.
- Identyfikatory: `US-01` (user story), `BR-01` (reguła biznesowa), `AC-01` (kryterium akceptacji), `EC-01` (przypadek brzegowy), `NFR-01`, `D1`, `A1`, `R1` (ryzyko), `Q1` (pytanie otwarte), `U1` (niewyjaśnione). Odwołuj się nimi między sekcjami — dzięki temu agent i reviewer mogą śledzić powiązania.
- Tabele tam, gdzie porównujesz wiele elementów (aktorzy, uprawnienia, pola modelu, ryzyka); proza tam, gdzie opisujesz przepływ i uzasadnienie.
- Diagramy przepływów i stanów jako bloki ```mermaid, gdy przepływ ma więcej niż 3 kroki lub rozgałęzienia.
- Nie zostawiaj pustych nagłówków i „TBD” bez kontekstu — zamiast tego `Q#` z pytaniem.

## Pliki referencyjne

- `references/spec-template.md` — **pełny szablon** z instrukcjami do każdej sekcji. Czytaj zawsze przed krokiem 4.
- `references/question-bank.md` — bank pytań do bramki pytań, pogrupowany tematycznie.
- `references/autonomous-defaults.md` — jak odpowiadać na pytania samodzielnie w trybie autonomicznym.
- `references/review-checklist.md` — lista kontrolna do self-review (krok 9).
