#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Archive,
    [switch]$InspectOnly
)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-CandidateInfo([string]$ZipPath) {
    $file = Get-Item -LiteralPath $ZipPath
    if ($file.Name -notmatch '^(FrozenLine-stations-[a-zA-Z0-9_-]+)-Windows-x64\.zip$') {
        throw 'Ожидается ZIP пробной сборки для Windows x64.'
    }
    $folder = $Matches[1]
    $manifest = Join-Path $file.DirectoryName 'SHA256SUMS.txt'
    $pattern = '^([a-fA-F0-9]{64})\s+\*?' + [regex]::Escape($file.Name) + '$'
    $matchesInFile = @(Select-String -LiteralPath $manifest -Pattern $pattern)
    if ($matchesInFile.Count -ne 1) { throw 'Нужна одна контрольная сумма этого ZIP в SHA256SUMS.txt.' }
    $zipHash = (Get-FileHash -LiteralPath $file.FullName -Algorithm SHA256).Hash
    if ($zipHash -ne $matchesInFile[0].Matches[0].Groups[1].Value) { throw 'Контрольная сумма ZIP расходится с ведомостью.' }

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $package = [IO.Compression.ZipFile]::OpenRead($file.FullName)
    try {
        $pathInZip = "$folder/FrozenLine.exe"
        $applications = @($package.Entries | Where-Object { $_.FullName -ceq $pathInZip })
        if ($applications.Count -ne 1) { throw 'В архиве отсутствует единственный ожидаемый FrozenLine.exe.' }
        $entry = $applications[0]
        $stream = $entry.Open()
        $sha = [Security.Cryptography.SHA256]::Create()
        try {
            $exeHash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','')
        } finally { $sha.Dispose(); $stream.Dispose() }
        # То же правило именования, что и в station_preview.py. Прежние
        # комплекты можно сверить, но запуск здесь только в профиле аудита.
        $profileName = if ($folder -cmatch '^FrozenLine-stations-audit(?:-[a-zA-Z0-9_-]+)?$') { 'FrozenLine-Audit' } else { '' }
        return [ordered]@{ archive = $file.Name; sha256 = $zipHash; exe_sha256 = $exeHash; exe_bytes = $entry.Length; folder = $folder; profile = $profileName }
    } finally { $package.Dispose() }
}

function Write-AcceptanceReport {
    $report.updated_utc = [datetime]::UtcNow.ToString('o')
    $report | ConvertTo-Json -Depth 7 | Set-Content -LiteralPath $reportPath -Encoding UTF8
}

function Add-Observation([string]$Action) {
    $choice = ''
    while ($choice -notin @('1','2','3')) {
        $choice = Read-Host "$Action  [1] выполнено  [2] сбой  [3] пропущено"
    }
    $note = ''
    if ($choice -ne '1') { $note = Read-Host 'Что увидели или что помешало' }
    $report.steps += [ordered]@{ action = $Action; result = @{'1'='выполнено';'2'='сбой';'3'='пропущено'}[$choice]; note = $note }
    Write-AcceptanceReport
}

function Get-SlotSnapshot {
    $items = @(Get-ChildItem -LiteralPath $profilePath -Filter 'railway*.sav' -File -ErrorAction SilentlyContinue)
    return @($items | Sort-Object Name | ForEach-Object {
        [ordered]@{ name = $_.Name; bytes = $_.Length; modified_utc = $_.LastWriteTimeUtc.ToString('o'); sha256 = (Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash }
    })
}

function Start-AcceptanceGame([int]$Round) {
    $logName = "game-$Round.log"
    $logFile = Join-Path $work $logName
    $exe = Join-Path (Join-Path $unpacked $report.package.folder) 'FrozenLine.exe'
    if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $report.package.exe_sha256) {
        throw 'Контрольная сумма распакованного EXE расходится с содержимым ZIP.'
    }
    $options = New-Object Diagnostics.ProcessStartInfo
    $options.FileName = $exe
    $options.WorkingDirectory = [IO.Path]::GetDirectoryName($exe)
    $options.Arguments = '--log-file "' + $logFile + '"'
    $options.UseShellExecute = $false
    $proc = [Diagnostics.Process]::Start($options)
    $report.runs += [ordered]@{ round = $Round; pid = $proc.Id; started_utc = [datetime]::UtcNow.ToString('o'); log = $logName; exit_code = $null; finished_utc = $null; renderer = @(); errors = @() }
    Write-AcceptanceReport
    return $proc
}

function Complete-AcceptanceGame([Diagnostics.Process]$Game, [int]$Index) {
    if (-not $Game.WaitForExit(30000)) { throw "Игра осталась открыта через 30 с после подтверждения выхода. PID $($Game.Id)." }
    $entry = $report.runs[$Index]
    $entry.exit_code = $Game.ExitCode
    $entry.finished_utc = $Game.ExitTime.ToUniversalTime().ToString('o')
    $log = Join-Path $work $entry.log
    if (-not (Test-Path -LiteralPath $log -PathType Leaf)) { throw "Игра не создала $($entry.log)." }
    $entry.renderer = @(Select-String -LiteralPath $log -Pattern 'Using Device|^(?:Vulkan|OpenGL|D3D12|Direct3D)' | ForEach-Object { $_.Line })
    $entry.errors = @(Select-String -LiteralPath $log -Pattern '^\s*(?:SCRIPT ERROR|SHADER ERROR|ERROR):' | ForEach-Object { $_.Line })
    Write-AcceptanceReport
    if ($entry.exit_code -ne 0) { throw "Код выхода $($entry.exit_code)." }
}

$zip = (Resolve-Path -LiteralPath $Archive).Path
$candidate = Get-CandidateInfo $zip
if ($InspectOnly) {
    $candidate | ConvertTo-Json
    return
}
if ([Environment]::OSVersion.Platform -ne [PlatformID]::Win32NT) {
    throw 'Интерактивная приёмка запускается в Windows.'
}
if (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Wine') { throw 'Для этого испытания нужен запуск Windows на ПК.' }
if ($candidate.profile -ne 'FrozenLine-Audit') {
    throw 'Для этого маршрута нужен ZIP сборки stations-audit с отдельным профилем.'
}
$profilePath = Join-Path ([Environment]::GetFolderPath('ApplicationData')) $candidate.profile
if (Test-Path -LiteralPath $profilePath) {
    throw 'Каталог FrozenLine-Audit уже существует. Выберите чистую тестовую учётную запись Windows.'
}
$work = Join-Path (Get-Location).Path ('Приёмка-Windows-' + [Guid]::NewGuid().ToString('N').Substring(0,12))
[void](New-Item -ItemType Directory -Path $work)
$reportPath = Join-Path $work 'result.json'
Write-Host "Отчёт и журналы в $work"
$unpacked = Join-Path $work 'game'
$report = [ordered]@{
    status = 'идёт проверка'; package = $candidate; system = $null; adapters = @(); steps = @(); runs = @()
    checkpoint = @{}; before_f5 = @(); after_f5 = @(); updated_utc = ''; issue = ''
}
try {
    Write-AcceptanceReport
    $report.system = Get-CimInstance Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber, OSArchitecture
    $report.adapters = @(Get-CimInstance Win32_VideoController | Select-Object Name, DriverVersion)
    if (-not $report.system -or $report.adapters.Count -eq 0) { throw 'Не удалось определить Windows и видеоадаптер.' }
    Write-AcceptanceReport
    Expand-Archive -LiteralPath $zip -DestinationPath $unpacked
    $game = Start-AcceptanceGame 1
    Add-Observation 'Открылось главное меню. Начните новую игру и дождитесь управления. Видны снег, вагон и руки.'
    Add-Observation 'Повернитесь мышью и пройдите несколько шагов. Слышны шаги по снегу через выбранное устройство.'
    Add-Observation 'Перейдите по Alt+Tab в другое окно, вернитесь, снимите паузу и снова пройдите вперёд.'
    Add-Observation 'Сделайте скол ручным инструментом. Видны след в поверхности и масса в рюкзаке.'
    $report.checkpoint.before = Read-Host 'Запишите массу в рюкзаке с точностью HUD, номер вагона и место перед сохранением'
    $report.before_f5 = @(Get-SlotSnapshot)
    Add-Observation 'Вернитесь в игру, закройте паузу, нажмите F5. На экране появилось подтверждение записи. Оставьте игру открытой.'
    $report.after_f5 = @(Get-SlotSnapshot)
    if ($game.HasExited) { throw 'Первый процесс завершился до проверки записи F5.' }
    if ($report.after_f5.Count -ne 1 -or $report.after_f5[0].bytes -le 0) { throw 'После F5 ожидается один непустой слот в FrozenLine-Audit.' }
    if ($report.before_f5.Count -eq 1 -and $report.before_f5[0].modified_utc -eq $report.after_f5[0].modified_utc -and $report.before_f5[0].sha256 -eq $report.after_f5[0].sha256) {
        throw 'После F5 содержимое и время записи слота остались прежними.'
    }
    Write-AcceptanceReport
    Add-Observation 'Выйдите через игровое меню. Окно закрылось.'
    Complete-AcceptanceGame $game 0
    $game = Start-AcceptanceGame 2
    Add-Observation 'Выберите «Продолжить». Вы на прежнем месте, доступны ходьба и инструмент.'
    $report.checkpoint.after = Read-Host 'Запишите фактическую массу в рюкзаке, номер вагона и место после загрузки'
    Write-Host "До записи: $($report.checkpoint.before)"
    Write-Host "После загрузки: $($report.checkpoint.after)"
    Add-Observation 'Место, вагон, масса и след скола совпадают с первой записью.'
    Add-Observation 'Закройте окно через Alt+F4. Окно закрылось.'
    Complete-AcceptanceGame $game 1
    $issues = @($report.steps | Where-Object { $_.result -ne 'выполнено' })
    $engineIssues = @($report.runs | Where-Object { $_.errors.Count -gt 0 })
    if ($issues.Count -or $engineIssues.Count -or -not $report.checkpoint.before.Trim() -or -not $report.checkpoint.after.Trim()) {
        throw 'Остались пропущенные наблюдения, несовпадения, пустая запись контрольной точки или ошибки движка.'
    }
    $report.status = 'пройдена нативная проверка'
} catch {
    $report.status = 'проверка не пройдена'
    $report.issue = $_.Exception.Message
    throw
} finally {
    # При раннем завершении сохраняем код даже до шага штатного выхода.
    if ($report.runs.Count -gt 0 -and (Get-Variable game -Scope Script -ErrorAction SilentlyContinue)) {
        $lastRun = $report.runs[-1]
        if ($game.Id -eq $lastRun.pid -and $game.HasExited -and $null -eq $lastRun.exit_code) {
            $lastRun.exit_code = $game.ExitCode
            $lastRun.finished_utc = $game.ExitTime.ToUniversalTime().ToString('o')
        }
    }
    Write-AcceptanceReport
    Write-Host "$($report.status). Отчёт — $reportPath"
}
