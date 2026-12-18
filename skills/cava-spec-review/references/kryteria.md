# Kryteria przeglądu specyfikacji

## Dla agenta kodującego
- [ ] Wiadomo, co zbudować i gdzie: moduł, pliki i wzorce do naśladowania istnieją w kodzie i są wskazane.
- [ ] Nie ma miejsc, w których agent musiałby zgadywać (niejasne reguły, „TBD” bez `Q#`).
- [ ] Brak treści zbędnych: powtórzeń, ogólników, opisu każdej linijki kodu.

## Źródła
- [ ] Wymagania, reguły i AC mają znaczniki `[Z#]`, `[A#]`, `[D#]`.
- [ ] Nic nie jest dopisane „po cichu” — treść spoza źródeł jest założeniem albo decyzją.
- [ ] Sprzeczności w źródłach są jawne (`U#`/`Q#`), nie rozstrzygnięte bez śladu.
- [ ] Założenia `[A#]` są rozsądne; te, które zmieniają zachowanie dla użytkownika, powinny być pytaniami.

## Zachowanie
- [ ] Każdy aktor ma user story; każda user story ma pełną formę i co najmniej jedno AC.
- [ ] Każde AC jest testowalne (GIVEN/WHEN/THEN, obserwowalny wynik) i opisuje jedno zachowanie.
- [ ] Przypadki brzegowe: puste dane, granice, duplikaty, równoległość, brak uprawnień, awarie zależności, częściowy sukces.
- [ ] Ekrany mają stany: ładowanie, pusty, błąd, sukces, brak uprawnień.
- [ ] Liczby, progi i terminy są w regułach biznesowych.

## Spójność
- [ ] Identyfikatory unikalne; odwołania między sekcjami istnieją.
- [ ] Zakres i „poza zakresem” nie przeczą user stories ani fazom.
- [ ] Model danych obsługuje reguły i AC; kontrakty API pokrywają akcje z user stories.
- [ ] Słownik: jedno pojęcie, jedno znaczenie.

## Zgodność z kodem
- [ ] Sekcja „Projekt rozwiązania” zgadza się z kodem (klasy, tabele, endpointy istnieją albo są jawnie nowe).
- [ ] Prior spec drift opisany, gdy obszar ma starsze specyfikacje.
- [ ] Relacje `Extends`/`Supersedes` wskazują istniejące pliki.

## Ryzyka i plan
- [ ] Impact review: istniejące dane, użytkownicy, integracje, kompatybilność wstecz.
- [ ] Ryzyka mają mitygacje albo są jawnie otwarte.
- [ ] Fazy w kolejności zależności, nagłówki `### Faza N: <nazwa>` (czyta je `cava-issue-push`), każda z Definition of Done.
- [ ] Każde AC jest przypisane do fazy i poziomu testów.
- [ ] Pytania otwarte mają proponowaną odpowiedź i informację, czy blokują (i którą fazę).
