#requires -Version 5.1
<#
.SYNOPSIS
  AI-Env-Shield Kill Switch 执行器（支持 preview / enable / disable）。
  纯 Windows 原生防火墙规则，仅拦截目标程序在【物理网卡】上的直连出站，
  放行 Clash/Mihomo TUN 虚拟网卡与 127.0.0.1 本地回环。
#>
param(
  [ValidateSet('preview','enable','disable')]
  [string]$Action = 'preview',
  [string]$Targets = 'claude,antigravity,cursor,chrome'
)

$ErrorActionPreference = 'Stop'
$RulePrefix = 'AIEnvShield_KillSwitch_'

function Test-IsAdmin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $p  = New-Object Security.Principal.WindowsPrincipal($id)
  return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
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

  # 按路径去重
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
  $old = @(Get-NetFirewallRule -DisplayName "$RulePrefix*" -ErrorAction SilentlyContinue)
  $old2 = @(Get-NetFirewallRule -DisplayName 'Baixiao_KillSwitch_*' -ErrorAction SilentlyContinue)
  $all = @($old + $old2)
  if ($all.Count -gt 0) { $all | Remove-NetFirewallRule }

  # 同步移除 Chrome & Edge 防泄漏策略并恢复 Windows 自动时区服务可用
  foreach ($bp in @('HKLM:\SOFTWARE\Policies\Google\Chrome', 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) {
    if (Test-Path $bp) {
      Remove-ItemProperty -Path $bp -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue
      Remove-ItemProperty -Path $bp -Name 'WebRtcIPHandling' -ErrorAction SilentlyContinue
    }
  }
  Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -Name 'Start' -Value 3 -ErrorAction SilentlyContinue

  [pscustomobject]@{
    ok      = $true
    action  = 'disable'
    removed = $all.Count
    message = "已清除 $($all.Count) 条防漏锁规则并还原 Chrome 策略，所有程序已恢复物理网卡直连。"
  } | ConvertTo-Json -Depth 4
  exit 0
}

if ($Action -eq 'enable') {
  if ($physAdapters.Count -eq 0) { throw '未检测到物理网卡。' }
  if ($clients.Count -eq 0) { throw '未扫描到勾选的任何目标程序。' }

  Get-NetFirewallRule -DisplayName "$RulePrefix*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
  $idx = 0
  foreach ($c in $clients) {
    $idx++
    $leaf = Split-Path $c.path -Leaf
    $ruleName = "${RulePrefix}${idx}_${leaf}"
    New-NetFirewallRule `
      -DisplayName $ruleName `
      -Direction Outbound `
      -Action Block `
      -Program $c.path `
      -InterfaceAlias $physAdapters `
      -Profile Any `
      -Enabled True `
      -Description "AI-Env-Shield Kill Switch: block direct physical NIC traffic for $leaf" | Out-Null
  }

  # 自动通过官方策略全局关闭所有 Chrome & Edge 的安全 DNS 与非代理 WebRTC 泄漏
  foreach ($bp in @('HKLM:\SOFTWARE\Policies\Google\Chrome', 'HKLM:\SOFTWARE\Policies\Microsoft\Edge')) {
    if (-not (Test-Path $bp)) {
      New-Item -Path $bp -Force | Out-Null
    }
    New-ItemProperty -Path $bp -Name 'DnsOverHttpsMode' -Value 'off' -PropertyType String -Force | Out-Null
    New-ItemProperty -Path $bp -Name 'WebRtcIPHandling' -Value 'disable_non_proxied_udp' -PropertyType String -Force | Out-Null
  }

  [pscustomobject]@{
    ok           = $true
    action       = 'enable'
    lockedCount  = $clients.Count
    physAdapters = $physAdapters
    chromeHardened = $true
    message      = "已锁定 $($clients.Count) 个程序（拦截物理网卡：$($physAdapters -join ', ')），并已自动全局关闭全部 Chrome 安全 DNS 与 WebRTC 泄漏（重启 Chrome 立即生效）。"
  } | ConvertTo-Json -Depth 4
  exit 0
}
