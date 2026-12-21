@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'HotkeyDex.lnk'; " ^
  "if (Test-Path $lnk) { Remove-Item $lnk -Force; Write-Host '已移除开机自启:' $lnk } else { Write-Host '未找到开机自启项' }"
pause
