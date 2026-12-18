# install.ps1 — instaluje lub aktualizuje skille cava-* w repozytorium projektu.
# Uruchomienie z katalogu głównego repozytorium PROJEKTU (nie tego repo), bez klonowania:
#   irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1 | iex
#   & ([scriptblock]::Create((irm https://raw.githubusercontent.com/CavalornGothic/cava-software-factory/main/install.ps1))) -Version v0.1.1
# albo z lokalnej kopii:
#   pwsh <ścieżka>/install.ps1 [-Version v0.1.1] [-Agents claude-code,codex]
# Bez -Version instaluje najnowszą wersję (najwyższy tag vX.Y.Z) i przypina ją.
# Wymaga GitHub CLI (gh) 2.90 lub nowszego z poleceniem `gh skill` (preview).
#
# Co robi: dla każdego harnessu wywołuje `gh skill install … --scope project --pin <wersja> --force`.
# Nadpisuje wyłącznie katalogi skilli cava-* w .claude/skills (Claude Code) i .agents/skills
# (Codex, Copilot, Cursor, Gemini CLI i inne). Bramki (.ai/scripts), QA UI (.ai/ui-qa), testy,
# AGENTS.md ani inne pliki projektu nie są ruszane. Pliki, których nie ma w nowej wersji skilla,
# zostają w katalogu skilla — skrypt je wypisuje do ręcznego usunięcia.
# Nic nie commituje: przejrzyj `git diff` i zrób commit sam.

param(
    [string]$Version = '',
    [string[]]$Agents = @('claude-code', 'codex'),
    [string]$Repo = 'CavalornGothic/cava-software-factory'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
# Listy po przecinku: `pwsh -File` przekazuje "a,b" jako jeden napis.
$Agents = $Agents | ForEach-Object { $_ -split ',' } | Where-Object { $_ } | ForEach-Object { $_.Trim() }

if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Brak GitHub CLI (gh). Zainstaluj gh 2.90 lub nowszy.' }
& gh skill --help *> $null
if ($LASTEXITCODE -ne 0) { throw 'Twoja wersja gh nie ma polecenia `gh skill`. Zaktualizuj gh do 2.90 lub nowszego.' }
& git rev-parse --show-toplevel *> $null
if ($LASTEXITCODE -ne 0) { throw 'Uruchom skrypt w katalogu repozytorium projektu (git).' }

if (-not $Version) {
    # Najwyższy tag semver vX.Y.Z — wersja jest zawsze przypięta, także przy instalacji „najnowszej”.
    $tagi = & gh api "repos/$Repo/tags" --paginate --jq '.[].name'
    if ($LASTEXITCODE -ne 0) { throw "Nie udało się pobrać listy wersji z $Repo." }
    $Version = $tagi | Where-Object { $_ -match '^v\d+\.\d+\.\d+$' } |
        Sort-Object { [version]$_.Substring(1) } | Select-Object -Last 1
    if (-not $Version) { throw "Repozytorium $Repo nie ma tagów wersji vX.Y.Z." }
    Write-Host "Najnowsza wersja: $Version"
}

$katalogi = @{ 'claude-code' = '.claude/skills' }   # pozostałe harnessy w zakresie projektu: .agents/skills

# Spis plików przed instalacją — do wykrycia plików, których nowa wersja już nie ma.
function Get-SkillFiles([string]$dir) {
    if (-not (Test-Path $dir)) { return @() }
    Get-ChildItem -Recurse -File $dir |
        Where-Object { $_.FullName -match '[\\/]cava-[^\\/]+[\\/]' } |
        ForEach-Object { $_.FullName }
}

foreach ($agent in $Agents) {
    $dir = if ($katalogi.ContainsKey($agent)) { $katalogi[$agent] } else { '.agents/skills' }
    $przed = Get-SkillFiles $dir
    $czas = Get-Date
    Write-Host "==> $agent ($dir): instalacja $Repo@$Version"
    & gh skill install $Repo --all --agent $agent --scope project --pin $Version --force
    if ($LASTEXITCODE -ne 0) { throw "gh skill install zakończone błędem dla $agent." }
    $stare = $przed | Where-Object { (Test-Path $_) -and ((Get-Item $_).LastWriteTime -lt $czas) }
    if ($stare) {
        Write-Host "    Pliki spoza wersji $Version (nie zostały nadpisane, sprawdź i usuń ręcznie, jeśli zbędne):"
        $stare | ForEach-Object { Write-Host "      $_" }
    }
}

Write-Host ''
Write-Host 'Gotowe. Sprawdź zmiany przed commitem:'
Write-Host '  git status --short -- .claude/skills .agents/skills'
Write-Host '  git diff -- .claude/skills .agents/skills'
