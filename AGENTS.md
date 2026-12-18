# AGENTS.md — Cava Software Factory

Repozytorium skilli `cava-*` (format Agent Skills: `skills/<nazwa>/SKILL.md`), instalowanych w projektach przez `gh skill install`. Repozytorium jest **publiczne**.

## Komendy

| Cel | Komenda |
|---|---|
| Synchronizacja wspólnych plików + kontrola | `pwsh tools/build.ps1` |
| Sama kontrola (przed commitem i wydaniem) | `pwsh tools/build.ps1 -Check` |
| Walidacja zgodności ze specyfikacją Agent Skills | `gh skill publish --dry-run` |
| Próbna instalacja z kopii lokalnej | w pustym repo testowym: `gh skill install --from-local <ścieżka tego repo> --all --agent claude-code --scope project` |

## Zasady

1. **Wszystko po polsku**: treść skilli (także pole `description`), dokumentacja, komentarze i komunikaty skryptów, wiadomości commitów po dwukropku. Nazwy techniczne (polecenia, pola JSON, nazwy plików) zostają w oryginale.
2. **Repozytorium jest publiczne.** Żadnych danych firm ani projektów, w których skille są używane: nazw firm, repozytoriów, ścieżek, adresów, nazw tabel, osób, sekretów. Przykłady ogólne (`moj-projekt`, `MojaAplikacja.Web`, `owner/repo`).
3. **Skill jest samowystarczalny.** Instalator kopiuje każdy katalog skilla osobno — skill nie może odwoływać się do plików poza swoim katalogiem. Plik potrzebny w kilku skillach ma źródło w `shared/` i jest kopiowany przez `tools/build.ps1` według `shared/manifest.json`. Kopii w skillach nie edytuj ręcznie.
4. **Pole `name` = nazwa katalogu skilla.** Zmiana nazwy skilla jest zmianą łamiącą (wersja główna).
5. **Skill to procedura, projekt to reguły.** Komendy, ścieżki, nazwy kolumn kanbanu i inne ustawienia projektu należą do `AGENTS.md` i `.ai/agentic.config.json` projektu, nie do skilla. Skill czyta je w projekcie.
6. **Kontrakty** między skillami są opisane w [docs/kontrakty.md](docs/kontrakty.md). Zmiana kontraktu: aktualizacja tego pliku, wpis w `CHANGELOG.md` w sekcji „Zmiany łamiące” i nowa wersja główna.
7. **Nowy skill albo istotna zmiana zachowania** zaczyna się od specyfikacji w `docs/specs/` (skill `cava-spec-writer`), z wierszem w indeksie `docs/specs/README.md`.
8. Przed commitem: `pwsh tools/build.ps1 -Check` musi przejść. Pliki dodawaj jawnie (bez `git add -A`). Wiadomości w stylu Conventional Commits, np. `feat(cava-issue): …`, `docs: …`.

## Wydanie

1. Wpis w `CHANGELOG.md` (sekcja nowej wersji, data).
2. `pwsh tools/build.ps1 -Check` i `gh skill publish --dry-run`.
3. Tag semver `vX.Y.Z` na `main` i wydanie GitHub (projekty instalują skille z przypiętą wersją `--pin vX.Y.Z`).

Wersjonowanie: główna — zmiana kontraktu, nazwy skilla albo usunięcie skilla; pomocnicza — nowy skill lub nowe zachowanie zgodne wstecz; poprawka — poprawki treści i błędów.

## Gdzie co jest

| Co | Gdzie |
|---|---|
| Skille | `skills/<nazwa>/` (`SKILL.md`, `references/`, `scripts/`, `agents/openai.yaml` dla Codex) |
| Wspólne pliki | `shared/` + `shared/manifest.json` |
| Kontrola repo | `tools/build.ps1` |
| Instalacja w projekcie | `install.ps1`, `install.sh`, [docs/instalacja.md](docs/instalacja.md) |
| Proces i plan | [docs/proces.md](docs/proces.md) |
| Specyfikacje skilli | `docs/specs/` |
