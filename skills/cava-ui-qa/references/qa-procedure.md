# Procedura QA UI (agent-browser)

Ten plik jest kopiowany do repozytorium jako `.ai/ui-qa/README.md` (z uzupełnionymi danymi projektu), żeby każdy agent — także bez skilla — wykonywał QA tak samo. `cava-issue` korzysta z niego w etapie 5.

QA UI to **jednorazowa weryfikacja zmiany przez agenta**, nie test regresji. Wynik zależy od przebiegu i nie zastępuje testów automatycznych.

## Kiedy

- diff obejmuje UI: `.razor`, `.razor.cs`, `.razor.css`, `.cshtml`, `.css`, pliki w `wwwroot/`, komponenty/strony;
- albo kryteria akceptacji opisują zachowanie widoczne dla użytkownika (nawet gdy zmiana jest w backendzie).

W pozostałych przypadkach: `NOT_RUN (zmiana bez wpływu na UI)`.

## Warunki wstępne

- `.ai/ui-qa/config.json` istnieje (setup `cava-ui-qa`);
- Docker działa (gdy baza w kontenerze), `agent-browser` zainstalowany (`agent-browser --version`).

Brak któregokolwiek → `NOT_RUN (<przyczyna>)` + prośba o ręczne sprawdzenie w podsumowaniu PR. **Nigdy** nie testuj na bazie deweloperskiej ani produkcyjnej i nigdy nie zapisuj `PASS` bez przejścia scenariuszy.

## 1. Scenariusze

Z kryteriów akceptacji (specyfikacja `AC-…` albo kryteria z issue) wypisz scenariusze UI do `.ai/gate/out/ui/scenarios.md`:

```markdown
### S1 (AC-03): Operator nie może przekroczyć limitu wagowego naczepy
- Użytkownik: operator
- Dane: naczepa N-1 z limitem 24 t (seed)
- Kroki: Plan załadunku → dodaj 3 palety po 9 t → Zapisz
- Oczekiwane: komunikat „Przekroczono limit wagowy naczepy (27 t / 24 t)”, plan niezapisany
```

Scenariusz = jedno zachowanie. Dodaj przynajmniej jeden scenariusz negatywny (błąd, brak uprawnień), jeśli kryteria go opisują. Dane potrzebne do scenariusza, których nie ma w seedzie, dodaj do plików seed (to część infrastruktury testowej w tym PR) albo utwórz w trakcie scenariusza przez UI.

## 2. Uruchomienie

```bash
pwsh .ai/scripts/app-up.ps1          # URL w .ai/ui-qa/run/url.txt
```

Błąd uruchomienia → popraw, jeśli to Twoja zmiana (np. wyjątek przy starcie); inaczej `FAIL (aplikacja nie startuje)` z fragmentem `.ai/ui-qa/run/app.log`.

## 3. Przejście scenariuszy

Używaj osobnej sesji przeglądarki dla worktree, żeby równoległe zadania sobie nie przeszkadzały:

```bash
S=issue-<nr>                                   # nazwa sesji
URL=$(cat .ai/ui-qa/run/url.txt)
agent-browser --session $S set viewport 1440 900
agent-browser --session $S open "$URL/__test/login?user=operator&returnUrl=/plan-zaladunku"   # wariant A logowania
agent-browser --session $S snapshot -i         # elementy interaktywne z referencjami @e1, @e2…
agent-browser --session $S wait --text "Plan załadunku"                    # strona gotowa
agent-browser --session $S find label "Waga palety" fill "9"
agent-browser --session $S find role button click --name "Zapisz"
agent-browser --session $S wait --text "Przekroczono limit wagowy"         # oczekiwany efekt
agent-browser --session $S snapshot -i
agent-browser --session $S screenshot .ai/gate/out/ui/S1-desktop.png
agent-browser --session $S set viewport 390 844
agent-browser --session $S screenshot .ai/gate/out/ui/S1-mobile.png
agent-browser --session $S errors              # błędy JS strony
agent-browser --session $S console             # log konsoli
agent-browser --session $S close
```

Zasady:
- **Referencje `@e…` są ważne tylko dla ostatniego `snapshot`.** Po każdej akcji zmieniającej stronę zrób nowy `snapshot`.
- Szukaj elementów po roli i etykiecie (`find role button click --name "Zapisz"`, `find label "Waga" fill "9"`, `find text "…" click`) albo przez referencje z `snapshot` — nie po pozycji ani kruchych selektorach CSS.
- Po każdej akcji czekaj na **konkretny efekt**: `wait --text "…"`, `wait --url "**/sciezka"`, `wait @eN`. **Nie używaj `wait --load networkidle`** — w Blazor Server połączenie SignalR utrzymuje ruch sieciowy i czekanie się nie skończy. Stałe `wait 2000` tylko przy diagnozie.
- Pełna, zgodna z wersją dokumentacja narzędzia: `agent-browser skills get core` (przeczytaj raz na sesję, zamiast zgadywać flagi).
- **Blazor Server / Interactive Server:** strona bywa najpierw prerenderowana, a interaktywna dopiero po nawiązaniu połączenia SignalR. Kliknięcie w tym oknie bywa ignorowane. Jeśli po akcji oczekiwany efekt nie pojawił się w czasie `wait`, ponów akcję **raz**; drugi brak efektu to wynik scenariusza, nie problem narzędzia.
- **Sygnały błędu niezależne od scenariusza** (każdy = `FAIL`): widoczny pasek błędu Blazora (`#blazor-error-ui`), komunikat o utracie połączenia/ponownym łączeniu, strona błędu 500, wyjątki w `errors`, wyjątki w `.ai/ui-qa/run/app.log` z czasu scenariusza.
- Stan strony sprawdzaj przez `snapshot`/`get text`/`is visible` (tanio, precyzyjnie). Zrzuty to **dowód dla recenzenta**, nie sposób sprawdzania: desktop 1440×900 dla każdego scenariusza na końcu, mobile 390×844 dla zmian układu. Nazwy `S<n>-desktop.png`, `S<n>-mobile.png`.

## 4. Zatrzymanie — zawsze

```bash
pwsh .ai/scripts/app-down.ps1
```

Także po błędzie w trakcie QA. Zostawione kontenery zajmują pamięć i porty.

## 5. Raport

`.ai/gate/out/ui/report.md`:

```markdown
**QA UI: PASS | FAIL | NOT_RUN** · commit `abc12345` · użytkownicy: operator, viewer

| Scenariusz | Wynik | Dowód | Uwagi |
|---|---|---|---|
| S1 (AC-03) limit wagowy | PASS | S1-desktop.png, S1-mobile.png | komunikat zgodny |
| S2 (AC-04) brak uprawnień | FAIL | S2-desktop.png | przycisk „Zapisz” widoczny dla viewer |

Błędy strony / aplikacji: brak | <lista>
```

Wynik całości: `FAIL`, gdy którykolwiek scenariusz `FAIL`. W komentarzu dziennika PR (Bramka) dodaj wiersz `ui-qa` i treść raportu. Zrzuty zostają lokalnie w worktree (`.ai/gate/out/ui/`) — w komentarzu podaj ich nazwy.

`FAIL` ze zmiany → wróć do implementacji (GREEN), potem powtórz QA. Scenariusze, które dobrze sprawdziły ważny przepływ, wypisz w podsumowaniu PR jako kandydatów na przyszłe testy automatyczne.
