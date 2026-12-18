# Konfiguracja `.ai/ui-qa/config.json` i bazy

```json
{
  "schema": "cava-ui-qa/1",
  "appProject": "src/MojaAplikacja.Web/MojaAplikacja.Web.csproj",
  "environment": "Testing",
  "readyPath": "/",
  "readyTimeoutSec": 180,
  "database": {
    "engine": "sqlserver",
    "image": "mcr.microsoft.com/mssql/server:2022-latest",
    "connectionStringName": "DefaultConnection",
    "databaseName": "aplikacja_test",
    "migrate": "ef",
    "efProject": "src/MojaAplikacja.Data/MojaAplikacja.Data.csproj",
    "seed": [ ".ai/ui-qa/seed/001-podstawowe-dane.sql" ]
  },
  "env": { "Features__NowyPlan": "true" }
}
```

| Pole | Opis |
|---|---|
| `appProject` | projekt uruchamianej aplikacji (Web) |
| `environment` | nazwa środowiska; zostaw `Testing` — od niej zależy testowe logowanie |
| `readyPath` | ścieżka sprawdzana do gotowości; każda odpowiedź HTTP < 500 (też przekierowanie do logowania) = aplikacja żyje |
| `database.engine` | `sqlserver`, `postgres`, `mysql`, `sqlite`, `none` |
| `database.image` | opcjonalnie inny obraz (domyślne niżej) |
| `database.connectionStringName` | nazwa z `GetConnectionString("…")` — `app-up` ustawia `ConnectionStrings__<nazwa>` |
| `database.migrate` | `ef` (`dotnet ef database update`), `app` (aplikacja migruje przy starcie — seed po starcie), `none` |
| `database.efProject` | projekt z migracjami, gdy inny niż `appProject` |
| `database.seed` | pliki SQL wykonywane po migracjach (kolejność z listy) |
| `env` | dodatkowe zmienne środowiskowe aplikacji. **Bez sekretów** — plik jest w repo |

Kilka connection stringów (np. osobna baza ERP tylko do odczytu): w Testing nie łącz się z prawdziwymi systemami. Dodaj drugi wpis przez `env` wskazujący na atrapę albo wyłącz integrację flagą — decyzja w planie setupu.

## Silniki

| Silnik | Domyślny obraz | Uwagi |
|---|---|---|
| `sqlserver` | `mcr.microsoft.com/mssql/server:2022-latest` | ok. 1,5 GB, start 15–40 s; baza tworzona przez `CREATE DATABASE`; na Macu z Apple Silicon działa przez emulację (Docker Desktop → „Use Rosetta”) — wolniej |
| `postgres` | `postgres:16-alpine` | lekki, start kilka sekund |
| `mysql` | `mysql:8.4` | |
| `sqlite` | — | bez Dockera, plik w `.ai/ui-qa/run/app.db`; pliki SQL seed pominięte (dane z seedera aplikacji) |
| `none` | — | aplikacja bez bazy |

Zawsze dobieraj silnik zgodny z produkcją (SQL Server w produkcji → `sqlserver`, nie `sqlite`), bo różnice w SQL i kolacji dają fałszywe wyniki.

## Jak to działa (skrót)

`app-up.ps1`: kontener `docker run --rm` z losowym hasłem i losowym portem na `127.0.0.1`, etykiety `cava-ui-qa=1` i `cava.worktree=<ścieżka>` → gotowość bazy → migracje → seed → `dotnet build` → `dotnet <App.dll>` w katalogu projektu z `ASPNETCORE_ENVIRONMENT=Testing`, `ASPNETCORE_URLS` na wolnym porcie i connection stringiem w zmiennej środowiskowej → czekanie na HTTP → `url.txt`. To ten sam efekt co Testcontainers (świeża, izolowana baza na każde uruchomienie, osobna dla każdego worktree), bez dodatkowego projektu w C#.

`app-down.ps1`: zatrzymuje proces aplikacji, usuwa kontener z `state.json` i wszystkie osierocone kontenery z etykietą tego katalogu.

## Dane testowe (seed)

- Pliki w `.ai/ui-qa/seed/` z numeracją (`001-…sql`, `002-…sql`), idempotentne nie muszą być (baza jest zawsze świeża).
- Minimalne dane potrzebne do zalogowania i nawigacji (np. rekordy użytkowników testowych, jeśli aplikacja dopasowuje login do tabeli) + słowniki.
- Bez danych osobowych i bez kopii danych produkcyjnych.
- Dane potrzebne nowym scenariuszom dokładają kolejne issue w swoich PR.
