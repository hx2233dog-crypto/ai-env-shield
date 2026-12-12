#requires -Version 5.1
<#
.SYNOPSIS
  AI-Env-Shield Pro 后台托盘红绿灯守护进程（纯 Windows .NET 原生托盘，零依赖）。
  每 45 秒巡检一次：
  1. 检测 Clash TUN 虚拟网卡是否在线；
  2. 检测是否有第三方加速器/VPN 虚拟网卡抢路由冲突；
  3. 检测本机 Claude MSIX 等 AI 客户端是否更新出新版本路径，若已开锁则自动补锁。
#>
param(
  [int]$IntervalSeconds = 45
)

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$RootDir = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$KsScript = Join-Path $RootDir 'scripts\apply_killswitch.ps1'

function New-DotIcon {
  param([System.Drawing.Color]$Color)
  $bmp = New-Object System.Drawing.Bitmap 16, 16
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = 'AntiAlias'
  $g.Clear([System.Drawing.Color]::Transparent)
  $brush = New-Object System.Drawing.SolidBrush $Color
  $g.FillEllipse($brush, 2, 2, 12, 12)
  $g.Dispose()
  $brush.Dispose()
  return [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}

$iconGreen  = New-DotIcon -Color ([System.Drawing.Color]::FromArgb(16, 185, 129))
$iconYellow = New-DotIcon -Color ([System.Drawing.Color]::FromArgb(245, 158, 11))
$iconRed    = New-DotIcon -Color ([System.Drawing.Color]::FromArgb(239, 68, 68))

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $iconGreen
$notify.Text = 'AI-Env-Shield Pro 守护中'
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$itemOpen = $menu.Items.Add('打开控制台 (127.0.0.1:18765)')
$itemRefresh = $menu.Items.Add('立即巡检并刷新防漏锁')
$itemExit = $menu.Items.Add('退出后台守护')
$notify.ContextMenuStrip = $menu

$script:lastAlert = ''

function Invoke-GuardCheck {
  param([bool]$ForceRefresh = $false)
  $tunUp = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
    ($_.Name -match 'Meta|Clash|utun|wintun|sing' -or $_.InterfaceDescription -match 'Wintun|Meta') -and $_.Status -eq 'Up'
  }).Count -gt 0

  $conflictNics = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
    $_.Status -eq 'Up' -and ($_.Name -match 'UU|NetEase|Leigod|Xunyou|Tap|OpenVPN|WireGuard|Tailscale|ZeroTier' -or $_.InterfaceDescription -match 'TAP-Windows|NetEase|UU|OpenVPN|WireGuard') -and ($_.Name -notmatch 'Meta|Clash|utun|sing')
  })

  # 若已开启过防漏锁，检查是否有 MSIX 更新导致的新增未锁定 exe
  $existingRules = @(Get-NetFirewallRule -DisplayName 'AIEnvShield_KillSwitch_*' -ErrorAction SilentlyContinue)
  if ($existingRules.Count -gt 0 -or $ForceRefresh) {
    try {
      $prev = (& $KsScript -Action preview -Targets 'claude,antigravity,cursor,chrome') | ConvertFrom-Json
      if ($prev.count -gt $existingRules.Count -or $ForceRefresh) {
        & $KsScript -Action enable -Targets 'claude,antigravity,cursor,chrome' | Out-Null
        $notify.ShowBalloonTip(4000, 'AI-Env-Shield 自动补锁', "检测到客户端更新或刷新请求，已自动更新 $($prev.count) 个程序的防漏锁。", [System.Windows.Forms.ToolTipIcon]::Info)
      }
    } catch {}
  }

  if ($conflictNics.Count -gt 0) {
    $notify.Icon = $iconRed
    $notify.Text = 'AI-Env-Shield 警告：检测到加速器/虚拟网卡冲突'
    $msg = "检测到第三方虚拟网卡 ($((($conflictNics | Select-Object -ExpandProperty Name) -join ', '))) 可能与 Clash TUN 抢路由，请切换纯进程模式或先关闭 Claude！"
    if ($script:lastAlert -ne $msg) {
      $script:lastAlert = $msg
      $notify.ShowBalloonTip(5000, 'AI-Env-Shield 冲突警告', $msg, [System.Windows.Forms.ToolTipIcon]::Warning)
    }
  } elseif (-not $tunUp) {
    $notify.Icon = $iconYellow
    $notify.Text = 'AI-Env-Shield 提示：Clash TUN 未开启'
    $msg = '检测到 Clash TUN 虚拟网卡未在线。若在国内使用，请先开启 TUN 再打开 Claude。'
    if ($script:lastAlert -ne $msg) {
      $script:lastAlert = $msg
      $notify.ShowBalloonTip(4000, 'AI-Env-Shield 离线提醒', $msg, [System.Windows.Forms.ToolTipIcon]::Warning)
    }
  } else {
    $notify.Icon = $iconGreen
    $notify.Text = 'AI-Env-Shield Pro · 守护正常 (TUN 在线)'
    $script:lastAlert = ''
  }
}

$openConsole = {
  $alive = $false
  try {
    $r = Invoke-WebRequest -Uri 'http://127.0.0.1:18765/api/health' -UseBasicParsing -TimeoutSec 2 -ErrorAction Stop
    if ($r.StatusCode -eq 200) { $alive = $true }
  } catch {}
  if (-not $alive) {
    $srv = Join-Path (Split-Path -Parent $PSScriptRoot) 'server.ps1'
    if (Test-Path $srv) {
      Start-Process powershell.exe -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$srv`" -NoBrowser"
      Start-Sleep -Milliseconds 1500
    }
  }
  Start-Process 'http://127.0.0.1:18765/'
}
$itemOpen.Add_Click($openConsole)
$notify.Add_DoubleClick($openConsole)
$itemRefresh.Add_Click({ Invoke-GuardCheck -ForceRefresh $true })
$itemExit.Add_Click({
  $timer.Stop()
  $notify.Visible = $false
  $notify.Dispose()
  [System.Windows.Forms.Application]::Exit()
})

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = $IntervalSeconds * 1000
$timer.Add_Tick({ Invoke-GuardCheck })
$timer.Start()

Invoke-GuardCheck
$notify.ShowBalloonTip(3000, 'AI-Env-Shield Pro 已启动', '右下角绿灯常驻守护中：自动监测 TUN 断线、加速器冲突与 Claude 新版更新。', [System.Windows.Forms.ToolTipIcon]::Info)
[System.Windows.Forms.Application]::Run()
