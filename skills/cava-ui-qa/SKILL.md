---
name: cava-ui-qa
description: "QA UI aplikacji webowej .NET (Blazor, MVC, Razor Pages) przez agenta w przeglądarce (agent-browser). Tryb setup: przygotowuje repo raz — skrypty app-up/app-down (efemeryczna baza w Dockerze jak Testcontainers, migracje, dane testowe, aplikacja w środowisku Testing na wolnym porcie), uniwersalne logowanie testowe niezależne od tego, czy aplikacja używa Windows/AD, Entra ID czy własnych kont, procedurę QA w .ai/ui-qa/README.md. Tryb QA: weryfikuje zmianę według kryteriów akceptacji — scenariusze, klikanie, zrzuty desktop/mobile, raport do PR. Używany przez cava-issue w etapie bramki, gdy zmiana dotyka UI. Użyj, gdy użytkownik mówi „przetestuj w przeglądarce”, „QA UI”, „sprawdź ekran”, „przeklikaj”, „agent-browser”, „przygotuj testy UI”, „/cava-ui-qa”."
license: MIT
---

# cava-ui-qa — agent sprawdza UI w przeglądarce

Dwa tryby:

- **setup** (raz na repozytorium) — wszystko, co potrzebne, żeby aplikacja wstała w izolacji i dało się do niej zalogować jako użytkownik testowy;
- **QA** (przy zmianie UI) — przejście scenariuszy z kryteriów akceptacji i raport. Wywołuje go `cava-issue` w etapie 5 albo człowiek: `/cava-ui-qa` w worktree issue.

Bez parametru: jeśli `.ai/ui-qa/config.json` nie istnieje → setup; istnieje → QA.

**Czym to jest, a czym nie.** To jednorazowa weryfikacja zmiany przez agenta (jak `om-auto-verify-qa-pr` z kursu). Nie jest testem regresji — ten sam scenariusz nie odtworzy się deterministycznie przy każdym PR. Deterministyczne testy E2E (np. Playwright w C# w bramce) to osobny, późniejszy krok.

## Twarde zasady

1. **Tylko efemeryczne środowisko.** QA działa wyłącznie na aplikacji uruchomionej przez `app-up` (świeża baza w kontenerze albo sqlite w katalogu przebiegu). Nigdy na bazie deweloperskiej, testowej współdzielonej ani produkcyjnej, nigdy pod adresem działającej instancji.
2. **Logowanie testowe tylko w `Testing`.** Kod testowego uwierzytelniania rejestrowany wyłącznie w blokach `IsEnvironment("Testing")` (`references/auth.md`).
3. **Bez sekretów w repo.** Connection string i hasło bazy generuje `app-up` przy każdym uruchomieniu i trzyma w lokalnym, ignorowanym `.ai/ui-qa/run/`.
4. **Zawsze `app-down`** po QA — także po błędzie.
5. `NOT_RUN` nigdy nie jest `PASS`.

## Tryb setup

### 1. Discovery

- projekt aplikacji webowej (SDK `Microsoft.NET.Sdk.Web`), typ UI (Blazor Server / WebAssembly / Web App z trybami renderowania, MVC, Razor Pages), docelowy framework;
- **uwierzytelnianie** — rozpoznaj według tabeli w `references/auth.md` (Windows/AD, Entra/OIDC, inny zewnętrzny, konta w aplikacji, brak); role i polityki; jakie claimy czyta kod; czy login jest dopasowywany do tabeli w bazie;
- **baza** — provider EF (`UseSqlServer`, `UseNpgsql`, `UseMySql`/`UseMySQL`, `UseSqlite`), nazwa connection stringa (`GetConnectionString("…")`), projekt z migracjami, czy aplikacja migruje przy starcie (`Database.Migrate()`), istniejące seedery;
- inne zewnętrzne zależności przy starcie (drugi connection string do ERP, API, kolejki, poczta) — w Testing muszą być wyłączone albo zastąpione atrapą;
- istniejące `appsettings.Testing.json`, bloki `IsEnvironment("Testing")`;
- narzędzia: `docker info`, `node --version`/`npm`, `dotnet ef --version` (lub lokalny manifest narzędzi), `pwsh`; architektura maszyny (Apple Silicon + SQL Server = emulacja, wolniej).

### 2. Plan i akceptacja

Pokaż i poczekaj na „tak”:
1. `config.json`: projekt, silnik bazy (zgodny z produkcją), migracje, connection string;
2. wariant logowania (A/B/C z `references/auth.md`), lista użytkowników testowych z rolami i claimami;
3. zmiany w kodzie aplikacji: blok Testing w `Program.cs`, nowy plik testowego uwierzytelniania (A) lub seeder kont (B), `appsettings.Testing.json`;
4. zależności zewnętrzne do wyłączenia w Testing i sposób (flaga, atrapa);
5. dane testowe (seed) — co minimalnie potrzebne do zalogowania i nawigacji;
6. instalacja narzędzi: `npm install -g agent-browser` + `agent-browser install` (przeglądarka) — globalnie, na tej maszynie;
7. sposób dostarczenia: gałąź `chore/cava-ui-qa` + PR (domyślnie).

### 3. Gałąź

Czyste drzewo, `git switch -c chore/cava-ui-qa origin/<BASE>`.

### 4. Pliki

- `.ai/scripts/app-up.ps1`, `.ai/scripts/app-down.ps1` — skopiuj z `scripts/` **bez zmian logiki** (pliki mają BOM dla Windows PowerShell 5.1); cała konfiguracja jest w `config.json`;
- `.ai/ui-qa/config.json` — według `references/database.md`;
- `.ai/ui-qa/seed/*.sql` — minimalne dane;
- kod aplikacji według `references/auth.md` (blok Testing, `UseStaticWebAssets()`, wariant logowania), `appsettings.Testing.json` bez sekretów;
- `.ai/ui-qa/README.md` — kopia `references/qa-procedure.md` z uzupełnionymi danymi projektu: lista użytkowników testowych, sposób logowania (URL `/__test/login?user=…` albo formularz), główne ekrany i ich ścieżki, znane pułapki;
- `.gitignore`: `.ai/ui-qa/run/` (i `.ai/gate/`, jeśli jeszcze nie ma).

### 5. Narzędzia

Zainstaluj `agent-browser` (po akceptacji), sprawdź `agent-browser --version` i przeczytaj `agent-browser skills get core` — to dokumentacja dopasowana do zainstalowanej wersji; rozbieżności z README w repo popraw w README.

### 6. Smoke test — dowód, że działa

1. `pwsh .ai/scripts/app-up.ps1` — musi zakończyć się `Gotowe`.
2. Dla **każdego** użytkownika testowego: zaloguj się, otwórz stronę startową, sprawdź `snapshot`, że widać, kto jest zalogowany (lub że brak dostępu tam, gdzie powinien być), zrzut `.ai/gate/out/ui/smoke-<user>.png`.
3. Sprawdź, że style się ładują (zrzut nie jest „gołym HTML”) — to wykrywa brak `UseStaticWebAssets()`.
4. `pwsh .ai/scripts/app-down.ps1`, potem `docker ps --filter label=cava-ui-qa=1` — brak kontenerów.

Błąd → popraw setup. Problem w samej aplikacji (np. wyjątek przy starcie niezwiązany z Testing) → zgłoś, nie obchodź.

### 7. AGENTS.md

- tabela komend: `pwsh .ai/scripts/app-up.ps1` / `app-down.ps1` (QA UI), odwołanie do `.ai/ui-qa/README.md`;
- granice: „QA UI tylko na środowisku z `app-up`”, „kod testowego logowania tylko w blokach `IsEnvironment("Testing")`”, „produkcja nigdy nie działa z `ASPNETCORE_ENVIRONMENT=Testing`”;
- routing: „zmiana UI → `.ai/ui-qa/README.md`”.

Potem `check-agents` (albo bramka).

### 8. Commit, log, PR, raport

Log `.ai/runs/YYYY-MM-DD-cava-ui-qa.md`, commit `chore: add UI QA environment (cava-ui-qa)`, PR bez etykiet. Bramka (`cava-gate`) przed PR, jeśli jest. Raport: wariant logowania i użytkownicy, silnik bazy i czas uruchomienia `app-up`, wynik smoke testu (zrzuty), wyłączone zależności, zmiany w kodzie aplikacji (do świadomego przejrzenia — to jedyna część dotykająca produkcyjnego kodu).

## Tryb QA

Według `.ai/ui-qa/README.md` w repo (jeśli różni się od `references/qa-procedure.md` — wygrywa repo):

1. Sprawdź warunki wstępne; brak → `NOT_RUN` z przyczyną.
2. Scenariusze z kryteriów akceptacji (specyfikacja z linii `Spec:` w issue i faza albo kryteria z issue) → `.ai/gate/out/ui/scenarios.md`.
3. `app-up` → scenariusze w osobnej sesji `agent-browser --session issue-<nr>` → zrzuty → `app-down`.
4. Raport `.ai/gate/out/ui/report.md`; wynik `PASS`/`FAIL`/`NOT_RUN`.

W `cava-issue`: wiersz `ui-qa` w komentarzu dziennika **Bramka** + treść raportu; `FAIL` ze zmiany → powrót do GREEN; przy `NOT_RUN` prośba o ręczne sprawdzenie w komentarzu **Publikacja**.

Uruchomione samodzielnie (bez `cava-issue`): raport w odpowiedzi i, jeśli bieżąca gałąź ma otwarty PR, jako komentarz w PR (`gh pr comment --body-file .ai/gate/out/ui/report.md`).

## Sprzątanie

Kontenery mają etykiety `cava-ui-qa=1` i `cava.worktree=<ścieżka worktree>`. `app-down` usuwa osierocone kontenery swojego katalogu. Skill sprzątający worktree powinien przed `git worktree remove` wywołać `app-down` w tym worktree (albo `docker rm -f` po etykiecie `cava.worktree`).

## Pliki referencyjne

- `references/auth.md` — rozpoznanie uwierzytelniania i warianty A/B/C, kod testowego logowania, zasady bezpieczeństwa.
- `references/database.md` — `config.json`, silniki baz, dane testowe, jak działa `app-up`.
- `references/qa-procedure.md` — procedura QA z `agent-browser` (kopiowana do repo jako `.ai/ui-qa/README.md`).
- `scripts/app-up.ps1`, `scripts/app-down.ps1` — uruchomienie i zatrzymanie środowiska (PowerShell 7 i 5.1).
