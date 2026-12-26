# ============================================================
# StudentMS 一键启动脚本
# 用法：在项目根目录执行  .\start.ps1
#
# 会依次做：
#   1) 检查 MySQL 是否可连接（数据库 student_management 是否已建好）
#   2) 后台启动 FastAPI 后端（127.0.0.1:8000）
#   3) 后台启动 Vite 前端（frontend-v2，http://127.0.0.1:5175）
#   4) 等待就绪后打印访问地址
#
# 前端已切换到 v2（内部工具风格，端口 5175）。
# 旧版前端 v1（frontend/，端口 5173）保留在仓库里，如需启动请到 frontend/ 目录
# 自行执行 npm run dev。
#
# 依赖已预装在 .runtime 下（沙箱环境下不能用常规 venv/node_modules）：
#   .runtime\pylibs     Python 依赖（FastAPI / SQLAlchemy / PyMySQL ...）
#   .runtime\venv       备用
#   前端 node_modules   位于 frontend-v2\node_modules（由 npm install 安装）
# ============================================================

$ErrorActionPreference = 'Continue'
$Root = $PSScriptRoot

$Python   = 'D:\Anacoda\python.exe'
$MySQL    = 'D:\MySQL\mysql-8.4.11-winx64\bin\mysql.exe'
$DBName   = 'student_management'

# 数据库密码来源（按优先级）：
#   1) 环境变量 DB_PASSWORD
#   2) backend/.env 里的 DB_PASSWORD（.env 已被 .gitignore 忽略，不会提交）
# 不要在本脚本里写死密码。
$DBPass = $env:DB_PASSWORD
if (-not $DBPass -and (Test-Path (Join-Path $Root 'backend\.env'))) {
    $line = Get-Content (Join-Path $Root 'backend\.env') -ErrorAction SilentlyContinue |
        Where-Object { "$_" -match '^\s*DB_PASSWORD\s*=' } | Select-Object -First 1
    if ($line) { $DBPass = ("$line" -replace '^\s*DB_PASSWORD\s*=\s*', '').Trim() }
}
if (-not $DBPass) {
    Write-Host "`n==> 检查 MySQL 连接" -ForegroundColor Cyan
    Write-Host '    !!  未找到数据库密码。请任选其一：' -ForegroundColor Red
    Write-Host '        - 设置环境变量： $env:DB_PASSWORD = "你的密码"'
    Write-Host '        - 或把 backend/.env.example 复制为 backend/.env 并填写 DB_PASSWORD'
    exit 1
}

function Write-Step($msg) { Write-Host "`n==> $msg" -ForegroundColor Cyan }
function Write-Ok($msg)   { Write-Host "    OK  $msg" -ForegroundColor Green }
function Write-Bad($msg)  { Write-Host "    !!  $msg" -ForegroundColor Red }

# ---------- 1. 检查 MySQL ----------
Write-Step '检查 MySQL 连接'
$probeRaw = & $MySQL -u root "-p$DBPass" -N -B --connect-timeout=5 `
    -e "SELECT COUNT(*) FROM information_schema.TABLES WHERE TABLE_SCHEMA='$DBName';" 2>&1
$probe = @($probeRaw | Where-Object { "$_" -notmatch '^mysql: \[Warning\]' })
if ($LASTEXITCODE -ne 0 -or -not $probe) {
    Write-Bad "无法连接 MySQL 或密码不对"
    Write-Host '    请确认 MySQL 服务已启动，并检查环境变量 DB_PASSWORD / backend/.env 中的 DB_PASSWORD'
    $rawText = [string]::Join(' ', @($probeRaw | ForEach-Object { "$_" }))
    if ($rawText) { Write-Host ('    原始输出: ' + $rawText) }
    exit 1
}
$tableCount = ("$($probe[-1])").Trim()
Write-Ok "MySQL 可连接，数据库 $DBName 有 $tableCount 张表/视图"
if ([int]$tableCount -lt 6) {
    Write-Bad "数据库结构不完整，请先在 database/ 目录按顺序执行 01~07 脚本"
    exit 1
}

# ---------- 2. 启动后端 ----------
Write-Step '启动后端 FastAPI（127.0.0.1:8000）'
$backendLog = Join-Path $Root '.runtime\backend.log'
$env:PYTHONPATH        = Join-Path $Root '.runtime\pylibs'
$env:PYTHONNOUSERSITE  = '1'
$env:DB_HOST = 'localhost'
$env:DB_PORT = '3306'
$env:DB_USER = 'root'
$env:DB_PASSWORD = $DBPass
$env:DB_NAME = $DBName

$backend = Start-Process -FilePath $Python `
    -ArgumentList '-s', '-m', 'uvicorn', 'app.main:app', '--host', '127.0.0.1', '--port', '8000' `
    -WorkingDirectory (Join-Path $Root 'backend') `
    -RedirectStandardOutput $backendLog -RedirectStandardError "$backendLog.err" `
    -WindowStyle Hidden -PassThru
Write-Ok "后端进程已启动（PID $($backend.Id)），日志：$backendLog"

# ---------- 3. 启动前端 ----------
Write-Step '启动前端 Vite（frontend-v2，http://127.0.0.1:5175）'
$frontDir = Join-Path $Root 'frontend-v2'
if (-not (Test-Path $frontDir)) {
    Write-Bad 'frontend-v2 目录不存在'
    exit 1
}
if (-not (Test-Path (Join-Path $frontDir 'node_modules'))) {
    Write-Bad 'frontend-v2\node_modules 不存在，请先在 frontend-v2 目录执行 npm install'
    exit 1
}
$env:npm_config_cache = Join-Path $Root '.npm-cache'
Push-Location $frontDir
$frontend = Start-Process -FilePath 'npm.cmd' -ArgumentList 'run', 'dev' `
    -RedirectStandardOutput (Join-Path $Root '.runtime\frontend-v2.log') `
    -RedirectStandardError (Join-Path $Root '.runtime\frontend-v2.log.err') `
    -WindowStyle Hidden -PassThru
Pop-Location
Write-Ok "前端进程已启动（PID $($frontend.Id)）"

# ---------- 4. 等待就绪 ----------
Write-Step '等待服务就绪'
$ready = $false
foreach ($i in 1..30) {
    Start-Sleep -Milliseconds 700
    try {
        $h = Invoke-RestMethod 'http://127.0.0.1:8000/api/health' -TimeoutSec 2
        $f = Invoke-WebRequest 'http://127.0.0.1:5175/' -TimeoutSec 2 -UseBasicParsing
        if ($h.code -eq 200 -and $f.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
}

if ($ready) {
    Write-Ok '前后端均已就绪'
} else {
    Write-Bad '服务未在预期时间内就绪，请查看 .runtime 下的日志'
}

Write-Host "`n================ 访问地址 ================" -ForegroundColor Yellow
Write-Host '  前端页面（v2）： http://127.0.0.1:5175' -ForegroundColor Yellow
Write-Host '  接口文档：       http://127.0.0.1:8000/docs' -ForegroundColor Yellow
Write-Host '  健康检查：       http://127.0.0.1:8000/api/health' -ForegroundColor Yellow
Write-Host '==========================================' -ForegroundColor Yellow
Write-Host "`n停止服务请执行： .\stop.ps1" -ForegroundColor Gray
Write-Host '或直接结束上面打印的两个 PID' -ForegroundColor Gray