# build.ps1 — synchronizacja wspólnych plików i kontrola skilli.
# Uruchomienie z katalogu głównego repozytorium:
#   pwsh tools/build.ps1          # kopiuje pliki z shared/ do skilli, potem kontrola
#   pwsh tools/build.ps1 -Check   # tylko kontrola (bez zmian w plikach) — przed commitem i wydaniem
# Kod wyjścia: 0 = OK, 1 = błędy kontroli.

param([switch]$Check)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

$bledy = [System.Collections.Generic.List[string]]::new()
function Dodaj-Blad([string]$tekst) { if (-not $bledy.Contains($tekst)) { $bledy.Add($tekst) } }

function Czytaj-Tekst([string]$sciezka) {
    # Porównanie niezależne od końców linii (git i tak zapisuje LF).
    return ([System.IO.File]::ReadAllText($sciezka)) -replace "`r`n", "`n"
}

# --- 1. Wspólne pliki z shared/ ---------------------------------------------------
$manifest = Get-Content -Raw 'shared/manifest.json' | ConvertFrom-Json
foreach ($wpis in $manifest.pliki.PSObject.Properties) {
    $zrodlo = Join-Path 'shared' $wpis.Name
    if (-not (Test-Path $zrodlo)) { Dodaj-Blad "shared: brak pliku źródłowego $zrodlo"; continue }
    $tresc = Czytaj-Tekst $zrodlo
    foreach ($cel in $wpis.Value) {
        if (-not $Check) {
            New-Item -ItemType Directory -Force (Split-Path -Parent $cel) | Out-Null
            [System.IO.File]::WriteAllText((Join-Path $root $cel), $tresc)
        }
        if (-not (Test-Path $cel)) { Dodaj-Blad "shared: brak kopii $cel"; continue }
        if ((Czytaj-Tekst $cel) -ne $tresc) { Dodaj-Blad "shared: $cel różni się od $zrodlo (uruchom pwsh tools/build.ps1)" }
    }
}

# --- 2. Skille: frontmatter, nazwa, odwołania do plików ----------------------------
$skille = Get-ChildItem -Directory 'skills'
if ($skille.Count -eq 0) { Dodaj-Blad 'skills: brak skilli' }
foreach ($skill in $skille) {
    $plik = Join-Path $skill.FullName 'SKILL.md'
    if (-not (Test-Path $plik)) { Dodaj-Blad "$($skill.Name): brak SKILL.md"; continue }
    $tresc = Czytaj-Tekst $plik
    $m = [regex]::Match($tresc, '\A---\n(?<fm>.*?)\n---\n', 'Singleline')
    if (-not $m.Success) { Dodaj-Blad "$($skill.Name): SKILL.md bez frontmattera"; continue }
    $fm = $m.Groups['fm'].Value
    $nazwa = [regex]::Match($fm, '(?m)^name:\s*["'']?(?<n>[^"''\r\n]+)').Groups['n'].Value.Trim()
    if ($nazwa -ne $skill.Name) { Dodaj-Blad "$($skill.Name): pole name ('$nazwa') musi być równe nazwie katalogu" }
    $opis = [regex]::Match($fm, '(?m)^description:\s*(?<d>.+)$').Groups['d'].Value.Trim().Trim('"', "'")
    if (-not $opis) { Dodaj-Blad "$($skill.Name): brak pola description" }
    elseif ($opis.Length -gt 1024) { Dodaj-Blad "$($skill.Name): description ma $($opis.Length) znaków (limit specyfikacji Agent Skills: 1024)" }

    # Odwołania do plików skilla (references/…, scripts/…, assets/…, agents/…) muszą istnieć.
    # Ścieżki projektu (np. .ai/scripts/gate.ps1) i wzorce z * pomijamy.
    $wzorzec = '(?<![\w./-])(?:references|scripts|assets|agents)/[\w./-]+\.\w+(?![\w*])'
    foreach ($md in Get-ChildItem -Recurse -File $skill.FullName -Include *.md) {
        foreach ($odw in [regex]::Matches((Czytaj-Tekst $md.FullName), $wzorzec)) {
            if (-not (Test-Path (Join-Path $skill.FullName $odw.Value))) {
                Dodaj-Blad "$($skill.Name): $($md.Name) wskazuje nieistniejący plik $($odw.Value)"
            }
        }
    }
}

# --- Wynik ------------------------------------------------------------------------
if ($bledy.Count -gt 0) {
    $bledy | ForEach-Object { Write-Host "BŁĄD  $_" }
    Write-Host "Kontrola: $($bledy.Count) błędów."
    exit 1
}
Write-Host "Kontrola: OK ($($skille.Count) skilli)."
exit 0
