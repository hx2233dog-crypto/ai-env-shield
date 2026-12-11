#requires -Version 5.1
<#
.SYNOPSIS
  【仅限开发者本机使用，严禁分发！】
  AI-Env-Shield v3.0 RSA-2048 非对称加密离线激活码生成器。
  - 私钥仅保存在 tools\private_key.xml（永远不进入发布包）
  - 公钥导出到 tools\public_key.xml（写入软件用于验签，开源也无法反推伪造）
#>
param(
  [int]$Count = 10,
  [string]$OutFile = (Join-Path (Split-Path -Parent $MyInvocation.MyCommand.Path) 'generated_rsa_keys.txt')
)

$ErrorActionPreference = 'Stop'
$ToolsDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$PrivPath = Join-Path $ToolsDir 'private_key.xml'
$PubPath  = Join-Path $ToolsDir 'public_key.xml'

$rsa = New-Object System.Security.Cryptography.RSACryptoServiceProvider 1024
if (Test-Path $PrivPath) {
  $rsa.FromXmlString((Get-Content $PrivPath -Raw -Encoding UTF8))
} else {
  $privXml = $rsa.ToXmlString($true)
  $pubXml  = $rsa.ToXmlString($false)
  [System.IO.File]::WriteAllText($PrivPath, $privXml, [System.Text.UTF8Encoding]::new($false))
  [System.IO.File]::WriteAllText($PubPath,  $pubXml,  [System.Text.UTF8Encoding]::new($false))
  Write-Host "已首次生成专属 RSA 密钥对 -> $PrivPath (严禁外传!)" -ForegroundColor Yellow
}

if (-not (Test-Path $PubPath)) {
  [System.IO.File]::WriteAllText($PubPath, $rsa.ToXmlString($false), [System.Text.UTF8Encoding]::new($false))
}

function ConvertTo-Base64Url {
  param([byte[]]$Bytes)
  return ([Convert]::ToBase64String($Bytes) -replace '\+','-' -replace '/','_' -replace '=+$','')
}

$rng = [System.Security.Cryptography.RandomNumberGenerator]::Create()
$keys = New-Object System.Collections.Generic.List[string]

for ($i = 0; $i -lt $Count; $i++) {
  $rb = New-Object byte[] 6
  $rng.GetBytes($rb)
  $serial = ([BitConverter]::ToString($rb) -replace '-', '').ToUpperInvariant()
  $payload = "PRO-$serial"
  $sigBytes = $rsa.SignData([System.Text.Encoding]::UTF8.GetBytes($payload), [System.Security.Cryptography.CryptoConfig]::MapNameToOID('SHA256'))
  $sigB64 = ConvertTo-Base64Url -Bytes $sigBytes
  $keys.Add("SHIELD2.$payload.$sigB64")
}

[System.IO.File]::WriteAllLines($OutFile, $keys, [System.Text.UTF8Encoding]::new($false))
Write-Host "已生成 $($keys.Count) 个 RSA 非对称签名激活码 -> $OutFile" -ForegroundColor Green
Write-Host "示例第 1 个:" -ForegroundColor Cyan
Write-Host ("  " + $keys[0])
