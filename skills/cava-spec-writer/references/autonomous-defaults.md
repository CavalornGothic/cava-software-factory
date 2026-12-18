# Domyślne decyzje w trybie autonomicznym

Gdy użytkownik poprosił o tryb bez pytań, sam odpowiadasz na pytania z bramki. Każdą odpowiedź zapisujesz jako założenie `[A#]` z kolumną „skutek, jeśli fałszywe”. Nigdy nie zapisuj takich odpowiedzi jako decyzji `[D#]` — decyzję podejmuje człowiek.

Kolejność, według której wybierasz odpowiedź:

1. **Źródło i kod mają pierwszeństwo.** Jeśli odpowiedź da się wyprowadzić ze źródła lub istniejącego kodu/specyfikacji, użyj jej i zacytuj miejsce.
2. **Kompatybilność wstecz.** Wybieraj rozwiązanie, które nie łamie istniejących danych, API, skryptów ani przyzwyczajeń użytkowników (nowe pola nullable, nowe endpointy zamiast zmiany starych, zachowanie starych ścieżek z przekierowaniem).
3. **Najmniejszy zakres, który realizuje cel.** Gdy masz wątpliwość, czy coś wchodzi w zakres — wpisz to do „Poza zakresem” z adnotacją, że można dodać później.
4. **Istniejący wzorzec ponad nowy.** Rób tak, jak system robi to już w podobnym miejscu.
5. **Bezpieczniejsza opcja.** Przy uprawnieniach — węższe; przy danych — bez usuwania fizycznego; przy błędach — jawny komunikat zamiast cichego pominięcia; przy liczbach — parametr konfigurowalny zamiast stałej w kodzie.
6. **Odwracalność.** Preferuj rozwiązania, które łatwo wycofać (feature flag, migracja z krokiem w dół).

Jeśli pytanie dotyczy kwestii biznesowej, której nie da się rozsądnie założyć (cena, termin prawny, kto zatwierdza) — **nie zgaduj**: zostaw je jako pytanie otwarte `Q#` z kolumną „Blokuje” i zaznacz to w raporcie końcowym.
