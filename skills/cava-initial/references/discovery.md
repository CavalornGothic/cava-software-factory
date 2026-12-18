# Discovery — wykrywanie stacku, komend i granic

## Wykrywanie stacku

| Plik / znacznik | Stack | Na co jeszcze spojrzeć |
|---|---|---|
| `*.sln`, `*.slnx`, `*.csproj` | .NET | `global.json` (wersja SDK), `Directory.Build.props`, `Directory.Packages.props` (centralne wersje pakietów), projekty `*.Tests.csproj`, `Program.cs`, `appsettings*.json` |
| `*.razor`, `<Project Sdk="Microsoft.NET.Sdk.Web">` + `Components/` | Blazor | tryb renderowania (Server/WASM/Auto), `_Imports.razor`, biblioteka UI (MudBlazor, Radzen, Fluent UI) |
| klasa dziedzicząca po `DbContext`, folder `Migrations/` | EF Core | projekt z migracjami vs projekt startowy (do komendy `dotnet ef`) |
| `package.json` | Node / TS | lockfile: `package-lock.json` → npm, `pnpm-lock.yaml` → pnpm, `yarn.lock` → yarn, `bun.lockb` → bun; `workspaces` (monorepo) |
| `pyproject.toml`, `requirements*.txt`, `uv.lock`, `poetry.lock` | Python | menedżer: uv / poetry / pip; `pytest.ini`, `ruff.toml` |
| `go.mod` | Go | |
| `Cargo.toml` | Rust | |
| `Dockerfile`, `docker-compose*.yml` | konteneryzacja | komenda uruchomienia lokalnego |

## Źródła komend (w kolejności wiarygodności)

1. **Workflowy CI** (`.github/workflows/*.yml`, `azure-pipelines.yml`, `.gitlab-ci.yml`) — to, co naprawdę się uruchamia i musi przechodzić.
2. **Skrypty projektu** — `scripts` w `package.json`, `Makefile`, `justfile`, `build.ps1`/`build.sh`.
3. **README / CONTRIBUTING**.
4. **Konwencje stacku** — tylko jako ostateczność, i wtedy oznacz w planie jako „domyślna dla stacku, potwierdź”.

Typowe komendy .NET (potwierdź ścieżki do .sln / projektów):

| Cel | Komenda |
|---|---|
| Build | `dotnet build {Solution}.sln` |
| Testy | `dotnet test {Solution}.sln` |
| Uruchomienie | `dotnet run --project src/{Projekt.Web}` |
| Format / lint | `dotnet format {Solution}.sln --verify-no-changes` |
| Nowa migracja | `dotnet ef migrations add {Nazwa} --project {ProjektDanych} --startup-project {ProjektStartowy}` |
| Aktualizacja bazy | `dotnet ef database update --project … --startup-project …` |

## Typowe granice (propozycje do kroku 3)

Ogólne:
- nie edytuj plików generowanych (wskaż je konkretnie),
- nie zmieniaj zależności (dodawanie/aktualizacja pakietów) bez zgody,
- nie zmieniaj konfiguracji CI/CD bez zgody,
- nie commituj sekretów; nie zmieniaj plików z konfiguracją środowisk produkcyjnych,
- nie usuwaj ani nie wyłączaj testów, żeby „przeszło”.

.NET:
- nie edytuj migracji EF Core, które zostały już wdrożone — zawsze nowa migracja,
- nie edytuj `*.Designer.cs`, `*.g.cs`, plików w `obj/` i `bin/`,
- `appsettings.Production.json` i user secrets — tylko po zgodzie.

Node:
- nie edytuj `dist/`, `build/`, `.next/`, lockfile tylko przez menedżer pakietów.

## Moduły

Szukaj naturalnych granic: projekty w solution, pakiety w `packages/`, foldery domenowe (`Features/`, `Modules/`, `Areas/`). Zagnieżdżony `AGENTS.md` ma sens, gdy moduł ma **własne** reguły (inne komendy, inna konwencja, wrażliwe granice). Jeśli moduł działa jak reszta repo — nie twórz pliku na zapas.
