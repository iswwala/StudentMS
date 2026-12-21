$ErrorActionPreference = "Stop"

$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$stateDir = Join-Path $here ".preview"
$stateFile = Join-Path $stateDir "state.json"

# Stop listeners on the two configured preview ports even if a launcher process
# spawned a child Python/Node process, then clean the saved state.
$portPids = @()
$lines = & netstat.exe -ano 2>$null | Select-String -Pattern "LISTENING" | Select-String -Pattern ":8010\s|:5173\s"
foreach ($line in $lines) {
    $parts = ($line.Line -split "\s+") | Where-Object { $_ }
    if ($parts.Count -ge 5) { $portPids += [int]$parts[-1] }
}

$savedPids = @()
if (Test-Path $stateFile) {
    try {
        $state = Get-Content $stateFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $savedPids = @($state.backendPid, $state.frontendPid)
    } catch {
        $savedPids = @()
    }
}

$allPids = @($savedPids + $portPids) | Where-Object { $_ } | Sort-Object -Unique
foreach ($pidValue in $allPids) {
    $process = Get-Process -Id $pidValue -ErrorAction SilentlyContinue
    if ($process) {
        Stop-Process -Id $pidValue -Force -ErrorAction SilentlyContinue
        Write-Output "Stopped PID $pidValue"
    }
}
Remove-Item $stateFile -Force -ErrorAction SilentlyContinue
Write-Output "Preview stop requested for configured ports 8010/5173."
