# 停止 StudentMS 的前后端服务
#   - 后端 FastAPI：8000
#   - 前端 v2：5175（如你仍开着旧版 v1 的 5173，这里也一并清掉）
$ErrorActionPreference = 'SilentlyContinue'

foreach ($port in 8000, 5175, 5173) {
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