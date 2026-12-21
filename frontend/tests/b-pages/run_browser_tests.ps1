$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$repo = Resolve-Path (Join-Path $here "..\..\..")
$backend = Join-Path $repo "backend"
$python = Join-Path $backend ".venv\Scripts\python.exe"
$node = (Get-Command node.exe -ErrorAction Stop).Source
$logDir = Join-Path $here "logs"
New-Item -ItemType Directory -Force -Path $logDir | Out-Null
$tmp = Join-Path $logDir ".tmp"
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
$env:TEMP = $tmp
$env:TMP = $tmp

$backendOut = Join-Path $logDir "server-backend.out.log"
$backendErr = Join-Path $logDir "server-backend.err.log"
$frontendOut = Join-Path $logDir "server-frontend.out.log"
$frontendErr = Join-Path $logDir "server-frontend.err.log"
Remove-Item $backendOut,$backendErr,$frontendOut,$frontendErr -ErrorAction SilentlyContinue

function Wait-Url([string]$url, [int]$seconds = 45) {
    $deadline = (Get-Date).AddSeconds($seconds)
    while ((Get-Date) -lt $deadline) {
        try {
            $response = Invoke-WebRequest -Uri $url -TimeoutSec 3 -UseBasicParsing
            if ($response.StatusCode -eq 200) { return }
        } catch {
        }
        Start-Sleep -Milliseconds 500
    }
    throw "Timed out waiting for $url"
}

$backendProcess = $null
$frontendProcess = $null
try {
    if (-not (Test-Path (Join-Path $here "dist\index.html"))) {
        throw "dist/index.html not found; run 'npm.cmd run build' in frontend/tests/b-pages first."
    }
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

    Wait-Url "http://127.0.0.1:8010/api/health"
    Wait-Url "http://127.0.0.1:5173/"

    & $node (Join-Path $here "run_browser_tests.mjs")
    if ($LASTEXITCODE -ne 0) { throw "Browser tests failed with exit code $LASTEXITCODE" }
}
finally {
    if ($frontendProcess) {
        $frontendProcess.Refresh()
        if (-not $frontendProcess.HasExited) { Stop-Process -Id $frontendProcess.Id -Force -ErrorAction SilentlyContinue }
    }
    if ($backendProcess) {
        $backendProcess.Refresh()
        if (-not $backendProcess.HasExited) { Stop-Process -Id $backendProcess.Id -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path $tmp) { Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}
