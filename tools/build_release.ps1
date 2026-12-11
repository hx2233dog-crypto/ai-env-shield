#requires -Version 5.1
<#
.SYNOPSIS
  一键打包 AI-Env-Shield 标准发布压缩包（自动排除 tools/ 私钥生码器与临时数据）。
#>
param(
  [string]$Version = '1.2.0'
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$DistDir = Join-Path $Root 'dist'
$StageDir = Join-Path $DistDir "ai-env-shield-v$Version"
$ZipPath = Join-Path $DistDir "ai-env-shield-v$Version-win.zip"

if (Test-Path $StageDir) { Remove-Item $StageDir -Recurse -Force }
if (Test-Path $ZipPath)  { Remove-Item $ZipPath -Force }
New-Item -ItemType Directory -Force -Path $StageDir | Out-Null

# 仅拷贝安全可分发的公开文件（严禁包含 tools/ 私钥生码器和本地 license.json / profiles.json）
$copyList = @(
  'AI-Env-Shield.exe',
  'AI-Env-Shield.bat',
  'AI-Env-Shield-Admin.bat',
  'server.ps1',
  'README.md',
  '使用教程.md',
  'LICENSE',
  'scripts',
  'ui',
  'config'
)

foreach ($item in $copyList) {
  $src = Join-Path $Root $item
  if (Test-Path $src) {
    Copy-Item -Path $src -Destination (Join-Path $StageDir $item) -Recurse -Force
  }
}

# 清理打包目录里可能存在的本机激活缓存与个人情景配置
foreach ($priv in @('config\license.json','config\profiles.json')) {
  $p = Join-Path $StageDir $priv
  if (Test-Path $p) { Remove-Item $p -Force }
}

Compress-Archive -Path $StageDir -DestinationPath $ZipPath -CompressionLevel Optimal
Remove-Item $StageDir -Recurse -Force

$zipInfo = Get-Item $ZipPath
Write-Host "打包完成: $($zipInfo.FullName) ($([math]::Round($zipInfo.Length / 1KB, 1)) KB)" -ForegroundColor Green
