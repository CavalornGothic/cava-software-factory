# Bramka walidacji i self-review

## Skąd brać polecenia (pierwsze źródło, które istnieje, wygrywa)

1. **Skrypt bramki** `.ai/scripts/gate.*` (z `cava-gate`) — gdy istnieje, uruchamiasz tylko jego; kroki, kolejność i statusy definiuje skrypt, raport w `.ai/gate/last-run.md`, status commita przez `-PublishStatus`. Pozostała część tego pliku dotyczy repo bez skryptu.
2. `.ai/agentic.config.json` → `validation` (polecenia per obszar, kolejność `policy.order`, podstawienia `{repo}`, `{run}`).
3. `AGENTS.md` modułu — tabela komend.
4. Główny `AGENTS.md` — tabela komend.
5. Workflow CI (`.github/workflows/*.yml`) — kroki build/test/lint.

Polecenia uruchamiaj w worktree. Nie wymyślaj poleceń — jeśli kroku nie da się ustalić, zapisz `NOT_RUN (brak polecenia)`.

## Kolejność

1. **build**
2. **unit** — testy jednostkowe modułu (cały projekt testów, nie tylko nowe testy)
3. **coverage** — tylko gdy repo definiuje polecenie lub próg; `FAIL` w unit → `NOT_RUN (unit FAIL)`
4. **integration** — gdy zdefiniowane; wymagają Dockera → brak Dockera to `NOT_RUN (brak Dockera)`
5. **lint / format** — gdy zdefiniowane (np. `dotnet format --verify-no-changes`)
6. **check-agents** — gdy diff zmienia `AGENTS.md`, `CLAUDE.md` lub `.ai/lessons/`
7. **QA UI** — gdy diff obejmuje UI (`.razor`, `.razor.cs`, `.razor.css`, `.cshtml`, `.css`, `wwwroot/`) albo kryteria akceptacji opisują zachowanie widoczne dla użytkownika. Gdy repo ma `.ai/ui-qa/config.json` (setup `cava-ui-qa`) → wykonaj procedurę z `.ai/ui-qa/README.md` (app-up → scenariusze z kryteriów w `agent-browser --session issue-<nr>` → zrzuty → app-down → `.ai/gate/out/ui/report.md`). Brak setupu, Dockera lub `agent-browser` → `NOT_RUN (<przyczyna>)` z prośbą o ręczne sprawdzenie w komentarzu **Publikacja**. Nigdy nie testuj na bazie innej niż efemeryczna z `app-up`.

`FAIL` w jednym kroku nie zatrzymuje pozostałych (poza coverage po unit FAIL) — PR ma mieć pełny obraz.

## Statusy

- `PASS` — polecenie uruchomione, kod wyjścia 0, wynik sprawdzony.
- `FAIL` — uruchomione, błąd. Zapisz nazwy padających testów i czy padały w stanie bazowym.
- `NOT_RUN (<przyczyna>)` — nie uruchomione. **Nigdy** nie zamieniaj na `PASS`.

`FAIL`, który istniał w stanie bazowym, nie jest Twoją regresją, ale blokuje publikację → `BLOCKED` z dowodem (nie naprawiaj poza zakresem issue).

## Zapis w logu

Dla każdego kroku: polecenie po podstawieniach, wynik, liczby testów, przy `FAIL` nazwy testów.

## Self-review (gdy repo nie ma `CODE_REVIEW.md`)

Przejrzyj `git diff "origin/$TARGET...HEAD"`:

- [ ] Zmiana dotyczy tylko zakresu issue (i fazy specyfikacji); brak „przy okazji” poprawek.
- [ ] Każde kryterium akceptacji ma test; testy nazwami wskazują kryteria.
- [ ] Konwencje i wzorcowe pliki z `AGENTS.md` zachowane; granice nienaruszone (migracje, zależności, CI, pliki generowane).
- [ ] Obsługa błędów i przypadków brzegowych ze specyfikacji/issue.
- [ ] Brak sekretów, connection stringów, danych osobowych w kodzie, testach i logu.
- [ ] Autoryzacja: nowe akcje sprawdzają uprawnienia tak jak istniejące.
- [ ] Kompatybilność wstecz: istniejące API, schemat bazy, skrypty.
- [ ] .NET: `async` z `CancellationToken` tam, gdzie wzorzec repo go przekazuje; brak `.Result`/`.Wait()`; `DbContext` zgodnie ze wzorcem repo (np. `IDbContextFactory` w Blazor Server); brak ręcznie edytowanych wdrożonych migracji.
- [ ] Brak martwego kodu, zakomentowanych bloków, `TODO` bez issue.
