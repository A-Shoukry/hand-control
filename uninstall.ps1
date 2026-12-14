# Removes Hand Control on Windows (leaves Python itself installed).
Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like "*HandControl*hand_control.py*" } |
  ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
$d = [Environment]::GetFolderPath("Desktop")
Remove-Item (Join-Path $HOME "HandControl"), (Join-Path $d "Hand Control.lnk"), (Join-Path $d "Stop Hand Control.lnk") -Recurse -Force -ErrorAction SilentlyContinue
Write-Host "Hand Control removed."
