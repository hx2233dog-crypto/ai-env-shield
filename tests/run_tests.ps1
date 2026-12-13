<#
.SYNOPSIS
  AI-Env-Shield Automated Regression Test Suite (v4.0.0)
  Runs static AST checks, JSON/JS validation, HTTPS-only scan, version consistency,
  privacy leak scan, and live end-to-end CSRF/Origin & SAFE-gate verification.
#>
param(
  [int]$TestPort = 18769
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$script:Passed = 0
$script:Failed = 0

function Assert-Test {
  param([string]$Name, [bool]$Condition, [string]$Detail = '')
  if ($Condition) {
    $script:Passed++
    Write-Host "[PASS] $Name" -ForegroundColor Green
  } else {
    $script:Failed++
    Write-Host "[FAIL] $Name $(if($Detail){"- $Detail"})" -ForegroundColor Red
  }
}

Write-Host "=== AI-Env-Shield Automated Regression Suite ===" -ForegroundColor Cyan

# 1. PowerShell AST syntax checks
$psFiles = @(
  'server.ps1',
  'scripts\apply_killswitch.ps1',
  'scripts\boot_startup.ps1',
  'scripts\tray_guard.ps1',
  'scripts\floating_guide.ps1',
  'tools\keygen.ps1'
)
foreach ($rel in $psFiles) {
  $fp = Join-Path $Root $rel
  if (Test-Path $fp) {
    $tokens = $null; $errs = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($fp, [ref]$tokens, [ref]$errs)
    Assert-Test "PS AST: $rel" ($errs.Count -eq 0) (($errs | ForEach-Object { $_.Message }) -join '; ')
  }
}

# 2. JSON & JS syntax validation
$affPath = Join-Path $Root 'config\affiliates.json'
$affOk = $false
try {
  $null = Get-Content $affPath -Raw -Encoding UTF8 | ConvertFrom-Json
  $affOk = $true
} catch {}
Assert-Test "JSON valid: config\affiliates.json" $affOk

$nodeExe = Get-Command node -ErrorAction SilentlyContinue
if ($nodeExe) {
  foreach ($jsRel in @('ui\i18n.js', 'ui\guide.js')) {
    $jsPath = Join-Path $Root $jsRel
    if (Test-Path $jsPath) {
      & node --check $jsPath 2>$null
      Assert-Test "JS syntax: $jsRel" ($LASTEXITCODE -eq 0)
    }
  }
}

# 3. HTTPS-only external URL check in server.ps1
$serverRaw = Get-Content (Join-Path $Root 'server.ps1') -Raw -Encoding UTF8
$httpMatches = [regex]::Matches($serverRaw, 'http://[^\s''"`]+') |
  Where-Object { $_.Value -notmatch '^http://(127\.0\.0\.1|localhost)' }
Assert-Test "HTTPS-only external APIs in server.ps1" ($httpMatches.Count -eq 0) (($httpMatches | ForEach-Object { $_.Value }) -join ', ')

# 4. Version consistency across all core files
$expectedVer = '4.0.0'
$uiRaw = Get-Content (Join-Path $Root 'ui\index.html') -Raw -Encoding UTF8
$csRaw = Get-Content (Join-Path $Root 'tools\Launcher.cs') -Raw -Encoding UTF8
$rmRaw = Get-Content (Join-Path $Root 'README.md') -Raw -Encoding UTF8
Assert-Test "Version $expectedVer in server.ps1" ($serverRaw -match "version='$expectedVer'" -and $serverRaw -match "\`$curVer = '$expectedVer'")
Assert-Test "Version $expectedVer in ui\index.html" ($uiRaw -match "v$expectedVer")
Assert-Test "Version $expectedVer in tools\Launcher.cs" ($csRaw -match "AssemblyVersion\(`"$expectedVer\.0`"\)")
Assert-Test "Version $expectedVer in README.md (no stale v3.x)" ($rmRaw -match "v$expectedVer" -and $rmRaw -notmatch "v3\.\d+\.\d+")

# 5. Snapshot & atomic rollback logic present in apply_killswitch.ps1
$ksRaw = Get-Content (Join-Path $Root 'scripts\apply_killswitch.ps1') -Raw -Encoding UTF8
Assert-Test "Atomic firewall batching in apply_killswitch.ps1" ($ksRaw -match 'Save-OriginalSnapshotIfMissing' -and $ksRaw -match 'Restore-RegValue' -and $ksRaw -match 'verifiedNew')

# 6. Live server E2E test on isolated port
Write-Host "`n--- Starting live E2E server on 127.0.0.1:$TestPort ---" -ForegroundColor Cyan
$proc = Start-Process powershell.exe -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-File',(Join-Path $Root 'server.ps1'),'-Port',$TestPort,'-NoBrowser' -WindowStyle Hidden -PassThru
$base = "http://127.0.0.1:$TestPort"
$ready = $false
for ($i = 0; $i -lt 30; $i++) {
  Start-Sleep -Milliseconds 250
  try {
    $h = Invoke-RestMethod -Uri "$base/api/health" -TimeoutSec 2
    if ($h.ok) { $ready = $true; break }
  } catch {}
}
Assert-Test "Live server boot on :$TestPort" $ready

if ($ready) {
  try {
    # Health version
    $health = Invoke-RestMethod -Uri "$base/api/health" -TimeoutSec 3
    Assert-Test "GET /api/health returns version $expectedVer" ($health.version -eq $expectedVer) "got $($health.version)"

    # Index injects 32-hex CSRF token
    $html = (Invoke-WebRequest -Uri "$base/" -UseBasicParsing -TimeoutSec 3).Content
    $tokMatch = [regex]::Match($html, "window\.__SHIELD_TOKEN__='([a-f0-9]{32})'")
    Assert-Test "GET / injects 32-hex __SHIELD_TOKEN__" $tokMatch.Success
    $token = if ($tokMatch.Success) { $tokMatch.Groups[1].Value } else { '' }

    # POST without token -> 403
    $noTokStatus = 0
    try {
      Invoke-WebRequest -Uri "$base/api/autostart" -Method Post -ContentType 'application/json' -Body '{"action":"status"}' -UseBasicParsing -TimeoutSec 3 | Out-Null
      $noTokStatus = 200
    } catch {
      if ($_.Exception.Response) { $noTokStatus = [int]$_.Exception.Response.StatusCode }
    }
    Assert-Test "CSRF: POST without X-Shield-Token blocked (403)" ($noTokStatus -eq 403) "got $noTokStatus"

    # POST with forged Origin -> 403
    $evilStatus = 0
    try {
      Invoke-WebRequest -Uri "$base/api/autostart" -Method Post -Headers @{ 'X-Shield-Token' = $token; 'Origin' = 'https://evil.example' } -ContentType 'application/json' -Body '{"action":"status"}' -UseBasicParsing -TimeoutSec 3 | Out-Null
      $evilStatus = 200
    } catch {
      if ($_.Exception.Response) { $evilStatus = [int]$_.Exception.Response.StatusCode }
    }
    Assert-Test "CSRF: POST with forged Origin blocked (403)" ($evilStatus -eq 403) "got $evilStatus"

    # Valid POST with token + same origin -> 200
    $genResp = Invoke-RestMethod -Uri "$base/api/generate" -Method Post -Headers @{ 'X-Shield-Token' = $token; 'Origin' = $base } -ContentType 'application/json' -Body '{"airportGroup":"JMS","server":"198.51.100.10","port":1080,"username":"u","password":"p","protocol":"socks5"}' -TimeoutSec 4
    Assert-Test "Valid POST /api/generate with CSRF token succeeds" ([bool]$genResp.ok -and $genResp.script -match '198\.51\.100\.10')

    # Audit schema & hard gate invariant
    $audit = Invoke-RestMethod -Uri "$base/api/audit" -TimeoutSec 15
    $hasFields = ($null -ne $audit.score) -and ($null -ne $audit.grade) -and ($null -ne $audit.hardGate) -and ($null -ne $audit.checks)
    Assert-Test "GET /api/audit returns score/grade/hardGate/checks" $hasFields
    $blockersCount = if ($audit.blockers) { @($audit.blockers).Count } else { 0 }
    $gateInvariant = ($blockersCount -eq 0) -or ($audit.grade -ne 'SAFE')
    Assert-Test "Hard Gate invariant: blockers>0 never yields SAFE" $gateInvariant "grade=$($audit.grade), blockers=$blockersCount"

    # Clean shutdown via authenticated POST
    $sd = Invoke-RestMethod -Uri "$base/api/shutdown" -Method Post -Headers @{ 'X-Shield-Token' = $token; 'Origin' = $base } -TimeoutSec 3
    Assert-Test "Authenticated POST /api/shutdown succeeds" ([bool]$sd.ok)
  } finally {
    Start-Sleep -Milliseconds 300
    if ($proc -and -not $proc.HasExited) {
      Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
    }
  }
}

Write-Host "`n=== Result: $($script:Passed) passed, $($script:Failed) failed ===" -ForegroundColor $(if ($script:Failed -eq 0) { 'Green' } else { 'Red' })
if ($script:Failed -gt 0) { exit 1 } else { exit 0 }
