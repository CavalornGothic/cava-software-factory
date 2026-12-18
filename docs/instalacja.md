# Instalacja i aktualizacja

## Zasada

Skille instaluje się **w repozytorium projektu, w przypiętej wersji, razem z commitem**. Dzięki temu:

- agenci w chmurze (Claude Code na webie, Codex cloud, Copilot cloud agent) widzą skille, bo widzą tylko to, co jest w repozytorium,
- każdy projekt ma własną wersję skilli i aktualizuje ją świadomie, przez przejrzany diff,
- nie ma ręcznego kopiowania — kopie w `.claude/skills` i `.agents/skills` tworzy narzędzie.

Narzędzie: **`gh skill`** z GitHub CLI (2.90 lub nowszy, polecenie w wersji preview). Kopiuje pliki (bez symlinków, które na Windows psują się w gicie), dopisuje do frontmattera `SKILL.md` metadane źródła (repozytorium i wersję), dzięki którym działa `gh skill update`.

## Gdzie harnessy szukają skilli

| Harness | Katalog w projekcie | `--agent` |
|---|---|---|
| Claude Code (CLI, Desktop, IDE, web) | `.claude/skills` | `claude-code` |
| Codex (CLI, aplikacja, cloud) | `.agents/skills` | `codex` |
| GitHub Copilot (VS Code, CLI, cloud agent) | `.github/skills`, `.claude/skills`, `.agents/skills` | — (czyta katalogi powyżej) |
| Cursor, Gemini CLI, OpenCode i inne | `.agents/skills` | — (wspólny katalog z Codex) |

Dwie instalacje (`claude-code` i `codex`) pokrywają wszystkie harnessy z tabeli.

## Pierwsza instalacja

W katalogu głównym repozytorium projektu (najlepiej na osobnej gałęzi):

```powershell
gh skill install CavalornGothic/cava-software-factory --all --agent claude-code --scope project --pin v0.1.0
gh skill install CavalornGothic/cava-software-factory --all --agent codex       --scope project --pin v0.1.0
git status --short -- .claude/skills .agents/skills
git add .claude/skills .agents/skills
git commit -m "chore(ai): skille cava-* v0.1.0"
```

To samo robi skrypt z tego repozytorium — można go uruchomić prosto z GitHuba, bez klonowania. Skrypt sprawdza wersję `gh`, bez podanej wersji wybiera najnowszy tag `vX.Y.Z` i go przypina, a w PowerShell wypisuje pliki spoza nowej wersji.

```powershell
# najnowsza wersja, Claude Code + Codex
irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1 | iex

# konkretna wersja lub wybrane harnessy (iex nie przyjmuje parametrów — stąd scriptblock)
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1))) -Version v0.1.1 -Agents claude-code
```

```bash
curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash                          # najnowsza wersja
curl -fsSL https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.sh | bash -s -- v0.1.1 claude-code # wersja i harnessy
```

Działa w PowerShell 7 i Windows PowerShell 5.1. Z lokalnej kopii repo: `pwsh <ścieżka>/install.ps1 [-Version v0.1.1]`, `bash <ścieżka>/install.sh [v0.1.1]`.

**Bezpieczeństwo.** Polecenie typu `irm … | iex` wykonuje to, co w tej chwili leży na `main`. Kto chce mieć pewność, co uruchamia, podaje w adresie tag zamiast `main` (`…/cava-software-factory/v0.1.1/install.ps1`) albo najpierw czyta skrypt (`irm …` bez `| iex`). Skille przed instalacją można obejrzeć: `gh skill preview CavalornGothic/cava-software-factory cava-issue`.

Potem, w nowym repozytorium: `cava-initial` przygotuje `AGENTS.md`, `.ai/` i `docs/specs/`.

## Co instalacja nadpisuje, a czego nie rusza

| Nadpisuje | Nie rusza |
|---|---|
| pliki skilli `cava-*` w `.claude/skills/<skill>/` i `.agents/skills/<skill>/`, które są w instalowanej wersji | bramki (`.ai/scripts/gate.*`, `gate.config.json`), QA UI (`.ai/ui-qa/`, `app-up`/`app-down` w `.ai/scripts/`), testy, kod, `AGENTS.md`, `.ai/agentic.config.json`, specyfikacje, dzienniki, lessons, inne skille |

Pliki, których nie ma w nowej wersji skilla, **zostają** w jego katalogu (instalator ich nie usuwa) — `install.ps1` je wypisuje. Lokalne zmiany w plikach skilli zostaną nadpisane: zmiany wprowadzaj w tym repozytorium, nie w projekcie.

## Migracja z ręcznie kopiowanych skilli

Nie trzeba niczego usuwać przed instalacją. Na osobnej gałęzi projektu:

1. Uruchom instalację (`--force` nadpisuje istniejące katalogi `cava-*`).
2. Przejrzyj `git diff -- .claude/skills .agents/skills`. Spodziewane różnice: metadane źródła we frontmatterze `SKILL.md` (i inna kolejność pól), poprawki wymienione w `CHANGELOG.md`. Każda inna różnica oznacza lokalną zmianę w projekcie — przenieś ją do tego repozytorium, zanim ją stracisz.
3. Usuń pliki wypisane przez `install.ps1` jako spoza wersji, jeśli są zbędne.
4. Commit. Wszystko jest w gicie, więc w razie wątpliwości poprzedni stan wraca przez `git checkout`.

Usuń też stare kopie skilli `cava-*` wgrane ręcznie do claude.ai (Ustawienia → Skills) i do katalogów użytkownika (`~/.claude/skills`, `~/.agents/skills`) — inaczej harness pokaże kilka wersji tego samego skilla.

## Aktualizacja

```powershell
irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1 | iex     # najnowsza; albo konkretna wersja jak wyżej
git diff -- .claude/skills .agents/skills       # przejrzyj zmiany i CHANGELOG.md
```

Przy zmianie wersji głównej przeczytaj w `CHANGELOG.md` sekcję „Zmiany łamiące” — może wymagać zmian w `AGENTS.md` lub `.ai/agentic.config.json` projektu.

## Inne środowiska

| Środowisko | Sposób |
|---|---|
| Instalacja tylko dla siebie, we wszystkich projektach | `--scope user` zamiast `--scope project`. Nie zalecane obok instalacji w projekcie — harness pokaże dwie wersje skilla. |
| claude.ai / Claude Desktop (czat bez repozytorium) | Ręczne wgranie skilla jako zip (Ustawienia → Skills). Ma sens głównie dla `cava-spec-writer`; pozostałe skille potrzebują repozytorium i `gh`. |
| Harness spoza tabeli | `gh skill install --help` wypisuje obsługiwane wartości `--agent`; `--dir <katalog>` instaluje do dowolnego katalogu. |
