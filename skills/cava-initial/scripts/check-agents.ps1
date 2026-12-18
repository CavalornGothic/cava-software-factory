# check-agents: pilnuje plików dla agentów (AGENTS.md, CLAUDE.md, lessons).
# Uruchomienie z katalogu głównego repo:  pwsh .ai/scripts/check-agents.ps1
# (działa też w Windows PowerShell 5.1:  powershell -File .ai/scripts/check-agents.ps1)
# Kod wyjścia: 0 = OK (mogą być ostrzeżenia), 1 = błędy.

# --- Konfiguracja -----------------------------------------------------------
$RootWarnBytes    = 10KB   # główny AGENTS.md: ostrzeżenie
$RootFailBytes    = 24KB   # główny AGENTS.md: błąd (Codex ucina powyżej 32 KiB)
$NestedWarnBytes  = 6KB    # zagnieżdżony AGENTS.md: ostrzeżenie
$NestedFailBytes  = 12KB   # zagnieżdżony AGENTS.md: błąd
$InboxWarnEntries = 30     # lessons/inbox.md: czas na porządki
$ExcludeDirs = @('.git','node_modules','bin','obj','dist','build','.next','vendor','.venv','venv','target','__pycache__')
# ----------------------------------------------------------------------------

$ErrorActionPreference = 'Stop'
$Root  = (Get-Location).Path
$Fails = New-Object System.Collections.Generic.List[string]
$Warns = New-Object System.Collections.Generic.List[string]

function Get-Rel([string]$p) {
    $r = $p.Substring($Root.Length).TrimStart('\','/')
    return $r -replace '\\','/'
}
function Read-Text([string]$p) { return [System.IO.File]::ReadAllText($p, [System.Text.Encoding]::UTF8) }

function Find-Files([string]$name, [string]$dir) {
    $out = @()
    foreach ($e in (Get-ChildItem -LiteralPath $dir -Force | Sort-Object Name)) {
        if ($e.PSIsContainer) {
            if ($ExcludeDirs -notcontains $e.Name) { $out += Find-Files $name $e.FullName }
        } elseif ($e.Name -ceq $name) { $out += $e.FullName }
    }
    return $out
}

function Get-Candidates([string]$text) {
    $raw = @()
    $raw += [regex]::Matches($text, '`([^`\n]+)`') | ForEach-Object { $_.Groups[1].Value }
    $raw += [regex]::Matches($text, '\]\(([^)\s]+)\)') | ForEach-Object { $_.Groups[1].Value }
    $out = @()
    foreach ($t in $raw) {
        $t = $t.Trim()
        if (-not $t -or $t -match '\s' -or $t.Contains('://') -or $t -match '^(mailto:|#|@|-)') { continue }
        if ($t -match '[*?{}<>$|]' -or $t.Contains('YYYY')) { continue }
        $t = ($t -split '#')[0] -replace ':\d+(-\d+)?$',''
        if ($t.StartsWith('./')) { $t = $t.Substring(2) }
        if (-not $t -or -not ($t.Contains('/') -or $t.EndsWith('.md'))) { continue }
        $out += $t
    }
    return $out
}

function Test-RefPath([string]$p, [string]$base) {
    if ($p.StartsWith('/')) { return Test-Path -LiteralPath (Join-Path $Root $p.TrimStart('/')) }
    return (Test-Path -LiteralPath (Join-Path $base $p)) -or (Test-Path -LiteralPath (Join-Path $Root $p))
}

# 1. AGENTS.md: istnienie i rozmiar
$rootAgents  = Join-Path $Root 'AGENTS.md'
$agentsFiles = @(Find-Files 'AGENTS.md' $Root)
if (-not (Test-Path -LiteralPath $rootAgents -PathType Leaf)) { $Fails.Add('Brak głównego AGENTS.md w katalogu repo.') }
foreach ($p in $agentsFiles) {
    $size = (Get-Item -LiteralPath $p).Length
    $isRoot = ($p -eq $rootAgents)
    if ($isRoot) { $warnL = $RootWarnBytes; $failL = $RootFailBytes } else { $warnL = $NestedWarnBytes; $failL = $NestedFailBytes }
    $kb = '{0:N1} KB' -f ($size / 1KB)
    if ($size -gt $failL) { $Fails.Add("$(Get-Rel $p): $kb — powyżej limitu $($failL / 1KB) KB. Przenieś treść do plików modułów, ADR lub lessons.") }
    elseif ($size -gt $warnL) { $Warns.Add("$(Get-Rel $p): $kb — powyżej progu ostrzeżenia $($warnL / 1KB) KB.") }
}

# 2. Ścieżki wskazane w AGENTS.md muszą istnieć
foreach ($p in $agentsFiles) {
    $base = Split-Path -Parent $p
    foreach ($c in (Get-Candidates (Read-Text $p))) {
        if (-not (Test-RefPath $c $base)) { $Fails.Add("$(Get-Rel $p): wskazana ścieżka nie istnieje: $c") }
    }
}

# 3. CLAUDE.md zawiera wyłącznie @AGENTS.md
$claudeFiles = @(Find-Files 'CLAUDE.md' $Root)
if (-not (Test-Path -LiteralPath (Join-Path $Root 'CLAUDE.md') -PathType Leaf) -and
    -not (Test-Path -LiteralPath (Join-Path $Root '.claude/CLAUDE.md') -PathType Leaf)) {
    $Warns.Add('Brak CLAUDE.md w katalogu repo (Claude Code może nie wczytać AGENTS.md).')
}
foreach ($p in $claudeFiles) {
    $lines = @((Read-Text $p) -split "\r?\n" | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not ($lines.Count -eq 1 -and $lines[0] -eq '@AGENTS.md')) {
        $Fails.Add("$(Get-Rel $p): powinien zawierać wyłącznie linię '@AGENTS.md'.")
    }
}

# 4. Lessons: indeks i inbox
$lessonsDir = Join-Path $Root '.ai/lessons'
$index = Join-Path $lessonsDir 'README.md'
if (Test-Path -LiteralPath $lessonsDir -PathType Container) {
    if (-not (Test-Path -LiteralPath $index -PathType Leaf)) { $Warns.Add('.ai/lessons/README.md: brak indeksu lessons.') }
    else {
        $idx = Read-Text $index
        foreach ($m in [regex]::Matches($idx, '\]\(([^)\s#]+)')) {
            $link = $m.Groups[1].Value
            if (-not $link.Contains('://') -and -not (Test-Path -LiteralPath (Join-Path $lessonsDir $link))) {
                $Fails.Add(".ai/lessons/README.md: link do nieistniejącego pliku: $link")
            }
        }
        foreach ($f in (Get-ChildItem -LiteralPath $lessonsDir -Filter '*.md' -File | Sort-Object Name)) {
            if ($f.Name -ne 'README.md' -and $f.Name -ne 'inbox.md' -and -not $idx.Contains("($($f.Name))")) {
                $Warns.Add(".ai/lessons/$($f.Name): plik nie jest wpisany do indeksu README.md.")
            }
        }
    }
    $inbox = Join-Path $lessonsDir 'inbox.md'
    if (Test-Path -LiteralPath $inbox -PathType Leaf) {
        $n = [regex]::Matches((Read-Text $inbox), '(?m)^### ').Count
        if ($n -gt $InboxWarnEntries) {
            $Warns.Add(".ai/lessons/inbox.md: $n wpisów — czas przenieść powtarzające się do lessons i usunąć resztę.")
        }
    }
}

# --- Wynik ------------------------------------------------------------------
foreach ($w in $Warns) { Write-Output "WARN  $w" }
foreach ($f in $Fails) { Write-Output "FAIL  $f" }
Write-Output ""
Write-Output "check-agents: $($agentsFiles.Count) plików AGENTS.md, $($claudeFiles.Count) CLAUDE.md, $($Warns.Count) ostrzeżeń, $($Fails.Count) błędów."
if ($Fails.Count -gt 0) { exit 1 } else { exit 0 }
