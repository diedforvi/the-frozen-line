#Requires -Version 5.1
# Запускает только сверку тестовых ZIP. Файлы с расширением EXE содержат текст.
[CmdletBinding()]
param()
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$script = Join-Path (Join-Path $root 'scripts') 'windows_acceptance.ps1'
$scratch = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid().ToString())
[void](New-Item -ItemType Directory -Path $scratch)
$manifest = Join-Path $scratch 'SHA256SUMS.txt'
$name = 'FrozenLine-stations-audit'
$archive = Join-Path $scratch ($name + '-Windows-x64.zip')
Add-Type -AssemblyName System.IO.Compression.FileSystem
$checks = 0

function Assert-Observed([bool]$Condition,[string]$Label) {
    if (-not $Condition) { throw "Не пройдена проверка $Label" }
    $script:checks += 1
}
function Test-Rejection([string]$Expected) {
    $caught = ''
    try { & $script -Archive $archive -InspectOnly | Out-Null }
    catch { $caught = $_.Exception.Message }
    Assert-Observed ($caught.Contains($Expected)) $Expected
}
function Set-FixtureArchive([string]$RelativePath) {
    $package = [IO.Compression.ZipFile]::Open($archive,'Create')
    try {
        $appEntry = $package.CreateEntry($RelativePath)
        $stream = $appEntry.Open()
        try {
            $bytes = [Text.Encoding]::ASCII.GetBytes('only a fixture')
            $stream.Write($bytes,0,$bytes.Length)
        } finally { $stream.Dispose() }
    } finally { $package.Dispose() }
    $hash = (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash
    "$hash  $name-Windows-x64.zip" | Set-Content -LiteralPath $manifest -Encoding ASCII
}
try {
    Set-FixtureArchive "$name/FrozenLine.exe"
    $proof = (& $script -Archive $archive -InspectOnly | Out-String) | ConvertFrom-Json
    Assert-Observed ($proof.archive -eq "$name-Windows-x64.zip") 'имя архива'
    Assert-Observed ($proof.exe_bytes -eq 14) 'размер EXE'
    Assert-Observed ($proof.profile -eq 'FrozenLine-Audit') 'профиль первоначального кандидата'
    Assert-Observed ($proof.sha256 -eq (Get-FileHash -LiteralPath $archive -Algorithm SHA256).Hash) 'хеш ZIP'
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $expectedExe = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::ASCII.GetBytes('only a fixture'))).Replace('-','') }
    finally { $sha.Dispose() }
    Assert-Observed ($proof.exe_sha256 -eq $expectedExe) 'хеш содержимого'
    Assert-Observed ($null -eq $proof.PSObject.Properties['status']) 'сверка отдельно от прогона'
    $correct = Get-Content -LiteralPath $manifest
    $correct | Add-Content -LiteralPath $manifest -Encoding ASCII
    Test-Rejection 'одна контрольная сумма'
    (('0' * 64) + '  ' + "$name-Windows-x64.zip") | Set-Content -LiteralPath $manifest -Encoding ASCII
    Test-Rejection 'расходится с ведомостью'
    Remove-Item -LiteralPath $archive
    Set-FixtureArchive 'другой-каталог/FrozenLine.exe'
    Test-Rejection 'единственный ожидаемый'
    [void](Remove-Item -LiteralPath $archive)
    Set-FixtureArchive "$name/FrozenLine.exe"
    if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
        $caught = ''
        try { & $script -Archive $archive | Out-Null } catch { $caught = $_.Exception.Message }
        Assert-Observed ($caught.Contains('запускается в Windows')) 'защита от ложного результата на другой ОС'
    }
    foreach ($edition in @('audit-2','play','auditor')) {
        $name = 'FrozenLine-stations-' + $edition
        $archive = Join-Path $scratch ($name + '-Windows-x64.zip')
        Set-FixtureArchive "$name/FrozenLine.exe"
        $proof = (& $script -Archive $archive -InspectOnly | Out-String) | ConvertFrom-Json
        $wanted = if ($edition -eq 'audit-2') { 'FrozenLine-Audit' } else { '' }
        Assert-Observed ($proof.profile -eq $wanted) "профиль $edition"
    }
    Write-Output "Сверка приёмочного сценария · проверок $checks · ошибок 0"
} finally {
    Remove-Item -LiteralPath $scratch -Recurse -Force
}
