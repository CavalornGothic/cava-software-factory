# `.ai/scripts/gate.config.json` — schemat `cava-gate/1`

Kroki wykonują się w kolejności z pliku. Każde polecenie uruchamia się w osobnym procesie `pwsh -NoProfile -NonInteractive -Command <run>` w katalogu głównym repo (worktree). Polecenie kończy się błędem → `FAIL`.

| Pole kroku | Wymagane | Opis |
|---|---|---|
| `name` | tak | nazwa kroku: `restore`, `build`, `unit`, `coverage`, `integration`, `format`, `check-agents` albo własna |
| `run` | tak | polecenie PowerShell 7 (wolno `&&`, `\|\|`); bez sekretów — sekrety z otoczenia |
| `dependsOn` | nie | lista kroków; gdy któryś nie ma `PASS` → `NOT_RUN (<krok> FAIL)` |
| `requires` | nie | narzędzia potrzebne do kroku: `docker` (sprawdzane `docker info`) albo nazwa polecenia; brak → `NOT_RUN (brak: <narzędzie>)` |
| `when` | nie | wzorce ścieżek (`*`, `**`, `?`; wzorzec bez `/` pasuje w każdym katalogu); krok tylko, gdy zmiana względem gałęzi docelowej dotyka pasującego pliku, inaczej `NOT_RUN (brak zmian w: …)` |
| `optional` | nie | `true` — `NOT_RUN` tego kroku nie robi z bramki `INCOMPLETE` (np. integracja na maszynie bez Dockera — tylko świadomą decyzją człowieka) |
| `informational` | nie | `true` — `FAIL` nie robi z bramki `FAIL` (np. pokrycie bez uzgodnionego progu) |
| `timeoutMinutes` | nie | limit czasu kroku, domyślnie 60 |

Wynik bramki: `FAIL` — któryś krok (poza informacyjnymi) ma `FAIL`; `INCOMPLETE` — któryś wymagany krok ma `NOT_RUN` z innego powodu niż brak zmian; inaczej `PASS`.

## .NET

```json
{
  "schema": "cava-gate/1",
  "steps": [
    { "name": "restore", "run": "dotnet restore" },
    { "name": "build", "run": "dotnet build --no-restore -warnaserror", "dependsOn": ["restore"] },
    { "name": "unit", "run": "dotnet test --no-build --filter \"Category!=Integration\"", "dependsOn": ["build"] },
    { "name": "coverage", "run": "dotnet test tests/MojaAplikacja.Tests --no-build --collect \"XPlat Code Coverage\" --results-directory .ai/gate/out/coverage", "dependsOn": ["unit"], "informational": true },
    { "name": "integration", "run": "dotnet test tests/MojaAplikacja.IntegrationTests --no-build", "dependsOn": ["build"], "requires": ["docker"], "timeoutMinutes": 30 },
    { "name": "format", "run": "dotnet format --verify-no-changes --no-restore" },
    { "name": "check-agents", "run": "pwsh .ai/scripts/check-agents.ps1", "when": ["AGENTS.md", "CLAUDE.md", ".ai/lessons/**"] }
  ]
}
```

## Node / TypeScript

```json
{
  "schema": "cava-gate/1",
  "steps": [
    { "name": "restore", "run": "npm ci" },
    { "name": "build", "run": "npm run build", "dependsOn": ["restore"] },
    { "name": "unit", "run": "npm test -- --run", "dependsOn": ["restore"] },
    { "name": "format", "run": "npm run lint" },
    { "name": "check-agents", "run": "node .ai/scripts/check-agents.mjs", "when": ["AGENTS.md", "CLAUDE.md", ".ai/lessons/**"] }
  ]
}
```

## Wskazówki

- Krok `unit` uruchamia **wszystkie** testy jednostkowe modułów objętych zmianą (najprościej: całe rozwiązanie bez integracyjnych) — nie tylko nowe testy.
- Próg pokrycia, gdy projekt go ma: polecenie, które kończy się błędem poniżej progu (np. `coverlet` z `/p:Threshold=80`), bez `informational`.
- Polecenia muszą działać na czystym klonie bez ręcznej konfiguracji — bramka jest uruchamiana w świeżych worktree.
- Komendy z `.ai/agentic.config.json` → `validation` przenieś tutaj przy setupie; po wprowadzeniu bramki skille czytają tylko ten plik.
