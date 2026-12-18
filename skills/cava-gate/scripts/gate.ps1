#Requires -Version 7.0
<#
.SYNOPSIS
  Bramka walidacji projektu (cava-gate/1): kroki z .ai/scripts/gate.config.json, raport .ai/gate/last-run.md,
  opcjonalnie status commita "cava-gate" w GitHubie.

.DESCRIPTION
  Skrypt jest kopiowany do projektu przez skill cava-gate (tryb setup) bez zmian logiki.
  Cała konfiguracja projektu jest w .ai/scripts/gate.config.json.

  Wynik kroku: PASS / FAIL / NOT_RUN (<przyczyna>). NOT_RUN nigdy nie jest PASS.
  Wynik bramki: PASS, FAIL (któryś krok FAIL) albo INCOMPLETE (wymagany krok NOT_RUN z innego powodu niż brak zmian).

.PARAMETER Steps
  Uruchom tylko te kroki (np. -Steps restore,build,unit). Pozostałe: NOT_RUN (pominięty: -Steps).
  Nie łączy się z -PublishStatus.

.PARAMETER PublishStatus
  Po przebiegu ustaw status "cava-gate" dla HEAD (success tylko przy PASS).
  Wymaga czystego drzewa i HEAD wypchniętego na zdalną gałąź.

.PARAMETER Target
  Gałąź docelowa do wyznaczenia zmienionych plików (warunki "when"). Domyślnie: pole "target"
  z .ai/worktree.json, potem domyślna gałąź origin.

.EXAMPLE
  pwsh .ai/scripts/gate.ps1
  pwsh .ai/scripts/gate.ps1 -Steps restore,build,unit
  pwsh .ai/scripts/gate.ps1 -PublishStatus

  Kod wyjścia: 0 = PASS, 1 = FAIL lub INCOMPLETE, 2 = błąd wywołania lub warunków wstępnych.
#>
[CmdletBinding()]
param(
    [string[]]$Steps,
    [switch]$PublishStatus,
    [string]$Target
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Write-Stop([string]$msg) { Write-Host "BŁĄD  $msg"; exit 2 }

$root = (git rev-parse --show-toplevel 2>$null)
if (-not $root) { Write-Stop 'To nie jest repozytorium git.' }
Set-Location $root

$configPath = Join-Path $root '.ai/scripts/gate.config.json'
if (-not (Test-Path $configPath)) { Write-Stop "Brak $configPath (utwórz go skillem cava-gate w trybie setup)." }
$config = Get-Content -Raw $configPath | ConvertFrom-Json
if ($config.schema -ne 'cava-gate/1') { Write-Stop "Nieznany schemat konfiguracji: '$($config.schema)' (oczekiwany cava-gate/1)." }
if (-not $config.steps -or $config.steps.Count -eq 0) { Write-Stop 'Konfiguracja nie ma kroków (steps).' }

if ($Steps) { $Steps = @($Steps | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ }) }
if ($Steps -and $PublishStatus) { Write-Stop '-PublishStatus wymaga pełnej bramki (bez -Steps).' }
if ($Steps) {
    $znane = @($config.steps | ForEach-Object { $_.name })
    foreach ($s in $Steps) { if ($znane -notcontains $s) { Write-Stop "Nieznany krok '$s'. Dostępne: $($znane -join ', ')." } }
}

$sha = (git rev-parse HEAD).Trim()

# --- Warunki dla -PublishStatus: czyste drzewo i HEAD na zdalnej gałęzi --------------------------
if ($PublishStatus) {
    $brudne = git status --porcelain
    if ($brudne) { Write-Stop "Drzewo nie jest czyste — status dotyczyłby innego kodu niż commit $($sha.Substring(0,7)). Zacommituj i wypchnij zmiany." }
    git fetch --quiet origin 2>$null
    $zdalne = git branch -r --contains $sha 2>$null
    if (-not $zdalne) { Write-Stop "Commit $($sha.Substring(0,7)) nie jest wypchnięty (git push)." }
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { Write-Stop 'Brak gh — nie da się ustawić statusu.' }
}

# --- Zmienione pliki (dla warunków "when") ----------------------------------------------------------
if (-not $Target) {
    $wt = Join-Path $root '.ai/worktree.json'
    if (Test-Path $wt) { try { $Target = (Get-Content -Raw $wt | ConvertFrom-Json).target } catch { } }
}
if (-not $Target) {
    $head = git symbolic-ref --quiet refs/remotes/origin/HEAD 2>$null
    $Target = if ($head) { $head -replace '^refs/remotes/origin/', '' } else { 'main' }
}
$zmienione = $null
$base = git merge-base HEAD "origin/$Target" 2>$null
if ($base) {
    $zmienione = @(git diff --name-only $base) + @(git ls-files --others --exclude-standard) | Where-Object { $_ } | Sort-Object -Unique
}

function Test-Glob([string]$path, [string]$glob) {
    $g = $glob.Replace('\', '/')
    $rx = [regex]::Escape($g).Replace('\*\*/', '(?:.*/)?').Replace('\*\*', '.*').Replace('\*', '[^/]*').Replace('\?', '[^/]')
    if ($g -notmatch '/') { $rx = '(?:.*/)?' + $rx }   # wzorzec bez "/" pasuje w dowolnym katalogu
    return $path -match "^$rx$"
}

function Test-Requirement([string]$req) {
    switch ($req) {
        'docker' { & docker info *> $null; return ($LASTEXITCODE -eq 0) }
        default  { return [bool](Get-Command $req -ErrorAction SilentlyContinue) }
    }
}

# --- Przebieg ---------------------------------------------------------------------------------------
$outDir = Join-Path $root '.ai/gate/out'
New-Item -ItemType Directory -Force $outDir | Out-Null
$pwshPath = (Get-Process -Id $PID).Path

if ($PublishStatus) {
    & gh api -X POST "repos/{owner}/{repo}/statuses/$sha" -f state=pending -f context=cava-gate -f description='bramka w toku' *> $null
}

$wyniki = [System.Collections.Generic.List[object]]::new()
$stan = @{}
$start = Get-Date

foreach ($krok in $config.steps) {
    $name = $krok.name
    $wynik = $null
    $czas = ''

    if ($Steps -and $Steps -notcontains $name) { $wynik = 'NOT_RUN (pominięty: -Steps)' }

    if (-not $wynik -and $krok.dependsOn) {
        foreach ($d in @($krok.dependsOn)) {
            if ($stan.ContainsKey($d) -and $stan[$d] -ne 'PASS') { $wynik = "NOT_RUN ($d $(($stan[$d] -split ' ')[0]))"; break }
        }
    }

    if (-not $wynik -and $krok.when) {
        if ($null -eq $zmienione) {
            # Nie da się ustalić zmian (brak origin/$Target) — krok uruchamiamy, żeby nie przepuścić błędu.
        } elseif (-not ($zmienione | Where-Object { $p = $_; @($krok.when) | Where-Object { Test-Glob $p $_ } })) {
            $wynik = 'NOT_RUN (brak zmian w: ' + (@($krok.when) -join ', ') + ')'
        }
    }

    if (-not $wynik -and $krok.requires) {
        foreach ($r in @($krok.requires)) {
            if (-not (Test-Requirement $r)) { $wynik = "NOT_RUN (brak: $r)"; break }
        }
    }

    if (-not $wynik) {
        Write-Host "→ $name : $($krok.run)"
        $log = Join-Path $outDir "$name.log"
        $psi = [System.Diagnostics.ProcessStartInfo]::new($pwshPath)
        foreach ($a in @('-NoProfile', '-NonInteractive', '-Command', $krok.run)) { $psi.ArgumentList.Add($a) }
        $psi.WorkingDirectory = $root
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $t0 = Get-Date
        $proc = [System.Diagnostics.Process]::Start($psi)
        $so = $proc.StandardOutput.ReadToEndAsync()
        $se = $proc.StandardError.ReadToEndAsync()
        $limit = if ($krok.timeoutMinutes) { [int]$krok.timeoutMinutes * 60000 } else { 60 * 60000 }
        if (-not $proc.WaitForExit($limit)) {
            $proc.Kill($true)
            $wynik = "FAIL (przekroczony czas: $([int]($limit / 60000)) min)"
        }
        $proc.WaitForExit()
        [System.IO.File]::WriteAllText($log, $so.Result + $se.Result)
        $czas = '{0:n0} s' -f ((Get-Date) - $t0).TotalSeconds
        if (-not $wynik) { $wynik = if ($proc.ExitCode -eq 0) { 'PASS' } else { "FAIL (kod $($proc.ExitCode), log: .ai/gate/out/$name.log)" } }
        if ($wynik -like 'FAIL*') {
            Write-Host "   ostatnie linie logu:"
            Get-Content $log -Tail 30 | ForEach-Object { Write-Host "   | $_" }
        }
    }

    $stan[$name] = $wynik
    $wyniki.Add([pscustomobject]@{ Krok = $name; Polecenie = $krok.run; Wynik = $wynik; Czas = $czas; Opcjonalny = [bool]$krok.optional; Informacyjny = [bool]$krok.informational })
    Write-Host "   $name : $wynik"
}

# --- Wynik bramki ------------------------------------------------------------------------------------
$fail = @($wyniki | Where-Object { $_.Wynik -like 'FAIL*' -and -not $_.Informacyjny })
$brak = @($wyniki | Where-Object {
    $_.Wynik -like 'NOT_RUN*' -and -not $_.Opcjonalny -and $_.Wynik -notlike 'NOT_RUN (brak zmian*' -and $_.Wynik -notlike 'NOT_RUN (pominięty*'
})
$ogolny = if ($fail.Count) { 'FAIL' } elseif ($brak.Count) { 'INCOMPLETE' } else { 'PASS' }
if ($Steps -and $ogolny -eq 'PASS') { $ogolny = 'PASS (częściowa: -Steps)' }

$md = [System.Text.StringBuilder]::new()
[void]$md.AppendLine("# Bramka cava-gate — $ogolny")
[void]$md.AppendLine()
[void]$md.AppendLine("- Commit: ``$sha``")
[void]$md.AppendLine("- Gałąź docelowa (dla warunków when): ``$Target``")
[void]$md.AppendLine("- Start: $($start.ToString('yyyy-MM-ddTHH:mm:sszzz')), czas: {0:n0} s" -f ((Get-Date) - $start).TotalSeconds)
[void]$md.AppendLine()
[void]$md.AppendLine('| Krok | Polecenie | Wynik | Czas |')
[void]$md.AppendLine('|---|---|---|---|')
foreach ($w in $wyniki) {
    $pol = ($w.Polecenie -replace '\|', '\|')
    $dop = if ($w.Informacyjny) { ' _(informacyjny)_' } elseif ($w.Opcjonalny) { ' _(opcjonalny)_' } else { '' }
    [void]$md.AppendLine("| $($w.Krok)$dop | ``$pol`` | $($w.Wynik) | $($w.Czas) |")
}
New-Item -ItemType Directory -Force (Join-Path $root '.ai/gate') | Out-Null
[System.IO.File]::WriteAllText((Join-Path $root '.ai/gate/last-run.md'), $md.ToString())
Write-Host ''
Write-Host "Bramka: $ogolny (raport: .ai/gate/last-run.md)"

if ($PublishStatus) {
    $state = switch ($ogolny) { 'PASS' { 'success' } 'FAIL' { 'failure' } default { 'error' } }
    $opis = if ($ogolny -eq 'PASS') { 'wszystkie wymagane kroki PASS' }
            else { (@($fail + $brak) | ForEach-Object { "$($_.Krok): $($_.Wynik)" }) -join '; ' }
    if ($opis.Length -gt 138) { $opis = $opis.Substring(0, 135) + '...' }
    & gh api -X POST "repos/{owner}/{repo}/statuses/$sha" -f state=$state -f context=cava-gate -f description=$opis *> $null
    if ($LASTEXITCODE -ne 0) { Write-Host 'BŁĄD  Nie udało się ustawić statusu cava-gate (gh api).'; exit 2 }
    Write-Host "Status cava-gate = $state dla $($sha.Substring(0,7))."
}

if ($ogolny -like 'PASS*') { exit 0 } else { exit 1 }
