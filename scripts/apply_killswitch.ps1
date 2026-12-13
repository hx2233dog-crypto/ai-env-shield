#requires -Version 5.1
<#
.SYNOPSIS
  AI-Env-Shield v4.0.0 Kill Switch 执行器（支持 preview / enable / disable）。
  - 蓝绿原子切换：先创建并校验新批次防火墙规则，确认完整后再删除旧批次，消除保护空窗；中途失败自动回滚。
  - 原始环境快照：首次启用前备份 Chrome/Edge 策略与 tzautoupdate 原始值至 config\env_snapshot.json，关闭时按快照精确还原。
#>
param(
  [ValidateSet('preview','enable','disable')]
  [string]$Action = 'preview',
  [string]$Targets = 'claude,antigravity,cursor,chrome'
)

$ErrorActionPreference = 'Stop'
$RulePrefix   = 'AIEnvShield_KillSwitch_'
$RootDir      = Split-Path -Parent $PSScriptRoot
$SnapshotFile = Join-Path $RootDir 'config\env_snapshot.json'

function Test-IsAdmin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $p  = New-Object Security.Principal.WindowsPrincipal($id)
  return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-RegValueState([string]$Path, [string]$Name) {
  if (-not (Test-Path $Path)) {
    return [pscustomobject]@{ pathExists=$false; exists=$false; value=$null }
  }
  try {
    $item = Get-ItemProperty -Path $Path -Name $Name -ErrorAction Stop
    return [pscustomobject]@{ pathExists=$true; exists=$true; value=$item.$Name }
  } catch {
    return [pscustomobject]@{ pathExists=$true; exists=$false; value=$null }
  }
}

function Save-OriginalSnapshotIfMissing {
  if (Test-Path $SnapshotFile) { return }
  New-Item -ItemType Directory -Path (Split-Path -Parent $SnapshotFile) -Force | Out-Null
  $snap = [pscustomobject]@{
    capturedAt = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    chromeDoH  = Get-RegValueState 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'DnsOverHttpsMode'
    chromeRtc  = Get-RegValueState 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'WebRtcIPHandling'
    edgeDoH    = Get-RegValueState 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'DnsOverHttpsMode'
    edgeRtc    = Get-RegValueState 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'WebRtcIPHandling'
    tzAuto     = Get-RegValueState 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' 'Start'
  }
  Set-Content -Path $SnapshotFile -Value ($snap | ConvertTo-Json -Depth 4) -Encoding UTF8
}

function Restore-RegValue([string]$Path, [string]$Name, $State, [string]$PropType = 'String') {
  if ($State -and $State.exists) {
    if (-not (Test-Path $Path)) { New-Item -Path $Path -Force | Out-Null }
    New-ItemProperty -Path $Path -Name $Name -Value $State.value -PropertyType $PropType -Force | Out-Null
  } else {
    if (Test-Path $Path) {
      Remove-ItemProperty -Path $Path -Name $Name -ErrorAction SilentlyContinue
    }
  }
}

function Get-DiscoveredClients {
  param([string[]]$Selected)
  $items = New-Object System.Collections.Generic.List[object]

  if ($Selected -contains 'claude') {
    Get-ChildItem 'C:\Program Files\WindowsApps' -Directory -Filter 'Claude_*' -ErrorAction SilentlyContinue | ForEach-Object {
      $exe = Join-Path $_.FullName 'app\Claude.exe'
      if (Test-Path $exe) { $items.Add([pscustomobject]@{ app='Claude Desktop (MSIX)'; category='claude'; path=$exe }) }
    }
    $claudeData = Join-Path $env:LOCALAPPDATA 'Claude-Data'
    if (Test-Path $claudeData) {
      Get-ChildItem $claudeData -Recurse -Filter 'claude.exe' -ErrorAction SilentlyContinue | ForEach-Object {
        $items.Add([pscustomobject]@{ app='Claude Code Engine'; category='claude'; path=$_.FullName })
      }
    }
    Get-ChildItem (Join-Path $env:LOCALAPPDATA 'Packages') -Directory -Filter 'Claude_*' -ErrorAction SilentlyContinue | ForEach-Object {
      Get-ChildItem $_.FullName -Recurse -Filter 'chrome-native-host.exe' -ErrorAction SilentlyContinue | ForEach-Object {
        $items.Add([pscustomobject]@{ app='Claude NativeHost'; category='claude'; path=$_.FullName })
      }
    }
    $legacyClaude = Join-Path $env:LOCALAPPDATA 'AnthropicClaude\claude.exe'
    if (Test-Path $legacyClaude) {
      $items.Add([pscustomobject]@{ app='Claude Desktop'; category='claude'; path=$legacyClaude })
    }
  }

  if ($Selected -contains 'antigravity') {
    @(
      @{ name='Antigravity App'; path=(Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\Antigravity.exe') },
      @{ name='Antigravity Language Server'; path=(Join-Path $env:LOCALAPPDATA 'Programs\Antigravity\resources\bin\language_server.exe') }
    ) | ForEach-Object {
      if (Test-Path $_.path) { $items.Add([pscustomobject]@{ app=$_.name; category='antigravity'; path=$_.path }) }
    }
  }

  if ($Selected -contains 'cursor') {
    @(
      (Join-Path $env:LOCALAPPDATA 'Programs\cursor\Cursor.exe'),
      'C:\Program Files\Cursor\Cursor.exe'
    ) | ForEach-Object {
      if (Test-Path $_) { $items.Add([pscustomobject]@{ app='Cursor IDE'; category='cursor'; path=$_ }) }
    }
  }

  if ($Selected -contains 'chrome') {
    @(
      'C:\Program Files\Google\Chrome\Application\chrome.exe',
      'C:\Program Files (x86)\Google\Chrome\Application\chrome.exe',
      (Join-Path $env:LOCALAPPDATA 'Google\Chrome\Application\chrome.exe')
    ) | ForEach-Object {
      if (Test-Path $_) { $items.Add([pscustomobject]@{ app='Google Chrome'; category='chrome'; path=$_ }) }
    }
  }

  $seen = @{}
  $unique = New-Object System.Collections.Generic.List[object]
  foreach ($it in $items) {
    $k = $it.path.ToLowerInvariant()
    if (-not $seen.ContainsKey($k)) {
      $seen[$k] = $true
      $unique.Add($it)
    }
  }
  return $unique
}

$selectedList = @($Targets.Split(',') | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ })
$physAdapters = @(Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name)
$clients = @(Get-DiscoveredClients -Selected $selectedList)

if ($Action -eq 'preview') {
  [pscustomobject]@{
    ok           = $true
    action       = 'preview'
    isAdmin      = (Test-IsAdmin)
    physAdapters = $physAdapters
    count        = $clients.Count
    clients      = $clients
  } | ConvertTo-Json -Depth 5
  exit 0
}

if (-not (Test-IsAdmin)) {
  [pscustomobject]@{
    ok      = $false
    action  = $Action
    needUac = $true
    message = '需要管理员权限才能修改 Windows 防火墙规则。请以管理员身份运行启动器，或在弹窗中点击同意。'
  } | ConvertTo-Json -Depth 4
  exit 2
}

if ($Action -eq 'disable') {
  $old  = @(Get-NetFirewallRule -DisplayName "$RulePrefix*" -ErrorAction SilentlyContinue)
  $old2 = @(Get-NetFirewallRule -DisplayName 'Baixiao_KillSwitch_*' -ErrorAction SilentlyContinue)
  $all  = @($old + $old2)
  if ($all.Count -gt 0) { $all | Remove-NetFirewallRule }

  # 严格按原始快照恢复 Chrome / Edge 策略与 tzautoupdate（不误删用户原有配置）
  $restoredFromSnap = $false
  if (Test-Path $SnapshotFile) {
    try {
      $snap = Get-Content $SnapshotFile -Raw -Encoding UTF8 | ConvertFrom-Json
      Restore-RegValue 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'DnsOverHttpsMode' $snap.chromeDoH 'String'
      Restore-RegValue 'HKLM:\SOFTWARE\Policies\Google\Chrome' 'WebRtcIPHandling' $snap.chromeRtc 'String'
      Restore-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'DnsOverHttpsMode' $snap.edgeDoH 'String'
      Restore-RegValue 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' 'WebRtcIPHandling' $snap.edgeRtc 'String'
      if ($snap.tzAuto -and $snap.tzAuto.exists) {
        Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -Name 'Start' -Value ([int]$snap.tzAuto.value) -ErrorAction SilentlyContinue
      }
      Remove-Item $SnapshotFile -Force -ErrorAction SilentlyContinue
      $restoredFromSnap = $true
    } catch {}
  }
  if (-not $restoredFromSnap) {
    foreach ($bp in @('HKLM:\SOFTWARE\Policies\Google\Chrome', 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) {
      if (Test-Path $bp) {
        Remove-ItemProperty -Path $bp -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue
        Remove-ItemProperty -Path $bp -Name 'WebRtcIPHandling' -ErrorAction SilentlyContinue
      }
    }
    Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -Name 'Start' -Value 3 -ErrorAction SilentlyContinue
  }

  [pscustomobject]@{
    ok               = $true
    action           = 'disable'
    removed          = $all.Count
    restoredSnapshot = $restoredFromSnap
    message          = "已清除 $($all.Count) 条防漏锁规则，并$(if($restoredFromSnap){'按原始环境快照精确还原'}else{'清理还原'})浏览器策略与时区服务。"
  } | ConvertTo-Json -Depth 4
  exit 0
}

if ($Action -eq 'enable') {
  if ($physAdapters.Count -eq 0) { throw '未检测到物理网卡。' }
  if ($clients.Count -eq 0) { throw '未扫描到勾选的任何目标程序。' }

  # 1. 首次启用前保存原始环境快照（防止覆盖用户原有浏览器/系统策略）
  Save-OriginalSnapshotIfMissing

  # 2. 蓝绿原子切换：先创建并校验新批次全部防火墙规则，成功后再移除旧批次（零保护空窗；中途异常自动回滚新批次）
  $batchId   = (Get-Date).ToString('yyyyMMddHHmmss')
  $newPrefix = "${RulePrefix}b${batchId}_"
  $oldRules  = @(Get-NetFirewallRule -DisplayName "$RulePrefix*" -ErrorAction SilentlyContinue)
  $createdNames = New-Object System.Collections.Generic.List[string]

  try {
    $idx = 0
    foreach ($c in $clients) {
      $idx++
      $leaf = Split-Path $c.path -Leaf
      $ruleName = "${newPrefix}${idx}_${leaf}"
      New-NetFirewallRule `
        -DisplayName $ruleName `
        -Direction Outbound `
        -Action Block `
        -Program $c.path `
        -InterfaceAlias $physAdapters `
        -Profile Any `
        -Enabled True `
        -Description "AI-Env-Shield Kill Switch (batch $batchId): block direct physical NIC traffic for $leaf" | Out-Null
      $createdNames.Add($ruleName)
    }

    # 校验新批次规则数量全部落盘生效
    $verifiedNew = @(Get-NetFirewallRule -DisplayName "$newPrefix*" -ErrorAction SilentlyContinue)
    if ($verifiedNew.Count -lt $clients.Count) {
      throw "新防火墙规则校验不完整（期望 $($clients.Count)，实际 $($verifiedNew.Count)），已回滚并保留旧规则。"
    }
  } catch {
    # 回滚：仅删除本轮半成品规则，原旧规则毫发无损
    if ($createdNames.Count -gt 0) {
      Get-NetFirewallRule -DisplayName "$newPrefix*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule -ErrorAction SilentlyContinue
    }
    throw $_
  }

  # 新规则已全部验证生效，安全清理上一批旧规则
  if ($oldRules.Count -gt 0) {
    $oldRules | Where-Object { $_.DisplayName -notlike "$newPrefix*" } | Remove-NetFirewallRule -ErrorAction SilentlyContinue
  }

  # 3. 通过官方策略全局关闭 Chrome & Edge 的 DoH 与非代理 WebRTC 泄漏
  foreach ($bp in @('HKLM:\SOFTWARE\Policies\Google\Chrome', 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) {
    if (-not (Test-Path $bp)) { New-Item -Path $bp -Force | Out-Null }
    New-ItemProperty -Path $bp -Name 'DnsOverHttpsMode' -Value 'off' -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $bp -Name 'WebRtcIPHandling' -Value 'disable_non_proxied_udp' -PropertyType String -Force | Out-Null
  }

  [pscustomobject]@{
    ok             = $true
    action         = 'enable'
    batchId        = $batchId
    lockedCount    = $clients.Count
    physAdapters   = $physAdapters
    chromeHardened = $true
    message        = "已通过蓝绿原子切换锁定 $($clients.Count) 个程序（拦截物理网卡：$($physAdapters -join ', ')），并应用 Chrome/Edge 防漏策略（已保留原始配置快照）。"
  } | ConvertTo-Json -Depth 4
  exit 0
}
