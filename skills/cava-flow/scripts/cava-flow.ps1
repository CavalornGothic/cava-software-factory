#Requires -Version 7.0
<#
.SYNOPSIS
  cava-flow — runner procesu cava-*: w pętli pyta cava-next o następny krok i uruchamia go
  w świeżym procesie właściwego harnessu (autor / recenzent). Scala PR sub-issue do epic/*
  sam (skrypt, nie model). Kończy na STOP, DONE, braku postępu albo limicie kroków.

.DESCRIPTION
  Ustawienia: .ai/agentic.config.json → flow (opis: references/konfiguracja.md skilla cava-flow).
  Stan żyje tylko w GitHubie i repo — przerwany runner wznawia ta sama komenda.

.PARAMETER Cel
  Ścieżka specyfikacji, numer issue/epika albo "pr:<nr>".

.PARAMETER DryRun
  Tylko pokaż następny krok i polecenie, nic nie uruchamiaj.

.EXAMPLE
  pwsh .claude/skills/cava-flow/scripts/cava-flow.ps1 57
  pwsh .claude/skills/cava-flow/scripts/cava-flow.ps1 docs/specs/plan-zaladunku/2026-11-18-limity-wagowe-naczepy.md
  pwsh .claude/skills/cava-flow/scripts/cava-flow.ps1 pr:63 -DryRun

  Kod wyjścia: 0 = DONE, 3 = STOP (decyzja człowieka), 1 = błąd.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory, Position = 0)][string]$Cel,
    [int]$MaxSteps,
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$root = (git rev-parse --show-toplevel 2>$null)
if (-not $root) { Write-Host 'BŁĄD  Uruchom w repozytorium projektu.'; exit 1 }
Set-Location $root
$next = Join-Path $PSScriptRoot 'cava-next.ps1'

# --- Ustawienia ----------------------------------------------------------------------------------------
$flow = $null
if (Test-Path '.ai/agentic.config.json') {
    try { $flow = (Get-Content -Raw '.ai/agentic.config.json' | ConvertFrom-Json).flow } catch { Write-Host "BŁĄD  .ai/agentic.config.json: $($_.Exception.Message)"; exit 1 }
}
$domyslne = @{
    author   = [pscustomobject]@{ model = $null; command = @('claude', '-p', '{prompt}'); prompt = '/{skill} {args}' }
    reviewer = [pscustomobject]@{ model = $null; command = @('codex', 'exec', '{prompt}'); prompt = '${skill} {args}' }
}
function Get-Role([string]$Nazwa) {
    $r = if ($flow -and $flow.roles -and $flow.roles.$Nazwa) { $flow.roles.$Nazwa } else { $domyslne[$Nazwa] }
    if (-not $r.command) { $r | Add-Member -Force command $domyslne[$Nazwa].command }
    if (-not $r.prompt) { $r | Add-Member -Force prompt $domyslne[$Nazwa].prompt }
    return $r
}
if (-not $MaxSteps) { $MaxSteps = if ($flow.maxSteps) { [int]$flow.maxSteps } else { 30 } }
$sprzatajEpik = if ($null -ne $flow.cleanupAfterEpicMerge) { [bool]$flow.cleanupAfterEpicMerge } else { $true }

$logDir = Join-Path ([System.IO.Path]::GetTempPath()) ("cava-flow/" + (Split-Path -Leaf $root))
New-Item -ItemType Directory -Force $logDir | Out-Null

function Write-Info([string]$t) { Write-Host "[cava-flow] $t" }

function Get-Next {
    $a = @('-NoProfile', '-NonInteractive', '-File', $next)
    if ($Cel -match '^pr:(\d+)$') { $a += @('-Pr', $Matches[1]) } else { $a += $Cel }
    $out = & pwsh @a
    $json = ($out | Select-Object -Last 1)
    try { return $json | ConvertFrom-Json } catch { return [pscustomobject]@{ action = 'ERROR'; reason = "cava-next: $out" } }
}

function Add-PrComment([int]$Pr, [string]$Body) {
    $f = New-TemporaryFile
    try {
        [System.IO.File]::WriteAllText($f, $Body)
        & gh pr comment $Pr --body-file $f *> $null
    } finally { Remove-Item $f -ErrorAction SilentlyContinue }
}

function Invoke-Step([string]$Rola, [string]$Skill, [string]$Argumenty) {
    $r = Get-Role $Rola
    $prompt = $r.prompt.Replace('{skill}', $Skill).Replace('{args}', $Argumenty).Trim()
    $cmd = @($r.command | ForEach-Object { $_.Replace('{prompt}', $prompt) })
    Write-Info "→ [$Rola] $($cmd -join ' ')"
    if ($DryRun) { return 0 }
    $log = Join-Path $logDir ("{0:yyyyMMdd-HHmmss}-{1}.log" -f (Get-Date), $Skill)
    $poprzednie = @{ CAVA_ROLE = $env:CAVA_ROLE; CAVA_MODEL = $env:CAVA_MODEL; CAVA_FLOW = $env:CAVA_FLOW }
    try {
        $env:CAVA_ROLE = $Rola
        $env:CAVA_FLOW = '1'
        $env:CAVA_MODEL = if ($r.model) { $r.model } else { $null }
        $exe = $cmd[0]; $reszta = if ($cmd.Count -gt 1) { $cmd[1..($cmd.Count - 1)] } else { @() }
        & $exe @reszta 2>&1 | Tee-Object -FilePath $log | Out-Host
        $kod = $LASTEXITCODE
    } finally {
        foreach ($k in $poprzednie.Keys) { Set-Item "env:$k" -Value $poprzednie[$k] -ErrorAction SilentlyContinue; if (-not $poprzednie[$k]) { Remove-Item "env:$k" -ErrorAction SilentlyContinue } }
    }
    Write-Info "  kod wyjścia $kod, log: $log"
    return $kod
}

function Invoke-EpicMerge($K) {
    $p = & gh pr view $K.pr --json number,state,baseRefName,headRefOid,title | ConvertFrom-Json
    if ($p.state -ne 'OPEN' -or $p.baseRefName -notlike 'epic/*' -or $p.headRefOid -ne $K.sha) {
        Write-Info "Stan PR #$($K.pr) zmienił się od sprawdzenia — pomijam scalenie w tej iteracji."
        return
    }
    $gate = & gh api "repos/{owner}/{repo}/commits/$($K.sha)/status" --jq '.statuses[] | select(.context=="cava-gate") | .state'
    if ($gate -ne 'success') { Write-Info "cava-gate = $gate — nie scalam."; return }
    Write-Info "Scalam PR #$($K.pr) do $($p.baseRefName) (squash, commit $($K.sha.Substring(0,7)))."
    if ($DryRun) { return }
    & gh pr merge $K.pr --squash --match-head-commit $K.sha --subject "$($p.title) (#$($K.pr))"
    if ($LASTEXITCODE -ne 0) { throw "gh pr merge #$($K.pr) zakończone błędem." }
    Add-PrComment $K.pr "🤖 cava-flow · scalono do ``$($p.baseRefName)```n`nRunner scalił squashem commit ``$($K.sha.Substring(0,7))``: zielony status cava-gate i cava-review APPROVE innego modelu niż autor."
    if ($sprzatajEpik) { [void](Invoke-Step 'author' 'cava-cleanup' "$($K.pr)") }
}

# --- Pętla ---------------------------------------------------------------------------------------------
$poprzedni = $null
for ($krok = 1; $krok -le $MaxSteps; $krok++) {
    $k = Get-Next
    Write-Info ("[{0}/{1}] {2} {3} {4} — {5}" -f $krok, $MaxSteps, $k.action, $k.skill, $k.args, $k.reason)

    switch ($k.action) {
        'DONE' { Write-Info 'Koniec: DONE.'; exit 0 }
        'ERROR' { Write-Info "Błąd: $($k.reason)"; exit 1 }
        'STOP' {
            if ($k.pr -and -not $DryRun) { Add-PrComment $k.pr "🤖 cava-flow · STOP`n`n$($k.reason)" }
            Write-Info "STOP — decyzja człowieka: $($k.reason)"
            exit 3
        }
        'MERGE_EPIC' {
            try { Invoke-EpicMerge $k } catch { Write-Info "Błąd scalenia: $($_.Exception.Message)"; exit 1 }
            if ($DryRun) { exit 0 }
        }
        'RUN' {
            $podpis = "$($k.skill)|$($k.args)|$($k.sha)|$($k.reason)"
            if ($podpis -eq $poprzedni) {
                $powod = "Brak postępu: krok $($k.skill) $($k.args) nie zmienił stanu (dwa razy z rzędu)."
                if ($k.pr -and -not $DryRun) { Add-PrComment $k.pr "🤖 cava-flow · STOP`n`n$powod Sprawdź log przebiegu i ostatnie komentarze dziennika." }
                Write-Info "STOP — $powod"
                exit 3
            }
            $poprzedni = $podpis
            [void](Invoke-Step $k.role $k.skill $k.args)
            if ($DryRun) { exit 0 }
        }
        default { Write-Info "Nieznana akcja: $($k.action)"; exit 1 }
    }
}
Write-Info "STOP — limit $MaxSteps kroków."
exit 3
