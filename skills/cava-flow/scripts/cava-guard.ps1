#Requires -Version 7.0
<#
.SYNOPSIS
  cava-guard — hook PreToolUse (Claude Code) dla narzędzi Bash i PowerShell.

.DESCRIPTION
  Czyta JSON zdarzenia ze stdin ({ tool_name, tool_input: { command }, cwd }) i zwraca decyzję:
    deny — git push --force / -f / +refspec, --force-with-lease, gh … --admin, git add -A / --all / .
    ask  — gh pr merge (i scalenie przez gh api …/merge), git push na gałąź bazową
           (w procesie runnera, gdy ustawione CAVA_FLOW, zamiast ask jest deny — nie ma kogo zapytać)
  Pozostałe polecenia przepuszcza bez decyzji (obowiązują zwykłe uprawnienia harnessu).
  Błąd samego hooka nie blokuje pracy (kod 0 bez decyzji) — zabezpieczenie, nie punkt awarii.

  Konfiguracja w .claude/settings.json: references/konfiguracja.md skilla cava-flow.
#>
$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

function Send-Decyzja([string]$Decyzja, [string]$Powod) {
    if ($Decyzja -eq 'ask' -and $env:CAVA_FLOW) { $Decyzja = 'deny'; $Powod += ' (runner cava-flow: brak człowieka do potwierdzenia)' }
    [ordered]@{
        hookSpecificOutput = [ordered]@{
            hookEventName            = 'PreToolUse'
            permissionDecision       = $Decyzja
            permissionDecisionReason = "cava-guard: $Powod"
        }
    } | ConvertTo-Json -Compress -Depth 4
    exit 0
}

try {
    $wejscie = [Console]::In.ReadToEnd() | ConvertFrom-Json
} catch { exit 0 }

$cmd = [string]$wejscie.tool_input.command
if (-not $cmd) { exit 0 }
$cwd = if ($wejscie.cwd) { [string]$wejscie.cwd } else { (Get-Location).Path }

# Dzielimy na polecenia proste po ; && || | i nowych liniach (wystarczające dla typowych poleceń agentów).
$czesci = @($cmd -split '(?:&&|\|\||[;|\n])' | ForEach-Object { $_.Trim() } | Where-Object { $_ })

function Get-BaseBranch {
    $h = & git -C $cwd symbolic-ref --quiet refs/remotes/origin/HEAD 2>$null
    if ($LASTEXITCODE -eq 0 -and $h) { return ($h -replace '^refs/remotes/origin/', '').Trim() }
    return $null
}

$rxGit = '^(?:\S+=\S+\s+)*git(?:\.exe)?(?:\s+-[Cc]\s+(?:"[^"]*"|''[^'']*''|\S+)|\s+--\S+)*\s+(?<sub>[\w-]+)(?<reszta>.*)$'

foreach ($c in $czesci) {
    $sub = $null; $reszta = ''
    if ($c -match $rxGit) { $sub = $Matches['sub']; $reszta = $Matches['reszta'] }
    $gh = $c -match '^(?:\S+=\S+\s+)*gh(?:\.exe)?\b'

    if ($sub -eq 'add' -and $reszta -match '(?:^|\s)(-A|--all|\.)(?=\s|$)') {
        Send-Decyzja 'deny' "git add $($Matches[1]) jest zabronione — dodawaj pliki jawnie (git add -- <pliki>)."
    }
    if ($sub -eq 'push') {
        $c = "git push$reszta"
        if ($c -match '(?:^|\s)(--force(?:-with-lease|-if-includes)?(?:=\S+)?|-f|-[a-zA-Z]*f[a-zA-Z]*)(?=\s|$)' -or $c -match '\spush\b.*\s\+\S+') {
            Send-Decyzja 'deny' 'git push z wymuszeniem (--force, -f, +refspec) jest zabroniony.'
        }
        $base = Get-BaseBranch
        if ($base) {
            $poPush = ($c -replace '^.*?\bpush\b', '').Trim()
            $argumenty = @($poPush -split '\s+' | Where-Object { $_ -and $_ -notmatch '^-' })
            $refspecs = if ($argumenty.Count -gt 1) { $argumenty[1..($argumenty.Count - 1)] } else { @() }
            $naBaze = $false
            foreach ($r in $refspecs) {
                $cel = ($r -split ':')[-1] -replace '^refs/heads/', ''
                if ($cel -eq $base) { $naBaze = $true }
            }
            if (-not $refspecs.Count -and $poPush -notmatch '--delete') {
                $biezaca = (& git -C $cwd rev-parse --abbrev-ref HEAD 2>$null)
                if ($biezaca -and $biezaca.Trim() -eq $base) { $naBaze = $true }
            }
            if ($naBaze) { Send-Decyzja 'ask' "push na gałąź bazową '$base' — dozwolony tylko dla zmian statusu specyfikacji według kontraktu; potwierdza człowiek." }
        }
    }
    if ($gh -and $c -match '(?:^|\s)--admin(?=\s|$)') {
        Send-Decyzja 'deny' 'gh z --admin (obejście ochrony gałęzi) jest zabronione.'
    }
    if ($gh -and $c -match '\bpr\s+merge\b') {
        Send-Decyzja 'ask' 'gh pr merge — scalenie PR wykonuje tylko człowiek (/cava-merge). Potwierdź, jeśli to Ty uruchomiłeś /cava-merge.'
    }
    if ($gh -and $c -match '\bapi\b' -and $c -match '/pulls/\d+/merge\b') {
        Send-Decyzja 'ask' 'scalenie PR przez gh api — wykonuje tylko człowiek.'
    }
}
exit 0
