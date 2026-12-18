# Bank pytań do bramki pytań

Nie zadawaj wszystkich. Wybierz te, na które źródło i kod **nie odpowiadają**, a odpowiedź **zmieni specyfikację**. Przy każdym podaj proponowaną odpowiedź domyślną.

Format pytania w rozmowie:

> **3. Co z zaproszeniami utworzonymi przed zmianą?**
> Propozycja: zostają bez paczki (pole puste), nowe zawsze dostają paczkę.
> Zmienia: model danych (nullable vs migracja danych), raport skuteczności.

## Zakres i cel
- Jaki jest jeden najważniejszy efekt, po którym poznamy, że funkcja działa?
- Co ktoś mógłby uznać za część tej zmiany, a tak nie jest?
- Czy to wersja docelowa, czy pierwsza iteracja (MVP)? Co odkładamy na później?
- Czy istnieje termin lub zdarzenie, które wymusza zakres?

## Aktorzy i uprawnienia
- Kto dokładnie wykonuje każdą akcję? Czy są role, które widzą, ale nie mogą zmieniać?
- Czy ktoś musi zatwierdzać (akceptacja, workflow)?
- Kto dostaje powiadomienia i jakim kanałem?
- Czy są aktorzy systemowi (harmonogram, integracja), którzy wyzwalają akcje?

## Reguły biznesowe
- Skąd pochodzą liczby, progi i terminy — stała czy parametr konfigurowalny? Kto może go zmieniać?
- Jak liczone są terminy (dni robocze/kalendarzowe, strefa czasowa, od którego zdarzenia)?
- Jakie są statusy obiektu i kto/co zmienia status?
- Co dzieje się, gdy reguła zostanie naruszona — blokada, ostrzeżenie, zapis do logu?

## Dane
- Co z istniejącymi danymi (migracja, wartości domyślne, zostawić puste)?
- Czy dane są wrażliwe (dane osobowe, finansowe)? Jak długo je przechowujemy?
- Co jest źródłem prawdy, gdy te same dane są w kilku systemach?
- Czy usuwanie jest fizyczne, czy logiczne (soft delete)? Czy potrzebna historia zmian/audyt?

## Błędy i przypadki brzegowe
- Co ma zobaczyć użytkownik, gdy operacja się nie uda?
- Co przy częściowym sukcesie operacji masowej?
- Co, gdy dwie osoby edytują to samo jednocześnie?
- Czy operację można bezpiecznie powtórzyć (idempotencja)?

## UI / UX
- Gdzie w aplikacji użytkownik zaczyna ten przepływ (menu, przycisk, link z powiadomienia)?
- Co widzi przy pustej liście / pierwszym użyciu?
- Czy potrzebne są filtry, sortowanie, eksport, akcje masowe?
- Jakie są teksty komunikatów — czy mają być dosłowne (np. wymagane w danym języku)?

## Integracje i technika
- Czy zmiana dotyka zewnętrznych systemów (ERP, poczta, API partnera)? Synchronicznie czy asynchronicznie?
- Czy publiczne API/kontrakty muszą pozostać kompatybilne wstecz?
- Czy jest istniejący wzorzec w kodzie, którego mamy się trzymać (lub którego unikać)?
- Czy potrzebny jest feature flag / stopniowe wdrożenie?

## Niefunkcjonalne
- Jaki wolumen danych i liczba użytkowników są realne za rok?
- Czy są wymagania wydajnościowe (czas odpowiedzi, czas przetwarzania)?
- Wymogi prawne/compliance (RODO, AI Act, przepisy branżowe, polityki firmy)?
- Czy funkcja musi działać offline / na urządzeniach mobilnych?
