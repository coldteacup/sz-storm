# Удаление SZ Storm
$dst = Join-Path $env:USERPROFILE 'SZStorm'
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -like '*SZStorm\SZStorm.ps1*' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
Start-Sleep 1
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'SZ Storm.lnk') -Force -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'SZ Storm.lnk') -Force -ErrorAction SilentlyContinue
Remove-Item $dst -Recurse -Force -ErrorAction SilentlyContinue
Write-Host ''
Write-Host '  SZ Storm удалён.' -ForegroundColor Green
Write-Host ''
Read-Host '  Нажми Enter, чтобы закрыть' | Out-Null