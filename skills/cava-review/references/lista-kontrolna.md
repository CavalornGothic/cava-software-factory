# Lista kontrolna przeglądu (gdy projekt nie ma `CODE_REVIEW.md`)

## Wymagania i zakres
- [ ] Każde kryterium akceptacji z zakresu (specyfikacja + faza albo issue) jest zrealizowane.
- [ ] Każde kryterium ma test; nazwa testu wskazuje kryterium (`AC-03`).
- [ ] Przypadki brzegowe (EC) i reguły biznesowe (BR) ze specyfikacji są obsłużone.
- [ ] Zmiana nie wychodzi poza issue i wskazane fazy; brak „przy okazji” poprawek.
- [ ] Odstępstwa od specyfikacji opisane w dzienniku są uzasadnione i nie łamią AC.

## Poprawność
- [ ] Logika zgodna z regułami; brak błędów o jeden, odwróconych warunków, pominiętych gałęzi.
- [ ] Błędy obsłużone tak jak w istniejącym kodzie; brak połykania wyjątków.
- [ ] Współbieżność i transakcje: brak wyścigów przy zapisie, spójność danych.
- [ ] Kompatybilność wstecz: API, schemat bazy, istniejące dane, skrypty.

## Bezpieczeństwo
- [ ] Nowe akcje sprawdzają uprawnienia tak jak istniejące.
- [ ] Wejście użytkownika walidowane; brak SQL/HTML/command injection.
- [ ] Brak sekretów, connection stringów, danych osobowych w kodzie, testach, logach i dzienniku.

## Testy
- [ ] Testy sprawdzają zachowanie (asercje na wyniku), nie tylko to, że coś się wywołało.
- [ ] Brak testów, które przechodzą zawsze (puste asercje, złapane wyjątki).
- [ ] Testy w projekcie testów modułu, według istniejących wzorców.

## Konwencje projektu
- [ ] Wzorcowe pliki i granice z `AGENTS.md` zachowane (migracje, zależności, CI, pliki generowane).
- [ ] .NET: `async` z `CancellationToken` tam, gdzie wzorzec repo go przekazuje; brak `.Result`/`.Wait()`; `DbContext` zgodnie ze wzorcem repo; brak ręcznie edytowanych wdrożonych migracji.
- [ ] Brak martwego kodu, zakomentowanych bloków, `TODO` bez issue.
