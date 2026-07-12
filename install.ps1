#requires -Version 7
$ErrorActionPreference='Stop';$here=$PSScriptRoot;$pwsh=(Get-Command pwsh).Source;$task='HardwareLoadWidgets'
$launcher=Join-Path $here 'usage-widget.ps1'
$shim=Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\usage-widget.cmd'
$action=New-ScheduledTaskAction -Execute $pwsh -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$(Join-Path $here 'start-widgets.ps1')`""
$trigger=New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
$principal=New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Limited
$settings=New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -Hidden -MultipleInstances IgnoreNew
Register-ScheduledTask -TaskName $task -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Description 'Live CPU and GPU desktop widgets' -Force|Out-Null

# Global terminal command. WindowsApps is already on the standard per-user PATH.
@"
@echo off
start "" /b pwsh -NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File "$launcher"
"@ | Set-Content -LiteralPath $shim -Encoding ASCII

& (Join-Path $here 'start-widgets.ps1');Write-Host 'CPU and GPU widgets installed and started.' -ForegroundColor Green
Write-Host "Terminal command installed: usage-widget" -ForegroundColor Cyan
