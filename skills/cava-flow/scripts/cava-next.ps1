#Requires -Version 7.0
<#
.SYNOPSIS
  cava-next — ustala następny krok procesu cava-* ze stanu w GitHubie i repo. Bez LLM, tylko odczyt.

.DESCRIPTION
  Wejście: ścieżka specyfikacji (docs/specs/…md), numer issue (także epika) albo PR, albo -Pr <numer>.
  Goły numer, który na GitHubie jest PR (PR i issue dzielą numerację), jest traktowany jak -Pr.
  Wyjście (stdout): jeden obiekt JSON:
    action  RUN | MERGE_EPIC | STOP | DONE | ERROR
    skill   skill do uruchomienia (RUN)
    args    argumenty skilla
    role    author | reviewer | human | runner
    reason  dlaczego taki krok
    issue, epic, pr, sha, spec — kontekst (gdy znany)
  Niczego nie zmienia w GitHubie ani w repo.

.EXAMPLE
  pwsh cava-next.ps1 docs/specs/plan-zaladunku/2026-11-18-limity-wagowe-naczepy.md
  pwsh cava-next.ps1 57
  pwsh cava-next.ps1 -Pr 63

  Kod wyjścia: 0 = ustalono krok (także STOP/DONE), 1 = błąd (action ERROR).
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)][string]$Cel,
    [int]$Pr,
    [string]$Config = '.ai/agentic.config.json'
)

$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$OutputEncoding = [System.Text.Encoding]::UTF8

$script:RxReview     = '^🤖 cava-review · (APPROVE|CHANGES) · `?([0-9a-fA-F]{7,40})`? · (.+?) · runda (\d+)\s*$'
$script:RxIssue      = '^🤖 cava-issue · (\S+) · `?([0-9a-fA-F]{7,40})`?(?: · (.+?))?\s*$'
$script:RxSpecReview = '^🤖 cava-spec-review · (APPROVE|CHANGES) · runda (\d+) · ([0-9a-f]{12}) · (.+?)\s*$'
$script:RxSpecFix    = '^🤖 cava-spec-writer · Poprawki · runda (\d+) · ([0-9a-f]{12}) · (.+?)\s*$'

# --- Narzędzia ----------------------------------------------------------------------------------------

function New-Krok {
    param([string]$Action, [string]$Reason, [string]$Skill, [string]$Argumenty, [string]$Role, [hashtable]$Ctx)
    $k = [ordered]@{ action = $Action; skill = $Skill; args = $Argumenty; role = $Role; reason = $Reason }
    if ($Ctx) { foreach ($key in $Ctx.Keys) { $k[$key] = $Ctx[$key] } }
    if (-not $k.role) {
        $k.role = switch ($Action) { 'STOP' { 'human' } 'MERGE_EPIC' { 'runner' } default { $null } }
    }
    return [pscustomobject]$k
}

function Invoke-GhJson([string[]]$GhArgs, [switch]$AllowFail) {
    $out = & gh @GhArgs 2>$null
    if ($LASTEXITCODE -ne 0) {
        if ($AllowFail) { return $null }
        throw "gh $($GhArgs -join ' ') zakończone błędem (kod $LASTEXITCODE)."
    }
    $txt = ($out -join "`n").Trim()
    if (-not $txt) { return $null }
    return $txt | ConvertFrom-Json
}

function Get-FirstLine([string]$Body) { return (($Body -split "`r?`n")[0]).Trim() }

function Test-ShaEq([string]$A, [string]$B) {
    if (-not $A -or -not $B) { return $false }
    $a = $A.ToLower(); $b = $B.ToLower()
    return $a.StartsWith($b) -or $b.StartsWith($a)
}

function Get-NormModel([string]$M) {
    if (-not $M) { return '' }
    return ($M.Trim().ToLower() -replace '[\s_]+', '-' -replace '-\d{8}$', '')
}

function Get-SpecHash([string]$Path) {
    $txt = [System.IO.File]::ReadAllText((Resolve-Path $Path)) -replace "`r`n", "`n"
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($txt)
    $hash = [System.Security.Cryptography.SHA256]::HashData($bytes)
    return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLower().Substring(0, 12)
}

# --- Ustawienia -----------------------------------------------------------------------------------------

$script:MaxRounds = 3
if (Test-Path $Config) {
    try {
        $cfg = Get-Content -Raw $Config | ConvertFrom-Json
        if ($cfg.flow.maxReviewRounds) { $script:MaxRounds = [int]$cfg.flow.maxReviewRounds }
    } catch { }
}

# --- Odczyt stanu PR ------------------------------------------------------------------------------------

$script:PrList = $null
function Get-PrList {
    if ($null -eq $script:PrList) {
        $script:PrList = @(Invoke-GhJson @('pr', 'list', '--state', 'all', '--limit', '300', '--json', 'number,headRefName,baseRefName,state'))
    }
    return $script:PrList
}

function Select-BestPr($Lista) {
    $Lista = @($Lista)
    foreach ($s in 'OPEN', 'MERGED', 'CLOSED') {
        $m = @($Lista | Where-Object { $_.state -eq $s } | Sort-Object number -Descending)
        if ($m.Count) { return $m[0] }
    }
    return $null
}

# Lista z Get-PrList obejmuje tylko ostatnie PR — starszych szukamy po numerze issue w tytule i opisie
# (cava-issue wpisuje „(#nr)” w tytule i „Closes #nr” / „Refs #nr” w opisie).
$script:PrSzukane = @{}
function Find-PrByIssueRef([int]$Nr) {
    if (-not $script:PrSzukane.ContainsKey($Nr)) {
        $script:PrSzukane[$Nr] = @(Invoke-GhJson @('pr', 'list', '--state', 'all', '--limit', '100', '--search', "$Nr in:title,body", '--json', 'number,headRefName,baseRefName,state') -AllowFail | Where-Object { $_ })
    }
    return $script:PrSzukane[$Nr]
}

function Find-PrForIssue([int]$Nr) {
    $f = { $_.headRefName -match "(^|/)issue-$Nr-" }
    $m = @(Get-PrList | Where-Object $f)
    if (-not $m.Count) { $m = @(Find-PrByIssueRef $Nr | Where-Object $f) }
    return Select-BestPr $m
}

function Find-EpicPr([int]$Nr) {
    $f = { $_.headRefName -match "^epic/$Nr-" -and $_.baseRefName -eq $script:Base }
    $m = @(Get-PrList | Where-Object $f)
    if (-not $m.Count) { $m = @(Find-PrByIssueRef $Nr | Where-Object $f) }
    return Select-BestPr $m
}

# PR i issue dzielą numerację: endpoint issues zwraca dla PR pole pull_request.
function Test-IsPr([int]$Nr) {
    $i = Invoke-GhJson @('api', "repos/$($script:Repo)/issues/$Nr") -AllowFail
    return [bool]($i -and $i.pull_request)
}

function Get-PrState([int]$Nr) {
    $p = $null
    for ($i = 0; $i -lt 3; $i++) {
        $p = Invoke-GhJson @('pr', 'view', "$Nr", '--json', 'number,state,isDraft,baseRefName,headRefName,headRefOid,mergeable,comments,url,title')
        if ($p.state -ne 'OPEN' -or $p.mergeable -ne 'UNKNOWN') { break }
        Start-Sleep -Seconds 2
    }
    $reviews = [System.Collections.Generic.List[object]]::new()
    $dziennik = [System.Collections.Generic.List[object]]::new()
    foreach ($c in @($p.comments)) {
        $l = Get-FirstLine $c.body
        if ($l -match $script:RxReview) {
            $reviews.Add([pscustomobject]@{ Werdykt = $Matches[1]; Sha = $Matches[2]; Model = $Matches[3].Trim(); Runda = [int]$Matches[4] })
        } elseif ($l -match $script:RxIssue) {
            $dziennik.Add([pscustomobject]@{ Etap = $Matches[1]; Sha = $Matches[2]; Model = if ($Matches[3]) { $Matches[3].Trim() } else { $null } })
        }
    }
    $p | Add-Member -NotePropertyName Reviews -NotePropertyValue $reviews.ToArray()
    $p | Add-Member -NotePropertyName Dziennik -NotePropertyValue $dziennik.ToArray()
    return $p
}

function Get-GateState([string]$Sha) {
    $s = Invoke-GhJson @('api', "repos/$($script:Repo)/commits/$Sha/status") -AllowFail
    if (-not $s) { return 'brak' }
    $g = @($s.statuses | Where-Object { $_.context -eq 'cava-gate' })
    if (-not $g.Count) { return 'brak' }
    return $g[0].state
}

# --- Decyzje --------------------------------------------------------------------------------------------

function Resolve-Pr($P, [int]$IssueNr, [string]$AuthorArgs, [hashtable]$Ctx) {
    $sha = $P.headRefOid
    $short = if ($sha) { $sha.Substring(0, 7) } else { '' }
    $c = @{ pr = $P.number; sha = $sha }
    if ($Ctx) { foreach ($k in $Ctx.Keys) { $c[$k] = $Ctx[$k] } }

    if ($P.state -eq 'MERGED') { return New-Krok DONE "PR #$($P.number) scalony do $($P.baseRefName)." -Ctx $c }
    if ($P.state -eq 'CLOSED') { return New-Krok STOP "PR #$($P.number) zamknięty bez scalenia — decyzja człowieka." -Ctx $c }

    $ostatni = @($P.Dziennik) | Select-Object -Last 1
    if ($ostatni -and $ostatni.Etap -eq 'Blokada' -and (Test-ShaEq $ostatni.Sha $sha)) {
        return New-Krok STOP "Ostatni wpis dziennika w PR #$($P.number) to Blokada — potrzebna decyzja człowieka." -Ctx $c
    }
    if ($P.isDraft) {
        return New-Krok RUN "PR #$($P.number) jest Draftem — implementacja w toku." -Skill 'cava-issue' -Argumenty $AuthorArgs -Role author -Ctx $c
    }
    if ($P.mergeable -eq 'CONFLICTING') {
        return New-Krok RUN "PR #$($P.number) ma konflikt z $($P.baseRefName)." -Skill 'cava-resolve-conflicts' -Argumenty "$($P.number)" -Role author -Ctx $c
    }
    $gate = Get-GateState $sha
    if ($gate -ne 'success') {
        return New-Krok RUN "Status cava-gate dla $short = $gate — bramka do powtórzenia z -PublishStatus." -Skill 'cava-issue' -Argumenty $AuthorArgs -Role author -Ctx $c
    }

    $reviews = @($P.Reviews)
    $zmiany = @($reviews | Where-Object { $_.Werdykt -eq 'CHANGES' }).Count
    $dlaHead = $reviews | Where-Object { Test-ShaEq $_.Sha $sha } | Select-Object -Last 1

    if (-not $dlaHead) {
        if ($zmiany -ge $script:MaxRounds) {
            return New-Krok STOP "Wyczerpany limit $($script:MaxRounds) rund przeglądu bez akceptacji (PR #$($P.number))." -Ctx $c
        }
        $runda = $reviews.Count + 1
        return New-Krok RUN "Brak przeglądu dla $short (runda $runda)." -Skill 'cava-review' -Argumenty "$($P.number)" -Role reviewer -Ctx $c
    }
    if ($dlaHead.Werdykt -eq 'CHANGES') {
        if ($zmiany -ge $script:MaxRounds) {
            return New-Krok STOP "Wyczerpany limit $($script:MaxRounds) rund przeglądu bez akceptacji (PR #$($P.number))." -Ctx $c
        }
        return New-Krok RUN "Przegląd runda $($dlaHead.Runda): CHANGES — poprawki wprowadza model implementujący." -Skill 'cava-issue' -Argumenty $AuthorArgs -Role author -Ctx $c
    }

    # APPROVE dla aktualnego commita
    $autor = (@($P.Dziennik) | Where-Object { $_.Model } | Select-Object -Last 1).Model
    if ($autor -and (Get-NormModel $autor) -eq (Get-NormModel $dlaHead.Model)) {
        return New-Krok STOP "APPROVE wystawił ten sam model co autor ($autor) — potrzebny przegląd innym modelem." -Ctx $c
    }
    if ($P.baseRefName -like 'epic/*') {
        if (-not $autor) {
            return New-Krok STOP "APPROVE dla PR #$($P.number) do $($P.baseRefName), ale dziennik nie podaje modelu autora — runner nie scali bez pewności, że przegląd zrobił inny model." -Ctx $c
        }
        return New-Krok MERGE_EPIC "Zielona bramka i APPROVE ($($dlaHead.Model)) dla $short — runner scala do $($P.baseRefName)." -Ctx $c
    }
    return New-Krok STOP "PR #$($P.number) gotowy: zielona bramka i APPROVE ($($dlaHead.Model)) dla $short. Scalenie: człowiek, /cava-merge $($P.number)." -Ctx $c
}

function Get-SubIssues([int]$Nr) {
    $subs = Invoke-GhJson @('api', "repos/$($script:Repo)/issues/$Nr/sub_issues") -AllowFail
    return @($subs | Where-Object { $_ })
}

function Resolve-Issue([int]$Nr, [hashtable]$Ctx) {
    $i = Invoke-GhJson @('issue', 'view', "$Nr", '--json', 'number,state,title')
    $subs = Get-SubIssues $Nr
    if ($subs.Count) { return Resolve-Epic $Nr $subs $i }

    $c = @{ issue = $Nr }
    if ($Ctx) { foreach ($k in $Ctx.Keys) { $c[$k] = $Ctx[$k] } }
    $ref = Find-PrForIssue $Nr
    if (-not $ref) {
        if ($i.state -eq 'CLOSED') { return New-Krok DONE "Issue #$Nr zamknięte, bez PR." -Ctx $c }
        return New-Krok RUN "Issue #$Nr bez PR — implementacja." -Skill 'cava-issue' -Argumenty "$Nr" -Role author -Ctx $c
    }
    if ($ref.state -eq 'MERGED') { $c.pr = $ref.number; return New-Krok DONE "PR #$($ref.number) issue #$Nr scalony do $($ref.baseRefName)." -Ctx $c }
    if ($ref.state -eq 'CLOSED' -and $i.state -eq 'CLOSED') { $c.pr = $ref.number; return New-Krok DONE "Issue #$Nr zamknięte." -Ctx $c }
    $p = Get-PrState $ref.number
    return Resolve-Pr $p $Nr "$Nr" $c
}

function Resolve-Epic([int]$Nr, $Subs, $Issue) {
    foreach ($s in $Subs) {
        if ($s.state -eq 'closed') { continue }
        $ref = Find-PrForIssue $s.number
        if ($ref -and $ref.state -eq 'MERGED') { continue }
        return Resolve-Issue $s.number @{ epic = $Nr }
    }
    $c = @{ issue = $Nr; epic = $Nr }
    $ref = Find-EpicPr $Nr
    if (-not $ref) {
        if ($Issue.state -eq 'CLOSED') { return New-Krok DONE "Epik #$Nr zamknięty." -Ctx $c }
        return New-Krok RUN "Wszystkie sub-issues epika #$Nr scalone — PR epika do $($script:Base)." -Skill 'cava-issue' -Argumenty "$Nr --epic" -Role author -Ctx $c
    }
    if ($ref.state -eq 'MERGED') { $c.pr = $ref.number; return New-Krok DONE "PR epika #$($ref.number) scalony do $($script:Base)." -Ctx $c }
    $p = Get-PrState $ref.number
    return Resolve-Pr $p $Nr "$Nr --epic" $c
}

function Resolve-Spec([string]$Path) {
    $c = @{ spec = $Path }
    if (-not (Test-Path $Path)) { return New-Krok STOP "Brak pliku specyfikacji $Path." -Ctx $c }
    $txt = Get-Content -Raw $Path
    $status = if ($txt -match '(?m)^\|\s*Status\s*\|\s*([^|]+?)\s*\|') { $Matches[1].Trim() } else { '' }
    $hash = Get-SpecHash $Path
    $c.specHash = $hash
    $c.specStatus = $status

    switch -Regex ($status) {
        '^Szkic' { return New-Krok STOP "Specyfikacja w statusie Szkic — dokończ ją (cava-spec-writer) i ustaw Do review." -Ctx $c }
        '^Odrzucona' { return New-Krok STOP 'Specyfikacja odrzucona.' -Ctx $c }
        '^Wdrożona' { return New-Krok DONE 'Specyfikacja wdrożona.' -Ctx $c }
        '^Do review' {
            $plik = Join-Path '.ai/reviews' ("spec-" + (Split-Path -Leaf $Path))
            $wpisy = [System.Collections.Generic.List[object]]::new()
            if (Test-Path $plik) {
                foreach ($l in Get-Content $plik) {
                    $l = $l.Trim()
                    if ($l -match $script:RxSpecReview) { $wpisy.Add([pscustomobject]@{ Typ = 'review'; Werdykt = $Matches[1]; Runda = [int]$Matches[2]; Skrot = $Matches[3]; Model = $Matches[4] }) }
                    elseif ($l -match $script:RxSpecFix) { $wpisy.Add([pscustomobject]@{ Typ = 'fix'; Runda = [int]$Matches[1]; Skrot = $Matches[2]; Model = $Matches[3] }) }
                }
            }
            $c.reviewFile = $plik
            $ost = $wpisy | Select-Object -Last 1
            $zmiany = @($wpisy | Where-Object { $_.Typ -eq 'review' -and $_.Werdykt -eq 'CHANGES' }).Count
            if ($ost -and $ost.Typ -eq 'review' -and $ost.Skrot -eq $hash) {
                if ($ost.Werdykt -eq 'APPROVE') {
                    return New-Krok STOP "Przegląd specyfikacji: APPROVE ($($ost.Model)). Człowiek ustawia status Zatwierdzona." -Ctx $c
                }
                if ($zmiany -ge $script:MaxRounds) { return New-Krok STOP "Wyczerpany limit $($script:MaxRounds) rund przeglądu specyfikacji." -Ctx $c }
                return New-Krok RUN "Przegląd specyfikacji runda $($ost.Runda): CHANGES — poprawki wprowadza model piszący." -Skill 'cava-spec-writer' -Argumenty "--fix $Path" -Role author -Ctx $c
            }
            if ($zmiany -ge $script:MaxRounds) { return New-Krok STOP "Wyczerpany limit $($script:MaxRounds) rund przeglądu specyfikacji." -Ctx $c }
            return New-Krok RUN 'Specyfikacja Do review bez przeglądu bieżącej wersji.' -Skill 'cava-spec-review' -Argumenty $Path -Role reviewer -Ctx $c
        }
        '^(Zatwierdzona|W implementacji)' {
            $wzorzec = [regex]::Escape(($Path -replace '\\', '/'))
            $issues = @(Invoke-GhJson @('issue', 'list', '--state', 'all', '--limit', '100', '--search', "`"$Path`" in:body", '--json', 'number,state,body') |
                Where-Object { $_ -and ($_.body -split "`r?`n" | Select-Object -First 15) -match "^(Spec|Specyfikacja|Specification):.*$wzorzec" })
            if (-not $issues.Count) {
                return New-Krok STOP "Specyfikacja $status bez issue — uruchom cava-issue-push (wymaga akceptacji planu przez człowieka)." -Ctx $c
            }
            foreach ($i in ($issues | Sort-Object number)) {
                if ((Get-SubIssues $i.number).Count) { return Resolve-Issue $i.number $c }
            }
            $otwarte = @($issues | Where-Object { $_.state -eq 'OPEN' } | Sort-Object number)
            if ($otwarte.Count) { return Resolve-Issue $otwarte[0].number $c }
            return New-Krok DONE "Wszystkie issue specyfikacji zamknięte (status specyfikacji: $status)." -Ctx $c
        }
        default { return New-Krok STOP "Nieznany status specyfikacji: '$status'." -Ctx $c }
    }
}

# --- Główna część ---------------------------------------------------------------------------------------

if ($env:CAVA_NEXT_NO_MAIN) { return }

try {
    if (-not (Get-Command gh -ErrorAction SilentlyContinue)) { throw 'Brak gh (GitHub CLI).' }
    $r = Invoke-GhJson @('repo', 'view', '--json', 'nameWithOwner,defaultBranchRef')
    $script:Repo = $r.nameWithOwner
    $script:Base = $r.defaultBranchRef.name

    if (-not $Pr -and $Cel -match '^#?(\d+)$' -and (Test-IsPr ([int]$Matches[1]))) { $Pr = [int]$Matches[1] }

    $wynik = if ($Pr) {
        $p = Get-PrState $Pr
        $nr = if ($p.headRefName -match '(?:^|/)issue-(\d+)-') { [int]$Matches[1] } elseif ($p.headRefName -match '^epic/(\d+)-') { [int]$Matches[1] } else { 0 }
        $argsAutor = if ($p.headRefName -like 'epic/*') { "$nr --epic" } else { "$nr" }
        if (-not $nr) { New-Krok STOP "PR #$Pr nie pochodzi z gałęzi issue ani epika — poza procesem cava-*." -Ctx @{ pr = $Pr } }
        else { Resolve-Pr $p $nr $argsAutor @{ issue = $nr } }
    } elseif ($Cel -match '^#?(\d+)$') {
        Resolve-Issue ([int]$Matches[1])
    } elseif ($Cel -match '\.md$') {
        if ($Cel -match '(^|[\\/])\.\.([\\/]|$)' -or [System.IO.Path]::IsPathRooted($Cel)) { throw "Ścieżka spoza repo: $Cel" }
        Resolve-Spec $Cel
    } else {
        throw 'Podaj ścieżkę specyfikacji (.md), numer issue albo -Pr <numer>.'
    }
    $wynik | ConvertTo-Json -Compress -Depth 5
    exit 0
} catch {
    (New-Krok ERROR $_.Exception.Message) | ConvertTo-Json -Compress
    exit 1
}
