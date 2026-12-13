#requires -Version 5.1
<#
.SYNOPSIS
  AI-Env-Shield 本地零依赖 Web 控制台服务器（仅绑定 127.0.0.1）。
#>
param(
  [int]$Port = 18765,
  [switch]$NoBrowser,
  [switch]$AppWindow
)

$ErrorActionPreference = 'Stop'
$RootDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$UiFile  = Join-Path $RootDir 'ui\index.html'
$KsScript = Join-Path $RootDir 'scripts\apply_killswitch.ps1'
$AffFile = Join-Path $RootDir 'config\affiliates.json'
$LicenseFile = Join-Path $RootDir 'config\license.json'
$ProfilesFile = Join-Path $RootDir 'config\profiles.json'
$GuardScript = Join-Path $RootDir 'scripts\tray_guard.ps1'
$FloatGuideScript = Join-Path $RootDir 'scripts\floating_guide.ps1'
# RSA 非对称公钥（公开透明，无法反推私钥伪造激活码）
$LicensePublicKeyXml = '<RSAKeyValue><Modulus>s1l33ljNS+B8LBiHvqh16Npa87MbnE6c2Xkp/tXqAywwpzwCfkJVjBLkKS6ah07U9Kcc9cOh8CbIIIKAMowL4fKPS2pablj0pFSznLvWWa5rAs8NXi3xsE5uUN7OkmtAZ45wgucEOErrr03u+2+IwJROE1KCDSM9Rt/XvKGGpJk=</Modulus><Exponent>AQAB</Exponent></RSAKeyValue>'
$OnlineVerifyUrl = '' # 选填：未来部署免费 Cloudflare Worker 在线绑机接口后填入 URL 即可开启 1 码限绑 2 台设备

function Get-MachineFingerprint {
  $guid = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Cryptography' -ErrorAction SilentlyContinue).MachineGuid
  if (-not $guid) { $guid = $env:COMPUTERNAME }
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $h = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes("AI-ENV-SHIELD::$guid"))
  return (([BitConverter]::ToString($h) -replace '-', '').Substring(0, 16)).ToUpperInvariant()
}

function ConvertFrom-Base64Url {
  param([string]$B64Url)
  $s = $B64Url -replace '-', '+' -replace '_', '/'
  switch ($s.Length % 4) {
    2 { $s += '==' }
    3 { $s += '=' }
  }
  return [Convert]::FromBase64String($s)
}

function Test-OfflineLicenseKey {
  param([string]$Key)
  $k = ($Key + '').Trim()
  if ($k -notmatch '^SHIELD2\.([A-Za-z0-9\-]+)\.([A-Za-z0-9\-_]+)$') {
    return $false
  }
  $payload = $Matches[1]
  $sigStr  = $Matches[2]
  try {
    $sigBytes = ConvertFrom-Base64Url -B64Url $sigStr
    $rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider
    $rsa.FromXmlString($LicensePublicKeyXml)
    $dataBytes = [System.Text.Encoding]::UTF8.GetBytes($payload)
    return $rsa.VerifyData($dataBytes, [System.Security.Cryptography.CryptoConfig]::MapNameToOID('SHA256'), $sigBytes)
  } catch {
    return $false
  }
}

$GumroadProductId = 'BbI_8yasGq-cSEZ_tjNalA=='

function Get-GumroadLocalProof([string]$Key, [string]$Hwid) {
  $sha = [System.Security.Cryptography.SHA256]::Create()
  $bytes = [System.Text.Encoding]::UTF8.GetBytes("AIES-GR::$GumroadProductId::$Key::$Hwid")
  $hash = $sha.ComputeHash($bytes)
  return ([BitConverter]::ToString($hash)).Replace('-', '').ToLower()
}

function Test-GumroadLicenseKey([string]$Key) {
  if ($Key -notmatch '^[A-Za-z0-9]{8}-[A-Za-z0-9]{8}-[A-Za-z0-9]{8}-[A-Za-z0-9]{8}$') {
    return [pscustomobject]@{ ok=$false; formatMatch=$false; message='' }
  }
  try {
    $body = @{
      product_id = $GumroadProductId
      license_key = $Key
      increment_uses_count = 'true'
    }
    $r = Invoke-RestMethod -Uri 'https://api.gumroad.com/v2/licenses/verify' -Method Post -Body $body -TimeoutSec 10 -ErrorAction Stop
    if ($r -and $r.success -eq $true) {
      if ($r.purchase -and ($r.purchase.refunded -eq $true -or $r.purchase.chargebacked -eq $true)) {
        return [pscustomobject]@{ ok=$false; formatMatch=$true; message='This Gumroad license has been refunded or revoked.' }
      }
      if ($r.uses -and ([int]$r.uses -gt 5)) {
        return [pscustomobject]@{ ok=$false; formatMatch=$true; message='This license key has reached its maximum device activation limit (5).' }
      }
      return [pscustomobject]@{ ok=$true; formatMatch=$true; message='Gumroad Pro license verified!' }
    }
    return [pscustomobject]@{ ok=$false; formatMatch=$true; message='Invalid Gumroad license key.' }
  } catch {
    return [pscustomobject]@{ ok=$false; formatMatch=$true; message="Gumroad verification failed (check network or key): $($_.Exception.Message)" }
  }
}

function Get-LicenseStatus {
  $hwid = Get-MachineFingerprint
  if (Test-Path $LicenseFile) {
    try {
      $saved = Get-Content $LicenseFile -Raw -Encoding UTF8 | ConvertFrom-Json
      if ($saved.key -and (Test-OfflineLicenseKey -Key $saved.key)) {
        return [pscustomobject]@{ activated=$true; key=$saved.key; hwid=$hwid; mode=$saved.mode }
      }
      if ($saved.mode -eq 'gumroad-pro' -and $saved.key -and $saved.proof) {
        $expected = Get-GumroadLocalProof -Key $saved.key -Hwid $hwid
        if ($saved.proof -eq $expected) {
          return [pscustomobject]@{ activated=$true; key=$saved.key; hwid=$hwid; mode='gumroad-pro' }
        }
      }
    } catch {}
  }
  return [pscustomobject]@{ activated=$false; key=''; hwid=$hwid; mode='free' }
}

function Find-ClashVergeExe {
  # 优先从 Windows 注册表 clash:// 协议精准定位真实安装路径（支持任意盘符）
  foreach ($protoReg in @('HKCU:\Software\Classes\clash\shell\open\command', 'HKLM:\Software\Classes\clash\shell\open\command')) {
    try {
      $cmd = (Get-ItemProperty -Path $protoReg -ErrorAction Stop).'(default)'
      if ($cmd -match '"?([A-Za-z]:\\[^"]+?clash-verge\.exe)"?') {
        $found = $Matches[1]
        if (Test-Path $found) { return $found }
      }
    } catch {}
  }
  $candidates = @(
    'C:\Program Files\Clash Verge\clash-verge.exe',
    'C:\Program Files (x86)\Clash Verge\clash-verge.exe',
    (Join-Path $env:LOCALAPPDATA 'Clash Verge\clash-verge.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Clash Verge\clash-verge.exe')
  )
  foreach ($p in $candidates) {
    if (Test-Path $p) { return $p }
  }
  $reg = Get-ItemProperty 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*','HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
    Where-Object { ($_.DisplayName + '') -match 'Clash Verge' } | Select-Object -First 1
  if ($reg -and $reg.InstallLocation) {
    $exe = Join-Path $reg.InstallLocation 'clash-verge.exe'
    if (Test-Path $exe) { return $exe }
  }
  return ''
}

function Open-UiWindow {
  param([string]$Url, [bool]$UseAppMode)
  if ($UseAppMode) {
    $browsers = @(
      'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe',
      'C:\Program Files\Microsoft\Edge\Application\msedge.exe',
      'C:\Program Files\Google\Chrome\Application\chrome.exe'
    )
    foreach ($b in $browsers) {
      if (Test-Path $b) {
        Start-Process -FilePath $b -ArgumentList "--app=$Url","--window-size=980,780"
        return
      }
    }
  }
  Start-Process $Url
}

function Test-IsAdmin {
  $id = [Security.Principal.WindowsIdentity]::GetCurrent()
  $p  = New-Object Security.Principal.WindowsPrincipal($id)
  return $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Convert-WinTzToIana {
  param([string]$WinTzId)
  $map = @{
    'Korea Standard Time'             = @('Asia/Seoul')
    'China Standard Time'             = @('Asia/Shanghai','Asia/Hong_Kong','Asia/Macau')
    'Taipei Standard Time'            = @('Asia/Taipei')
    'Tokyo Standard Time'             = @('Asia/Tokyo')
    'Singapore Standard Time'         = @('Asia/Singapore')
    'Pacific Standard Time'           = @('America/Los_Angeles')
    'Mountain Standard Time'          = @('America/Denver','America/Phoenix')
    'Central Standard Time'           = @('America/Chicago')
    'Eastern Standard Time'           = @('America/New_York')
    'GMT Standard Time'               = @('Europe/London')
    'W. Europe Standard Time'         = @('Europe/Berlin','Europe/Amsterdam','Europe/Zurich')
    'AUS Eastern Standard Time'       = @('Australia/Sydney','Australia/Melbourne')
  }
  if ($map.ContainsKey($WinTzId)) { return $map[$WinTzId] }
  return @()
}

function Invoke-FullAudit {
  $checks = New-Object System.Collections.Generic.List[object]
  $blockers = New-Object System.Collections.Generic.List[string]
  $score = 0

  # 1. 出口 IP 与 ASN 判定 (25分) - 4 源全 HTTPS 自动容灾（无明文 HTTP）
  $ipInfo = $null
  $ipErr = $null
  $providers = @(
    @{
      name = 'ipwho.is'
      fn   = {
        $r = Invoke-RestMethod -Uri 'https://ipwho.is/' -TimeoutSec 6
        if ($r.success -eq $false) { throw ($r.message) }
        [pscustomobject]@{
          ip       = [string]$r.ip
          country  = [string]$r.country_code
          city     = [string]$r.city
          org      = if ($r.connection -and $r.connection.org) { "AS$($r.connection.asn) $($r.connection.org)" } elseif ($r.connection -and $r.connection.isp) { [string]$r.connection.isp } else { '' }
          timezone = if ($r.timezone -and $r.timezone.id) { [string]$r.timezone.id } else { '' }
        }
      }
    },
    @{
      name = 'ipinfo.io'
      fn   = {
        $r = Invoke-RestMethod -Uri 'https://ipinfo.io/json' -TimeoutSec 6
        [pscustomobject]@{
          ip       = [string]$r.ip
          country  = [string]$r.country
          city     = [string]$r.city
          org      = [string]$r.org
          timezone = [string]$r.timezone
        }
      }
    },
    @{
      name = 'api.ip.sb'
      fn   = {
        $r = Invoke-RestMethod -Uri 'https://api.ip.sb/geoip' -TimeoutSec 6
        [pscustomobject]@{
          ip       = [string]$r.ip
          country  = [string]$r.country_code
          city     = [string]$r.city
          org      = if ($r.asn_organization) { "AS$($r.asn) $($r.asn_organization)" } else { [string]$r.isp }
          timezone = [string]$r.timezone
        }
      }
    },
    @{
      name = 'freeipapi.com'
      fn   = {
        $r = Invoke-RestMethod -Uri 'https://freeipapi.com/api/json' -TimeoutSec 6
        if (-not $r.ipAddress) { throw 'freeipapi empty' }
        $tzFirst = if ($r.timeZones -and $r.timeZones.Count -gt 0) { [string]$r.timeZones[0] } else { '' }
        [pscustomobject]@{
          ip       = [string]$r.ipAddress
          country  = [string]$r.countryCode
          city     = [string]$r.cityName
          org      = ''
          timezone = $tzFirst
        }
      }
    }
  )
  foreach ($prov in $providers) {
    try {
      $cand = & $prov.fn
      if ($cand -and $cand.ip) { $ipInfo = $cand; break }
    } catch {
      $ipErr = "$($prov.name): $($_.Exception.Message)"
    }
  }

  $hostingRegex = 'Amazon|AWS|Google Cloud|Google LLC|Microsoft|Azure|DigitalOcean|Vultr|Linode|Akamai|Oracle|Hetzner|OVH|Alibaba|Tencent|Cloudflare|Choopa|Leaseweb|Server|Hosting|Datacenter|Data Center|Cloud'
  $ipPass = $false
  if ($ipInfo) {
    $org = [string]$ipInfo.org
    $country = [string]$ipInfo.country
    $isRestricted = $country -in @('CN','HK','MO','RU','KP','IR')
    $isHosting = ($org -match $hostingRegex)
    if ($isRestricted) {
      $blockers.Add("出口 IP 位于受限地区 ($country)")
      $checks.Add([pscustomobject]@{
        id='ip'; title='出口 IP 与地区纯净度'; status='fail'; points=0; maxPoints=25;
        summary="$($ipInfo.ip) ($country / $($ipInfo.city)) · $org";
        advice='当前出口处于受限地区（大陆/港澳/俄等），直接登录 Claude 或反重力极易触发封号或地区不可用。请立即切换海外静态 ISP 节点。'
      })
    } elseif ($isHosting) {
      $score += 10
      $blockers.Add('出口 IP 为机房/云厂商 ASN（非住宅 ISP）')
      $checks.Add([pscustomobject]@{
        id='ip'; title='出口 IP 与地区纯净度'; status='warn'; points=10; maxPoints=25;
        summary="$($ipInfo.ip) ($country / $($ipInfo.city)) · $org";
        advice='检测到机房/云厂商特征（Hosting ASN），普通访问可用，但对 Claude 风控风险偏高。建议在链式代理第二跳绑定正规 Static Residential ISP。'
      })
    } else {
      $score += 25
      $ipPass = $true
      $checks.Add([pscustomobject]@{
        id='ip'; title='出口 IP 与地区纯净度'; status='pass'; points=25; maxPoints=25;
        summary="$($ipInfo.ip) ($country / $($ipInfo.city)) · $org";
        advice='出口位于受支持海外地区且具备本土运营商（ISP）特征，纯净度良好。'
      })
    }
  } else {
    $blockers.Add('未能获取当前 HTTPS 出口 IP')
    $checks.Add([pscustomobject]@{
      id='ip'; title='出口 IP 与地区纯净度'; status='fail'; points=0; maxPoints=25;
      summary="无法连接 HTTPS 出口检测接口 ($ipErr)";
      advice='请确认当前网络或 Clash TUN 节点连通正常后重试。'
    })
  }

  # 2. 时区一致性与自动时区锁 (25分)
  $tz = Get-TimeZone
  $tzAuto = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -ErrorAction SilentlyContinue).Start
  $expectedIanas = Convert-WinTzToIana -WinTzId $tz.Id
  $remoteTz = if ($ipInfo) { [string]$ipInfo.timezone } else { '' }
  $tzMatch = ($remoteTz -ne '') -and ($expectedIanas -contains $remoteTz)
  $autoOff = ($tzAuto -eq 4)

  if ($tzMatch -and $autoOff) {
    $score += 25
    $checks.Add([pscustomobject]@{
      id='timezone'; title='系统时区锁与出口对齐'; status='pass'; points=25; maxPoints=25;
      summary="本机 $($tz.Id) ↔ 出口 $remoteTz · 自动时区已关闭";
      advice='本机时区与出口 IP 时区完全一致，且已关闭自动切换，跨国移动不会意外跳变。'
    })
  } elseif ($tzMatch -and -not $autoOff) {
    $score += 15
    $checks.Add([pscustomobject]@{
      id='timezone'; title='系统时区锁与出口对齐'; status='warn'; points=15; maxPoints=25;
      summary="本机 $($tz.Id) ↔ 出口 $remoteTz · 自动时区仍开启";
      advice='建议在 Windows「时间和语言」中关闭「自动设置时区」，防止重启或切网后自动跳回原时区。'
    })
  } else {
    $pts = if ($autoOff) { 5 } else { 0 }
    $score += $pts
    $blockers.Add("系统时区 ($($tz.Id)) 与出口 IP 时区 ($(if($remoteTz){$remoteTz}else{'未知'})) 不一致")
    $checks.Add([pscustomobject]@{
      id='timezone'; title='系统时区锁与出口对齐'; status='fail'; points=$pts; maxPoints=25;
      summary="本机 $($tz.Id) ≠ 出口 $(if($remoteTz){$remoteTz}else{'未知'}) · 自动时区Start=$tzAuto";
      advice='系统时区与出口 IP 归属地不一致！请将 Windows 时区与目标账号国家对齐并关闭自动时区。'
    })
  }

  # 3. TUN 虚拟网卡、代理状态与第三方加速器冲突检测 (20分)
  $clashProcs = @(Get-Process | Where-Object { $_.ProcessName -match 'clash|verge|mihomo|sing-box' })
  $tunNics = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
    ($_.Name -match 'Meta|Clash|utun|wintun|sing' -or $_.InterfaceDescription -match 'Wintun|Meta') -and $_.Status -eq 'Up'
  })
  $conflictNics = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object {
    $_.Status -eq 'Up' -and ($_.Name -match 'UU|NetEase|Leigod|Xunyou|Tap|OpenVPN|WireGuard|Tailscale|ZeroTier' -or $_.InterfaceDescription -match 'TAP-Windows|NetEase|UU|OpenVPN|WireGuard|Wintun') -and ($_.Name -notmatch 'Meta|Clash|utun|sing')
  })
  $accelProcs = @(Get-Process | Where-Object { $_.ProcessName -match 'uu_launcher|uu|leigod|xunyou|biubiu|qiyou' } | Select-Object -ExpandProperty ProcessName -Unique)
  $tunPass = $false

  if ($tunNics.Count -gt 0 -and $conflictNics.Count -eq 0) {
    $score += 20
    $tunPass = $true
    $checks.Add([pscustomobject]@{
      id='tun'; title='TUN 虚拟网卡（防子进程漏流量）'; status='pass'; points=20; maxPoints=20;
      summary="已启用: $(($tunNics | Select-Object -ExpandProperty Name) -join ', ') · 未检测到第三方虚拟网卡冲突";
      advice='系统级 TUN 虚拟网卡在线，且无其他路由器/加速器虚拟网卡抢路由。'
    })
  } elseif ($tunNics.Count -gt 0 -and $conflictNics.Count -gt 0) {
    $score += 10
    $blockers.Add("存在第三方虚拟网卡冲突: $(($conflictNics | Select-Object -ExpandProperty Name) -join ', ')")
    $checks.Add([pscustomobject]@{
      id='tun'; title='TUN 虚拟网卡（检测到多虚拟网卡冲突警告！）'; status='warn'; points=10; maxPoints=20;
      summary="Clash TUN 在线，但同时活跃着第三方虚拟网卡: $(($conflictNics | Select-Object -ExpandProperty Name) -join ', ')";
      advice='【重要警告】检测到游戏加速器/其他 VPN 虚拟网卡正在运行，可能与 Clash TUN 抢路由导致 Claude 漏回直连 IP！请将加速器切为「纯进程模式」。'
    })
  } else {
    $blockers.Add('Clash TUN 虚拟网卡未启用')
    $checks.Add([pscustomobject]@{
      id='tun'; title='TUN 虚拟网卡（防子进程漏流量）'; status='fail'; points=0; maxPoints=20;
      summary="未检测到活跃 TUN 网卡（代理进程数: $($clashProcs.Count)）";
      advice='当前处于直连或未开 TUN。请先在 Clash Verge Rev 设置中开启「虚拟网卡模式（TUN）」。'
    })
  }

  $accelWarning = $null
  if ($conflictNics.Count -gt 0 -or $accelProcs.Count -gt 0) {
    $accelWarning = "检测到加速器/第三方虚拟网卡活动（网卡: $(($conflictNics | Select-Object -ExpandProperty Name) -join ',')；进程: $($accelProcs -join ',')）。切勿同时开启路由/虚拟网卡模式加速，以免抢占路由导致真实 IP 泄漏！"
    if ($blockers -notcontains $accelWarning) { $blockers.Add('检测到加速器/VPN 冲突进程或虚拟网卡') }
  }

  # 4. Chrome/Edge 安全 DNS (DoH) 与 WebRTC 防泄漏策略检查 (10分，关键门禁项)
  $policyDoh = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Google\Chrome' -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue).DnsOverHttpsMode
  $policyRtc = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Google\Chrome' -Name 'WebRtcIPHandling' -ErrorAction SilentlyContinue).WebRtcIPHandling
  $edgeDoh   = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'DnsOverHttpsMode' -ErrorAction SilentlyContinue).DnsOverHttpsMode
  $edgeRtc   = (Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Edge' -Name 'WebRtcIPHandling' -ErrorAction SilentlyContinue).WebRtcIPHandling
  $lsPath = Join-Path $env:LOCALAPPDATA 'Google\Chrome\User Data\Local State'
  $dohMode = 'policy_missing'
  $browserPass = ($policyDoh -eq 'off' -and $policyRtc -eq 'disable_non_proxied_udp' -and $edgeDoh -eq 'off' -and $edgeRtc -eq 'disable_non_proxied_udp')

  if ($browserPass) {
    $score += 10
    $dohMode = "Chrome/Edge DoH=off, WebRTC=disable_non_proxied_udp"
    $checks.Add([pscustomobject]@{
      id='doh'; title='浏览器安全 DNS (DoH) 与 WebRTC 策略锁'; status='pass'; points=10; maxPoints=10;
      summary="全局策略已完整生效: $dohMode";
      advice='已通过官方组策略全局关闭 Chrome / Edge 的安全 DNS 并锁定 WebRTC，减少绕过代理风险。'
    })
  } else {
    if ($policyDoh -eq 'off' -or $edgeDoh -eq 'off') {
      $dohMode = "部分生效 (Chrome: DoH=$policyDoh/RTC=$policyRtc; Edge: DoH=$edgeDoh/RTC=$edgeRtc)"
      $score += 5
    } elseif (Test-Path $lsPath) {
      try {
        $lsJson = Get-Content $lsPath -Raw -Encoding UTF8 | ConvertFrom-Json
        $localDoh = [string]$lsJson.dns_over_https.mode
        $dohMode = if ([string]::IsNullOrEmpty($localDoh)) { '未下发策略 (DoH=automatic, WebRTC未锁)' } else { "未下发策略 (DoH=$localDoh, WebRTC未锁)" }
      } catch { $dohMode = '未下发浏览器防泄漏策略' }
    } else {
      $dohMode = '未下发 Chrome/Edge 组策略防护'
    }
    $blockers.Add('浏览器 DoH/WebRTC 防泄漏组策略未完整启用')
    $checks.Add([pscustomobject]@{
      id='doh'; title='浏览器安全 DNS (DoH) 与 WebRTC 策略锁'; status='warn'; points=$(if($policyDoh -eq 'off' -or $edgeDoh -eq 'off'){5}else{0}); maxPoints=10;
      summary=$dohMode;
      advice='以管理员身份点击「开启防封保护」，将自动备份原策略并下发 Chrome / Edge 防泄漏策略（需重启浏览器生效）。'
    })
  }

  # 5. AI 客户端动态扫描与防火墙硬断网覆盖率（含物理网卡覆盖校验，20分）
  $previewRaw = & $KsScript -Action preview -Targets 'claude,antigravity,cursor,chrome'
  $preview = $previewRaw | ConvertFrom-Json
  $allClients = @($preview.clients)
  $physAdapters = @($preview.physAdapters)
  $ksRules = @(Get-NetFirewallRule -DisplayName 'AIEnvShield_KillSwitch_*' -ErrorAction SilentlyContinue) +
             @(Get-NetFirewallRule -DisplayName 'Baixiao_KillSwitch_*' -ErrorAction SilentlyContinue)

  # 映射每个程序路径对应的已阻断物理网卡集合
  $lockedNicsByPath = @{}
  foreach ($r in $ksRules) {
    if ($r.Enabled -eq 'True' -and $r.Action -eq 'Block') {
      $af = Get-NetFirewallApplicationFilter -AssociatedNetFirewallRule $r -ErrorAction SilentlyContinue
      $ifFilter = Get-NetFirewallInterfaceFilter -AssociatedNetFirewallRule $r -ErrorAction SilentlyContinue
      if ($af -and $af.Program) {
        $key = $af.Program.ToLowerInvariant()
        if (-not $lockedNicsByPath.ContainsKey($key)) {
          $lockedNicsByPath[$key] = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)
        }
        $aliases = @()
        if ($ifFilter -and $ifFilter.InterfaceAlias) { $aliases = @($ifFilter.InterfaceAlias) }
        foreach ($al in $aliases) {
          if ($al) { [void]$lockedNicsByPath[$key].Add([string]$al) }
        }
      }
    }
  }

  $clientReport = New-Object System.Collections.Generic.List[object]
  $protectedCount = 0
  $nicGapCount = 0
  foreach ($c in $allClients) {
    $key = $c.path.ToLowerInvariant()
    $hasRule = $lockedNicsByPath.ContainsKey($key)
    $allNicsCovered = $false
    if ($hasRule) {
      $nicSet = $lockedNicsByPath[$key]
      if ($nicSet.Contains('Any') -or $physAdapters.Count -eq 0) {
        $allNicsCovered = $true
      } else {
        $missing = @($physAdapters | Where-Object { -not $nicSet.Contains($_) })
        if ($missing.Count -eq 0) { $allNicsCovered = $true }
      }
    }
    if ($hasRule -and $allNicsCovered) {
      $protectedCount++
    } elseif ($hasRule -and -not $allNicsCovered) {
      $nicGapCount++
    }
    $clientReport.Add([pscustomobject]@{
      app        = $c.app
      category   = $c.category
      path       = $c.path
      locked     = ($hasRule -and $allNicsCovered)
      nicCovered = $allNicsCovered
    })
  }

  $ksPass = $false
  if ($allClients.Count -eq 0) {
    # 不再白给 20/20 满分，明确标为 warn 提示未检测到受检桌面端
    $score += 10
    $ksPass = $true
    $checks.Add([pscustomobject]@{
      id='killswitch'; title='AI 客户端防漏硬断网锁 (Kill Switch)'; status='warn'; points=10; maxPoints=20;
      summary='未检测到受检 AI 桌面端（不计满分，仅依赖 TUN 与浏览器策略）';
      advice='本机未扫描到 Claude / Cursor / Antigravity / Chrome 可执行文件；如使用自定义安装路径请手动核对。'
    })
  } elseif ($protectedCount -eq $allClients.Count) {
    $score += 20
    $ksPass = $true
    $checks.Add([pscustomobject]@{
      id='killswitch'; title='AI 客户端防漏硬断网锁 (Kill Switch)'; status='pass'; points=20; maxPoints=20;
      summary="全部 $protectedCount / $($allClients.Count) 个程序已锁定全部 $($physAdapters.Count) 张活跃物理网卡";
      advice='物理网卡出站直连已阻断，当代理异常时可大幅降低客户端回退直连的风险。'
    })
  } elseif ($protectedCount -gt 0 -or $nicGapCount -gt 0) {
    $pts = [int][math]::Round(20 * ($protectedCount / $allClients.Count))
    $score += $pts
    $gapMsg = if ($nicGapCount -gt 0) { "（含 $nicGapCount 个程序未覆盖全部当前活跃物理网卡）" } else { '' }
    $blockers.Add("防漏锁覆盖不完整：$protectedCount / $($allClients.Count)$gapMsg")
    $checks.Add([pscustomobject]@{
      id='killswitch'; title='AI 客户端防漏硬断网锁 (Kill Switch)'; status='warn'; points=$pts; maxPoints=20;
      summary="仅 $protectedCount / $($allClients.Count) 个程序完全受保护$gapMsg";
      advice='检测到部分客户端新版路径或新接入的物理网卡（如切换 Wi-Fi/网线）未被规则覆盖，请点击「开启/刷新防漏锁」补齐。'
    })
  } else {
    $blockers.Add("0 / $($allClients.Count) 个 AI 客户端受防漏锁保护")
    $checks.Add([pscustomobject]@{
      id='killswitch'; title='AI 客户端防漏硬断网锁 (Kill Switch)'; status='fail'; points=0; maxPoints=20;
      summary="0 / $($allClients.Count) 个已上锁（当前处于直连放行状态）";
      advice='请先开好 Clash TUN 并点击「开启防漏锁」，避免客户端在代理未启动或闪断时回退直连。'
    })
  }

  # 严格安全门禁：任何关键项未通过，禁止显示 SAFE
  $hardGatePassed = ($ipPass -and $tzMatch -and $tunPass -and $browserPass -and $ksPass -and (-not $accelWarning) -and ($blockers.Count -eq 0))
  if ($score -ge 85 -and $hardGatePassed) {
    $grade = 'SAFE'
  } elseif ($score -ge 55) {
    $grade = 'WARN'
  } else {
    $grade = 'RISK'
  }

  return [pscustomobject]@{
    timestamp    = (Get-Date).ToString('yyyy-MM-dd HH:mm:ss')
    score        = $score
    grade        = $grade
    hardGate     = $hardGatePassed
    blockers     = @($blockers)
    isAdmin      = (Test-IsAdmin)
    physAdapters = $physAdapters
    accelWarning = $accelWarning
    ipInfo       = $ipInfo
    checks       = $checks
    clients      = $clientReport
  }
}

function New-ClashExtendScript {
  param($Body)
  $group   = if ($Body.airportGroup) { [string]$Body.airportGroup } else { '🚀 节点选择' }
  $node    = if ($Body.nodeName) { [string]$Body.nodeName } else { '🏠 独享静态家宽' }
  $proto   = if ($Body.protocol -eq 'http') { 'http' } else { 'socks5' }
  $useTls  = [bool]$Body.tls
  $server  = if ($Body.server) { [string]$Body.server } else { '1.2.3.4' }
  $portNum = if ($Body.port) { [int]$Body.port } else { 12345 }
  $user    = if ($Body.username) { [string]$Body.username } else { 'your_user' }
  $pass    = if ($Body.password) { [string]$Body.password } else { 'your_pass' }
  $lockChrome = [bool]$Body.lockChrome
  $lockAntigravity = [bool]$Body.lockAntigravity
  $lockCursor = [bool]$Body.lockCursor

  $esc = { param($s) ($s -replace '\\','\\' -replace '"','\"') }
  $gEsc = & $esc $group
  $nEsc = & $esc $node
  $sEsc = & $esc $server
  $uEsc = & $esc $user
  $pEsc = & $esc $pass

  $tlsLine = if ($useTls) { "    tls: true," } else { "    // tls: true, // 若服务商提供 HTTPS/TLS 加密端口请开启" }

  $extraRules = New-Object System.Collections.Generic.List[string]
  if ($lockAntigravity) {
    $extraRules.Add("    `"PROCESS-NAME,Antigravity.exe,🛡️ AI专用出口`",")
    $extraRules.Add("    `"PROCESS-NAME,language_server.exe,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,antigravity.google,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,googleapis.com,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,googleusercontent.com,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,gstatic.com,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,google.com,🛡️ AI专用出口`",")
  }
  if ($lockCursor) {
    $extraRules.Add("    `"PROCESS-NAME,Cursor.exe,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,cursor.sh,🛡️ AI专用出口`",")
    $extraRules.Add("    `"DOMAIN-SUFFIX,cursor.com,🛡️ AI专用出口`",")
  }
  if ($lockChrome) {
    $extraRules.Add("    `"PROCESS-NAME,chrome.exe,🛡️ AI专用出口`",")
  }

  $extraBlock = ($extraRules -join "`n").TrimEnd(',')

  $displayNode = if ($nEsc -notmatch [regex]::Escape($sEsc)) { "$nEsc [$sEsc]" } else { $nEsc }

  return @"
// Generated by AI-Env-Shield v3.9.1
// Clash Verge Rev 全局扩展脚本（链式代理 + 节点人话标注 + 防 DNS 泄漏 + 四层不碍事分流）
function main(config) {
  const AIRPORT_GROUP = "$gEsc";

  // 自动给 Just My Socks 晦涩节点名加上易懂的人话标签（同步更新策略组引用，非 JMS 节点原样保留）
  const renameMap = {};
  const labelRules = [
    [/c\d+s1\b/i, "🇺🇸 美国LA-1 (s1)"],
    [/c\d+s2\b/i, "🇺🇸 美国LA-2 (s2)"],
    [/c\d+s3\b/i, "⚡ 美国CN2-GIA-3 (高速 s3)"],
    [/c\d+s4\b/i, "⚡ 美国CN2-GIA-4 (高速 s4)"],
    [/c\d+s5\b/i, "⚡ 美国CN2-GIA-5 (高速 s5)"],
    [/c\d+s801\b/i, "🇯🇵 亚洲优化 (s801)"]
  ];
  config.proxies = (config.proxies || []).map((p) => {
    if (p && p.name && /^JMS-/i.test(p.name)) {
      for (const [re, label] of labelRules) {
        if (re.test(p.name)) {
          const newName = label + (p.server ? " · " + p.server : "");
          renameMap[p.name] = newName;
          return Object.assign({}, p, { name: newName });
        }
      }
    }
    return p;
  });
  if (Object.keys(renameMap).length > 0 && Array.isArray(config["proxy-groups"])) {
    config["proxy-groups"] = config["proxy-groups"].map((g) => {
      if (g && Array.isArray(g.proxies)) {
        return Object.assign({}, g, { proxies: g.proxies.map((x) => renameMap[x] || x) });
      }
      return g;
    });
  }

  const residential = {
    name: "$displayNode",
    type: "$proto",
    server: "$sEsc",
    port: $portNum,
    username: "$uEsc",
    password: "$pEsc",
    udp: true,
$tlsLine
    "dialer-proxy": AIRPORT_GROUP
  };

  config.proxies = (config.proxies || []).filter((p) => p.name !== residential.name);
  config.proxies.push(residential);

  // 新增可视化策略组，方便在 Clash「代理」页直观查看延迟或随时切换，同时完全保留原机场所有节点分组
  const aiGroupName = "🛡️ AI专用出口";
  config["proxy-groups"] = (config["proxy-groups"] || []).filter((g) => g.name !== aiGroupName);
  config["proxy-groups"].unshift({
    name: aiGroupName,
    type: "select",
    proxies: ["$displayNode", AIRPORT_GROUP, "DIRECT"]
  });

  config.sniffer = {
    enable: true,
    "force-dns-mapping": true,
    "parse-pure-ip": true,
    "override-destination": true,
    sniff: {
      HTTP: { ports: [80, "8080-8880"] },
      TLS: { ports: [443, 8443] },
      QUIC: { ports: [443, 8443] }
    },
    "skip-domain": ["Mijia Cloud", "+.local"]
  };

  config.dns = {
    enable: true,
    ipv6: false,
    "enhanced-mode": "fake-ip",
    "fake-ip-range": "198.18.0.1/16",
    "fake-ip-filter": [
      "*.lan", "*.local", "*.localhost",
      "+.msftconnecttest.com", "+.msftncsi.com", "dns.msftncsi.com",
      "time.*.com", "time.*.gov", "time.*.edu.cn", "time.*.apple.com", "ntp.*.com", "pool.ntp.org",
      "+.stun.*.*", "+.stun.*.*.*", "stun.*.*", "stun.*.*.*",
      "+.steamcontent.com", "+.steamserver.net", "+.steampowered.com", "+.steamstatic.com",
      "+.epicgames.com", "+.battlenet.com.cn", "+.battle.net", "+.blizzard.com",
      "+.xboxlive.com", "+.nintendo.net", "+.playstation.net",
      "localhost.ptlogin2.qq.com", "localhost.sec.qq.com", "+.qq.com", "+.weixin.qq.com",
      "+.music.163.com", "+.y.qq.com", "+.bilibili.com", "+.bilivideo.com",
      "+.windowsupdate.com", "+.delivery.mp.microsoft.com"
    ],
    "default-nameserver": ["223.5.5.5", "119.29.29.29"],
    "direct-nameserver": ["223.5.5.5", "119.29.29.29"],
    nameserver: ["https://dns.cloudflare.com/dns-query", "https://dns.google/dns-query"],
    "proxy-server-nameserver": ["223.5.5.5", "119.29.29.29"]
  };

  const customRules = [
    // 1. 本机与局域网直连
    "IP-CIDR,127.0.0.0/8,DIRECT,no-resolve",
    "IP-CIDR6,::1/128,DIRECT,no-resolve",
    "DOMAIN,localhost,DIRECT",
    "DOMAIN-SUFFIX,local,DIRECT",
    "IP-CIDR,10.0.0.0/8,DIRECT,no-resolve",
    "IP-CIDR,172.16.0.0/12,DIRECT,no-resolve",
    "IP-CIDR,192.168.0.0/16,DIRECT,no-resolve",

    // 2. AI 核心与出口体检（最高优先级，强制走独享静态家宽）
    "PROCESS-NAME,Claude.exe,🛡️ AI专用出口",
    "PROCESS-NAME,claude.exe,🛡️ AI专用出口",
    "PROCESS-NAME,chrome-native-host.exe,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,claude.ai,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,claude.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,anthropic.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,statsig.anthropic.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,sentry.io,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,openai.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,chatgpt.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,oaistatic.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,oaiusercontent.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,ipinfo.io,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,ipwho.is,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,ip-api.com,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,ip.sb,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,ping0.cc,🛡️ AI专用出口",
    "DOMAIN-SUFFIX,browserleaks.com,🛡️ AI专用出口"$(if($extraBlock){",`n$extraBlock"}else{""}),

    // 3. 游戏下载 CDN、系统更新与国内高频软件直连（满速不卡 0 bps、不耗机场流量、不触发国内风控）
    "DOMAIN-SUFFIX,steamcontent.com,DIRECT",
    "DOMAIN-SUFFIX,steampipe.akamaized.net,DIRECT",
    "DOMAIN-SUFFIX,steamstatic.com,DIRECT",
    "DOMAIN-SUFFIX,dl.steam.clngaa.com,DIRECT",
    "DOMAIN-SUFFIX,dl.steam.ksyna.com,DIRECT",
    "DOMAIN-SUFFIX,st.dl.bscstorage.net,DIRECT",
    "DOMAIN-SUFFIX,st.dl.eccdnx.com,DIRECT",
    "DOMAIN-SUFFIX,st.dl.pinyuncloud.com,DIRECT",
    "DOMAIN-SUFFIX,download.epicgames.com,DIRECT",
    "DOMAIN-SUFFIX,fastly-download.epicgames.com,DIRECT",
    "DOMAIN-SUFFIX,windowsupdate.com,DIRECT",
    "DOMAIN-SUFFIX,delivery.mp.microsoft.com,DIRECT",
    "DOMAIN-SUFFIX,swcdn.apple.com,DIRECT",
    "DOMAIN-SUFFIX,qq.com,DIRECT",
    "DOMAIN-SUFFIX,tencent.com,DIRECT",
    "DOMAIN-SUFFIX,wechat.com,DIRECT",
    "DOMAIN-SUFFIX,bilibili.com,DIRECT",
    "DOMAIN-SUFFIX,bilivideo.com,DIRECT",
    "DOMAIN-SUFFIX,hdslb.com,DIRECT",
    "DOMAIN-SUFFIX,taobao.com,DIRECT",
    "DOMAIN-SUFFIX,tmall.com,DIRECT",
    "DOMAIN-SUFFIX,alipay.com,DIRECT",
    "DOMAIN-SUFFIX,alicdn.com,DIRECT",
    "DOMAIN-SUFFIX,jd.com,DIRECT",
    "DOMAIN-SUFFIX,pinduoduo.com,DIRECT",
    "DOMAIN-SUFFIX,baidu.com,DIRECT",
    "DOMAIN-SUFFIX,baidupcs.com,DIRECT",
    "DOMAIN-SUFFIX,163.com,DIRECT",
    "DOMAIN-SUFFIX,126.com,DIRECT",
    "DOMAIN-SUFFIX,netease.com,DIRECT",
    "DOMAIN-SUFFIX,douyin.com,DIRECT",
    "DOMAIN-SUFFIX,bytedance.com,DIRECT",
    "DOMAIN-SUFFIX,xiaohongshu.com,DIRECT",
    "DOMAIN-SUFFIX,zhihu.com,DIRECT",
    "DOMAIN-SUFFIX,mihoyo.com,DIRECT",
    "DOMAIN-SUFFIX,cn,DIRECT",
    "GEOIP,CN,DIRECT,no-resolve"
  ];

  config.rules = [...customRules, ...(config.rules || [])];
  return config;
}
"@
}

function Send-Response {
  param($Response, [int]$StatusCode, [string]$ContentType, [string]$Body)
  $Response.StatusCode = $StatusCode
  $Response.ContentType = "$ContentType; charset=utf-8"
  $Response.Headers.Add('Cache-Control', 'no-store')
  $bytes = [System.Text.Encoding]::UTF8.GetBytes($Body)
  $Response.ContentLength64 = $bytes.Length
  $Response.OutputStream.Write($bytes, 0, $bytes.Length)
  $Response.OutputStream.Close()
}

# 若默认端口已有旧版 server.ps1 驻留，先自动关闭旧实例，避免新界面配旧后端报 Not Found
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
  Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match '-File\s+["'']?[^"'']*server\.ps1["'']?' -and (($Port -eq 18765 -and $_.CommandLine -notmatch '-Port\s+(?!18765)\d+') -or ($_.CommandLine -match "-Port\s+$Port\b")) } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Start-Sleep -Milliseconds 150

$SessionToken = [guid]::NewGuid().ToString('N')

function Test-ValidWriteRequest {
  param($Request)
  $origin = [string]$Request.Headers['Origin']
  $referer = [string]$Request.Headers['Referer']
  $allowedPrefix1 = "http://127.0.0.1:$Port"
  $allowedPrefix2 = "http://localhost:$Port"
  if ($origin) {
    if ($origin -ne $allowedPrefix1 -and $origin -ne $allowedPrefix2) { return $false }
  }
  if ($referer) {
    if (-not ($referer.StartsWith("$allowedPrefix1/") -or $referer -eq $allowedPrefix1 -or $referer.StartsWith("$allowedPrefix2/") -or $referer -eq $allowedPrefix2)) {
      return $false
    }
  }
  $tok = [string]$Request.Headers['X-Shield-Token']
  return ($tok -eq $SessionToken)
}

$prefix = "http://127.0.0.1:$Port/"
$listener = New-Object System.Net.HttpListener
$listener.Prefixes.Add($prefix)
$listener.Start()

Write-Host "AI-Env-Shield 控制台已启动: $prefix" -ForegroundColor Cyan
Write-Host "按 Ctrl+C 关闭控制台。" -ForegroundColor DarkGray

if (-not $NoBrowser) {
  Open-UiWindow -Url $prefix -UseAppMode ([bool]$AppWindow)
}

$script:ShouldStop = $false
try {
  while ($listener.IsListening -and -not $script:ShouldStop) {
    $ctx = $listener.GetContext()
    $req = $ctx.Request
    $res = $ctx.Response
    $path = $req.Url.AbsolutePath

    try {
      if ($req.HttpMethod -eq 'POST' -and -not (Test-ValidWriteRequest -Request $req)) {
        Send-Response -Response $res -StatusCode 403 -ContentType 'application/json' -Body '{"ok":false,"error":"Forbidden: invalid CSRF token or origin"}'
        continue
      }

      if ($path -eq '/' -or $path -eq '/index.html') {
        $html = Get-Content $UiFile -Raw -Encoding UTF8
        $tokenTag = "<script>window.__SHIELD_TOKEN__='$SessionToken';</script></head>"
        if ($html.Contains('</head>')) { $html = $html.Replace('</head>', $tokenTag) }
        Send-Response -Response $res -StatusCode 200 -ContentType 'text/html' -Body $html
      }
      elseif ($path -eq '/i18n.js') {
        $i18nPath = Join-Path $PSScriptRoot 'ui\i18n.js'
        $js = if (Test-Path $i18nPath) { Get-Content $i18nPath -Raw -Encoding UTF8 } else { 'window.AI_SHIELD_I18N={};' }
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/javascript' -Body $js
      }
      elseif ($path -eq '/guide.js') {
        $gPath = Join-Path $PSScriptRoot 'ui\guide.js'
        $js = if (Test-Path $gPath) { Get-Content $gPath -Raw -Encoding UTF8 } else { '' }
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/javascript' -Body $js
      }
      elseif ($path -eq '/api/health') {
        $culture = (Get-UICulture).Name
        $tzObj = Get-TimeZone
        $out = [pscustomobject]@{ ok=$true; app='ai-env-shield'; version='4.0.0'; osLang=$culture; osTz=$tzObj.Id; osTzName=$tzObj.DisplayName } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/shutdown' -and $req.HttpMethod -eq 'POST') {
        Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue |
          Where-Object { $_.CommandLine -match 'floating_guide\.ps1' } |
          ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"message":"AI-Env-Shield stopped cleanly."}'
        $script:ShouldStop = $true
        break
      }
      elseif ($path -eq '/api/apply-timezone-once' -and $req.HttpMethod -eq 'POST') {
        $body = Read-JsonBody $req
        $targetIp = if ($body -and $body.ip) { "$($body.ip)".Trim() } else { '' }
        $cc = ''
        try {
          $probeUrl = if ($targetIp -match '^\d{1,3}(\.\d{1,3}){3}$') { "https://ipwho.is/$targetIp" } else { 'https://ipwho.is/' }
          $r = Invoke-RestMethod -Uri $probeUrl -TimeoutSec 6 -ErrorAction Stop
          if ($r -and $r.country_code) { $cc = "$($r.country_code)".ToUpper() }
        } catch {}
        $ccMap = @{
          'KR' = 'Korea Standard Time'; 'JP' = 'Tokyo Standard Time'; 'US' = 'Pacific Standard Time'
          'GB' = 'GMT Standard Time'; 'UK' = 'GMT Standard Time'; 'SG' = 'Singapore Standard Time'
          'DE' = 'W. Europe Standard Time'; 'FR' = 'Romance Standard Time'; 'NL' = 'W. Europe Standard Time'
          'CA' = 'Eastern Standard Time'; 'AU' = 'AUS Eastern Standard Time'; 'TW' = 'Taipei Standard Time'
          'BR' = 'E. South America Standard Time'
        }
        $tzId = if ($cc -and $ccMap.ContainsKey($cc)) { $ccMap[$cc] } else { 'Pacific Standard Time' }
        try {
          Set-TimeZone -Id $tzId -ErrorAction Stop
          Send-Json $res @{
            ok = $true; locked = $false; country = $cc; tzId = $tzId
            message = "已免费帮你把电脑时区改为 $tzId（对应 IP 国家: $(if($cc){$cc}else{'US'})）。注意：免费版未锁定 Windows 自动时区服务，重启或切换网络后可能会自动跳回原时区；升级 Pro 可永久锁死防跳回。"
          }
        } catch {
          Send-Json $res @{ ok = $false; error = "修改时区需要管理员权限，请右键以管理员身份运行本工具：$($_.Exception.Message)" } 500
        }
      }
      elseif ($path -eq '/api/import-sub' -and $req.HttpMethod -eq 'POST') {
        $body = Read-JsonBody $req
        $subUrl = if ($body -and $body.url) { "$($body.url)".Trim() } else { '' }
        if ($subUrl -notmatch '^https?://\S+') {
          Send-Json $res @{ ok = $false; error = '请粘贴正确的订阅链接（以 http:// 或 https:// 开头，复制机场第 3 个链接）' } 400
        } else {
          $exe = Find-ClashVergeExe
          if (-not $exe) {
            Send-Json $res @{ ok = $false; error = '还没检测到小猫咪（Clash Verge Rev），请先点上方绿色按钮「一键安装小猫咪」。' } 400
          } else {
            try {
              $encoded = [System.Uri]::EscapeDataString($subUrl)
              $uri = "clash://install-config?url=$encoded&name=AI-Env-Shield-Sub"
              Start-Process -FilePath $uri
              Send-Json $res @{ ok = $true; message = '已直接唤醒小猫咪导入订阅！请在小猫咪里确认卡片已点亮，并打开「设置 → 系统代理」，即可顺畅购买第 2 步固定 IP。' }
            } catch {
              Send-Json $res @{ ok = $false; error = "唤醒小猫咪失败：$($_.Exception.Message)" } 500
            }
          }
        }
      }
      elseif ($path -eq '/api/clash-preflight' -and $req.HttpMethod -eq 'GET') {
        $exe = Find-ClashVergeExe
        $running = @(Get-Process -Name 'clash-verge','verge-mihomo','Clash Verge' -ErrorAction SilentlyContinue).Count -gt 0
        $cvProfiles = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\profiles'
        $dirExists = Test-Path $cvProfiles
        $scriptDest = Join-Path $cvProfiles 'Script.js'
        $hasExistingScript = Test-Path $scriptDest
        $subFiles = @()
        $groups = New-Object System.Collections.Generic.List[string]
        if ($dirExists) {
          $subFiles = @(Get-ChildItem -Path $cvProfiles -Filter '*.yaml' -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -notin @('Merge.yaml','merge.yaml','config.yaml') -and $_.Length -gt 200 } |
            Sort-Object LastWriteTime -Descending)
          if ($subFiles.Count -gt 0) {
            try {
              $lines = Get-Content -Path $subFiles[0].FullName -Encoding UTF8 -ErrorAction SilentlyContinue
              $inGroups = $false
              foreach ($ln in $lines) {
                if ($ln -match '^proxy-groups\s*:') { $inGroups = $true; continue }
                if ($inGroups -and $ln -match '^[a-zA-Z0-9_-]+\s*:') { break }
                if ($inGroups -and $ln -match '^\s*-\s*name\s*:\s*["'']?([^"'',}]+?)["'']?\s*(?:,|$)') {
                  $gName = $Matches[1].Trim()
                  if ($gName -and $gName -ne '🛡️ AI专用出口' -and -not $groups.Contains($gName)) {
                    $groups.Add($gName)
                  }
                }
              }
            } catch {}
          }
        }
        $tunUp = @(Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object { ($_.Name -match 'Meta|Mihomo|Clash|tun|utun' -or $_.InterfaceDescription -match 'Wintun|Meta|Mihomo') -and $_.Status -eq 'Up' }).Count -gt 0
        $issues = New-Object System.Collections.Generic.List[string]
        if (-not $exe) { $issues.Add('no_clash') }
        if ($exe -and -not $running) { $issues.Add('not_running') }
        if (-not $dirExists) { $issues.Add('no_profile_dir') }
        elseif ($subFiles.Count -eq 0) { $issues.Add('no_subscription') }
        $otherClients = New-Object System.Collections.Generic.List[string]
        foreach ($oc in @(
          @{ proc='v2rayN'; label='v2rayN' },
          @{ proc='Clash for Windows'; label='Clash for Windows' },
          @{ proc='clash-nyanpasu'; label='Clash Nyanpasu' },
          @{ proc='nekoray'; label='NekoRay' },
          @{ proc='FlClash'; label='FlClash' }
        )) {
          if (@(Get-Process -Name $oc.proc -ErrorAction SilentlyContinue).Count -gt 0) { $otherClients.Add($oc.label) }
        }
        $out = [pscustomobject]@{
          ok                = $true
          installed         = ($exe -ne '')
          exePath           = $exe
          running           = $running
          tunUp             = $tunUp
          profilesDirExists = $dirExists
          subscriptionCount = $subFiles.Count
          hasExistingScript = $hasExistingScript
          airportGroups     = @($groups)
          defaultGroup      = if ($groups.Count -gt 0) { $groups[0] } else { 'JMS' }
          otherClients      = @($otherClients)
          issues            = @($issues)
        } | ConvertTo-Json -Depth 4
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/check-update' -and $req.HttpMethod -eq 'GET') {
        $curVer = '4.0.0'
        $latestVer = $curVer
        $hasUpdate = $false
        $relUrl = 'https://github.com/hx2233dog-crypto/ai-env-shield/releases/latest'
        try {
          $hdrs = @{ 'User-Agent' = 'AI-Env-Shield-Updater'; 'Accept' = 'application/vnd.github+json' }
          $rel = Invoke-RestMethod -Uri 'https://api.github.com/repos/hx2233dog-crypto/ai-env-shield/releases/latest' -Headers $hdrs -TimeoutSec 4 -ErrorAction Stop
          if ($rel -and $rel.tag_name) {
            $tag = ([string]$rel.tag_name).Trim().TrimStart('v','V')
            if ($tag -match '^\d+\.\d+\.\d+$') {
              $latestVer = $tag
              if ([version]$latestVer -gt [version]$curVer) { $hasUpdate = $true }
            }
            if ($rel.html_url) { $relUrl = [string]$rel.html_url }
          }
        } catch {}
        $out = [pscustomobject]@{ ok=$true; current=$curVer; latest=$latestVer; hasUpdate=$hasUpdate; releaseUrl=$relUrl } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/floating-guide' -and $req.HttpMethod -eq 'GET') {
        $running = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'floating_guide\.ps1' }).Count -gt 0
        $out = [pscustomobject]@{ ok=$true; floating=$running } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/floating-guide' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $body = ($reader.ReadToEnd()) | ConvertFrom-Json
        $procs = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'floating_guide\.ps1' })
        if ($body.open) {
          if ($procs.Count -eq 0) {
            Start-Process powershell -ArgumentList '-NoProfile','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File',$FloatGuideScript
          }
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"floating":true,"message":"已弹出独立置顶悬浮教程窗口（屏幕右侧）。"}'
        } else {
          foreach ($p in $procs) { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"floating":false,"message":"已关闭悬浮窗并合并回主界面。"}'
        }
      }
      elseif ($path -eq '/api/timezone' -and $req.HttpMethod -eq 'POST') {
        $lic = Get-LicenseStatus
        if (-not $lic.activated) {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"needPro":true,"message":"「一键自动锁死系统时区」为 Pro 永久版功能，请先激活 Pro 码。"}'
        } elseif (-not (Test-IsAdmin)) {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"message":"修改系统时区需要管理员权限，请使用 AI-Env-Shield-Admin.bat 启动。"}'
        } else {
          $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = ($reader.ReadToEnd()) | ConvertFrom-Json
          $tzId = [string]$body.tzId
          $allowed = @(
            'Korea Standard Time','Tokyo Standard Time','Singapore Standard Time','Taipei Standard Time',
            'Pacific Standard Time','Central Standard Time','Eastern Standard Time',
            'GMT Standard Time','W. Europe Standard Time','AUS Eastern Standard Time',
            'China Standard Time'
          )
          if ($tzId -notin $allowed) {
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"message":"不支持的时区标识。"}'
          } else {
            Set-TimeZone -Id $tzId
            Set-ItemProperty -Path 'HKLM:\SYSTEM\CurrentControlSet\Services\tzautoupdate' -Name 'Start' -Value 4 -ErrorAction SilentlyContinue
            $ok = [pscustomobject]@{ ok=$true; tzId=$tzId; message="已关闭 Windows 自动时区并锁定为 $tzId！" } | ConvertTo-Json -Depth 2
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $ok
          }
        }
      }
      elseif ($path -eq '/api/profiles' -and $req.HttpMethod -eq 'GET') {
        $list = @()
        if (Test-Path $ProfilesFile) {
          try { $list = @(Get-Content $ProfilesFile -Raw -Encoding UTF8 | ConvertFrom-Json) } catch { $list = @() }
        }
        $out = [pscustomobject]@{ ok=$true; profiles=$list } | ConvertTo-Json -Depth 5
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/profiles' -and $req.HttpMethod -eq 'POST') {
        $lic = Get-LicenseStatus
        if (-not $lic.activated) {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"needPro":true,"message":"「多情景一键切换」为 Pro 永久版功能，请先激活 Pro 码。"}'
        } else {
          $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = ($reader.ReadToEnd()) | ConvertFrom-Json
          $list = New-Object System.Collections.Generic.List[object]
          if (Test-Path $ProfilesFile) {
            try { @(Get-Content $ProfilesFile -Raw -Encoding UTF8 | ConvertFrom-Json) | ForEach-Object { $list.Add($_) } } catch {}
          }
          if ($body.op -eq 'delete') {
            $filtered = @($list | Where-Object { $_.id -ne $body.id })
            [System.IO.File]::WriteAllText($ProfilesFile, ($filtered | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"message":"已删除该情景配置。"}'
          } else {
            $item = [pscustomobject]@{
              id           = if ($body.id) { [string]$body.id } else { [guid]::NewGuid().ToString('N').Substring(0,8) }
              label        = [string]$body.label
              airportGroup = if ($body.airportGroup) { [string]$body.airportGroup } else { 'JMS' }
              server       = [string]$body.server
              port         = [int]$body.port
              username     = [string]$body.username
              password     = [string]$body.password
              protocol     = if ($body.protocol -eq 'http') { 'http' } else { 'socks5' }
              tzId         = if ($body.tzId) { [string]$body.tzId } else { 'Korea Standard Time' }
            }
            $filtered = @($list | Where-Object { $_.id -ne $item.id })
            $newArr = @($filtered + $item)
            [System.IO.File]::WriteAllText($ProfilesFile, ($newArr | ConvertTo-Json -Depth 5), [System.Text.UTF8Encoding]::new($false))
            $ok = [pscustomobject]@{ ok=$true; profile=$item; message="已保存情景「$($item.label)」！" } | ConvertTo-Json -Depth 4
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $ok
          }
        }
      }
      elseif ($path -eq '/api/autostart' -and $req.HttpMethod -eq 'GET') {
        $taskExists = $false
        try {
          $t = Get-ScheduledTask -TaskName 'AIEnvShield_AutoBoot' -ErrorAction Stop
          if ($t -and $t.State -ne 'Disabled') { $taskExists = $true }
        } catch {}
        $vergeYaml = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\verge.yaml'
        $clashAuto = $false
        if (Test-Path $vergeYaml) {
          $rawY = Get-Content $vergeYaml -Raw -Encoding UTF8
          if ($rawY -match '(?m)^enable_auto_launch:\s*true\b') { $clashAuto = $true }
        }
        $out = [pscustomobject]@{ ok=$true; enabled=$taskExists; clashAutoLaunch=$clashAuto } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/autostart' -and $req.HttpMethod -eq 'POST') {
        $lic = Get-LicenseStatus
        if (-not $lic.activated) {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"needPro":true,"message":"「开机全自动拉起小猫咪与守护（防重启断网）」为 Pro 永久版功能，请先激活 Pro 码。"}'
        } else {
          $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = ($reader.ReadToEnd()) | ConvertFrom-Json
          $bootScript = Join-Path $PSScriptRoot 'scripts\boot_startup.ps1'
          $vergeYaml = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\verge.yaml'
          if ($body.action -eq 'disable') {
            try { Unregister-ScheduledTask -TaskName 'AIEnvShield_AutoBoot' -Confirm:$false -ErrorAction SilentlyContinue } catch {}
            if (Test-Path $vergeYaml) {
              try {
                $rawY = Get-Content $vergeYaml -Raw -Encoding UTF8
                $rawY = [regex]::Replace($rawY, '(?m)^enable_auto_launch:\s*\w+', 'enable_auto_launch: false')
                Set-Content -Path $vergeYaml -Value $rawY -Encoding UTF8
              } catch {}
            }
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"enabled":false,"clashAutoLaunch":false,"message":"已关闭开机全自动拉起守护。"}'
          } else {
            try {
              # 1. 注册最高权限登录计划任务（零黑窗隐藏拉起小猫咪 + TUN 检查 + 防断网兜底 + 托盘红绿灯看家）
              $act = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$bootScript`""
              $trg = New-ScheduledTaskTrigger -AtLogOn
              $pri = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
              $set = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
              Register-ScheduledTask -TaskName 'AIEnvShield_AutoBoot' -Action $act -Trigger $trg -Principal $pri -Settings $set -Force | Out-Null

              # 2. 同步把 Clash Verge Rev 的 verge.yaml 开启开机自启 + TUN + 静默进托盘（改前先备份）
              $clashAuto = $false
              if (Test-Path $vergeYaml) {
                Copy-Item $vergeYaml "$vergeYaml.bak" -Force -ErrorAction SilentlyContinue
                $rawY = Get-Content $vergeYaml -Raw -Encoding UTF8
                if ($rawY -match '(?m)^enable_auto_launch:') {
                  $rawY = [regex]::Replace($rawY, '(?m)^enable_auto_launch:\s*\w+', 'enable_auto_launch: true')
                } else { $rawY += "`nenable_auto_launch: true`n" }
                if ($rawY -match '(?m)^enable_tun_mode:') {
                  $rawY = [regex]::Replace($rawY, '(?m)^enable_tun_mode:\s*\w+', 'enable_tun_mode: true')
                }
                if ($rawY -match '(?m)^enable_silent_start:') {
                  $rawY = [regex]::Replace($rawY, '(?m)^enable_silent_start:\s*\w+', 'enable_silent_start: true')
                }
                Set-Content -Path $vergeYaml -Value $rawY -Encoding UTF8
                $clashAuto = $true
              }
              $okObj = [pscustomobject]@{
                ok=$true; enabled=$true; clashAutoLaunch=$clashAuto
                message='✅ 已开启 Pro 开机全自动拉起！重启电脑后将自动静默拉起小猫咪（TUN）＋ 托盘红绿灯看家，并带防断网死锁兜底！'
              } | ConvertTo-Json -Depth 2
              Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $okObj
            } catch {
              $errObj = [pscustomobject]@{ ok=$false; message="注册开机自启失败（请确认以管理员权限运行）：$($_.Exception.Message)" } | ConvertTo-Json -Depth 2
              Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $errObj
            }
          }
        }
      }
      elseif ($path -eq '/api/guard' -and $req.HttpMethod -eq 'GET') {
        $running = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'tray_guard\.ps1' }).Count -gt 0
        $out = [pscustomobject]@{ ok=$true; running=$running } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/guard' -and $req.HttpMethod -eq 'POST') {
        $lic = Get-LicenseStatus
        if (-not $lic.activated) {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":false,"needPro":true,"message":"「右下角红绿灯后台守护」为 Pro 永久版功能，请先激活 Pro 码。"}'
        } else {
          $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
          $body = ($reader.ReadToEnd()) | ConvertFrom-Json
          $procs = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -match 'tray_guard\.ps1' })
          if ($body.action -eq 'stop') {
            foreach ($p in $procs) { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue }
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"running":false,"message":"已停止右下角后台托盘守护。"}'
          } else {
            if ($procs.Count -eq 0) {
              Start-Process powershell -ArgumentList '-NoProfile','-WindowStyle','Hidden','-ExecutionPolicy','Bypass','-File',$GuardScript
            }
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"ok":true,"running":true,"message":"已启动右下角红绿灯后台守护（自动监测 TUN 断线、加速器冲突与 Claude 新版更新）！"}'
          }
        }
      }
      elseif ($path -eq '/api/clash-status' -and $req.HttpMethod -eq 'GET') {
        $exe = Find-ClashVergeExe
        $obj = [pscustomobject]@{ ok=$true; installed=($exe -ne ''); exePath=$exe } | ConvertTo-Json -Depth 2
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $obj
      }
      elseif ($path -eq '/api/clash-action' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $body = ($reader.ReadToEnd()) | ConvertFrom-Json
        $exe = Find-ClashVergeExe
        if ($body.action -eq 'launch' -and $exe) {
          Start-Process -FilePath $exe
          $obj = [pscustomobject]@{ ok=$true; message='已启动 Clash Verge Rev！' } | ConvertTo-Json -Depth 2
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $obj
        } elseif ($body.action -eq 'install') {
          if ($exe) {
            Start-Process -FilePath $exe
            $obj = [pscustomobject]@{ ok=$true; message='检测到本机已安装小猫咪，已直接为你启动！' } | ConvertTo-Json -Depth 2
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $obj
          } else {
            Start-Process powershell -ArgumentList '-NoExit','-NoProfile','-Command','Write-Host "正在通过 Windows 官方 winget 安装原版 Clash Verge Rev，请稍候..." -ForegroundColor Cyan; winget install --id ClashVergeRev.ClashVergeRev --source winget --accept-package-agreements --accept-source-agreements; Write-Host "安装流程结束，可关闭此窗口并回到 AI-Env-Shield。" -ForegroundColor Green'
            $obj = [pscustomobject]@{ ok=$true; message='已拉起本机官方 winget 自动安装窗口（无需打开任何网页），装完后点此刷新即可直接启动。' } | ConvertTo-Json -Depth 2
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $obj
          }
        } else {
          $obj = [pscustomobject]@{ ok=$false; message='未找到小猫咪安装程序，请先点击一键安装。' } | ConvertTo-Json -Depth 2
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $obj
        }
      }
      elseif ($path -eq '/api/apply-clash' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $body = ($reader.ReadToEnd()) | ConvertFrom-Json
        $scriptText = if ($body.script) { [string]$body.script } else { New-ClashExtendScript -Body $body }
        $cvProfiles = Join-Path $env:APPDATA 'io.github.clash-verge-rev.clash-verge-rev\profiles'
        $scriptDest = Join-Path $cvProfiles 'Script.js'
        if (-not (Test-Path $cvProfiles)) {
          $fail = [pscustomobject]@{ ok=$false; message='未检测到 Clash Verge Rev 配置目录，请先打开一次 Clash Verge Rev 并导入订阅，或手动复制脚本粘贴。' } | ConvertTo-Json -Depth 3
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $fail
        } else {
          if (Test-Path $scriptDest) { Copy-Item $scriptDest "$scriptDest.bak" -Force }
          [System.IO.File]::WriteAllText($scriptDest, $scriptText, [System.Text.UTF8Encoding]::new($false))
          $ok = [pscustomobject]@{ ok=$true; path=$scriptDest; message='✨ 已免费为你自动备份并写入 Clash 全局扩展脚本！回 Clash 点一下「重新加载订阅」即刻生效～ 如果帮到你了，去左侧「Pro 懒人工具箱」请作者喝杯冰美式嘛 (｡•́︿•̀｡) ♡' } | ConvertTo-Json -Depth 3
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $ok
        }
      }
      elseif ($path -eq '/api/license' -and $req.HttpMethod -eq 'GET') {
        $lic = Get-LicenseStatus
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body ($lic | ConvertTo-Json -Depth 3)
      }
      elseif ($path -eq '/api/license' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $body = ($reader.ReadToEnd()) | ConvertFrom-Json
        $key = ([string]$body.key).Trim()
        $hwid = Get-MachineFingerprint
        $gr = Test-GumroadLicenseKey -Key $key
        if ($gr.formatMatch) {
          if (-not $gr.ok) {
            $fail = [pscustomobject]@{ ok=$false; message=$gr.message } | ConvertTo-Json -Depth 3
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $fail
          } else {
            $proof = Get-GumroadLocalProof -Key $key -Hwid $hwid
            $record = [pscustomobject]@{ key=$key; hwid=$hwid; mode='gumroad-pro'; proof=$proof; activatedAt=(Get-Date).ToString('s') }
            Set-Content -Path $LicenseFile -Value ($record | ConvertTo-Json -Depth 3) -Encoding UTF8
            $ok = [pscustomobject]@{ ok=$true; mode='gumroad-pro'; message='✅ Gumroad Pro License Activated Permanently!' } | ConvertTo-Json -Depth 3
            Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $ok
          }
        } elseif (-not (Test-OfflineLicenseKey -Key $key)) {
          $fail = [pscustomobject]@{ ok=$false; message='激活码校验失败，请检查是否完整复制（支持面包多 RSA 码或 Gumroad 4段激活码）。' } | ConvertTo-Json -Depth 3
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $fail
        } else {
          $mode = 'offline-pro'
          if ($OnlineVerifyUrl) {
            try {
              $v = Invoke-RestMethod -Uri $OnlineVerifyUrl -Method Post -ContentType 'application/json' -Body (@{ key=$key; hwid=$hwid } | ConvertTo-Json) -TimeoutSec 8
              if (-not $v.ok) {
                $msg = if ($v.message) { [string]$v.message } else { '该激活码已达到设备绑定上限。' }
                $fail = [pscustomobject]@{ ok=$false; message=$msg } | ConvertTo-Json -Depth 3
                Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $fail
                continue
              }
              $mode = 'online-bound-pro'
            } catch {
              $fail = [pscustomobject]@{ ok=$false; message='在线绑机校验暂时无法连接，请稍后重试。' } | ConvertTo-Json -Depth 3
              Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $fail
              continue
            }
          }
          $record = [pscustomobject]@{ key=$key; hwid=$hwid; mode=$mode; activatedAt=(Get-Date).ToString('o') }
          [System.IO.File]::WriteAllText($LicenseFile, ($record | ConvertTo-Json -Depth 3), [System.Text.UTF8Encoding]::new($false))
          $okObj = [pscustomobject]@{ ok=$true; activated=$true; hwid=$hwid; mode=$mode; message='Pro 永久版激活成功！感谢支持开源作者。' } | ConvertTo-Json -Depth 3
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $okObj
        }
      }
      elseif ($path -eq '/api/config') {
        if (Test-Path $AffFile) {
          $cfg = Get-Content $AffFile -Raw -Encoding UTF8
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $cfg
        } else {
          Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body '{"providers":[],"pro":null}'
        }
      }
      elseif ($path -eq '/api/audit') {
        $audit = Invoke-FullAudit
        $reqLang = [string]$req.QueryString['lang']
        if ($reqLang -and $reqLang -ne 'zh') {
          $enMap = @{
            'ip' = @{
              title = 'Exit IP & Region Purity'
              pass  = 'Clean residential/ISP exit IP detected. Safe for AI logins.'
              warn  = 'Datacenter/hosting IP detected. Recommended to use a Static Residential ISP.'
              fail  = 'Restricted region or exit lookup failed. Check Clash TUN and Static ISP.'
            }
            'timezone' = @{
              title = 'PC Timezone vs Exit IP'
              pass  = 'PC timezone matches your exit IP country and auto-timezone is locked.'
              warn  = 'Timezone partially aligned. Lock your PC timezone to match your IP country.'
              fail  = 'PC timezone does NOT match exit IP country. Use 1-Click Timezone Lock in Pro.'
            }
            'tun' = @{
              title = 'Clash TUN Virtual Network'
              pass  = 'TUN virtual network is UP with no conflicting game booster adapters.'
              warn  = 'TUN is up, but a 3rd-party game booster virtual NIC was detected (use Process Mode).'
              fail  = 'Clash TUN mode is OFF. Enable TUN in Clash Verge Rev Settings.'
            }
            'doh' = @{
              title = 'Browser Secure DNS & WebRTC Lock'
              pass  = 'Chrome & Edge DoH is OFF and WebRTC leak protection is active.'
              warn  = 'Browser anti-leak policy not fully active. Click Turn On Protection and restart browser.'
              fail  = 'Browser DNS/WebRTC leak protection is missing.'
            }
            'killswitch' = @{
              title = 'AI App Leak Kill Switch'
              pass  = 'All detected AI apps are locked from direct physical NIC leaks.'
              warn  = 'Some or all AI apps are unlocked. Click Turn On Protection to lock them.'
              fail  = 'Kill Switch is OFF.'
            }
          }
          foreach ($chk in $audit.checks) {
            if ($enMap.ContainsKey($chk.id)) {
              $m = $enMap[$chk.id]
              $chk.title = $m.title
              if ($m.ContainsKey($chk.status)) { $chk.advice = $m[$chk.status] }
            }
          }
        }
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body ($audit | ConvertTo-Json -Depth 6)
      }
      elseif ($path -eq '/api/generate' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $raw = $reader.ReadToEnd()
        $body = $raw | ConvertFrom-Json
        $script = New-ClashExtendScript -Body $body
        $out = [pscustomobject]@{ ok=$true; script=$script } | ConvertTo-Json -Depth 3
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body $out
      }
      elseif ($path -eq '/api/killswitch' -and $req.HttpMethod -eq 'POST') {
        $reader = New-Object System.IO.StreamReader($req.InputStream, [System.Text.Encoding]::UTF8)
        $raw = $reader.ReadToEnd()
        $body = $raw | ConvertFrom-Json
        $act = if ($body.action) { [string]$body.action } else { 'preview' }
        $tgts = if ($body.targets) { ($body.targets -join ',') } else { 'claude,antigravity,cursor,chrome' }
        $ksOut = & $KsScript -Action $act -Targets $tgts
        Send-Response -Response $res -StatusCode 200 -ContentType 'application/json' -Body ($ksOut -join "`n")
      }
      else {
        Send-Response -Response $res -StatusCode 404 -ContentType 'application/json' -Body '{"ok":false,"error":"Not Found"}'
      }
    } catch {
      $errObj = [pscustomobject]@{ ok=$false; error=$_.Exception.Message } | ConvertTo-Json -Depth 3
      Send-Response -Response $res -StatusCode 500 -ContentType 'application/json' -Body $errObj
    }
  }
} finally {
  $listener.Stop()
  $listener.Close()
}
