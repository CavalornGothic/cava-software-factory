---
name: cava-gate
description: "Bramka walidacji projektu w kontrakcie cava-gate/1. Tryb setup (raz na repozytorium): rozpoznaje stack i komendy z AGENTS.md, .ai/agentic.config.json i CI, tworzy .ai/scripts/gate.ps1 (skrypt z tego skilla, bez zmian logiki) i .ai/scripts/gate.config.json z krokami build, unit, coverage, integration, format, check-agents — albo sprawdza zgodność istniejącej bramki z kontraktem i raportuje braki. Tryb run: uruchamia bramkę, raport .ai/gate/last-run.md (PASS / FAIL / NOT_RUN z przyczyną), z -PublishStatus ustawia status commita cava-gate na czystym, wypchniętym drzewie. Wywoływany przez cava-issue (etap bramki) i po rozwiązaniu konfliktów (cava-resolve-conflicts). Użyj po /cava-gate, /cava-gate --setup, „załóż bramkę”, „przygotuj gate”, „uruchom bramkę”, „sprawdź czy przechodzi build i testy przed PR”."
license: MIT
---

# cava-gate — bramka walidacji projektu

Bramka jest **projektu**: konkretne komendy żyją w repo (`.ai/scripts/gate.config.json`), a skrypt `.ai/scripts/gate.ps1` jest wspólny dla wszystkich projektów (kopia `scripts/gate.ps1` z tego skilla). Skille procesu uruchamiają **tylko** skrypt bramki i nie składają własnych poleceń, gdy on istnieje.

Kontrakt (`cava-gate/1`), na którym polegają `cava-issue`, `cava-review`, `cava-merge`, `cava-resolve-conflicts` i runner `cava-flow`:

| Element | Kontrakt |
|---|---|
| Skrypt | `.ai/scripts/gate.ps1`, PowerShell 7; parametry `-Steps <lista>`, `-PublishStatus`, `-Target <gałąź>`; kod wyjścia 0 = PASS, 1 = FAIL/INCOMPLETE, 2 = błąd wywołania |
| Konfiguracja | `.ai/scripts/gate.config.json`, `"schema": "cava-gate/1"` (`references/konfiguracja.md`) |
| Raport | `.ai/gate/last-run.md` — tabela Krok / Polecenie / Wynik / Czas; logi kroków `.ai/gate/out/<krok>.log`; katalog `.ai/gate/` w `.gitignore` |
| Wynik kroku | `PASS`, `FAIL (…)`, `NOT_RUN (<przyczyna>)` — `NOT_RUN` nigdy nie jest `PASS` |
| Status commita | kontekst `cava-gate`: `success` tylko przy PASS całej bramki, `failure` przy FAIL, `error` przy INCOMPLETE; ustawiany wyłącznie z `-PublishStatus`, na czystym drzewie, dla commita obecnego na zdalnej gałęzi |

## Wywołanie

- bez argumentu: brak `.ai/scripts/gate.ps1` → **setup**; jest → **run**;
- `--setup` — setup (także aktualizacja skryptu do wersji ze skilla);
- `--check` — tylko sprawdzenie zgodności istniejącej bramki z kontraktem;
- `--publish` — run z `-PublishStatus`;
- `--steps a,b` — run wybranych kroków (bez publikacji statusu).

## Tryb run

1. Uruchom w katalogu roboczym (worktree issue, gdy pracujesz nad issue): `pwsh .ai/scripts/gate.ps1 [-Steps …] [-PublishStatus]`.
2. Przy `--publish` najpierw `git status --porcelain` (musi być puste) i `git push` — skrypt i tak odmówi (kod 2), ale lepiej nie tracić przebiegu.
3. Raportuj tabelę z `.ai/gate/last-run.md`. Przy `FAIL` podaj krok, ostatnie linie logu i czy błąd wynika ze zmiany (porównaj ze stanem bazowym, gdy go znasz). Nie naprawiaj kodu w tym skillu — to robi skill, który wywołał bramkę (`cava-issue`, `cava-resolve-conflicts`).
4. Kroku `ui-qa` skrypt nie wykonuje — dopisuje go wywołujący (`cava-issue` według `cava-ui-qa`) jako wiersz tabeli w komentarzu dziennika.

## Tryb setup

Wynik: gałąź `chore/cava-gate` i PR do gałęzi bazowej z bramką (domyślnie) — PR scala człowiek.

### 1. Discovery

- stack i projekty: `*.sln`/`*.csproj`, `package.json`, `pyproject.toml`, `go.mod` itd.; projekty testów jednostkowych i integracyjnych (jak są rozróżniane: osobny projekt, kategoria, trait, nazwa);
- komendy z (w tej kolejności): `.ai/agentic.config.json` → `validation`, `AGENTS.md` modułów i główny, workflow CI (`.github/workflows/*.yml`), `README`;
- formatowanie/lint: `dotnet format`, `eslint`, `ruff`… — tylko gdy projekt go używa (konfiguracja w repo albo krok w CI);
- pokrycie: istniejący próg w CI albo w projekcie testów (`coverlet`, `--collect "XPlat Code Coverage"`); bez progu — krok informacyjny albo brak kroku;
- testy integracyjne: czy potrzebują Dockera (Testcontainers) albo innej usługi;
- `check-agents`: skrypt z `cava-initial` (`.ai/scripts/check-agents.*`);
- istniejąca bramka: `.ai/scripts/gate.*` — jeśli jest, przejdź do „Istniejąca bramka”.

Nie wymyślaj komend. Krok, którego nie da się ustalić, pomiń i zapisz w raporcie jako pytanie.

### 2. Plan i akceptacja

Pokaż i poczekaj na „tak”: lista kroków (nazwa, polecenie, źródło polecenia, `dependsOn`, `requires`, `when`, czy `optional`/`informational`), wpis do `.gitignore`, sposób dostarczenia (gałąź + PR). Nazwy kroków standardowe: `restore`, `build`, `unit`, `coverage`, `integration`, `format`, `check-agents` — inne tylko, gdy projekt ich potrzebuje (np. `frontend-build`).

### 3. Pliki

```bash
git switch -c chore/cava-gate "origin/<BASE>"
mkdir -p .ai/scripts
cp "<katalog skilla>/scripts/gate.ps1" .ai/scripts/gate.ps1     # bez zmian logiki
```

- `.ai/scripts/gate.config.json` według `references/konfiguracja.md`;
- `.gitignore`: `.ai/gate/` (jeśli jeszcze nie ma);
- `AGENTS.md` (tabela komend): wiersz „Bramka przed PR: `pwsh .ai/scripts/gate.ps1`” — tylko gdy `AGENTS.md` ma tabelę komend; nie przebudowuj pliku.

### 4. Próba

1. `pwsh .ai/scripts/gate.ps1` — musi przejść na czystej gałęzi bazowej. `FAIL` w stanie bazowym → nie naprawiaj kodu projektu; zapisz w raporcie i w opisie PR (człowiek decyduje: poprawić projekt albo oznaczyć krok jako `optional` na czas naprawy).
2. Commit `chore(ai): bramka cava-gate` (jawnie wskazane pliki), `git push -u origin chore/cava-gate`.
3. `pwsh .ai/scripts/gate.ps1 -PublishStatus` — sprawdzenie, że status `cava-gate` pojawia się przy commicie (`gh api repos/{owner}/{repo}/commits/<sha>/status`). Brak uprawnień do statusów → informacja w raporcie (token potrzebuje `repo:status`/`repo`).
4. `gh pr create --base <BASE> --title "chore(ai): bramka cava-gate" --body-file <plik poza repo>` — opis: kroki, źródła poleceń, wynik próby, pytania.

### Istniejąca bramka

Gdy `.ai/scripts/gate.*` już jest i nie jest kopią `scripts/gate.ps1`:

1. Nie nadpisuj. Sprawdź kontrakt z tabeli na górze: parametry `-Steps` i `-PublishStatus`, raport `.ai/gate/last-run.md` z wynikami `PASS`/`FAIL`/`NOT_RUN`, status `cava-gate` tylko na czystym, wypchniętym drzewie, kody wyjścia.
2. Raport zgodności: co spełnia, czego brak, propozycja — (a) dopasowanie istniejącego skryptu albo (b) migracja na `gate.ps1` + `gate.config.json` z przeniesieniem komend. Zmiany tylko po akceptacji, tą samą ścieżką (gałąź + PR).

## Raport

Tryb run: wynik bramki, tabela, sha i czy status opublikowano. Tryb setup: kroki i ich źródła, wynik próby, link PR, pytania. Markery:

```text
Gate: <PASS|FAIL|INCOMPLETE> · <krótki sha> · status: <success|failure|error|nieopublikowany>
Raport: .ai/gate/last-run.md
```

## Pliki

- `scripts/gate.ps1` — skrypt bramki kopiowany do projektu.
- `references/konfiguracja.md` — schemat `gate.config.json` z przykładami dla .NET i Node.
