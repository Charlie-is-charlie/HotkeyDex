@echo off
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
  "$ahk = @('C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe', \"$env:LOCALAPPDATA\Programs\AutoHotkey\v2\AutoHotkey64.exe\") | Where-Object { Test-Path $_ } | Select-Object -First 1; " ^
  "if (-not $ahk) { Write-Host '未检测到 AutoHotkey v2，请先运行: winget install AutoHotkey.AutoHotkey'; pause; exit 1 }; " ^
  "$dir = '%~dp0'.TrimEnd('\'); " ^
  "$script = Join-Path $dir 'HotkeyDex.ahk'; " ^
  "$lnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'HotkeyDex.lnk'; " ^
  "$ws = New-Object -ComObject WScript.Shell; " ^
  "$sc = $ws.CreateShortcut($lnk); " ^
  "$icon = Join-Path $dir 'assets\hotkeydex.ico'; if (Test-Path -LiteralPath $icon) { $sc.IconLocation = $icon + ',0' }; " ^
  "$sc.TargetPath = $ahk; $sc.Arguments = '\"' + $script + '\"'; $sc.WorkingDirectory = $dir; $sc.Save(); " ^
  "Start-Process -FilePath $ahk -ArgumentList ('\"' + $script + '\"'); " ^
  "Write-Host '已启动并添加开机自启:' $lnk"
pause
