# app-up: uruchamia aplikację do QA UI w izolacji — efemeryczna baza w kontenerze Dockera,
# migracje, dane testowe, aplikacja w środowisku Testing na wolnym porcie.
# Uruchomienie z katalogu głównego repo/worktree:  pwsh .ai/scripts/app-up.ps1
# Konfiguracja: .ai/ui-qa/config.json. Stan przebiegu: .ai/ui-qa/run/state.json, URL: .ai/ui-qa/run/url.txt
# Zatrzymanie: pwsh .ai/scripts/app-down.ps1   (zawsze, także po błędzie QA)
# Kod wyjścia: 0 = aplikacja odpowiada pod URL, 1 = błąd uruchomienia (środowisko posprzątane), 2 = błąd konfiguracji.

$ErrorActionPreference = 'Stop'
$Root    = (Get-Location).Path
$CfgPath = Join-Path $Root '.ai/ui-qa/config.json'
$RunDir  = Join-Path $Root '.ai/ui-qa/run'
$State   = [ordered]@{ schema = 'cava-ui-qa-run/1'; root = ($Root -replace '\\','/'); startedAt = (Get-Date).ToString('o') }

function Say([string]$m, [string]$c = 'Gray') { Write-Host $m -ForegroundColor $c }
function Fail-Config([string]$m) { Say "Konfiguracja: $m" 'Red'; exit 2 }
function Save-State { $State | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $RunDir 'state.json') -Encoding UTF8 }
function Invoke-Native([string]$exe, [string[]]$argv) {
    $ErrorActionPreference = 'Continue'   # w Windows PowerShell 5.1 stderr + Stop = wyjątek
    $out = & $exe @argv 2>&1
    return @{ code = $LASTEXITCODE; out = (($out | ForEach-Object { "$_" }) -join "`n") }
}
function Stop-All([string]$why) {
    Say "Błąd: $why" 'Red'
    $down = Join-Path $Root '.ai/scripts/app-down.ps1'
    if (Test-Path -LiteralPath $down) { & $down -Quiet } 
    exit 1
}
function Get-FreePort {
    $l = New-Object System.Net.Sockets.TcpListener([System.Net.IPAddress]::Loopback, 0)
    $l.Start(); $p = $l.LocalEndpoint.Port; $l.Stop(); return $p
}

# --- Konfiguracja --------------------------------------------------------------
if (-not (Test-Path -LiteralPath $CfgPath)) { Fail-Config "brak $CfgPath (uruchom setup cava-ui-qa)" }
$cfg = Get-Content -LiteralPath $CfgPath -Raw | ConvertFrom-Json
if ($cfg.schema -ne 'cava-ui-qa/1') { Fail-Config "nieznany schemat '$($cfg.schema)'" }
if (-not $cfg.appProject -or -not (Test-Path -LiteralPath (Join-Path $Root $cfg.appProject))) { Fail-Config "appProject '$($cfg.appProject)' nie istnieje" }
$envName  = if ($cfg.environment) { $cfg.environment } else { 'Testing' }
$readyPath = if ($cfg.readyPath) { $cfg.readyPath } else { '/' }
$readyTimeout = if ($cfg.readyTimeoutSec) { [int]$cfg.readyTimeoutSec } else { 180 }
$db = $cfg.database
$engine = if ($db -and $db.engine) { $db.engine.ToLowerInvariant() } else { 'none' }

$engines = @{
    sqlserver = @{ image = 'mcr.microsoft.com/mssql/server:2022-latest'; port = 1433 }
    postgres  = @{ image = 'postgres:16-alpine'; port = 5432 }
    mysql     = @{ image = 'mysql:8.4'; port = 3306 }
}
if ($engine -ne 'none' -and $engine -ne 'sqlite' -and -not $engines.ContainsKey($engine)) { Fail-Config "nieobsługiwany silnik bazy '$engine' (sqlserver, postgres, mysql, sqlite, none)" }

# Poprzedni przebieg w tym katalogu — najpierw posprzątaj
if (Test-Path -LiteralPath (Join-Path $RunDir 'state.json')) {
    Say 'Znaleziono poprzedni przebieg — zatrzymuję go.' 'Yellow'
    & (Join-Path $Root '.ai/scripts/app-down.ps1') -Quiet
}
New-Item -ItemType Directory -Path $RunDir -Force | Out-Null

foreach ($tool in @('dotnet')) { if (-not (Get-Command $tool -ErrorAction SilentlyContinue)) { Fail-Config "brak $tool w PATH" } }
if ($engines.ContainsKey($engine)) {
    if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { Fail-Config 'brak docker w PATH' }
    $r = Invoke-Native 'docker' @('info', '--format', '{{.ServerVersion}}')
    if ($r.code -ne 0) { Fail-Config 'Docker nie działa (uruchom Docker Desktop / dockerd)' }
}

# --- Baza ----------------------------------------------------------------------
$conn = ''
$dbName = if ($db.databaseName) { $db.databaseName } else { 'app_test' }
$dbPass = 'Cava!' + ([guid]::NewGuid().ToString('N').Substring(0, 16)) + 'Aa1'
$cid = ''

function Invoke-InDb([string]$sqlOrFile, [switch]$IsFile, [switch]$NoDb) {
    $target = if ($NoDb) { '' } else { $dbName }
    switch ($engine) {
        'sqlserver' {
            $a = @('exec', $cid, '/opt/mssql-tools18/bin/sqlcmd', '-C', '-b', '-S', 'localhost', '-U', 'sa', '-P', $dbPass)
            if ($target) { $a += @('-d', $target) }
            if ($IsFile) { $a += @('-i', $sqlOrFile) } else { $a += @('-Q', $sqlOrFile) }
            return Invoke-Native 'docker' $a
        }
        'postgres' {
            $a = @('exec', '-e', "PGPASSWORD=$dbPass", $cid, 'psql', '-h', '127.0.0.1', '-U', 'postgres', '-v', 'ON_ERROR_STOP=1', '-d', $(if ($target) { $target } else { 'postgres' }))
            if ($IsFile) { $a += @('-f', $sqlOrFile) } else { $a += @('-c', $sqlOrFile) }
            return Invoke-Native 'docker' $a
        }
        'mysql' {
            $inner = if ($IsFile) { "mysql -h127.0.0.1 -uroot -p'$dbPass' $target < '$sqlOrFile'" } else { "mysql -h127.0.0.1 -uroot -p'$dbPass' $target -e `"$sqlOrFile`"" }
            return Invoke-Native 'docker' @('exec', $cid, 'sh', '-c', $inner)
        }
    }
}

if ($engines.ContainsKey($engine)) {
    $e = $engines[$engine]
    $image = if ($db.image) { $db.image } else { $e.image }
    $runArgs = @('run', '-d', '--rm', '--label', 'cava-ui-qa=1', '--label', "cava.worktree=$($State.root)", '-p', "127.0.0.1::$($e.port)")
    switch ($engine) {
        'sqlserver' { $runArgs += @('-e', 'ACCEPT_EULA=Y', '-e', "MSSQL_SA_PASSWORD=$dbPass") }
        'postgres'  { $runArgs += @('-e', "POSTGRES_PASSWORD=$dbPass", '-e', "POSTGRES_DB=$dbName") }
        'mysql'     { $runArgs += @('-e', "MYSQL_ROOT_PASSWORD=$dbPass", '-e', "MYSQL_DATABASE=$dbName") }
    }
    $runArgs += $image
    Say "Baza: $engine ($image) — start kontenera…" 'Cyan'
    $r = Invoke-Native 'docker' $runArgs
    if ($r.code -ne 0) { Stop-All "docker run: $($r.out)" }
    $cid = ($r.out -split "`n")[-1].Trim()
    $State.containerId = $cid; Save-State

    $r = Invoke-Native 'docker' @('port', $cid, "$($e.port)/tcp")
    if ($r.code -ne 0 -or $r.out -notmatch ':(\d+)\s*$') { Stop-All "nie udało się odczytać portu bazy: $($r.out)" }
    $dbPort = [int]$Matches[1]
    $State.dbPort = $dbPort

    # Gotowość bazy
    $deadline = (Get-Date).AddSeconds(120); $ready = $false
    while ((Get-Date) -lt $deadline) {
        $probe = Invoke-InDb 'SELECT 1' -NoDb
        if ($probe.code -eq 0) { $ready = $true; break }
        Start-Sleep -Seconds 2
    }
    if (-not $ready) { Stop-All "baza nie odpowiedziała w 120 s. Logi: docker logs $cid" }
    if ($engine -eq 'sqlserver') {
        $r = Invoke-InDb "CREATE DATABASE [$dbName]" -NoDb
        if ($r.code -ne 0) { Stop-All "CREATE DATABASE: $($r.out)" }
    }
    switch ($engine) {
        'sqlserver' { $conn = "Server=127.0.0.1,$dbPort;Database=$dbName;User Id=sa;Password=$dbPass;TrustServerCertificate=True;Encrypt=False" }
        'postgres'  { $conn = "Host=127.0.0.1;Port=$dbPort;Database=$dbName;Username=postgres;Password=$dbPass" }
        'mysql'     { $conn = "Server=127.0.0.1;Port=$dbPort;Database=$dbName;User=root;Password=$dbPass" }
    }
    Say "Baza gotowa na 127.0.0.1:$dbPort" 'Green'
}
elseif ($engine -eq 'sqlite') {
    $conn = "Data Source=$((Join-Path $RunDir 'app.db') -replace '\\','/')"
}
if ($conn) { $State.connectionString = $conn; Save-State }   # efemeryczne dane dostępowe, plik lokalny w .gitignore

# --- Migracje --------------------------------------------------------------------
$migrate = if ($db -and $db.migrate) { $db.migrate } else { 'none' }
if ($conn -and $migrate -eq 'ef') {
    $efProject = if ($db.efProject) { $db.efProject } else { $cfg.appProject }
    $r = Invoke-Native 'dotnet' @('ef', '--version')
    if ($r.code -ne 0) { Stop-All 'brak narzędzia dotnet-ef (dotnet tool restore albo dotnet tool install --global dotnet-ef)' }
    Say 'Migracje EF Core…' 'Cyan'
    $r = Invoke-Native 'dotnet' @('ef', 'database', 'update', '--project', $efProject, '--startup-project', $cfg.appProject, '--connection', $conn)
    if ($r.code -ne 0) { Stop-All "dotnet ef database update:`n$(($r.out -split "`n" | Select-Object -Last 15) -join "`n")" }
}

function Invoke-Seed {
    if (-not $conn -or -not $db.seed) { return }
    foreach ($f in @($db.seed)) {
        $full = Join-Path $Root $f
        if (-not (Test-Path -LiteralPath $full)) { Stop-All "brak pliku danych testowych: $f" }
        Say "Dane testowe: $f" 'Cyan'
        if ($engine -eq 'sqlite') { Say '  sqlite: dane testowe ładuje seeder aplikacji (pliki SQL pominięte)' 'Yellow'; continue }
        $inCtr = '/tmp/cava-seed-' + [System.IO.Path]::GetFileName($f)
        $r = Invoke-Native 'docker' @('cp', $full, "$($cid):$inCtr")
        if ($r.code -ne 0) { Stop-All "docker cp $($f): $($r.out)" }
        $r = Invoke-InDb $inCtr -IsFile
        if ($r.code -ne 0) { Stop-All "seed $($f): $($r.out)" }
    }
}
if ($migrate -ne 'app') { Invoke-Seed }

# --- Aplikacja ------------------------------------------------------------------
Say 'Build aplikacji…' 'Cyan'
$appLog = Join-Path $RunDir 'app.log'
$r = Invoke-Native 'dotnet' @('build', $cfg.appProject, '-c', 'Debug', '-nologo')
if ($r.code -ne 0) { Stop-All "dotnet build:`n$(($r.out -split "`n" | Select-Object -Last 15) -join "`n")" }
$r = Invoke-Native 'dotnet' @('msbuild', $cfg.appProject, '-getProperty:TargetPath', '-p:Configuration=Debug')
$dll = ($r.out -split "`n" | Where-Object { $_.Trim() } | Select-Object -Last 1).Trim()
if ($r.code -ne 0 -or -not $dll -or -not (Test-Path -LiteralPath $dll)) { Stop-All "nie ustalono ścieżki DLL aplikacji: $($r.out)" }

$port = Get-FreePort
$url = "http://127.0.0.1:$port"
$envVars = @{ ASPNETCORE_ENVIRONMENT = $envName; DOTNET_ENVIRONMENT = $envName; ASPNETCORE_URLS = $url }
if ($conn) {
    $csName = if ($db.connectionStringName) { $db.connectionStringName } else { 'DefaultConnection' }
    $envVars["ConnectionStrings__$csName"] = $conn
}
if ($cfg.env) { foreach ($p in $cfg.env.PSObject.Properties) { $envVars[$p.Name] = [string]$p.Value } }

$saved = @{}
foreach ($k in $envVars.Keys) { $saved[$k] = [Environment]::GetEnvironmentVariable($k); [Environment]::SetEnvironmentVariable($k, $envVars[$k]) }
try {
    $projDir = Split-Path -Parent (Join-Path $Root $cfg.appProject)
    $proc = Start-Process -FilePath 'dotnet' -ArgumentList @("`"$dll`"") -WorkingDirectory $projDir -PassThru `
        -RedirectStandardOutput $appLog -RedirectStandardError (Join-Path $RunDir 'app.err.log') -NoNewWindow
}
finally {
    foreach ($k in $saved.Keys) { [Environment]::SetEnvironmentVariable($k, $saved[$k]) }
}
$State.appPid = $proc.Id; $State.url = $url; $State.environment = $envName; Save-State
Say "Aplikacja: PID $($proc.Id), $url ($envName) — czekam na odpowiedź…" 'Cyan'

# Gotowość: dowolna odpowiedź HTTP < 500 (przekierowanie do logowania też oznacza, że aplikacja żyje)
Add-Type -AssemblyName System.Net.Http
$handler = New-Object System.Net.Http.HttpClientHandler
$handler.AllowAutoRedirect = $false
$client = New-Object System.Net.Http.HttpClient($handler)
$client.Timeout = [TimeSpan]::FromSeconds(5)
$deadline = (Get-Date).AddSeconds($readyTimeout); $up = $false; $lastStatus = ''
while ((Get-Date) -lt $deadline) {
    if ($proc.HasExited) { break }
    try {
        $resp = $client.GetAsync($url + $readyPath).GetAwaiter().GetResult()
        $lastStatus = [int]$resp.StatusCode
        if ($lastStatus -lt 500) { $up = $true; break }
    } catch { $lastStatus = $_.Exception.GetBaseException().Message }
    Start-Sleep -Seconds 2
}
if (-not $up) {
    $tail = ''
    foreach ($lf in @($appLog, (Join-Path $RunDir 'app.err.log'))) { if (Test-Path -LiteralPath $lf) { $tail += ((Get-Content -LiteralPath $lf -Tail 20) -join "`n") + "`n" } }
    Stop-All "aplikacja nie odpowiada pod $url$readyPath (ostatnio: $lastStatus). Log:`n$tail"
}

if ($migrate -eq 'app') { Invoke-Seed }

Set-Content -LiteralPath (Join-Path $RunDir 'url.txt') -Value $url -Encoding ASCII
$State.readyAt = (Get-Date).ToString('o'); Save-State
Say "Gotowe: $url (HTTP $lastStatus). Zatrzymanie: pwsh .ai/scripts/app-down.ps1" 'Green'
exit 0
