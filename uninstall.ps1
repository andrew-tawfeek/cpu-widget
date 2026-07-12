$task='HardwareLoadWidgets';Unregister-ScheduledTask -TaskName $task -Confirm:$false -ErrorAction SilentlyContinue
Remove-Item -LiteralPath (Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\usage-widget.cmd') -Force -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process | Where-Object CommandLine -match '[cg]pu-widget\.ps1' | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Write-Host 'CPU and GPU widgets removed from startup.'
