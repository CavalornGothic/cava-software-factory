# Lista kontrolna self-review

Przejdź po kolei. Każdy znaleziony problem popraw w pliku, zanim oddasz specyfikację.

## Kontekst dla agenta
- [ ] Czy to jest dokładnie ten kontekst, który chcę przekazać agentowi kodującemu?
- [ ] Czy jest tu wszystko, czego potrzebuje, żeby nie robić researchu drugi raz (wskazane pliki, wzorce, kontrakty)?
- [ ] Czy nie ma tu rzeczy zbędnych: powtórzeń, ogólników („system powinien być wydajny”), opisu każdej linijki kodu?

## Źródło i uczciwość
- [ ] Każde wymaganie, reguła i AC ma znacznik [Z#], [A#] lub [D#].
- [ ] Nie ma treści dopisanych „po cichu” — wszystko spoza źródła jest założeniem lub decyzją.
- [ ] Każdy fakt ze źródła jest w śladzie źródeł: użyty albo świadomie pominięty z powodem.
- [ ] Sprzeczności w źródle są wypisane (U# / Q#), a nie rozstrzygnięte bez śladu.
- [ ] Odstępstwa od źródła są jawne i uzasadnione.

## Kompletność zachowania
- [ ] Każdy aktor występuje w co najmniej jednej user story.
- [ ] Każda user story ma pełną formę (kto, sytuacja, chce, aby, co widzi, co robi system, co dalej) i co najmniej jedno AC.
- [ ] Każde AC jest testowalne (GIVEN/WHEN/THEN, obserwowalny rezultat) i opisuje jedno zachowanie.
- [ ] Liczby, progi i terminy są w regułach biznesowych, nie rozsiane w tekście.
- [ ] Przypadki brzegowe pokrywają: puste dane, granice, duplikaty, równoległość, brak uprawnień, awarie zależności, częściowy sukces.
- [ ] Każdy ekran ma opisane stany: ładowanie, pusty, błąd, sukces, brak uprawnień.

## Spójność
- [ ] Pojęcia są używane zgodnie ze słownikiem — jedno słowo, jedno znaczenie.
- [ ] Identyfikatory (US, AC, BR, EC…) są unikalne, a odwołania między sekcjami istnieją.
- [ ] Zakres i „poza zakresem” nie przeczą user stories ani planowi faz.
- [ ] Model danych obsługuje wszystkie reguły i AC; kontrakty API pokrywają wszystkie akcje z user stories.

## Ryzyka i plan
- [ ] Impact review sprawdza istniejące dane, użytkowników, integracje i kompatybilność wstecz.
- [ ] Ryzyka mają mitygacje albo są jawnie oznaczone jako otwarte.
- [ ] Fazy są w kolejności zależności, każda dostarcza sprawdzalny kawałek zachowania i ma Definition of Done.
- [ ] Każde AC jest przypisane do jakiejś fazy i jakiegoś poziomu testów.

## Miejsce zapisu
- [ ] Plik leży w `docs/specs/{modul}/` z właściwym modułem (bez bliskiego duplikatu istniejącego katalogu).
- [ ] Indeks modułu `README.md` ma wiersz dla tej specyfikacji z poprawnym statusem i relacjami.
- [ ] Pole „Dotyka modułów” w metadanych jest wypełnione, jeśli zmiana wychodzi poza moduł.

## Pytania
- [ ] Każde pytanie otwarte ma proponowaną odpowiedź i informację, czy blokuje implementację.
- [ ] Nie ma pustych nagłówków ani „TBD” bez Q#.
