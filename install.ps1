# Установка SZ Storm: копирует приложение в папку пользователя и делает ярлык на рабочем столе
$ErrorActionPreference = 'Stop'
$src = Split-Path -Parent $MyInvocation.MyCommand.Path
$dst = Join-Path $env:USERPROFILE 'SZStorm'
try {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*SZStorm\SZStorm.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    New-Item -ItemType Directory -Force $dst | Out-Null
    foreach ($f in 'SZStorm.ps1', 'Start SZ Storm.vbs') {
        Copy-Item (Join-Path $src $f) $dst -Force
        Unblock-File (Join-Path $dst $f)
    }
    $ws = New-Object -ComObject WScript.Shell
    $lnk = $ws.CreateShortcut((Join-Path ([Environment]::GetFolderPath('Desktop')) 'SZ Storm.lnk'))
    $lnk.TargetPath = "$env:WINDIR\System32\wscript.exe"
    $lnk.Arguments = '"' + (Join-Path $dst 'Start SZ Storm.vbs') + '"'
    $lnk.WorkingDirectory = $dst
    $lnk.IconLocation = "$env:WINDIR\System32\imageres.dll,96"
    $lnk.Description = 'SZ Storm — бури и выбросы STALZONE (EU)'
    $lnk.Save()
    Start-Process "$env:WINDIR\System32\wscript.exe" -ArgumentList ('"' + (Join-Path $dst 'Start SZ Storm.vbs') + '"')
    Write-Host ''
    Write-Host '  SZ Storm установлен.' -ForegroundColor Green
    Write-Host '  Ярлык "SZ Storm" на рабочем столе, приложение уже запущено.'
} catch {
    Write-Host "  Не получилось установить: $($_.Exception.Message)" -ForegroundColor Red
}
Write-Host ''
Read-Host '  Нажми Enter, чтобы закрыть' | Out-Null