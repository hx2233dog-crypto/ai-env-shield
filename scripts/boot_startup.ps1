# AI-Env-Shield Pro — 开机全自动拉起守护（小猫咪 + TUN 检查 + 防断网死锁兜底 + 托盘红绿灯看家）
# 由 Windows 计划任务 AIEnvShield_AutoBoot 在用户登录时静默以最高权限执行
$ErrorActionPreference = 'SilentlyContinue'

$Root = Split-Path -Parent $PSScriptRoot
$LogFile = Join-Path $Root 'config\boot_startup.log'
New-Item -ItemType Directory -Path (Join-Path $Root 'config') -Force | Out-Null

function Write-BootLog([string]$msg) {
  $ts = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
  Add-Content -Path $LogFile -Value "[$ts] $msg" -Encoding UTF8
}

function Find-ClashVergeExe {
  foreach ($protoReg in @('HKCU:\Software\Classes\clash\shell\open\command', 'HKLM:\Software\Classes\clash\shell\open\command')) {
    try {
      $cmd = (Get-ItemProperty -Path $protoReg -ErrorAction Stop).'(default)'
      if ($cmd -match '"?([A-Za-z]:\\[^"]+?clash-verge\.exe)"?') {
        if (Test-Path $Matches[1]) { return $Matches[1] }
      }
    } catch {}
  }
  foreach ($p in @(
    'C:\Program Files\Clash Verge\clash-verge.exe',
    'C:\Program Files (x86)\Clash Verge\clash-verge.exe',
    (Join-Path $env:LOCALAPPDATA 'Clash Verge\clash-verge.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Clash Verge\clash-verge.exe')
  )) {
    if (Test-Path $p) { return $p }
  }
  return ''
}

Write-BootLog '=== AI-Env-Shield Pro Boot Startup Begin ==='

# 1. 确保 Clash Verge Rev 已拉起
$clashRunning = @(Get-Process -Name 'clash-verge','Clash Verge' -ErrorAction SilentlyContinue).Count -gt 0
if (-not $clashRunning) {
  $clashExe = Find-ClashVergeExe
  if ($clashExe) {
    Write-BootLog "Launching Clash Verge Rev: $clashExe"
    Start-Process -FilePath $clashExe -WindowStyle Minimized
  } else {
    Write-BootLog 'WARN: Clash Verge Rev executable not found.'
  }
} else {
  Write-BootLog 'Clash Verge Rev already running.'
}

# 2. 等待最多 20 秒让内核与 TUN 虚拟网卡就绪
$tunReady = $false
for ($i = 0; $i -lt 10; $i++) {
  Start-Sleep -Seconds 2
  $tun = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { $_.Status -eq 'Up' -and ($_.InterfaceDescription -match 'Wintun|Meta|Mihomo|Clash' -or $_.Name -match 'Mihomo|Meta|Clash') }
  if ($tun) {
    $tunReady = $true
    Write-BootLog "TUN adapter UP: $($tun[0].Name)"
    break
  }
}

# 3. 断网防死锁兜底：若 20 秒后 TUN 与小猫咪均未就绪，清理残留的 127.0.0.1 死系统代理防止全机断网
if (-not $tunReady) {
  $mihomoAlive = @(Get-Process -Name 'verge-mihomo','clash-verge' -ErrorAction SilentlyContinue).Count -gt 0
  if (-not $mihomoAlive) {
    try {
      $inet = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings'
      $pEnable = (Get-ItemProperty -Path $inet -Name ProxyEnable -ErrorAction SilentlyContinue).ProxyEnable
      $pServer = (Get-ItemProperty -Path $inet -Name ProxyServer -ErrorAction SilentlyContinue).ProxyServer
      if ($pEnable -eq 1 -and $pServer -match '127\.0\.0\.1|localhost') {
        Set-ItemProperty -Path $inet -Name ProxyEnable -Value 0
        Write-BootLog "FALLBACK: Cleared stale local system proxy ($pServer) to prevent total internet lockout."
      }
    } catch {}
  } else {
    Write-BootLog 'Clash process alive; waiting for user/profile TUN init.'
  }
}

# 4. 静默拉起本地控制台后台服务（127.0.0.1:18765，不弹浏览器，方便随时从托盘秒开控制台）
$srvScript = Join-Path $Root 'server.ps1'
if (Test-Path $srvScript) {
  $srvRunning = $false
  try {
    $r = Invoke-WebRequest -Uri 'http://127.0.0.1:18765/api/health' -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
    if ($r.StatusCode -eq 200) { $srvRunning = $true }
  } catch {}
  if (-not $srvRunning) {
    Write-BootLog 'Launching AI-Env-Shield silent backend server (-NoBrowser)...'
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$srvScript`" -NoBrowser"
  }
}

# 5. 自动拉起 Pro 45 秒后台托盘红绿灯看家守护（避免重复多开）
$guardScript = Join-Path $PSScriptRoot 'tray_guard.ps1'
if (Test-Path $guardScript) {
  $guardRunning = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -match 'tray_guard\.ps1' }).Count -gt 0
  if (-not $guardRunning) {
    Write-BootLog 'Launching Pro 45s Tray Guard...'
    Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$guardScript`" -Silent"
  } else {
    Write-BootLog 'Tray Guard already running.'
  }
}

Write-BootLog '=== Boot Startup Finished ==='
