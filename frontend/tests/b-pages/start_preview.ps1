$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Resolve-Path (Join-Path $here "..\..\..")
$backend = Join-Path $repo "backend"
$python = Join-Path $backend ".venv\Scripts\python.exe"
$node = (Get-Command node.exe -ErrorAction Stop).Source
$stateDir = Join-Path $here ".preview"
$logDir = Join-Path $here "logs"
New-Item -ItemType Directory -Force -Path $stateDir, $logDir | Out-Null
$stateFile = Join-Path $stateDir "state.json"

function Test-Url([string]$url) {
    try {
        $response = Invoke-WebRequest -Uri $url -TimeoutSec 3 -UseBasicParsing
        return $response.StatusCode -eq 200
    } catch {
        return $false
    }
}

function Get-ListenerPid([string]$port) {
    $lines = & netstat.exe -ano 2>$null | Select-String -Pattern "LISTENING" | Select-String -Pattern ":$port\s"
    foreach ($line in $lines) {
        $parts = ($line.Line -split "\s+") | Where-Object { $_ }
        if ($parts.Count -ge 5) { return [int]$parts[-1] }
    }
    return $null
}

if (Test-Path $stateFile) {
    try {
        $old = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $alive = @()
        foreach ($pidValue in @($old.backendPid, $old.frontendPid)) {
            if ($pidValue -and (Get-Process -Id $pidValue -ErrorAction SilentlyContinue)) { $alive += $pidValue }
        }
        if ($alive.Count -ge 2 -and (Test-Url "http://127.0.0.1:8010/api/health") -and (Test-Url "http://127.0.0.1:5173/")) {
            Write-Output "B independent preview is already running."
            Write-Output "Statistics: http://127.0.0.1:5173/clubs/statistics"
            Write-Output "ChangeClass: http://127.0.0.1:5173/classes/change-id"
            exit 0
        }
    } catch {
        # stale state file; continue and start a new pair
    }
    Remove-Item $stateFile -Force -ErrorAction SilentlyContinue
}

if (-not (Test-Path $python)) { throw "Backend virtual environment not found: $python" }
if (-not (Test-Path (Join-Path $here "dist\index.html"))) { throw "dist/index.html not found; run 'npm run build' in frontend/tests/b-pages first." }

$backendOut = Join-Path $logDir "preview-backend.out.log"
$backendErr = Join-Path $logDir "preview-backend.err.log"
$frontendOut = Join-Path $logDir "preview-frontend.out.log"
$frontendErr = Join-Path $logDir "preview-frontend.err.log"
Remove-Item $backendOut,$backendErr,$frontendOut,$frontendErr -ErrorAction SilentlyContinue

$backendProcess = $null
$frontendProcess = $null
try {
    $backendProcess = Start-Process -FilePath $python -ArgumentList @(
        "-m", "uvicorn", "app.main:app",
        "--host", "127.0.0.1", "--port", "8010",
        "--env-file", "..\.env", "--log-level", "warning"
    ) -WorkingDirectory $backend -PassThru -RedirectStandardOutput $backendOut -RedirectStandardError $backendErr
    $frontendProcess = Start-Process -FilePath $node -ArgumentList @(
        "node_modules/vite/bin/vite.js",
        "preview",
        "--configLoader", "native",
        "--host", "127.0.0.1", "--port", "5173"
    ) -WorkingDirectory $here -PassThru -RedirectStandardOutput $frontendOut -RedirectStandardError $frontendErr

    $deadline = (Get-Date).AddSeconds(45)
    while ((Get-Date) -lt $deadline) {
        if ((Test-Url "http://127.0.0.1:8010/api/health") -and (Test-Url "http://127.0.0.1:5173/")) { break }
        Start-Sleep -Milliseconds 500
    }
    if (-not (Test-Url "http://127.0.0.1:8010/api/health")) { throw "Backend did not become ready; see $backendErr" }
    if (-not (Test-Url "http://127.0.0.1:5173/")) { throw "Frontend preview did not become ready; see $frontendErr" }

    $state = [pscustomobject]@{
        marker = "B independent demo (not C public frontend)"
        backendPid = $backendProcess.Id
        frontendPid = $frontendProcess.Id
        backendListenerPid = (Get-ListenerPid "8010")
        frontendListenerPid = (Get-ListenerPid "5173")
        backendUrl = "http://127.0.0.1:8010"
        webUrl = "http://127.0.0.1:5173"
        statisticsUrl = "http://127.0.0.1:5173/clubs/statistics"
        changeClassUrl = "http://127.0.0.1:5173/classes/change-id"
        startedAt = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    }
    $state | ConvertTo-Json | Set-Content $stateFile -Encoding UTF8
    Write-Output "B independent preview started."
    Write-Output "Marker: B independent demo (not C public frontend)"
    Write-Output "Statistics: http://127.0.0.1:5173/clubs/statistics"
    Write-Output "ChangeClass: http://127.0.0.1:5173/classes/change-id"
    Write-Output "Backend health: http://127.0.0.1:8010/api/health"
    Write-Output "State: $stateFile"
} catch {
    if ($frontendProcess) { Stop-Process -Id $frontendProcess.Id -Force -ErrorAction SilentlyContinue }
    if ($backendProcess) { Stop-Process -Id $backendProcess.Id -Force -ErrorAction SilentlyContinue }
    throw
}
