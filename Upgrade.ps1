# Windows PowerShell 5.1. Run from Interface\AddOns\Dragonflight, before first login.
param([switch]$Restore)
$ErrorActionPreference = 'Stop'
if ($Restore) {
    $game = Split-Path -Parent $PSScriptRoot
    if ((Split-Path -Leaf $PSScriptRoot) -notmatch '^DFUI-backup-[0-9-]+$') { throw '备份目录不正确。' }
} else {
    $game = [IO.Path]::GetFullPath("$PSScriptRoot\..\..\..")
    if ($PSScriptRoot -ne "$game\Interface\AddOns\Dragonflight" -or
        ![IO.File]::Exists("$PSScriptRoot\Dragonflight.toc")) { throw '请先安装到 Interface\AddOns\Dragonflight。' }
    if ([IO.File]::Exists("$game\Interface\AddOns\Dragonflight-Fix\Dragonflight-Fix.toc")) {
        throw '请先把 Dragonflight-Fix 插件目录移出 AddOns，保留 WTF。'
    }
}
if (![IO.File]::Exists("$game\WoW.exe")) { throw '未找到 WoW.exe。' }
foreach ($client in Get-Process -Name WoW,WoWClassic -ErrorAction SilentlyContinue) {
    if (!$client.Path -or (Split-Path -Parent $client.Path) -eq $game) { throw '请先完全退出游戏。' }
}
function Assert-PlainPath($path) {
    while ($path -ne $game) {
        if (!$path -or !$path.StartsWith("$game\", [StringComparison]::OrdinalIgnoreCase)) { throw "路径异常 $path" }
        if (Test-Path -LiteralPath $path) {
            if ((Get-Item -Force -LiteralPath $path).Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "不处理链接 $path"
            }
        }
        $path = Split-Path -Parent $path
    }
}
function Get-PlainDirectories($path) {
    Assert-PlainPath $path
    if ([IO.Directory]::Exists($path)) {
        Get-ChildItem -LiteralPath $path -Directory | Where-Object {
            !($_.Attributes -band [IO.FileAttributes]::ReparsePoint) -and $_.Name -ne 'SavedVariables'
        }
    }
}
function Get-Checksum($path) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { return [BitConverter]::ToString($sha.ComputeHash([IO.File]::ReadAllBytes($path))) }
    finally { $sha.Dispose() }
}
function Copy-Verified($from,$to) {
    [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($to)) | Out-Null
    [IO.File]::Copy($from,$to,$false)
    if ((Get-Checksum $from) -ne (Get-Checksum $to)) { throw "复制校验失败 $to" }
}
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
if ($Restore) {
    $safety = "$game\DFUI-before-restore-$stamp"
    $items = @()
    foreach ($line in Get-Content -LiteralPath "$PSScriptRoot\files.txt" -Encoding UTF8) {
        $hash,$rel = $line -split ' ',2
        if ($rel -notmatch '^WTF\\Account\\[^\\:]+\\([^\\:]+\\[^\\:]+\\)?SavedVariables\\Dragonflight\.lua(\.bak)?$' -or
            $rel -match '\\\.\.?\\') { throw "清单异常 $rel" }
        Assert-PlainPath "$game\$rel"
        Assert-PlainPath "$PSScriptRoot\$rel"
        if ($hash -ne '-' -and $hash -ne (Get-Checksum "$PSScriptRoot\$rel")) { throw "备份校验失败 $rel" }
        if ($hash -eq '-' -and [IO.File]::Exists("$PSScriptRoot\$rel")) { throw "备份冲突 $rel" }
        $items += $rel
    }
    foreach ($rel in $items) {
        if ([IO.File]::Exists("$game\$rel")) {
            [IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$safety\$rel")) | Out-Null
            [IO.File]::Move("$game\$rel","$safety\$rel")
        }
        if ([IO.File]::Exists("$PSScriptRoot\$rel")) { Copy-Verified "$PSScriptRoot\$rel" "$game\$rel" }
    }
    Write-Host "已回滚配置。回滚前文件另存于 $safety"
    return
}
$backup = "$game\DFUI-backup-$stamp"
$plan = @()
$files = @()
foreach ($account in Get-PlainDirectories "$game\WTF\Account") {
    $base = $account.FullName
    $dirs = @($base)
    foreach ($realm in Get-PlainDirectories $base) {
        foreach ($char in Get-PlainDirectories $realm.FullName) { $dirs += $char.FullName }
    }
    $legacy = @()
    $existing = @()
    foreach ($dir in $dirs) {
        $sv = "$dir\SavedVariables"
        foreach ($name in 'Dragonflight-Fix.lua','Dragonflight.lua','Dragonflight.lua.bak') {
            Assert-PlainPath "$sv\$name"
        }
        if ([IO.File]::Exists("$sv\Dragonflight-Fix.lua")) { $legacy += $dir }
        if ([IO.File]::Exists("$sv\Dragonflight.lua") -or [IO.File]::Exists("$sv\Dragonflight.lua.bak")) {
            $existing += $dir
        }
    }
    # Never combine account profiles from one installation with character pointers from another.
    if ($existing.Count) {
        if ($legacy.Count) { Write-Warning "已有新版存档，整账号跳过旧档导入，仅备份 $base" }
        $targets = $existing
    } elseif ($legacy.Count) {
        if ($legacy -notcontains $base) { throw "缺少账号级旧存档 $base" }
        foreach ($dir in $legacy) {
            $source = "$dir\SavedVariables\Dragonflight-Fix.lua"
            $key = if ($dir -eq $base) { 'DFUI_PROFILES' } else { 'DFUI_CUR_PROFILE|DFUI_FRAMEPOS' }
            if (!(Select-String -LiteralPath $source -Pattern "^\s*($key)\s*=\s*\{" -Quiet)) {
                throw "旧存档缺少必要字段 $source"
            }
            $plan += $dir
        }
        $targets = $legacy
    } else { continue }
    foreach ($dir in $targets) {
        $rel = $dir.Substring($game.Length+1) + '\SavedVariables\Dragonflight.lua'
        $files += $rel,"$rel.bak"
    }
}
if (!$files.Count) { Write-Host '没有找到旧配置，可直接进入游戏选择巨龙远征。'; return }
if (Test-Path -LiteralPath $backup) { throw '备份目录已存在。' }
[IO.Directory]::CreateDirectory($backup) | Out-Null
Write-Host "配置备份与回滚工具 $backup"
foreach ($rel in $files) {
    if ([IO.File]::Exists("$game\$rel")) { Copy-Verified "$game\$rel" "$backup\$rel" }
}
$files | ForEach-Object {
    $hash = if ([IO.File]::Exists("$backup\$_")) { Get-Checksum "$backup\$_" } else { '-' }
    "$hash $_"
} | Set-Content -LiteralPath "$backup\files.txt" -Encoding UTF8
Copy-Verified $PSCommandPath "$backup\Upgrade.ps1"
@('@echo off','powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Upgrade.ps1" -Restore','pause') |
    Set-Content -LiteralPath "$backup\Restore.cmd" -Encoding ASCII
# Stage and verify every file on this volume before publishing any of them.
foreach ($dir in $plan) {
    $rel = $dir.Substring($game.Length+1)
    Copy-Verified "$dir\SavedVariables\Dragonflight-Fix.lua" "$backup\stage\$rel\Dragonflight.lua"
}
$published = @()
try {
    foreach ($dir in $plan) {
        $rel = $dir.Substring($game.Length+1)
        [IO.File]::Move("$backup\stage\$rel\Dragonflight.lua","$dir\SavedVariables\Dragonflight.lua")
        $published += $dir
    }
} catch {
    foreach ($dir in $published) {
        $rel = $dir.Substring($game.Length+1)
        [IO.File]::Move("$dir\SavedVariables\Dragonflight.lua","$backup\stage\$rel\Dragonflight.lua")
    }
    throw
}
Write-Host "已迁移 $($plan.Count) 个存档文件。旧文件保留。若需回滚，请退出游戏后运行备份内的 Restore.cmd。"
