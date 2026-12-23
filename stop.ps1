# 停止 StudentMS 的前后端服务（结束占用 8000 / 5173 端口的进程）
$ErrorActionPreference = 'SilentlyContinue'

foreach ($port in 8000, 5173) {
    $conns = Get-NetTCPConnection -LocalPort $port -State Listen
    if (-not $conns) {
        Write-Host "端口 $port 没有监听进程" -ForegroundColor Gray
        continue
    }
    $pids = $conns | Select-Object -ExpandProperty OwningProcess -Unique
    foreach ($procId in $pids) {
        $p = Get-Process -Id $procId -ErrorAction SilentlyContinue
        if ($p) {
            Write-Host "结束端口 $port 上的进程 $($p.ProcessName) (PID $procId)" -ForegroundColor Yellow
            Stop-Process -Id $procId -Force
        }
    }
}
Write-Host '已停止。' -ForegroundColor Green