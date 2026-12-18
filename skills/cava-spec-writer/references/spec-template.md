# Szablon specyfikacji

Instrukcje w blokach `> ...` są dla Ciebie — **nie przepisuj ich do specyfikacji**. Sekcje oznaczone **[RDZEŃ]** są obowiązkowe zawsze (także w trybie `--lite`). Pozostałe wypełniaj w pełnym trybie; jeśli sekcja nie dotyczy zmiany, zostaw nagłówek i jedno zdanie, dlaczego.

## Spis sekcji

0. Metadane [RDZEŃ]
1. TL;DR [RDZEŃ]
2. Opis (kontekst i problem) [RDZEŃ]
3. Cel i miary sukcesu [RDZEŃ]
4. Zakres i poza zakresem [RDZEŃ]
5. Słownik pojęć
6. Aktorzy [RDZEŃ]
7. User stories i przypadki użycia [RDZEŃ]
8. Reguły biznesowe
9. Kryteria akceptacji [RDZEŃ]
10. Przypadki brzegowe i obsługa błędów [RDZEŃ]
11. Wymagania niefunkcjonalne i ograniczenia
12. Projekt rozwiązania
13. Decyzje i założenia [RDZEŃ]
14. Ryzyka i impact review
15. Plan implementacji
16. Strategia testów
17. Przypadki niewyjaśnione [RDZEŃ]
18. Pytania otwarte [RDZEŃ]
19. Ślad źródeł
20. Historia zmian

---

```markdown
# [Tytuł funkcji — rzeczownikowo, np. „Partie zaproszeń w panelu operatora”]

## 0. Metadane

| Pole | Wartość |
|---|---|
| Status | Szkic / Do review / Zatwierdzona / W implementacji / Wdrożona / Odrzucona |
| Data | YYYY-MM-DD |
| Autor | [imię] + agent |
| Źródła | Z1: [nazwa/link], Z2: … |
| Powiązania | Issue/epik: …; Extends: [ścieżka] / Supersedes: [ścieżka, sekcje] / brak |
| Moduł | [slug katalogu, np. plan-zaladunku] |
| Dotyka modułów | [inne moduły, np. transport] / brak |
| Typ zmiany | Nowa funkcja / Zmiana istniejącej / Integracja / Refaktor |
| Tryb powstania | Interaktywny / Autonomiczny |

> Jeśli zmiana dotyczy obszaru z istniejącą specyfikacją, dodaj podsekcję:

### Prior spec drift
- [plik spec, sekcja]: specyfikacja mówi X. Kod robi Y ([ścieżka:linie]).

## 1. TL;DR

> 3–5 zdań: co budujemy, dla kogo, dlaczego teraz, jaki jest najważniejszy efekt i w ilu fazach. Ktoś, kto przeczyta tylko to, ma wiedzieć, o czym jest dokument.

## 2. Opis (kontekst i problem)

> Jak jest dziś (stan obecny, obejścia, ręczne procesy) i dlaczego to problem. Kto odczuwa ból i jak często. Opieraj się na faktach ze źródła z odwołaniami [Z#]. Bez rozwiązania — tylko problem.

## 3. Cel i miary sukcesu

**Cel biznesowy:** [jedno zdanie]

| Miara | Wartość docelowa | Jak zmierzymy | Źródło |
|---|---|---|---|
| np. czas obsługi zgłoszenia | < 2 min | log zdarzeń | [Z1.4] |

> Jeśli źródło nie podaje miar, zaproponuj je jako [A#]. Cel to efekt, nie funkcja („operator wie, kto opublikował termin bez ręcznego liczenia”, nie „dodać tabelę”).

## 4. Zakres i poza zakresem

### W zakresie
- [konkretny element zachowania lub artefaktu] [Z#]

### Poza zakresem
- [czego ta zmiana świadomie NIE robi i dlaczego / w której przyszłej zmianie] 

> Poza zakresem jest równie ważne jak zakres — chroni przed dopisywaniem funkcji przez agenta. Wpisz tu rzeczy, które ktoś mógłby rozsądnie założyć, że wchodzą.

## 5. Słownik pojęć

| Pojęcie | Znaczenie w tym dokumencie | Uwagi / synonimy |
|---|---|---|

> Każde pojęcie domenowe, które może być różnie rozumiane (np. „zlecenie”, „partia”, „awizacja”, „aktywny”). Jedno pojęcie = jedno znaczenie w całym dokumencie.

## 6. Aktorzy

| Aktor | Typ | Uprawnienia w tej funkcji | Motywacja / czego potrzebuje | Źródło |
|---|---|---|---|---|
| Operator | Człowiek (rola) | tworzy, przegląda, wstrzymuje | … | [Z1.2] |
| Scheduler | System | uruchamia przeliczenie co noc | … | [A1] |

> Uwzględnij aktorów systemowych (zadania cykliczne, integracje, inne serwisy) i aktorów pośrednich (ktoś, kto dostaje powiadomienie).

## 7. User stories i przypadki użycia

> Każda historia w pełnej formie. Bez tego agent zbuduje CRUD. Pisz osobno ścieżkę główną i alternatywne.

### US-01: [krótki tytuł]

- **Kto:** [aktor]
- **Sytuacja:** [w jakim momencie / kontekście się znajduje]
- **Chce:** [co chce zrobić]
- **Aby:** [jaki efekt biznesowy osiąga]
- **Co widzi:** [jaki efekt widzi na ekranie / w odpowiedzi]
- **Co robi system po drodze:** [walidacje, zapisy, powiadomienia, zdarzenia]
- **Co dalej:** [następny krok użytkownika lub systemu]
- **Źródło:** [Z#] / [A#]

**Przebieg główny:**
1. …
2. …

**Przebiegi alternatywne:**
- 2a. [warunek] → [co się dzieje]

**Kryteria akceptacji:** AC-01, AC-02

> Jeśli przepływ ma rozgałęzienia, dodaj diagram:

```mermaid
flowchart TD
  A[Start] --> B{Warunek}
  B -- tak --> C[...]
  B -- nie --> D[...]
```

## 8. Reguły biznesowe

| ID | Reguła | Kiedy obowiązuje | Źródło |
|---|---|---|---|
| BR-01 | Zaproszenia wychodzą w paczkach po 20 | zawsze przy tworzeniu | [Z1.5] |

> Reguły to stałe prawdy domeny niezależne od ekranu: limity, progi, terminy, wyliczenia, zależności statusów. Liczby nigdy nie „na sztywno” w treści user stories — tutaj, z nazwą i źródłem (parametr konfiguracyjny vs stała).

### Statusy i przejścia (jeśli dotyczy)

```mermaid
stateDiagram-v2
  [*] --> Szkic
  Szkic --> Wysłane
```

| Z | Do | Kto/co wyzwala | Warunek |
|---|---|---|---|

## 9. Kryteria akceptacji

> Testowalne, jednoznaczne, jedno zachowanie na kryterium. Każde powiązane z US lub BR. Agent kodujący i tester mają z nich wyprowadzić testy.

### AC-01 (US-01, BR-01): [tytuł]
- **GIVEN** [stan początkowy]
- **WHEN** [akcja]
- **THEN** [obserwowalny rezultat]
- **AND** [dodatkowy rezultat, jeśli potrzebny]

## 10. Przypadki brzegowe i obsługa błędów

| ID | Sytuacja | Oczekiwane zachowanie | Komunikat dla użytkownika | Źródło |
|---|---|---|---|---|
| EC-01 | Brak połączenia z usługą X | ponów 3×, potem status „błąd” | „Nie udało się…” | [A3] |

> Myśl kategoriami: puste dane, wartości graniczne (0, max, ujemne), duplikaty, równoległe edycje, brak uprawnień, sesja wygasła, timeout/awaria zależności, częściowy sukces operacji masowej, strefy czasowe i daty, znaki specjalne/długie teksty, ponowne wysłanie (idempotencja). To różni się od „przypadków niewyjaśnionych” — tu ZNAMY odpowiedź.

## 11. Wymagania niefunkcjonalne i ograniczenia

| ID | Kategoria | Wymaganie | Jak zweryfikować | Źródło |
|---|---|---|---|---|
| NFR-01 | Wydajność | lista do 1000 rekordów < 1 s | test obciążeniowy | [A4] |

> Kategorie do rozważenia: wydajność, skalowalność, bezpieczeństwo (uwierzytelnianie, autoryzacja, dane wrażliwe), prywatność/RODO/retencja danych, audyt i logowanie, dostępność (a11y), i18n, kompatybilność wstecz (API, schemat bazy, skrypty), dostępność systemu/SLA, ograniczenia technologiczne (stack, wersje, licencje), ograniczenia prawne i organizacyjne.

## 12. Projekt rozwiązania

> Pomiń w trybie `--no-tech`. Jeśli nie masz dostępu do kodu, opieraj się na źródle i oznaczaj niewiadome jako [A#]/Q#.

### 12.1 Miejsce w architekturze
> Które moduły/warstwy dotyka zmiana, jak wpisuje się w istniejącą architekturę. Diagram komponentów, jeśli pomaga.

### 12.2 Komponenty i wzorce do wykorzystania
| Element | Gdzie istnieje | Jak użyć |
|---|---|---|
| np. serwis powiadomień | `src/Notifications/NotificationService.cs` | wzoruj się na … |

> Wskazuj konkretne pliki jako przykład do naśladowania — tak, jak senior wskazuje juniorowi „zobacz, jak to zrobiono tutaj”.

### 12.3 Przepływ danych
> Sekwencja: kto wywołuje co, co jest zapisywane, jakie zdarzenia są emitowane. Diagram sekwencji mermaid dla przepływów z więcej niż 2 uczestnikami.

### 12.4 Model danych
| Encja | Pole | Typ | Wymagane | Domyślnie | Uwagi |
|---|---|---|---|---|---|

> Relacje, indeksy, unikalności. **Migracje**: co się zmienia w schemacie, co z istniejącymi danymi, czy zmiana jest kompatybilna wstecz (np. nowa kolumna nullable zamiast NOT NULL na istniejących danych).

### 12.5 Kontrakty API / interfejsy
> Dla każdego endpointu lub interfejsu: metoda, ścieżka, uprawnienia, request, response, kody błędów. Przykład JSON. Zmiany w istniejących kontraktach oznacz wyraźnie jako ADDED / MODIFIED / REMOVED.

### 12.6 UI / UX
> Ekrany i ich elementy, przepływ między ekranami, **stany każdego ekranu** (ładowanie, pusty, błąd, sukces, brak uprawnień), walidacje formularzy po stronie klienta, teksty komunikatów. Bez kodu komponentów.

### 12.7 Integracje i zależności zewnętrzne
> Systemy zewnętrzne, kolejki, zadania cykliczne, konfiguracja (nowe zmienne środowiskowe/ustawienia — bez sekretów).

### 12.8 Bezpieczeństwo i uprawnienia
| Akcja | Kto może | Gdzie sprawdzane |
|---|---|---|

### 12.9 Delta (gdy zmiana modyfikuje istniejące zachowanie)
#### ADDED / MODIFIED / REMOVED Requirement: [nazwa]
- Opis zmiany
- Scenariusz WHEN/THEN
- Frozen by: [test charakteryzujący, który pilnuje zachowania]

## 13. Decyzje i założenia

### Decyzje (uzgodnione z użytkownikiem)
| ID | Decyzja | Uzasadnienie | Odrzucone alternatywy |
|---|---|---|---|
| D1 | … | … | … |

### Założenia (przyjęte bez potwierdzenia)
| ID | Założenie | Dlaczego tak | Skutek, jeśli fałszywe |
|---|---|---|---|
| A1 | … | … | … |

> Założenia to miejsca, które reviewer powinien zakwestionować. Kolumna „skutek, jeśli fałszywe” pokazuje, które są groźne.

### Odstępstwa od źródła
> Jeśli specyfikacja świadomie robi coś inaczej, niż mówi źródło (np. issue każe usunąć skrypt, ale to złamałoby kompatybilność wstecz) — wypisz każde odstępstwo z uzasadnieniem.

## 14. Ryzyka i impact review

| ID | Ryzyko | Prawdopodobieństwo | Wpływ | Mitygacja | Status |
|---|---|---|---|---|---|
| R1 | … | niskie/średnie/wysokie | … | … | zmitygowane w 12.4 / otwarte |

### Wpływ na istniejący system
> Kogo i co dotknie zmiana: istniejące dane, użytkownicy w trakcie procesu, integracje, raporty, uprawnienia, wydajność, inne moduły. Czy potrzebny feature flag, migracja danych, komunikacja do użytkowników, plan wycofania (rollback).

## 15. Plan implementacji

> Fazy w kolejności zależności. Każda faza dostarcza coś sprawdzalnego (najlepiej działający kawałek zachowania, nie „warstwę”). Fundamenty techniczne wprowadzaj w fazie, która ich pierwsza potrzebuje.

### Faza 1: [nazwa] — realizuje US-01, AC-01..AC-03
1. [krok]
2. [krok]

**Definition of Done fazy:** [testy przechodzą, AC spełnione, migracja odwracalna…]

### Faza 2: …

**Co można robić równolegle:** …
**Zależności między fazami:** …

## 16. Strategia testów

| Poziom | Co testujemy | Powiązane AC/EC |
|---|---|---|
| Jednostkowe | reguły BR-01..BR-03 | AC-01 |
| Integracyjne | endpoint X + baza | AC-04, EC-02 |
| E2E / ręczne | ścieżka główna US-01 | AC-01..AC-03 |

> Dane testowe, które trzeba przygotować. Scenariusz ręcznego sprawdzenia krok po kroku dla reviewera.

## 17. Przypadki niewyjaśnione

| ID | Czego nie wiemy | Gdzie w źródle jest luka | Wpływ na specyfikację |
|---|---|---|---|
| U1 | Źródło nie mówi, co z zaproszeniami sprzed zmiany | Z1, sekcja „Migracja” | model danych 12.4 |

> Luki i sprzeczności w źródle — rzeczy, których źródło nie rozstrzyga. Jeśli wymagają decyzji człowieka, mają odpowiadające im pytanie Q#.

## 18. Pytania otwarte

| ID | Pytanie | Proponowana odpowiedź | Kto decyduje | Blokuje |
|---|---|---|---|---|
| Q1 | … | … | właściciel produktu | Fazę 2 / nic |

> Kolumna „Blokuje” jest kluczowa — pokazuje, czy można zacząć implementację mimo otwartych pytań.

## 19. Ślad źródeł

| Fakt ze źródła | Treść (skrót) | Gdzie użyty |
|---|---|---|
| Z1.1 | … | US-01, BR-02 |
| Z1.2 | … | — (świadomie pominięty, bo poza zakresem) |

> Każdy fakt ze źródła powinien być albo użyty, albo świadomie pominięty z powodem. Fakt bez śladu = coś zgubiliśmy.

## 20. Historia zmian

| Data | Zmiana | Autor |
|---|---|---|
| YYYY-MM-DD | Pierwsza wersja | … |
```
