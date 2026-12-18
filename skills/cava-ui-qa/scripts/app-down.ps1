# app-down: zatrzymuje aplikację i usuwa efemeryczną bazę uruchomione przez app-up.ps1.
# Uruchomienie z katalogu głównego repo/worktree:  pwsh .ai/scripts/app-down.ps1
# Bezpieczne do wielokrotnego wywołania. Sprząta też osierocone kontenery tego katalogu
# (etykieta cava.worktree=<ścieżka>), np. po przerwanym przebiegu.
param([switch]$Quiet)

$ErrorActionPreference = 'Continue'
$Root   = (Get-Location).Path
$RunDir = Join-Path $Root '.ai/ui-qa/run'
$StateF = Join-Path $RunDir 'state.json'
$rootLabel = ($Root -replace '\\','/')
function Say([string]$m, [string]$c = 'Gray') { if (-not $Quiet) { Write-Host $m -ForegroundColor $c } }

$state = $null
if (Test-Path -LiteralPath $StateF) { $state = Get-Content -LiteralPath $StateF -Raw | ConvertFrom-Json }

if ($state -and $state.appPid) {
    $p = Get-Process -Id ([int]$state.appPid) -ErrorAction SilentlyContinue
    if ($p) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue; Say "Zatrzymano aplikację (PID $($p.Id))." 'Cyan' }
}

if (Get-Command docker -ErrorAction SilentlyContinue) {
    $ids = @()
    if ($state -and $state.containerId) { $ids += $state.containerId }
    $ids += @(docker ps -aq --filter "label=cava.worktree=$rootLabel" 2>$null)
    $ids = @($ids | Where-Object { $_ } | Sort-Object -Unique)
    foreach ($id in $ids) {
        docker rm -f $id *> $null
        Say "Usunięto kontener bazy $($id.Substring(0, [Math]::Min(12, $id.Length)))." 'Cyan'
    }
}

foreach ($f in @('state.json', 'url.txt', 'app.db')) {
    $fp = Join-Path $RunDir $f
    if (Test-Path -LiteralPath $fp) { Remove-Item -LiteralPath $fp -Force }
}
Say 'Środowisko QA zatrzymane (logi aplikacji zostają w .ai/ui-qa/run/).' 'Green'
exit 0
